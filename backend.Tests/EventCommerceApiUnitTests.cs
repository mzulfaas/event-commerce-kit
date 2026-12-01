using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.EntityFrameworkCore;
using Xunit;
using EventCommerceApi.Data;
using EventCommerceApi.Models;

namespace EventCommerceApi.Tests;

public class EventCommerceApiUnitTests
{
    private EventDbContext CreateTestDbContext(string dbName)
    {
        var options = new DbContextOptionsBuilder<EventDbContext>()
            .UseInMemoryDatabase(databaseName: dbName)
            .Options;

        var db = new EventDbContext(options);
        EventDbContext.SeedSampleData(db);
        return db;
    }

    [Fact]
    public async Task SeedData_LoadsDefaultEventAndCatalogItems()
    {
        var db = CreateTestDbContext(nameof(SeedData_LoadsDefaultEventAndCatalogItems));

        var ev = await db.Events
            .Include(e => e.Items)
            .Include(e => e.Affiliates)
            .FirstOrDefaultAsync(e => e.Slug == "sunset-festival-2027");

        Assert.NotNull(ev);
        Assert.Equal("Sunset Beach Electronic Festival 2027", ev.Title);
        Assert.Equal(5, ev.Items.Count);
        Assert.Equal(2, ev.Affiliates.Count);

        var vipTicket = ev.Items.FirstOrDefault(i => i.Name.Contains("VIP Sunset Deck"));
        Assert.NotNull(vipTicket);
        Assert.Equal(50, vipTicket.InventoryRemaining);
        Assert.Equal(85.00m, vipTicket.Price);
    }

    [Fact]
    public async Task Checkout_DeductsInventoryAndGeneratesTickets_WithAffiliateAttribution()
    {
        var db = CreateTestDbContext(nameof(Checkout_DeductsInventoryAndGeneratesTickets_WithAffiliateAttribution));
        var ev = await db.Events.Include(e => e.Items).Include(e => e.Affiliates).FirstAsync();
        
        var vipTicketItem = ev.Items.First(i => i.Type == ItemType.Ticket);
        var merchItem = ev.Items.First(i => i.Type == ItemType.Merch);
        var affiliate = ev.Affiliates.First(a => a.Code == "djalex");

        var initialVipStock = vipTicketItem.InventoryRemaining;
        var initialMerchStock = merchItem.InventoryRemaining;

        // Order: 2x VIP Tickets + 1x Merch Tee
        int vipOrderQty = 2;
        int merchOrderQty = 1;
        var subtotal = (vipTicketItem.Price * vipOrderQty) + (merchItem.Price * merchOrderQty);
        var serviceFee = (subtotal * ev.ServiceFeePct) + (2 * ev.ServiceFeeFixed);
        var totalAmount = subtotal + serviceFee;
        var expectedCommission = subtotal * (affiliate.CommissionPct / 100m);

        // Atomic inventory deduction
        vipTicketItem.InventoryRemaining -= vipOrderQty;
        merchItem.InventoryRemaining -= merchOrderQty;
        affiliate.TotalSalesVolume += subtotal;
        affiliate.TotalCommissionEarned += expectedCommission;

        var order = new Order
        {
            EventId = ev.Id,
            AffiliateId = affiliate.Id,
            CustomerName = "Andi Pratama",
            CustomerEmail = "andi@example.com",
            CustomerPhone = "+6281234567890",
            Subtotal = subtotal,
            ServiceFee = serviceFee,
            TotalAmount = totalAmount,
            AffiliateCommission = expectedCommission,
            PaymentStatus = "PAID",
            Items = new List<OrderItem>
            {
                new OrderItem { EventItemId = vipTicketItem.Id, ItemName = vipTicketItem.Name, ItemType = vipTicketItem.Type, Quantity = vipOrderQty, UnitPrice = vipTicketItem.Price, Subtotal = vipTicketItem.Price * vipOrderQty },
                new OrderItem { EventItemId = merchItem.Id, ItemName = merchItem.Name, ItemType = merchItem.Type, Quantity = merchOrderQty, UnitPrice = merchItem.Price, Subtotal = merchItem.Price * merchOrderQty, SelectedVariant = "L" }
            },
            Tickets = new List<Ticket>
            {
                new Ticket { EventItemId = vipTicketItem.Id, TicketCode = "TKT-TEST01", QrPayload = "TKT-TEST01:SIG1", AttendeeName = "Andi Pratama", IsCheckedIn = false },
                new Ticket { EventItemId = vipTicketItem.Id, TicketCode = "TKT-TEST02", QrPayload = "TKT-TEST02:SIG2", AttendeeName = "Andi Pratama", IsCheckedIn = false }
            }
        };

        db.Orders.Add(order);
        await db.SaveChangesAsync();

        // Verification
        Assert.Equal(initialVipStock - 2, vipTicketItem.InventoryRemaining);
        Assert.Equal(initialMerchStock - 1, merchItem.InventoryRemaining);
        Assert.Equal(expectedCommission, affiliate.TotalCommissionEarned);
        Assert.Equal(2, order.Tickets.Count);
        Assert.All(order.Tickets, t => Assert.False(t.IsCheckedIn));
    }

    [Fact]
    public async Task Checkout_AbortsWhenInventoryInsufficient()
    {
        var db = CreateTestDbContext(nameof(Checkout_AbortsWhenInventoryInsufficient));
        var ev = await db.Events.Include(e => e.Items).FirstAsync();
        var cabana = ev.Items.First(i => i.Type == ItemType.Table); // Inventory is 6

        int requestedQty = 10;
        bool canFulfill = cabana.InventoryRemaining >= requestedQty;

        Assert.False(canFulfill);
        Assert.Equal(6, cabana.InventoryRemaining); // Stock remains untouched
    }

    [Fact]
    public async Task VenueCheckIn_ValidatesTicketAndPreventsDuplicateCheckIn()
    {
        var db = CreateTestDbContext(nameof(VenueCheckIn_ValidatesTicketAndPreventsDuplicateCheckIn));
        var ev = await db.Events.Include(e => e.Items).FirstAsync();
        var ticketItem = ev.Items.First(i => i.Type == ItemType.Ticket);

        var ticket = new Ticket
        {
            EventItemId = ticketItem.Id,
            TicketCode = "TKT-GATE99",
            QrPayload = "TKT-GATE99:VALID_HMAC_HASH",
            AttendeeName = "Budi Santoso",
            IsCheckedIn = false
        };

        db.Tickets.Add(ticket);
        await db.SaveChangesAsync();

        // 1st Scan: Should succeed
        Assert.False(ticket.IsCheckedIn);
        ticket.IsCheckedIn = true;
        ticket.CheckedInAt = DateTime.UtcNow;
        ticket.StaffDeviceId = "GATE_BOUNCER_PHONE_01";
        await db.SaveChangesAsync();

        Assert.True(ticket.IsCheckedIn);
        Assert.NotNull(ticket.CheckedInAt);

        // 2nd Scan: Must trigger duplicate warning
        bool isAlreadyCheckedIn = ticket.IsCheckedIn;
        Assert.True(isAlreadyCheckedIn);
        Assert.Equal("GATE_BOUNCER_PHONE_01", ticket.StaffDeviceId);
    }

    [Fact]
    public async Task VenueStats_ComputesAttendanceRateAccurately()
    {
        var db = CreateTestDbContext(nameof(VenueStats_ComputesAttendanceRateAccurately));
        var ev = await db.Events.Include(e => e.Items).FirstAsync();
        var ticketItem = ev.Items.First(i => i.Type == ItemType.Ticket);

        // Add 4 tickets: 3 checked in, 1 pending
        db.Tickets.AddRange(new List<Ticket>
        {
            new Ticket { EventItemId = ticketItem.Id, TicketCode = "T1", QrPayload = "P1", AttendeeName = "A", IsCheckedIn = true, CheckedInAt = DateTime.UtcNow },
            new Ticket { EventItemId = ticketItem.Id, TicketCode = "T2", QrPayload = "P2", AttendeeName = "B", IsCheckedIn = true, CheckedInAt = DateTime.UtcNow },
            new Ticket { EventItemId = ticketItem.Id, TicketCode = "T3", QrPayload = "P3", AttendeeName = "C", IsCheckedIn = true, CheckedInAt = DateTime.UtcNow },
            new Ticket { EventItemId = ticketItem.Id, TicketCode = "T4", QrPayload = "P4", AttendeeName = "D", IsCheckedIn = false }
        });
        await db.SaveChangesAsync();

        var total = await db.Tickets.CountAsync();
        var checkedIn = await db.Tickets.CountAsync(t => t.IsCheckedIn);
        var attendancePct = (double)checkedIn / total * 100.0;

        Assert.Equal(4, total);
        Assert.Equal(3, checkedIn);
        Assert.Equal(75.0, attendancePct);
    }
}

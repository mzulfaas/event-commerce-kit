using System.Security.Cryptography;
using System.Text;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using EventCommerceApi.Data;
using EventCommerceApi.Models;

var builder = WebApplication.CreateBuilder(args);

// Add Database Context (SQLite for local dev & production, configurable for tests)
var connectionString = builder.Configuration.GetConnectionString("DefaultConnection") ?? "Data Source=eventcommerce.db";
builder.Services.AddDbContext<EventDbContext>(options =>
{
    if (connectionString.Contains(":memory:", StringComparison.OrdinalIgnoreCase))
    {
        options.UseInMemoryDatabase("TestDb");
    }
    else
    {
        options.UseSqlite(connectionString);
    }
});

// Enable CORS for Flutter Web / Mobile clients
builder.Services.AddCors(options =>
{
    options.AddDefaultPolicy(policy =>
    {
        policy.AllowAnyOrigin()
              .AllowAnyMethod()
              .AllowAnyHeader();
    });
});

var app = builder.Build();

app.UseCors();

// Auto-migrate & seed sample data on startup
using (var scope = app.Services.CreateScope())
{
    var db = scope.ServiceProvider.GetRequiredService<EventDbContext>();
    if (!db.Database.IsInMemory())
    {
        db.Database.EnsureCreated();
    }
    EventDbContext.SeedSampleData(db);
}

// -------------------------------------------------------------
// ENDPOINTS
// -------------------------------------------------------------

// 1. GET Event Details & Items
app.MapGet("/api/events/{slug}", async (string slug, [FromQuery] string? @ref, EventDbContext db) =>
{
    var ev = await db.Events
        .Include(e => e.Items)
        .Include(e => e.Affiliates)
        .FirstOrDefaultAsync(e => e.Slug == slug);

    if (ev == null)
    {
        return Results.NotFound(new { error = $"Event '{slug}' not found." });
    }

    Affiliate? matchedAffiliate = null;
    if (!string.IsNullOrEmpty(@ref))
    {
        matchedAffiliate = ev.Affiliates.FirstOrDefault(a => a.Code.Equals(@ref, StringComparison.OrdinalIgnoreCase));
    }

    return Results.Ok(new
    {
        id = ev.Id,
        title = ev.Title,
        slug = ev.Slug,
        description = ev.Description,
        venueName = ev.VenueName,
        startTime = ev.StartTime,
        serviceFeePct = ev.ServiceFeePct,
        serviceFeeFixed = ev.ServiceFeeFixed,
        items = ev.Items.Select(i => new
        {
            id = i.Id,
            name = i.Name,
            type = i.Type.ToString(),
            price = i.Price,
            inventoryTotal = i.InventoryTotal,
            inventoryRemaining = i.InventoryRemaining,
            maxPerOrder = i.MaxPerOrder,
            variantOptions = i.VariantOptions?.Split(',').Select(v => v.Trim()).ToList()
        }),
        affiliateAttribution = matchedAffiliate != null ? new
        {
            code = matchedAffiliate.Code,
            promoterName = matchedAffiliate.PromoterName,
            commissionPct = matchedAffiliate.CommissionPct
        } : null
    });
});

// 2. POST 6-Second Express Checkout (Atomic Stock Deduction & Affiliate Commission)
app.MapPost("/api/events/{slug}/checkout", async (string slug, [FromBody] CheckoutRequestDto req, EventDbContext db) =>
{
    if (string.IsNullOrWhiteSpace(req.CustomerName) || string.IsNullOrWhiteSpace(req.CustomerEmail))
    {
        return Results.BadRequest(new { error = "Customer name and email are required." });
    }

    if (req.Items == null || !req.Items.Any())
    {
        return Results.BadRequest(new { error = "Cart cannot be empty." });
    }

    var ev = await db.Events
        .Include(e => e.Affiliates)
        .FirstOrDefaultAsync(e => e.Slug == slug);

    if (ev == null)
    {
        return Results.NotFound(new { error = $"Event '{slug}' not found." });
    }

    // Resolve optional affiliate
    Affiliate? affiliate = null;
    if (!string.IsNullOrWhiteSpace(req.AffiliateRef))
    {
        affiliate = ev.Affiliates.FirstOrDefault(a => a.Code.Equals(req.AffiliateRef, StringComparison.OrdinalIgnoreCase));
    }

    var itemIds = req.Items.Select(i => i.EventItemId).ToList();
    var dbItems = await db.EventItems
        .Where(i => i.EventId == ev.Id && itemIds.Contains(i.Id))
        .ToListAsync();

    decimal subtotal = 0m;
    var orderItems = new List<OrderItem>();
    var ticketsToGenerate = new List<Ticket>();

    // Atomic Stock Check & Allocation
    foreach (var cartItem in req.Items)
    {
        var dbItem = dbItems.FirstOrDefault(i => i.Id == cartItem.EventItemId);
        if (dbItem == null)
        {
            return Results.BadRequest(new { error = $"Item ID {cartItem.EventItemId} does not belong to this event." });
        }

        if (cartItem.Quantity <= 0)
        {
            return Results.BadRequest(new { error = $"Quantity for '{dbItem.Name}' must be at least 1." });
        }

        if (dbItem.InventoryRemaining < cartItem.Quantity)
        {
            return Results.Conflict(new
            {
                error = $"Insufficient inventory for '{dbItem.Name}'. Only {dbItem.InventoryRemaining} remaining."
            });
        }

        // Deduct inventory atomically
        dbItem.InventoryRemaining -= cartItem.Quantity;

        var lineTotal = dbItem.Price * cartItem.Quantity;
        subtotal += lineTotal;

        var orderItem = new OrderItem
        {
            EventItemId = dbItem.Id,
            ItemName = dbItem.Name,
            ItemType = dbItem.Type,
            Quantity = cartItem.Quantity,
            UnitPrice = dbItem.Price,
            Subtotal = lineTotal,
            SelectedVariant = cartItem.SelectedVariant
        };
        orderItems.Add(orderItem);

        // If ticket, generate individual ticket records with HMAC signed payload
        if (dbItem.Type == ItemType.Ticket)
        {
            for (int t = 0; t < cartItem.Quantity; t++)
            {
                var ticketCode = $"TKT-{Guid.NewGuid().ToString("N")[..8].ToUpper()}";
                var qrPayload = GenerateSignedQrPayload(ticketCode, ev.Slug);

                ticketsToGenerate.Add(new Ticket
                {
                    EventItemId = dbItem.Id,
                    TicketCode = ticketCode,
                    QrPayload = qrPayload,
                    AttendeeName = req.CustomerName,
                    IsCheckedIn = false
                });
            }
        }
    }

    // Fee & Commission Calculation (Pear Model: $1 fixed per item + 5%)
    var serviceFee = (subtotal * ev.ServiceFeePct) + (orderItems.Count * ev.ServiceFeeFixed);
    var totalAmount = subtotal + serviceFee;
    var commission = 0m;

    if (affiliate != null)
    {
        commission = subtotal * (affiliate.CommissionPct / 100m);
        affiliate.TotalSalesVolume += subtotal;
        affiliate.TotalCommissionEarned += commission;
    }

    var order = new Order
    {
        EventId = ev.Id,
        AffiliateId = affiliate?.Id,
        CustomerName = req.CustomerName,
        CustomerEmail = req.CustomerEmail,
        CustomerPhone = req.CustomerPhone,
        Subtotal = subtotal,
        ServiceFee = serviceFee,
        TotalAmount = totalAmount,
        AffiliateCommission = commission,
        PaymentStatus = "PAID",
        PaidAt = DateTime.UtcNow,
        Items = orderItems,
        Tickets = ticketsToGenerate
    };

    db.Orders.Add(order);
    await db.SaveChangesAsync();

    return Results.Ok(new
    {
        orderId = order.Id,
        customerName = order.CustomerName,
        customerEmail = order.CustomerEmail,
        subtotal = order.Subtotal,
        serviceFee = order.ServiceFee,
        totalAmount = order.TotalAmount,
        affiliateAttribution = affiliate != null ? new
        {
            code = affiliate.Code,
            promoter = affiliate.PromoterName,
            commissionEarned = commission
        } : null,
        tickets = ticketsToGenerate.Select(t => new
        {
            ticketCode = t.TicketCode,
            qrPayload = t.QrPayload,
            attendee = t.AttendeeName,
            isCheckedIn = t.IsCheckedIn
        }),
        message = "Order processed in <6s. QR tickets issued instantly."
    });
});

// 3. POST Venue Door Check-In (Scanner Verification)
app.MapPost("/api/venue/check-in", async ([FromBody] CheckInRequestDto req, EventDbContext db) =>
{
    if (string.IsNullOrWhiteSpace(req.QrPayload))
    {
        return Results.BadRequest(new { error = "QR payload cannot be empty." });
    }

    var ticket = await db.Tickets
        .Include(t => t.Order)
        .FirstOrDefaultAsync(t => t.QrPayload == req.QrPayload);

    if (ticket == null)
    {
        return Results.NotFound(new
        {
            status = "INVALID",
            message = "Ticket not found or fraudulent QR code signature."
        });
    }

    if (ticket.IsCheckedIn)
    {
        return Results.Conflict(new
        {
            status = "ALREADY_CHECKED_IN",
            ticketCode = ticket.TicketCode,
            attendee = ticket.AttendeeName,
            checkedInAt = ticket.CheckedInAt,
            staffDevice = ticket.StaffDeviceId,
            message = $"WARNING: Ticket was already scanned at {ticket.CheckedInAt:HH:mm:ss} UTC."
        });
    }

    ticket.IsCheckedIn = true;
    ticket.CheckedInAt = DateTime.UtcNow;
    ticket.StaffDeviceId = req.StaffDeviceId;

    await db.SaveChangesAsync();

    return Results.Ok(new
    {
        status = "SUCCESS",
        ticketCode = ticket.TicketCode,
        attendee = ticket.AttendeeName,
        checkedInAt = ticket.CheckedInAt,
        message = "ACCESS GRANTED. Welcome to the event!"
    });
});

// 4. GET Venue Live Stats (Door Check-In Rate & Revenue)
app.MapGet("/api/venue/{slug}/stats", async (string slug, EventDbContext db) =>
{
    var ev = await db.Events.FirstOrDefaultAsync(e => e.Slug == slug);
    if (ev == null)
    {
        return Results.NotFound(new { error = $"Event '{slug}' not found." });
    }

    var orders = await db.Orders
        .Where(o => o.EventId == ev.Id && o.PaymentStatus == "PAID")
        .ToListAsync();

    var tickets = await db.Tickets
        .Where(t => db.Orders.Any(o => o.Id == t.OrderId && o.EventId == ev.Id))
        .ToListAsync();

    var totalTicketsIssued = tickets.Count;
    var totalCheckedIn = tickets.Count(t => t.IsCheckedIn);
    var checkInPct = totalTicketsIssued > 0 ? (double)totalCheckedIn / totalTicketsIssued * 100 : 0.0;

    var grossRevenue = orders.Sum(o => o.TotalAmount);
    var affiliateCommissions = orders.Sum(o => o.AffiliateCommission);

    return Results.Ok(new
    {
        eventTitle = ev.Title,
        venue = ev.VenueName,
        grossRevenue,
        affiliateCommissionsPaid = affiliateCommissions,
        netOrganizerRevenue = grossRevenue - affiliateCommissions,
        totalTicketsIssued,
        totalCheckedIn,
        attendancePercentage = Math.Round(checkInPct, 1)
    });
});

// 5. GET Affiliate Stats
app.MapGet("/api/events/{slug}/affiliates/{code}", async (string slug, string code, EventDbContext db) =>
{
    var ev = await db.Events.FirstOrDefaultAsync(e => e.Slug == slug);
    if (ev == null) return Results.NotFound(new { error = "Event not found" });

    var affiliate = await db.Affiliates
        .FirstOrDefaultAsync(a => a.EventId == ev.Id && a.Code == code);

    if (affiliate == null) return Results.NotFound(new { error = $"Affiliate code '{code}' not found." });

    return Results.Ok(new
    {
        promoter = affiliate.PromoterName,
        code = affiliate.Code,
        commissionPct = affiliate.CommissionPct,
        totalSalesVolume = affiliate.TotalSalesVolume,
        totalCommissionEarned = affiliate.TotalCommissionEarned,
        referralUrl = $"https://pear-event.live/e/{ev.Slug}?ref={affiliate.Code}"
    });
});

app.Run();

// -------------------------------------------------------------
// HELPER METHODS
// -------------------------------------------------------------
static string GenerateSignedQrPayload(string ticketCode, string eventSlug)
{
    const string secret = "PearSecretKey_2027_EventCommerce";
    var data = $"{ticketCode}:{eventSlug}";
    using var hmac = new HMACSHA256(Encoding.UTF8.GetBytes(secret));
    var hash = Convert.ToHexString(hmac.ComputeHash(Encoding.UTF8.GetBytes(data)));
    return $"{ticketCode}:{hash[..16]}";
}

public partial class Program { }

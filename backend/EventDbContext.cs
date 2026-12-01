using System;
using Microsoft.EntityFrameworkCore;
using EventCommerceApi.Models;

namespace EventCommerceApi.Data;

public class EventDbContext : DbContext
{
    public EventDbContext(DbContextOptions<EventDbContext> options) : base(options) { }

    public DbSet<Event> Events => Set<Event>();
    public DbSet<EventItem> EventItems => Set<EventItem>();
    public DbSet<Affiliate> Affiliates => Set<Affiliate>();
    public DbSet<Order> Orders => Set<Order>();
    public DbSet<OrderItem> OrderItems => Set<OrderItem>();
    public DbSet<Ticket> Tickets => Set<Ticket>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        modelBuilder.Entity<Event>()
            .HasIndex(e => e.Slug)
            .IsUnique();

        modelBuilder.Entity<Affiliate>()
            .HasIndex(a => new { a.EventId, a.Code })
            .IsUnique();

        modelBuilder.Entity<Ticket>()
            .HasIndex(t => t.TicketCode)
            .IsUnique();
    }

    public static void SeedSampleData(EventDbContext db)
    {
        if (db.Events.Any()) return;

        var sampleEvent = new Event
        {
            Id = Guid.Parse("11111111-1111-1111-1111-111111111111"),
            Title = "Sunset Beach Electronic Festival 2027",
            Slug = "sunset-festival-2027",
            Description = "The ultimate 12-hour electronic music & beach festival featuring international DJs, immersive visuals, beachside cocktails, and exclusive merch.",
            VenueName = "Echo Beach Club, Canggu, Bali",
            StartTime = DateTime.UtcNow.AddDays(45),
            ServiceFeePct = 0.05m, // 5% platform fee
            ServiceFeeFixed = 1.00m // $1 fixed fee per order item
        };

        var items = new List<EventItem>
        {
            new EventItem
            {
                Id = Guid.Parse("22222222-2222-2222-2222-222222222221"),
                EventId = sampleEvent.Id,
                Name = "VIP Sunset Deck Pass",
                Type = ItemType.Ticket,
                Price = 85.00m,
                InventoryTotal = 50,
                InventoryRemaining = 50,
                MaxPerOrder = 4,
                VariantOptions = null
            },
            new EventItem
            {
                Id = Guid.Parse("22222222-2222-2222-2222-222222222222"),
                EventId = sampleEvent.Id,
                Name = "General Admission Wave 1",
                Type = ItemType.Ticket,
                Price = 35.00m,
                InventoryTotal = 250,
                InventoryRemaining = 250,
                MaxPerOrder = 8,
                VariantOptions = null
            },
            new EventItem
            {
                Id = Guid.Parse("22222222-2222-2222-2222-222222222223"),
                EventId = sampleEvent.Id,
                Name = "Official Glow-in-the-Dark Festival Tee",
                Type = ItemType.Merch,
                Price = 28.00m,
                InventoryTotal = 150,
                InventoryRemaining = 150,
                MaxPerOrder = 5,
                VariantOptions = "S, M, L, XL, XXL"
            },
            new EventItem
            {
                Id = Guid.Parse("22222222-2222-2222-2222-222222222224"),
                EventId = sampleEvent.Id,
                Name = "Express Cocktail & Craft Beer Token 3-Pack",
                Type = ItemType.Drink,
                Price = 22.00m,
                InventoryTotal = 300,
                InventoryRemaining = 300,
                MaxPerOrder = 10,
                VariantOptions = "Cocktail, Craft Beer, Kombucha"
            },
            new EventItem
            {
                Id = Guid.Parse("22222222-2222-2222-2222-222222222225"),
                EventId = sampleEvent.Id,
                Name = "Beachfront VIP Cabana (Up to 8 Guests + Champagne)",
                Type = ItemType.Table,
                Price = 650.00m,
                InventoryTotal = 6,
                InventoryRemaining = 6,
                MaxPerOrder = 1,
                VariantOptions = "Cabana A, Cabana B, Cabana C"
            }
        };

        var affiliates = new List<Affiliate>
        {
            new Affiliate
            {
                Id = Guid.Parse("33333333-3333-3333-3333-333333333331"),
                EventId = sampleEvent.Id,
                Code = "djalex",
                PromoterName = "DJ Alex Pratama",
                PromoterEmail = "alex@sunsetbeach.live",
                CommissionPct = 12.0m // 12% affiliate commission
            },
            new Affiliate
            {
                Id = Guid.Parse("33333333-3333-3333-3333-333333333332"),
                EventId = sampleEvent.Id,
                Code = "ravebali",
                PromoterName = "Bali Rave Community",
                PromoterEmail = "info@balirave.id",
                CommissionPct = 10.0m // 10% affiliate commission
            }
        };

        db.Events.Add(sampleEvent);
        db.EventItems.AddRange(items);
        db.Affiliates.AddRange(affiliates);
        db.SaveChanges();
    }
}

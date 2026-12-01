using System;
using System.Collections.Generic;

namespace EventCommerceApi.Models;

public enum ItemType
{
    Ticket = 0,
    Merch = 1,
    Drink = 2,
    Table = 3
}

public class Event
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string Title { get; set; } = string.Empty;
    public string Slug { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public string VenueName { get; set; } = string.Empty;
    public DateTime StartTime { get; set; }
    public decimal ServiceFeePct { get; set; } = 0.05m;
    public decimal ServiceFeeFixed { get; set; } = 1.00m;
    public List<EventItem> Items { get; set; } = new();
    public List<Affiliate> Affiliates { get; set; } = new();
}

public class EventItem
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid EventId { get; set; }
    public string Name { get; set; } = string.Empty;
    public ItemType Type { get; set; }
    public decimal Price { get; set; }
    public int InventoryTotal { get; set; }
    public int InventoryRemaining { get; set; }
    public int MaxPerOrder { get; set; } = 10;
    public string? VariantOptions { get; set; }
}

public class Affiliate
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid EventId { get; set; }
    public string Code { get; set; } = string.Empty; // e.g. "djalex"
    public string PromoterName { get; set; } = string.Empty;
    public string PromoterEmail { get; set; } = string.Empty;
    public decimal CommissionPct { get; set; } = 10.0m;
    public decimal TotalSalesVolume { get; set; } = 0;
    public decimal TotalCommissionEarned { get; set; } = 0;
}

public class Order
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid EventId { get; set; }
    public Guid? AffiliateId { get; set; }
    
    public string CustomerName { get; set; } = string.Empty;
    public string CustomerEmail { get; set; } = string.Empty;
    public string CustomerPhone { get; set; } = string.Empty;

    public decimal Subtotal { get; set; }
    public decimal ServiceFee { get; set; }
    public decimal TotalAmount { get; set; }
    public decimal AffiliateCommission { get; set; }

    public string PaymentStatus { get; set; } = "PAID"; // In simulation, auto-paid
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime? PaidAt { get; set; } = DateTime.UtcNow;

    public List<OrderItem> Items { get; set; } = new();
    public List<Ticket> Tickets { get; set; } = new();
}

public class OrderItem
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid OrderId { get; set; }
    public Guid EventItemId { get; set; }
    public string ItemName { get; set; } = string.Empty;
    public ItemType ItemType { get; set; }
    public int Quantity { get; set; }
    public decimal UnitPrice { get; set; }
    public decimal Subtotal { get; set; }
    public string? SelectedVariant { get; set; }
}

public class Ticket
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid OrderId { get; set; }
    public Order? Order { get; set; }
    public Guid EventItemId { get; set; }
    public string TicketCode { get; set; } = string.Empty;
    public string QrPayload { get; set; } = string.Empty;
    public string AttendeeName { get; set; } = string.Empty;
    public bool IsCheckedIn { get; set; } = false;
    public DateTime? CheckedInAt { get; set; }
    public string? StaffDeviceId { get; set; }
}

// Request / Response DTOs
public record CheckoutItemDto(Guid EventItemId, int Quantity, string? SelectedVariant);

public record CheckoutRequestDto(
    string CustomerName,
    string CustomerEmail,
    string CustomerPhone,
    string? AffiliateRef,
    List<CheckoutItemDto> Items
);

public record CheckInRequestDto(
    string QrPayload,
    string StaffDeviceId
);

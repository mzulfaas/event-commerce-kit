enum ItemCategory { ticket, merch, drink, table }

class EventItemModel {
  final String id;
  final String name;
  final ItemCategory category;
  final double price;
  final int inventoryRemaining;
  final String? variantOptions;

  const EventItemModel({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.inventoryRemaining,
    this.variantOptions,
  });

  String get categoryIcon {
    switch (category) {
      case ItemCategory.ticket:
        return '🎟️';
      case ItemCategory.merch:
        return '👕';
      case ItemCategory.drink:
        return '🍹';
      case ItemCategory.table:
        return '🍾';
    }
  }

  String get categoryLabel {
    switch (category) {
      case ItemCategory.ticket:
        return 'Tickets';
      case ItemCategory.merch:
        return 'Merch';
      case ItemCategory.drink:
        return 'Drinks';
      case ItemCategory.table:
        return 'VIP Tables';
    }
  }
}

class CartItemModel {
  final EventItemModel item;
  int quantity;
  String? selectedVariant;

  CartItemModel({
    required this.item,
    this.quantity = 1,
    this.selectedVariant,
  });

  double get subtotal => item.price * quantity;
}

class IssuedTicket {
  final String ticketCode;
  final String qrPayload;
  final String attendeeName;
  final String itemName;
  bool isCheckedIn;
  DateTime? checkedInAt;
  String? staffDevice;

  IssuedTicket({
    required this.ticketCode,
    required this.qrPayload,
    required this.attendeeName,
    required this.itemName,
    this.isCheckedIn = false,
    this.checkedInAt,
    this.staffDevice,
  });
}

enum ScanStatus { success, alreadyCheckedIn, invalid }

class ScanResult {
  final ScanStatus status;
  final String message;
  final IssuedTicket? ticket;

  const ScanResult({
    required this.status,
    required this.message,
    this.ticket,
  });
}

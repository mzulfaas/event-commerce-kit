import 'package:flutter/foundation.dart';
import 'models.dart';

class EventProvider extends ChangeNotifier {
  final String eventTitle = 'Sunset Beach Electronic Festival 2027';
  final String venueName = 'Echo Beach Club, Canggu, Bali';
  final String eventDate = 'Saturday, Oct 16, 2027 • 4:00 PM - 4:00 AM';

  String? affiliateCode = 'djalex';
  String? promoterName = 'DJ Alex Pratama';
  double affiliateCommissionPct = 12.0;

  List<EventItemModel> items = [
    const EventItemModel(
      id: 'item-vip',
      name: 'VIP Sunset Deck Pass',
      category: ItemCategory.ticket,
      price: 85.00,
      inventoryRemaining: 50,
    ),
    const EventItemModel(
      id: 'item-ga',
      name: 'General Admission Wave 1',
      category: ItemCategory.ticket,
      price: 35.00,
      inventoryRemaining: 250,
    ),
    const EventItemModel(
      id: 'item-tee',
      name: 'Official Glow-in-the-Dark Festival Tee',
      category: ItemCategory.merch,
      price: 28.00,
      inventoryRemaining: 150,
      variantOptions: 'S, M, L, XL',
    ),
    const EventItemModel(
      id: 'item-drink',
      name: 'Express Cocktail & Craft Beer 3-Pack',
      category: ItemCategory.drink,
      price: 22.00,
      inventoryRemaining: 300,
      variantOptions: 'Cocktails, Craft Beers, Kombucha',
    ),
    const EventItemModel(
      id: 'item-cabana',
      name: 'Beachfront VIP Cabana (Up to 8 Guests)',
      category: ItemCategory.table,
      price: 650.00,
      inventoryRemaining: 6,
    ),
  ];

  final Map<String, CartItemModel> _cart = {};
  Map<String, CartItemModel> get cart => _cart;

  final List<IssuedTicket> _tickets = [
    IssuedTicket(
      ticketCode: 'TKT-VIP-8812',
      qrPayload: 'TKT-VIP-8812:SUNSET:VALID_SIG_01',
      attendeeName: 'Jessica Wijaya',
      itemName: 'VIP Sunset Deck Pass',
      isCheckedIn: false,
    ),
    IssuedTicket(
      ticketCode: 'TKT-GA-4491',
      qrPayload: 'TKT-GA-4491:SUNSET:VALID_SIG_02',
      attendeeName: 'Michael Chen',
      itemName: 'General Admission Wave 1',
      isCheckedIn: true,
      checkedInAt: DateTime.now().subtract(const Duration(minutes: 42)),
      staffDevice: 'GATE_BOUNCER_A1',
    ),
  ];
  List<IssuedTicket> get tickets => List.unmodifiable(_tickets);

  double grossRevenue = 3280.00;
  double affiliateEarnings = 393.60;

  // --- Cart Operations ---
  void addToCart(EventItemModel item, {String? variant}) {
    if (_cart.containsKey(item.id)) {
      _cart[item.id]!.quantity += 1;
    } else {
      _cart[item.id] = CartItemModel(
        item: item,
        quantity: 1,
        selectedVariant: variant,
      );
    }
    notifyListeners();
  }

  void removeFromCart(String itemId) {
    _cart.remove(itemId);
    notifyListeners();
  }

  void updateQuantity(String itemId, int delta) {
    if (!_cart.containsKey(itemId)) return;
    final newQty = _cart[itemId]!.quantity + delta;
    if (newQty <= 0) {
      _cart.remove(itemId);
    } else {
      _cart[itemId]!.quantity = newQty;
    }
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    notifyListeners();
  }

  int get totalItemCount => _cart.values.fold(0, (sum, i) => sum + i.quantity);
  double get subtotal => double.parse(_cart.values.fold(0.0, (sum, i) => sum + i.subtotal).toStringAsFixed(2));
  double get serviceFee => _cart.isEmpty ? 0.0 : double.parse(((subtotal * 0.05) + (_cart.length * 1.00)).toStringAsFixed(2));
  double get totalAmount => double.parse((subtotal + serviceFee).toStringAsFixed(2));
  double get estimatedCommission => double.parse((subtotal * (affiliateCommissionPct / 100.0)).toStringAsFixed(2));

  // --- Express 6-Second Checkout ---
  bool processCheckout({
    required String name,
    required String email,
    required String phone,
  }) {
    if (_cart.isEmpty) return false;

    // Deduct inventory
    for (final cartItem in _cart.values) {
      final idx = items.indexWhere((it) => it.id == cartItem.item.id);
      if (idx != -1) {
        final current = items[idx];
        items[idx] = EventItemModel(
          id: current.id,
          name: current.name,
          category: current.category,
          price: current.price,
          inventoryRemaining: (current.inventoryRemaining - cartItem.quantity).clamp(0, 9999),
          variantOptions: current.variantOptions,
        );
      }

      // If tickets, generate issued tickets
      if (cartItem.item.category == ItemCategory.ticket) {
        for (int i = 0; i < cartItem.quantity; i++) {
          final code = 'TKT-${(1000 + _tickets.length + 1)}';
          _tickets.add(
            IssuedTicket(
              ticketCode: code,
              qrPayload: '$code:SUNSET:VALID_SIG',
              attendeeName: name,
              itemName: cartItem.item.name,
              isCheckedIn: false,
            ),
          );
        }
      }
    }

    grossRevenue += totalAmount;
    affiliateEarnings += estimatedCommission;

    clearCart();
    notifyListeners();
    return true;
  }

  // --- Door Scanner Verification ---
  ScanResult scanQrPayload(String rawPayload, {String staffDeviceId = 'GATE_PHONE_01'}) {
    final cleanPayload = rawPayload.trim();
    final match = _tickets.cast<IssuedTicket?>().firstWhere(
      (t) => t?.qrPayload == cleanPayload || t?.ticketCode == cleanPayload,
      orElse: () => null,
    );

    if (match == null) {
      return const ScanResult(
        status: ScanStatus.invalid,
        message: 'INVALID TICKET: Signature does not match or code not found.',
      );
    }

    if (match.isCheckedIn) {
      final timeStr = match.checkedInAt != null
          ? '${match.checkedInAt!.hour.toString().padLeft(2, '0')}:${match.checkedInAt!.minute.toString().padLeft(2, '0')}'
          : 'earlier';
      return ScanResult(
        status: ScanStatus.alreadyCheckedIn,
        message: 'WARNING: Already scanned at $timeStr by ${match.staffDevice ?? "staff"}!',
        ticket: match,
      );
    }

    // Success check-in
    match.isCheckedIn = true;
    match.checkedInAt = DateTime.now();
    match.staffDevice = staffDeviceId;
    notifyListeners();

    return ScanResult(
      status: ScanStatus.success,
      message: 'ACCESS GRANTED: Welcome, ${match.attendeeName}!',
      ticket: match,
    );
  }

  int get totalTicketsIssued => _tickets.length;
  int get totalCheckedIn => _tickets.where((t) => t.isCheckedIn).length;
  double get attendancePercentage =>
      totalTicketsIssued > 0 ? (totalCheckedIn / totalTicketsIssued) * 100.0 : 0.0;
}

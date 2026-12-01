import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:venue_app/event_provider.dart';
import 'package:venue_app/main.dart';
import 'package:venue_app/models.dart';

void main() {
  group('EventProvider Business Logic Tests', () {
    late EventProvider provider;

    setUp(() {
      provider = EventProvider();
    });

    test('Initial state loads items and sample tickets', () {
      expect(provider.items.length, 5);
      expect(provider.tickets.length, 2);
      expect(provider.affiliateCode, 'djalex');
      expect(provider.affiliateCommissionPct, 12.0);
    });

    test('Cart arithmetic, fee calculation, and commission math are exact', () {
      final vipPass = provider.items.firstWhere((i) => i.id == 'item-vip'); // $85
      final tee = provider.items.firstWhere((i) => i.id == 'item-tee'); // $28

      provider.addToCart(vipPass); // 1x $85
      provider.addToCart(vipPass); // 2x $85 = $170
      provider.addToCart(tee);     // 1x $28 = $28

      expect(provider.totalItemCount, 3);
      expect(provider.subtotal, 198.00);

      // Fee: (198 * 0.05 = 9.90) + (2 items * $1 = $2.00) = $11.90
      expect(provider.serviceFee, 11.90);
      expect(provider.totalAmount, 209.90);

      // Affiliate 12% on subtotal: 198 * 0.12 = 23.76
      expect(provider.estimatedCommission, 23.76);
    });

    test('Express checkout deducts stock, issues QR tickets, and clears cart', () {
      final vipPass = provider.items.firstWhere((i) => i.id == 'item-vip');
      final initialStock = vipPass.inventoryRemaining;
      final initialTickets = provider.tickets.length;

      provider.addToCart(vipPass);
      provider.addToCart(vipPass); // 2 tickets

      final success = provider.processCheckout(
        name: 'Budi Hartono',
        email: 'budi@example.com',
        phone: '+62811223344',
      );

      expect(success, isTrue);
      expect(provider.cart.isEmpty, isTrue);
      expect(provider.items.firstWhere((i) => i.id == 'item-vip').inventoryRemaining, initialStock - 2);
      expect(provider.tickets.length, initialTickets + 2);

      // Check newly issued ticket
      final newTicket = provider.tickets.last;
      expect(newTicket.attendeeName, 'Budi Hartono');
      expect(newTicket.isCheckedIn, isFalse);
      expect(newTicket.qrPayload, contains('SUNSET:VALID_SIG'));
    });

    test('Door scanner grants access on 1st scan, prevents duplicate on 2nd scan, rejects fake QR', () {
      final unenteredTicket = provider.tickets.firstWhere((t) => !t.isCheckedIn);
      final rawPayload = unenteredTicket.qrPayload;

      // 1st Scan: Should succeed
      final res1 = provider.scanQrPayload(rawPayload, staffDeviceId: 'BOUNCER_PHONE_A');
      expect(res1.status, ScanStatus.success);
      expect(res1.message, contains('ACCESS GRANTED'));
      expect(unenteredTicket.isCheckedIn, isTrue);
      expect(unenteredTicket.staffDevice, 'BOUNCER_PHONE_A');

      // 2nd Scan: Must flag as already checked in
      final res2 = provider.scanQrPayload(rawPayload, staffDeviceId: 'BOUNCER_PHONE_B');
      expect(res2.status, ScanStatus.alreadyCheckedIn);
      expect(res2.message, contains('WARNING: Already scanned'));

      // Fake QR Scan: Must reject
      final resFake = provider.scanQrPayload('FAKE_FORGED_PAYLOAD');
      expect(resFake.status, ScanStatus.invalid);
      expect(resFake.message, contains('INVALID TICKET'));
    });
  });

  group('Flutter Venue & Event UI Widget Tests', () {
    testWidgets('Full UI Navigation, Cart Adding, and Tab Switching Test', (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => EventProvider(),
          child: const EventCommerceApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Verify Event Store renders hero header and item cards
      expect(find.text('Sunset Beach Electronic Festival 2027'), findsOneWidget);
      expect(find.text('VIP Sunset Deck Pass'), findsOneWidget);
      expect(find.text('Referred by DJ Alex Pratama'), findsOneWidget);

      // 2. Add VIP ticket to cart
      final addButton = find.widgetWithText(FilledButton, 'Add').first;
      await tester.tap(addButton);
      await tester.pumpAndSettle();

      // 3. Verify bottom checkout bar appears
      expect(find.text('1 items selected'), findsOneWidget);
      expect(find.text('6s Express Pay'), findsOneWidget);

      // 4. Switch to Door Scanner tab
      await tester.tap(find.byIcon(Icons.qr_code_scanner_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Door Scanner & Check-In'), findsOneWidget);
      expect(find.text('Point camera at attendee QR ticket'), findsOneWidget);

      // 5. Switch to Live Stats tab
      await tester.tap(find.byIcon(Icons.bar_chart_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Live Venue Metrics'), findsOneWidget);
      expect(find.text('Gross Sales'), findsOneWidget);
      expect(find.text('Attendance'), findsOneWidget);
      expect(find.text('Door Check-In Audit Log'), findsOneWidget);
    });
  });
}

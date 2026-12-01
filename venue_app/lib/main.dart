import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'event_provider.dart';
import 'models.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => EventProvider(),
      child: const EventCommerceApp(),
    ),
  );
}

class EventCommerceApp extends StatelessWidget {
  const EventCommerceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EventCommerce Kit',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C5CE7),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF0F0F1A),
        cardTheme: CardThemeData(
          color: const Color(0xFF1A1A2E),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.white.withOpacity(0.08)),
          ),
        ),
      ),
      home: const MainNavigationScreen(),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    EventStoreScreen(),
    DoorScannerScreen(),
    VenueStatsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        backgroundColor: const Color(0xFF141424),
        indicatorColor: const Color(0xFF6C5CE7).withOpacity(0.3),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined),
            selectedIcon: Icon(Icons.shopping_bag, color: Color(0xFFA29BFE)),
            label: 'Event Store',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_scanner_outlined),
            selectedIcon: Icon(Icons.qr_code_scanner, color: Color(0xFFA29BFE)),
            label: 'Door Scanner',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart, color: Color(0xFFA29BFE)),
            label: 'Live Stats',
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------
// SCREEN 1: 6-SECOND EXPRESS EVENT STORE
// -------------------------------------------------------------
class EventStoreScreen extends StatefulWidget {
  const EventStoreScreen({super.key});

  @override
  State<EventStoreScreen> createState() => _EventStoreScreenState();
}

class _EventStoreScreenState extends State<EventStoreScreen> {
  ItemCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EventProvider>();
    final filteredItems = _selectedCategory == null
        ? provider.items
        : provider.items.where((i) => i.category == _selectedCategory).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF6C5CE7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text('PEAR KIT', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 1.2)),
            ),
            const SizedBox(width: 8),
            const Text('Event Checkout', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart_outlined),
                onPressed: () => _openCartSheet(context),
              ),
              if (provider.totalItemCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFF7675),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${provider.totalItemCount}',
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          // Event Hero Header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF00B894).withOpacity(0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text('LIVE EVENT', style: TextStyle(color: Color(0xFF00B894), fontSize: 11, fontWeight: FontWeight.bold)),
                          ),
                          const Spacer(),
                          const Icon(Icons.bolt, color: Color(0xFFFDCB6E), size: 16),
                          const Text('6s Express Checkout', style: TextStyle(color: Color(0xFFFDCB6E), fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(provider.eventTitle, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 14, color: Colors.white70),
                          const SizedBox(width: 4),
                          Text(provider.venueName, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today_outlined, size: 14, color: Colors.white70),
                          const SizedBox(width: 4),
                          Text(provider.eventDate, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                        ],
                      ),
                      if (provider.promoterName != null) ...[
                        const Divider(height: 24, color: Colors.white12),
                        Row(
                          children: [
                            const CircleAvatar(radius: 12, backgroundColor: Color(0xFF6C5CE7), child: Icon(Icons.person, size: 14, color: Colors.white)),
                            const SizedBox(width: 8),
                            Text('Referred by ${provider.promoterName}', style: const TextStyle(fontSize: 12, color: Color(0xFFA29BFE), fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Category Chips Filter
          SliverToBoxAdapter(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  _buildCategoryChip('All Items', null),
                  _buildCategoryChip('🎟️ Tickets', ItemCategory.ticket),
                  _buildCategoryChip('👕 Merch', ItemCategory.merch),
                  _buildCategoryChip('🍹 Drinks', ItemCategory.drink),
                  _buildCategoryChip('🍾 Tables', ItemCategory.table),
                ],
              ),
            ),
          ),

          // Items List
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final item = filteredItems[index];
                  final inCart = provider.cart.containsKey(item.id);
                  final qty = inCart ? provider.cart[item.id]!.quantity : 0;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFF6C5CE7).withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Text(item.categoryIcon, style: const TextStyle(fontSize: 22)),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Text('\$${item.price.toStringAsFixed(2)}', style: const TextStyle(color: Color(0xFF00B894), fontWeight: FontWeight.w900, fontSize: 16)),
                                    const SizedBox(width: 10),
                                    Text('${item.inventoryRemaining} left', style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (qty == 0)
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF6C5CE7),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: item.inventoryRemaining > 0 ? () => provider.addToCart(item) : null,
                              child: Text(item.inventoryRemaining > 0 ? 'Add' : 'Sold Out'),
                            )
                          else
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline, size: 22),
                                  onPressed: () => provider.updateQuantity(item.id, -1),
                                ),
                                Text('$qty', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline, size: 22),
                                  onPressed: () => provider.updateQuantity(item.id, 1),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  );
                },
                childCount: filteredItems.length,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: provider.totalItemCount > 0
          ? Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Color(0xFF141424),
                border: Border(top: BorderSide(color: Colors.white12)),
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${provider.totalItemCount} items selected', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                        Text('\$${provider.totalAmount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: Color(0xFF00B894))),
                      ],
                    ),
                    const Spacer(),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF6C5CE7),
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.bolt, color: Color(0xFFFDCB6E)),
                      label: const Text('6s Express Pay', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      onPressed: () => _openCartSheet(context),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildCategoryChip(String label, ItemCategory? category) {
    final isSelected = _selectedCategory == category;
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => setState(() => _selectedCategory = category),
        backgroundColor: const Color(0xFF1A1A2E),
        selectedColor: const Color(0xFF6C5CE7).withOpacity(0.3),
        labelStyle: TextStyle(
          color: isSelected ? const Color(0xFFA29BFE) : Colors.white70,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        side: BorderSide(color: isSelected ? const Color(0xFF6C5CE7) : Colors.white10),
      ),
    );
  }

  void _openCartSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1A1A2E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => const ExpressCheckoutSheet(),
    );
  }
}

// -------------------------------------------------------------
// EXPRESS CHECKOUT BOTTOM SHEET (6-SECOND ZERO-LOGIN FLOW)
// -------------------------------------------------------------
class ExpressCheckoutSheet extends StatefulWidget {
  const ExpressCheckoutSheet({super.key});

  @override
  State<ExpressCheckoutSheet> createState() => _ExpressCheckoutSheetState();
}

class _ExpressCheckoutSheetState extends State<ExpressCheckoutSheet> {
  final _nameController = TextEditingController(text: 'Rizky Ramadan');
  final _emailController = TextEditingController(text: 'rizky@gmail.com');
  final _phoneController = TextEditingController(text: '+628123456789');
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EventProvider>();

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 20,
        right: 20,
        top: 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.bolt, color: Color(0xFFFDCB6E)),
                const SizedBox(width: 8),
                const Text('6-Second Express Checkout', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const Text('No account needed. Instant QR ticket delivery.', style: TextStyle(color: Colors.white60, fontSize: 13)),
            const Divider(height: 24, color: Colors.white12),

            // Cart Items Summary
            ...provider.cart.values.map(
              (ci) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Row(
                  children: [
                    Text('${ci.quantity}x ', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFA29BFE))),
                    Expanded(child: Text(ci.item.name, overflow: TextOverflow.ellipsis)),
                    Text('\$${ci.subtotal.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(10)),
              child: Column(
                children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('Subtotal:', style: TextStyle(color: Colors.white70)),
                    Text('\$${provider.subtotal.toStringAsFixed(2)}'),
                  ]),
                  const SizedBox(height: 4),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('Service & Platform Fee:', style: TextStyle(color: Colors.white70)),
                    Text('\$${provider.serviceFee.toStringAsFixed(2)}'),
                  ]),
                  const Divider(color: Colors.white12),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('Total Amount:', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('\$${provider.totalAmount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF00B894), fontSize: 17)),
                  ]),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Express Contact Fields
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Full Name',
                filled: true,
                fillColor: Colors.black12,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _emailController,
              decoration: InputDecoration(
                labelText: 'Email Address (QR ticket sent here)',
                filled: true,
                fillColor: Colors.black12,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _phoneController,
              decoration: InputDecoration(
                labelText: 'WhatsApp Phone Number',
                filled: true,
                fillColor: Colors.black12,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF00B894),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _isProcessing ? null : () => _executePayment(context, provider),
                child: _isProcessing
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Complete & Issue QR Tickets Now', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _executePayment(BuildContext context, EventProvider provider) async {
    setState(() => _isProcessing = true);
    await Future.delayed(const Duration(milliseconds: 600)); // Simulate instant payment

    final success = provider.processCheckout(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
    );

    if (mounted) {
      setState(() => _isProcessing = false);
      Navigator.pop(context);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFF00B894),
            content: Text('🎉 Payment Successful! Your QR tickets are ready in Door Scanner!'),
          ),
        );
      }
    }
  }
}

// -------------------------------------------------------------
// SCREEN 2: VENUE DOOR SCANNER & TICKET VALIDATOR
// -------------------------------------------------------------
class DoorScannerScreen extends StatefulWidget {
  const DoorScannerScreen({super.key});

  @override
  State<DoorScannerScreen> createState() => _DoorScannerScreenState();
}

class _DoorScannerScreenState extends State<DoorScannerScreen> {
  final _inputController = TextEditingController();
  ScanResult? _lastScan;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EventProvider>();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Door Scanner & Check-In', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Scanner Viewfinder Mockup
            Container(
              height: 220,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.black45,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF6C5CE7), width: 2),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(Icons.qr_code_scanner, size: 80, color: Colors.white24),
                  Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFF00B894), width: 2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  const Positioned(
                    bottom: 16,
                    child: Text('Point camera at attendee QR ticket', style: TextStyle(color: Colors.white70, fontSize: 13)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Scan Result Banner
            if (_lastScan != null) _buildScanResultBanner(_lastScan!),
            const SizedBox(height: 16),

            // Quick QR Simulator / Manual Code Entry
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Simulator & Manual Gate Entry', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _inputController,
                            decoration: const InputDecoration(
                              hintText: 'Enter ticket code or QR payload',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: () {
                            if (_inputController.text.trim().isNotEmpty) {
                              setState(() {
                                _lastScan = provider.scanQrPayload(_inputController.text.trim());
                              });
                            }
                          },
                          child: const Text('Scan'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text('Or tap an issued ticket below to test:', style: TextStyle(fontSize: 12, color: Colors.white54)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: provider.tickets.map((t) {
                        return ActionChip(
                          avatar: Icon(
                            t.isCheckedIn ? Icons.check_circle : Icons.qr_code,
                            size: 16,
                            color: t.isCheckedIn ? const Color(0xFF00B894) : const Color(0xFFA29BFE),
                          ),
                          label: Text('${t.ticketCode} (${t.attendeeName.split(" ").first})'),
                          onPressed: () {
                            setState(() {
                              _lastScan = provider.scanQrPayload(t.qrPayload);
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScanResultBanner(ScanResult result) {
    Color bg;
    Color border;
    IconData icon;

    switch (result.status) {
      case ScanStatus.success:
        bg = const Color(0xFF00B894).withOpacity(0.2);
        border = const Color(0xFF00B894);
        icon = Icons.check_circle_outline;
        break;
      case ScanStatus.alreadyCheckedIn:
        bg = const Color(0xFFFF7675).withOpacity(0.25);
        border = const Color(0xFFFF7675);
        icon = Icons.warning_amber_rounded;
        break;
      case ScanStatus.invalid:
        bg = const Color(0xFFFDCB6E).withOpacity(0.2);
        border = const Color(0xFFFDCB6E);
        icon = Icons.error_outline;
        break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: 2),
      ),
      child: Row(
        children: [
          Icon(icon, color: border, size: 36),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.status == ScanStatus.success
                      ? 'ACCESS GRANTED'
                      : result.status == ScanStatus.alreadyCheckedIn
                          ? 'ALREADY CHECKED IN'
                          : 'INVALID TICKET',
                  style: TextStyle(fontWeight: FontWeight.w900, color: border, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(result.message, style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------
// SCREEN 3: LIVE VENUE STATS (KPI & AUDIT DASHBOARD)
// -------------------------------------------------------------
class VenueStatsScreen extends StatelessWidget {
  const VenueStatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EventProvider>();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Live Venue Metrics', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // KPI Grid
            Row(
              children: [
                Expanded(child: _buildMetricCard('Gross Sales', '\$${provider.grossRevenue.toStringAsFixed(2)}', const Color(0xFF00B894), Icons.monetization_on)),
                const SizedBox(width: 12),
                Expanded(child: _buildMetricCard('Attendance', '${provider.attendancePercentage.toStringAsFixed(1)}%', const Color(0xFF6C5CE7), Icons.people)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _buildMetricCard('Checked In', '${provider.totalCheckedIn} / ${provider.totalTicketsIssued}', const Color(0xFF0984E3), Icons.door_front_door)),
                const SizedBox(width: 12),
                Expanded(child: _buildMetricCard('Affiliate Payout', '\$${provider.affiliateEarnings.toStringAsFixed(2)}', const Color(0xFFFDCB6E), Icons.handshake)),
              ],
            ),
            const SizedBox(height: 20),

            // Attendee Guest List Audit
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Door Check-In Audit Log', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 12),
                    ...provider.tickets.map((t) {
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: t.isCheckedIn ? const Color(0xFF00B894) : Colors.white12,
                          child: Icon(t.isCheckedIn ? Icons.check : Icons.access_time, size: 18, color: Colors.white),
                        ),
                        title: Text(t.attendeeName, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${t.ticketCode} • ${t.itemName}', style: const TextStyle(fontSize: 12, color: Colors.white60)),
                        trailing: Text(
                          t.isCheckedIn ? 'ENTERED' : 'PENDING',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: t.isCheckedIn ? const Color(0xFF00B894) : Colors.white38,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, Color color, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(color: Colors.white60, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 10),
            Text(value, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: color)),
          ],
        ),
      ),
    );
  }
}

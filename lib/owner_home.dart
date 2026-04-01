import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:turfio/owner_booking_details.dart';
import 'package:turfio/owner_manual_booking.dart';
import 'package:turfio/auth_service.dart';
import 'package:turfio/features/bookings/domain/booking_model.dart';
import 'package:turfio/owner_turfs.dart';
import 'package:turfio/owner_finance.dart';
import 'package:turfio/owner_profile.dart';
import 'package:turfio/owner_notifications.dart';

class OwnerHomeScreen extends StatefulWidget {
  const OwnerHomeScreen({super.key});

  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _tabs = [
    const OwnerDashboardTab(),
    const OwnerTurfsScreen(),
    const OwnerFinanceScreen(),
    const OwnerProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _tabs[_currentIndex],
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32),
            boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 20, offset: Offset(0, 5))],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: BottomNavigationBar(
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.white,
              elevation: 0,
              currentIndex: _currentIndex,
              showSelectedLabels: false,
              showUnselectedLabels: false,
              onTap: (index) => setState(() => _currentIndex = index),
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.dashboard_outlined),
                  activeIcon: Icon(Icons.dashboard),
                  label: 'Dashboard',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.storefront_outlined),
                  activeIcon: Icon(Icons.storefront),
                  label: 'My Turfs',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.account_balance_wallet_outlined),
                  activeIcon: Icon(Icons.account_balance_wallet),
                  label: 'Finance',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person_outline),
                  activeIcon: Icon(Icons.person),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class OwnerDashboardTab extends StatefulWidget {
  const OwnerDashboardTab({super.key});

  @override
  State<OwnerDashboardTab> createState() => _OwnerDashboardTabState();
}

class _OwnerDashboardTabState extends State<OwnerDashboardTab> {
  String _statusFilter = 'All';

  Future<void> _addManualBooking(BuildContext context) async {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const OwnerManualBookingScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Overview', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(icon: Icon(Icons.notifications_none, color: theme.colorScheme.primary), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OwnerNotificationsScreen()))),
          IconButton(icon: const Icon(Icons.logout, color: Colors.redAccent), onPressed: () => AuthService().signOut()),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showModalBottomSheet(context: context, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))), builder: (ctx) {
            return SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 16),
                  Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
                  const SizedBox(height: 16),
                  ListTile(
                    leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.blue.shade50, shape: BoxShape.circle), child: Icon(Icons.add, color: Colors.blue.shade700)),
                    title: const Text('Add Manual Booking', style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: const Text('For walk-in cash customers'),
                    onTap: () { 
                      Navigator.pop(ctx);
                      _addManualBooking(context);
                    },
                  ),
                  ListTile(
                    leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.orange.shade50, shape: BoxShape.circle), child: Icon(Icons.block, color: Colors.orange.shade700)),
                    title: const Text('Quick Block Slot', style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: const Text('For emergency maintenance'),
                    onTap: () { 
                      Navigator.pop(ctx); 
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Maintenance Block feature coming soon'))); 
                    },
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          });
        },
        backgroundColor: theme.colorScheme.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('bookings').where('ownerId', isEqualTo: user.uid).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

          final allBookings = snapshot.data?.docs.map((doc) => BookingModel.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList() ?? [];
          allBookings.sort((a, b) => a.startTime.compareTo(b.startTime));

          // Revenue Calculation (Today Only)
          final today = DateTime.now();
          final todaysRevenue = allBookings.where((b) => (b.status == 'confirmed' || b.status == 'checked-in') && b.startTime.year == today.year && b.startTime.month == today.month && b.startTime.day == today.day).fold(0.0, (total, item) => total + item.totalPrice);

          var filteredBookings = allBookings;
          if (_statusFilter == 'Pending') {
            filteredBookings = filteredBookings.where((b) => b.status == 'cancellation_pending' || b.status == 'confirmed').toList();
          } else if (_statusFilter == 'Arrived') {
            filteredBookings = filteredBookings.where((b) => b.status == 'checked-in').toList();
          } else if (_statusFilter == 'Cancelled') {
            filteredBookings = filteredBookings.where((b) => b.status == 'cancelled').toList();
          }

          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Welcome back, Host!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 10, offset: Offset(0, 4))]),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("Today's Revenue", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 8),
                            Text('₹${todaysRevenue.toInt()}', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance.collection('turfs').where('ownerId', isEqualTo: user.uid).snapshots(),
                        builder: (context, turfSnap) {
                          final turfCount = turfSnap.data?.docs.length ?? 0;
                          return Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 10, offset: Offset(0, 4))]),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text("Active Turfs", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600)),
                                const SizedBox(height: 8),
                                Text('$turfCount', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
                              ],
                            ),
                          );
                        }
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                const Text('Live Activity Feed', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['All', 'Pending', 'Arrived', 'Cancelled'].map((f) {
                      final isSelected = _statusFilter == f;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: FilterChip(
                          label: Text(f, style: TextStyle(color: isSelected ? theme.colorScheme.primary : Colors.black87, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                          selected: isSelected,
                          onSelected: (v) => setState(() => _statusFilter = f),
                          selectedColor: theme.colorScheme.primary.withAlpha(30),
                          checkmarkColor: theme.colorScheme.primary,
                          backgroundColor: Colors.white,
                          side: BorderSide(color: isSelected ? theme.colorScheme.primary : Colors.grey.shade300),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),
                
                Expanded(
                  child: filteredBookings.isEmpty
                      ? const Center(child: Text('No bookings match this filter.', style: TextStyle(color: Colors.grey)))
                      : ListView.builder(
                          itemCount: filteredBookings.length,
                          itemBuilder: (context, index) {
                            final booking = filteredBookings[index];
                            final startStr = DateFormat('MMM d, h:mm a').format(booking.startTime);
                            final endStr = DateFormat('h:mm a').format(booking.endTime);
                            
                            return GestureDetector(
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => OwnerBookingDetailsScreen(booking: booking))),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: const [BoxShadow(color: Color(0x05000000), blurRadius: 8, offset: Offset(0, 2))],
                                ),
                                child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.primary.withAlpha(20),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(Icons.sports_soccer, color: theme.colorScheme.primary),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('${booking.userName} • ${booking.userPhone}', style: const TextStyle(fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                                        const SizedBox(height: 4),
                                        Text('$startStr - $endStr', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                                        const SizedBox(height: 2),
                                        Text(booking.turfName, style: TextStyle(color: theme.colorScheme.primary, fontSize: 12, fontWeight: FontWeight.w600)),
                                      ],
                                    ),
                                  ),
                                  if (booking.status == 'confirmed')
                                    ElevatedButton(
                                      onPressed: () {
                                        FirebaseFirestore.instance.collection('bookings').doc(booking.id).update({'status': 'checked-in'});
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green.shade50,
                                        foregroundColor: Colors.green.shade700,
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      ),
                                      child: const Text('Check-in Player', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                    )
                                  else if (booking.status == 'cancellation_pending')
                                    Row(
                                      children: [
                                        ElevatedButton(
                                          onPressed: () => FirebaseFirestore.instance.collection('bookings').doc(booking.id).update({'status': 'cancelled'}),
                                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade50, foregroundColor: Colors.red.shade700, elevation: 0, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                                          child: const Text('Approve Refund', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                        ),
                                        const SizedBox(width: 8),
                                        ElevatedButton(
                                          onPressed: () => FirebaseFirestore.instance.collection('bookings').doc(booking.id).update({'status': 'confirmed'}),
                                          style: ElevatedButton.styleFrom(backgroundColor: Colors.grey.shade100, foregroundColor: Colors.grey.shade700, elevation: 0, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                                          child: const Text('Reject', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                        ),
                                      ],
                                    )
                                  else
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(20)),
                                      child: Text(booking.status.toUpperCase(), style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                                    ),
                                ],
                              ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

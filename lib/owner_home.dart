import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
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

class OwnerDashboardTab extends StatelessWidget {
  const OwnerDashboardTab({super.key});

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
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('bookings').where('ownerId', isEqualTo: user.uid).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

          final allBookings = snapshot.data?.docs.map((doc) => BookingModel.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList() ?? [];
          allBookings.sort((a, b) => a.startTime.compareTo(b.startTime));

          // Revenue Calculation (Today Only)
          final today = DateTime.now();
          final todaysRevenue = allBookings.where((b) => (b.status == 'confirmed' || b.status == 'checked-in') && b.startTime.year == today.year && b.startTime.month == today.month && b.startTime.day == today.day).fold(0.0, (total, item) => total + item.totalPrice);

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
                const SizedBox(height: 16),
                
                Expanded(
                  child: allBookings.isEmpty
                      ? const Center(child: Text('No bookings yet.', style: TextStyle(color: Colors.grey)))
                      : ListView.builder(
                          itemCount: allBookings.length,
                          itemBuilder: (context, index) {
                            final booking = allBookings[index];
                            final startStr = DateFormat('MMM d, h:mm a').format(booking.startTime);
                            final endStr = DateFormat('h:mm a').format(booking.endTime);
                            
                            return Container(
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
                                        Text(booking.userEmail, style: const TextStyle(fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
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

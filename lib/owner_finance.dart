import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:turfio/features/bookings/domain/booking_model.dart';

class OwnerFinanceScreen extends StatelessWidget {
  const OwnerFinanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox();

    const monthlyTarget = 50000.0;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Financial Ledger', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('bookings').where('ownerId', isEqualTo: user.uid).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

          final allBookings = snapshot.data?.docs.map((doc) => BookingModel.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList() ?? [];
          final validBookings = allBookings.where((b) => b.status == 'confirmed' || b.status == 'checked-in' || b.status == 'completed').toList();
          validBookings.sort((a, b) => b.startTime.compareTo(a.startTime));
          
          final totalRevenue = validBookings.fold(0.0, (total, item) => total + item.totalPrice);
          final progress = (totalRevenue / monthlyTarget).clamp(0.0, 1.0);

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(24), boxShadow: const [BoxShadow(color: Color(0x2A0F172A), blurRadius: 20, offset: Offset(0, 10))]),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Total Cumulative Revenue', style: TextStyle(color: Colors.white70, fontSize: 16)),
                            const SizedBox(height: 8),
                            Text('₹${totalRevenue.toInt()}', style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Builder(builder: (ctx) {
                        final now = DateTime.now();
                        final thisMonth = validBookings.where((b) => b.startTime.year == now.year && b.startTime.month == now.month).toList();
                        final thisMonthRevenue = thisMonth.fold(0.0, (val, item) => val + item.totalPrice);
                        final monthProgress = (thisMonthRevenue / monthlyTarget).clamp(0.0, 1.0);
                        
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 20, offset: Offset(0, 4))]),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('This Month', style: TextStyle(color: Colors.grey, fontSize: 16, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 8),
                              Text('₹${thisMonthRevenue.toInt()}', style: TextStyle(color: theme.colorScheme.primary, fontSize: 32, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 24),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Monthly Target', style: TextStyle(fontWeight: FontWeight.bold)),
                                  Text('₹${monthlyTarget.toInt()}', style: const TextStyle(color: Colors.grey)),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: monthProgress,
                                  backgroundColor: Colors.grey.shade100,
                                  valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
                                  minHeight: 10,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 48),
                      const Text("Today's Ledger Feed", style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
              if (validBookings.isEmpty)
                const SliverFillRemaining(
                  child: Center(child: Padding(padding: EdgeInsets.all(32.0), child: Text('No cleared financial transactions yet.', style: TextStyle(color: Colors.grey)))),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final booking = validBookings[index];
                      final dateStr = DateFormat('MMM d • h:mm a').format(booking.startTime);
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200), boxShadow: const [BoxShadow(color: Color(0x02000000), blurRadius: 10)]),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(color: theme.colorScheme.primary.withAlpha(20), shape: BoxShape.circle),
                                child: Icon(Icons.receipt_long, color: theme.colorScheme.primary, size: 20),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(booking.userEmail, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15), overflow: TextOverflow.ellipsis),
                                    const SizedBox(height: 4),
                                    Text(dateStr, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(8)),
                                      child: Text(booking.status.toUpperCase(), style: TextStyle(color: Colors.green.shade700, fontSize: 10, fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                ),
                              ),
                              Text('+ ₹${booking.totalPrice.toInt()}', style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w900, fontSize: 16)),
                            ],
                          ),
                        ),
                      );
                    },
                    childCount: validBookings.length,
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          );
        },
      ),
    );
  }
}

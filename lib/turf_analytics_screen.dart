import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:turfio/features/home/domain/turf_model.dart';
import 'package:turfio/features/bookings/domain/booking_model.dart';

class TurfAnalyticsScreen extends StatelessWidget {
  final TurfModel turf;
  const TurfAnalyticsScreen({super.key, required this.turf});

  Future<void> _blockMaintenanceSlot(BuildContext context) async {
    await FirebaseFirestore.instance.collection('bookings').add({
      'id': '',
      'turfId': turf.id,
      'turfName': turf.name,
      'ownerId': turf.ownerId,
      'userId': 'MAINTENANCE',
      'userEmail': 'SYSTEM',
      'status': 'maintenance',
      'startTime': Timestamp.fromDate(DateTime.now()),
      'endTime': Timestamp.fromDate(DateTime.now().add(const Duration(hours: 2))),
      'totalPrice': 0.0,
      'cancellationWindowHours': 0,
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Maintenance block successfully engaged.'), backgroundColor: Colors.orange));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(turf.name, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('bookings').where('turfId', isEqualTo: turf.id).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final allBookings = snapshot.data!.docs.map((doc) => BookingModel.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList();
          final valid = allBookings.where((b) => b.status == 'confirmed' || b.status == 'checked-in' || b.status == 'completed').toList();
          
          final totalRevenue = valid.fold(0.0, (total, item) => total + item.totalPrice);
          final totalBookings = valid.length;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.network(turf.imageUrl, height: 200, width: double.infinity, fit: BoxFit.cover, errorBuilder: (c,e,s) => Container(height: 200, color: Colors.grey.shade300)),
                ),
                const SizedBox(height: 32),
                const Text('Analytics Deep-Dive', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildStatCard('Total Volume', '$totalBookings', Icons.analytics),
                    const SizedBox(width: 16),
                    _buildStatCard('Gross Yield', '₹${totalRevenue.toInt()}', Icons.payments, theme: theme),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildStatCard('Facility Rating', '${turf.rating} ★', Icons.star, isHalf: true),
                  ],
                ),
                const SizedBox(height: 48),
                const Text('Slot Management Controls', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 20, offset: Offset(0, 4))]),
                  child: Column(
                    children: [
                      const Icon(Icons.build_circle_outlined, size: 48, color: Colors.orange),
                      const SizedBox(height: 16),
                      const Text('Quick-Block Engine', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      const Text('Instantly remove the exact upcoming 2 hours from the global marketplace to handle emergency field repairs.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => _blockMaintenanceSlot(context),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade50, foregroundColor: Colors.orange.shade800, elevation: 0, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                          child: const Text('Dispatch Maintenance Block', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 64),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, {ThemeData? theme, bool isHalf = false}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 10, offset: Offset(0, 4))]),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme != null ? theme.colorScheme.primary : Colors.grey, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(title, style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w600, fontSize: 13), overflow: TextOverflow.ellipsis)),
              ],
            ),
            const SizedBox(height: 16),
            Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: theme != null ? theme.colorScheme.primary : Colors.black)),
          ],
        ),
      ),
    );
  }
}

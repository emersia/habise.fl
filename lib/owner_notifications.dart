import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OwnerNotificationsScreen extends StatelessWidget {
  const OwnerNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Scaffold();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Notification Center', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('bookings')
          .where('ownerId', isEqualTo: user.uid)
          .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final bookings = snapshot.data!.docs;
          final sorted = bookings.toList()..sort((a,b) {
            final aTime = (a.data() as Map<String, dynamic>)['startTime'] as Timestamp;
            final bTime = (b.data() as Map<String, dynamic>)['startTime'] as Timestamp;
            return bTime.compareTo(aTime);
          });

          return ListView.builder(
            padding: const EdgeInsets.all(24),
            itemCount: sorted.length,
            itemBuilder: (context, index) {
              final data = sorted[index].data() as Map<String, dynamic>;
              final status = data['status'] ?? 'pending';
              final turfName = data['turfName'] ?? 'Your Facility';
              final userEmail = data['userEmail'] ?? 'A player';
              
              String title = 'Booking Update';
              String msg = '';
              IconData icon = Icons.info;
              Color color = Colors.grey;

              if (status == 'confirmed') {
                title = 'New Booking Confirmed!';
                msg = '$userEmail secured a slot at $turfName.';
                icon = Icons.check_circle;
                color = Colors.green;
              } else if (status == 'cancellation_pending') {
                title = 'Cancellation Requested';
                msg = '$userEmail wants to cancel their slot at $turfName.';
                icon = Icons.warning;
                color = Colors.orange;
              } else if (status == 'cancelled') {
                title = 'Booking Cancelled';
                msg = 'Slot at $turfName has been returned to inventory.';
                icon = Icons.cancel;
                color = Colors.red;
              } else if (status == 'checked-in') {
                title = 'Player Arrived';
                msg = '$userEmail has checked in to $turfName.';
                icon = Icons.run_circle;
                color = theme.colorScheme.primary;
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: const [BoxShadow(color: Color(0x05000000), blurRadius: 10, offset: Offset(0,2))]),
                child: Row(
                  children: [
                    CircleAvatar(backgroundColor: color.withAlpha(30), child: Icon(icon, color: color)),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 4),
                          Text(msg, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

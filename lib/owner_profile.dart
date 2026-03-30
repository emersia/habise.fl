import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:turfio/auth_service.dart';

class OwnerProfileScreen extends StatefulWidget {
  const OwnerProfileScreen({super.key});

  @override
  State<OwnerProfileScreen> createState() => _OwnerProfileScreenState();
}

class _OwnerProfileScreenState extends State<OwnerProfileScreen> {
  bool _instantBookings = true;
  bool _notifications = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return const Center(child: Text('Unauthorized'));

    final businessName = user.email?.split('@').first.toUpperCase() ?? 'HOST';

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Executive Profile', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                shape: BoxShape.circle,
              ),
              child: const CircleAvatar(
                radius: 50,
                backgroundColor: Colors.white,
                child: Icon(Icons.business_center, size: 50, color: Colors.grey),
              ),
            ),
            const SizedBox(height: 16),
            Text('$businessName ENTERPRISES', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(user.email ?? '', style: const TextStyle(color: Colors.grey, fontSize: 16)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: Colors.amber.shade100, borderRadius: BorderRadius.circular(20)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.verified, color: Colors.amber.shade800, size: 20),
                  const SizedBox(width: 8),
                  Text('Professional Seller', style: TextStyle(color: Colors.amber.shade900, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const SizedBox(height: 48),

            // Settings
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 20, offset: Offset(0, 4))]),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Accept Instant Bookings', style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: const Text('Auto-confirm slots without manual approval'),
                    value: _instantBookings,
                    activeThumbColor: theme.colorScheme.primary,
                    onChanged: (v) => setState(() => _instantBookings = v),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Notification Alerts', style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: const Text('Receive push notifications for new bookings'),
                    value: _notifications,
                    activeThumbColor: theme.colorScheme.primary,
                    onChanged: (v) => setState(() => _notifications = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 48),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: () => AuthService().signOut(),
                icon: const Icon(Icons.logout, color: Colors.redAccent),
                label: const Text('Secure Operations Logout', style: TextStyle(color: Colors.redAccent, fontSize: 16, fontWeight: FontWeight.bold)),
                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), backgroundColor: Colors.red.shade50, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              ),
            ),
            const SizedBox(height: 32),
            const Align(alignment: Alignment.centerLeft, child: Text('CRM: Top Players', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            const SizedBox(height: 16),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('bookings').where('ownerId', isEqualTo: user.uid).snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final bookings = snapshot.data!.docs;
                final Map<String, double> topSpenders = {};
                for (var doc in bookings) {
                  final data = doc.data() as Map<String, dynamic>;
                  if (data['status'] == 'confirmed' || data['status'] == 'checked-in' || data['status'] == 'completed') {
                    final email = data['userEmail'] ?? 'Unknown';
                    final price = (data['totalPrice'] ?? 0).toDouble();
                    topSpenders[email] = (topSpenders[email] ?? 0) + price;
                  }
                }
                
                if (topSpenders.isEmpty) return const Text('No cleared transactions yet.', style: TextStyle(color: Colors.grey));
                
                final sortedSpenders = topSpenders.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
                
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: sortedSpenders.length,
                  itemBuilder: (context, index) {
                    final e = sortedSpenders[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(backgroundColor: theme.colorScheme.primary.withAlpha(50), child: Icon(Icons.person, color: theme.colorScheme.primary)),
                      title: Text(e.key, style: const TextStyle(fontWeight: FontWeight.bold)),
                      trailing: Text('₹${e.value.toInt()}', style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 16)),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

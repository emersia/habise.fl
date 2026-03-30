import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:turfio/features/home/domain/turf_model.dart';
import 'package:turfio/turf_analytics_screen.dart';
import 'package:turfio/turf_editor_screen.dart';

class OwnerTurfsScreen extends StatefulWidget {
  const OwnerTurfsScreen({super.key});

  @override
  State<OwnerTurfsScreen> createState() => _OwnerTurfsScreenState();
}

class _OwnerTurfsScreenState extends State<OwnerTurfsScreen> {
  void _openTurfEditor({TurfModel? existingTurf}) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => TurfEditorScreen(existingTurf: existingTurf)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return const Scaffold(body: Center(child: Text('Unauthorized')));

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('My Turfs', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('turfs').where('ownerId', isEqualTo: user.uid).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final turfs = snapshot.data?.docs.map((doc) => TurfModel.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList() ?? [];

          if (turfs.isEmpty) {
            return const Center(
              child: Text('No turfs registered yet.\nTap + to add your first facility!', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 16)),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            itemCount: turfs.length,
            itemBuilder: (context, index) {
               final turf = turfs[index];
               return Container(
                 margin: const EdgeInsets.only(bottom: 16),
                 decoration: BoxDecoration(
                   color: Colors.white,
                   borderRadius: BorderRadius.circular(20),
                   boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 10, offset: Offset(0, 4))],
                 ),
                 child: ListTile(
                   onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TurfAnalyticsScreen(turf: turf))),
                   contentPadding: const EdgeInsets.all(12),
                   leading: ClipRRect(
                     borderRadius: BorderRadius.circular(12),
                     child: Image.network(turf.imageUrl.isEmpty ? 'https://images.unsplash.com/photo-1574629810360-7efbbe195018?q=80&w=800' : turf.imageUrl, width: 60, height: 60, fit: BoxFit.cover, errorBuilder: (c, e, s) => Container(width: 60, height: 60, color: Colors.grey.shade200, child: const Icon(Icons.image))),
                   ),
                   title: Row(
                     children: [
                       Expanded(child: Text(turf.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                       Builder(
                         builder: (context) {
                           final isDraft = turf.amenities.isEmpty || turf.description == 'A premium sports facility.' || turf.imageUrl.contains('unsplash.com');
                           return Container(
                             padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                             decoration: BoxDecoration(
                               color: isDraft ? Colors.orange.shade50 : Colors.green.shade50,
                               borderRadius: BorderRadius.circular(8),
                             ),
                             child: Text(
                               isDraft ? 'Draft' : 'Active',
                               style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isDraft ? Colors.orange.shade700 : Colors.green.shade700),
                             ),
                           );
                         }
                       ),
                     ],
                   ),
                   subtitle: Text('₹${turf.pricePerHour.toInt()}/hr • ${turf.location}'),
                   trailing: IconButton(
                     icon: Icon(Icons.edit, color: theme.colorScheme.primary),
                     onPressed: () => _openTurfEditor(existingTurf: turf),
                   ),
                 ),
               );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: theme.colorScheme.primary,
        onPressed: () => _openTurfEditor(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}

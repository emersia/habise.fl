import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:turfio/features/home/domain/turf_model.dart';

class OwnerTurfsScreen extends StatefulWidget {
  const OwnerTurfsScreen({super.key});

  @override
  State<OwnerTurfsScreen> createState() => _OwnerTurfsScreenState();
}

class _OwnerTurfsScreenState extends State<OwnerTurfsScreen> {
  void _showAddTurfModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddTurfForm(),
    );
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
              child: Text('No turfs registered yet.\nTap + to add your first turf!', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 16)),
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
                   contentPadding: const EdgeInsets.all(12),
                   leading: ClipRRect(
                     borderRadius: BorderRadius.circular(12),
                     child: Image.network(turf.imageUrl.isEmpty ? 'https://images.unsplash.com/photo-1574629810360-7efbbe195018?q=80&w=800' : turf.imageUrl, width: 60, height: 60, fit: BoxFit.cover, errorBuilder: (c, e, s) => Container(width: 60, height: 60, color: Colors.grey.shade200, child: const Icon(Icons.image))),
                   ),
                   title: Text(turf.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                   subtitle: Text('₹${turf.pricePerHour.toInt()}/hr • ${turf.location}'),
                 ),
               );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: theme.colorScheme.primary,
        onPressed: _showAddTurfModal,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}

class AddTurfForm extends StatefulWidget {
  const AddTurfForm({super.key});

  @override
  State<AddTurfForm> createState() => _AddTurfFormState();
}

class _AddTurfFormState extends State<AddTurfForm> {
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();
  final _priceController = TextEditingController();
  final _imageController = TextEditingController(text: 'https://images.unsplash.com/photo-1574629810360-7efbbe195018?q=80&w=800');
  bool _isSubmitting = false;

  Future<void> _submit() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (_nameController.text.isEmpty || _locationController.text.isEmpty || _priceController.text.isEmpty) return;

    setState(() => _isSubmitting = true);

    try {
      await FirebaseFirestore.instance.collection('turfs').add({
        'name': _nameController.text.trim(),
        'location': _locationController.text.trim(),
        'pricePerHour': double.tryParse(_priceController.text) ?? 1000,
        'imageUrl': _imageController.text.trim(),
        'ownerId': user.uid,
        'rating': 5.0,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Turf created successfully!'), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 24, right: 24, top: 24),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Register New Turf', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          _buildField(_nameController, 'Turf Name (e.g. Mumbai Arena)'),
          const SizedBox(height: 16),
          _buildField(_locationController, 'Location (e.g. Bandra West)'),
          const SizedBox(height: 16),
          _buildField(_priceController, 'Price per Hour (₹)', isNumber: true),
          const SizedBox(height: 16),
          _buildField(_imageController, 'Image URL'),
          const SizedBox(height: 32),
          _isSubmitting
              ? const Center(child: CircularProgressIndicator())
              : ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(backgroundColor: theme.colorScheme.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  child: const Text('Add Turf', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildField(TextEditingController controller, String hint, {bool isNumber = false}) {
    return TextField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: const Color(0xFFF5F5F5),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
    );
  }
}

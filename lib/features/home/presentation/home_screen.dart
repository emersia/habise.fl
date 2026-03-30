import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:turfio/features/home/domain/turf_model.dart';
import 'package:turfio/features/home/presentation/widgets/turf_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _searchQuery = '';
  String? _selectedGroundType;
  final List<String> _selectedAmenities = [];

  void _openFilterSheet(BuildContext context) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Advanced Filters', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 24),
                  const Text('Ground Type', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _selectedGroundType,
                    decoration: InputDecoration(filled: true, fillColor: const Color(0xFFF5F5F5), border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none)),
                    items: ['Any', 'Natural Grass', 'Artificial Turf', 'Mat', 'Concrete']
                        .map((g) => DropdownMenuItem(value: g == 'Any' ? null : g, child: Text(g))).toList(),
                    onChanged: (v) => setModalState(() => _selectedGroundType = v),
                  ),
                  const SizedBox(height: 24),
                  const Text('Amenities Required', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8, runSpacing: 8,
                    children: ['Water', 'Washroom', 'Parking', 'Changing Room', 'Floodlights'].map((am) {
                      final isSelected = _selectedAmenities.contains(am);
                      return FilterChip(
                        label: Text(am),
                        selected: isSelected,
                        selectedColor: theme.colorScheme.primary.withAlpha(50),
                        checkmarkColor: theme.colorScheme.primary,
                        onSelected: (v) {
                          setModalState(() {
                            if (v) {
                               _selectedAmenities.add(am);
                            } else {
                               _selectedAmenities.remove(am);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        setState((){});
                        Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: theme.colorScheme.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                      child: const Text('Apply Filters', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Good Afternoon,', style: TextStyle(fontSize: 16, color: Colors.grey)),
              const SizedBox(height: 4),
              const Text('Find your next match ⚽', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              
              Row(
                children: [
                   Expanded(
                     child: Container(
                       decoration: BoxDecoration(
                         color: Colors.white,
                         borderRadius: BorderRadius.circular(24),
                         boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 10, offset: Offset(0, 4))],
                       ),
                       child: TextField(
                         onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
                         decoration: InputDecoration(
                           hintText: 'Search for turfs or locations',
                           hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
                           prefixIcon: const Icon(Icons.search, color: Colors.grey),
                           border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                           filled: true, fillColor: Colors.white,
                           contentPadding: const EdgeInsets.symmetric(vertical: 16),
                         ),
                       ),
                     ),
                   ),
                   const SizedBox(width: 12),
                   Container(
                     decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 10, offset: Offset(0, 4))]),
                     child: IconButton(
                       onPressed: () => _openFilterSheet(context),
                       icon: const Icon(Icons.tune, color: Colors.white),
                       padding: const EdgeInsets.all(16),
                     ),
                   ),
                ],
              ),
              const SizedBox(height: 24),

              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                child: Row(
                  children: [
                    _buildCategoryChip(context, '⚽ Football', true),
                    _buildCategoryChip(context, '🏏 Cricket', false),
                    _buildCategoryChip(context, '🎾 Tennis', false),
                    _buildCategoryChip(context, '🏀 Basketball', false),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Nearby Turfs', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  TextButton(onPressed: () {}, child: Text('See All', style: TextStyle(color: Theme.of(context).colorScheme.primary))),
                ],
              ),
              const SizedBox(height: 16),

              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('turfs').snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final rawTurfs = snapshot.data?.docs.map((doc) => TurfModel.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList() ?? [];

                  final turfs = rawTurfs.where((t) {
                    final searchMatch = _searchQuery.isEmpty || t.name.toLowerCase().contains(_searchQuery) || t.location.toLowerCase().contains(_searchQuery);
                    final groundMatch = _selectedGroundType == null || t.groundType == _selectedGroundType;
                    final amenityMatch = _selectedAmenities.isEmpty || _selectedAmenities.every((am) => t.amenities.contains(am));
                    return searchMatch && groundMatch && amenityMatch;
                  }).toList();

                  if (turfs.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32.0),
                        child: Text(
                          'No turfs match your exact search criteria.\\nTry adjusting the filters!',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.grey, height: 1.5),
                        ),
                      ),
                    );
                  }

                  return SizedBox(
                    height: 280,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: turfs.length,
                      clipBehavior: Clip.none,
                      itemBuilder: (context, index) => TurfCard(turf: turfs[index]),
                    ),
                  );
                },
              ),
              
              const SizedBox(height: 120),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryChip(BuildContext context, String label, bool isSelected) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: isSelected ? theme.colorScheme.primary : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: Text(label, style: TextStyle(color: isSelected ? Colors.white : Colors.black87, fontWeight: FontWeight.bold)),
    );
  }
}

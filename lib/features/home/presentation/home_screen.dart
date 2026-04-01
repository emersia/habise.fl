import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:turfio/features/home/domain/turf_model.dart';
import 'package:turfio/features/home/presentation/widgets/elite_carousel.dart';

// ─────────────────────────────────────────────────────────────────────────────
// HomeScreen
// ─────────────────────────────────────────────────────────────────────────────
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'All';
  final List<String> _selectedAmenities = [];
  double _maxPrice = 5000;

  static const List<(String label, String emoji)> _categories = [
    ('All', '🏟️'),
    ('Football', '⚽'),
    ('Cricket', '🏏'),
    ('Tennis', '🎾'),
    ('Basketball', '🏀'),
  ];

  // Map sport chip → groundTypes / keywords we search against
  static const Map<String, List<String>> _categoryGroundTypes = {
    'Football': ['Artificial Turf', 'Natural Grass'],
    'Cricket': ['Natural Grass', 'Mat', 'Concrete'],
    'Tennis': ['Artificial Turf', 'Concrete'],
    'Basketball': ['Concrete', 'Artificial Turf'],
  };

  bool get _hasActiveFilters =>
      _selectedAmenities.isNotEmpty || _maxPrice < 5000;

  void _clearAll() {
    _searchCtrl.clear();
    setState(() {
      _searchQuery = '';
      _selectedCategory = 'All';
      _selectedAmenities.clear();
      _maxPrice = 5000;
    });
  }

  void _openFilterSheet(BuildContext context) {
    final theme = Theme.of(context);
    // Local copies so the sheet can apply/cancel independently
    double sheetMaxPrice = _maxPrice;
    final List<String> sheetAmenities = List.from(_selectedAmenities);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              padding: EdgeInsets.only(
                left: 24, right: 24, top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 32,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle bar
                  Center(
                    child: Container(
                      width: 40, height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Filters', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                      TextButton(
                        onPressed: () {
                          setModalState(() {
                            sheetMaxPrice = 5000;
                            sheetAmenities.clear();
                          });
                        },
                        child: Text('Reset All', style: TextStyle(color: theme.colorScheme.primary)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Price range
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Max Price per Hour', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withAlpha(20),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '₹${sheetMaxPrice.toInt()}/hr',
                          style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: theme.colorScheme.primary,
                      thumbColor: theme.colorScheme.primary,
                      inactiveTrackColor: Colors.grey.shade200,
                      overlayColor: theme.colorScheme.primary.withAlpha(30),
                    ),
                    child: Slider(
                      value: sheetMaxPrice,
                      min: 100,
                      max: 5000,
                      divisions: 49,
                      onChanged: (v) => setModalState(() => sheetMaxPrice = v),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('₹100', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                      Text('₹5,000', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 28),

                  // Amenities
                  const Text('Amenities Required', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8, runSpacing: 8,
                    children: ['Water', 'Washroom', 'Parking', 'Changing Room', 'Floodlights'].map((am) {
                      final isSelected = sheetAmenities.contains(am);
                      return GestureDetector(
                        onTap: () => setModalState(() {
                          if (isSelected) { sheetAmenities.remove(am); }
                          else { sheetAmenities.add(am); }
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected ? theme.colorScheme.primary : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected ? theme.colorScheme.primary : Colors.grey.shade300,
                            ),
                          ),
                          child: Text(
                            am,
                            style: TextStyle(
                              color: isSelected ? Colors.white : Colors.black87,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 32),

                  // Apply button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _maxPrice = sheetMaxPrice;
                          _selectedAmenities
                            ..clear()
                            ..addAll(sheetAmenities);
                        });
                        Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        elevation: 0,
                      ),
                      child: const Text('Apply Filters', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  List<TurfModel> _filterTurfs(List<TurfModel> raw) {
    return raw.where((t) {
      // Text search
      final q = _searchQuery.toLowerCase();
      final searchMatch = q.isEmpty ||
          t.name.toLowerCase().contains(q) ||
          t.location.toLowerCase().contains(q);

      // Sport category
      bool categoryMatch = true;
      if (_selectedCategory != 'All') {
        final allowedGrounds = _categoryGroundTypes[_selectedCategory] ?? [];
        categoryMatch = allowedGrounds.contains(t.groundType);
      }

      // Price cap
      final priceMatch = t.pricePerHour <= _maxPrice;

      // Amenities
      final amenityMatch = _selectedAmenities.isEmpty ||
          _selectedAmenities.every((am) => t.amenities.contains(am));

      return searchMatch && categoryMatch && priceMatch && amenityMatch;
    }).toList();
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning,';
    if (hour < 17) return 'Good Afternoon,';
    return 'Good Evening,';
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('turfs').snapshots(),
          builder: (context, snapshot) {
            final rawTurfs = snapshot.hasData
                ? snapshot.data!.docs
                    .map((d) => TurfModel.fromMap(d.data() as Map<String, dynamic>, d.id))
                    .toList()
                : <TurfModel>[];

            final turfs = _filterTurfs(rawTurfs);
            final isLoading = snapshot.connectionState == ConnectionState.waiting && rawTurfs.isEmpty;

            return CustomScrollView(
              slivers: [
                // ── Greeting header (scrolls away) ─────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_greeting(), style: const TextStyle(fontSize: 15, color: Colors.grey)),
                        const SizedBox(height: 2),
                        const Text('Find your next match ⚽',
                            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),

                // ── Elite Carousel ─────────────────────────────────────────
                const SliverToBoxAdapter(
                  child: EliteCarousel(),
                ),

                // ── Sticky search + chips bar ──────────────────────────────
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _SearchBarDelegate(
                    controller: _searchCtrl,
                    selectedCategory: _selectedCategory,
                    hasActiveFilters: _hasActiveFilters,
                    onSearchChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
                    onSearchClear: () => setState(() {
                      _searchCtrl.clear();
                      _searchQuery = '';
                    }),
                    onFilterTap: () => _openFilterSheet(context),
                    onCategorySelected: (cat) => setState(() => _selectedCategory = cat),
                    categories: _categories,
                  ),
                ),

                // ── Turf count info bar ────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isLoading ? 'Loading turfs…' : '${turfs.length} turf${turfs.length == 1 ? '' : 's'} found',
                          style: TextStyle(color: Colors.grey.shade500, fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                        if (_hasActiveFilters || _searchQuery.isNotEmpty || _selectedCategory != 'All')
                          GestureDetector(
                            onTap: _clearAll,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary.withAlpha(20),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.close, size: 13, color: theme.colorScheme.primary),
                                  const SizedBox(width: 4),
                                  Text('Clear All', style: TextStyle(color: theme.colorScheme.primary, fontSize: 12, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // ── Loading ───────────────────────────────────────────────
                if (isLoading)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(48),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  )
                // ── Empty State ───────────────────────────────────────────
                else if (turfs.isEmpty)
                  SliverToBoxAdapter(
                    child: _EmptyState(onClear: _clearAll),
                  )
                // ── Turf Feed ─────────────────────────────────────────────
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: _VerticalTurfCard(turf: turfs[index]),
                        ),
                        childCount: turfs.length,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sticky Search + Chips Persistent Header Delegate
// ─────────────────────────────────────────────────────────────────────────────
class _SearchBarDelegate extends SliverPersistentHeaderDelegate {
  final TextEditingController controller;
  final String selectedCategory;
  final bool hasActiveFilters;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSearchClear;
  final VoidCallback onFilterTap;
  final ValueChanged<String> onCategorySelected;
  final List<(String label, String emoji)> categories;

  const _SearchBarDelegate({
    required this.controller,
    required this.selectedCategory,
    required this.hasActiveFilters,
    required this.onSearchChanged,
    required this.onSearchClear,
    required this.onFilterTap,
    required this.onCategorySelected,
    required this.categories,
  });

  static const double _height = 130;

  @override
  double get minExtent => _height;
  @override
  double get maxExtent => _height;

  @override
  bool shouldRebuild(_SearchBarDelegate old) =>
      old.selectedCategory != selectedCategory ||
      old.hasActiveFilters != hasActiveFilters;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final theme = Theme.of(context);
    final filterActive = hasActiveFilters;

    return Container(
      color: theme.scaffoldBackgroundColor,
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search bar row
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(overlapsContent ? 25 : 13),
                        blurRadius: overlapsContent ? 16 : 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: controller,
                    onChanged: onSearchChanged,
                    decoration: InputDecoration(
                      hintText: 'Search turfs, locations…',
                      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                      prefixIcon: const Icon(Icons.search_rounded, color: Colors.grey),
                      suffixIcon: controller.text.isNotEmpty
                          ? GestureDetector(
                              onTap: onSearchClear,
                              child: const Icon(Icons.cancel_rounded, color: Colors.grey, size: 20),
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Filter button with active badge
              Stack(
                clipBehavior: Clip.none,
                children: [
                  GestureDetector(
                    onTap: onFilterTap,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: 52, height: 52,
                      decoration: BoxDecoration(
                        color: filterActive ? theme.colorScheme.primary : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: filterActive
                                ? theme.colorScheme.primary.withAlpha(80)
                                : Colors.black.withAlpha(13),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.tune_rounded,
                        color: filterActive ? Colors.white : Colors.black87,
                        size: 22,
                      ),
                    ),
                  ),
                  if (filterActive)
                    Positioned(
                      top: -4, right: -4,
                      child: Container(
                        width: 14, height: 14,
                        decoration: BoxDecoration(
                          color: Colors.orange.shade600,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Category chips
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: categories.map((cat) {
                final isSelected = selectedCategory == cat.$1;
                return GestureDetector(
                  onTap: () => onCategorySelected(cat.$1),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? theme.colorScheme.primary : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: isSelected
                              ? theme.colorScheme.primary.withAlpha(60)
                              : Colors.black.withAlpha(10),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Text(
                      '${cat.$2} ${cat.$1}',
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Empty State
// ─────────────────────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final VoidCallback onClear;
  const _EmptyState({required this.onClear});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 40, 40, 40),
      child: Column(
        children: [
          Container(
            width: 100, height: 100,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withAlpha(15),
              shape: BoxShape.circle,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(Icons.sports_soccer, size: 44, color: theme.colorScheme.primary.withAlpha(60)),
                Positioned(
                  bottom: 16, right: 14,
                  child: Icon(Icons.search_off_rounded, size: 26, color: theme.colorScheme.primary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'No turfs found in this galaxy.',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Try a different search or\nclear the active filters.',
            style: TextStyle(color: Colors.grey.shade500, height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          ElevatedButton.icon(
            onPressed: onClear,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Clear All Filters', style: TextStyle(fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Vertical Turf Card
// ─────────────────────────────────────────────────────────────────────────────
class _VerticalTurfCard extends StatelessWidget {
  final TurfModel turf;
  const _VerticalTurfCard({required this.turf});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: () => context.push('/turf', extra: turf),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 12, offset: Offset(0, 4))],
        ),
        child: Row(
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(24)),
              child: turf.imageUrl.isNotEmpty
                  ? Image.network(
                      turf.imageUrl, width: 110, height: 110, fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => _placeholder(theme),
                    )
                  : _placeholder(theme),
            ),
            // Info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(turf.name,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              overflow: TextOverflow.ellipsis),
                        ),
                        if (turf.isSponsored)
                          Container(
                            margin: const EdgeInsets.only(left: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade100,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text('⚡ Pro', style: TextStyle(fontSize: 10, color: Colors.amber.shade800, fontWeight: FontWeight.bold)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Icon(Icons.location_on, size: 13, color: Colors.grey.shade400),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(turf.location,
                              style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                              overflow: TextOverflow.ellipsis),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('₹${turf.pricePerHour.toInt()}/hr',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15,
                                color: theme.colorScheme.primary)),
                        Row(
                          children: [
                            const Icon(Icons.star_rounded, color: Colors.amber, size: 15),
                            const SizedBox(width: 3),
                            Text(turf.rating.toStringAsFixed(1),
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(right: 14),
              child: Icon(Icons.arrow_forward_ios_rounded, size: 13, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder(ThemeData theme) => Container(
        width: 110, height: 110,
        color: theme.colorScheme.primary.withAlpha(15),
        child: Icon(Icons.sports_soccer, color: theme.colorScheme.primary.withAlpha(70)),
      );
}

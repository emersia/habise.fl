import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:turfio/features/home/domain/turf_model.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Data model for a carousel card
// ─────────────────────────────────────────────────────────────────────────────
enum _CarouselCardType { sponsoredTurf, googleAd, localPartner }

class _CarouselItem {
  final _CarouselCardType type;
  final TurfModel? turf;
  final Map<String, dynamic>? ad;

  const _CarouselItem.turf(TurfModel t)
      : type = _CarouselCardType.sponsoredTurf,
        turf = t,
        ad = null;

  const _CarouselItem.google()
      : type = _CarouselCardType.googleAd,
        turf = null,
        ad = null;

  const _CarouselItem.partner(Map<String, dynamic> data)
      : type = _CarouselCardType.localPartner,
        turf = null,
        ad = data;
}

// ─────────────────────────────────────────────────────────────────────────────
// EliteCarousel
// ─────────────────────────────────────────────────────────────────────────────
class EliteCarousel extends StatefulWidget {
  const EliteCarousel({super.key});

  @override
  State<EliteCarousel> createState() => _EliteCarouselState();
}

class _EliteCarouselState extends State<EliteCarousel> {
  final PageController _controller = PageController(viewportFraction: 0.91);
  int _currentPage = 0;
  Timer? _autoPlayTimer;

  // Static slots (fetched once — partners don't change often)
  List<_CarouselItem> _staticSlots = [];
  bool _staticLoaded = false;

  // Live-stream subscription for sponsored turfs
  StreamSubscription<QuerySnapshot>? _sponsorSub;
  List<TurfModel> _liveSponsoredTurfs = [];
  bool _streamReady = false;

  // Combined list rebuilt whenever live turfs change
  List<_CarouselItem> get _items {
    final List<_CarouselItem> result = [];
    for (final t in _liveSponsoredTurfs) {
      result.add(_CarouselItem.turf(t));
    }
    result.addAll(_staticSlots);
    // Fallback when nothing is sponsored AND no static slots
    if (result.isEmpty || (result.length == 1 && result.first.type == _CarouselCardType.googleAd)) {
      result.add(_CarouselItem.partner({
        'title': 'Local Sports Hub',
        'subtitle': '20% off for Turfio members — visit in-store today!',
        'ctaLabel': 'Get Offer',
        'ctaUrl': '',
        'imageUrl': '',
      }));
    }
    return result;
  }

  @override
  void initState() {
    super.initState();
    _fetchStaticSlots();
    _subscribeToSponsoredTurfs();
  }

  /// One-time fetch of partners + Google Ad placeholder (rarely changes)
  Future<void> _fetchStaticSlots() async {
    final List<_CarouselItem> slots = [];

    // Google Ad always first in static slots
    slots.add(const _CarouselItem.google());

    try {
      final partnersSnap = await FirebaseFirestore.instance
          .collection('internal_partners')
          .limit(3)
          .get();
      for (final doc in partnersSnap.docs) {
        slots.add(_CarouselItem.partner(doc.data()));
      }
    } catch (_) {
      // Network error – silently omit partners
    }

    if (mounted) {
      setState(() {
        _staticSlots = slots;
        _staticLoaded = true;
      });
      _restartAutoPlay();
    }
  }

  /// Live stream — rebuilds carousel instantly when Firestore changes
  void _subscribeToSponsoredTurfs() {
    _sponsorSub = FirebaseFirestore.instance
        .collection('turfs')
        .where('isSponsored', isEqualTo: true)
        .snapshots()
        .listen((snap) {
      // ignore: avoid_print
      print('ELITE SYNC: Received ${snap.docs.length} sponsored turfs');

      final turfs = snap.docs
          .map((d) => TurfModel.fromMap(d.data(), d.id))
          .toList()
        ..sort((a, b) => b.rating.compareTo(a.rating));

      if (mounted) {
        setState(() {
          _liveSponsoredTurfs = turfs;
          _streamReady = true;
          // Clamp current page so PageController never asserts out-of-bounds
          final maxPage = (_items.length - 1).clamp(0, 9999);
          if (_currentPage > maxPage) {
            _currentPage = 0;
          }
        });
        _restartAutoPlay();
      }
    }, onError: (err) {
      if (mounted) {
        setState(() => _streamReady = true);
      }
    });
  }

  void _restartAutoPlay() {
    _autoPlayTimer?.cancel();
    _autoPlayTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      final items = _items;
      if (!mounted || items.isEmpty) return;
      final nextPage = (_currentPage + 1) % items.length;
      _controller.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _sponsorSub?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Show shimmer skeleton while both the stream AND static slots are loading
    final isLoading = !_streamReady || !_staticLoaded;
    if (isLoading) {
      return const _CarouselShimmer();
    }

    final items = _items;
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        SizedBox(
          height: 220,
          child: PageView.builder(
            controller: _controller,
            itemCount: items.length,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: _buildCard(context, items[index]),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        // Animated pill dot indicators
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(items.length, (i) {
            final isActive = i == _currentPage;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: isActive ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: isActive
                    ? Theme.of(context).colorScheme.primary
                    : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _buildCard(BuildContext context, _CarouselItem item) {
    switch (item.type) {
      case _CarouselCardType.sponsoredTurf:
        return _SponsoredTurfCard(turf: item.turf!);
      case _CarouselCardType.googleAd:
        return const _GoogleAdCard();
      case _CarouselCardType.localPartner:
        return _LocalPartnerCard(data: item.ad!);
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shimmer skeleton while stream opens
// ─────────────────────────────────────────────────────────────────────────────
class _CarouselShimmer extends StatefulWidget {
  const _CarouselShimmer();

  @override
  State<_CarouselShimmer> createState() => _CarouselShimmerState();
}

class _CarouselShimmerState extends State<_CarouselShimmer>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;
  late Animation<double> _shimmer;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
    _shimmer = Tween<double>(begin: 0.3, end: 0.9).animate(
      CurvedAnimation(parent: _anim, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shimmer,
      builder: (context, _) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          child: Container(
            height: 220,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                colors: [
                  Colors.grey.shade200.withAlpha((_shimmer.value * 255).toInt()),
                  Colors.grey.shade100,
                  Colors.grey.shade200.withAlpha((_shimmer.value * 255).toInt()),
                ],
                stops: const [0.0, 0.5, 1.0],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
            ),
            child: Stack(
              children: [
                // Decorative shimmer blobs
                Positioned(
                  top: 18, left: 18,
                  child: Container(
                    width: 80, height: 12,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 40, left: 18,
                  child: Container(
                    width: 160, height: 18,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 18, left: 18,
                  child: Container(
                    width: 110, height: 12,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 18, right: 18,
                  child: Container(
                    width: 80, height: 34,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Card A — Sponsored Turf
// ─────────────────────────────────────────────────────────────────────────────
class _SponsoredTurfCard extends StatelessWidget {
  final TurfModel turf;
  const _SponsoredTurfCard({required this.turf});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasImage = turf.imageUrl.isNotEmpty;

    return GestureDetector(
      onTap: () => context.push('/turf', extra: turf),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            colors: [theme.colorScheme.primary.withAlpha(20), const Color(0xFFFFFBF0)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: theme.colorScheme.primary.withAlpha(55), width: 1.5),
          boxShadow: [BoxShadow(color: theme.colorScheme.primary.withAlpha(40), blurRadius: 16, offset: const Offset(0, 6))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            if (hasImage)
              Positioned.fill(
                child: Image.network(
                  turf.imageUrl, fit: BoxFit.cover,
                  color: Colors.black.withAlpha(80),
                  colorBlendMode: BlendMode.darken,
                  errorBuilder: (c, e, s) => const SizedBox(),
                ),
              ),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // PROMOTED badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: Colors.amber.shade700, borderRadius: BorderRadius.circular(20)),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.bolt, color: Colors.white, size: 12),
                          SizedBox(width: 4),
                          Text('PROMOTED', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
                        ],
                      ),
                    ),
                    // Bottom details
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(turf.name,
                            style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold,
                              color: hasImage ? Colors.white : Colors.black87,
                              shadows: hasImage ? [const Shadow(blurRadius: 4, color: Colors.black45)] : [],
                            ),
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.location_on, size: 13, color: hasImage ? Colors.white70 : Colors.grey),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(turf.location,
                                  style: TextStyle(fontSize: 12, color: hasImage ? Colors.white70 : Colors.grey.shade600),
                                  overflow: TextOverflow.ellipsis),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Text('Book Now',
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Card B — Google Ad Placeholder
// ─────────────────────────────────────────────────────────────────────────────
class _GoogleAdCard extends StatelessWidget {
  const _GoogleAdCard();

  @override
  Widget build(BuildContext context) {
    // TODO: Replace with AdWidget from google_mobile_ads on native builds.
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(50), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Stack(
        children: [
          Positioned(right: -30, top: -30,
              child: Container(width: 160, height: 160,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withAlpha(8)))),
          Positioned(left: -20, bottom: -40,
              child: Container(width: 120, height: 120,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withAlpha(5)))),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(25),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white.withAlpha(50)),
                      ),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.ads_click, color: Colors.white70, size: 11),
                        SizedBox(width: 4),
                        Text('Ad', style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold)),
                      ]),
                    ),
                    const Spacer(),
                    const Icon(Icons.sports_soccer, color: Colors.white30, size: 28),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Nike Football Boots',
                        style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text('Play like a pro. Shop the latest collection.',
                        style: TextStyle(color: Colors.white.withAlpha(180), fontSize: 12)),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                      child: const Text('Shop Now',
                          style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E), fontSize: 13)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Card C — Local Partner
// ─────────────────────────────────────────────────────────────────────────────
class _LocalPartnerCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _LocalPartnerCard({required this.data});

  Future<void> _openUrl(String url) async {
    if (url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = data['title'] as String? ?? 'Featured Partner';
    final subtitle = data['subtitle'] as String? ?? 'Exclusive offer for Turfio members!';
    final ctaLabel = data['ctaLabel'] as String? ?? 'Get Offer';
    final ctaUrl = data['ctaUrl'] as String? ?? '';
    final imageUrl = data['imageUrl'] as String? ?? '';

    return GestureDetector(
      onTap: () => _openUrl(ctaUrl),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            colors: [Color(0xFFE8F5E9), Color(0xFFF0F7F0)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: Colors.green.shade200, width: 1.5),
          boxShadow: [BoxShadow(color: Colors.green.withAlpha(30), blurRadius: 14, offset: const Offset(0, 6))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            if (imageUrl.isNotEmpty)
              Positioned.fill(
                child: Image.network(
                  imageUrl, fit: BoxFit.cover,
                  color: Colors.white.withAlpha(180),
                  colorBlendMode: BlendMode.lighten,
                  errorBuilder: (c, e, s) => const SizedBox(),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Colors.green.shade700, borderRadius: BorderRadius.circular(20)),
                    child: const Text('SPONSORED',
                        style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Text(subtitle,
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(color: Colors.green.shade700, borderRadius: BorderRadius.circular(12)),
                        child: Text(ctaLabel,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

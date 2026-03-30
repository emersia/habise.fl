import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:turfio/features/home/domain/turf_model.dart';
import 'package:turfio/features/bookings/presentation/widgets/booking_section.dart';

class TurfDetailScreen extends StatefulWidget {
  final TurfModel turf;

  const TurfDetailScreen({super.key, required this.turf});

  @override
  State<TurfDetailScreen> createState() => _TurfDetailScreenState();
}

class _TurfDetailScreenState extends State<TurfDetailScreen> {
  int _currentImageIndex = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300.0,
            pinned: true,
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: IconButton(
                style: IconButton.styleFrom(backgroundColor: Colors.white),
                icon: const Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  } else {
                    context.pop();
                  }
                },
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    itemCount: widget.turf.imageUrls.isNotEmpty ? widget.turf.imageUrls.length : 1,
                    onPageChanged: (idx) => setState(() => _currentImageIndex = idx),
                    itemBuilder: (ctx, idx) {
                      final url = widget.turf.imageUrls.isNotEmpty ? widget.turf.imageUrls[idx] : widget.turf.imageUrl;
                      return Image.network(url, fit: BoxFit.cover, errorBuilder: (c,e,s) => Container(color: Colors.grey.shade300));
                    },
                  ),
                  if (widget.turf.imageUrls.length > 1)
                    Positioned(
                      bottom: 24, left: 0, right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          widget.turf.imageUrls.length,
                          (index) => Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: _currentImageIndex == index ? 24 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: _currentImageIndex == index ? theme.colorScheme.primary : Colors.white70,
                              borderRadius: BorderRadius.circular(4),
                              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          widget.turf.name,
                          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 24),
                          const SizedBox(width: 4),
                          Text(widget.turf.rating.toString(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            const Icon(Icons.location_on, color: Colors.redAccent, size: 20),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                widget.turf.location,
                                style: const TextStyle(fontSize: 16, color: Colors.grey),
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final urlStr = widget.turf.mapsLink.isNotEmpty ? widget.turf.mapsLink : 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('${widget.turf.name} ${widget.turf.location}')}';
                          final url = Uri.parse(urlStr);
                          if (await canLaunchUrl(url)) {
                            await launchUrl(url);
                          }
                        },
                        icon: Icon(Icons.directions, color: theme.colorScheme.primary, size: 20),
                        label: Text('Get Directions', style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: theme.colorScheme.primary.withAlpha(20), borderRadius: BorderRadius.circular(12)),
                        child: Text(widget.turf.groundType, style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
                      ),
                      if (widget.turf.isPeakHourPricingEnabled) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(12)),
                          child: Text('Peak Pricing', style: TextStyle(color: Colors.orange.shade800, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 32),
                  const Text('About this Turf', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(widget.turf.description, style: const TextStyle(color: Colors.black54, height: 1.5, fontSize: 16)),
                  const SizedBox(height: 32),
                  if (widget.turf.amenities.isNotEmpty) ...[
                    const Text('Amenities', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: widget.turf.amenities.map((amenity) {
                        IconData icon;
                        switch(amenity) {
                          case 'Water': icon = Icons.water_drop; break;
                          case 'Washroom': icon = Icons.wc; break;
                          case 'Parking': icon = Icons.local_parking; break;
                          case 'Changing Room': icon = Icons.checkroom; break;
                          case 'Floodlights': icon = Icons.lightbulb; break;
                          default: icon = Icons.star;
                        }
                        return Chip(
                          avatar: Icon(icon, size: 16, color: theme.colorScheme.primary),
                          label: Text(amenity),
                          backgroundColor: Colors.white,
                          side: BorderSide(color: Colors.grey.shade200),
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 32),
                  
                  BookingSection(turf: widget.turf),
                  
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

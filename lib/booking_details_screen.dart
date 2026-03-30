import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:turfio/features/bookings/domain/booking_model.dart';
import 'package:go_router/go_router.dart';

class BookingDetailsScreen extends StatelessWidget {
  final BookingModel booking;
  const BookingDetailsScreen({super.key, required this.booking});

  Future<void> _requestCancellation(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Cancel Booking?', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to cancel this booking? This request will be sent to the owner for approval based on their ${booking.cancellationWindowHours} hour policy.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep Booking', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('Request Cancellation', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await FirebaseFirestore.instance.collection('bookings').doc(booking.id).update({'status': 'cancellation_pending'});
      if (context.mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cancellation request sent to Host.'), backgroundColor: Colors.orange));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateStr = DateFormat('MMMM d, yyyy').format(booking.startTime);
    final startStr = DateFormat('h:mm a').format(booking.startTime);
    final endStr = DateFormat('h:mm a').format(booking.endTime);
    final durationMins = booking.endTime.difference(booking.startTime).inMinutes;
    final durationDisplay = durationMins >= 60 ? '${(durationMins / 60).toStringAsFixed(1).replaceAll('.0', '')} Hours' : '${durationMins > 0 ? durationMins : 60} Mins';

    final isCancellable = booking.status == 'confirmed' && 
                          DateTime.now().difference(booking.createdAt).inHours < booking.cancellationWindowHours;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              children: [
                FutureBuilder<DocumentSnapshot>(
                  future: FirebaseFirestore.instance.collection('turfs').doc(booking.turfId).get(),
                  builder: (context, snapshot) {
                    String? imageUrl;
                    if (snapshot.hasData) {
                      final data = snapshot.data!.data() as Map<String, dynamic>?;
                      imageUrl = data?['imageUrl'];
                    }
                    return Stack(
                      children: [
                        Container(
                          height: 300,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            image: imageUrl != null && imageUrl.toString().isNotEmpty
                                ? DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover)
                                : const DecorationImage(image: NetworkImage('https://images.unsplash.com/photo-1574629810360-7efbbe195018?q=80&w=800'), fit: BoxFit.cover),
                          ),
                        ),
                        SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: CircleAvatar(
                              backgroundColor: Colors.white,
                              child: IconButton(
                                icon: const Icon(Icons.arrow_back, color: Colors.black),
                                onPressed: () => context.pop(),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          left: 0, right: 0,
                          child: Container(
                            height: 40,
                            decoration: const BoxDecoration(
                              color: Color(0xFFF5F5F5),
                              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                            ),
                          ),
                        ),
                      ],
                    );
                  }
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text(booking.turfName, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold))),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: (booking.status == 'confirmed' || booking.status == 'checked-in') ? Colors.green.shade50 : booking.status == 'cancellation_pending' ? Colors.orange.shade50 : Colors.red.shade50,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              booking.status == 'checked-in' ? 'ARRIVED' : booking.status.replaceAll('_', ' ').toUpperCase(),
                              style: TextStyle(
                                color: (booking.status == 'confirmed' || booking.status == 'checked-in') ? Colors.green.shade700 : booking.status == 'cancellation_pending' ? Colors.orange.shade700 : Colors.red.shade700,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      const Text('Booking Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 20, offset: Offset(0, 4))],
                        ),
                        child: Column(
                          children: [
                            _buildDetailRow(Icons.calendar_today, 'Date', dateStr),
                            const Divider(height: 24),
                            _buildDetailRow(Icons.access_time, 'Time Slot', '$startStr - $endStr'),
                            const Divider(height: 24),
                            _buildDetailRow(Icons.timer_outlined, 'Duration', durationDisplay),
                            const Divider(height: 24),
                            _buildDetailRow(Icons.payments_outlined, 'Total Paid', '₹${booking.totalPrice.toInt()}', isHighlight: true, theme: theme),
                          ],
                        ),
                      ),
                      const SizedBox(height: 48),

                      if (booking.status == 'cancellation_pending')
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(16)),
                          child: const Text('Cancellation Request Sent to Host. Pending Approval.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        )
                      else if (booking.status == 'cancelled')
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(16)),
                          child: const Text('This booking has been cancelled and refunded.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 16)),
                        )
                      else if (booking.status == 'confirmed')
                        Column(
                          children: [
                            if (isCancellable)
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: () => _requestCancellation(context),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.redAccent,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  ),
                                  child: const Text('Request Cancellation', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                ),
                              )
                            else
                              Column(
                                children: [
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: () {
                                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                          content: Text('The ${booking.cancellationWindowHours}-hour grace period for this booking has expired.'),
                                          backgroundColor: Colors.red,
                                        ));
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.grey.shade300,
                                        foregroundColor: Colors.grey.shade600,
                                        padding: const EdgeInsets.symmetric(vertical: 16),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                      ),
                                      child: const Text('Cancellation Unavailable', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text('Policy: cancellations only allowed ${booking.cancellationWindowHours} hours after booking.', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                                ],
                              ),
                          ],
                        ),
                      const SizedBox(height: 48),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value, {bool isHighlight = false, ThemeData? theme}) {
    return Row(
      children: [
        Icon(icon, color: Colors.grey.shade400, size: 24),
        const SizedBox(width: 16),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 16)),
        const Spacer(),
        Text(value, style: TextStyle(
          fontWeight: FontWeight.bold, 
          fontSize: isHighlight ? 18 : 16, 
          color: isHighlight ? theme!.colorScheme.primary : Colors.black87,
        )),
      ],
    );
  }
}

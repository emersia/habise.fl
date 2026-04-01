import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:turfio/features/bookings/domain/booking_model.dart';

class OwnerBookingDetailsScreen extends StatefulWidget {
  final BookingModel booking;
  const OwnerBookingDetailsScreen({super.key, required this.booking});

  @override
  State<OwnerBookingDetailsScreen> createState() => _OwnerBookingDetailsScreenState();
}

class _OwnerBookingDetailsScreenState extends State<OwnerBookingDetailsScreen> {
  Map<String, dynamic>? playerProfile;
  bool _isLoadingProfile = true;

  @override
  void initState() {
    super.initState();
    _fetchPlayerProfile();
  }

  Future<void> _fetchPlayerProfile() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(widget.booking.userId).get();
      if (doc.exists) {
        playerProfile = doc.data();
      }
    } catch (e) {
      debugPrint('Error fetching player profile: $e');
    }
    if (mounted) setState(() => _isLoadingProfile = false);
  }

  Future<void> _updateStatus(String status) async {
    await FirebaseFirestore.instance.collection('bookings').doc(widget.booking.id).update({'status': status});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('Booking Command', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('bookings').doc(widget.booking.id).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final data = snapshot.data!.data() as Map<String, dynamic>?;
          if (data == null) return const Center(child: Text('Booking not found'));
          
          final currentBooking = BookingModel.fromMap(data, widget.booking.id);
          final startStr = DateFormat('MMM d, yyyy • h:mm a').format(currentBooking.startTime);
          final endStr = DateFormat('h:mm a').format(currentBooking.endTime);
          
          final initials = currentBooking.userName.isNotEmpty 
            ? currentBooking.userName.trim().split(' ').map((e) => e.isNotEmpty ? e[0].toUpperCase() : '').join().take(2)
            : 'P';
          
          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Actionable Intelligence', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.black87)),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: const [BoxShadow(color: Color(0x05000000), blurRadius: 10, offset: Offset(0, 4))]),
                        child: Column(
                          children: [
                            CircleAvatar(radius: 40, backgroundColor: theme.colorScheme.primary.withAlpha(50), child: Text(initials, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: theme.colorScheme.primary))),
                            const SizedBox(height: 16),
                            Text(currentBooking.userName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(currentBooking.userEmail, style: const TextStyle(color: Colors.grey, fontSize: 16)),
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () async {
                                      final uri = Uri.parse('tel:${currentBooking.userPhone}');
                                      if (await canLaunchUrl(uri)) await launchUrl(uri);
                                    },
                                    icon: const Icon(Icons.phone),
                                    label: const Text('Call', style: TextStyle(fontWeight: FontWeight.bold)),
                                    style: ElevatedButton.styleFrom(backgroundColor: theme.colorScheme.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () async {
                                      final msg = Uri.encodeComponent("Hi ${currentBooking.userName}, this is ${currentBooking.turfName}. Confirming your slot for $startStr today!");
                                      final phoneClean = currentBooking.userPhone.replaceAll(RegExp(r'[^0-9]'), '');
                                      final uri = Uri.parse('https://wa.me/$phoneClean?text=$msg');
                                      if (await canLaunchUrl(uri)) await launchUrl(uri);
                                    },
                                    icon: const Icon(Icons.chat),
                                    label: const Text('WhatsApp', style: TextStyle(fontWeight: FontWeight.bold)),
                                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF25D366), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  final msg = Uri.encodeComponent("Match delayed by 10 mins due to previous game. Sorry for the wait!");
                                  final phoneClean = currentBooking.userPhone.replaceAll(RegExp(r'[^0-9]'), '');
                                  final uri = Uri.parse('https://wa.me/$phoneClean?text=$msg');
                                  if (await canLaunchUrl(uri)) await launchUrl(uri);
                                },
                                icon: const Icon(Icons.timer_outlined),
                                label: const Text('Notify Delayed (10m)'),
                                style: OutlinedButton.styleFrom(foregroundColor: Colors.orange.shade700, side: BorderSide(color: Colors.orange.shade200), padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
                              ),
                            ),
                            const Divider(height: 48, thickness: 1, color: Color(0xFFEEEEEE)),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.home_outlined, color: Colors.grey.shade600),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('Home Address', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                      const SizedBox(height: 4),
                                      _isLoadingProfile && !currentBooking.isManual
                                        ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                        : Text(currentBooking.isManual ? (currentBooking.userAddress.isNotEmpty ? currentBooking.userAddress : 'No manual address logged') : (playerProfile?['homeAddress']?.isNotEmpty == true ? playerProfile!['homeAddress'] : 'No address provided'), style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 32),
                      const Text('Facility Check', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.black87)),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: const [BoxShadow(color: Color(0x05000000), blurRadius: 10, offset: Offset(0, 4))]),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(child: Text(currentBooking.turfName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(20)),
                                  child: Text('+ ₹${currentBooking.totalPrice.toInt()}', style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.bold, fontSize: 16)),
                                ),
                              ],
                            ),
                            const Divider(height: 32, thickness: 1, color: Color(0xFFEEEEEE)),
                            Row(
                              children: [
                                Icon(Icons.calendar_today, color: Colors.blue.shade600, size: 20),
                                const SizedBox(width: 12),
                                Text(startStr, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Icon(Icons.access_time, color: Colors.orange.shade600, size: 20),
                                const SizedBox(width: 12),
                                Text('Until $endStr', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Icon(Icons.info_outline, color: Colors.grey.shade600, size: 20),
                                const SizedBox(width: 12),
                                Text('Status: ${currentBooking.status.toUpperCase()}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey.shade700)),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Icon(currentBooking.isManual ? Icons.money : Icons.credit_card, color: currentBooking.isManual ? Colors.green.shade600 : Colors.blue.shade600, size: 20),
                                const SizedBox(width: 12),
                                Text('Payment: ${currentBooking.isManual ? 'CASH' : 'ONLINE'}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: currentBooking.isManual ? Colors.green.shade700 : Colors.blue.shade700)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                  boxShadow: [BoxShadow(color: Color(0x1A000000), blurRadius: 20, offset: Offset(0, -5))],
                ),
                child: SafeArea(
                  child: currentBooking.status == 'confirmed'
                    ? ElevatedButton(
                        onPressed: () => _updateStatus('checked-in'),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade600, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                        child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.check_circle_outline), SizedBox(width: 8), Text('Mark as Arrived', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))]),
                      )
                    : currentBooking.status == 'checked-in'
                    ? ElevatedButton(
                        onPressed: () => _updateStatus('completed'),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade600, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                        child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.done_all), SizedBox(width: 8), Text('Check-Out / Completed', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))]),
                      )
                    : currentBooking.status == 'cancellation_pending'
                    ? Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _updateStatus('confirmed'),
                              style: OutlinedButton.styleFrom(foregroundColor: Colors.grey.shade700, side: BorderSide(color: Colors.grey.shade300), padding: const EdgeInsets.symmetric(vertical: 20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                              child: const Text('Reject Req.', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => _updateStatus('cancelled'),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                              child: const Text('Approve Refund', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      )
                    : Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(16)),
                        alignment: Alignment.center,
                        child: Text(
                          currentBooking.status == 'completed' ? 'Booking Completed Successfully' : 'Booking ${currentBooking.status.toUpperCase()}', 
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)
                        ),
                      ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

extension StringTakeExtension on String {
  String take(int n) => length <= n ? this : substring(0, n);
}

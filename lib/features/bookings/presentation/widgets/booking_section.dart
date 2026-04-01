import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:turfio/features/home/domain/turf_model.dart';
import 'package:turfio/features/bookings/data/booking_service.dart';
import 'package:turfio/features/bookings/domain/booking_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class BookingSection extends StatefulWidget {
  final TurfModel turf;

  const BookingSection({super.key, required this.turf});

  @override
  State<BookingSection> createState() => _BookingSectionState();
}

class _BookingSectionState extends State<BookingSection> {
  DateTime selectedDate = DateTime.now();
  TimeOfDay? startTime;
  TimeOfDay? endTime;
  
  final BookingService _bookingService = BookingService();
  bool isSubmitting = false;

  late Stream<List<BookingModel>> _occupiedSlotsStream;

  @override
  void initState() {
    super.initState();
    final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
    _occupiedSlotsStream = _bookingService.getOccupiedSlots(widget.turf.id, dateStr);
  }

  double get _durationInHours {
    if (startTime == null || endTime == null) return 0;
    final startDt = DateTime(2020, 1, 1, startTime!.hour, startTime!.minute);
    var endDt = DateTime(2020, 1, 1, endTime!.hour, endTime!.minute);
    if (endDt.isBefore(startDt) || endDt.isAtSameMomentAs(startDt)) {
      endDt = endDt.add(const Duration(days: 1));
    }
    return endDt.difference(startDt).inMinutes / 60.0;
  }

  double get totalPrice => _durationInHours * widget.turf.pricePerHour;

  Future<void> _confirmBooking(List<BookingModel> occupiedSlots) async {
    if (startTime == null || endTime == null) return;

    final startDt = DateTime(selectedDate.year, selectedDate.month, selectedDate.day, startTime!.hour, startTime!.minute);
    var endDt = DateTime(selectedDate.year, selectedDate.month, selectedDate.day, endTime!.hour, endTime!.minute);
    if (endTime!.hour <= startTime!.hour) {
      endDt = endDt.add(const Duration(days: 1));
    }

    bool hasOverlap = false;
    for (var slot in occupiedSlots) {
      if (startDt.isBefore(slot.endTime) && endDt.isAfter(slot.startTime)) {
        hasOverlap = true;
        break;
      }
    }

    if (hasOverlap) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Time overlaps with an occupied slot!'),
        backgroundColor: Colors.red,
      ));
      return;
    }

    setState(() => isSubmitting = true);

    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(FirebaseAuth.instance.currentUser!.uid).get();
      final uName = userDoc.data()?['displayName'] ?? FirebaseAuth.instance.currentUser?.displayName ?? 'Anonymous Player';
      final uPhone = userDoc.data()?['phone'] ?? 'No Phone Provided';

      final booking = BookingModel(
        id: '', 
        turfId: widget.turf.id,
        turfName: widget.turf.name,
        ownerId: widget.turf.ownerId,
        userId: FirebaseAuth.instance.currentUser?.uid ?? '',
        cancellationWindowHours: widget.turf.cancellationWindowHours,
        userEmail: FirebaseAuth.instance.currentUser?.email ?? 'anonymous',
        userName: uName,
        userPhone: uPhone,
        userAddress: '',
        date: DateFormat('yyyy-MM-dd').format(selectedDate),
        startTime: startDt,
        endTime: endDt,
        totalPrice: totalPrice,
        status: 'confirmed',
        createdAt: DateTime.now(),
      );

      await _bookingService.createBooking(booking);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Booking Confirmed! Total: ₹${totalPrice.toInt()}'),
          backgroundColor: Colors.green,
        ));
        setState(() {
          startTime = null;
          endTime = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error saving booking: $e'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) {
        setState(() => isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Book a Slot', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          
          SizedBox(
            height: 80,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 14,
              itemBuilder: (context, index) {
                final date = DateTime.now().add(Duration(days: index));
                final isSelected = date.day == selectedDate.day && date.month == selectedDate.month;
                return GestureDetector(
                  onTap: () => setState(() {
                    selectedDate = date;
                    startTime = null;
                    endTime = null;
                    final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
                    _occupiedSlotsStream = _bookingService.getOccupiedSlots(widget.turf.id, dateStr);
                  }),
                  child: Container(
                    width: 60,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? theme.colorScheme.primary : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 4, offset: Offset(0, 2))],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(DateFormat('E').format(date), style: TextStyle(color: isSelected ? Colors.white : Colors.grey, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text(date.day.toString(), style: TextStyle(fontSize: 18, color: isSelected ? Colors.white : Colors.black, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),

          StreamBuilder<List<BookingModel>>(
            key: ValueKey(selectedDate),
            stream: _occupiedSlotsStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: Padding(padding: EdgeInsets.all(24.0), child: CircularProgressIndicator()));
              }

              List<BookingModel> occupiedSlots = [];
              if (snapshot.hasData && snapshot.data != null) {
                occupiedSlots = snapshot.data!;
                // ignore: avoid_print
                print('UI: Rendering ${occupiedSlots.length} booked chips');
              }

              bool hasOverlap = false;
              if (startTime != null && endTime != null) {
                final startDt = DateTime(selectedDate.year, selectedDate.month, selectedDate.day, startTime!.hour, startTime!.minute);
                var endDt = DateTime(selectedDate.year, selectedDate.month, selectedDate.day, endTime!.hour, endTime!.minute);
                if (endTime!.hour <= startTime!.hour) endDt = endDt.add(const Duration(days: 1));

                for (var slot in occupiedSlots) {
                  if (startDt.isBefore(slot.endTime) && endDt.isAfter(slot.startTime)) {
                    hasOverlap = true;
                    break;
                  }
                }
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Already Booked Today', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 12),
                  if (occupiedSlots.isEmpty)
                    const Text("No bookings yet. All slots available!", style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic))
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: occupiedSlots.map((slot) {
                        final startStr = DateFormat('h:mm a').format(slot.startTime);
                        final endStr = DateFormat('h:mm a').format(slot.endTime);
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.red.shade200),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.lock_clock, size: 14, color: Colors.red.shade700),
                              const SizedBox(width: 6),
                              Text('$startStr - $endStr', style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.bold, fontSize: 13)),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  const SizedBox(height: 32),

                  Row(
                    children: [
                      Expanded(
                        child: _TimePickerButton(
                          label: 'Start Time',
                          time: startTime,
                          hasError: hasOverlap,
                          onTap: () async {
                            final time = await showTimePicker(context: context, initialTime: startTime ?? const TimeOfDay(hour: 18, minute: 0));
                            if (time != null) setState(() => startTime = time);
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _TimePickerButton(
                          label: 'End Time',
                          time: endTime,
                          hasError: hasOverlap,
                          onTap: () async {
                            final time = await showTimePicker(context: context, initialTime: endTime ?? const TimeOfDay(hour: 19, minute: 0));
                            if (time != null) setState(() => endTime = time);
                          },
                        ),
                      ),
                    ],
                  ),
                  
                  if (hasOverlap)
                    Container(
                      margin: const EdgeInsets.only(top: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12)),
                      child: Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, color: Colors.red.shade700, size: 20),
                          const SizedBox(width: 8),
                          Expanded(child: Text('⚠️ This time range overlaps with an existing booking.', style: TextStyle(color: Colors.red.shade900, fontWeight: FontWeight.bold, fontSize: 13))),
                        ],
                      ),
                    ),
                  
                  const SizedBox(height: 24),
                  
                  if (_durationInHours > 0 && !hasOverlap)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withAlpha(25),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${_durationInHours.toStringAsFixed(1)} Hours @ ₹${widget.turf.pricePerHour.toInt()}/hr', style: const TextStyle(color: Colors.black54), overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 4),
                                Text('Total: ₹${totalPrice.toInt()}', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          isSubmitting
                              ? const Padding(
                                  padding: EdgeInsets.all(8.0),
                                  child: CircularProgressIndicator(),
                                )
                              : ElevatedButton(
                                  onPressed: () => _confirmBooking(occupiedSlots),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: theme.colorScheme.primary,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                  ),
                                  child: const Text('Confirm', style: TextStyle(fontWeight: FontWeight.bold)),
                                )
                        ],
                      ),
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: null,
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.grey.shade300, foregroundColor: Colors.grey.shade600, padding: const EdgeInsets.symmetric(vertical: 16)),
                        child: Text(hasOverlap ? 'Slot Unavailable' : 'Select time to book', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TimePickerButton extends StatelessWidget {
  final String label;
  final TimeOfDay? time;
  final bool hasError;
  final VoidCallback onTap;

  const _TimePickerButton({required this.label, required this.time, required this.hasError, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        decoration: BoxDecoration(
          color: hasError ? Colors.red.shade50 : Colors.white, 
          borderRadius: BorderRadius.circular(16), 
          border: Border.all(color: hasError ? Colors.red.shade400 : Colors.grey.shade200, width: hasError ? 2 : 1)
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: hasError ? Colors.red.shade700 : Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(time != null ? time!.format(context) : 'Select', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: hasError ? Colors.red.shade900 : Colors.black87)),
          ],
        ),
      ),
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:turfio/features/bookings/domain/booking_model.dart';

class BookingService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  // Stream occupied slots for a specific turf and date
  Stream<List<BookingModel>> getOccupiedSlots(String turfId, String dateStr) {
    return _firestore
        .collection('bookings')
        .where('turfId', isEqualTo: turfId)
        .where('date', isEqualTo: dateStr)
        .orderBy('startTime', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => BookingModel.fromMap(doc.data(), doc.id))
          .where((booking) => booking.status != 'cancelled')
          .toList();
    });
  }

  // Check if a desired time slot overlaps with any occupied slot
  bool isSlotAvailable(DateTime desiredStart, DateTime desiredEnd, List<BookingModel> occupiedSlots) {
    for (var slot in occupiedSlots) {
      if (desiredStart.isBefore(slot.endTime) && desiredEnd.isAfter(slot.startTime)) {
        return false;
      }
    }
    return true;
  }

  // Get all bookings for a user
  Stream<List<BookingModel>> getUserBookings(String userId) {
    return _firestore
        .collection('bookings')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => BookingModel.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  // Create a booking
  Future<void> createBooking(BookingModel booking) async {
    await _firestore.collection('bookings').add(booking.toMap());
  }
}

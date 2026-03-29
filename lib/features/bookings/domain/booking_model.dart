import 'package:cloud_firestore/cloud_firestore.dart';

class BookingModel {
  final String id;
  final String turfId;
  final String turfName;
  final String ownerId;
  final String userId;
  final String userEmail;
  final DateTime startTime;
  final DateTime endTime;
  final double totalPrice;
  final String status;

  BookingModel({
    required this.id,
    required this.turfId,
    required this.turfName,
    required this.ownerId,
    required this.userId,
    required this.userEmail,
    required this.startTime,
    required this.endTime,
    required this.totalPrice,
    required this.status,
  });

  factory BookingModel.fromMap(Map<String, dynamic> map, String id) {
    return BookingModel(
      id: id,
      turfId: map['turfId'] ?? '',
      turfName: map['turfName'] ?? 'Unknown Turf',
      ownerId: map['ownerId'] ?? '',
      userId: map['userId'] ?? '',
      userEmail: map['userEmail'] ?? 'anonymous',
      startTime: (map['startTime'] as Timestamp).toDate(),
      endTime: (map['endTime'] as Timestamp).toDate(),
      totalPrice: (map['totalPrice'] ?? 0).toDouble(),
      status: map['status'] ?? 'pending',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'turfId': turfId,
      'turfName': turfName,
      'ownerId': ownerId,
      'userId': userId,
      'userEmail': userEmail,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'totalPrice': totalPrice,
      'status': status,
    };
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

class BookingModel {
  final String id;
  final String turfId;
  final String turfName;
  final String ownerId;
  final String userId;
  final String userEmail;
  final int cancellationWindowHours;
  final DateTime startTime;
  final DateTime endTime;
  final double totalPrice;
  final String status;
  final DateTime createdAt;

  BookingModel({
    required this.id,
    required this.turfId,
    required this.turfName,
    required this.ownerId,
    required this.userId,
    required this.userEmail,
    required this.cancellationWindowHours,
    required this.startTime,
    required this.endTime,
    required this.totalPrice,
    required this.status,
    required this.createdAt,
  });

  factory BookingModel.fromMap(Map<String, dynamic> map, String id) {
    return BookingModel(
      id: id,
      turfId: map['turfId'] ?? '',
      turfName: map['turfName'] ?? 'Unknown Turf',
      ownerId: map['ownerId'] ?? '',
      userId: map['userId'] ?? '',
      userEmail: map['userEmail'] ?? 'anonymous',
      cancellationWindowHours: map['cancellationWindowHours'] ?? 6,
      startTime: (map['startTime'] as Timestamp).toDate(),
      endTime: (map['endTime'] as Timestamp).toDate(),
      totalPrice: (map['totalPrice'] ?? 0).toDouble(),
      status: map['status'] ?? 'pending',
      createdAt: map['createdAt'] != null ? (map['createdAt'] as Timestamp).toDate() : DateTime.now().subtract(const Duration(days: 365)),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'turfId': turfId,
      'turfName': turfName,
      'ownerId': ownerId,
      'userId': userId,
      'userEmail': userEmail,
      'cancellationWindowHours': cancellationWindowHours,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'totalPrice': totalPrice,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

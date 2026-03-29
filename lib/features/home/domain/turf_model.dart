
class TurfModel {
  final String id;
  final String name;
  final String location;
  final double pricePerHour;
  final double rating;
  final String imageUrl;
  final String ownerId;

  TurfModel({
    required this.id,
    required this.name,
    required this.location,
    required this.pricePerHour,
    required this.rating,
    required this.imageUrl,
    required this.ownerId,
  });

  factory TurfModel.fromMap(Map<String, dynamic> map, String id) {
    return TurfModel(
      id: id,
      name: map['name'] ?? '',
      location: map['location'] ?? '',
      pricePerHour: (map['pricePerHour'] ?? 0).toDouble(),
      rating: (map['rating'] ?? 0).toDouble(),
      imageUrl: map['imageUrl'] ?? '',
      ownerId: map['ownerId'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'location': location,
      'pricePerHour': pricePerHour,
      'rating': rating,
      'imageUrl': imageUrl,
      'ownerId': ownerId,
    };
  }
}

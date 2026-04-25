class TurfModel {
  final String id;
  final String ownerId;
  final String name;
  final String location;
  final double pricePerHour;
  final String imageUrl;
  final List<String> imageUrls;
  final String mapsLink;
  final double rating;
  final String groundType;
  final List<String> sports;
  final List<String> amenities;
  final bool isPeakHourPricingEnabled;
  final String description;
  final int cancellationWindowHours;
  final bool isSponsored;
  final double latitude;
  final double longitude;
  double? distanceKm;

  TurfModel({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.location,
    required this.pricePerHour,
    required this.imageUrl,
    required this.imageUrls,
    required this.mapsLink,
    required this.rating,
    required this.groundType,
    required this.sports,
    required this.amenities,
    required this.isPeakHourPricingEnabled,
    required this.description,
    required this.cancellationWindowHours,
    this.isSponsored = false,
    this.latitude = 0.0,
    this.longitude = 0.0,
    this.distanceKm,
  });

  factory TurfModel.fromMap(Map<String, dynamic> map, String id) {
    return TurfModel(
      id: id,
      ownerId: map['ownerId'] ?? '',
      name: map['name'] ?? '',
      location: map['location'] ?? '',
      pricePerHour: (map['pricePerHour'] ?? 0).toDouble(),
      imageUrl: map['imageUrl'] ?? '',
      imageUrls: map['imageUrls'] != null ? List<String>.from(map['imageUrls']) : [map['imageUrl'] ?? ''],
      mapsLink: map['mapsLink'] ?? '',
      rating: (map['rating'] ?? 0).toDouble(),
      groundType: map['groundType'] ?? 'Natural Grass',
      sports: List<String>.from(map['sports'] ?? []),
      amenities: List<String>.from(map['amenities'] ?? []),
      isPeakHourPricingEnabled: map['isPeakHourPricingEnabled'] ?? false,
      description: map['description'] ?? 'A premium sports facility.',
      cancellationWindowHours: map['cancellationWindowHours'] ?? 6,
      isSponsored: map['isSponsored'] ?? false,
      latitude: (map['latitude'] ?? map['lat'] ?? 0.0).toDouble(),
      longitude: (map['longitude'] ?? map['lng'] ?? 0.0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ownerId': ownerId,
      'name': name,
      'location': location,
      'pricePerHour': pricePerHour,
      'imageUrl': imageUrl,
      'imageUrls': imageUrls,
      'mapsLink': mapsLink,
      'rating': rating,
      'groundType': groundType,
      'sports': sports,
      'amenities': amenities,
      'isPeakHourPricingEnabled': isPeakHourPricingEnabled,
      'description': description,
      'cancellationWindowHours': cancellationWindowHours,
      'isSponsored': isSponsored,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}

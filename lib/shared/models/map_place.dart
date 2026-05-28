// map_place.dart — uses plain lat/lng doubles (no google_maps_flutter dependency)

enum PlaceType {
  artisan('Artisan', 'Skilled craftspeople and artists'),
  touristSpot('Tourist Spot', 'Popular attractions and landmarks'),
  localFood('Local Shops', 'Local shops, markets, and traditional vendors');

  const PlaceType(this.label, this.description);

  final String label;
  final String description;
}

class MapPlace {
  final String id;
  final String name;
  final String description;
  final double latitude;
  final double longitude;
  final PlaceType type;
  final String? imageUrl;
  final double? rating;
  final int? reviewCount;
  final String? address;
  final String? phoneNumber;
  final List<String>? openingHours;
  final String? website;
  final Map<String, dynamic>? additionalInfo;

  const MapPlace({
    required this.id,
    required this.name,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.type,
    this.imageUrl,
    this.rating,
    this.reviewCount,
    this.address,
    this.phoneNumber,
    this.openingHours,
    this.website,
    this.additionalInfo,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is MapPlace && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'MapPlace(id: $id, name: $name, type: ${type.label})';
}

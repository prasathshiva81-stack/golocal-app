import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import '../models/map_place.dart';

/// MapService — fully free, uses OpenStreetMap Nominatim for geocoding.
/// No API key required. Mock place data bundled for offline/demo use.
class MapService {
  // ── Location helpers ───────────────────────────────────────────────────────
  static Future<bool> checkLocationPermissions() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  static Future<bool> isLocationServiceEnabled() =>
      Geolocator.isLocationServiceEnabled();

  static Future<({double latitude, double longitude})>
      getCurrentLocation() async {
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
    return (latitude: pos.latitude, longitude: pos.longitude);
  }

  // ── Nominatim reverse-geocode (free, no key) ───────────────────────────────
  /// Returns a human-readable address for lat/lng using OpenStreetMap Nominatim.
  static Future<String?> reverseGeocode(
      double lat, double lng) async {
    try {
      final uri = Uri.parse(
          'https://nominatim.openstreetmap.org/reverse?lat=$lat&lon=$lng&format=json');
      final res = await http.get(uri,
          headers: {'User-Agent': 'GoLocalApp/1.0 (golocal@example.com)'});
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data['display_name'] as String?;
      }
    } catch (_) {}
    return null;
  }

  // ── Place search using OSM Nominatim ──────────────────────────────────────
  static Future<List<MapPlace>> searchPlaces({
    required String query,
    double? lat,
    double? lng,
  }) async {
    try {
      final params = {
        'q': query,
        'format': 'json',
        'limit': '10',
        'addressdetails': '1',
      };
      if (lat != null && lng != null) {
        params['viewbox'] =
            '${lng - 0.5},${lat + 0.5},${lng + 0.5},${lat - 0.5}';
        params['bounded'] = '1';
      }
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', params);
      final res = await http.get(uri,
          headers: {'User-Agent': 'GoLocalApp/1.0 (golocal@example.com)'});

      if (res.statusCode == 200) {
        final List<dynamic> results = jsonDecode(res.body);
        return results.map((r) {
          final addr = r['address'] as Map<String, dynamic>? ?? {};
          return MapPlace(
            id: r['place_id'].toString(),
            name: r['display_name'].toString().split(',').first,
            description: r['display_name'] as String,
            latitude: double.parse(r['lat'].toString()),
            longitude: double.parse(r['lon'].toString()),
            type: PlaceType.touristSpot,
            address: [addr['road'], addr['city'], addr['state']]
                .where((v) => v != null)
                .join(', '),
          );
        }).toList();
      }
    } catch (_) {}
    // Return subset of mock data matching query
    return getAllMockPlaces()
        .where((p) =>
            p.name.toLowerCase().contains(query.toLowerCase()) ||
            p.description.toLowerCase().contains(query.toLowerCase()))
        .take(8)
        .toList();
  }

  // ── Nearby places (filtered from bundled mock data) ───────────────────────
  static Future<List<MapPlace>> getNearbyPlaces({
    required double latitude,
    required double longitude,
    required PlaceType type,
    double radiusInMeters = 5000,
  }) async {
    return getAllMockPlaces()
        .where((p) => p.type == type)
        .where((p) {
          final dist = Geolocator.distanceBetween(
              latitude, longitude, p.latitude, p.longitude);
          return dist <= 50000; // 50 km for demo
        })
        .toList();
  }

  // ── Bundled mock data (Pondicherry / Tamil Nadu) ───────────────────────────
  static List<MapPlace> getAllMockPlaces() => [
        // Artisans
        const MapPlace(
          id: 'artisan_1',
          name: 'Rajan Pottery Works',
          description: 'Traditional terracotta pottery passed down 4 generations',
          latitude: 11.9390,
          longitude: 79.8170,
          type: PlaceType.artisan,
          imageUrl:
              'https://images.unsplash.com/photo-1565193566173-7a0ee3dbe261?w=500',
          rating: 4.8,
          reviewCount: 124,
          address: 'Villianur Road, Pondicherry',
          phoneNumber: '+91-413-2334567',
        ),
        const MapPlace(
          id: 'artisan_2',
          name: 'Meera Handlooms',
          description: 'Handwoven silk and cotton using traditional techniques',
          latitude: 11.9350,
          longitude: 79.8150,
          type: PlaceType.artisan,
          imageUrl:
              'https://images.unsplash.com/photo-1558618666-fcd25c85cd64?w=500',
          rating: 4.6,
          reviewCount: 89,
          address: 'Kamaraj Salai, Pondicherry',
          phoneNumber: '+91-413-2335678',
        ),
        const MapPlace(
          id: 'artisan_3',
          name: 'Arjun Wood Craft',
          description: 'Intricate wood carvings inspired by temple art',
          latitude: 11.9500,
          longitude: 79.8050,
          type: PlaceType.artisan,
          imageUrl:
              'https://images.unsplash.com/photo-1608501078713-8e445a709b39?w=500',
          rating: 4.7,
          reviewCount: 67,
          address: 'Ariyankuppam, Pondicherry',
        ),
        const MapPlace(
          id: 'artisan_4',
          name: 'Lakshmi Jewellers',
          description: 'Traditional South Indian gold and silver jewellery',
          latitude: 11.9380,
          longitude: 79.8200,
          type: PlaceType.artisan,
          imageUrl:
              'https://images.unsplash.com/photo-1515562141207-7a88fb7ce338?w=500',
          rating: 4.9,
          reviewCount: 210,
          address: 'Nehru Street, Pondicherry',
          phoneNumber: '+91-413-2336789',
        ),
        const MapPlace(
          id: 'artisan_5',
          name: 'Pillai Leather Craft',
          description: 'Hand-stitched leather bags and traditional footwear',
          latitude: 11.9440,
          longitude: 79.8090,
          type: PlaceType.artisan,
          imageUrl:
              'https://images.unsplash.com/photo-1548036328-c9fa89d128fa?w=500',
          rating: 4.4,
          reviewCount: 45,
          address: 'Mission Street, Pondicherry',
        ),

        // Tourist Spots
        const MapPlace(
          id: 'tourist_1',
          name: 'Promenade Beach',
          description:
              'Iconic 1.5 km seafront promenade, heart of Pondicherry with French-era statues',
          latitude: 11.9316,
          longitude: 79.8358,
          type: PlaceType.touristSpot,
          imageUrl:
              'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=500',
          rating: 4.7,
          reviewCount: 3456,
          address: 'Beach Road, Pondicherry',
        ),
        const MapPlace(
          id: 'tourist_2',
          name: 'Sri Aurobindo Ashram',
          description:
              'Spiritual community founded by Sri Aurobindo, a place of peace and meditation',
          latitude: 11.9344,
          longitude: 79.8335,
          type: PlaceType.touristSpot,
          imageUrl:
              'https://images.unsplash.com/photo-1492691527719-9d1e07e534b4?w=500',
          rating: 4.8,
          reviewCount: 2100,
          address: 'Rue de la Marine, Pondicherry',
        ),
        const MapPlace(
          id: 'tourist_3',
          name: 'Basilica of Sacred Heart of Jesus',
          description:
              'Gothic-style French cathedral with stunning stained-glass windows',
          latitude: 11.9370,
          longitude: 79.8290,
          type: PlaceType.touristSpot,
          imageUrl:
              'https://images.unsplash.com/photo-1548919914-071e3f9b0e2d?w=500',
          rating: 4.6,
          reviewCount: 1780,
          address: 'South Boulevard, Pondicherry',
        ),
        const MapPlace(
          id: 'tourist_4',
          name: 'Manakula Vinayagar Temple',
          description:
              'Ancient Hindu temple dedicated to Lord Ganesha, dating back over 500 years',
          latitude: 11.9348,
          longitude: 79.8313,
          type: PlaceType.touristSpot,
          imageUrl:
              'https://images.unsplash.com/photo-1545293527-e26058c5b48b?w=500',
          rating: 4.9,
          reviewCount: 4200,
          address: 'Manakula Vinayagar Street, White Town, Pondicherry',
        ),
        const MapPlace(
          id: 'tourist_5',
          name: 'Paradise Beach',
          description:
              'Secluded beach accessible only by boat, perfect for a quiet escape',
          latitude: 11.9200,
          longitude: 79.8400,
          type: PlaceType.touristSpot,
          imageUrl:
              'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=500',
          rating: 4.3,
          reviewCount: 1240,
          address: 'Paradise Beach Road, Pondicherry',
        ),
        const MapPlace(
          id: 'tourist_6',
          name: 'Auroville Matrimandir',
          description:
              'Iconic golden meditation dome surrounded by beautiful gardens',
          latitude: 11.9550,
          longitude: 79.8100,
          type: PlaceType.touristSpot,
          imageUrl:
              'https://images.unsplash.com/photo-1582407947304-fd86f028f716?w=500',
          rating: 4.7,
          reviewCount: 2890,
          address: 'Auroville, Pondicherry',
        ),

        // Local Food
        const MapPlace(
          id: 'food_1',
          name: 'Ananda Bhavan Sweets',
          description:
              'Traditional South Indian sweets — famous for Pondicherry laddu and murukku',
          latitude: 11.9420,
          longitude: 79.8200,
          type: PlaceType.localFood,
          imageUrl:
              'https://images.unsplash.com/photo-1606313564200-e75d5e30476c?w=500',
          rating: 4.6,
          reviewCount: 234,
          address: 'MG Road, Pondicherry',
          phoneNumber: '+91-413-2336789',
        ),
        const MapPlace(
          id: 'food_2',
          name: 'French Colony Bakery',
          description:
              'Authentic French pastries and bread maintaining colonial baking traditions since 1960',
          latitude: 11.9340,
          longitude: 79.8280,
          type: PlaceType.localFood,
          imageUrl:
              'https://images.unsplash.com/photo-1555507036-ab794f575c5f?w=500',
          rating: 4.8,
          reviewCount: 456,
          address: 'Suffren Street, French Quarter, Pondicherry',
          phoneNumber: '+91-413-2337890',
        ),
        const MapPlace(
          id: 'food_3',
          name: 'Pondicherry Spice Market',
          description:
              'Traditional spice shop with authentic South Indian masalas and cooking ingredients',
          latitude: 11.9460,
          longitude: 79.8160,
          type: PlaceType.localFood,
          imageUrl:
              'https://images.unsplash.com/photo-1596040033229-a9821ebd058d?w=500',
          rating: 4.5,
          reviewCount: 123,
          address: 'Market Street, Tamil Quarter, Pondicherry',
          phoneNumber: '+91-413-2339012',
        ),
        const MapPlace(
          id: 'food_4',
          name: 'Auroville Organic Farm Shop',
          description:
              'Organic vegetables, fruits, and healthy food products from Auroville community farms',
          latitude: 11.9520,
          longitude: 79.8120,
          type: PlaceType.localFood,
          imageUrl:
              'https://images.unsplash.com/photo-1506976785307-8732e854ad03?w=500',
          rating: 4.7,
          reviewCount: 345,
          address: 'Auroville Road, Pondicherry',
          phoneNumber: '+91-413-2341234',
        ),
        const MapPlace(
          id: 'food_5',
          name: 'Tamil Traditional Tea Stall',
          description:
              'Authentic South Indian tea and coffee with traditional vadai and bondas',
          latitude: 11.9480,
          longitude: 79.8080,
          type: PlaceType.localFood,
          imageUrl:
              'https://images.unsplash.com/photo-1571934811356-5cc061b6821f?w=500',
          rating: 4.2,
          reviewCount: 89,
          address: 'Old Bus Stand, Tamil Quarter, Pondicherry',
          phoneNumber: '+91-413-2342345',
        ),
        const MapPlace(
          id: 'food_6',
          name: 'Heritage Sweet House',
          description:
              'Family-run shop specialising in traditional Pondicherry sweets and French-inspired desserts',
          latitude: 11.9320,
          longitude: 79.8230,
          type: PlaceType.localFood,
          imageUrl:
              'https://images.unsplash.com/photo-1518047601542-79f18c655718?w=500',
          rating: 4.6,
          reviewCount: 201,
          address: 'Heritage Street, French Quarter, Pondicherry',
          phoneNumber: '+91-413-2343456',
        ),
      ];
}

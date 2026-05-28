import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/models/map_place.dart';
import '../../../../shared/services/map_service.dart';
import '../../../../shared/widgets/custom_network_image.dart';

class MapViewWidget extends StatefulWidget {
  const MapViewWidget({super.key});

  @override
  State<MapViewWidget> createState() => _MapViewWidgetState();
}

class _MapViewWidgetState extends State<MapViewWidget>
    with AutomaticKeepAliveClientMixin {
  final MapController _mapController = MapController();

  double _lat = 11.9416; // Pondicherry default
  double _lng = 79.8083;

  List<MapPlace> _places = [];
  PlaceType _selectedType = PlaceType.artisan;
  bool _isLoading = false;
  StreamSubscription<Position>? _locationSub;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _initLocation();
    _loadPlaces();
  }

  @override
  void dispose() {
    _locationSub?.cancel();
    super.dispose();
  }

  Future<void> _initLocation() async {
    try {
      final hasPerm = await MapService.checkLocationPermissions();
      if (!hasPerm) return;
      final isEnabled = await MapService.isLocationServiceEnabled();
      if (!isEnabled) return;

      final loc = await MapService.getCurrentLocation();
      if (!mounted) return;
      setState(() {
        _lat = loc.latitude;
        _lng = loc.longitude;
      });
      _mapController.move(LatLng(_lat, _lng), 14);

      // Live tracking
      _locationSub = Geolocator.getPositionStream(
        locationSettings:
            const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 20),
      ).listen((pos) {
        if (mounted) setState(() { _lat = pos.latitude; _lng = pos.longitude; });
      });
    } catch (_) {}
  }

  Future<void> _loadPlaces() async {
    setState(() => _isLoading = true);
    final all = MapService.getAllMockPlaces();
    setState(() {
      _places = all;
      _isLoading = false;
    });
  }

  void _filterByType(PlaceType type) {
    setState(() {
      _selectedType = type;
      _places = MapService.getAllMockPlaces()
          .where((p) => p.type == type)
          .toList();
    });
  }

  Color _typeColor(PlaceType type) {
    switch (type) {
      case PlaceType.artisan:
        return Colors.purple;
      case PlaceType.touristSpot:
        return Colors.green;
      case PlaceType.localFood:
        return Colors.orange;
    }
  }

  List<MapPlace> get _visiblePlaces =>
      _places.where((p) => p.type == _selectedType).toList();

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Stack(
      children: [
        // ── flutter_map (OpenStreetMap — 100% free) ──────────────────────────
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: LatLng(_lat, _lng),
            initialZoom: 14.0,
          ),
          children: [
            TileLayer(
              urlTemplate:
                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.golocal.app',
            ),
            MarkerLayer(
              markers: [
                // User location
                Marker(
                  point: LatLng(_lat, _lng),
                  width: 36,
                  height: 36,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(Icons.person,
                        color: Colors.white, size: 18),
                  ),
                ),
                // Place markers
                ..._visiblePlaces.map((place) => Marker(
                      point: LatLng(place.latitude, place.longitude),
                      width: 36,
                      height: 36,
                      child: GestureDetector(
                        onTap: () => _showPlaceDetails(place),
                        child: Container(
                          decoration: BoxDecoration(
                            color: _typeColor(place.type),
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: Colors.white, width: 2),
                          ),
                          child: Icon(
                            place.type == PlaceType.artisan
                                ? Icons.handyman
                                : place.type == PlaceType.touristSpot
                                    ? Icons.place
                                    : Icons.storefront,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    )),
              ],
            ),
          ],
        ),

        // ── Type filter bar ──────────────────────────────────────────────────
        Positioned(
          top: 12,
          left: 0,
          right: 0,
          child: _buildTypeSelector(),
        ),

        // ── Loading ──────────────────────────────────────────────────────────
        if (_isLoading)
          const Positioned.fill(
            child: Center(child: CircularProgressIndicator()),
          ),

        // ── My location button ───────────────────────────────────────────────
        Positioned(
          bottom: 30,
          right: 20,
          child: FloatingActionButton(
            heroTag: 'map_location_fab',
            mini: true,
            backgroundColor: Colors.white,
            foregroundColor: AppColors.primary,
            onPressed: () {
              _mapController.move(LatLng(_lat, _lng), 15);
            },
            child: const Icon(Icons.my_location),
          ),
        ),
      ],
    );
  }

  Widget _buildTypeSelector() {
    return Container(
      height: 48,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: PlaceType.values.map((type) {
          final selected = type == _selectedType;
          return Expanded(
            child: GestureDetector(
              onTap: () => _filterByType(type),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                      color: selected
                          ? AppColors.primary
                          : Colors.grey.shade300),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black12,
                        blurRadius: 4,
                        offset: const Offset(0, 2))
                  ],
                ),
                child: Center(
                  child: Text(
                    type.label,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: selected ? Colors.white : AppColors.textLight,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  void _showPlaceDetails(MapPlace place) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PlaceDetailsSheet(place: place),
    );
  }
}

// ── Bottom sheet ─────────────────────────────────────────────────────────────
class _PlaceDetailsSheet extends StatelessWidget {
  final MapPlace place;
  const _PlaceDetailsSheet({required this.place});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.55,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (place.imageUrl != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CustomNetworkImage(
                    imageUrl: place.imageUrl!,
                    width: 80, height: 80, fit: BoxFit.cover,
                  ),
                ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(place.name,
                        style: AppTextStyles.titleLarge.copyWith(
                            color: AppColors.textLight,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary
                            .withAlpha((255 * 0.1).round()),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(place.type.label,
                          style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w500)),
                    ),
                    if (place.rating != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.star,
                              color: Colors.amber, size: 16),
                          const SizedBox(width: 4),
                          Text('${place.rating}',
                              style: AppTextStyles.bodySmall.copyWith(
                                  fontWeight: FontWeight.w600)),
                          if (place.reviewCount != null)
                            Text(' (${place.reviewCount} reviews)',
                                style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textSubtle)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(place.description,
              style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textLight, height: 1.5)),
          if (place.address != null) ...[
            const SizedBox(height: 12),
            Row(children: [
              Icon(Icons.location_on,
                  color: AppColors.textSubtle, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(place.address!,
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: AppColors.textSubtle)),
              ),
            ]),
          ],
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.directions),
                  label: const Text('Directions'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              if (place.phoneNumber != null) ...[
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Icon(Icons.call),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

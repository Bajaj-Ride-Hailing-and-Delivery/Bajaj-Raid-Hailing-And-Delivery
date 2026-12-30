import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as osm;
import 'package:url_launcher/url_launcher.dart';
import 'package:passenger_app/l10n/app_localizations.dart';

enum MapLayerMode {
  osm, // OpenStreetMap standard raster roads
  satellite, // Esri satellite imagery with road and place overlays
}

/// OpenStreetMap and Esri tile layers for the Debre Markos Smart Taxi app.
class DebreMarkosMapView extends StatefulWidget {
  final MapController mapController;
  final osm.LatLng initialCenter;
  final double initialZoom;
  final List<Marker> markers;
  final List<Polyline> polylines;
  final List<CircleMarker> circles;
  final VoidCallback? onMapReady;
  final void Function(TapPosition, osm.LatLng)? onTap;
  final double bottomPadding;
  final bool showLayerSwitcher;
  final bool showMyLocationButton;
  final osm.LatLng? myLocation;
  final VoidCallback? onMyLocationTap;

  const DebreMarkosMapView({
    super.key,
    required this.mapController,
    this.initialCenter = const osm.LatLng(10.3357, 37.7285),
    this.initialZoom = 15.0,
    this.markers = const [],
    this.polylines = const [],
    this.circles = const [],
    this.onMapReady,
    this.onTap,
    this.bottomPadding = 0,
    this.showLayerSwitcher = true,
    this.showMyLocationButton = true,
    this.myLocation,
    this.onMyLocationTap,
  });

  @override
  State<DebreMarkosMapView> createState() => _DebreMarkosMapViewState();
}

class _DebreMarkosMapViewState extends State<DebreMarkosMapView> {
  MapLayerMode _currentMode = MapLayerMode.osm;

  void _cycleLayer() {
    setState(() {
      if (_currentMode == MapLayerMode.satellite) {
        _currentMode = MapLayerMode.osm;
      } else {
        _currentMode = MapLayerMode.satellite;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Stack(
      children: [
        FlutterMap(
          mapController: widget.mapController,
          options: MapOptions(
            initialCenter: widget.initialCenter,
            initialZoom: widget.initialZoom,
            minZoom: 10.0,
            maxZoom: 18.5,
            onMapReady: widget.onMapReady,
            onTap: widget.onTap,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            if (_currentMode == MapLayerMode.satellite) ...[
              // 1. High-Resolution Photorealistic Satellite Base Layer (ESRI World Imagery)
              TileLayer(
                key: const ValueKey('satellite_base'),
                urlTemplate:
                    'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
                maxZoom: 19,
                maxNativeZoom: 18,
                userAgentPackageName: 'com.smartbajaj.passenger.passenger_app',
                tileProvider: NetworkTileProvider(),
              ),
              // 2. High-Contrast Transparent Roads & Streets Overlay
              TileLayer(
                key: const ValueKey('satellite_transportation'),
                urlTemplate:
                    'https://server.arcgisonline.com/ArcGIS/rest/services/Reference/World_Transportation/MapServer/tile/{z}/{y}/{x}',
                maxZoom: 19,
                maxNativeZoom: 18,
                userAgentPackageName: 'com.smartbajaj.passenger.passenger_app',
                tileProvider: NetworkTileProvider(),
              ),
              // 3. Local Boundaries & Place Names Overlay
              TileLayer(
                key: const ValueKey('satellite_places'),
                urlTemplate:
                    'https://server.arcgisonline.com/ArcGIS/rest/services/Reference/World_Boundaries_and_Places/MapServer/tile/{z}/{y}/{x}',
                maxZoom: 19,
                maxNativeZoom: 18,
                tileProvider: NetworkTileProvider(),
              ),
            ] else ...[
              // OpenStreetMap Humanitarian / Clean Road Network (Unrestricted CORS for Web & Mobile)
              TileLayer(
                key: const ValueKey('osm_standard'),
                urlTemplate:
                    'https://{s}.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png',
                fallbackUrl: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                subdomains: const ['a', 'b', 'c'],
                maxZoom: 19,
                userAgentPackageName: 'com.smartbajaj.passenger.passenger_app',
                tileProvider: NetworkTileProvider(),
              ),
            ],
            if (widget.circles.isNotEmpty) CircleLayer(circles: widget.circles),
            if (widget.polylines.isNotEmpty)
              PolylineLayer(polylines: widget.polylines),
            if (widget.markers.isNotEmpty) MarkerLayer(markers: widget.markers),
            RichAttributionWidget(
              attributions: _currentMode == MapLayerMode.satellite
                  ? [
                      TextSourceAttribution(
                        'Esri',
                        onTap: () =>
                            launchUrl(Uri.parse('https://www.esri.com/')),
                      ),
                      TextSourceAttribution(
                        'OpenStreetMap contributors',
                        onTap: () => launchUrl(
                          Uri.parse('https://www.openstreetmap.org/copyright'),
                        ),
                      ),
                    ]
                  : [
                      TextSourceAttribution(
                        'OpenStreetMap contributors',
                        onTap: () => launchUrl(
                          Uri.parse('https://www.openstreetmap.org/copyright'),
                        ),
                      ),
                    ],
            ),
          ],
        ),

        // Prominent Floating Layer Switcher Pill (Satellite <-> Street Map)
        if (widget.showLayerSwitcher)
          Positioned(
            top: 20,
            right: 20,
            child: Material(
              elevation: 5,
              borderRadius: BorderRadius.circular(20),
              color: Colors.white,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: _cycleLayer,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _currentMode == MapLayerMode.satellite
                            ? Icons.map
                            : Icons.satellite_alt,
                        size: 18,
                        color: _currentMode == MapLayerMode.satellite
                            ? Colors.green.shade700
                            : Colors.blue.shade700,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _currentMode == MapLayerMode.satellite
                            ? 'ካርታ (Street Map)'
                            : 'ሳተላይት (Satellite)',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

        // Floating "My Location" button
        if (widget.showMyLocationButton && widget.myLocation != null)
          Positioned(
            top: 76,
            right: 20,
            child: FloatingActionButton.small(
              heroTag: 'debreMarkosMapMyLocation',
              backgroundColor: Colors.white,
              elevation: 4,
              tooltip: strings.myLocationTitle,
              onPressed: () {
                if (widget.onMyLocationTap != null) {
                  widget.onMyLocationTap!();
                } else if (widget.myLocation != null) {
                  widget.mapController.move(widget.myLocation!, 15.5);
                }
              },
              child: const Icon(
                Icons.my_location,
                color: Colors.blueAccent,
              ),
            ),
          ),
      ],
    );
  }
}

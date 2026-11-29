import 'package:dio_cache_interceptor_file_store/dio_cache_interceptor_file_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cache/flutter_map_cache.dart';
import 'package:latlong2/latlong.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../services/location_service.dart';
import '../widgets/compass_info_panel_widget.dart';
import '../widgets/compass_status_widgets.dart';
import '../widgets/compass_user_marker_widget.dart';
import '../widgets/floating_compass_widget.dart';

class CompassMapScreen extends StatefulWidget {
  const CompassMapScreen({super.key});

  @override
  State<CompassMapScreen> createState() => _CompassMapScreenState();
}

class _CompassMapScreenState extends State<CompassMapScreen> {
  final LocationService _locationService = LocationService();
  final MapController _mapController = MapController();

  LatLng? _currentPosition;
  String? _mapCachePath;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadLocationAndCachePath();
  }

  Future<void> _loadLocationAndCachePath() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final cacheDirFuture = getTemporaryDirectory().then(
        (dir) => p.join(dir.path, 'map_tiles_cache'),
      );
      final positionFuture = _locationService.determinePosition();

      final results = await Future.wait([positionFuture, cacheDirFuture]);
      if (!mounted) return;

      setState(() {
        _currentPosition = results[0] as LatLng;
        _mapCachePath = results[1] as String;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  void _recenterMap() {
    final position = _currentPosition;
    if (position != null) {
      _mapController.move(position, 16.0);
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final position = _currentPosition;

    return Scaffold(
      backgroundColor: const Color(0xFF05051F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF00457D),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Navegação e Sensores',
          style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          if (position != null && !_isLoading)
            IconButton(
              onPressed: _recenterMap,
              tooltip: 'Centralizar na minha localização',
              icon: const Icon(Icons.my_location, color: Colors.white),
            ),
        ],
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[Color(0xFF00457D), Color(0xFF05051F)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: _isLoading
            ? const CompassLoadingWidget()
            : _errorMessage != null
            ? CompassErrorWidget(
                errorMessage: _errorMessage!,
                onRetry: _loadLocationAndCachePath,
              )
            : _CompassMapView(
                mapController: _mapController,
                currentPosition: position!,
                mapCachePath: _mapCachePath!,
              ),
      ),
    );
  }
}

class _CompassMapView extends StatelessWidget {
  const _CompassMapView({
    required this.mapController,
    required this.currentPosition,
    required this.mapCachePath,
  });

  final MapController mapController;
  final LatLng currentPosition;
  final String mapCachePath;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<CompassEvent>(
      stream: FlutterCompass.events,
      builder: (context, snapshot) {
        final double heading = snapshot.data?.heading ?? 0.0;
        final double? accuracy = snapshot.data?.accuracy;

        return Stack(
          children: [
            FlutterMap(
              mapController: mapController,
              options: MapOptions(
                initialCenter: currentPosition,
                initialZoom: 16.0,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'br.dev.yago.climapp_cc20262',
                  tileProvider: CachedTileProvider(
                    store: FileCacheStore(mapCachePath),
                    maxStale: const Duration(days: 30),
                  ),
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: currentPosition,
                      width: 60,
                      height: 60,
                      // A seta gira conforme a direção (heading) do aparelho
                      child: CompassUserMarkerWidget(heading: heading),
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              top: 16,
              right: 16,
              child: FloatingCompassWidget(heading: heading),
            ),
            Positioned(
              bottom: 24,
              left: 16,
              right: 16,
              child: CompassInfoPanelWidget(
                position: currentPosition,
                heading: heading,
                accuracy: accuracy,
              ),
            ),
          ],
        );
      },
    );
  }
}

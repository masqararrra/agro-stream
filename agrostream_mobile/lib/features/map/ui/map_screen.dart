import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:ui';
import 'package:agrostream_mobile/features/map/providers/map_providers.dart';
import 'package:agrostream_mobile/data/repositories/agro_repository.dart';
import 'package:agrostream_mobile/features/auth/providers/auth_provider.dart';
import 'package:agrostream_mobile/main.dart';
import 'widgets/agro_app_bar.dart';
import 'widgets/analysis_panel.dart';
import 'widgets/irrigation_calendar.dart';


class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});
  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  LatLng? _selectedLocation;
  LatLng? _myLocation;
  bool _isLoading = false;
  late final MapController _mapController;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _determinePosition();
  }

  Future<void> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }
    
    if (permission == LocationPermission.deniedForever) return;

    try {
      Position position = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() => _myLocation = LatLng(position.latitude, position.longitude));
    } catch (e) {
      debugPrint("Location error: $e");
    }
  }

  Future<void> _analyzeLocation(LatLng location) async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final selectedCrop = ref.read(selectedCropProvider);
      final result = await ref.read(agroRepositoryProvider).analyzeField(location.latitude, location.longitude, selectedCrop);
      ref.read(analysisResultProvider.notifier).state = result;
      ref.invalidate(historyProvider);
      ref.invalidate(fieldsProvider);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AgroColors.danger));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showSaveFieldDialog(LatLng location) async {
    final nameController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ЗАПОМНИТЬ УЧАСТОК', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        content: TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Имя поля')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('ОТМЕНА')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AgroColors.primary),
            onPressed: () async {
              await ref.read(agroRepositoryProvider).saveField(nameController.text, location.latitude, location.longitude, ref.read(selectedCropProvider));
              ref.invalidate(fieldsProvider);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Поле сохранено в список "Мои поля"')));
            },
            child: const Text('СОХРАНИТЬ', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cropsAsync = ref.watch(cropsProvider);
    final analysisResult = ref.watch(analysisResultProvider);

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: const LatLng(48.0196, 66.9237),
              initialZoom: 6.0,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
              onTap: (pos, point) {
                if (!mounted) return;
                setState(() => _selectedLocation = point);
                _analyzeLocation(point);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
                userAgentPackageName: 'com.example.agrostream_mobile',
                tileProvider: NetworkTileProvider(), // Здесь в реальном билде будет CachedTileProvider
              ),
              if (_selectedLocation != null)
                MarkerLayer(markers: [
                  Marker(point: _selectedLocation!, child: const Icon(Icons.location_on, color: AgroColors.danger, size: 40)),
                ]),
            ],
          ),
          
          Positioned(
            top: 0, left: 0, right: 0, 
            child: AgroAppBar(
              cropSelector: cropsAsync.when(
                data: (crops) => _buildCropSelector(crops),
                loading: () => const SizedBox(),
                error: (e, s) => const Icon(Icons.error),
              ),
              onLogout: () => ref.read(authProvider.notifier).logout(),
            ),
          ),

          DefaultTabController(
            length: 3,
            child: DraggableScrollableSheet(
              initialChildSize: 0.3,
              minChildSize: 0.15,
              maxChildSize: 0.9,
              builder: (ctx, sc) => Container(
                decoration: BoxDecoration(
                  color: Colors.white, 
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, spreadRadius: 5)],
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
                    const TabBar(
                      labelColor: AgroColors.primary,
                      unselectedLabelColor: Colors.black45,
                      indicatorColor: AgroColors.primary,
                      indicatorWeight: 3,
                      tabs: [
                        Tab(text: 'АНАЛИЗ'),
                        Tab(text: 'МОИ ПОЛЯ'),
                        Tab(text: 'ИСТОРИЯ'),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          // Tab 1: Analysis
                          _buildAnalysisTab(sc, analysisResult),
                          // Tab 2: Saved Fields
                          _buildFieldsTab(sc),
                          // Tab 3: History
                          _buildHistoryTab(sc),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          Positioned(
            right: 20,
            bottom: MediaQuery.of(context).size.height * 0.35,
            child: Column(
              children: [
                _buildMapButton(Icons.add, () {
                  final zoom = _mapController.camera.zoom + 1;
                  _mapController.move(_mapController.camera.center, zoom);
                }),
                const SizedBox(height: 10),
                _buildMapButton(Icons.remove, () {
                  final zoom = _mapController.camera.zoom - 1;
                  _mapController.move(_mapController.camera.center, zoom);
                }),
                const SizedBox(height: 20),
                _buildMapButton(Icons.my_location, () {
                  if (_myLocation != null) {
                    _mapController.move(_myLocation!, 15.0);
                  } else {
                    _determinePosition().then((_) {
                      if (_myLocation != null) _mapController.move(_myLocation!, 15.0);
                    });
                  }
                }, color: AgroColors.primary),
              ],
            ),
          ),

          if (_isLoading) Container(color: Colors.black26, child: const Center(child: CircularProgressIndicator(color: AgroColors.primary))),
        ],
      ),
    );
  }

  Widget _buildMapButton(IconData icon, VoidCallback onPressed, {Color color = Colors.white}) {
    return Container(
      decoration: BoxDecoration(
        color: color == Colors.white ? Colors.white : color,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: IconButton(
        icon: Icon(icon, color: color == Colors.white ? Colors.black87 : Colors.white),
        onPressed: onPressed,
      ),
    );
  }

  Widget _buildCropSelector(List<String> crops) {
    final selected = ref.watch(selectedCropProvider);
    return DropdownButton<String>(
      value: selected.isEmpty ? crops.first : selected,
      items: crops.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
      onChanged: (v) => ref.read(selectedCropProvider.notifier).state = v!,
    );
  }

  Widget _buildAnalysisTab(ScrollController sc, dynamic analysisResult) {
    if (analysisResult == null) {
      return ListView(
        controller: sc,
        padding: const EdgeInsets.all(32),
        children: [
          const Icon(Icons.touch_app_outlined, size: 64, color: Colors.black12),
          const SizedBox(height: 16),
          Text(
            'Выберите точку на карте,\nчтобы начать анализ',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600], fontSize: 16),
          ),
        ],
      );
    }
    return ListView(
      controller: sc,
      padding: const EdgeInsets.all(24),
      children: [
        AnalysisPanel(
          result: analysisResult, 
          lat: _selectedLocation!.latitude, 
          lon: _selectedLocation!.longitude,
          onSave: () => _showSaveFieldDialog(_selectedLocation!),
        ),
      ],
    );
  }

  Widget _buildFieldsTab(ScrollController sc) {
    final fieldsAsync = ref.watch(fieldsProvider);
    return fieldsAsync.when(
      data: (fields) => fields.isEmpty 
        ? Center(child: Text('У вас пока нет сохраненных полей', style: TextStyle(color: Colors.grey[400])))
        : ListView.separated(
            controller: sc,
            padding: const EdgeInsets.all(16),
            itemCount: fields.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (ctx, i) {
              final f = fields[i];
              return ListTile(
                leading: const CircleAvatar(backgroundColor: AgroColors.primary, child: Icon(Icons.landscape, color: Colors.white, size: 20)),
                title: Text(f['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${f['crop_type']} • ${f['lat'].toStringAsFixed(4)}, ${f['lon'].toStringAsFixed(4)}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  final target = LatLng(f['lat'], f['lon']);
                  _mapController.move(target, 14.0);
                  setState(() => _selectedLocation = target);
                  _analyzeLocation(target);
                  DefaultTabController.of(ctx).animateTo(0);
                },
              );
            },
          ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Ошибка загрузки: $e')),
    );
  }

  Widget _buildHistoryTab(ScrollController sc) {
    return IrrigationCalendarTab(scrollController: sc);
  }
}

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ActivityDetailPage extends StatefulWidget {
  final String activityId;
  final String polyline;
  final double distance;
  final int duration;
  final double avgSpeed;
  final DateTime date;

  const ActivityDetailPage({
    super.key,
    required this.activityId,
    required this.polyline,
    required this.distance,
    required this.duration,
    required this.avgSpeed,
    required this.date,
  });

  @override
  State<ActivityDetailPage> createState() => _ActivityDetailPageState();
}

class _ActivityDetailPageState extends State<ActivityDetailPage> {
  MapboxMap? mapboxMap;
  List<Map<String, dynamic>> _stopsList = [];
  bool _isLoadingStops = true;
  int _restDuration = 0;

  @override
  void initState() {
    super.initState();
    _fetchStopsData();
  }

  Future<void> _fetchStopsData() async {
    try {
      final stopsSnapshot = await FirebaseFirestore.instance
          .collection('activities')
          .doc(widget.activityId)
          .collection('stops')
          .orderBy('startTime')
          .get();

      if (mounted) {
        setState(() {
          _stopsList = stopsSnapshot.docs.map((d) => d.data() as Map<String, dynamic>).toList();
          _restDuration = _stopsList.fold(0, (sum, stop) => sum + (stop['duration'] as int? ?? 0));
          _isLoadingStops = false;
        });
      }
      _drawStops();
    } catch (e) {
      if (mounted) setState(() => _isLoadingStops = false);
    }
  }

  List<Position> _decodePolyline(String raw) {
    if (raw.isEmpty) return [];

    // contoh raw:
    // [[-7.2575,112.7521],[-7.2580,112.7530]]

    final decoded = jsonDecode(raw) as List<dynamic>;

    return decoded.map((point) {
      return Position(
        point[1].toDouble(), // lng
        point[0].toDouble(), // lat
      );
    }).toList();
  }

  Future<void> _drawPolyline() async {
    if (mapboxMap == null) return;

    final points = _decodePolyline(widget.polyline);

    if (points.isEmpty) return;

    final polylineManager =
        await mapboxMap!.annotations.createPolylineAnnotationManager();

    await polylineManager.create(
      PolylineAnnotationOptions(
        geometry: LineString(
          coordinates: points,
        ),
        lineWidth: 4.0,
      ),
    );

    // fokus ke titik awal
    mapboxMap!.setCamera(
      CameraOptions(
        center: Point(
          coordinates: points.first,
        ),
        zoom: 15,
      ),
    );
  }

  Future<void> _drawStops() async {
    if (mapboxMap == null || _stopsList.isEmpty) return;

    final circleAnnotationManager = await mapboxMap!.annotations.createCircleAnnotationManager();

    List<CircleAnnotationOptions> annotations = [];

    for (var data in _stopsList) {
      final lat = data['lat'] as double;
      final lng = data['lng'] as double;
      
      annotations.add(CircleAnnotationOptions(
        geometry: Point(coordinates: Position(lng, lat)),
        circleColor: Colors.red.value,
        circleRadius: 8.0,
      ));
    }
    
    await circleAnnotationManager.createMulti(annotations);
  }

  void _onMapCreated(MapboxMap map) async {
    mapboxMap = map;
    await _drawPolyline();
    await _drawStops();
  }

  String _formatDuration(int seconds) {
    final hours = (seconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((seconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return "$hours:$minutes:$secs";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Activity Route"),
      ),
      body: Column(
        children: [
          Expanded(
            flex: 2,
            child: MapWidget(
              key: const ValueKey("activity-map"),
              onMapCreated: _onMapCreated,
            ),
          ),
          Expanded(
            flex: 1,
            child: Container(
              padding: const EdgeInsets.all(20.0),
              width: double.infinity,
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    offset: const Offset(0, -4),
                    blurRadius: 10,
                  )
                ]
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Activity Details",
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildDetailItem(Icons.calendar_today, "Date", "${widget.date.day}/${widget.date.month}/${widget.date.year}"),
                        _buildDetailItem(Icons.timer, "Total Waktu", _formatDuration(widget.duration + _restDuration)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildDetailItem(Icons.directions_bike, "Waktu Jalan", _formatDuration(widget.duration)),
                        _buildDetailItem(Icons.coffee, "Waktu Istirahat", _formatDuration(_restDuration)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildDetailItem(Icons.map, "Distance", "${widget.distance.toStringAsFixed(2)} km"),
                        _buildDetailItem(Icons.speed, "Avg Speed", "${widget.avgSpeed.toStringAsFixed(2)} km/h"),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      "Rest Stops",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    _isLoadingStops
                        ? const Center(child: CircularProgressIndicator())
                        : _stopsList.isEmpty
                            ? const Text("Tidak ada catatan istirahat.", style: TextStyle(color: Colors.grey))
                            : ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _stopsList.length,
                                itemBuilder: (context, index) {
                                  final stop = _stopsList[index];
                                  final dur = stop['duration'] ?? 0;
                                  final note = stop['note'] ?? 'Rest';
                                  return Card(
                                    elevation: 0,
                                    color: Colors.grey.shade50,
                                    margin: const EdgeInsets.only(bottom: 8),
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: Colors.red.shade100,
                                        child: Text("${index + 1}", style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                                      ),
                                      title: Text(note, style: const TextStyle(fontWeight: FontWeight.w600)),
                                      subtitle: Text("Durasi: ${_formatDuration(dur)}"),
                                    ),
                                  );
                                },
                              ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItem(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: Colors.blue, size: 24),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          ],
        )
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'dart:async';
import 'map.dart';
import '../firestore.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:permission_handler/permission_handler.dart';

@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(MyTaskHandler());
}

class MyTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}

  @override
  void onNotificationButtonPressed(String id) {
    FlutterForegroundTask.sendDataToMain(id);
  }
}


class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => HomePageState();
}

class HomePageState extends State<HomePage> {  
  final _firestore = FirestoreService();

  @override
  void initState() {
    super.initState();
    _initForegroundTask();
    FlutterForegroundTask.addTaskDataCallback(_onReceiveTaskData);
  }

  void _initForegroundTask() {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'trackmyride_service',
        channelName: 'Track My Ride Service',
        channelDescription: 'Layanan pelacakan perjalanan',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: true,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(5000),
        autoRunOnBoot: false,
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
  }

  void _onReceiveTaskData(Object data) {
    if (data is String) {
      if (data == 'btn_play_pause') {
        _isRunning ? _pauseTimer() : _startTimer();
      } else if (data == 'btn_stop') {
        _resetTimer();
      }
    }
  }

  StreamSubscription<geo.Position>? _positionStream;

  final List<Position> _trackPoints = [];

  geo.Position? _lastSavedPosition;


  Timer? _timer;
  int _seconds = 0;
  bool _isRunning = false;
  double distance = 0.0;
  double speed = 0.0;

  bool _isResting = false;
  DateTime? _restStartTime;
  String _currentRestNote = 'Rest';
  final List<dynamic> _stops = [];

  void _askForRestNote() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final _noteController = TextEditingController();
        return AlertDialog(
          title: const Text("Catatan Istirahat"),
          content: TextField(
            controller: _noteController,
            decoration: const InputDecoration(hintText: "Kenapa berhenti? (Opsional)"),
          ),
          actions: [
            TextButton(
              onPressed: () {
                _currentRestNote = _noteController.text.isNotEmpty ? _noteController.text : 'Rest';
                Navigator.pop(context);
              },
              child: const Text("Simpan"),
            )
          ],
        );
      }
    );
  }

  void _savePoint(geo.Position current) {
    if (_lastSavedPosition != null) {
      final segmentDistance = geo.Geolocator.distanceBetween(
        _lastSavedPosition!.latitude,
        _lastSavedPosition!.longitude,
        current.latitude,
        current.longitude,
      );

      // meter -> km
      distance += segmentDistance / 1000;
    }

    _trackPoints.add(
      Position(
        current.longitude,
        current.latitude,
      ),
    );

    _lastSavedPosition = current;

    // avg speed (km/h)
    if (_seconds > 0) {
      speed = distance / (_seconds / 3600);
    }

    // update UI hanya saat titik baru valid tersimpan
    setState(() {});
  }

  void _startLocationTracking() {
    _positionStream = geo.Geolocator.getPositionStream(
      locationSettings: const geo.LocationSettings(
        accuracy: geo.LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen((geo.Position current) {
      if (_lastSavedPosition == null) {
        _savePoint(current);
        return;
      }

      final moved = geo.Geolocator.distanceBetween(
        _lastSavedPosition!.latitude,
        _lastSavedPosition!.longitude,
        current.latitude,
        current.longitude,
      );

      if (moved >= 5) {
        _savePoint(current);
      }
    });
  }

  String _encodePolyline(List<Position> points) {
    if (points.isEmpty) return "";

    List<List<num>> coords = points
        .map((p) => [p.lat.toDouble(), p.lng.toDouble()])
        .toList();

    return coords.toString();
  }


  void _startTimer() async {
    if (_isRunning) return;

    if (_isResting && _restStartTime != null) {
      _stops.add({
        'startTime': _restStartTime,
        'endTime': DateTime.now(),
        'lat': _lastSavedPosition?.latitude ?? 0.0,
        'lng': _lastSavedPosition?.longitude ?? 0.0,
        'note': _currentRestNote,
      });
      _isResting = false;
      _restStartTime = null;
      _currentRestNote = 'Rest';
    }

    await Permission.notification.request();

    if (!await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.startService(
        notificationTitle: 'Track My Ride',
        notificationText: 'Merekam... 00:00:00',
        notificationButtons: [
          const NotificationButton(id: 'btn_play_pause', text: 'Play/Pause'),
          const NotificationButton(id: 'btn_stop', text: 'Stop'),
        ],
        callback: startCallback,
      );
    }

    setState(() {
      _isRunning = true;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        _seconds++;
      });
      
      FlutterForegroundTask.updateService(
        notificationTitle: 'Track My Ride',
        notificationText: 'Merekam... ${_formatTime(_seconds)}',
      );
    });

    _startLocationTracking();
  }

  void _pauseTimer() {
    _timer?.cancel();
    _positionStream?.cancel();
    setState(() {
      _isRunning = false;
      _isResting = true;
      _restStartTime = DateTime.now();
    });
    FlutterForegroundTask.updateService(
      notificationTitle: 'Track My Ride (Paused)',
      notificationText: 'Waktu: ${_formatTime(_seconds)}',
    );
    _askForRestNote();
  }

  Future<void> _resetTimer() async {
    _timer?.cancel();
    _positionStream?.cancel();
    await FlutterForegroundTask.stopService();

    if (_isResting && _restStartTime != null) {
      _stops.add({
        'startTime': _restStartTime,
        'endTime': DateTime.now(),
        'lat': _lastSavedPosition?.latitude ?? 0.0,
        'lng': _lastSavedPosition?.longitude ?? 0.0,
        'note': _currentRestNote,
      });
    }

    if (_trackPoints.isNotEmpty) {
      final start = _trackPoints.first;
      final end = _trackPoints.last;

      final polyline = _encodePolyline(_trackPoints);

      final activityId = await _firestore.addActivity(
        userId: FirebaseAuth.instance.currentUser!.uid,
        name: 'Ride on ${DateTime.now().toLocal().toString().split(' ')[0]}',
        distance: distance,
        duration: _seconds,
        avgSpeed: speed,
        polyline: polyline,
        startLat: start.lat.toDouble(),
        startLng: start.lng.toDouble(),
        endLat: end.lat.toDouble(),
        endLng: end.lng.toDouble(),
      );

      for (var stop in _stops) {
        await _firestore.addStop(
          activityId,
          stop['startTime'],
          stop['endTime'],
          stop['lat'],
          stop['lng'],
          stop['note'],
        );
      }
    }

    setState(() {
      _seconds = 0;
      _isRunning = false;
      distance = 0.0;
      speed = 0.0;
      _trackPoints.clear();
      _lastSavedPosition = null;
      _isResting = false;
      _restStartTime = null;
      _currentRestNote = 'Rest';
      _stops.clear();
    });
  }

  String _formatTime(int seconds) {
    final hours = (seconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = (seconds % 3600 ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return "$hours:$minutes:$secs";
  }

  String _formatDistance(double dist) {
    return "${dist.toStringAsFixed(2)} km";
  }

  String _formatSpeed(double avgspeed) {
    return "${avgspeed.toStringAsFixed(2)} km/h";
  }

  @override
  void dispose() {
    _timer?.cancel();
    _positionStream?.cancel();
    FlutterForegroundTask.removeTaskDataCallback(_onReceiveTaskData);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Track My Ride'), centerTitle: true),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          SizedBox(
            height: 300,
            child: Map(),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Column(
                children: [
                  Text(
                    _formatDistance(distance),
                    style: TextStyle(fontSize: 16),
                  ),
                  Text("distance", style: TextStyle(fontSize: 12)),
                ],
              ),
              const SizedBox(width: 40),
              Column(
                children: [
                  Text(
                    _formatTime(_seconds),
                    style: const TextStyle(fontSize: 24),
                  ),
                  Text("duration", style: TextStyle(fontSize: 12)),
                ]
              ),
              const SizedBox(width: 40),
              Column(
                children: [
                  Text(
                    _formatSpeed(speed),
                    style: TextStyle(fontSize: 16),
                  ),
                  Text("average speed", style: TextStyle(fontSize: 12)),
                ],
              ),

            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton(
                onPressed: _isRunning ? _pauseTimer : _startTimer,
                child: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: _resetTimer,
                child: Icon(Icons.stop),
              ),
            ],
          )
        ],
      ),
    );
  }
}
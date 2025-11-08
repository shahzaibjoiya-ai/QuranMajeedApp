import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_compass/flutter_compass.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Qibla Compass',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: const QiblaScreen(),
    );
  }
}

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});
  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  // Kaaba coordinates (fixed)
  static const double _kaabaLat = 21.422487;
  static const double _kaabaLon = 39.826206;

  double? _heading; // device heading from north (degrees)
  double? _qiblaBearing; // absolute bearing to Kaaba (degrees)
  StreamSubscription<Position>? _posSub;
  StreamSubscription<CompassEvent>? _compassSub;
  String _status = 'Initializing...';

  @override
  void initState() {
    super.initState();
    _initLocationAndCompass();
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _compassSub?.cancel();
    super.dispose();
  }

  Future<void> _initLocationAndCompass() async {
    // 1) Request location permission
    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.deniedForever ||
        perm == LocationPermission.denied) {
      setState(
        () => _status =
            'Location permission denied. Please enable it in settings.',
      );
      return;
    }

    // 2) Ensure location services are enabled
    bool enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      setState(
        () => _status = 'Location services are off. Please turn on GPS.',
      );
      return;
    }

    // 3) Get a quick current position then subscribe to updates
    try {
      Position pos = await Geolocator.getCurrentPosition(
        locationSettings:AndroidSettings() ,
       
      );
      _calculateQiblaBearing(pos.latitude, pos.longitude);
      setState(() => _status = 'Move phone to calibrate if necessary.');
      _posSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          distanceFilter: 5,
        ),
      ).listen((Position p) => _calculateQiblaBearing(p.latitude, p.longitude));
    } catch (e) {
      setState(() => _status = 'Could not obtain location: $e');
    }

    // 4) Subscribe to compass heading stream
    _compassSub = FlutterCompass.events?.listen((CompassEvent event) {
      // event.heading can be null if sensor unavailable
      if (event.heading != null) {
        setState(() {
          _heading = event.heading;
        });
      } else {
        setState(() {
          _heading = null;
          _status = 'Compass sensor not available or needs calibration.';
        });
      }
    });
  }

  // Calculate great-circle bearing from (lat1, lon1) to Kaaba
  void _calculateQiblaBearing(double lat1, double lon1) {
    final double lat1Rad = _degToRad(lat1);
    final double lat2Rad = _degToRad(_kaabaLat);
    final double dLonRad = _degToRad(_kaabaLon - lon1);

    final double y = math.sin(dLonRad) * math.cos(lat2Rad);
    final double x =
        math.cos(lat1Rad) * math.sin(lat2Rad) -
        math.sin(lat1Rad) * math.cos(lat2Rad) * math.cos(dLonRad);

    double bearingRad = math.atan2(y, x);
    double bearingDeg = (_radToDeg(bearingRad) + 360) % 360;

    setState(() => _qiblaBearing = bearingDeg);
  }

  double _degToRad(double deg) => deg * math.pi / 180.0;
  double _radToDeg(double rad) => rad * 180.0 / math.pi;

  @override
  Widget build(BuildContext context) {
    double? heading = _heading;
    double? qibla = _qiblaBearing;
    // angle to rotate arrow: relative = qibla - heading
    double? relative;
    if (heading != null && qibla != null) {
      relative = (qibla - heading + 360) % 360;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Qibla Compass'),
        centerTitle: true,
        elevation: 1,
      ),
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Status / instructions
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Text(
                  _status,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14),
                ),
              ),

              // Big compass circle
              SizedBox(
                width: 300,
                height: 300,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Compass dial (rotates with device heading)
                    Transform.rotate(
                      angle:
                          -((heading ?? 0) *
                              (math.pi /
                                  180)), // rotate dial opposite to heading
                      child: Container(
                        width: 280,
                        height: 280,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(width: 3),
                          color: Colors.white,
                          boxShadow: const [
                            BoxShadow(
                              blurRadius: 6,
                              blurStyle: BlurStyle.normal,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            heading != null
                                ? '${heading.toStringAsFixed(0)}°'
                                : '--°',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Qibla arrow (rotated by relative angle)
                    if (relative != null)
                      Transform.rotate(
                        angle: (relative) * (math.pi / 180),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.arrow_drop_up_rounded, size: 100),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'QIBLA',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      const Text(
                        'Calibrating compass...',
                        style: TextStyle(fontSize: 16),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Info card
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Qibla bearing (°):'),
                          Text(qibla != null ? qibla.toStringAsFixed(2) : '--'),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Device heading (°):'),
                          Text(
                            heading != null ? heading.toStringAsFixed(2) : '--',
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Relative angle (°):'),
                          Text(
                            relative != null
                                ? relative.toStringAsFixed(2)
                                : '--',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Tip and calibrate button
              TextButton.icon(
                onPressed: () {
                  // Guide for calibration
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Calibrate Compass'),
                      content: const Text(
                        'Move your phone in a figure-8 motion until the compass stabilizes.\n\n'
                        'Also make sure there are no large metal objects or magnets nearby.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('OK'),
                        ),
                      ],
                    ),
                  );
                },
                icon: const Icon(Icons.sync),
                label: const Text('How to calibrate'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

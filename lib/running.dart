import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:pedometer/pedometer.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RunningScreen extends StatefulWidget {
  const RunningScreen({super.key});

  @override
  State<RunningScreen> createState() => _RunningScreenState();
}

class _RunningScreenState extends State<RunningScreen>
    with SingleTickerProviderStateMixin {
  double targetDistance = 8;
  double currentProgress = 0;
  bool isRunning = false;
  bool _hasAdjustedTarget = false;
  double earnedRewards = 320;
  double speed = 10.5;
  double currentDistance = 0;
  double todayDistance = 0;
  double monthlyAverage = 0;
  String permissionStatus = 'Requesting permissions...';
  String estimatedTime = 'N/A';
  final Map<String, double> _dailyRunData = {};
  final String _storageKey = 'run_history';
  StreamSubscription<StepCount>? _stepSubscription;
  bool _permissionGranted = false;

  Timer? _runTimer;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _requestPermissions();
    _loadRunHistory();
  }

  @override
  void dispose() {
    _runTimer?.cancel();
    _stepSubscription?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _requestPermissions() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => permissionStatus = 'Enable location services');
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      setState(() => permissionStatus = 'Location permission denied');
      return;
    }

    setState(() {
      _permissionGranted = true;
      permissionStatus = 'GPS & Pedometer ready';
    });
    _initPedometer();
  }

  void _initPedometer() {
    _stepSubscription = Pedometer.stepCountStream.listen(
      _onStepCount,
      onError: _onPedometerError,
      cancelOnError: true,
    );
  }

  void _onStepCount(StepCount event) {
    if (!isRunning) return;
    setState(() {
      currentDistance = (event.steps / 1000) * 0.75; // simple approximation
      currentProgress = (currentDistance / targetDistance).clamp(0.0, 1.0);
      final remaining = (targetDistance - currentDistance).clamp(
        0.0,
        targetDistance,
      );
      estimatedTime = _estimateTime(remaining, speed);
    });
  }

  void _onPedometerError(error) {
    setState(() => permissionStatus = 'Pedometer unavailable');
  }

  Future<void> _loadRunHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_storageKey);
    if (jsonString != null && jsonString.isNotEmpty) {
      final raw = jsonDecode(jsonString) as Map<String, dynamic>;
      _dailyRunData.clear();
      raw.forEach((key, value) {
        if (value is num) {
          _dailyRunData[key] = value.toDouble();
        }
      });
    }
    _updateSummary();
  }

  Future<void> _saveRunHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_dailyRunData));
  }

  void _updateSummary() {
    final todayKey = _dateKey(DateTime.now());
    todayDistance = _dailyRunData[todayKey] ?? 0;

    final now = DateTime.now();
    final recent = _dailyRunData.entries.where((entry) {
      final date = _parseDateKey(entry.key);
      return date != null && now.difference(date).inDays < 30;
    }).toList();

    if (recent.isEmpty) {
      monthlyAverage = 0;
    } else {
      final total = recent.fold<double>(0, (sum, entry) => sum + entry.value);
      monthlyAverage = total / recent.length;
    }
    setState(() {});
  }

  String _dateKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  DateTime? _parseDateKey(String key) {
    try {
      final parts = key.split('-');
      return DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );
    } catch (_) {
      return null;
    }
  }

  String _estimateTime(double remainingDistance, double currentSpeed) {
    if (currentSpeed <= 0 || remainingDistance <= 0) {
      return '00:00';
    }
    final remainingHours = remainingDistance / currentSpeed;
    final seconds = (remainingHours * 3600).round();
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  void _startRun() {
    if (!_permissionGranted || isRunning) return;

    setState(() {
      isRunning = true;
      currentProgress = 0;
      currentDistance = 0;
      speed = 10.5;
      estimatedTime = _estimateTime(targetDistance, speed);
    });

    _runTimer?.cancel();
    _runTimer = Timer.periodic(const Duration(milliseconds: 120), (timer) {
      setState(() {
        currentProgress += 0.005;
        if (currentProgress >= 1) {
          currentProgress = 1;
          speed = 0;
          estimatedTime = '00:00';
          _saveRun();
          isRunning = false;
          timer.cancel();
        } else {
          speed = 8 + 4 * currentProgress;
          estimatedTime = _estimateTime(
            targetDistance * (1 - currentProgress),
            speed,
          );
        }
      });
    });
  }

  void _endRun() {
    if (!isRunning) return;
    _runTimer?.cancel();
    _saveRun();
    setState(() {
      isRunning = false;
      speed = 0;
      estimatedTime = '00:00';
      currentProgress = 0;
      currentDistance = 0;
    });
  }

  void _saveRun() {
    final todayKey = _dateKey(DateTime.now());
    final completedDistance =
        (currentDistance > 0
                ? currentDistance
                : targetDistance * currentProgress)
            .clamp(0.0, targetDistance);
    final totalForToday = (_dailyRunData[todayKey] ?? 0) + completedDistance;
    _dailyRunData[todayKey] = totalForToday;
    todayDistance = totalForToday;
    _saveRunHistory();
    _updateSummary();
  }

  Widget _buildGlassCard({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withOpacity(0.14)),
          ),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF030711),
      body: Stack(
        children: [
          Positioned(
            top: -120,
            left: -80,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.blue.shade600.withOpacity(0.35),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -140,
            right: -90,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.lime.shade400.withOpacity(0.28),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 20.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Run & Earn',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.4,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Premium fitness tracker',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      ScaleTransition(
                        scale: Tween(begin: 0.92, end: 1.05).animate(
                          CurvedAnimation(
                            parent: _pulseController,
                            curve: Curves.easeInOut,
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0B1728),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: Colors.blueAccent.withOpacity(0.45),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.blueAccent.withOpacity(0.18),
                                blurRadius: 28,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.monetization_on,
                                color: Color(0xFF76FF03),
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Earned',
                                    style: TextStyle(
                                      color: Colors.white54,
                                      fontSize: 10,
                                    ),
                                  ),
                                  Text(
                                    '${earnedRewards.toInt()} coins',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  _buildGlassCard(
                    child: Padding(
                      padding: const EdgeInsets.all(26.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Target Distance',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${targetDistance.toStringAsFixed(1)} km',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 42,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 18),
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 14,
                              ),
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 24,
                              ),
                              trackHeight: 8,
                              activeTrackColor: const Color(0xFF2A86FF),
                              inactiveTrackColor: Colors.white12,
                              thumbColor: const Color(0xFF76FF03),
                              overlayColor: const Color(
                                0xFF76FF03,
                              ).withOpacity(0.2),
                            ),
                            child: Slider(
                              min: 1,
                              max: 20,
                              value: targetDistance,
                              label: '${targetDistance.toStringAsFixed(1)} km',
                              onChanged: isRunning
                                  ? null
                                  : (value) => setState(() {
                                      targetDistance = value;
                                      _hasAdjustedTarget = true;
                                    }),
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: const [
                              Text(
                                '1 km',
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                '20 km',
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Text(
                    permissionStatus,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  if (_hasAdjustedTarget || isRunning)
                    ElevatedButton(
                      onPressed: _permissionGranted
                          ? (isRunning ? _endRun : _startRun)
                          : null,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        backgroundColor: const Color(0xFF2A86FF),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        shadowColor: const Color(0xFF2A86FF).withOpacity(0.35),
                        elevation: 12,
                      ),
                      child: Text(
                        isRunning ? 'End Run' : 'Start Run',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  if (_hasAdjustedTarget || isRunning)
                    const SizedBox(height: 12),
                  Text(
                    'Est. time to goal: $estimatedTime',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Today: ${todayDistance.toStringAsFixed(2)} km',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        'Monthly avg: ${monthlyAverage.toStringAsFixed(2)} km',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Expanded(child: _buildRunPreview(size)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRunPreview(Size size) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      child: isRunning ? _buildLiveMap(size) : _buildPreviewCard(),
    );
  }

  Widget _buildPreviewCard() {
    return _buildGlassCard(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Ready to launch your run',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Slide to set your target distance, then start running to see the cinematic route come alive. Your progress line will glow as you move.',
              style: TextStyle(color: Colors.white70, height: 1.6),
            ),
            const Spacer(),
            Container(
              height: 140,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.blueAccent.withOpacity(0.10),
                    Colors.transparent,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white12),
              ),
              child: Center(
                child: Icon(
                  Icons.map_rounded,
                  size: 60,
                  color: Colors.blueAccent.withOpacity(0.45),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveMap(Size size) {
    final routeWidth = size.width - 64;
    final marker = _calculateMarker(routeWidth);

    return Stack(
      key: const ValueKey('live_map'),
      clipBehavior: Clip.none,
      children: [
        _buildGlassCard(
          child: SizedBox(
            height: size.height * 0.52,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF071220),
                          const Color(0xFF0F1A2F),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: CustomPaint(
                    painter: _RoutePainter(progress: currentProgress),
                  ),
                ),
                Positioned(
                  left: 26,
                  top: 22,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.flash_on,
                          color: Color(0xFF76FF03),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Speed ${speed.toStringAsFixed(1)} km/h',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: marker.dx,
          top: marker.dy,
          child: Column(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF76FF03), Color(0xFF2A86FF)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blueAccent.withOpacity(0.45),
                      blurRadius: 18,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.directions_run,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${(currentProgress * targetDistance).toStringAsFixed(1)} km',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Offset _calculateMarker(double width) {
    final path = Path()
      ..moveTo(32, 260)
      ..quadraticBezierTo(width * 0.20, 120, width * 0.42, 180)
      ..quadraticBezierTo(width * 0.60, 240, width * 0.80, 110)
      ..quadraticBezierTo(width * 0.90, 58, width - 32, 130);
    final metric = path.computeMetrics().first;
    final tangent = metric.getTangentForOffset(
      (metric.length * currentProgress).toDouble(),
    );
    if (tangent == null) {
      return const Offset(20, 240);
    }
    final pos = tangent.position;
    final dx = pos.dx.clamp(0.0, width - 48).toDouble();
    final dy = (pos.dy - 48).clamp(0.0, 260.0).toDouble();
    return Offset(dx, dy);
  }
}

class _RoutePainter extends CustomPainter {
  final double progress;
  const _RoutePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(32, 260)
      ..quadraticBezierTo(size.width * 0.20, 120, size.width * 0.42, 180)
      ..quadraticBezierTo(size.width * 0.60, 240, size.width * 0.80, 110)
      ..quadraticBezierTo(size.width * 0.90, 58, size.width - 32, 130);

    final backgroundPaint = Paint()
      ..color = Colors.blueAccent.withOpacity(0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 20
      ..strokeCap = StrokeCap.round;

    final glowPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF1E90FF), Color(0xFF76FF03)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);

    canvas.drawPath(path, backgroundPaint);

    if (progress > 0) {
      final metric = path.computeMetrics().first;
      final extract = metric.extractPath(0, metric.length * progress);
      canvas.drawPath(extract, glowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RoutePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

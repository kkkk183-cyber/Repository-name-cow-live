import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DonkeyLiveApp());
}

class DonkeyLiveApp extends StatelessWidget {
  const DonkeyLiveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Donkey Live',
      theme: ThemeData.dark(),
      home: const LiveScreen(),
    );
  }
}

class LiveScreen extends StatefulWidget {
  const LiveScreen({super.key});

  @override
  State<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends State<LiveScreen> with SingleTickerProviderStateMixin {
  bool _showViewerHelp = false;
  int _viewerAttempt = 0;
  int gifts = 0;
  int likes = 0;
  int followers = 0;
  int shares = 0;

  // These names were read from the animations embedded in assets/donkey.glb.
  static const List<String> _idleCycle = [
    'Idle',
    'Walk',
    'Graze',
    'Walk',
    'Trot',
    'Idle',
  ];
  int _cycleIndex = 0;
  String _animationName = 'Idle';
  Timer? _animationTimer;
  late final AnimationController _weatherController;

  @override
  void initState() {
    super.initState();
    _weatherController = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
    _startViewerCheck();
    _animationTimer = Timer.periodic(const Duration(seconds: 7), (_) {
      if (!mounted) return;
      setState(() {
        _cycleIndex = (_cycleIndex + 1) % _idleCycle.length;
        _animationName = _idleCycle[_cycleIndex];
      });
    });
  }

  @override
  void dispose() {
    _animationTimer?.cancel();
    _weatherController.dispose();
    super.dispose();
  }

  void _startViewerCheck() {
    Future.delayed(const Duration(seconds: 20), () {
      if (mounted) setState(() => _showViewerHelp = true);
    });
  }

  void _retryViewer() {
    setState(() {
      _showViewerHelp = false;
      _viewerAttempt++;
    });
    _startViewerCheck();
  }

  void _react(String animation) {
    setState(() => _animationName = animation);
  }

  void _addGift() {
    setState(() {
      gifts++;
      _animationName = 'Rear';
    });
  }

  void _addLike() {
    setState(() {
      likes++;
      _animationName = 'Trot';
    });
  }

  void _addFollower() {
    setState(() {
      followers++;
      _animationName = 'Idle';
    });
  }

  void _addShare() {
    setState(() {
      shares++;
      _animationName = 'Gallop';
    });
  }

  Widget _counter(IconData icon, String label, int value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 19, color: Colors.white),
          const SizedBox(height: 3),
          Text(
            '$value',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(label, style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }

  Widget _testButton(String label, IconData icon, VoidCallback onPressed) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: ElevatedButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, size: 17),
          label: Text(label, style: const TextStyle(fontSize: 11)),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12),
            backgroundColor: const Color(0xFF315B3E),
            foregroundColor: Colors.white,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF244D31),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Image.asset('assets/meadow.jpg', fit: BoxFit.cover),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _weatherController,
                builder: (context, child) => CustomPaint(
                  painter: _WeatherPainter(progress: _weatherController.value),
                ),
              ),
            ),
          ),
          ModelViewer(
            key: ValueKey('donkey-model-viewer-$_viewerAttempt'),
            src: 'assets/donkey.glb',
            alt: '3D donkey',
            loading: Loading.eager,
            reveal: Reveal.auto,
            ar: false,
            autoPlay: true,
            autoRotate: false,
            cameraControls: false,
            cameraOrbit: '0deg 75deg 190%',
            fieldOfView: '35deg',
            animationName: _animationName,
            debugLogging: true,
            backgroundColor: Colors.transparent,
          ),
          if (_showViewerHelp)
            Positioned(
              left: 24,
              right: 24,
              top: MediaQuery.of(context).size.height * 0.43,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white30),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'الحمار لم يكتمل تحميله. افحص اتصال الإنترنت وحدّث Android System WebView وGoogle Chrome من متجر Play، ثم اضغط إعادة المحاولة.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: _retryViewer,
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              ),
            ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'DONKEY LIVE',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          '● LIVE',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _counter(Icons.card_giftcard, 'هدايا', gifts),
                    _counter(Icons.favorite, 'إعجابات', likes),
                    _counter(Icons.person_add, 'متابعون', followers),
                    _counter(Icons.share, 'مشاركات', shares),
                  ],
                ),
                const Spacer(),
                Container(
                  margin: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.68),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'أزرار تجربة العدادات والحركات',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _testButton('هدية', Icons.card_giftcard, _addGift),
                          _testButton('إعجاب', Icons.favorite, _addLike),
                          _testButton('متابعة', Icons.person_add, _addFollower),
                          _testButton('مشاركة', Icons.share, _addShare),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MountainMeadowBackground extends StatelessWidget {
  const _MountainMeadowBackground();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _MeadowPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _MeadowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final sky = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF5EA4D8), Color(0xFFB9D8E5), Color(0xFF8CBF75)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, sky);

    final mountain = Path()
      ..moveTo(0, h * 0.43)
      ..lineTo(w * 0.18, h * 0.28)
      ..lineTo(w * 0.30, h * 0.34)
      ..lineTo(w * 0.53, h * 0.17)
      ..lineTo(w * 0.76, h * 0.33)
      ..lineTo(w, h * 0.25)
      ..lineTo(w, h * 0.58)
      ..lineTo(0, h * 0.58)
      ..close();
    canvas.drawPath(mountain, Paint()..color = const Color(0xFF526D79));

    final snow = Path()
      ..moveTo(w * 0.53, h * 0.17)
      ..lineTo(w * 0.44, h * 0.31)
      ..lineTo(w * 0.51, h * 0.28)
      ..lineTo(w * 0.56, h * 0.33)
      ..lineTo(w * 0.62, h * 0.29)
      ..lineTo(w * 0.76, h * 0.33)
      ..close();
    canvas.drawPath(snow, Paint()..color = const Color(0xFFE8F0E9));

    final farGrass = Paint()..color = const Color(0xFF5E9B55);
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.48, w, h * 0.52),
      farGrass,
    );

    final hill = Path()
      ..moveTo(0, h * 0.60)
      ..quadraticBezierTo(w * 0.42, h * 0.46, w, h * 0.58)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hill, Paint()..color = const Color(0xFF397A3C));

    final random = math.Random(12);
    for (int i = 0; i < 230; i++) {
      final x = random.nextDouble() * w;
      final y = h * (0.57 + random.nextDouble() * 0.43);
      final length = 5 + random.nextDouble() * 13;
      final paint = Paint()
        ..color = [
          const Color(0xFF8DBB4E),
          const Color(0xFFB2C95B),
          const Color(0xFF286A37),
          const Color(0xFFD0C96A),
        ][i % 4]
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(x, y), Offset(x - 2, y - length), paint);
    }

    final treePaint = Paint()..color = const Color(0xFF214C3A);
    for (final x in [w * 0.08, w * 0.88, w * 0.96, w * 0.18]) {
      final baseY = h * (x < w * 0.2 ? 0.60 : 0.57);
      canvas.drawRect(
        Rect.fromLTWH(x - 3, baseY - 48, 6, 48),
        Paint()..color = const Color(0xFF594B37),
      );
      final tree = Path()
        ..moveTo(x, baseY - 125)
        ..lineTo(x - 30, baseY - 45)
        ..lineTo(x + 30, baseY - 45)
        ..close();
      canvas.drawPath(tree, treePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


class _WeatherPainter extends CustomPainter {
  final double progress;
  _WeatherPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft drifting mist across the distant hills.
    for (int i = 0; i < 4; i++) {
      final y = h * (0.34 + i * 0.105);
      final shift = ((progress * 1.15 + i * 0.29) % 1.35) * w - w * 0.25;
      final rect = Rect.fromLTWH(shift, y, w * 0.72, h * 0.055);
      final mist = Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: 0.22),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(rect)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 13);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(50)),
        mist,
      );
    }

    // Fine rain, slanting slightly with the wind.
    final rain = Paint()
      ..color = const Color(0xB9E5F1FF)
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 155; i++) {
      final x0 = ((i * 73.0 + progress * w * 1.6) % (w + 50)) - 25;
      final y0 = ((i * 137.0 + progress * h * 2.7) % (h + 40)) - 20;
      final length = 9.0 + (i % 5) * 2.5;
      canvas.drawLine(
        Offset(x0, y0),
        Offset(x0 - 4.0, y0 + length),
        rain,
      );
    }

    // Small distant birds flying in a loose flock.
    for (int i = 0; i < 5; i++) {
      final travel = (progress * 0.72 + i * 0.205) % 1.25;
      final x = travel * (w + 100) - 50;
      final y = h * (0.22 + (i % 3) * 0.045) +
          math.sin((progress * math.pi * 2) + i) * 7;
      final scale = 0.55 + (i % 3) * 0.12;
      final wing = math.sin(progress * math.pi * 4 + i * 0.9) * 5;
      final bird = Paint()
        ..color = const Color(0xD91C2C35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * scale
        ..strokeCap = StrokeCap.round;
      final path = Path()
        ..moveTo(x - 10 * scale, y + wing * scale)
        ..quadraticBezierTo(x - 5 * scale, y - 5 * scale, x, y)
        ..quadraticBezierTo(x + 5 * scale, y - 5 * scale, x + 10 * scale, y + wing * scale);
      canvas.drawPath(path, bird);
    }

    // Subtle rain haze near the lower meadow.
    final hazeRect = Rect.fromLTWH(0, h * 0.69, w, h * 0.20);
    canvas.drawRect(
      hazeRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.00),
            Colors.blueGrey.withValues(alpha: 0.10),
            Colors.white.withValues(alpha: 0.03),
          ],
        ).createShader(hazeRect),
    );
  }

  @override
  bool shouldRepaint(covariant _WeatherPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const WorldLiveApp());
}

class WorldLiveApp extends StatelessWidget {
  const WorldLiveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'World Live',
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

class _LiveScreenState extends State<LiveScreen>
    with SingleTickerProviderStateMixin {
  static const String _backgroundUrl =
      'https://images.unsplash.com/photo-1761415478277-0264290b398f?auto=format&fit=crop&fm=jpg&ixlib=rb-4.1.0&q=82&w=1400';

  static const String _rainAudioUrl =
      'https://upload.wikimedia.org/wikipedia/commons/0/0e/Rain_%281%29.ogg';
  static const String _musicAudioUrl =
      'https://upload.wikimedia.org/wikipedia/commons/1/1f/Promise.ogg';

  bool _showViewerHelp = false;
  int _viewerAttempt = 0;
  int gifts = 0;
  int likes = 0;
  int followers = 0;
  int shares = 0;

  String _animationName = 'Idle';
  Timer? _animationReturnTimer;
  int _actionToken = 0;

  late final AnimationController _weatherController;
  late final AudioPlayer _rainPlayer;
  late final AudioPlayer _musicPlayer;

  bool _rainEnabled = true;
  bool _musicEnabled = true;

  @override
  void initState() {
    super.initState();

    _weatherController =
        AnimationController(vsync: this, duration: const Duration(seconds: 15))
          ..repeat();

    _rainPlayer = AudioPlayer();
    _musicPlayer = AudioPlayer();

    _startViewerCheck();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startAudio();
    });
  }

  Future<void> _startAudio() async {
    try {
      await _rainPlayer.setReleaseMode(ReleaseMode.loop);
      await _rainPlayer.setVolume(0.34);
      if (_rainEnabled) {
        await _rainPlayer.play(UrlSource(_rainAudioUrl));
      }
    } catch (error) {
      debugPrint('Rain audio could not start: $error');
    }

    try {
      await _musicPlayer.setReleaseMode(ReleaseMode.loop);
      await _musicPlayer.setVolume(0.13);
      if (_musicEnabled) {
        await _musicPlayer.play(UrlSource(_musicAudioUrl));
      }
    } catch (error) {
      debugPrint('Ambient music could not start: $error');
    }
  }

  Future<void> _toggleRain() async {
    final enabled = !_rainEnabled;
    setState(() => _rainEnabled = enabled);

    try {
      if (enabled) {
        await _rainPlayer.setReleaseMode(ReleaseMode.loop);
        await _rainPlayer.setVolume(0.34);
        await _rainPlayer.play(UrlSource(_rainAudioUrl));
      } else {
        await _rainPlayer.pause();
      }
    } catch (error) {
      debugPrint('Rain audio toggle failed: $error');
      _showAudioMessage();
    }
  }

  Future<void> _toggleMusic() async {
    final enabled = !_musicEnabled;
    setState(() => _musicEnabled = enabled);

    try {
      if (enabled) {
        await _musicPlayer.setReleaseMode(ReleaseMode.loop);
        await _musicPlayer.setVolume(0.13);
        await _musicPlayer.play(UrlSource(_musicAudioUrl));
      } else {
        await _musicPlayer.pause();
      }
    } catch (error) {
      debugPrint('Music toggle failed: $error');
      _showAudioMessage();
    }
  }

  void _showAudioMessage() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تعذر تحميل الصوت. تحقق من اتصال الإنترنت.'),
        duration: Duration(seconds: 3),
      ),
    );
  }

  @override
  void dispose() {
    _animationReturnTimer?.cancel();
    _weatherController.dispose();
    unawaited(_rainPlayer.dispose());
    unawaited(_musicPlayer.dispose());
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

  Future<void> _playAction(String animation, {int seconds = 5}) async {
    final token = ++_actionToken;
    _animationReturnTimer?.cancel();

    // Reset first so the same gift can replay the same animation.
    if (_animationName == animation) {
      setState(() => _animationName = 'Idle');
      await Future.delayed(const Duration(milliseconds: 180));
    }

    if (!mounted || token != _actionToken) return;

    setState(() => _animationName = animation);
    _animationReturnTimer = Timer(Duration(seconds: seconds), () {
      if (mounted && token == _actionToken) {
        setState(() => _animationName = 'Idle');
      }
    });
  }

  void _addGift() {
    setState(() => gifts++);
    _playAction('Graze', seconds: 7);
  }

  void _addLike() {
    setState(() => likes++);
    _playAction('Trot', seconds: 4);
  }

  void _addFollower() {
    setState(() => followers++);
    _playAction('Walk', seconds: 5);
  }

  void _addShare() {
    setState(() => shares++);
    _playAction('Trot', seconds: 4);
  }

  Widget _counter(IconData icon, String label, int value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.48),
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
            backgroundColor: const Color(0xFF174B70),
            foregroundColor: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _soundToggle({
    required String label,
    required bool enabled,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: ElevatedButton.icon(
          onPressed: onPressed,
          icon: Icon(enabled ? icon : Icons.volume_off, size: 16),
          label: Text(
            enabled ? label : '$label مغلق',
            style: const TextStyle(fontSize: 11),
          ),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 9),
            backgroundColor:
                enabled ? const Color(0xFF174B70) : const Color(0xFF424242),
            foregroundColor: Colors.white,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Scaffold(
      backgroundColor: const Color(0xFF071B2C),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _WorldBackdropPainter(),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.23),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.20),
                    ],
                    stops: const [0.0, 0.56, 1.0],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: screenHeight * 0.12,
            bottom: screenHeight * 0.17,
            child: ModelViewer(
              key: ValueKey('human-model-viewer-$_viewerAttempt'),
              src: 'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/CesiumMan/glTF-Binary/CesiumMan.glb',
              alt: 'شخصية بشرية ثلاثية الأبعاد',
              loading: Loading.eager,
              reveal: Reveal.auto,
              ar: false,
              autoPlay: true,
              autoRotate: false,
              cameraControls: false,
              cameraOrbit: '18deg 75deg 320%',
              fieldOfView: '40deg',
              shadowIntensity: 1.0,
              shadowSoftness: 0.85,
              exposure: 1.1,
              debugLogging: false,
              backgroundColor: Colors.transparent,
            ),
          ),

          if (_showViewerHelp)
            Positioned(
              left: 24,
              right: 24,
              top: screenHeight * 0.43,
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
                      'الشخصية البشرية لم يكتمل تحميلها. افحص اتصال الإنترنت وحدّث Android System WebView وGoogle Chrome من متجر Play، ثم اضغط إعادة المحاولة.',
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
                        'WORLD LIVE',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          shadows: [
                            Shadow(
                              color: Colors.black87,
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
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
                    color: Colors.black.withValues(alpha: 0.70),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'جرّب تفاعلات الشخصية',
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
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          _soundToggle(
                            label: 'صوت المطر',
                            enabled: _rainEnabled,
                            icon: Icons.water_drop,
                            onPressed: _toggleRain,
                          ),
                          _soundToggle(
                            label: 'الموسيقى',
                            enabled: _musicEnabled,
                            icon: Icons.music_note,
                            onPressed: _toggleMusic,
                          ),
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

class _WorldBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF061827), Color(0xFF123C58), Color(0xFF071522)],
      ).createShader(rect);
    canvas.drawRect(rect, bg);

    final center = Offset(size.width * 0.5, size.height * 0.47);
    final radius = size.width * 0.43;
    final globePaint = Paint()
      ..shader = RadialGradient(
        colors: [Color(0xFF277FA0).withValues(alpha: 0.48), Color(0xFF0B3049).withValues(alpha: 0.10)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, globePaint);

    final line = Paint()
      ..color = const Color(0xFF9BD8E8).withValues(alpha: 0.20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawCircle(center, radius, line);
    for (int i = 1; i <= 3; i++) {
      final ry = radius * i / 4;
      canvas.drawOval(Rect.fromCenter(center: center, width: radius * 2, height: ry * 2), line);
    }
    for (double factor in [0.35, 0.68]) {
      canvas.drawOval(Rect.fromCenter(center: center, width: radius * factor, height: radius * 2), line);
    }

    final land = Paint()
      ..color = const Color(0xFF69A98C).withValues(alpha: 0.62)
      ..style = PaintingStyle.fill;
    final continents = <List<Offset>>[
      [Offset(-0.78,-0.42),Offset(-0.58,-0.62),Offset(-0.36,-0.48),Offset(-0.31,-0.22),Offset(-0.48,-0.02),Offset(-0.55,0.25),Offset(-0.72,0.12),Offset(-0.84,-0.14)],
      [Offset(-0.28,0.08),Offset(-0.10,0.14),Offset(-0.02,0.40),Offset(-0.18,0.76),Offset(-0.34,0.48)],
      [Offset(0.02,-0.52),Offset(0.28,-0.66),Offset(0.48,-0.48),Offset(0.38,-0.22),Offset(0.16,-0.18),Offset(0.02,-0.30)],
      [Offset(0.12,-0.12),Offset(0.38,-0.22),Offset(0.58,-0.02),Offset(0.48,0.35),Offset(0.25,0.52),Offset(0.08,0.22)],
      [Offset(0.54,-0.52),Offset(0.80,-0.44),Offset(0.88,-0.18),Offset(0.68,-0.10),Offset(0.52,-0.28)],
    ];
    for (final points in continents) {
      final path = Path();
      for (int i = 0; i < points.length; i++) {
        final p = Offset(center.dx + points[i].dx * radius, center.dy + points[i].dy * radius);
        if (i == 0) { path.moveTo(p.dx, p.dy); } else { path.lineTo(p.dx, p.dy); }
      }
      path.close();
      canvas.drawPath(path, land);
    }

    final stars = Paint()..color = Colors.white.withValues(alpha: 0.55);
    for (int i = 0; i < 42; i++) {
      final x = (i * 73.0 % size.width);
      final y = (i * 131.0 % (size.height * 0.9));
      canvas.drawCircle(Offset(x, y), i % 4 == 0 ? 1.5 : 0.8, stars);
    }
  }

  @override
  bool shouldRepaint(covariant _WorldBackdropPainter oldDelegate) => false;
}

class _WeatherPainter extends CustomPainter {
  final double progress;

  _WeatherPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Lighter, smaller drops so the rain feels distant rather than graphic.
    for (int i = 0; i < 82; i++) {
      final x = ((i * 97.0 + progress * w * 0.42) % (w + 28)) - 14;
      final y = ((i * 151.0 + progress * h * 1.35) % (h * 0.78 + 30)) - 15;
      final length = 5.5 + (i % 4) * 1.2;
      final opacity = 0.11 + (i % 3) * 0.025;
      final rain = Paint()
        ..color = Colors.white.withValues(alpha: opacity)
        ..strokeWidth = 0.85
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        Offset(x, y),
        Offset(x - 1.8, y + length),
        rain,
      );
    }

    // Three small silhouettes move slowly across the distant sky.
    for (int i = 0; i < 3; i++) {
      final travel = (progress * 0.48 + i * 0.37) % 1.18;
      final x = travel * (w + 70) - 35;
      final y = h * (0.19 + i * 0.035) +
          math.sin(progress * math.pi * 2 + i) * 2.5;
      final scale = 0.42 + i * 0.08;
      final wing = math.sin(progress * math.pi * 4 + i * 0.8) * 2.8;

      final bird = Paint()
        ..color = const Color(0x9A26363B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * scale
        ..strokeCap = StrokeCap.round;

      final path = Path()
        ..moveTo(x - 8 * scale, y + wing * scale)
        ..quadraticBezierTo(x - 4 * scale, y - 3 * scale, x, y)
        ..quadraticBezierTo(
          x + 4 * scale,
          y - 3 * scale,
          x + 8 * scale,
          y + wing * scale,
        );
      canvas.drawPath(path, bird);
    }
  }

  @override
  bool shouldRepaint(covariant _WeatherPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

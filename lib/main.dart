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

  String _animationName = 'Walk';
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

    if (!mounted) return;

    // Briefly switch back to the default walk so repeated gifts replay Run.
    if (_animationName == animation) {
      setState(() => _animationName = 'Walk');
      await Future.delayed(const Duration(milliseconds: 140));
    }

    if (!mounted || token != _actionToken) return;

    setState(() => _animationName = animation);
    _animationReturnTimer = Timer(Duration(seconds: seconds), () {
      if (mounted && token == _actionToken) {
        setState(() => _animationName = 'Walk');
      }
    });
  }

  void _addGift() {
    setState(() => gifts++);
    _playAction('Run', seconds: 7);
  }

  void _addLike() {
    setState(() => likes++);
    _playAction('Walk', seconds: 4);
  }

  void _addFollower() {
    setState(() => followers++);
    _playAction('Walk', seconds: 5);
  }

  void _addShare() {
    setState(() => shares++);
    _playAction('Run', seconds: 4);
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
            left: MediaQuery.sizeOf(context).width * 0.055,
            top: screenHeight * 0.205,
            width: MediaQuery.sizeOf(context).width * 0.89,
            height: MediaQuery.sizeOf(context).width * 0.89,
            child: IgnorePointer(
              child: ClipOval(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      'https://commons.wikimedia.org/wiki/Special:Redirect/file/Full%20Earth.png',
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.medium,
                      cacheWidth: 900,
                      cacheHeight: 900,
                      errorBuilder: (context, error, stackTrace) =>
                          const ColoredBox(color: Color(0xFF0B2940)),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(-0.25, -0.25),
                          radius: 0.95,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.08),
                            Colors.black.withValues(alpha: 0.48),
                          ],
                          stops: const [0.48, 0.78, 1.0],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: MediaQuery.sizeOf(context).width * 0.04,
            right: MediaQuery.sizeOf(context).width * 0.04,
            top: screenHeight * 0.14,
            bottom: screenHeight * 0.22,
            child: ModelViewer(
              key: ValueKey('hiker-model-viewer-$_viewerAttempt'),
              // Bundled locally in the APK: no external download or CORS failure.
              src: 'assets/hiker-rigged.glb',
              alt: 'شخصية Hiker بشرية ثلاثية الأبعاد',
              loading: Loading.eager,
              reveal: Reveal.auto,
              ar: false,
              animationName: _animationName,
              animationCrossfadeDuration: 350,
              autoPlay: true,
              autoRotate: false,
              cameraControls: false,
              cameraOrbit: '0deg 75deg 160%',
              cameraTarget: '0m 0.9m 0m',
              fieldOfView: '30deg',
              shadowIntensity: 1.0,
              shadowSoftness: 0.9,
              exposure: 1.15,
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
                      'تعذر عرض المجسّم ثلاثي الأبعاد. حدّث Chrome وAndroid System WebView من متجر Play، ثم اضغط إعادة المحاولة.',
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
        colors: [Color(0xFF020B16), Color(0xFF09253A), Color(0xFF061522)],
      ).createShader(rect);
    canvas.drawRect(rect, bg);

    final stars = Paint()..color = Colors.white.withValues(alpha: 0.48);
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

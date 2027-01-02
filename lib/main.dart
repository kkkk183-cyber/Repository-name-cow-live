import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'gift_countries.dart';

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

  // A gift is assigned to one country once, then the assignment is saved locally.
  final Map<String, _GiftCountryMapping> _giftMappings = {};
  WorldCountry? _activeCountry;
  String _activeGiftName = '';
  bool _avatarAnimating = false;

  String _serverUrl = '';
  String _tiktokUsername = '';
  String _tiktokConnectKey = '';
  String _giftConnectionLabel = 'ربط تيك توك';
  int _lastGiftSequence = 0;
  Timer? _giftPollTimer;
  bool _pollingGifts = false;

  @override
  void initState() {
    super.initState();

    _weatherController =
        AnimationController(vsync: this, duration: const Duration(seconds: 15))
          ..repeat();

    _rainPlayer = AudioPlayer();
    _musicPlayer = AudioPlayer();

    _startViewerCheck();
    unawaited(_loadGiftSettings());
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
    _giftPollTimer?.cancel();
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
    if (_animationName == animation && _avatarAnimating) {
      setState(() => _avatarAnimating = false);
      await Future.delayed(const Duration(milliseconds: 140));
    }

    if (!mounted || token != _actionToken) return;

    setState(() {
      _animationName = animation;
      _avatarAnimating = true;
    });
    _animationReturnTimer = Timer(Duration(seconds: seconds), () {
      if (mounted && token == _actionToken) {
        setState(() {
          _animationName = 'Walk';
          _avatarAnimating = false;
        });
      }
    });
  }


  Future<void> _loadGiftSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _serverUrl = prefs.getString('world_live_server_url') ?? '';
      _tiktokUsername = prefs.getString('world_live_tiktok_user') ?? '';
      _lastGiftSequence = prefs.getInt('world_live_last_gift_sequence') ?? 0;

      final saved = prefs.getString('world_live_gift_country_map');
      if (saved != null && saved.isNotEmpty) {
        final decoded = jsonDecode(saved) as List<dynamic>;
        for (final raw in decoded) {
          final mapping = _GiftCountryMapping.fromJson(
            Map<String, dynamic>.from(raw as Map),
          );
          _registerGiftMapping(mapping);
        }
      }
      if (mounted) setState(() {});
    } catch (error) {
      debugPrint('Could not load saved gift mappings: $error');
    }
  }

  List<_GiftCountryMapping> _uniqueGiftMappings() {
    final values = _giftMappings.values.toSet().toList();
    values.sort((a, b) => a.giftName.toLowerCase().compareTo(b.giftName.toLowerCase()));
    return values;
  }

  void _registerGiftMapping(_GiftCountryMapping mapping) {
    final normalized = normalizeGiftName(mapping.giftName);
    if (mapping.giftId.isNotEmpty) {
      _giftMappings['id:${mapping.giftId}'] = mapping;
    }
    if (normalized.isNotEmpty) {
      _giftMappings['name:$normalized'] = mapping;
    }
  }

  Future<void> _saveGiftMappings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final unique = _uniqueGiftMappings();
      await prefs.setString(
        'world_live_gift_country_map',
        jsonEncode(unique.map((item) => item.toJson()).toList()),
      );
    } catch (error) {
      debugPrint('Could not save gift mappings: $error');
    }
  }

  Future<_GiftCountryMapping> _getOrCreateGiftMapping({
    required String giftId,
    required String giftName,
  }) async {
    final cleanName = giftName.trim().isEmpty ? 'هدية غير معروفة' : giftName.trim();
    final normalized = normalizeGiftName(cleanName);

    _GiftCountryMapping? existing;
    if (giftId.isNotEmpty) {
      existing = _giftMappings['id:$giftId'];
    }
    existing ??= _giftMappings['name:$normalized'];
    if (existing != null) {
      if (giftId.isNotEmpty && existing.giftId.isEmpty) {
        existing.giftId = giftId;
      }
      _registerGiftMapping(existing);
      return existing;
    }

    final presetCountry = seededCountryForGift(cleanName);
    final country = presetCountry ?? randomWorldCountry();
    final created = _GiftCountryMapping(
      giftId: giftId,
      giftName: cleanName,
      countryCode: country.code,
    );
    _registerGiftMapping(created);
    await _saveGiftMappings();
    return created;
  }

  Future<void> _handleGiftEvent({
    required String giftId,
    required String giftName,
    required int count,
    String sender = '',
  }) async {
    final mapping = await _getOrCreateGiftMapping(
      giftId: giftId,
      giftName: giftName,
    );
    final country = countryByCode(mapping.countryCode);

    if (!mounted) return;
    setState(() {
      gifts += count < 1 ? 1 : count;
      _activeCountry = country;
      _activeGiftName = giftName;
    });
    _playAction('Run', seconds: 5);

    if (sender.isNotEmpty) {
      _showMessage('$sender أرسل $giftName — ${country.flag} ${country.name}');
    }
  }

  void _addTikTokGift() {
    unawaited(_handleGiftEvent(
      giftId: '',
      giftName: 'TikTok',
      count: 1,
    ));
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
    );
  }

  Future<WorldCountry?> _pickCountry(WorldCountry current) async {
    String query = '';
    return showDialog<WorldCountry>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            final filtered = worldCountries.where((country) {
              final text = query.trim().toLowerCase();
              return text.isEmpty ||
                  country.name.toLowerCase().contains(text) ||
                  country.code.toLowerCase().contains(text);
            }).toList();

            return AlertDialog(
              backgroundColor: const Color(0xFF102A3D),
              title: const Text('اختر البلد'),
              content: SizedBox(
                width: double.maxFinite,
                height: 420,
                child: Column(
                  children: [
                    TextField(
                      autofocus: true,
                      onChanged: (value) => setDialogState(() => query = value),
                      decoration: InputDecoration(
                        hintText: 'ابحث عن بلد',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.08),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final country = filtered[index];
                          return ListTile(
                            dense: true,
                            leading: Text(country.flag, style: const TextStyle(fontSize: 23)),
                            title: Text(country.name),
                            trailing: country.code == current.code
                                ? const Icon(Icons.check_circle, color: Colors.lightGreenAccent)
                                : null,
                            onTap: () => Navigator.pop(dialogContext, country),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('إلغاء'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _editGiftMapping(_GiftCountryMapping mapping) async {
    final selected = await _pickCountry(countryByCode(mapping.countryCode));
    if (selected == null) return;
    setState(() {
      mapping.countryCode = selected.code;
      _registerGiftMapping(mapping);
    });
    await _saveGiftMappings();
  }

  Future<void> _openGiftManager() async {
    final giftNameController = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFF0D2436),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            final mappings = _uniqueGiftMappings();
            return Padding(
              padding: EdgeInsets.fromLTRB(
                14,
                14,
                14,
                MediaQuery.of(sheetContext).viewInsets.bottom + 12,
              ),
              child: SizedBox(
                height: MediaQuery.of(sheetContext).size.height * 0.72,
                child: Column(
                  children: [
                    const Text(
                      'ربط كل هدية ببلد',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'أي هدية جديدة لا تملك ربطاً ستحصل على بلد عشوائي، ثم يُحفظ الربط تلقائياً.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: giftNameController,
                            decoration: const InputDecoration(
                              hintText: 'أضف اسم هدية',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          onPressed: () async {
                            final name = giftNameController.text.trim();
                            if (name.isEmpty) return;
                            await _getOrCreateGiftMapping(
                              giftId: '',
                              giftName: name,
                            );
                            giftNameController.clear();
                            setSheetState(() {});
                          },
                          icon: const Icon(Icons.add),
                          tooltip: 'إضافة هدية',
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: mappings.isEmpty
                          ? const Center(child: Text('لم تُسجّل هدايا بعد. جرّب وردة أو اربط تيك توك.'))
                          : ListView.separated(
                              itemCount: mappings.length,
                              separatorBuilder: (_, __) => const Divider(height: 1, color: Colors.white12),
                              itemBuilder: (context, index) {
                                final mapping = mappings[index];
                                final country = countryByCode(mapping.countryCode);
                                return ListTile(
                                  onTap: () async {
                                    await _editGiftMapping(mapping);
                                    setSheetState(() {});
                                  },
                                  leading: const Icon(Icons.card_giftcard, color: Colors.white),
                                  title: Text(mapping.giftName),
                                  subtitle: Text(mapping.giftId.isEmpty
                                      ? 'اضغط لتغيير البلد'
                                      : 'رقم الهدية: ${mapping.giftId}'),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(country.flag, style: const TextStyle(fontSize: 23)),
                                      const SizedBox(width: 6),
                                      Text(country.name, style: const TextStyle(fontSize: 12)),
                                      const Icon(Icons.chevron_left),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        child: const Text('إغلاق'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    giftNameController.dispose();
  }

  Future<void> _openTikTokConnectDialog() async {
    final serverController = TextEditingController(
      text: _serverUrl.isEmpty ? 'https://your-server-address' : _serverUrl,
    );
    final usernameController = TextEditingController(text: _tiktokUsername);
    final keyController = TextEditingController(text: _tiktokConnectKey);

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF102A3D),
        title: const Text('ربط بث تيك توك'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: serverController,
                keyboardType: TextInputType.url,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'عنوان الخادم',
                  hintText: 'https://...',
                ),
              ),
              TextField(
                controller: usernameController,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'اسم حساب تيك توك',
                  hintText: '@username',
                ),
              ),
              TextField(
                controller: keyController,
                obscureText: true,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'مفتاح الربط الذي وضعته على الخادم',
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'يجب تشغيل خادم المشروع على الإنترنت أولاً. لا تضع كلمة مرور حساب تيك توك هنا.',
                style: TextStyle(fontSize: 12, color: Colors.white70),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, {
              'server': serverController.text.trim(),
              'username': usernameController.text.trim(),
              'key': keyController.text.trim(),
            }),
            child: const Text('اتصال'),
          ),
        ],
      ),
    );

    if (result != null) {
      await _connectTikTok(
        server: result['server'] ?? '',
        username: result['username'] ?? '',
        key: result['key'] ?? '',
      );
    }

    serverController.dispose();
    usernameController.dispose();
    keyController.dispose();
  }

  Future<void> _connectTikTok({
    required String server,
    required String username,
    required String key,
  }) async {
    final base = server.trim().replaceFirst(RegExp(r'/+    setState(() => gifts++);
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
            top: screenHeight * 0.285,
            left: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.66),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white24),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _activeCountry?.flag ?? '🌍',
                    style: const TextStyle(fontSize: 20),
                  ),
                  const SizedBox(width: 7),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _activeCountry?.name ?? 'بانتظار الهدية',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        _activeGiftName.isEmpty ? 'كل هدية تختار بلداً' : 'الهدية: $_activeGiftName',
                        style: const TextStyle(fontSize: 10, color: Colors.white70),
                      ),
                    ],
                  ),
                ],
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
              autoPlay: _avatarAnimating,
              autoRotate: false,
              cameraControls: false,
              cameraOrbit: '0deg 75deg 185%',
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
                const SizedBox(height: 9),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _openTikTokConnectDialog,
                          icon: const Icon(Icons.link, size: 16),
                          label: Text(
                            _giftConnectionLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white30),
                            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _openGiftManager,
                          icon: const Icon(Icons.flag, size: 16),
                          label: const Text(
                            'ربط الهدايا بالدول',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white30),
                            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                          ),
                        ),
                      ),
                    ],
                  ),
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
                          _testButton('وردة سوريا', Icons.local_florist, _addGift),
                          _testButton('تيك توك تركيا', Icons.music_note, _addTikTokGift),
                          _testButton('إعجاب', Icons.favorite, _addLike),
                          _testButton('متابعة', Icons.person_add, _addFollower),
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


class _GiftCountryMapping {
  String giftId;
  String giftName;
  String countryCode;

  _GiftCountryMapping({
    required this.giftId,
    required this.giftName,
    required this.countryCode,
  });

  factory _GiftCountryMapping.fromJson(Map<String, dynamic> json) {
    final code = json['countryCode']?.toString() ?? 'SY';
    final known = worldCountries.any((country) => country.code == code);
    return _GiftCountryMapping(
      giftId: json['giftId']?.toString() ?? '',
      giftName: json['giftName']?.toString() ?? 'هدية',
      countryCode: known ? code : 'SY',
    );
  }

  Map<String, dynamic> toJson() => {
        'giftId': giftId,
        'giftName': giftName,
        'countryCode': countryCode,
      };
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
), '');
    if (base.isEmpty || username.trim().isEmpty || key.isEmpty) {
      _showMessage('أدخل عنوان الخادم واسم الحساب ومفتاح الربط.');
      return;
    }

    setState(() => _giftConnectionLabel = 'جارٍ الاتصال...');
    try {
      final response = await http
          .post(
            Uri.parse('$base/api/tiktok/connect'),
            headers: {
              'Content-Type': 'application/json',
              'x-connect-key': key,
            },
            body: jsonEncode({'username': username.trim().replaceFirst(RegExp(r'^@'), '')}),
          )
          .timeout(const Duration(seconds: 35));

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(body['error']?.toString() ?? 'تعذر الاتصال بتيك توك');
      }

      _serverUrl = base;
      _tiktokUsername = username.trim().replaceFirst(RegExp(r'^@'), '');
      _tiktokConnectKey = key;
      _lastGiftSequence = 0;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('world_live_server_url', _serverUrl);
      await prefs.setString('world_live_tiktok_user', _tiktokUsername);
      await prefs.setInt('world_live_last_gift_sequence', 0);

      setState(() => _giftConnectionLabel = 'متصل: @$_tiktokUsername');
      _startGiftPolling();
      _showMessage('تم الاتصال ببث @$_tiktokUsername. أرسل هدية تجريبية.');
    } catch (error) {
      setState(() => _giftConnectionLabel = 'غير متصل');
      _showMessage('فشل ربط تيك توك: $error');
    }
  }

  void _startGiftPolling() {
    _giftPollTimer?.cancel();
    _giftPollTimer = Timer.periodic(
      const Duration(milliseconds: 900),
      (_) => unawaited(_pollTikTokGifts()),
    );
  }

  Future<void> _pollTikTokGifts() async {
    if (_pollingGifts || _serverUrl.isEmpty) return;
    _pollingGifts = true;
    try {
      final response = await http
          .get(Uri.parse('$_serverUrl/api/gifts/events?after=$_lastGiftSequence'))
          .timeout(const Duration(seconds: 6));
      if (response.statusCode != 200) return;

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final events = (body['events'] as List<dynamic>? ?? const []);
      for (final raw in events) {
        final event = Map<String, dynamic>.from(raw as Map);
        final sequence = (event['sequence'] as num?)?.toInt() ?? 0;
        if (sequence <= _lastGiftSequence) continue;
        _lastGiftSequence = sequence;
        await _handleGiftEvent(
          giftId: event['giftId']?.toString() ?? '',
          giftName: event['giftName']?.toString() ?? 'هدية تيك توك',
          count: (event['count'] as num?)?.toInt() ?? 1,
          sender: event['sender']?.toString() ?? '',
        );
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('world_live_last_gift_sequence', _lastGiftSequence);
    } catch (error) {
      debugPrint('TikTok gift polling failed: $error');
    } finally {
      _pollingGifts = false;
    }
  }

  Future<void> _disconnectTikTok() async {
    _giftPollTimer?.cancel();
    try {
      if (_serverUrl.isNotEmpty && _tiktokConnectKey.isNotEmpty) {
        await http.post(
          Uri.parse('$_serverUrl/api/tiktok/disconnect'),
          headers: {'x-connect-key': _tiktokConnectKey},
        ).timeout(const Duration(seconds: 6));
      }
    } catch (error) {
      debugPrint('TikTok disconnect failed: $error');
    }
    if (mounted) setState(() => _giftConnectionLabel = 'غير متصل');
  }

  void _addGift() {
    unawaited(_handleGiftEvent(
      giftId: '',
      giftName: 'Rose',
      count: 1,
    ));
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

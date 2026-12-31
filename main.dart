import 'dart:async';
import 'package:flutter/material.dart';

void main() => runApp(const CowLiveApp());

class CowLiveApp extends StatelessWidget {
  const CowLiveApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Cow Live',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF8A5A38)),
          useMaterial3: true,
          fontFamily: 'Roboto',
        ),
        home: const LiveScreen(),
      );
}

enum CowAction { idle, grass, heart, jump, dance, royal }

class Gift {
  const Gift(this.name, this.emoji, this.action, this.cost);
  final String name;
  final String emoji;
  final CowAction action;
  final int cost;
}

const gifts = <Gift>[
  Gift('وردة', '🌹', CowAction.grass, 1),
  Gift('قلب', '❤️', CowAction.heart, 5),
  Gift('هدية', '🎁', CowAction.jump, 10),
  Gift('ألماسة', '💎', CowAction.dance, 25),
  Gift('تاج', '👑', CowAction.royal, 50),
];

class LiveScreen extends StatefulWidget {
  const LiveScreen({super.key});
  @override
  State<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends State<LiveScreen> with TickerProviderStateMixin {
  CowAction action = CowAction.idle;
  String latestGift = 'أرسل هدية لتتفاعل البقرة';
  int viewers = 128;
  int hearts = 0;
  Timer? resetTimer;
  final List<String> comments = ['أهلاً بالجميع 👋', 'البقرة جاعت 😂', 'أرسلوا لها عشباً 🌿'];

  void sendGift(Gift gift) {
    setState(() {
      action = gift.action;
      latestGift = 'تم إرسال ${gift.name} ${gift.emoji}';
      comments.insert(0, 'مشاهد أرسل ${gift.emoji} ${gift.name}');
      if (comments.length > 4) comments.removeLast();
    });
    resetTimer?.cancel();
    resetTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => action = CowAction.idle);
    });
    // Demo mode: this changes the local animation only.
    // Production: validate the purchase on the server, then broadcast a gift event to the room.
  }

  String get cowLabel => switch (action) {
        CowAction.grass => '🐄  🌿🌿',
        CowAction.heart => '🐄  💕',
        CowAction.jump => '🐄  ⬆️',
        CowAction.dance => '💃 🐄 💃',
        CowAction.royal => '👑 🐄 👑',
        CowAction.idle => '🐄',
      };

  String get actionText => switch (action) {
        CowAction.grass => 'مممم… العشب لذيذ!',
        CowAction.heart => 'البقرة ترسل لك الحب ❤️',
        CowAction.jump => 'قفزة بقريّة! 🎉',
        CowAction.dance => 'يلا نرقص! 💃',
        CowAction.royal => 'وصلت الملكة! 👑',
        CowAction.idle => 'البقرة تنتظر هديتك',
      };

  @override
  void dispose() {
    resetTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF171512),
        body: SafeArea(
          child: Column(children: [
            _topBar(),
            Expanded(
              child: Stack(children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF283D31), Color(0xFF8E714B), Color(0xFF2E241D)],
                      ),
                    ),
                    child: const Center(
                      child: Text('🌳       🌙\n\n       🌾🌾🌾🌾🌾',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 42, height: 1.8)),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.center,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                      child: Text(cowLabel, key: ValueKey(action), style: const TextStyle(fontSize: 112)),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                      decoration: BoxDecoration(color: Colors.black.withOpacity(.48), borderRadius: BorderRadius.circular(24)),
                      child: Text(actionText, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600)),
                    ),
                  ]),
                ),
                Positioned(top: 14, left: 14, child: _liveBadge()),
                Positioned(top: 14, right: 14, child: _viewerBadge()),
                Positioned(left: 14, bottom: 18, child: _comments()),
                Positioned(right: 14, bottom: 24, child: Text('♡ $hearts', style: const TextStyle(color: Colors.white, fontSize: 18))),
              ]),
            ),
            _giftTray(),
          ]),
        ),
      );

  Widget _topBar() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(children: [
          const CircleAvatar(backgroundColor: Color(0xFFB78C5A), child: Text('🐮')),
          const SizedBox(width: 10),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Cow Live', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17)),
            Text('بث البقرة التفاعلي', style: TextStyle(color: Colors.white70, fontSize: 12)),
          ])),
          IconButton(onPressed: () => setState(() => hearts++), icon: const Icon(Icons.favorite, color: Colors.pinkAccent)),
          IconButton(onPressed: () {}, icon: const Icon(Icons.more_vert, color: Colors.white)),
        ]),
      );

  Widget _liveBadge() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(20)),
        child: const Text('● LIVE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
      );

  Widget _viewerBadge() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
        child: Text('👁 $viewers', style: const TextStyle(color: Colors.white, fontSize: 13)),
      );

  Widget _comments() => Container(
        width: 230,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.black.withOpacity(.35), borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final comment in comments.take(3))
            Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text(comment, style: const TextStyle(color: Colors.white, fontSize: 13))),
          const SizedBox(height: 4),
          Text(latestGift, style: const TextStyle(color: Color(0xFFFFD68A), fontSize: 12, fontWeight: FontWeight.bold)),
        ]),
      );

  Widget _giftTray() => Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 18),
        decoration: const BoxDecoration(color: Color(0xFF211D1A), border: Border(top: BorderSide(color: Colors.white12))),
        child: Column(children: [
          Row(children: [
            const Expanded(child: Text('الهدايا', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            TextButton(onPressed: () => setState(() => viewers++), child: const Text('انضم للبث')),
          ]),
          Row(children: gifts.map((gift) => Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => sendGift(gift),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(children: [
                  Text(gift.emoji, style: const TextStyle(fontSize: 29)),
                  const SizedBox(height: 4),
                  Text(gift.name, style: const TextStyle(color: Colors.white, fontSize: 11)),
                  Text('${gift.cost} 🪙', style: const TextStyle(color: Color(0xFFFFD68A), fontSize: 10)),
                ]),
              ),
            ),
          )).toList()),
          const SizedBox(height: 6),
          const Text('نسخة تجريبية: الهدايا هنا للتجربة ولا يتم الدفع', style: TextStyle(color: Colors.white54, fontSize: 10)),
        ]),
      );
}

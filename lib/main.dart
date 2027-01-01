
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

void main() {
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

class _LiveScreenState extends State<LiveScreen> {
  int gifts = 0;
  bool showDonkey = false;
  Timer? donkeyTimer;

  void receiveGift() {
    setState(() {
      gifts++;
      showDonkey = true;
    });

    donkeyTimer?.cancel();

    donkeyTimer = Timer(
      const Duration(seconds: 8),
      () {
        if (mounted) {
          setState(() {
            showDonkey = false;
          });
        }
      },
    );
  }

  @override
  void dispose() {
    donkeyTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF17251C),
      appBar: AppBar(
        title: const Text('Donkey Live'),
        centerTitle: true,
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'LIVE',
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 25),
                const Text(
                  'Welcome to Donkey Live',
                  style: TextStyle(fontSize: 21),
                ),
                const SizedBox(height: 25),
                Text(
                  'Gifts: $gifts',
                  style: const TextStyle(fontSize: 28),
                ),
                const SizedBox(height: 30),
                ElevatedButton(
                  onPressed: receiveGift,
                  child: const Text('Send Gift'),
                ),
              ],
            ),
          ),

          if (showDonkey)
            Positioned.fill(
              child: Center(
                child: SizedBox(
                  width: 330,
                  height: 330,
                  child: ModelViewer(
                    key: ValueKey(gifts),
                    src: 'assets/donkey.glb',
                    autoPlay: true,
                    autoRotate: true,
                    cameraControls: true,
                    backgroundColor: Colors.transparent,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

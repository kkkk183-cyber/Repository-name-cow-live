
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

  void receiveGift() {
    setState(() {
      gifts++;
      showDonkey = true;
    });

    Future.delayed(const Duration(seconds: 8), () {
      if (mounted) {
        setState(() {
          showDonkey = false;
        });
      }
    });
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
        children: [
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'LIVE',
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Welcome to Donkey Live',
                  style: TextStyle(fontSize: 20),
                ),
                const SizedBox(height: 20),
                Text(
                  'Gifts: $gifts',
                  style: const TextStyle(fontSize: 24),
                ),
                const SizedBox(height: 25),
                ElevatedButton(
                  onPressed: receiveGift,
                  child: const Text('Send Gift'),
                ),
              ],
            ),
          ),
          if (showDonkey)
            const Center(
              child: SizedBox(
                width: 300,
                height: 300,
                child: ModelViewer(
                  src: 'assets/donkey.glb',
                  autoPlay: true,
                  cameraControls: true,
                  autoRotate: true,
                  backgroundColor: Colors.transparent,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

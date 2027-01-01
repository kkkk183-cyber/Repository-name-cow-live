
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

  void receiveGift() {
    setState(() {
      gifts++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF17251C),
      appBar: AppBar(
        title: const Text('Donkey Live'),
        backgroundColor: const Color(0xFF17251C),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: ModelViewer(
              key: const ValueKey('donkey-model'),
              src: 'assets/donkey.glb',
              alt: '3D Donkey',
              loading: Loading.eager,
              reveal: Reveal.auto,
              ar: false,
              autoPlay: true,
              animationName: 'Walk',
              animationCrossfadeDuration: 500,
              autoRotate: false,
              cameraControls: false,
              backgroundColor: const Color(0xFF17251C),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 15),
                const Text(
                  'LIVE',
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  'Gifts: $gifts',
                  style: const TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 15),
                Padding(
                  padding: const EdgeInsets.only(bottom: 25),
                  child: ElevatedButton(
                    onPressed: receiveGift,
                    child: const Text('Send Gift'),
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

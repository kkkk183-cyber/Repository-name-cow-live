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
  bool showDonkey = false;

  void receiveGift() {
    setState(() {
      gifts++;
      showDonkey = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF17251C),
      appBar: AppBar(
        title: const Text('Donkey Live'),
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
                  ),
                ),
                const SizedBox(height: 25),
                const Text('Welcome to Donkey Live'),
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
            Positioned(
              top: 10,
              left: 0,
              right: 0,
              height: 330,
              child: ModelViewer(
                key: const ValueKey('donkey-model'),
                src: 'assets/donkey.glb',
                alt: 'Donkey',
                loading: Loading.eager,
                reveal: Reveal.auto,
                ar: false,
                autoPlay: true,
                animationName: 'Graze',
                autoRotate: false,
                cameraControls: true,
                backgroundColor: Colors.transparent,
                debugLogging: true,
              ),
            ),
        ],
      ),
    );
  }
}

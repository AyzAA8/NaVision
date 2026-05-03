import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:nav_vision/camerareader.dart';
import 'package:nav_vision/speechtotext.dart';
import 'package:nav_vision/texttospeech.dart';
import 'package:nav_vision/voice_command.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  bool isProcessing = false;
  bool isUserSpeaking = false;
  bool isAISpeaking = false;
  String _status = "Tap microphone to start";

  late AnimationController _waveController;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();

    // Animation for soundwaves
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    // Animation for user speaking pulse
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
  }

  Future<void> _startVoiceNav() async {
    if (isProcessing) return;

    setState(() {
      isProcessing = true;
      _status = "Listening...";
    });

    try {
      // Simulate AI speaking start
      setState(() => isAISpeaking = true);
      await Future.delayed(const Duration(milliseconds: 800));
      setState(() => isAISpeaking = false);

      // Simulate user speaking
      setState(() => isUserSpeaking = true);

      final command = await GeminiVoiceService.listenForCommand();

      setState(() => isUserSpeaking = false);

      if (command == "text_to_speech") {
        setState(() => _status = "Opening Text to Speech");
        Navigator.push(context, MaterialPageRoute(builder: (_) => TextPage()));
      } else if (command == "speech_to_text") {
        setState(() => _status = "Opening Speech to Text");
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => SpeechPage()),
        );
      } else if (command == "camera_text") {
        setState(() => _status = "Opening Camera Reader");
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => CameraReaderScreen()),
        );
      }
    } catch (e) {
      print('Error in voice navigation: $e');
      setState(() => _status = "Error: Try again");
    } finally {
      setState(() {
        isProcessing = false;
        isUserSpeaking = false;
        isAISpeaking = false;
        _status = "Tap microphone to start";
      });
    }
  }

  @override
  void dispose() {
    _waveController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF020618), // 0%
              Color(0xFF162456), // 50%
              Color(0xFF0F172B), // 100%
            ],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // Top left - Text to Speech button
              Positioned(
                top: 20,
                left: 20,
                child: _CornerButton(
                  icon: Icons.volume_up,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => TextPage()),
                  ),
                ),
              ),

              // Top right - Speech to Text button
              Positioned(
                top: 20,
                right: 20,
                child: _CornerButton(
                  icon: Icons.mic,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => SpeechPage()),
                  ),
                ),
              ),

              // Bottom left - Camera button
              Positioned(
                bottom: 40,
                left: 20,
                child: _CornerButton(
                  icon: Icons.camera_alt,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CameraReaderScreen(),
                    ),
                  ),
                ),
              ),

              // Center - Microphone with animations
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Title
                    const Text(
                      'Voice Assistant',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 60),

                    // Animated microphone
                    GestureDetector(
                      onTap: !isProcessing ? _startVoiceNav : null,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // AI Speaking - Dark waves (when AI talks)
                          if (isAISpeaking)
                            ...List.generate(4, (index) {
                              return AnimatedBuilder(
                                animation: _waveController,
                                builder: (context, child) {
                                  final delay = index * 0.2;
                                  final progress =
                                      (_waveController.value - delay).clamp(
                                        0.0,
                                        1.0,
                                      );
                                  return Container(
                                    width: 200 + (progress * 100 * (index + 1)),
                                    height:
                                        200 + (progress * 100 * (index + 1)),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(
                                          0xFF2A3F5F,
                                        ).withOpacity(0.3 - (progress * 0.3)),
                                        width: 2,
                                      ),
                                    ),
                                  );
                                },
                              );
                            }),

                          // User Speaking - Bright blue waves (when user talks)
                          if (isUserSpeaking)
                            ...List.generate(5, (index) {
                              return AnimatedBuilder(
                                animation: _waveController,
                                builder: (context, child) {
                                  final delay = index * 0.15;
                                  final progress =
                                      (_waveController.value - delay).clamp(
                                        0.0,
                                        1.0,
                                      );
                                  return Container(
                                    width: 220 + (progress * 120 * (index + 1)),
                                    height:
                                        220 + (progress * 120 * (index + 1)),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.blue.shade400.withOpacity(
                                          0.5 - (progress * 0.5),
                                        ),
                                        width: 2,
                                      ),
                                    ),
                                  );
                                },
                              );
                            }),

                          // Neumorphic outer container with soft shadow
                          Container(
                            width: 288,
                            height: 288,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFF314158), // 0%
                                  Color(0xFF0F172B), // 100%
                                ],
                              ),
                              boxShadow: [
                                // Shadow 1: strong bottom-right
                                BoxShadow(
                                  color: Color(0xE6000000), // 90%
                                  offset: Offset(8, 8),
                                  blurRadius: 20,
                                ),

                                // Shadow 2: highlight top-left
                                BoxShadow(
                                  color: Color(0x33475569), // 20%
                                  offset: Offset(-4, -4),
                                  blurRadius: 12,
                                ),

                                // Shadow 3: soft near-shadow
                                BoxShadow(
                                  color: Color(0x66000000), // 40%
                                  offset: Offset(3, 3),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),

                          // Inner inset circle - changes color when user speaks
                          AnimatedBuilder(
                            animation: _pulseController,
                            builder: (context, child) {
                              return Container(
                                width: isUserSpeaking
                                    ? 240 + (_pulseController.value * 15)
                                    : 240,
                                height: isUserSpeaking
                                    ? 240 + (_pulseController.value * 15)
                                    : 240,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: isUserSpeaking
                                        ? [
                                            const Color(0xFF4A9EFF),
                                            const Color(0xFF2563EB),
                                            const Color(0xFF1E3A8A),
                                          ]
                                        : [
                                            const Color(0xFF0F172B),
                                            const Color(0xFF162456),
                                            const Color(0xFF020618),
                                          ],
                                    stops: const [0.3, 0.6, 1.0],
                                  ),
                                  boxShadow: isUserSpeaking
                                      ? [
                                          // Bright glow when speaking
                                          BoxShadow(
                                            color: Colors.blue.withOpacity(0.6),
                                            blurRadius: 40,
                                            spreadRadius: 5,
                                          ),
                                        ]
                                      : [
                                          // Inner shadow (top-left dark)
                                          BoxShadow(
                                            color: Color(0xE6000000), // 90%
                                            offset: Offset(12, 12),
                                            blurRadius: 24,
                                          ),
                                          // Inner shadow (bottom-right darker)
                                          BoxShadow(
                                            color: Color(0x332563EB), // 30%
                                            offset: Offset(-12, -12),
                                            blurRadius: 24,
                                          ),
                                          // Subtle inner highlight
                                          BoxShadow(
                                            color: Color(0x66000000), // 40%
                                            offset: Offset(0, 0),
                                            blurRadius: 40,
                                          ),
                                        ],
                                ),
                                child: Icon(
                                  Icons.mic,
                                  color: isUserSpeaking
                                      ? Colors.white
                                      : const Color(0xFF2A4A6F),
                                  size: 90,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 60),

                    // Status text
                    Text(
                      _status,
                      style: const TextStyle(
                        fontSize: 18,
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 16),

                    // Instruction text
                    if (!isProcessing)
                      Text(
                        'Say: "Camera", "Speech to text", or "Text to speech"',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.blue.shade300.withOpacity(0.7),
                        ),
                        textAlign: TextAlign.center,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Corner button widget
class _CornerButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CornerButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: Colors.blue.shade700,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.blue.withOpacity(0.3),
              blurRadius: 15,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 30),
      ),
    );
  }
}

// Placeholder Text to Speech Screen
class TextToSpeechScreen extends StatelessWidget {
  const TextToSpeechScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Text to Speech'),
        backgroundColor: Colors.blue.shade700,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.blue.shade50, Colors.indigo.shade100],
          ),
        ),
        child: const Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'Your Text-to-Speech interface goes here...',
              style: TextStyle(fontSize: 18, color: Colors.black87),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

// Placeholder Speech to Text Screen
class SpeechToTextScreen extends StatelessWidget {
  const SpeechToTextScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Speech to Text'),
        backgroundColor: Colors.purple.shade700,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.purple.shade50, Colors.pink.shade100],
          ),
        ),
        child: const Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'Your Speech-to-Text interface goes here...',
              style: TextStyle(fontSize: 18, color: Colors.black87),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

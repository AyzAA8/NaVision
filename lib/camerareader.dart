import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class CameraReaderScreen extends StatefulWidget {
  const CameraReaderScreen({super.key});

  @override
  State<CameraReaderScreen> createState() => _CameraReaderScreenState();
}

class _CameraReaderScreenState extends State<CameraReaderScreen> {
  CameraController? _cameraController;
  late TextRecognizer _textRecognizer;
  late FlutterTts _tts;
  bool _isProcessing = false;
  bool _isSpeaking = false;
  bool _isScanning = false;
  String _detectedText = '';
  Timer? _scanTimer;

  @override
  void initState() {
    super.initState();
    _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    _tts = FlutterTts();
    _initializeTts();
    _initializeCamera();
  }

  Future<void> _initializeTts() async {
    await _tts.setLanguage("en-US");
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);

    _tts.setCompletionHandler(() {
      if (mounted) {
        setState(() {
          _isSpeaking = false;
        });
      }
    });
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      final backCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
      );

      _cameraController = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await _cameraController?.initialize();

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      debugPrint('Error initializing camera: $e');
    }
  }

  void _startScanning() {
    if (_isScanning) return;

    setState(() {
      _isScanning = true;
    });

    // Capture and process images every 2 seconds
    _scanTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (!_isProcessing && _cameraController != null) {
        _captureAndProcess();
      }
    });
  }

  void _stopScanning() {
    _scanTimer?.cancel();
    setState(() {
      _isScanning = false;
    });
  }

  Future<void> _captureAndProcess() async {
    if (_isProcessing || _cameraController == null) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      final XFile imageFile = await _cameraController!.takePicture();
      final inputImage = InputImage.fromFilePath(imageFile.path);

      debugPrint('Processing image...');
      final recognizedText = await _textRecognizer.processImage(inputImage);
      debugPrint('Recognized text: ${recognizedText.text}');

      if (mounted && recognizedText.text.trim().isNotEmpty) {
        setState(() {
          _detectedText = recognizedText.text.trim();
        });

        if (!_isSpeaking) {
          _speakText(_detectedText);
        }
      }
    } catch (e) {
      debugPrint('Error capturing/processing image: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _speakText(String text) async {
    if (_isSpeaking || text.isEmpty) return;

    setState(() {
      _isSpeaking = true;
    });

    await _tts.speak(text);
  }

  Future<void> _stopSpeaking() async {
    await _tts.stop();
    setState(() {
      _isSpeaking = false;
    });
  }

  @override
  void dispose() {
    _scanTimer?.cancel();
    _cameraController?.dispose();
    _textRecognizer.close();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172B),
        elevation: 0,
        title: const Text(
          'Camera Reader',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            // Camera Preview
            if (_cameraController?.value.isInitialized ?? false)
              SizedBox.expand(child: CameraPreview(_cameraController!))
            else
              const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),

            // Frosted Detected Text Box
            if (_detectedText.isNotEmpty)
              Positioned(
                top: 20,
                left: 20,
                right: 20,
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        const Color(0xFF162456).withOpacity(0.65),
                        const Color(0xFF0F172B).withOpacity(0.55),
                      ],
                    ),
                    border: Border.all(
                      color: const Color(0xFF1E3A8A).withOpacity(0.4),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                      BoxShadow(
                        color: Colors.white.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(-4, -4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _isSpeaking ? Icons.volume_up : Icons.text_fields,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _isSpeaking ? 'Speaking...' : 'Text Detected',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Divider(color: Colors.white24, height: 1),
                      const SizedBox(height: 10),
                      Text(
                        _detectedText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          height: 1.3,
                        ),
                        maxLines: 8,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),

            // Processing bubble
            if (_isProcessing)
              Positioned(
                top: 50,
                right: 20,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF2563EB).withOpacity(0.7),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF3B82F6).withOpacity(0.7),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(5),
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  ),
                ),
              ),

            // Bottom Controls
            Positioned(
              bottom: 40,
              left: 20,
              right: 20,
              child: Column(
                children: [
                  // Scan Button Styled
                  _buildNeumorphicButton(
                    onTap: _isScanning ? _stopScanning : _startScanning,
                    text: _isScanning ? "Stop Scanning" : "Start Scanning",
                    icon: _isScanning ? Icons.stop : Icons.play_arrow,
                    color1: _isScanning
                        ? const Color(0xFF51A2FF)
                        : const Color(0xFF1E3A8A),
                    color2: _isScanning
                        ? const Color(0xFF155DFC)
                        : const Color(0xFF162456),
                  ),

                  const SizedBox(height: 14),

                  if (_isSpeaking)
                    _buildNeumorphicButton(
                      onTap: _stopSpeaking,
                      text: "Stop Speaking",
                      icon: Icons.volume_off,
                      color1: const Color(0xFF155DFC),
                      color2: const Color(0xFF2B7FFF),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Same UI button style everywhere
  Widget _buildNeumorphicButton({
    required VoidCallback onTap,
    required String text,
    required IconData icon,
    required Color color1,
    required Color color2,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 30),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(40),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color1, color2],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.6),
              blurRadius: 12,
              offset: const Offset(4, 4),
            ),
            BoxShadow(
              color: Colors.white.withOpacity(0.07),
              blurRadius: 12,
              offset: const Offset(-4, -4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 10),
            Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

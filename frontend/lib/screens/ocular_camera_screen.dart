// File: lib/screens/ocular_camera_screen.dart
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';

class OcularCameraScreen extends StatefulWidget {
  const OcularCameraScreen({super.key});

  @override
  State<OcularCameraScreen> createState() => _OcularCameraScreenState();
}

class _OcularCameraScreenState extends State<OcularCameraScreen> {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isReady = false;
  bool _isCapturing = false; // <-- NEW: Tracks if the camera is processing

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    _cameras = await availableCameras();
    if (_cameras != null && _cameras!.isNotEmpty) {
      // FIX 1: Set to medium resolution and disable audio. 
      // Emulators often crash on 'high' resolution, and disabling audio prevents mic permission errors.
      _controller = CameraController(
        _cameras![0], 
        ResolutionPreset.medium, 
        enableAudio: false, 
      );
      
      await _controller!.initialize();
      if (mounted) {
        setState(() => _isReady = true);
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  // --- UPGRADED CAPTURE FUNCTION (Flash-Safe) ---
  Future<void> _takePicture() async {
    if (!_controller!.value.isInitialized) return;
    if (_controller!.value.isTakingPicture || _isCapturing) return;

    setState(() => _isCapturing = true); // Show loading spinner

    try {
      // FIX: Wrap the flash setting in its own try-catch block.
      // If the camera (like a webcam or front lens) has no flash, it will safely ignore the error.
      try {
        await _controller!.setFlashMode(FlashMode.off);
      } catch (flashError) {
        debugPrint('Flash not supported on this lens, proceeding with capture...');
      }
      
      // Capture the image
     // Capture the image
      final XFile picture = await _controller!.takePicture();
      
      if (mounted) {
        // FIX: Return the full XFile object instead of just the path string!
        Navigator.pop(context, picture);
      }
    } catch (e) {
      debugPrint('Error capturing image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Camera error: $e', style: const TextStyle(color: Colors.white))),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCapturing = false);
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    if (!_isReady || _controller == null) {
      return const Scaffold(
        backgroundColor: Color(0xFF14213D),
        body: Center(child: CircularProgressIndicator(color: Color(0xFFFCA311))),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. The Live Camera Feed
          CameraPreview(_controller!),
          
          // 2. The Custom Eye Grid Overlay
          CustomPaint(
            painter: EyeGridOverlay(),
          ),

          // 3. UI Controls
          SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white, size: 30),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'ALIGN EYE IN GRID',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                      ),
                    ],
                  ),
                ),
                
                // Capture Button
                Padding(
                  padding: const EdgeInsets.only(bottom: 40.0),
                  child: GestureDetector(
                    onTap: _isCapturing ? null : _takePicture, // Disable clicks while capturing
                    child: Container(
                      height: 80,
                      width: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFFCA311), width: 4),
                        color: const Color(0xFF14213D).withValues(alpha: 0.8),
                      ),
                      // FIX 3: Show a spinner when processing so you know it worked!
                      child: _isCapturing 
                          ? const Padding(
                              padding: EdgeInsets.all(20.0),
                              child: CircularProgressIndicator(color: Color(0xFFFCA311), strokeWidth: 3),
                            )
                          : const Icon(Icons.camera_alt, color: Color(0xFFFCA311), size: 36),
                    ),
                  ),
                )
              ],
            ),
          )
        ],
      ),
    );
  }
}

// --- THE GRID PAINTER ---
class EyeGridOverlay extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    final gridPaint = Paint()
      ..color = const Color(0xFFFCA311).withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
      
    canvas.drawLine(Offset(size.width / 2, 0), Offset(size.width / 2, size.height), gridPaint);
    canvas.drawLine(Offset(0, size.height / 2), Offset(size.width, size.height / 2), gridPaint);

    final contourPaint = Paint()
      ..color = const Color(0xFFFCA311).withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
      
    final ovalRect = Rect.fromCenter(center: center, width: size.width * 0.8, height: size.width * 0.45);
    canvas.drawOval(ovalRect, contourPaint);
    canvas.drawCircle(center, size.width * 0.18, contourPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
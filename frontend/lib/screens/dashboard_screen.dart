// File: lib/screens/dashboard_screen.dart
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart'; 
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:ui';
import 'package:image_picker/image_picker.dart'; 
import '../models/medical_case.dart';
import 'login_screen.dart';
import 'workspace_screen.dart';

class DashboardScreen extends StatefulWidget {
  final String doctorName; // <-- NEW: Variable to hold the dynamically loaded name

  const DashboardScreen({super.key, required this.doctorName}); // <-- NEW: Required in constructor

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int sessionTimerSeconds = 300; 
  Timer? sessionTimer;
  bool isUploading = false; 
  List<MedicalCase> sessionQueue = []; 

  @override
  void initState() {
    super.initState();
    startTimer();
  }

  void startTimer() {
    sessionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          if (sessionTimerSeconds > 0) {
            sessionTimerSeconds--;
          } else {
            handleLogout();
          }
        });
      }
    });
  }

  @override
  void dispose() {
    sessionTimer?.cancel();
    super.dispose();
  }

  void handleLogout() {
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen()));
  }

  // --- REAL FILE UPLOAD LOGIC ---
  Future<void> handleImageUpload() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;

    setState(() => isUploading = true);

    try {
      // 1. Determine the correct IP address
      String serverUrl = kIsWeb 
          ? 'http://127.0.0.1:5000/upload_scan' 
          : 'http://10.0.2.2:5000/upload_scan';

      // 2. Prepare the image to be sent
      var request = http.MultipartRequest('POST', Uri.parse(serverUrl));
      
      if (kIsWeb) {
        request.files.add(http.MultipartFile.fromBytes('image', await image.readAsBytes(), filename: 'web_image.jpg'));
      } else {
        request.files.add(await http.MultipartFile.fromPath('image', image.path));
      }

      // 3. Send to Python and wait for the AI
      var response = await request.send();
      var responseData = await response.stream.bytesToString();
      var jsonMap = json.decode(responseData); 

      // 4. Map the Python response to the Flutter UI
      final apiResponse = MedicalCase(
        id: jsonMap['id'],
        anomalyType: jsonMap['anomalyType'],
        condition: jsonMap['condition'],
        probability: jsonMap['probability'],
        urgency: jsonMap['urgency'],
        badgeColor: const Color(0xFFEF4444),
        focusZone: jsonMap['focusZone'],
        litTitle: jsonMap['litTitle'],
        litText: jsonMap['litText'],
        localImagePath: image.path, 
      );

      setState(() {
        sessionQueue.insert(0, apiResponse);
        isUploading = false;
      });

      if (mounted) {
        Navigator.push(context, MaterialPageRoute(builder: (context) => WorkspaceScreen(activeCase: apiResponse)));
      }
    } catch (e) {
      print("Error connecting to server: $e");
      setState(() => isUploading = false);
    }
  }

  String get formattedTime {
    int mins = sessionTimerSeconds ~/ 60;
    int secs = sessionTimerSeconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // HEADER SECTION
            Container(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              decoration: const BoxDecoration(
                color: Color(0xFF14213D), 
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(32))
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(width: 6, height: 6, decoration: const BoxDecoration(color: Color(0xFFFCA311), shape: BoxShape.circle)),
                          const SizedBox(width: 8),
                          const Text('SESSION ACTIVE', style: TextStyle(fontSize: 10, color: Colors.white70, fontWeight: FontWeight.bold, letterSpacing: 1.2, fontFamily: 'monospace')),
                        ],
                      ),
                      InkWell(
                        onTap: handleLogout,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                          child: Row(
                            children: const [
                              Icon(Icons.login_rounded, color: Color(0xFFEF4444), size: 12),
                              SizedBox(width: 6),
                              Text('Exit', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFEF4444))),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('WELCOME BACK', style: TextStyle(fontSize: 10, color: Colors.white70, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
                          const SizedBox(height: 2),
                          // <-- NEW: Displays the dynamic doctorName passed from the Login screen
                          Text(widget.doctorName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.5)), 
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: const Color(0xFF0A0F1D), borderRadius: BorderRadius.circular(8)),
                        child: Row(
                          children: [
                            const Icon(Icons.access_time_filled, color: Color(0xFFFCA311), size: 12),
                            const SizedBox(width: 6),
                            Text(formattedTime, style: const TextStyle(fontSize: 11, color: Color(0xFFFCA311), fontWeight: FontWeight.bold, fontFamily: 'monospace')),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            // MAIN CONTENT
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // DASHED DROPZONE
                  InkWell(
                    onTap: isUploading ? null : handleImageUpload,
                    child: CustomPaint(
                      painter: DashedBorderPainter(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
                        width: double.infinity,
                        child: Column(
                          children: [
                            Container(
                              width: 54, height: 54,
                              decoration: const BoxDecoration(color: Color(0xFFFFF7ED), shape: BoxShape.circle),
                              child: isUploading 
                                  ? const Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator(color: Color(0xFFFCA311), strokeWidth: 3))
                                  : const Icon(Icons.cloud_upload, color: Color(0xFFFCA311), size: 28),
                            ),
                            const SizedBox(height: 16),
                            Text(isUploading ? 'Analyzing Image...' : 'Slit-Lamp Photo Dropzone', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF14213D))),
                            const SizedBox(height: 6),
                            const Text('Tap here to select and load an eye image file\ndirectly into the neural execution engine.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Color(0xFF64748B), height: 1.4)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // TELEMETRY CARD
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(color: const Color(0xFF14213D), borderRadius: BorderRadius.circular(16)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(color: Color(0xFF064E3B), shape: BoxShape.circle),
                              child: const Icon(Icons.dns, color: Color(0xFF34D399), size: 16),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text('MODEL TELEMETRY', style: TextStyle(fontSize: 9, color: Colors.white70, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                                SizedBox(height: 2),
                                Text('CNN Engine: Online', style: TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: const [
                            Text('LATENCY', style: TextStyle(fontSize: 9, color: Colors.white70, fontWeight: FontWeight.bold)),
                            SizedBox(height: 2),
                            Text('120ms', style: TextStyle(fontSize: 13, color: Color(0xFFFCA311), fontWeight: FontWeight.w900)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // QUEUE HEADER
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('UPLOAD QUEUE (THIS SESSION)', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Color(0xFF94A3B8), letterSpacing: 0.5)),
                      Text('${sessionQueue.length} SCANS', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Color(0xFF94A3B8))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  
                  // DYNAMIC QUEUE ITEMS OR EMPTY STATE
                  ...sessionQueue.map((caseItem) => _buildQueueItem(caseItem)),
                  
                  if (sessionQueue.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: Text(
                          'No scans processed in this session yet.\nTap the dropzone above to begin.', 
                          textAlign: TextAlign.center, 
                          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11, height: 1.5)
                        ),
                      ),
                    ),
                ],
              ),
            ),
            
            // FOOTER
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.lock, size: 12, color: Color(0xFF94A3B8)),
                  SizedBox(width: 6),
                  Text('Temporary buffer memory active. Data is cleared on session exit.', style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQueueItem(MedicalCase caseItem) {
    IconData itemIcon;
    if (caseItem.anomalyType == 'keratitis') itemIcon = Icons.visibility;
    else if (caseItem.anomalyType == 'cataract') itemIcon = Icons.settings_backup_restore;
    else itemIcon = Icons.visibility;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => WorkspaceScreen(activeCase: caseItem))),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white, 
            border: Border.all(color: const Color(0xFFE2E8F0)), 
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: caseItem.badgeColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                    child: Icon(itemIcon, color: caseItem.badgeColor, size: 16),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Scan_KDF_${caseItem.id}.jpg', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                      const SizedBox(height: 2),
                      Text(caseItem.urgency, style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
                    ],
                  ),
                ],
              ),
              const Icon(Icons.chevron_right, size: 16, color: Color(0xFFCBD5E1)),
            ],
          ),
        ),
      ),
    );
  }
}

class DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = const Color(0xFFFCA311).withValues(alpha: 0.4)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final RRect rrect = RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, size.width, size.height), const Radius.circular(16));
    final Path path = Path()..addRRect(rrect);
    final Path dashedPath = Path();

    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        dashedPath.addPath(metric.extractPath(distance, distance + 6), Offset.zero);
        distance += 10;
      }
    }
    canvas.drawPath(dashedPath, paint);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
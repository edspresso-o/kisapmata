// File: lib/screens/workspace_screen.dart
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/material.dart';
import 'dart:io'; 
import 'package:flutter/foundation.dart'; 
import '../models/medical_case.dart';
import '../painters/eye_painter.dart';
import 'report_screen.dart';

class WorkspaceScreen extends StatefulWidget {
  final MedicalCase activeCase;
  const WorkspaceScreen({super.key, required this.activeCase});

  @override
  State<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends State<WorkspaceScreen> {
  double activeScale = 1.0;
  bool gradCamOverlayActive = true;
  TextEditingController doctorNotesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    doctorNotesController.text = widget.activeCase.notes; 
  }

  @override
  void dispose() {
    doctorNotesController.dispose();
    super.dispose();
  }

  void adjustZoom(double step) {
    setState(() {
      activeScale = (activeScale + step).clamp(1.0, 3.0);
    });
  }

  Future<void> proceedToReport() async {
    String serverUrl = kIsWeb ? 'http://127.0.0.1:5000/update_notes' : 'http://10.0.2.2:5000/update_notes';
    
    // Send notes to backend
    try {
      await http.post(
        Uri.parse(serverUrl),
        headers: {"Content-Type": "application/json"},
        body: json.encode({
          "case_id": widget.activeCase.id,
          "notes": doctorNotesController.text,
        }),
      );
    } catch (e) {
      print("Failed to save notes: $e");
    }

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ReportScreen(
            activeCase: widget.activeCase,
            finalNotes: doctorNotesController.text,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(color: Color(0xFF14213D), borderRadius: BorderRadius.vertical(bottom: Radius.circular(16))),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    child: Row(
                      children: const [
                        Icon(Icons.chevron_left, color: Colors.white54, size: 16),
                        Text('Dashboard', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white54)),
                      ],
                    ),
                  ),
                  const Text('DIAGNOSTIC TERMINAL', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 1.5)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  AspectRatio(
                    aspectRatio: 4 / 3,
                    child: Container(
                      decoration: BoxDecoration(color: const Color(0xFF0F1524), borderRadius: BorderRadius.circular(16), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)]),
                      clipBehavior: Clip.hardEdge,
                      child: Stack(
                        children: [
                          
                          // --- CROSS-PLATFORM IMAGE DISPLAY LOGIC ---
                          if (widget.activeCase.localImagePath != null)
                            Positioned.fill(
                              child: Transform.scale(
                                scale: activeScale,
                                child: kIsWeb 
                                  ? Image.network(
                                      widget.activeCase.localImagePath!,
                                      fit: BoxFit.cover,
                                    )
                                  : Image.file(
                                      File(widget.activeCase.localImagePath!),
                                      fit: BoxFit.cover,
                                    ),
                              ),
                            )
                          else
                            Positioned.fill(
                              child: CustomPaint(painter: EyePainter(stateKey: widget.activeCase.anomalyType, zoom: activeScale, gradCamOn: false)),
                            ),

                          // --- GRAD-CAM OVERLAY LOGIC ---
                          if (gradCamOverlayActive)
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    center: const Alignment(0.0, -0.2), 
                                    radius: 0.6 * activeScale,
                                    colors: const [Color(0xB3FCA311), Color(0x59EF4444), Colors.transparent],
                                    stops: const [0.0, 0.5, 1.0],
                                  ),
                                ),
                              ),
                            ),

                          Positioned(
                            bottom: 12, left: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(4)),
                              child: Row(
                                children: [
                                  const Icon(Icons.zoom_in, color: Color(0xFFFCA311), size: 10),
                                  const SizedBox(width: 4),
                                  Text('${activeScale.toStringAsFixed(1)}x Zoom', style: const TextStyle(color: Colors.white, fontSize: 9, fontFamily: 'monospace')),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // --- RESTORED: ZOOM & TRANSPARENCY TOOLS ---
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: Colors.grey[50], border: Border.all(color: Colors.grey[200]!), borderRadius: BorderRadius.circular(16)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('IRIS ZOOM RATE', style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Colors.grey, letterSpacing: 1.2)),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  InkWell(
                                    onTap: () => adjustZoom(-0.5),
                                    child: Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.grey[300]!), borderRadius: BorderRadius.circular(6)), child: const Icon(Icons.remove, size: 14)),
                                  ),
                                  Text('${activeScale.toStringAsFixed(1)}x', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
                                  InkWell(
                                    onTap: () => adjustZoom(0.5),
                                    child: Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.grey[300]!), borderRadius: BorderRadius.circular(6)), child: const Icon(Icons.add, size: 14)),
                                  ),
                                ],
                              )
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(() => gradCamOverlayActive = !gradCamOverlayActive),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: Colors.grey[50], border: Border.all(color: Colors.grey[200]!), borderRadius: BorderRadius.circular(16)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('TRANSPARENCY TOOL', style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Colors.grey, letterSpacing: 1.2)),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Grad-CAM', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                    Container(
                                      width: 32, height: 16,
                                      decoration: BoxDecoration(color: gradCamOverlayActive ? Colors.red : Colors.grey[300], borderRadius: BorderRadius.circular(8)),
                                      child: Stack(
                                        children: [
                                          AnimatedPositioned(
                                            duration: const Duration(milliseconds: 200), curve: Curves.easeIn,
                                            top: 2, left: gradCamOverlayActive ? 18 : 2,
                                            child: Container(width: 12, height: 12, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                                          )
                                        ],
                                      ),
                                    ),
                                  ],
                                )
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: const Color(0xFF14213D), borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('CNN CLASSIFICATION', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white54, letterSpacing: 1.2)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(color: widget.activeCase.badgeColor, borderRadius: BorderRadius.circular(4)),
                              child: Text(widget.activeCase.urgency, style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Colors.white)),
                            ),
                          ],
                        ),
                        const Divider(color: Colors.white10, height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(widget.activeCase.condition, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFFFCA311))),
                                  const SizedBox(height: 4),
                                  Text('Saliency Focus: ${widget.activeCase.focusZone}', style: const TextStyle(fontSize: 10, color: Colors.white70)),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text('CONFIDENCE', style: TextStyle(fontSize: 9, color: Colors.white54, fontFamily: 'monospace')),
                                Text(widget.activeCase.probability, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white, fontFamily: 'monospace')),
                              ],
                            )
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('CLINICAL TRIAGE ANNOTATIONS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.grey, letterSpacing: 1.2)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: doctorNotesController,
                    maxLines: 4,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF334155)),
                    decoration: InputDecoration(
                      hintText: 'Add specific slit-lamp observations, measurements or referral instructions...',
                      hintStyle: TextStyle(fontSize: 12, color: Colors.grey[400]),
                      filled: true, fillColor: Colors.grey[50],
                      enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey[200]!), borderRadius: BorderRadius.circular(12)),
                      focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: Color(0xFFFCA311)), borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.grey[50], border: Border(top: BorderSide(color: Colors.grey[200]!))),
              child: ElevatedButton(
                onPressed: proceedToReport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF14213D), foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Proceed to Reporting & Export', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
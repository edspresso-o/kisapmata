// File: lib/screens/workspace_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:convert';
import 'dart:io';
import '../models/medical_case.dart';
import 'report_screen.dart';

class WorkspaceScreen extends StatefulWidget {
  final MedicalCase activeCase;

  const WorkspaceScreen({super.key, required this.activeCase});

  @override
  State<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends State<WorkspaceScreen> {
  final TextEditingController doctorNotesController = TextEditingController();
  double currentZoom = 1.0;
  bool isGradCamActive = false;
  bool isSyncing = false;

  void increaseZoom() {
    if (currentZoom < 3.0) setState(() => currentZoom += 0.5);
  }

  void decreaseZoom() {
    if (currentZoom > 1.0) setState(() => currentZoom -= 0.5);
  }

  // --- DPA COMPLIANT: OFFLINE REPORT GENERATION ---
  void proceedToReport() {
    // Navigates instantly. Leaves no trace on the database.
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

  // --- SECURED: EMR SYNC TRIGGER USING .ENV ---
  // --- SECURED: EMR SYNC TRIGGER USING .ENV ---
  // --- SECURED: EMR SYNC TRIGGER USING .ENV ---
  Future<void> handleEmrSync() async {
    setState(() => isSyncing = true);
    
    // Grabs the base URL and Secret Key from .env
    String baseUrl = dotenv.env['API_BASE_URL'] ?? 'http://127.0.0.1:5000';
    
    // --- CRITICAL FIX: Auto-route for Android Emulators ---
    if (!kIsWeb && baseUrl.contains('127.0.0.1')) {
      baseUrl = baseUrl.replaceAll('127.0.0.1', '10.0.2.2');
    }

    String secretKey = dotenv.env['API_SECRET_KEY'] ?? 'kisapmata_kdf_2026_secure';
    String serverUrl = '$baseUrl/emr_sync';
    
    try {
      final response = await http.post(
        Uri.parse(serverUrl),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $secretKey" // Your digital ID badge
        },
        body: json.encode({
          "case_id": widget.activeCase.id,
          "anomalyType": widget.activeCase.anomalyType,
          "condition": widget.activeCase.condition,
          "probability": widget.activeCase.probability,
          "urgency": widget.activeCase.urgency,
          "focusZone": widget.activeCase.focusZone,
          "litTitle": widget.activeCase.litTitle,
          "notes": doctorNotesController.text.isEmpty ? widget.activeCase.litText : doctorNotesController.text,
        }),
      );

      if (response.statusCode == 200) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✓ EMR Sync Complete. Patient profile securely logged.'), backgroundColor: Color(0xFF10B981)));
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('EMR Sync Failed. Check server terminal for errors.'), backgroundColor: Colors.red));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Network Error: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => isSyncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // --- HEADER ---
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: const BoxDecoration(color: Color(0xFF14213D), borderRadius: BorderRadius.vertical(bottom: Radius.circular(16))),
              child: Row(
                children: [
                  InkWell(onTap: () => Navigator.pop(context), child: Row(children: const [Icon(Icons.chevron_left, color: Colors.white, size: 20), Text('Dashboard', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))])),
                  const Spacer(),
                  const Text('DIAGNOSTIC TERMINAL', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 1.0)),
                ],
              ),
            ),
            
            // --- MAIN CONTENT ---
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // --- IMAGE PREVIEW W/ GRAD-CAM FIX ---
                  Container(
                    height: 240, width: double.infinity,
                    decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10, offset: const Offset(0, 4))]),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Stack(
                        children: [
                          Center(
                            child: AnimatedScale(
                              scale: currentZoom, duration: const Duration(milliseconds: 200),
                              child: (widget.activeCase.localImagePath != null && widget.activeCase.localImagePath!.isNotEmpty)
                                  ? (kIsWeb ? Image.network(widget.activeCase.localImagePath!, fit: BoxFit.cover, height: double.infinity, width: double.infinity) : Image.file(File(widget.activeCase.localImagePath!), fit: BoxFit.cover, height: double.infinity, width: double.infinity))
                                  : const Icon(Icons.remove_red_eye, size: 100, color: Colors.white24),
                            ),
                          ),
                          // --- FIXED: Centered Grad-CAM Overlay ---
                          if (isGradCamActive) 
                            Container(
                              decoration: BoxDecoration(
                                gradient: RadialGradient(
                                  center: Alignment.center, // Perfectly centered
                                  radius: 0.6,
                                  colors: [Colors.orange.withValues(alpha: 0.6), Colors.red.withValues(alpha: 0.3), Colors.transparent]
                                )
                              )
                            ),
                          Positioned(bottom: 12, left: 12, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(6)), child: Row(children: [const Icon(Icons.zoom_in, color: Color(0xFFFCA311), size: 12), const SizedBox(width: 6), Text('${currentZoom.toStringAsFixed(1)}x Zoom', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold))]))),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                // --- ZOOM & TRANSPARENCY CONTROLS ---
                  Row(
                    children: [
                      // --- Fixed: Zoom Card ---
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(16), // Increased overall padding
                          decoration: BoxDecoration(color: const Color(0xFFF8FAFC), border: Border.all(color: const Color(0xFFE2E8F0)), borderRadius: BorderRadius.circular(12)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('IRIS ZOOM RATE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Color(0xFF94A3B8), letterSpacing: 0.5)),
                              const SizedBox(height: 12), // Added more breathing room
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  InkWell(
                                    onTap: decreaseZoom, 
                                    child: Container(
                                      width: 32, height: 32, // Forced perfect squares
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFCBD5E1)), borderRadius: BorderRadius.circular(8)), 
                                      child: const Icon(Icons.remove, size: 18, color: Color(0xFF14213D))
                                    )
                                  ),
                                  Text('${currentZoom.toStringAsFixed(1)}x', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF14213D))),
                                  InkWell(
                                    onTap: increaseZoom, 
                                    child: Container(
                                      width: 32, height: 32, // Forced perfect squares
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFCBD5E1)), borderRadius: BorderRadius.circular(8)), 
                                      child: const Icon(Icons.add, size: 18, color: Color(0xFF14213D))
                                    )
                                  ),
                                ],
                              )
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      
                      // --- Fixed: Transparency Card ---
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(16), // Increased overall padding
                          decoration: BoxDecoration(color: const Color(0xFFF8FAFC), border: Border.all(color: const Color(0xFFE2E8F0)), borderRadius: BorderRadius.circular(12)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('TRANSPARENCY TOOL', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Color(0xFF94A3B8), letterSpacing: 0.5)),
                              const SizedBox(height: 12), // Added more breathing room
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.center, // Forces text and switch to align perfectly
                                children: [
                                  const Text('Grad-CAM\nOverlay', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF14213D), height: 1.2)),
                                  Transform.scale(
                                    scale: 0.85, // Scaled slightly to match the bold text
                                    child: CupertinoSwitch(
                                      value: isGradCamActive, 
                                      onChanged: (val) => setState(() => isGradCamActive = val), 
                                      activeTrackColor: const Color(0xFFEF4444)
                                    )
                                  )
                                ],
                              )
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  // --- DOCTOR ANNOTATIONS INPUT ---
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('CLINICAL TRIAGE ANNOTATIONS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Color(0xFF94A3B8))), InkWell(onTap: () {}, child: const Text('Auto-fill', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFFFCA311))))]),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(border: Border.all(color: const Color(0xFFE2E8F0)), borderRadius: BorderRadius.circular(12)),
                    child: TextField(controller: doctorNotesController, maxLines: 4, style: const TextStyle(fontSize: 13, color: Color(0xFF14213D)), decoration: const InputDecoration(hintText: 'Add specific slit-lamp observations, corneal lesion measurements or referral instructions...', hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 13), border: InputBorder.none, contentPadding: EdgeInsets.all(16))),
                  ),
                ],
              ),
            ),
            
            // --- ACTION BUTTONS (REPORT & EMR SYNC) ---
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              decoration: BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Colors.grey.shade200))),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: proceedToReport, // Local memory navigation
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFCA311), foregroundColor: const Color(0xFF14213D), minimumSize: const Size(double.infinity, 48), padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: const [Icon(Icons.description, size: 16), SizedBox(width: 6), Text('Awareness Report', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))]),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isSyncing ? null : handleEmrSync, // Database interaction
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF14213D), foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 48), padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        isSyncing ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.sync, size: 16),
                        const SizedBox(width: 6),
                        Text(isSyncing ? 'Syncing...' : 'EMR Sync', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
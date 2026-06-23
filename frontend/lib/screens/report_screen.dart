// File: lib/screens/report_screen.dart
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/medical_case.dart';
import 'dashboard_screen.dart';

class ReportScreen extends StatefulWidget {
  final MedicalCase activeCase;
  final String finalNotes;

  const ReportScreen({super.key, required this.activeCase, required this.finalNotes});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  bool isPrinting = false;
  bool printSuccess = false;

  // --- REAL PDF GENERATION LOGIC ---
  Future<void> generateAndPrintPDF() async {
    setState(() => isPrinting = true);
    
    final pdf = pw.Document();
    final displayNotes = widget.finalNotes.trim().isEmpty ? 'None recorded.' : widget.finalNotes.trim();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('KISAPMATA OCULAR TRIAGE REPORT', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 10),
              pw.Text('Case ID: KDF-${widget.activeCase.id}'),
              pw.Text('Date Generated: ${DateTime.now().toString().substring(0, 10)}'),
              pw.Divider(),
              pw.SizedBox(height: 20),
              
              pw.Text('AI CLASSIFIER OUTPUT', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
              pw.Text('Condition: ${widget.activeCase.condition}'),
              pw.Text('Validation Rate: ${widget.activeCase.probability}'),
              pw.Text('Urgency: ${widget.activeCase.urgency}'),
              pw.SizedBox(height: 20),

              pw.Text('CLINICAL OBSERVATIONS & ADVICE', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
              pw.Container(
                padding: pw.EdgeInsets.all(10), // Cleared invalid const assignment
                decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey)),
                child: pw.Text(displayNotes),
              ),
              pw.SizedBox(height: 20),

              pw.Text('PATIENT HEALTH LITERACY SECTION', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
              pw.Text(widget.activeCase.litTitle, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.Text(widget.activeCase.litText),
            ],
          );
        },
      ),
    );

    // This triggers the native Android/Web print/save dialog
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Kisapmata_Report_${widget.activeCase.id}.pdf'
    );

    if (mounted) {
      setState(() { 
        isPrinting = false; 
        printSuccess = true; 
      });
    }
  }

  void clearSessionAndReturn() {
    Navigator.pushAndRemoveUntil(
      context, 
      MaterialPageRoute(builder: (context) => const DashboardScreen(doctorName: 'Dr. Ramos, OPH')), 
      (Route<dynamic> route) => false
    );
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
              decoration: const BoxDecoration(
                color: Color(0xFF14213D), 
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(16))
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context), 
                    child: Row(
                      children: const [
                        Icon(Icons.chevron_left, color: Colors.white54, size: 16), 
                        Text('Workspace', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white54))
                      ]
                    )
                  ),
                  const Text('REPORTING & EXPORT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 1.5)),
                ],
              ),
            ),
            Expanded(
              child: Container(
                color: Colors.grey[300],
                padding: const EdgeInsets.all(16),
                child: ListView(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('KISAPMATA OCULAR TRIAGE', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF14213D))),
                          const SizedBox(height: 16),
                          Text('AI OUTPUT: ${widget.activeCase.condition}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 16),
                          const Text('OBSERVATIONS:', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
                          Text(widget.finalNotes.isEmpty ? 'None' : widget.finalNotes, style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    )
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ElevatedButton.icon(
                    onPressed: isPrinting || printSuccess ? null : generateAndPrintPDF,
                    icon: printSuccess 
                        ? const Icon(Icons.check, size: 14, color: Colors.greenAccent) 
                        : const Icon(Icons.print, size: 14, color: Color(0xFFFCA311)),
                    label: Text(printSuccess ? 'Report Exported' : 'Generate & Save PDF Report', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF14213D), foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 45)),
                  ),
                  const Divider(height: 24),
                  TextButton.icon(
                    onPressed: clearSessionAndReturn,
                    icon: const Icon(Icons.delete_sweep, color: Colors.redAccent, size: 16),
                    label: const Text('Clear Buffer & Return to Dashboard', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
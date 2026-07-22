// File: lib/screens/report_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'dart:io';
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

  // --- REAL PDF GENERATION LOGIC (HIGH-CONTRAST ENTERPRISE DESIGN) ---
  Future<void> generateAndPrintPDF() async {
    setState(() => isPrinting = true);
    
    final pdf = pw.Document();
    final displayNotes = widget.finalNotes.trim().isEmpty 
        ? 'No specific clinical annotations logged for this patient profile session.' 
        : widget.finalNotes.trim();

    // Brand Palette matching Kisapmata UI
    final primaryColor = PdfColor.fromHex('#14213D'); // Dark Navy
    final accentColor = PdfColor.fromHex('#FCA311');  // Amber
    final surfaceColor = PdfColor.fromHex('#F8FAFC'); // Light Gray
    final textColor = PdfColor.fromHex('#334155');    // Slate Text

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // 1. HEADER BANNER (High Contrast)
              pw.Container(
                padding: const pw.EdgeInsets.all(20),
                decoration: pw.BoxDecoration(
                  color: primaryColor,
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('KISAPMATA', style: pw.TextStyle(color: PdfColors.white, fontSize: 28, fontWeight: pw.FontWeight.bold)),
                        pw.SizedBox(height: 4),
                        pw.Text('OCULAR TRIAGE REPORT', style: pw.TextStyle(color: accentColor, fontSize: 12, letterSpacing: 1.5)),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text('CASE ID', style: pw.TextStyle(color: PdfColors.grey400, fontSize: 8, letterSpacing: 1)),
                        pw.Text('KDF-${widget.activeCase.id}', style: pw.TextStyle(color: PdfColors.white, fontSize: 16, fontWeight: pw.FontWeight.bold)),
                        pw.SizedBox(height: 8),
                        pw.Text('DATE', style: pw.TextStyle(color: PdfColors.grey400, fontSize: 8, letterSpacing: 1)),
                        pw.Text(DateTime.now().toString().substring(0, 10), style: pw.TextStyle(color: PdfColors.white, fontSize: 10)),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 30),

              // 2. AI CLASSIFIER OUTPUT (Structured Table)
              pw.Text('AI DIAGNOSTIC OUTPUT', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: primaryColor)),
              pw.SizedBox(height: 10),
              pw.Container(
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  children: [
                    _buildPdfRow('Detected Condition', widget.activeCase.condition, isDark: true),
                    _buildPdfRow('Validation Rate', widget.activeCase.probability),
                    _buildPdfRow('Urgency Level', widget.activeCase.urgency),
                  ],
                ),
              ),
              pw.SizedBox(height: 30),

              // 3. CLINICAL OBSERVATIONS & ADVICE
              pw.Text('CLINICAL OBSERVATIONS & ADVICE', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: primaryColor)),
              pw.SizedBox(height: 10),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: surfaceColor,
                  border: pw.Border.all(color: PdfColors.grey200),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Text(displayNotes, style: pw.TextStyle(fontSize: 11, color: textColor, lineSpacing: 1.5)),
              ),
              pw.SizedBox(height: 30),

              // 4. PATIENT HEALTH LITERACY
              pw.Text('PATIENT HEALTH LITERACY', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: primaryColor)),
              pw.SizedBox(height: 10),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: accentColor, width: 1.5),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(widget.activeCase.litTitle, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: primaryColor)),
                    pw.SizedBox(height: 8),
                    pw.Text(widget.activeCase.litText, style: pw.TextStyle(fontSize: 11, color: textColor, lineSpacing: 1.5)),
                  ],
                ),
              ),
              
              pw.Spacer(),

              // 5. FOOTER SIGNATURE & COMPLIANCE STATEMENT
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Expanded(
                    child: pw.Text(
                      'Compliance Statement: Prepared strictly as a screening aid and decision-support summary matching Data Privacy Act frameworks (RA 10173). Authorized by clinical personnel.', 
                      style: pw.TextStyle(fontSize: 8, fontStyle: pw.FontStyle.italic, color: PdfColors.grey500, lineSpacing: 1.2),
                    ),
                  ),
                  pw.SizedBox(width: 50),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Container(width: 160, height: 1, color: PdfColors.black),
                      pw.SizedBox(height: 6),
                      pw.Text('Attending Physician Signature', style: pw.TextStyle(fontSize: 9, color: primaryColor)),
                    ],
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Kisapmata_Report_${widget.activeCase.id}.pdf',
    );

    if (mounted) setState(() { isPrinting = false; printSuccess = true; });
  }

  // --- HELPER WIDGET FOR PDF TABLE ROWS ---
  pw.Widget _buildPdfRow(String label, String value, {bool isDark = false}) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: pw.BoxDecoration(
        color: isDark ? PdfColor.fromHex('#F1F5F9') : PdfColors.white,
        border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey200, width: 0.5)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
          pw.Text(value, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#14213D'))),
        ],
      ),
    );
  }

  void clearSessionAndReturn() {
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final displayNotes = widget.finalNotes.trim().isEmpty 
        ? 'No specific clinical annotations logged for this patient\nprofile session.' 
        : widget.finalNotes.trim();

    final now = DateTime.now();
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'June', 'July', 'Aug', 'Sept', 'Oct', 'Nov', 'Dec'];
    final dateString = '${months[now.month - 1]} ${now.year}';

    return Scaffold(
      backgroundColor: const Color(0xFFE2E8F0), 
      body: SafeArea(
        child: Column(
          children: [
            // --- HEADER ---
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: const BoxDecoration(
                color: Color(0xFF14213D),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context), 
                    child: Row(
                      children: const [
                        Icon(Icons.chevron_left, color: Colors.white, size: 20), 
                        Text('Workspace', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white)),
                      ],
                    ),
                  ),
                  const Text('PRINT PREVIEWS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 1.0)),
                ],
              ),
            ),

            // --- MAIN DOCUMENT PREVIEW ---
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white, 
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Document Header
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text('KISAPMATA OCULAR TRIAGE', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF14213D))),
                                  SizedBox(height: 2),
                                  Text('Pampanga KDF Partner Diagnostic Network', style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12), 
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('Date: $dateString', style: const TextStyle(fontSize: 9, fontFamily: 'monospace', color: Color(0xFF64748B))),
                                const SizedBox(height: 2),
                                Text('CASE: ${widget.activeCase.id}', style: const TextStyle(fontSize: 9, fontFamily: 'monospace', color: Color(0xFF64748B))),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Image & AI Output Row
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(border: Border.all(color: const Color(0xFFE2E8F0)), borderRadius: BorderRadius.circular(12)),
                          child: Row(
                            children: [
                              // Image Thumbnail
                              Container(
                                width: 100, height: 60,
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(8)),
                                child: (widget.activeCase.localImagePath != null && widget.activeCase.localImagePath!.isNotEmpty)
                                    ? (kIsWeb 
                                        ? Image.network(widget.activeCase.localImagePath!, fit: BoxFit.cover)
                                        : Image.file(File(widget.activeCase.localImagePath!), fit: BoxFit.cover))
                                    : const Icon(Icons.remove_red_eye, color: Colors.white24),
                              ),
                              const SizedBox(width: 16),
                              // AI Data
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(4)),
                                      child: const Text('AI CLASSIFIER OUTPUT', style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Color(0xFFB45309))),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(widget.activeCase.condition, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Color(0xFF14213D), height: 1.1)),
                                    const SizedBox(height: 4),
                                    RichText(text: TextSpan(style: const TextStyle(fontSize: 9, color: Color(0xFF64748B)), children: [const TextSpan(text: 'Validation Rate: '), TextSpan(text: widget.activeCase.probability, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF14213D)))]))
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Clinical Annotations
                        const Text('CLINICAL OBSERVATIONS & ADVICE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Color(0xFF94A3B8))),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(border: Border.all(color: const Color(0xFFE2E8F0)), borderRadius: BorderRadius.circular(8)),
                          child: Text(displayNotes, style: const TextStyle(fontSize: 11, fontFamily: 'monospace', color: Color(0xFF475569), height: 1.5)),
                        ),
                        
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Divider(color: Color(0xFFE2E8F0), thickness: 1), 
                        ),

                        // Patient Health Literacy
                        Row(
                          children: const [
                            Icon(Icons.school, size: 14, color: Color(0xFFFCA311)),
                            SizedBox(width: 8),
                            Text('PATIENT HEALTH LITERACY SECTION', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Color(0xFF14213D))),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(color: const Color(0xFFF8FAFC), border: Border.all(color: const Color(0xFFE2E8F0)), borderRadius: BorderRadius.circular(8)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(widget.activeCase.litTitle, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF14213D))),
                              const SizedBox(height: 6),
                              Text(widget.activeCase.litText, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), height: 1.5)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Compliance Footer
                        const Text('Compliance Statement: Prepared strictly as a screening aid and decision-support summary matching Data Privacy Act frameworks (RA 10173). Authorized by clinical personnel.', style: TextStyle(fontSize: 8, fontStyle: FontStyle.italic, color: Color(0xFF94A3B8), height: 1.4), textAlign: TextAlign.center),
                      ],
                    ),
                  )
                ],
              ),
            ),

            // --- BOTTOM ACTIONS ---
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ElevatedButton.icon(
                    onPressed: isPrinting || printSuccess ? null : generateAndPrintPDF,
                    icon: printSuccess 
                        ? const Icon(Icons.check, size: 16, color: Colors.greenAccent) 
                        : const Icon(Icons.print, size: 16, color: Color(0xFFFCA311)),
                    label: Text(printSuccess ? 'Report Exported Successfully' : 'Print Awareness Leaflet', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF14213D), 
                      foregroundColor: Colors.white, 
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  if (printSuccess)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: TextButton.icon(
                        onPressed: clearSessionAndReturn,
                        icon: const Icon(Icons.exit_to_app, color: Colors.redAccent, size: 16),
                        label: const Text('Clear Buffer & Return to Dashboard', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                      ),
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
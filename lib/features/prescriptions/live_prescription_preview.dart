import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../core/models/models.dart';

class PrescriptionTemplateCatalog {
  static const List<Map<String, String>> templates = [
    {'id': 'classic', 'nameAr': 'ط·آ§ط¸â€‍ط¸ئ’ط¸â€‍ط·آ§ط·آ³ط¸ظ¹ط¸ئ’ط¸ظ¹ ط·آ§ط¸â€‍ط¸â€¦ط¸â€‍ط¸ئ’ط¸ظ¹ (Classic)', 'accent': '#10B981'},
    {'id': 'nordic_pastel', 'nameAr': 'ط¸â€ ط¸ث†ط·آ±ط·آ¯ط¸ظ¹ط¸ئ’ ط·آ¨ط·آ§ط·آ³ط·ع¾ط¸ظ¹ط¸â€‍ (Nordic Pastel)', 'accent': '#0EA5E9'},
    {'id': 'geometric_frame', 'nameAr': 'ط·آ§ط¸â€‍ط·آ¥ط·آ·ط·آ§ط·آ± ط·آ§ط¸â€‍ط¸â€،ط¸â€ ط·آ¯ط·آ³ط¸ظ¹ (Geometric)', 'accent': '#6366F1'},
    {'id': 'soft_curves', 'nameAr': 'ط·آ§ط¸â€‍ط¸â€¦ط¸â€ ط·آ­ط¸â€ ط¸ظ¹ط·آ§ط·ع¾ ط·آ§ط¸â€‍ط·آ§ط¸â€ ط·آ³ط¸ظ¹ط·آ§ط·آ¨ط¸ظ¹ط·آ© (Soft Curves)', 'accent': '#14B8A6'},
    {'id': 'academic_crest', 'nameAr': 'ط·آ§ط¸â€‍ط·آ´ط·آ¹ط·آ§ط·آ± ط·آ§ط¸â€‍ط·آ£ط¸ئ’ط·آ§ط·آ¯ط¸ظ¹ط¸â€¦ط¸ظ¹ (Academic Crest)', 'accent': '#1D4ED8'},
    {'id': 'modern_wave', 'nameAr': 'ط·آ§ط¸â€‍ط¸â€¦ط¸ث†ط·آ¬ط·آ© ط·آ§ط¸â€‍ط·آ·ط·آ¨ط¸ظ¹ط·آ© (Modern Wave)', 'accent': '#0284C7'},
    {'id': 'tech_hex', 'nameAr': 'ط·آ§ط¸â€‍ط·آ³ط·آ¯ط·آ§ط·آ³ط¸ظ¹ ط·آ§ط¸â€‍ط·ع¾ط¸â€ڑط¸â€ ط¸ظ¹ (Tech Hex)', 'accent': '#0891B2'},
    {'id': 'luxury_gold', 'nameAr': 'ط·آ§ط¸â€‍ط·آ°ط¸â€،ط·آ¨ط¸ظ¹ ط·آ§ط¸â€‍ط¸ظ¾ط·آ§ط·آ®ط·آ± (Luxury Gold)', 'accent': '#B45309'},
    {'id': 'minimal_clean', 'nameAr': 'ط·آ§ط¸â€‍ط·آ¨ط·آ³ط¸ظ¹ط·آ· ط·آ§ط¸â€‍ط¸â€ ط¸â€ڑط¸ظ¹ (Minimal Clean)', 'accent': '#334155'},
    {'id': 'clinical_sidebar', 'nameAr': 'ط·آ§ط¸â€‍ط·آ´ط·آ±ط¸ظ¹ط·آ· ط·آ§ط¸â€‍ط·آ¥ط¸ئ’ط¸â€‍ط¸ظ¹ط¸â€ ط¸ظ¹ط¸ئ’ط¸ظ¹ (Clinical Sidebar)', 'accent': '#059669'},
  ];

  static const List<Map<String, String>> colorPresets = [
    {'name': 'ط·آ²ط¸â€¦ط·آ±ط·آ¯ط¸ظ¹ ط·آ·ط·آ¨ط¸ظ¹', 'hex': '#10B981'},
    {'name': 'ط·آ£ط·آ²ط·آ±ط¸â€ڑ ط·آ§ط·آ³ط·ع¾ط·آ´ط·آ§ط·آ±ط¸ظ¹', 'hex': '#0284C7'},
    {'name': 'ط¸â€ ط¸ظ¹ط¸â€‍ط¸ظ¹ ط·آ£ط¸ئ’ط·آ§ط·آ¯ط¸ظ¹ط¸â€¦ط¸ظ¹', 'hex': '#4F46E5'},
    {'name': 'ط·آ°ط¸â€،ط·آ¨ط¸ظ¹ ط¸ظ¾ط·آ§ط·آ®ط·آ±', 'hex': '#B45309'},
    {'name': 'ط¸ظ¾ط¸ظ¹ط·آ±ط¸ث†ط·آ²ط¸ظ¹ ط¸â€،ط·آ§ط·آ¯ط·آ¦', 'hex': '#0D9488'},
    {'name': 'ط¸ئ’ط·آ­ط¸â€‍ط¸ظ¹ ط·آ±ط·آ³ط¸â€¦ط¸ظ¹', 'hex': '#1E293B'},
  ];
}

/// ط·آ±ط·آ³ط·آ§ط¸â€¦ ط¸ظ¾ط¸ظ¹ط¸ئ’ط·ع¾ط¸ث†ط·آ± ط¸â€¦ط·آ®ط·آµط·آµ ط¸â€‍ط¸â€‍ط¸â€ڑط¸ث†ط·آ§ط¸â€‍ط·آ¨ ط·آ§ط¸â€‍ط·آ¹ط·آ´ط·آ±ط·آ© (ط·آ§ط¸â€‍ط¸â€¦ط¸ث†ط·آ¬ط·آ©ط·إ’ ط·آ§ط¸â€‍ط¸â€¦ط¸â€ ط·آ­ط¸â€ ط¸ظ¹ط·آ§ط·ع¾ط·إ’ ط·آ§ط¸â€‍ط·آ²ط¸ث†ط·آ§ط¸ظ¹ط·آ§ ط·آ§ط¸â€‍ط¸â€،ط¸â€ ط·آ¯ط·آ³ط¸ظ¹ط·آ©ط·إ’ ط·آ§ط¸â€‍ط·آ³ط·آ¯ط·آ§ط·آ³ط¸ظ¹ ط·آ§ط¸â€‍ط·ع¾ط¸â€ڑط¸â€ ط¸ظ¹ط·إ’ ط·آ§ط¸â€‍ط·آ¥ط·آ·ط·آ§ط·آ± ط·آ§ط¸â€‍ط·آ°ط¸â€،ط·آ¨ط¸ظ¹)
class _TemplateDecorationPainter extends CustomPainter {
  final String templateId;
  final Color primary;

  _TemplateDecorationPainter({required this.templateId, required this.primary});

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()
      ..color = primary.withValues(alpha: 0.11)
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = primary.withValues(alpha: 0.45)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    switch (templateId) {
      case 'modern_wave':
        final path = Path()
          ..moveTo(0, 0)
          ..lineTo(size.width, 0)
          ..lineTo(size.width, 62)
          ..quadraticBezierTo(size.width * 0.72, 92, size.width * 0.45, 62)
          ..quadraticBezierTo(size.width * 0.2, 34, 0, 74)
          ..close();
        canvas.drawPath(path, fillPaint);
        break;
      case 'soft_curves':
        canvas.drawCircle(Offset(size.width - 28, 22), 75, fillPaint);
        canvas.drawCircle(Offset(26, size.height - 24), 55, fillPaint);
        break;
      case 'geometric_frame':
        final r = Rect.fromLTWH(8, 8, size.width - 16, size.height - 16);
        canvas.drawRect(r, strokePaint);
        final corner = Paint()..color = primary..strokeWidth = 4..style = PaintingStyle.stroke;
        canvas.drawLine(const Offset(8, 8), const Offset(36, 8), corner);
        canvas.drawLine(const Offset(8, 8), const Offset(8, 36), corner);
        canvas.drawLine(Offset(size.width - 8, size.height - 8), Offset(size.width - 36, size.height - 8), corner);
        canvas.drawLine(Offset(size.width - 8, size.height - 8), Offset(size.width - 8, size.height - 36), corner);
        break;
      case 'luxury_gold':
        const gold = Color(0xFFB45309);
        final outer = Paint()..color = gold..strokeWidth = 2.5..style = PaintingStyle.stroke;
        final inner = Paint()..color = gold.withValues(alpha: 0.45)..strokeWidth = 1.0..style = PaintingStyle.stroke;
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(6, 6, size.width - 12, size.height - 12), const Radius.circular(14)), outer);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(11, 11, size.width - 22, size.height - 22), const Radius.circular(10)), inner);
        break;
      case 'tech_hex':
        for (int i = 0; i < 4; i++) {
          final cx = size.width - 26 - (i * 26);
          final cy = 22.0 + (i.isOdd ? 14 : 0);
          canvas.drawCircle(Offset(cx, cy), 10, strokePaint);
        }
        break;
      case 'nordic_pastel':
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, size.width, 84), const Radius.circular(18)),
          Paint()..color = primary.withValues(alpha: 0.08),
        );
        break;
      case 'academic_crest':
        canvas.drawLine(const Offset(18, 92), Offset(size.width - 18, 92), Paint()..color = primary..strokeWidth = 3);
        canvas.drawLine(const Offset(18, 96), Offset(size.width - 18, 96), Paint()..color = primary.withValues(alpha: 0.35)..strokeWidth = 1);
        break;
      default:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _TemplateDecorationPainter oldDelegate) =>
      oldDelegate.templateId != templateId || oldDelegate.primary != primary;
}

class LivePrescriptionPreviewCard extends StatelessWidget {
  final ClinicIdentitySettings settings;
  final PatientVitals patient;
  final List<PrescribedItem> items;
  final String generalNotes;

  const LivePrescriptionPreviewCard({
    super.key,
    required this.settings,
    required this.patient,
    required this.items,
    required this.generalNotes,
  });

  Color _parsePrimaryColor() {
    if (settings.templateId == 'luxury_gold') return const Color(0xFFB45309);
    try {
      final hex = settings.primaryColorHex.replaceAll('#', '');
      return Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      return const Color(0xFF10B981);
    }
  }

  /// ط·آ§ط¸â€‍ط·ع¾ط¸â€ڑط·آ§ط·آ· ط·آ§ط¸â€‍ط·آ±ط¸ث†ط·آ´ط·ع¾ط·آ© ط¸ئ’ط·آµط¸ث†ط·آ±ط·آ© PNG ط·آ¹ط·آ§ط¸â€‍ط¸ظ¹ط·آ© ط·آ§ط¸â€‍ط·آ¯ط¸â€ڑط·آ© ط¸â€¦ط·آ·ط·آ§ط·آ¨ط¸â€ڑط·آ© 100% ط¸â€‍ط¸â€‍ط¸â€¦ط·آ¹ط·آ§ط¸ظ¹ط¸â€ ط·آ©
  static Future<Uint8List?> capturePngBytes({
    required BuildContext context,
    required ClinicIdentitySettings settings,
    required PatientVitals patient,
    required List<PrescribedItem> items,
    required String generalNotes,
  }) async {
    final boundaryKey = GlobalKey();
    final overlay = Overlay.of(context, rootOverlay: true);
    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (_) => Positioned(
        left: -10000,
        top: -10000,
        child: Material(
          color: Colors.transparent,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: SizedBox(
              width: 520,
              child: RepaintBoundary(
                key: boundaryKey,
                child: LivePrescriptionPreviewCard(
                  settings: settings,
                  patient: patient,
                  items: items,
                  generalNotes: generalNotes,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);
    try {
      await Future.delayed(const Duration(milliseconds: 90));
      if (WidgetsBinding.instance.hasScheduledFrame) {
        await WidgetsBinding.instance.endOfFrame;
      }
      final renderObj = boundaryKey.currentContext?.findRenderObject();
      if (renderObj is! RenderRepaintBoundary) return null;
      if (renderObj.debugNeedsPaint) {
        await Future.delayed(const Duration(milliseconds: 90));
      }
      final uiImage = await renderObj.toImage(pixelRatio: 2.5);
      try {
        final byteData = await uiImage.toByteData(format: ui.ImageByteFormat.png);
        return byteData?.buffer.asUint8List();
      } finally {
        uiImage.dispose();
      }
    } finally {
      entry.remove();
    }
  }

  static Future<Uint8List> generatePdfBytes({
    required ClinicIdentitySettings settings,
    required PatientVitals patient,
    required List<PrescribedItem> items,
    required String generalNotes,
    BuildContext? context,
    Uint8List? preCapturedPng,
  }) async {
    Uint8List? pngBytes = preCapturedPng;
    if (pngBytes == null && context != null) {
      pngBytes = await capturePngBytes(
        context: context,
        settings: settings,
        patient: patient,
        items: items,
        generalNotes: generalNotes,
      );
    }

    final doc = pw.Document();
    final pageFormat = settings.paperSize == 'A4'
        ? PdfPageFormat.a4
        : settings.paperSize == 'A6'
            ? PdfPageFormat.a6
            : settings.paperSize == 'B5'
                ? const PdfPageFormat(176 * PdfPageFormat.mm, 250 * PdfPageFormat.mm)
                : PdfPageFormat.a5;

    if (pngBytes != null && pngBytes.isNotEmpty) {
      final pwImage = pw.MemoryImage(pngBytes);
      doc.addPage(
        pw.Page(
          pageFormat: pageFormat,
          margin: const pw.EdgeInsets.all(14),
          build: (_) => pw.Center(
            child: pw.Image(pwImage, fit: pw.BoxFit.contain),
          ),
        ),
      );
      return doc.save();
    }

    final accent = settings.templateId == 'luxury_gold'
        ? PdfColors.amber800
        : PdfColors.teal700;

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(18),
        build: (pw.Context ctx) {
          return pw.Container(
            decoration: settings.templateId == 'geometric_frame' || settings.templateId == 'luxury_gold'
                ? pw.BoxDecoration(
                    border: pw.Border.all(color: accent, width: 1.8),
                    borderRadius: pw.BorderRadius.circular(8),
                  )
                : null,
            padding: const pw.EdgeInsets.all(10),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (settings.showHeader) ...[
                  pw.Container(
                    padding: const pw.EdgeInsets.all(8),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey100,
                      border: pw.Border(left: pw.BorderSide(color: accent, width: 3.5)),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(settings.clinicNameEn, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: accent)),
                            pw.Text('Tel: ${settings.phone}  |  Template: ${settings.templateId}', style: const pw.TextStyle(fontSize: 8.5)),
                          ],
                        ),
                        pw.Text('PenRX+ Rx', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: accent)),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 8),
                ],
                pw.Text(
                  'Patient: ${patient.name.isEmpty ? "Clinic Patient" : patient.name} | Date: ${DateTime.now().toString().substring(0, 10)}',
                  style: const pw.TextStyle(fontSize: 9),
                ),
                pw.Divider(color: accent),
                pw.Expanded(
                  child: pw.ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (c, idx) {
                      final it = items[idx];
                      return pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(vertical: 4),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              '${idx + 1}. ${it.tradeName} (${it.form}) أ¢â‚¬â€‌ ${it.quantity}',
                              style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
                            ),
                            pw.Text(
                              '    Sig: ${it.dosage} | ${it.frequency} | ${it.timing} | ${it.duration}',
                              style: const pw.TextStyle(fontSize: 9.5),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                if (settings.showFooter) ...[
                  pw.Divider(color: PdfColors.grey400),
                  pw.Text('${settings.address} | Tel: ${settings.phone}', style: const pw.TextStyle(fontSize: 8.5)),
                ],
              ],
            ),
          );
        },
      ),
    );
    return doc.save();
  }

  static Future<void> printPrescription({
    required ClinicIdentitySettings settings,
    required PatientVitals patient,
    required List<PrescribedItem> items,
    required String generalNotes,
    BuildContext? context,
  }) async {
    final bytes = await generatePdfBytes(
      settings: settings,
      patient: patient,
      items: items,
      generalNotes: generalNotes,
      context: context,
    );
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }

  @override
  Widget build(BuildContext context) {
    final primary = _parsePrimaryColor();
    final isSidebar = settings.templateId == 'clinical_sidebar';

    final bodyContent = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (settings.showHeader) _buildHeaderByTemplate(primary),
        const SizedBox(height: 10),

        // ط·آ´ط·آ±ط¸ظ¹ط·آ· ط·آ¨ط¸ظ¹ط·آ§ط¸â€ ط·آ§ط·ع¾ ط·آ§ط¸â€‍ط¸â€¦ط·آ±ط¸ظ¹ط·آ¶ ط¸ث†ط·آ§ط¸â€‍ط¸â€ڑط¸ظ¹ط·آ§ط·آ³ط·آ§ط·ع¾ ط·آ§ط¸â€‍ط·آ­ط¸ظ¹ط¸ث†ط¸ظ¹ط·آ©
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: primary.withValues(alpha: 0.25)),
          ),
          child: Wrap(
            spacing: 14,
            runSpacing: 5,
            children: [
              Text('ط·آ§ط¸â€‍ط¸â€¦ط·آ±ط¸ظ¹ط·آ¶: ${patient.name.isEmpty ? "أ¢â‚¬â€‌" : patient.name}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
              if (patient.age.isNotEmpty) Text('ط·آ§ط¸â€‍ط·آ³ط¸â€ : ${patient.age}', style: const TextStyle(fontSize: 11.5)),
              if (patient.bloodType.isNotEmpty) Text('ط·آ§ط¸â€‍ط¸ظ¾ط·آµط¸ظ¹ط¸â€‍ط·آ©: ${patient.bloodType}', style: TextStyle(fontSize: 11.5, color: primary, fontWeight: FontWeight.w800)),
              if (patient.bloodPressure.isNotEmpty) Text('ط·آ§ط¸â€‍ط·آ¶ط·ط›ط·آ·: ${patient.bloodPressure}', style: const TextStyle(fontSize: 11.5)),
              if (patient.bloodSugarMgDl.isNotEmpty) Text('ط·آ§ط¸â€‍ط·آ³ط¸ئ’ط·آ±: ${patient.bloodSugarMgDl}', style: const TextStyle(fontSize: 11.5)),
              if (patient.bmi != null) Text('BMI: ${patient.bmi}', style: TextStyle(fontSize: 11.5, color: primary, fontWeight: FontWeight.w700)),
              if (patient.diagnosis.isNotEmpty) Text('ط·آ§ط¸â€‍ط·ع¾ط·آ´ط·آ®ط¸ظ¹ط·آµ: ${patient.diagnosis}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        const SizedBox(height: 12),

        Row(
          children: [
            Text('R/', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: primary, fontStyle: FontStyle.italic)),
            const SizedBox(width: 8),
            Expanded(child: Divider(color: primary.withValues(alpha: 0.35), thickness: 1.2)),
            Text(DateTime.now().toString().substring(0, 10), style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
          ],
        ),
        const SizedBox(height: 8),

        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(
              child: Text(
                'ط¸â€‍ط¸â€¦ ط·ع¾ط·ع¾ط¸â€¦ ط·آ¥ط·آ¶ط·آ§ط¸ظ¾ط·آ© ط·آ£ط·آ¯ط¸ث†ط¸ظ¹ط·آ© ط·آ¨ط·آ¹ط·آ¯',
                style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12.5),
              ),
            ),
          )
        else
          ...items.asMap().entries.map((entry) {
            final idx = entry.key + 1;
            final it = entry.value;
            return Container(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: settings.templateId == 'minimal_clean' ? Colors.transparent : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border(
                  right: BorderSide(color: primary, width: 3),
                  bottom: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '$idx. ${it.tradeName} (${it.form})',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                        ),
                      ),
                      Text(it.quantity, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5, color: primary)),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'أ¢â‚¬آ¢ ${it.dosage} أ¢â‚¬â€‌ ${it.frequency} أ¢â‚¬â€‌ ${it.timing} أ¢â‚¬â€‌ ${it.duration}',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF334155), fontWeight: FontWeight.w600),
                  ),
                  if (it.notes.isNotEmpty)
                    Text('ط¸â€¦ط¸â€‍ط·آ§ط·آ­ط·آ¸ط·آ©: ${it.notes}', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                ],
              ),
            );
          }),

        if (generalNotes.isNotEmpty) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Text('ط·ع¾ط·آ¹ط¸â€‍ط¸ظ¹ط¸â€¦ط·آ§ط·ع¾ ط·آ§ط¸â€‍ط·آ·ط·آ¨ط¸ظ¹ط·آ¨: $generalNotes', style: const TextStyle(fontSize: 11.5, color: Color(0xFF92400E), fontWeight: FontWeight.w600)),
          ),
        ],

        if (settings.showFooter) ...[
          const SizedBox(height: 14),
          Divider(color: primary.withValues(alpha: 0.3)),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ظ‹ع؛â€œع† ${settings.address}  |  ظ‹ع؛â€œâ€چ ${settings.phone}', style: const TextStyle(fontSize: 10.5, color: Color(0xFF334155))),
                    Text('ظ‹ع؛â€¢â€™ ${settings.workingHours}', style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                    if (settings.footerNotes.isNotEmpty)
                      Text(settings.footerNotes, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: primary)),
                  ],
                ),
              ),
              if (settings.showQrCode)
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    border: Border.all(color: primary, width: 1.4),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.qr_code_2_rounded, color: primary, size: 34),
                ),
            ],
          ),
        ],
      ],
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: primary.withValues(alpha: 0.55), width: 1.8),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.22), blurRadius: 18, offset: const Offset(0, 8)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: CustomPaint(
          painter: _TemplateDecorationPainter(templateId: settings.templateId, primary: primary),
          child: Stack(
            children: [
              if (settings.showWatermark)
                Positioned.fill(
                  child: Center(
                    child: Transform.rotate(
                      angle: -0.35,
                      child: Text(
                        settings.clinicNameEn.toUpperCase(),
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          color: primary.withValues(alpha: 0.05),
                          letterSpacing: 3,
                        ),
                      ),
                    ),
                  ),
                ),
              DefaultTextStyle(
                style: const TextStyle(color: Color(0xFF0F172A), fontFamily: 'NotoSansArabic'),
                child: isSidebar
                    ? Stack(
                        children: [
                          Positioned(
                            top: 0,
                            bottom: 0,
                            right: 0,
                            width: 12,
                            child: Container(color: primary),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 24, 16),
                            child: bodyContent,
                          ),
                        ],
                      )
                    : Padding(padding: const EdgeInsets.all(16), child: bodyContent),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderByTemplate(Color primary) {
    final isCentered = settings.templateId == 'academic_crest' || settings.templateId == 'luxury_gold';
    if (isCentered) {
      return Column(
        children: [
          Icon(
            settings.templateId == 'luxury_gold' ? Icons.workspace_premium_rounded : Icons.school_rounded,
            color: primary,
            size: 28,
          ),
          const SizedBox(height: 4),
          Text(settings.clinicNameAr, textAlign: TextAlign.center, style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: primary)),
          Text('${settings.doctorNameAr} أ¢â‚¬â€‌ ${settings.doctorTitleAr}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
          Text('${settings.specialtyAr} أ¢â‚¬آ¢ ط¸â€¦ط¸â€ڑط·آ§ط·آ³ ${settings.paperSize}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: settings.templateId == 'minimal_clean' ? Colors.transparent : primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border(right: BorderSide(color: primary, width: 4)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(settings.clinicNameAr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: primary)),
                Text(settings.doctorNameAr, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                Text('${settings.doctorTitleAr} أ¢â‚¬آ¢ ${settings.specialtyAr}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Color(0xFF475569))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(settings.clinicNameEn, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: primary)),
                Text('ط¸â€¦ط¸â€ڑط·آ§ط·آ³ ${settings.paperSize}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

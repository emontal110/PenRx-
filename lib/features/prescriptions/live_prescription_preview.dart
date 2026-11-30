import 'dart:convert';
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
    {'id': 'classic', 'nameAr': '1. الكلاسيكي الملكي (Classic)', 'accent': '#1E3A5F'},
    {'id': 'ecg_pulse', 'nameAr': '2. النبض الطبي (ECG Pulse)', 'accent': '#0D9488'},
    {'id': 'geometric_frame', 'nameAr': '3. الإطار الهندسي (Geometric)', 'accent': '#4F46E5'},
    {'id': 'soft_curves', 'nameAr': '4. المنحنيات الانسيابية (Soft Curves)', 'accent': '#14B8A6'},
    {'id': 'academic_crest', 'nameAr': '5. الشعار الأكاديمي (Academic Crest)', 'accent': '#1D4ED8'},
    {'id': 'modern_wave', 'nameAr': '6. الموجة الطبية والخط الزمني', 'accent': '#0284C7'},
    {'id': 'tech_hex', 'nameAr': '7. السداسي التقني (Tech Hex)', 'accent': '#0891B2'},
    {'id': 'luxury_gold_vip', 'nameAr': '8. الذهبي الفاخر VIP', 'accent': '#B45309'},
    {'id': 'minimal_clean', 'nameAr': '9. البسيط النقي (Minimal Clean)', 'accent': '#334155'},
    {'id': 'clinical_sidebar', 'nameAr': '10. الشريط الإكلينيكي الجانبي', 'accent': '#059669'},
    {'id': 'luxury_gold', 'nameAr': '11. الذهبي الفاخر (Luxury Gold)', 'accent': '#B45309'},
  ];

  static const List<Map<String, String>> colorPresets = [
    {'name': 'كحلي ملكي', 'hex': '#1E3A5F'},
    {'name': 'زمردي طبي', 'hex': '#10B981'},
    {'name': 'أزرق استشاري', 'hex': '#0284C7'},
    {'name': 'نيلي أكاديمي', 'hex': '#4F46E5'},
    {'name': 'ذهبي فاخر', 'hex': '#B45309'},
    {'name': 'فيروزي هادئ', 'hex': '#0D9488'},
  ];
}

/// رسام خط النبض الطبي لقالب ECG Pulse
class _EcgWavePainter extends CustomPainter {
  final Color color;
  _EcgWavePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final w = size.width;
    final h = size.height;
    final mid = h * 0.5;
    final path = Path()
      ..moveTo(0, mid)
      ..lineTo(w * 0.34, mid)
      ..lineTo(w * 0.37, h * 0.16)
      ..lineTo(w * 0.395, h * 0.86)
      ..lineTo(w * 0.42, h * 0.08)
      ..lineTo(w * 0.445, h * 0.90)
      ..lineTo(w * 0.47, h * 0.38)
      ..lineTo(w * 0.49, mid)
      ..lineTo(w * 0.65, mid)
      ..lineTo(w * 0.67, h * 0.32)
      ..lineTo(w * 0.685, h * 0.68)
      ..lineTo(w * 0.70, mid)
      ..lineTo(w, mid);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant _EcgWavePainter oldDelegate) => oldDelegate.color != color;
}

/// رسام الموجة البيضاء أسفل هيدر قالب المنحنيات الانسيابية
class _SoftCurveBottomPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height)
      ..cubicTo(
        size.width * 0.30,
        0,
        size.width * 0.70,
        size.height,
        size.width,
        size.height * 0.15,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// رسام الزخارف الخارجية للقوالب المميزة
class _TemplateDecorationPainter extends CustomPainter {
  final String templateId;
  final Color primary;

  _TemplateDecorationPainter({required this.templateId, required this.primary});

  @override
  void paint(Canvas canvas, Size size) {
    switch (templateId) {
      case 'luxury_gold':
        final outer = Paint()..color = primary..strokeWidth = 2.4..style = PaintingStyle.stroke;
        final inner = Paint()..color = primary.withValues(alpha: 0.45)..strokeWidth = 1.0..style = PaintingStyle.stroke;
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(6, 6, size.width - 12, size.height - 12), const Radius.circular(14)), outer);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(11, 11, size.width - 22, size.height - 22), const Radius.circular(10)), inner);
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

  String get _resolvedTemplateId =>
      settings.templateId == 'nordic_pastel' ? 'ecg_pulse' : settings.templateId;

  Color _parsePrimaryColor() {
    try {
      final hex = settings.primaryColorHex.replaceAll('#', '');
      return Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      return const Color(0xFF1E3A5F);
    }
  }

  /// التقاط الروشتة كصورة PNG عالية الدقة مطابقة 100% للمعاينة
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
                              '${idx + 1}. ${it.tradeName} (${it.form}) — ${it.quantity}',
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

  ({double maxWidth, double aspectRatio, double scale, double pad, double logoSize}) _paperSpec() {
    switch (settings.paperSize) {
      case 'A4':
        return (maxWidth: 540, aspectRatio: 0.707, scale: 1.0, pad: 16, logoSize: 64);
      case 'B5':
        return (maxWidth: 465, aspectRatio: 0.704, scale: 0.94, pad: 14, logoSize: 60);
      case 'A6':
        return (maxWidth: 325, aspectRatio: 0.709, scale: 0.83, pad: 10, logoSize: 50);
      case 'A5':
      default:
        return (maxWidth: 405, aspectRatio: 0.705, scale: 0.90, pad: 12, logoSize: 56);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = _parsePrimaryColor();
    final tpl = _resolvedTemplateId;
    final dateStr = DateTime.now().toString().substring(0, 10);
    final spec = _paperSpec();
    final s = spec.scale;

    final topSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (settings.showHeader && tpl != 'clinical_sidebar')
          _buildHeaderByTemplate(tpl, primary, dateStr, spec.logoSize, s),
        if (tpl == 'ecg_pulse') ...[
          SizedBox(height: 4 * s),
          SizedBox(
            height: 22 * s,
            width: double.infinity,
            child: CustomPaint(painter: _EcgWavePainter(color: primary)),
          ),
        ],
        SizedBox(height: 8 * s),
        _buildVitalsByTemplate(tpl, primary, dateStr, s),
        SizedBox(height: 10 * s),
        if (tpl != 'ecg_pulse' && tpl != 'soft_curves') ...[
          Row(
            children: [
              Text(
                tpl == 'minimal_clean' ? 'Rx' : 'R/',
                style: TextStyle(
                  fontSize: (tpl == 'minimal_clean' ? 20 : 24) * s,
                  fontWeight: FontWeight.w900,
                  color: primary,
                  fontStyle: tpl == 'minimal_clean' ? FontStyle.normal : FontStyle.italic,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: Divider(color: primary.withValues(alpha: 0.35), thickness: 1.2)),
              Text(dateStr, style: TextStyle(fontSize: 10 * s, color: const Color(0xFF64748B))),
            ],
          ),
          SizedBox(height: 6 * s),
        ],
        _buildMedicationsByTemplate(tpl, primary),
        if (generalNotes.isNotEmpty) ...[
          SizedBox(height: 6 * s),
          Container(
            padding: EdgeInsets.all(8 * s),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Text(
              'تعليمات الطبيب: $generalNotes',
              style: TextStyle(fontSize: 11 * s, color: const Color(0xFF92400E), fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ],
    );

    final mainContent = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        topSection,
        if (settings.showFooter && tpl != 'clinical_sidebar')
          _buildFooterByTemplate(tpl, primary),
      ],
    );

    Widget buildOuterBody(double minPaperHeight) {
      if (tpl == 'clinical_sidebar') {
        return ConstrainedBox(
          constraints: BoxConstraints(minHeight: minPaperHeight),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildClinicalSidebar(primary, spec.logoSize, s),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.all(spec.pad),
                    child: mainContent,
                  ),
                ),
              ],
            ),
          ),
        );
      }
      if (tpl == 'soft_curves' || tpl == 'tech_hex' || tpl == 'modern_wave') {
        return ConstrainedBox(
          constraints: BoxConstraints(minHeight: minPaperHeight),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (settings.showHeader)
                    _buildEdgeToEdgeHeader(tpl, primary, dateStr, spec.logoSize, s),
                  Padding(
                    padding: EdgeInsets.all(spec.pad),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildVitalsByTemplate(tpl, primary, dateStr, s),
                        SizedBox(height: 10 * s),
                        _buildMedicationsByTemplate(tpl, primary),
                        if (generalNotes.isNotEmpty) ...[
                          SizedBox(height: 6 * s),
                          Container(
                            padding: EdgeInsets.all(8 * s),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFFDE68A)),
                            ),
                            child: Text(
                              'تعليمات الطبيب: $generalNotes',
                              style: TextStyle(fontSize: 11 * s, color: const Color(0xFF92400E), fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              if (settings.showFooter)
                Padding(
                  padding: EdgeInsets.fromLTRB(spec.pad, 0, spec.pad, spec.pad),
                  child: _buildFooterByTemplate(tpl, primary),
                ),
            ],
          ),
        );
      }
      if (tpl == 'luxury_gold_vip') {
        return ConstrainedBox(
          constraints: BoxConstraints(minHeight: minPaperHeight - 12),
          child: Container(
            margin: const EdgeInsets.all(6),
            padding: EdgeInsets.all(spec.pad * 0.85),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF1E3A5F), width: 1.4),
            ),
            child: mainContent,
          ),
        );
      }
      if (tpl == 'geometric_frame') {
        return ConstrainedBox(
          constraints: BoxConstraints(minHeight: minPaperHeight - 12),
          child: Container(
            margin: const EdgeInsets.all(6),
            padding: EdgeInsets.all(spec.pad * 0.85),
            decoration: BoxDecoration(
              border: Border.all(color: primary.withValues(alpha: 0.45), width: 1.2),
            ),
            child: mainContent,
          ),
        );
      }
      return ConstrainedBox(
        constraints: BoxConstraints(minHeight: minPaperHeight),
        child: Padding(padding: EdgeInsets.all(spec.pad), child: mainContent),
      );
    }

    final BoxDecoration paperDecoration;
    if (tpl == 'luxury_gold_vip') {
      paperDecoration = BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD4AF37), width: 2.2),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.16), blurRadius: 16, offset: const Offset(0, 6))],
      );
    } else if (tpl == 'geometric_frame') {
      paperDecoration = BoxDecoration(
        color: Colors.white,
        border: Border.all(color: primary, width: 2.2),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.16), blurRadius: 16, offset: const Offset(0, 6))],
      );
    } else {
      paperDecoration = BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(tpl == 'minimal_clean' ? 10 : 18),
        border: Border.all(
          color: tpl == 'minimal_clean' ? const Color(0xFFE2E8F0) : primary.withValues(alpha: 0.45),
          width: tpl == 'minimal_clean' ? 1.2 : 1.6,
        ),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 16, offset: const Offset(0, 6))],
      );
    }

    return Center(
      child: LayoutBuilder(
        builder: (ctx, constraints) {
          final availW = constraints.maxWidth.isFinite ? constraints.maxWidth : spec.maxWidth;
          final targetW = availW < spec.maxWidth ? availW : spec.maxWidth;
          final minPaperHeight = (targetW / spec.aspectRatio).clamp(320.0, 680.0);
          return AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: targetW,
            decoration: paperDecoration,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(tpl == 'geometric_frame' ? 0 : 16),
              child: CustomPaint(
                painter: _TemplateDecorationPainter(templateId: tpl, primary: primary),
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
                                fontSize: 30 * s,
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
                      child: buildOuterBody(minPaperHeight),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildVitalsByTemplate(String tpl, Color primary, String dateStr, double s) {
    final name = patient.name.isEmpty ? '—' : patient.name;
    if (tpl == 'geometric_frame') {
      return Container(
        decoration: BoxDecoration(border: Border.all(color: const Color(0xFFCBD5E1))),
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: const BoxDecoration(border: Border(left: BorderSide(color: Color(0xFFCBD5E1)))),
                child: Text('الاسم: $name', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
              ),
            ),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: const BoxDecoration(border: Border(left: BorderSide(color: Color(0xFFCBD5E1)))),
                child: Text('السن: ${patient.age.isEmpty ? "—" : patient.age}', style: const TextStyle(fontSize: 11)),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Text('الضغط: ${patient.bloodPressure.isEmpty ? "—" : patient.bloodPressure}', style: TextStyle(fontSize: 11, color: primary, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      );
    }

    if (tpl == 'tech_hex') {
      Widget cell(String label, String val, {Color? accent}) => Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  Text(label, style: const TextStyle(fontSize: 9.5, color: Color(0xFF64748B))),
                  Text(val, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: accent ?? const Color(0xFF0F172A))),
                ],
              ),
            ),
          );
      return Row(
        children: [
          cell('المريض', name),
          const SizedBox(width: 6),
          cell('السن', patient.age.isEmpty ? '—' : patient.age),
          const SizedBox(width: 6),
          cell('الوزن', patient.weightKg.isEmpty ? '—' : '${patient.weightKg} kg'),
          const SizedBox(width: 6),
          cell('الضغط', patient.bloodPressure.isEmpty ? '—' : patient.bloodPressure, accent: primary),
        ],
      );
    }

    if (tpl == 'minimal_clean' || tpl == 'academic_crest') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        child: Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [
            Text('المريض: $name', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5)),
            if (patient.age.isNotEmpty) Text('السن: ${patient.age}', style: const TextStyle(fontSize: 11)),
            if (patient.bloodPressure.isNotEmpty) Text('الضغط: ${patient.bloodPressure}', style: TextStyle(fontSize: 11, color: primary, fontWeight: FontWeight.w700)),
            if (patient.diagnosis.isNotEmpty) Text('التشخيص: ${patient.diagnosis}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
          ],
        ),
      );
    }

    final Color bgColor;
    final Color borderColor;
    final double radius;
    if (tpl == 'luxury_gold_vip') {
      bgColor = const Color(0xFFFCF6E3);
      borderColor = const Color(0xFFD4AF37).withValues(alpha: 0.45);
      radius = 10;
    } else if (tpl == 'ecg_pulse') {
      bgColor = primary.withValues(alpha: 0.06);
      borderColor = primary.withValues(alpha: 0.25);
      radius = 10;
    } else if (tpl == 'soft_curves') {
      bgColor = const Color(0xFFF8FAFC);
      borderColor = const Color(0xFFE2E8F0);
      radius = 999;
    } else {
      bgColor = const Color(0xFFF8FAFC);
      borderColor = primary.withValues(alpha: 0.25);
      radius = 10;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor),
      ),
      child: Wrap(
        spacing: 14,
        runSpacing: 5,
        children: [
          Text('المريض: $name', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
          if (patient.age.isNotEmpty) Text('السن: ${patient.age}', style: const TextStyle(fontSize: 11.5)),
          if (patient.bloodType.isNotEmpty && patient.bloodType != 'غير محدد')
            Text('الفصيلة: ${patient.bloodType}', style: TextStyle(fontSize: 11.5, color: primary, fontWeight: FontWeight.w800)),
          if (patient.bloodPressure.isNotEmpty) Text('الضغط: ${patient.bloodPressure}', style: TextStyle(fontSize: 11.5, color: primary, fontWeight: FontWeight.w700)),
          if (patient.bloodSugarMgDl.isNotEmpty) Text('السكر: ${patient.bloodSugarMgDl}', style: const TextStyle(fontSize: 11.5)),
          if (patient.bmi != null) Text('BMI: ${patient.bmi}', style: TextStyle(fontSize: 11.5, color: primary, fontWeight: FontWeight.w700)),
          if (patient.diagnosis.isNotEmpty) Text('التشخيص: ${patient.diagnosis}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _buildMedicationsByTemplate(String tpl, Color primary) {
    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: Text('لم تتم إضافة أدوية بعد', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12.5)),
        ),
      );
    }

    return Column(
      children: items.asMap().entries.map((entry) {
        final idx = entry.key + 1;
        final it = entry.value;
        final sig = '${it.dosage} • ${it.frequency} • ${it.timing} • ${it.duration}';

        if (tpl == 'modern_wave') {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: primary, shape: BoxShape.circle),
                      child: Text('$idx', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
                    ),
                    if (idx < items.length)
                      Expanded(child: Container(width: 2, margin: const EdgeInsets.symmetric(vertical: 3), color: primary.withValues(alpha: 0.25))),
                  ],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.only(bottom: 8),
                    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9)))),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: Text(it.tradeName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5))),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(6)),
                              child: Text(it.form, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF475569))),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(sig, style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569), fontWeight: FontWeight.w600)),
                        if (it.notes.isNotEmpty) Text('ملاحظة: ${it.notes}', style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        if (tpl == 'minimal_clean' || tpl == 'academic_crest') {
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0)))),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$idx.', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: primary)),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text(it.tradeName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13))),
                          Text(it.quantity, style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(sig, style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569))),
                      if (it.notes.isNotEmpty) Text('ملاحظة: ${it.notes}', style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        if (tpl == 'ecg_pulse' || tpl == 'soft_curves' || tpl == 'clinical_sidebar') {
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$idx. ${it.tradeName}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                      const SizedBox(height: 2),
                      Text(sig, style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569), fontWeight: FontWeight.w600)),
                      if (it.notes.isNotEmpty) Text('ملاحظة: ${it.notes}', style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: primary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)),
                  child: Text(it.form, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: primary)),
                ),
              ],
            ),
          );
        }

        // Default bordered card (classic, geometric_frame, tech_hex, luxury_gold_vip, luxury_gold)
        return Container(
          margin: const EdgeInsets.only(bottom: 9),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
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
                    child: Text('$idx. ${it.tradeName} (${it.form})', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                  ),
                  Text(it.quantity, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5, color: primary)),
                ],
              ),
              const SizedBox(height: 3),
              Text('• $sig', style: const TextStyle(fontSize: 12, color: Color(0xFF334155), fontWeight: FontWeight.w600)),
              if (it.notes.isNotEmpty) Text('ملاحظة: ${it.notes}', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildFooterByTemplate(String tpl, Color primary) {
    final sigLabel = tpl == 'geometric_frame'
        ? 'ختم العيادة'
        : tpl == 'luxury_gold_vip'
            ? 'التوقيع المعتمد'
            : tpl == 'academic_crest'
                ? 'التوقيع والختم'
                : 'توقيع الطبيب';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        Divider(color: tpl == 'luxury_gold_vip' ? const Color(0xFFD4AF37).withValues(alpha: 0.5) : primary.withValues(alpha: 0.3)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('📍 ${settings.address}  |  📞 ${settings.phone}', style: const TextStyle(fontSize: 10.5, color: Color(0xFF334155))),
                  Text('🕒 ${settings.workingHours}', style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                  if (settings.footerNotes.isNotEmpty)
                    Text(settings.footerNotes, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: primary)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: tpl == 'academic_crest'
                  ? BoxDecoration(border: Border.all(color: primary), borderRadius: BorderRadius.circular(6))
                  : const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFF94A3B8)))),
              child: Text(
                sigLabel,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: tpl == 'academic_crest' ? primary : const Color(0xFF334155),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildClinicalSidebar(Color primary, double logoSize, double s) {
    return Container(
      width: 118 * s + 12,
      padding: EdgeInsets.symmetric(horizontal: 8 * s, vertical: 12 * s),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [primary, const Color(0xFF0F172A)],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                child: _buildClinicLogoWidget(size: logoSize),
              ),
              SizedBox(height: 8 * s),
              Text(settings.clinicNameAr, textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12 * s)),
              const SizedBox(height: 3),
              Text(settings.doctorNameAr, textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 10.5 * s)),
              const SizedBox(height: 2),
              Text(settings.specialtyAr, textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 9 * s)),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Divider(color: Colors.white.withValues(alpha: 0.25)),
              Text('📍 ${settings.address}', style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 9 * s)),
              const SizedBox(height: 2),
              Text('📞 ${settings.phone}', style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 9 * s)),
              const SizedBox(height: 2),
              Text('🕒 ${settings.workingHours}', style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 8.5 * s)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEdgeToEdgeHeader(String tpl, Color primary, String dateStr, double logoSize, double s) {
    if (tpl == 'soft_curves') {
      return Stack(
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(14 * s, 9 * s, 14 * s, 19 * s),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [primary, const Color(0xFF0F172A)]),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(settings.clinicNameAr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white, fontSize: 14.5 * s, fontWeight: FontWeight.w900)),
                      Text('${settings.doctorNameAr} • ${settings.doctorTitleAr}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 11 * s, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: _buildClinicLogoWidget(size: logoSize),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 14,
            child: CustomPaint(painter: _SoftCurveBottomPainter()),
          ),
        ],
      );
    }

    if (tpl == 'tech_hex') {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 8 * s),
        color: const Color(0xFF0F172A),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                    child: _buildClinicLogoWidget(size: logoSize),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(settings.clinicNameAr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: primary, fontSize: 14 * s, fontWeight: FontWeight.w900)),
                        Text('${settings.doctorNameAr} — ${settings.specialtyAr}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: const Color(0xFFCBD5E1), fontSize: 10.5 * s)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(border: Border.all(color: primary), borderRadius: BorderRadius.circular(6)),
              child: Text('#PRX • $dateStr', style: TextStyle(color: primary, fontSize: 9.5 * s, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );
    }

    // modern_wave
    return Column(
      children: [
        Container(
          height: 6,
          decoration: BoxDecoration(gradient: LinearGradient(colors: [primary, const Color(0xFF06B6D4)])),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(14 * s, 8 * s, 14 * s, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    _buildClinicLogoWidget(size: logoSize),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(settings.doctorNameAr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: primary, fontSize: 14.5 * s, fontWeight: FontWeight.w900)),
                          Text(settings.clinicNameAr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: const Color(0xFF64748B), fontSize: 11 * s, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Text('Rx', style: TextStyle(fontSize: 24 * s, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, color: primary.withValues(alpha: 0.25))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildClinicLogoWidget({double size = 46}) {
    final b64 = settings.logoBase64;
    if (b64 != null && b64.isNotEmpty) {
      try {
        final bytes = base64Decode(b64);
        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.memory(bytes, width: size, height: size, fit: BoxFit.contain),
        );
      } catch (_) {}
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.asset(
        'assets/images/default-rx-logo.jpg',
        width: size,
        height: size,
        fit: BoxFit.contain,
      ),
    );
  }

  Widget _buildHeaderByTemplate(String tpl, Color primary, String dateStr, double logoSize, double s) {
    if (tpl == 'luxury_gold_vip') {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 7 * s),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF1E3A5F), Color(0xFF132843)]),
          borderRadius: BorderRadius.circular(10),
          border: const Border(bottom: BorderSide(color: Color(0xFFD4AF37), width: 2.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                    child: _buildClinicLogoWidget(size: logoSize),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(settings.clinicNameAr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5 * s, fontWeight: FontWeight.w900, color: const Color(0xFFFDE68A))),
                        Text('${settings.doctorNameAr} — ${settings.doctorTitleAr}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11 * s, color: const Color(0xFFE2E8F0))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(border: Border.all(color: const Color(0xFFD4AF37)), borderRadius: BorderRadius.circular(6)),
              child: Text('VIP', style: TextStyle(fontSize: 10 * s, fontWeight: FontWeight.w900, color: const Color(0xFFFDE68A))),
            ),
          ],
        ),
      );
    }

    if (tpl == 'academic_crest' || tpl == 'luxury_gold') {
      return Container(
        padding: EdgeInsets.only(bottom: 6 * s),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: primary, width: 2))),
        child: Row(
          children: [
            _buildClinicLogoWidget(size: logoSize + 4),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(settings.clinicNameAr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15 * s, fontWeight: FontWeight.w900, color: primary)),
                  Text('${settings.doctorNameAr} — ${settings.doctorTitleAr}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5 * s, fontWeight: FontWeight.w700)),
                  Text('${settings.specialtyAr} • مقاس ${settings.paperSize}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9.5 * s, color: const Color(0xFF64748B))),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (tpl == 'minimal_clean') {
      return Container(
        padding: EdgeInsets.only(bottom: 6 * s),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFCBD5E1)))),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(settings.doctorNameAr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15 * s, fontWeight: FontWeight.w900)),
                  Text('${settings.doctorTitleAr} • ${settings.clinicNameAr}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11 * s, color: const Color(0xFF64748B))),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _buildClinicLogoWidget(size: logoSize),
          ],
        ),
      );
    }

    if (tpl == 'geometric_frame') {
      return Container(
        padding: EdgeInsets.only(bottom: 6 * s),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: primary, width: 2))),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  _buildClinicLogoWidget(size: logoSize),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(settings.doctorNameAr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5 * s, fontWeight: FontWeight.w900, color: primary)),
                        Text('${settings.doctorTitleAr} • ${settings.specialtyAr}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5 * s, color: const Color(0xFF475569))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(border: Border.all(color: primary.withValues(alpha: 0.45))),
              child: Text('RX-${DateTime.now().year}', style: TextStyle(fontSize: 10 * s, fontWeight: FontWeight.w800, color: primary)),
            ),
          ],
        ),
      );
    }

    if (tpl == 'ecg_pulse') {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                _buildClinicLogoWidget(size: logoSize),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(settings.clinicNameAr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5 * s, fontWeight: FontWeight.w900, color: primary)),
                      Text('${settings.doctorNameAr} — ${settings.doctorTitleAr}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5 * s, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(dateStr, style: TextStyle(fontSize: 10 * s, fontWeight: FontWeight.w800, color: primary)),
        ],
      );
    }

    // classic
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 7 * s),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border(right: BorderSide(color: primary, width: 4)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _buildClinicLogoWidget(size: logoSize),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(settings.clinicNameAr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5 * s, fontWeight: FontWeight.w900, color: primary)),
                Text(settings.doctorNameAr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5 * s, fontWeight: FontWeight.w800)),
                Text('${settings.doctorTitleAr} • ${settings.specialtyAr}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5 * s, color: const Color(0xFF475569))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(settings.clinicNameEn, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end, style: TextStyle(fontSize: 10.5 * s, fontWeight: FontWeight.w800, color: primary)),
                Text(dateStr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9.5 * s, color: const Color(0xFF64748B))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../features/prescriptions/live_prescription_preview.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

enum RxShareFormat { image, pdf }

/// خدمة إرسال الروشتات عبر واتساب الأصلي (سطح المكتب Windows + أندرويد APK + iOS)
class WhatsAppShareService {
  static const MethodChannel _shareChannel =
      MethodChannel('com.penrxplus.app/share');

  static String normalizeEgyptianPhone(String rawPhone) {
    final digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('20') && digits.length >= 12) return digits;
    if (digits.startsWith('01') && digits.length == 11) return '2$digits';
    if (digits.length == 10 && digits.startsWith('1')) return '20$digits';
    return digits;
  }

  /// نص المرفق يحتوي فقط على بيانات العيادة والطبيب دون تفاصيل الأدوية والروشتة
  static String buildClinicOnlyCaption(ClinicIdentitySettings clinic) {
    final lines = <String>[];
    if (clinic.clinicNameAr.trim().isNotEmpty) {
      lines.add('🏥 *${clinic.clinicNameAr.trim()}*');
    }
    if (clinic.doctorNameAr.trim().isNotEmpty) {
      final title = clinic.doctorTitleAr.trim();
      lines.add(title.isNotEmpty
          ? '👨‍⚕️ *${clinic.doctorNameAr.trim()}* — $title'
          : '👨‍⚕️ *${clinic.doctorNameAr.trim()}*');
    }
    if (clinic.phone.trim().isNotEmpty) {
      lines.add('📞 ${clinic.phone.trim()}');
    }
    if (lines.isEmpty) {
      return 'روشتة طبية — PenRX+';
    }
    return lines.join('\n');
  }

  /// التحقق من رقم هاتف المريض، ثم عرض اختيار (صورة أو PDF)، ثم الإرسال المباشر لرقم المريض
  static Future<void> promptAndSharePrescription({
    required BuildContext context,
    required SavedPrescription rx,
    required ClinicIdentitySettings clinic,
  }) async {
    final phoneJid = normalizeEgyptianPhone(rx.patient.phone);
    if (phoneJid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'يرجى إدخال رقم هاتف المريض أولاً لإرسال الروشتة عبر واتساب'),
          backgroundColor: AppColors.dangerRose,
        ),
      );
      return;
    }

    final palette = AppPalette.of(context);
    final chosen = await showModalBottomSheet<RxShareFormat>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'إرسال الروشتة عبر واتساب',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: palette.textPrimary),
                    ),
                  ),
                  IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded)),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(ctx, RxShareFormat.image),
                      icon: const Icon(Icons.image_outlined, size: 20),
                      label: const Text('تصدير صورة'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.pop(ctx, RxShareFormat.pdf),
                      icon: const Icon(Icons.picture_as_pdf_rounded, size: 20),
                      label: const Text('تصدير ملف PDF'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (chosen == null || !context.mounted) return;

    final pngBytes = await LivePrescriptionPreviewCard.capturePngBytes(
      context: context,
      settings: clinic,
      patient: rx.patient,
      items: rx.items,
      generalNotes: rx.generalNotes,
    );

    if (pngBytes == null || pngBytes.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('تعذر تجهيز صورة الروشتة، يرجى المحاولة مرة أخرى')),
        );
      }
      return;
    }

    Uint8List attachmentBytes = pngBytes;
    String fileName = 'PenRX_${rx.id}.png';
    String mimeType = 'image/png';

    if (chosen == RxShareFormat.pdf) {
      attachmentBytes = await LivePrescriptionPreviewCard.generatePdfBytes(
        settings: clinic,
        patient: rx.patient,
        items: rx.items,
        generalNotes: rx.generalNotes,
        preCapturedPng: pngBytes,
      );
      fileName = 'PenRX_${rx.id}.pdf';
      mimeType = 'application/pdf';
    }

    await sharePrescriptionViaWhatsApp(
      rx: rx,
      clinic: clinic,
      attachmentBytes: attachmentBytes,
      fileName: fileName,
      mimeType: mimeType,
    );
  }

  static Future<void> sharePrescriptionViaWhatsApp({
    required SavedPrescription rx,
    required ClinicIdentitySettings clinic,
    Uint8List? attachmentBytes,
    String fileName = 'PenRX-Prescription.pdf',
    String mimeType = 'application/pdf',
  }) async {
    final phoneJid = normalizeEgyptianPhone(rx.patient.phone);
    if (phoneJid.isEmpty) return;

    final caption = buildClinicOnlyCaption(clinic);

    if (!kIsWeb && attachmentBytes != null && attachmentBytes.isNotEmpty) {
      final tempDir = await getTemporaryDirectory();
      final shareDir =
          Directory('${tempDir.path}${Platform.pathSeparator}shared_rx');
      if (!await shareDir.exists()) {
        await shareDir.create(recursive: true);
      }
      final file = File('${shareDir.path}${Platform.pathSeparator}$fileName');
      await file.writeAsBytes(attachmentBytes, flush: true);

      if (Platform.isAndroid) {
        try {
          await _shareChannel.invokeMethod('shareFileToWhatsApp', {
            'path': file.path,
            'phoneJid': phoneJid,
            'caption': caption,
            'mimeType': mimeType,
          });
          return;
        } catch (_) {}
      }

      if (Platform.isWindows) {
        final nativeUri = Uri.parse(
          'whatsapp://send?phone=$phoneJid&text=${Uri.encodeComponent(caption)}',
        );
        if (await canLaunchUrl(nativeUri)) {
          await launchUrl(nativeUri);
        }
      }

      await Share.shareXFiles(
        [XFile(file.path)],
        text: caption,
        subject:
            clinic.clinicNameAr.isNotEmpty ? clinic.clinicNameAr : 'PenRX+',
      );
      return;
    }

    final targetUri = Uri.parse(
        'whatsapp://send?phone=$phoneJid&text=${Uri.encodeComponent(caption)}');
    if (await canLaunchUrl(targetUri)) {
      await launchUrl(targetUri);
    } else {
      final webFallback = Uri.parse(
          'https://wa.me/$phoneJid?text=${Uri.encodeComponent(caption)}');
      await launchUrl(webFallback, mode: LaunchMode.externalApplication);
    }
  }
}

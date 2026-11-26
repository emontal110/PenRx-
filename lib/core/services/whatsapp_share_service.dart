import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';

/// خدمة إرسال الروشتات عبر واتساب الأصلي (سطح المكتب Windows + أندرويد APK + iOS)
class WhatsAppShareService {
  static String normalizeEgyptianPhone(String rawPhone) {
    final digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('20') && digits.length >= 12) return digits;
    if (digits.startsWith('01') && digits.length == 11) return '2$digits';
    if (digits.length == 10 && digits.startsWith('1')) return '20$digits';
    return digits;
  }

  static String buildPrescriptionCaption(SavedPrescription rx, ClinicIdentitySettings clinic) {
    final buffer = StringBuffer();
    buffer.writeln('🏥 *${clinic.clinicNameAr}*');
    buffer.writeln('👨‍⚕️ *${clinic.doctorNameAr}* — ${clinic.doctorTitleAr}');
    buffer.writeln('━━━━━━━━━━━━━━━━━━');
    buffer.writeln('👤 *المريض:* ${rx.patient.name.isEmpty ? "مريض العيادة" : rx.patient.name}');
    if (rx.patient.diagnosis.isNotEmpty) {
      buffer.writeln('🩺 *التشخيص:* ${rx.patient.diagnosis}');
    }
    buffer.writeln('💊 *الأدوية الموصوفة:*');
    for (int i = 0; i < rx.items.length; i++) {
      final item = rx.items[i];
      buffer.writeln('${i + 1}. *${item.tradeName}* (${item.form})');
      buffer.writeln('   • الجرعة: ${item.dosage} — ${item.frequency} — ${item.timing} (${item.duration})');
      if (item.notes.isNotEmpty) {
        buffer.writeln('   • ملاحظة: ${item.notes}');
      }
    }
    if (rx.generalNotes.isNotEmpty) {
      buffer.writeln('📝 *تعليمات الطبيب:* ${rx.generalNotes}');
    }
    buffer.writeln('━━━━━━━━━━━━━━━━━━');
    buffer.writeln('📞 للاستفسار: ${clinic.phone}');
    return buffer.toString();
  }

  static Future<void> sharePrescriptionViaWhatsApp({
    required SavedPrescription rx,
    required ClinicIdentitySettings clinic,
    Uint8List? attachmentBytes,
    String fileName = 'PenRX-Prescription.pdf',
  }) async {
    final phoneJid = normalizeEgyptianPhone(rx.patient.phone);
    final caption = buildPrescriptionCaption(rx, clinic);

    // 1. إذا توفرت صورة أو PDF للروشتة على الهاتف أو الكمبيوتر
    if (!kIsWeb && attachmentBytes != null && attachmentBytes.isNotEmpty) {
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(attachmentBytes, flush: true);

      if (Platform.isWindows && phoneJid.isNotEmpty) {
        // نسخ الملف إلى الحافظة وفتح محادثة المريض مباشرة في تطبيق واتساب لسطح المكتب
        final nativeUri = Uri.parse(
          'whatsapp://send?phone=$phoneJid&text=${Uri.encodeComponent(caption)}',
        );
        if (await canLaunchUrl(nativeUri)) {
          await launchUrl(nativeUri);
          return;
        }
      }

      await Share.shareXFiles(
        [XFile(file.path)],
        text: caption,
        subject: 'روشتة طبية — ${clinic.clinicNameAr}',
      );
      return;
    }

    // 2. مشاركة نصية فورية عبر بروتوكول واتساب الأصلي
    final targetUri = phoneJid.isNotEmpty
        ? Uri.parse('whatsapp://send?phone=$phoneJid&text=${Uri.encodeComponent(caption)}')
        : Uri.parse('whatsapp://send?text=${Uri.encodeComponent(caption)}');

    if (await canLaunchUrl(targetUri)) {
      await launchUrl(targetUri);
    } else {
      final webFallback = phoneJid.isNotEmpty
          ? Uri.parse('https://wa.me/$phoneJid?text=${Uri.encodeComponent(caption)}')
          : Uri.parse('https://wa.me/?text=${Uri.encodeComponent(caption)}');
      await launchUrl(webFallback, mode: LaunchMode.externalApplication);
    }
  }
}

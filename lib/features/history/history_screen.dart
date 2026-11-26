import 'package:flutter/material.dart';
import '../../core/services/whatsapp_share_service.dart';
import '../../core/state/app_controller.dart';
import '../../core/theme/app_theme.dart';

class HistoryScreen extends StatefulWidget {
  final AppController controller;
  const HistoryScreen({super.key, required this.controller});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  bool _showArchiveTab = false;
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final query = _searchCtrl.text.trim().toLowerCase();

    final list = ctrl.prescriptions.where((rx) {
      if (rx.isArchived != _showArchiveTab) return false;
      if (query.isEmpty) return true;
      return rx.patient.name.toLowerCase().contains(query) ||
          rx.patient.phone.contains(query) ||
          rx.items.any((it) => it.tradeName.toLowerCase().contains(query));
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('سجل الروشتات والأرشيف السنوي', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
                  Text(
                    'حفظ لمدة 365 يوماً، أرشفة سنوية ذكية، إعادة إصدار، ومشاركة واتساب فورية',
                    style: TextStyle(color: AppPalette.of(context).textSecondary, fontSize: 12.5),
                  ),
                ],
              ),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('السجل النشط'),
                    selected: !_showArchiveTab,
                    onSelected: (_) => setState(() => _showArchiveTab = false),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('الأرشيف السنوي'),
                    selected: _showArchiveTab,
                    onSelected: (_) => setState(() => _showArchiveTab = true),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'ابحث باسم المريض، رقم الهاتف، أو اسم الدواء داخل الروشتات...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Text('لا توجد روشتات في هذا القسم حالياً.', style: TextStyle(color: AppPalette.of(context).textSecondary)),
                  )
                : ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (ctx, i) {
                      final rx = list[i];
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppPalette.of(context).bgSurface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppPalette.of(context).borderSubtle),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${rx.patient.name.isEmpty ? "مريض العيادة" : rx.patient.name} (${rx.id})',
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'التاريخ: ${rx.createdAt.toString().substring(0, 16)} • الأدوية: ${rx.items.map((e) => e.tradeName).join("، ")}',
                                    style: TextStyle(color: AppPalette.of(context).textSecondary, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'إرسال واتساب',
                              icon: const Icon(Icons.send_rounded, color: AppColors.primaryEmerald),
                              onPressed: () => WhatsAppShareService.sharePrescriptionViaWhatsApp(
                                rx: rx,
                                clinic: ctrl.settings,
                              ),
                            ),
                            IconButton(
                              tooltip: rx.isArchived ? 'استعادة من الأرشيف' : 'نقل للأرشيف السنوي',
                              icon: Icon(
                                rx.isArchived ? Icons.unarchive_rounded : Icons.archive_outlined,
                                color: AppColors.accentCyan,
                              ),
                              onPressed: () => ctrl.toggleArchivePrescription(rx.id),
                            ),
                            IconButton(
                              tooltip: 'حذف الروشتة',
                              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.dangerRose),
                              onPressed: () => ctrl.deletePrescription(rx.id),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

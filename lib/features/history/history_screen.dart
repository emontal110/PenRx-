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

    final isMobile = MediaQuery.of(context).size.width < 600;

    return Padding(
      padding: EdgeInsets.all(isMobile ? 12 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'سجل الروشتات والأرشيف',
                style: TextStyle(fontSize: isMobile ? 18 : 21, fontWeight: FontWeight.w900),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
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
          const SizedBox(height: 12),
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'ابحث باسم المريض، الهاتف، أو الدواء...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 12),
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
                        padding: EdgeInsets.all(isMobile ? 12 : 16),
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
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${rx.createdAt.toString().substring(0, 16)} • ${rx.items.map((e) => e.tradeName).join("، ")}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: AppPalette.of(context).textSecondary, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'إرسال واتساب',
                              icon: const Icon(Icons.send_rounded, color: AppColors.primaryEmerald, size: 20),
                              onPressed: () => WhatsAppShareService.sharePrescriptionViaWhatsApp(
                                rx: rx,
                                clinic: ctrl.settings,
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: rx.isArchived ? 'استعادة من الأرشيف' : 'نقل للأرشيف السنوي',
                              icon: Icon(
                                rx.isArchived ? Icons.unarchive_rounded : Icons.archive_outlined,
                                color: AppColors.accentCyan,
                                size: 20,
                              ),
                              onPressed: () => ctrl.toggleArchivePrescription(rx.id),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'حذف الروشتة',
                              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.dangerRose, size: 20),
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

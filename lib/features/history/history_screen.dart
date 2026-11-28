import 'package:flutter/material.dart';
import '../../core/services/whatsapp_share_service.dart';
import '../../core/state/app_controller.dart';
import '../../core/theme/app_theme.dart';
import '../patients/patients_screen.dart';

class HistoryScreen extends StatefulWidget {
  final AppController controller;
  const HistoryScreen({super.key, required this.controller});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  int _innerTab = 0; // 0: سجل المرضى | 1: سجل الروشتات والأرشيف
  bool _showArchiveTab = false;
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(isMobile ? 12 : 20, isMobile ? 12 : 16, isMobile ? 12 : 20, 0),
          child: Container(
            decoration: BoxDecoration(
              color: palette.bgSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: palette.borderSubtle),
            ),
            child: Row(
              children: [
                _tabButton(palette, 0, 'سجل المرضى', Icons.people_alt_rounded),
                _tabButton(palette, 1, 'سجل الروشتات والأرشيف', Icons.inventory_2_rounded),
              ],
            ),
          ),
        ),
        Expanded(
          child: _innerTab == 0
              ? PatientsScreen(controller: widget.controller)
              : _buildPrescriptionsHistory(palette, isMobile),
        ),
      ],
    );
  }

  Widget _tabButton(AppPalette palette, int idx, String label, IconData icon) {
    final active = _innerTab == idx;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _innerTab = idx),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? palette.primaryEmerald : Colors.transparent,
                width: 2.5,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: active ? palette.primaryEmerald : palette.textSecondary),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w900 : FontWeight.w600,
                  color: active ? palette.textPrimary : palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrescriptionsHistory(AppPalette palette, bool isMobile) {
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
                    child: Text('لا توجد روشتات في هذا القسم حالياً.', style: TextStyle(color: palette.textSecondary)),
                  )
                : ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (ctx, i) {
                      final rx = list[i];
                      return Container(
                        padding: EdgeInsets.all(isMobile ? 12 : 16),
                        decoration: BoxDecoration(
                          color: palette.bgSurface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: palette.borderSubtle),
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
                                    style: TextStyle(color: palette.textSecondary, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'إرسال واتساب',
                              icon: const Icon(Icons.send_rounded, color: AppColors.primaryEmerald, size: 20),
                              onPressed: () => WhatsAppShareService.promptAndSharePrescription(
                                context: context,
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

import 'package:flutter/material.dart';
import '../../core/models/models.dart';
import '../../core/services/drug_search_engine.dart';
import '../../core/theme/app_theme.dart';

/// نافذة محرك البحث الدوائي المثبتة بأعلى الصفحة (Top-Docked Spotlight Search Engine)
/// تفتح فوراً بأعلى الشاشة عند الضغط على شريط البحث لتوفير رؤية كاملة للأدوية والتركيزات والأسعار والبدائل
class TopSpotlightDrugSearchModal extends StatefulWidget {
  final ValueChanged<PrescribedItem> onDrugConfirmed;

  const TopSpotlightDrugSearchModal({
    super.key,
    required this.onDrugConfirmed,
  });

  static Future<void> openTopDocked(
    BuildContext context, {
    required ValueChanged<PrescribedItem> onDrugConfirmed,
  }) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'إغلاق محرك البحث',
      barrierColor: Colors.black.withOpacity(0.72),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, anim1, anim2) {
        return Align(
          alignment: Alignment.topCenter,
          child: TopSpotlightDrugSearchModal(onDrugConfirmed: onDrugConfirmed),
        );
      },
      transitionBuilder: (ctx, anim, _, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, -0.15), end: Offset.zero).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    );
  }

  @override
  State<TopSpotlightDrugSearchModal> createState() => _TopSpotlightDrugSearchModalState();
}

class _TopSpotlightDrugSearchModalState extends State<TopSpotlightDrugSearchModal> {
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  String _searchMode = 'ALL'; // 'ALL' | 'TRADE' | 'GENERIC' | 'MANUAL'
  String _selectedLetter = 'ALL';
  List<DrugEntity> _results = [];
  DrugEntity? _selectedForDosage;
  List<DrugEntity> _equivalents = [];
  bool _isLoadingCloud = false;

  // حقول تحديد الجرعة السريعة بعد اختيار الدواء
  final TextEditingController _dosageCtrl = TextEditingController(text: 'قرص واحد');
  String _frequency = 'كل 12 ساعة';
  String _timing = 'بعد الأكل';
  String _duration = 'لمدة 5 أيام';
  String _quantity = '1 علبة';
  final TextEditingController _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _results = DrugSearchEngine.instance.searchLocal('', limit: 30);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  void _onQueryChanged(String q) async {
    final local = DrugSearchEngine.instance.searchLocal(
      q,
      mode: _searchMode,
      alphaPrefix: _selectedLetter == 'ALL' ? null : _selectedLetter,
      limit: 40,
    );
    setState(() {
      _results = local;
    });

    if (q.trim().length >= 3) {
      setState(() => _isLoadingCloud = true);
      final hybrid = await DrugSearchEngine.instance.searchHybridCloud(q);
      if (mounted && _searchCtrl.text == q) {
        setState(() {
          _results = hybrid;
          _isLoadingCloud = false;
        });
      }
    }
  }

  void _selectDrugForDosage(DrugEntity drug) {
    setState(() {
      _selectedForDosage = drug;
      _dosageCtrl.text = drug.defaultDosage.isNotEmpty ? drug.defaultDosage : 'قرص واحد';
      _equivalents = DrugSearchEngine.instance.findEquivalents(drug, limit: 8);
    });
  }

  void _confirmAndAdd() {
    final drug = _selectedForDosage;
    if (drug == null && _searchCtrl.text.trim().isEmpty) return;

    final item = PrescribedItem(
      id: 'ITEM-${DateTime.now().microsecondsSinceEpoch}',
      tradeName: drug?.tradeName ?? _searchCtrl.text.trim(),
      arabicName: drug?.arabicName ?? '',
      genericName: drug?.genericName ?? '',
      form: drug?.form.isNotEmpty == true ? drug!.form : 'أقراص',
      dosage: _dosageCtrl.text.trim(),
      frequency: _frequency,
      timing: _timing,
      duration: _duration,
      quantity: _quantity,
      notes: _notesCtrl.text.trim(),
      priceEgp: drug?.priceEgp,
    );
    widget.onDrugConfirmed(item);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    return SafeArea(
      child: Material(
        color: Colors.transparent,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          constraints: BoxConstraints(
            maxWidth: 960,
            maxHeight: screenH * 0.86,
          ),
          decoration: BoxDecoration(
            color: AppPalette.of(context).bgSurface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.primaryEmerald.withOpacity(0.55), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.65),
                blurRadius: 32,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. الشريط العلوي لمحرك البحث المثبت بأعلى الصفحة
              Container(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                decoration: BoxDecoration(
                  color: AppPalette.of(context).bgElevated,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primaryEmerald.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.bolt_rounded, color: AppColors.primaryEmerald, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'محرك البحث الدوائي الذكي — بأعلى الصفحة (Drug Eye + AI Hybrid)',
                                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                              ),
                              Text(
                                'يبحث في ${DrugSearchEngine.instance.totalLoadedDrugs}+ دواء مصري وعالمي • يدعم نجمة البحث مثل *gm*n*600 والمادة الفعالة ودواعي الاستعمال',
                                style: TextStyle(color: AppPalette.of(context).textSecondary, fontSize: 11.5),
                              ),
                            ],
                          ),
                        ),
                        if (_isLoadingCloud)
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                          tooltip: 'إغلاق (ESC)',
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _searchCtrl,
                      focusNode: _focusNode,
                      onChanged: _onQueryChanged,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      decoration: InputDecoration(
                        hintText: 'اكتب اسم الدواء (عربي/إنجليزي)، المادة الفعالة، المرض (مثل: ضغط، سكر)، أو بالنجمة *gm*n*600 ...',
                        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primaryEmerald),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  _onQueryChanged('');
                                },
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 10),
                    // أزرار نمط البحث (الكل، الاسم التجاري، المادة الفعالة، إدخال حر)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildModeChip('ALL', 'بحث شامل ذكي'),
                          const SizedBox(width: 8),
                          _buildModeChip('TRADE', 'الاسم التجاري'),
                          const SizedBox(width: 8),
                          _buildModeChip('GENERIC', 'المادة الفعالة (Generic)'),
                          const SizedBox(width: 8),
                          _buildModeChip('MANUAL', 'إدخال يدوي حر'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // 2. لوحة ضبط الجرعة والبدائل عند اختيار دواء، أو قائمة النتائج الفورية
              Flexible(
                child: _selectedForDosage != null || _searchMode == 'MANUAL'
                    ? _buildDosageAndEquivalentsPane()
                    : _buildSearchResultsList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModeChip(String mode, String label) {
    final active = _searchMode == mode;
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      selected: active,
      selectedColor: AppColors.primaryEmerald.withOpacity(0.25),
      onSelected: (_) {
        setState(() {
          _searchMode = mode;
          if (mode != 'MANUAL') _selectedForDosage = null;
        });
        _onQueryChanged(_searchCtrl.text);
      },
    );
  }

  Widget _buildSearchResultsList() {
    if (_results.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.medication_liquid_rounded, size: 46, color: AppPalette.of(context).textMuted),
            const SizedBox(height: 10),
            const Text('لا توجد نتائج مطابقة في الفهرس المحلي — يمكنك إضافته كدواء حر فوراً:'),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _searchMode = 'MANUAL';
                });
              },
              icon: const Icon(Icons.add_circle_outline_rounded),
              label: Text('إضافة "${_searchCtrl.text}" كدواء مخصص للروشتة'),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.all(14),
      itemCount: _results.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (ctx, i) {
        final d = _results[i];
        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _selectDrugForDosage(d),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppPalette.of(context).bgElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppPalette.of(context).borderSubtle),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primaryEmerald.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.medication_rounded, color: AppColors.primaryEmerald),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              d.tradeName,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                            ),
                          ),
                          if (d.arabicName.isNotEmpty)
                            Text(
                              d.arabicName,
                              style: const TextStyle(
                                color: AppColors.accentCyan,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if (d.genericName.isNotEmpty)
                            Text(
                              'المادة الفعالة: ${d.genericName}',
                              style: TextStyle(color: AppPalette.of(context).textSecondary, fontSize: 11.5),
                            ),
                          if (d.form.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.indigoGlow.withOpacity(0.16),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(d.form, style: const TextStyle(fontSize: 11)),
                            ),
                          if (d.priceEgp != null && d.priceEgp! > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.vipGold.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${d.priceEgp!.toStringAsFixed(1)} ج.م',
                                style: const TextStyle(
                                  color: AppColors.vipGold,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.primaryEmerald),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDosageAndEquivalentsPane() {
    final d = _selectedForDosage;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  d != null ? 'ضبط الجرعة: ${d.tradeName}' : 'إضافة دواء يدوي: ${_searchCtrl.text}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primaryEmerald),
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() {
                  _selectedForDosage = null;
                  if (_searchMode == 'MANUAL') _searchMode = 'ALL';
                }),
                icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                label: const Text('العودة للنتائج'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _dosageCtrl,
                  decoration: const InputDecoration(labelText: 'الجرعة (مثال: قرص واحد / 5 مل)'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _frequency,
                  decoration: const InputDecoration(labelText: 'التكرار'),
                  items: const [
                    'مرة واحدة يومياً',
                    'كل 12 ساعة',
                    'كل 8 ساعات',
                    'كل 6 ساعات',
                    'عند اللزوم',
                    'قبل النوم يومياً',
                  ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => setState(() => _frequency = v ?? _frequency),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _timing,
                  decoration: const InputDecoration(labelText: 'التوقيت'),
                  items: const [
                    'بعد الأكل',
                    'قبل الأكل بنصف ساعة',
                    'وسط الأكل',
                    'على معدة فارغة',
                    'مساءً قبل النوم',
                  ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => setState(() => _timing = v ?? _timing),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _duration,
                  decoration: const InputDecoration(labelText: 'المدة'),
                  items: const [
                    'لمدة 3 أيام',
                    'لمدة 5 أيام',
                    'لمدة 7 أيام',
                    'لمدة 10 أيام',
                    'لمدة أسبوعين',
                    'لمدة شهر (علاج مستمر)',
                  ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => setState(() => _duration = v ?? _duration),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _quantity,
                  decoration: const InputDecoration(labelText: 'الكمية'),
                  items: const [
                    '1 علبة',
                    '2 علبة',
                    '3 علب',
                    'شريط واحد',
                    'أمبول واحد',
                  ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => setState(() => _quantity = v ?? _quantity),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _notesCtrl,
            decoration: const InputDecoration(
              labelText: 'ملاحظات خاصة بهذا الدواء (اختياري)',
              hintText: 'مثال: يُرج جيداً قبل الاستخدام / يُحفظ في الثلاجة',
            ),
          ),
          if (_equivalents.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'مثائل وبدائل بنفس المادة الفعالة (اضغط للاستبدال الفوري):',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.accentCyan),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _equivalents.map((eq) {
                return ActionChip(
                  label: Text(
                    '${eq.tradeName}${eq.priceEgp != null ? " (${eq.priceEgp!.toStringAsFixed(0)} ج.م)" : ""}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  onPressed: () => _selectDrugForDosage(eq),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _confirmAndAdd,
              icon: const Icon(Icons.check_circle_rounded),
              label: const Text('إدراج الدواء والجرعة في الروشتة'),
            ),
          ),
        ],
      ),
    );
  }
}

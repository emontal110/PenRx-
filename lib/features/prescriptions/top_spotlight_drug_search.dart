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
      barrierColor: Colors.black.withValues(alpha: 0.72),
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
  final ScrollController _dosageScrollCtrl = ScrollController();

  String _searchMode = 'ALL'; // 'ALL' | 'TRADE' | 'GENERIC' | 'MANUAL'
  final String _selectedLetter = 'ALL';
  List<DrugEntity> _results = [];
  DrugEntity? _selectedForDosage;
  List<DrugEntity> _equivalents = [];
  bool _isLoadingCloud = false;
  bool _showFloatingAddBtn = false;

  // حقول تحديد الجرعة السريعة بعد اختيار الدواء
  static const List<String> _dosageOptions = ['1', '2', '3', '4', '5'];
  String _dosage = '1';
  String _frequency = 'كل 12 ساعة';
  String _timing = 'بعد الأكل';
  String _duration = 'لمدة 5 أيام';
  String _quantity = '1 علبة';
  final TextEditingController _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _dosageScrollCtrl.addListener(_updateFloatingAddVisibility);
    _results = DrugSearchEngine.instance.searchLocal('', limit: 30);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _dosageScrollCtrl.removeListener(_updateFloatingAddVisibility);
    _dosageScrollCtrl.dispose();
    _searchCtrl.dispose();
    _notesCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _updateFloatingAddVisibility() {
    if (!mounted || !_dosageScrollCtrl.hasClients) return;
    final pos = _dosageScrollCtrl.position;
    final remaining = pos.maxScrollExtent - pos.pixels;
    final shouldShow = pos.maxScrollExtent > 24 && remaining > 52;
    if (shouldShow != _showFloatingAddBtn) {
      setState(() => _showFloatingAddBtn = shouldShow);
    }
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
      final candidate = drug.defaultDosage.trim();
      _dosage = _dosageOptions.contains(candidate) ? candidate : '1';
      _equivalents = DrugSearchEngine.instance.findEquivalents(drug, limit: 8);
      _showFloatingAddBtn = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_dosageScrollCtrl.hasClients) {
        _dosageScrollCtrl.jumpTo(0);
      }
      _updateFloatingAddVisibility();
    });
  }

  void _confirmAndAdd() {
    final drug = _selectedForDosage;
    if (drug == null && _searchCtrl.text.trim().isEmpty) return;
    if (_showFloatingAddBtn) {
      setState(() => _showFloatingAddBtn = false);
    }

    final item = PrescribedItem(
      id: 'ITEM-${DateTime.now().microsecondsSinceEpoch}',
      tradeName: drug?.tradeName ?? _searchCtrl.text.trim(),
      arabicName: drug?.arabicName ?? '',
      genericName: drug?.genericName ?? '',
      form: drug?.form.isNotEmpty == true ? drug!.form : 'أقراص',
      dosage: _dosage,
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
    final screenW = MediaQuery.of(context).size.width;
    final isMobile = screenW < 600;
    final palette = AppPalette.of(context);
    return SafeArea(
      child: Material(
        color: Colors.transparent,
        child: Container(
          margin: EdgeInsets.symmetric(horizontal: isMobile ? 10 : 18, vertical: isMobile ? 6 : 12),
          constraints: BoxConstraints(
            maxWidth: 920,
            maxHeight: screenH * 0.88,
          ),
          decoration: BoxDecoration(
            color: palette.bgSurface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: palette.primaryEmerald.withValues(alpha: 0.55), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.55),
                blurRadius: 30,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. الشريط العلوي لمحرك البحث المثبت بأعلى الصفحة
              Container(
                padding: EdgeInsets.fromLTRB(isMobile ? 14 : 18, 14, isMobile ? 14 : 18, 12),
                decoration: BoxDecoration(
                  color: palette.bgElevated,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(21)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: palette.primaryEmerald.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(Icons.medication_rounded, color: palette.primaryEmerald, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Row(
                            children: [
                              const Flexible(
                                child: Text(
                                  'محرك البحث الدوائي',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: palette.primaryEmerald.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${DrugSearchEngine.instance.totalLoadedDrugs}+ دواء',
                                  style: TextStyle(color: palette.primaryEmerald, fontSize: 11, fontWeight: FontWeight.w800),
                                ),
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
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _searchCtrl,
                      focusNode: _focusNode,
                      onChanged: _onQueryChanged,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      decoration: InputDecoration(
                        hintText: 'ابحث باسم الدواء، المادة الفعالة، أو *gm*n*600 ...',
                        prefixIcon: Icon(Icons.search_rounded, color: palette.primaryEmerald),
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
                    // أزرار نمط البحث
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildModeChip('ALL', 'بحث شامل'),
                          const SizedBox(width: 8),
                          _buildModeChip('TRADE', 'الاسم التجاري'),
                          const SizedBox(width: 8),
                          _buildModeChip('GENERIC', 'المادة الفعالة'),
                          const SizedBox(width: 8),
                          _buildModeChip('MANUAL', 'إدخال يدوي'),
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
      selectedColor: AppColors.primaryEmerald.withValues(alpha: 0.25),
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
            const Text('لا توجد نتائج مطابقة'),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _searchMode = 'MANUAL';
                });
              },
              icon: const Icon(Icons.add_circle_outline_rounded),
              label: Text('إضافة "${_searchCtrl.text}" كدواء مخصص'),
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
                    color: AppColors.primaryEmerald.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.medication_rounded, color: AppColors.primaryEmerald),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.tradeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                      ),
                      if (d.arabicName.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          d.arabicName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.accentCyan,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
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
                                color: AppColors.indigoGlow.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(d.form, style: const TextStyle(fontSize: 11)),
                            ),
                          if (d.priceEgp != null && d.priceEgp! > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.vipGold.withValues(alpha: 0.18),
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
    final isMobile = MediaQuery.of(context).size.width < 600;

    final dosageField = DropdownButtonFormField<String>(
      initialValue: _dosage,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'الجرعة'),
      items: _dosageOptions
          .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis)))
          .toList(),
      onChanged: (v) => setState(() => _dosage = v ?? _dosage),
    );

    final frequencyField = DropdownButtonFormField<String>(
      initialValue: _frequency,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'التكرار'),
      items: const [
        'مرة واحدة يومياً',
        'كل 12 ساعة',
        'كل 8 ساعات',
        'كل 6 ساعات',
        'عند اللزوم',
        'قبل النوم يومياً',
      ].map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: (v) => setState(() => _frequency = v ?? _frequency),
    );

    final timingField = DropdownButtonFormField<String>(
      initialValue: _timing,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'التوقيت'),
      items: const [
        'بعد الأكل',
        'قبل الأكل بنصف ساعة',
        'وسط الأكل',
        'على معدة فارغة',
        'مساءً قبل النوم',
      ].map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: (v) => setState(() => _timing = v ?? _timing),
    );

    final durationField = DropdownButtonFormField<String>(
      initialValue: _duration,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'المدة'),
      items: const [
        'لمدة 3 أيام',
        'لمدة 5 أيام',
        'لمدة 7 أيام',
        'لمدة 10 أيام',
        'لمدة أسبوعين',
        'لمدة شهر (علاج مستمر)',
      ].map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: (v) => setState(() => _duration = v ?? _duration),
    );

    final quantityField = DropdownButtonFormField<String>(
      initialValue: _quantity,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'الكمية'),
      items: const [
        '1 علبة',
        '2 علبة',
        '3 علب',
        'شريط واحد',
        'أمبول واحد',
      ].map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: (v) => setState(() => _quantity = v ?? _quantity),
    );

    final pad = isMobile ? 14.0 : 18.0;
    return Stack(
      children: [
        NotificationListener<ScrollMetricsNotification>(
          onNotification: (_) {
            WidgetsBinding.instance.addPostFrameCallback((_) => _updateFloatingAddVisibility());
            return false;
          },
          child: SingleChildScrollView(
            controller: _dosageScrollCtrl,
            padding: EdgeInsets.fromLTRB(pad, pad, pad, _showFloatingAddBtn ? 76 : pad),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        d != null ? d.tradeName : _searchCtrl.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.primaryEmerald),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => setState(() {
                        _selectedForDosage = null;
                        _showFloatingAddBtn = false;
                        if (_searchMode == 'MANUAL') _searchMode = 'ALL';
                      }),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                      label: const Text('النتائج'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (isMobile) ...[
                  dosageField,
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: frequencyField),
                    const SizedBox(width: 8),
                    Expanded(child: timingField),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: durationField),
                    const SizedBox(width: 8),
                    Expanded(child: quantityField),
                  ]),
                ] else ...[
                  Row(children: [
                    Expanded(child: dosageField),
                    const SizedBox(width: 10),
                    Expanded(child: frequencyField),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: timingField),
                    const SizedBox(width: 10),
                    Expanded(child: durationField),
                    const SizedBox(width: 10),
                    Expanded(child: quantityField),
                  ]),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: _notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظات الدواء (اختياري)',
                  ),
                ),
                if (_equivalents.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'البدائل والمثائل',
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
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _confirmAndAdd,
                    icon: const Icon(Icons.check_circle_rounded),
                    label: const Text('إضافة للروشتة'),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_showFloatingAddBtn)
          Positioned(
            left: pad,
            right: pad,
            bottom: 12,
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  elevation: 6,
                ),
                onPressed: _confirmAndAdd,
                icon: const Icon(Icons.check_circle_rounded),
                label: const Text('إضافة للروشتة'),
              ),
            ),
          ),
      ],
    );
  }
}

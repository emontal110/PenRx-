import 'package:flutter/material.dart';
import '../../core/models/models.dart';
import '../../core/services/drug_search_engine.dart';
import '../../core/theme/app_theme.dart';

/// ظ†ط§ظپط°ط© ظ…ط­ط±ظƒ ط§ظ„ط¨ط­ط« ط§ظ„ط¯ظˆط§ط¦ظٹ ط§ظ„ظ…ط«ط¨طھط© ط¨ط£ط¹ظ„ظ‰ ط§ظ„طµظپط­ط© (Top-Docked Spotlight Search Engine)
/// طھظپطھط­ ظپظˆط±ط§ظ‹ ط¨ط£ط¹ظ„ظ‰ ط§ظ„ط´ط§ط´ط© ط¹ظ†ط¯ ط§ظ„ط¶ط؛ط· ط¹ظ„ظ‰ ط´ط±ظٹط· ط§ظ„ط¨ط­ط« ظ„طھظˆظپظٹط± ط±ط¤ظٹط© ظƒط§ظ…ظ„ط© ظ„ظ„ط£ط¯ظˆظٹط© ظˆط§ظ„طھط±ظƒظٹط²ط§طھ ظˆط§ظ„ط£ط³ط¹ط§ط± ظˆط§ظ„ط¨ط¯ط§ط¦ظ„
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
      barrierLabel: 'ط¥ط؛ظ„ط§ظ‚ ظ…ط­ط±ظƒ ط§ظ„ط¨ط­ط«',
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

  String _searchMode = 'ALL'; // 'ALL' | 'TRADE' | 'GENERIC' | 'MANUAL'
  final String _selectedLetter = 'ALL';
  List<DrugEntity> _results = [];
  DrugEntity? _selectedForDosage;
  List<DrugEntity> _equivalents = [];
  bool _isLoadingCloud = false;

  // ط­ظ‚ظˆظ„ طھط­ط¯ظٹط¯ ط§ظ„ط¬ط±ط¹ط© ط§ظ„ط³ط±ظٹط¹ط© ط¨ط¹ط¯ ط§ط®طھظٹط§ط± ط§ظ„ط¯ظˆط§ط،
  final TextEditingController _dosageCtrl = TextEditingController(text: 'ظ‚ط±طµ ظˆط§ط­ط¯');
  String _frequency = 'ظƒظ„ 12 ط³ط§ط¹ط©';
  String _timing = 'ط¨ط¹ط¯ ط§ظ„ط£ظƒظ„';
  String _duration = 'ظ„ظ…ط¯ط© 5 ط£ظٹط§ظ…';
  String _quantity = '1 ط¹ظ„ط¨ط©';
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
      _dosageCtrl.text = drug.defaultDosage.isNotEmpty ? drug.defaultDosage : 'ظ‚ط±طµ ظˆط§ط­ط¯';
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
      form: drug?.form.isNotEmpty == true ? drug!.form : 'ط£ظ‚ط±ط§طµ',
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
              // 1. ط§ظ„ط´ط±ظٹط· ط§ظ„ط¹ظ„ظˆظٹ ظ„ظ…ط­ط±ظƒ ط§ظ„ط¨ط­ط« ط§ظ„ظ…ط«ط¨طھ ط¨ط£ط¹ظ„ظ‰ ط§ظ„طµظپط­ط©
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
                                  'ظ…ط­ط±ظƒ ط§ظ„ط¨ط­ط« ط§ظ„ط¯ظˆط§ط¦ظٹ',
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
                                  '${DrugSearchEngine.instance.totalLoadedDrugs}+ ط¯ظˆط§ط،',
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
                        hintText: 'ط§ط¨ط­ط« ط¨ط§ط³ظ… ط§ظ„ط¯ظˆط§ط،طŒ ط§ظ„ظ…ط§ط¯ط© ط§ظ„ظپط¹ط§ظ„ط©طŒ ط£ظˆ *gm*n*600 ...',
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
                    // ط£ط²ط±ط§ط± ظ†ظ…ط· ط§ظ„ط¨ط­ط«
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildModeChip('ALL', 'ط¨ط­ط« ط´ط§ظ…ظ„'),
                          const SizedBox(width: 8),
                          _buildModeChip('TRADE', 'ط§ظ„ط§ط³ظ… ط§ظ„طھط¬ط§ط±ظٹ'),
                          const SizedBox(width: 8),
                          _buildModeChip('GENERIC', 'ط§ظ„ظ…ط§ط¯ط© ط§ظ„ظپط¹ط§ظ„ط©'),
                          const SizedBox(width: 8),
                          _buildModeChip('MANUAL', 'ط¥ط¯ط®ط§ظ„ ظٹط¯ظˆظٹ'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // 2. ظ„ظˆط­ط© ط¶ط¨ط· ط§ظ„ط¬ط±ط¹ط© ظˆط§ظ„ط¨ط¯ط§ط¦ظ„ ط¹ظ†ط¯ ط§ط®طھظٹط§ط± ط¯ظˆط§ط،طŒ ط£ظˆ ظ‚ط§ط¦ظ…ط© ط§ظ„ظ†طھط§ط¦ط¬ ط§ظ„ظپظˆط±ظٹط©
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
            const Text('ظ„ط§ طھظˆط¬ط¯ ظ†طھط§ط¦ط¬ ظ…ط·ط§ط¨ظ‚ط©'),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _searchMode = 'MANUAL';
                });
              },
              icon: const Icon(Icons.add_circle_outline_rounded),
              label: Text('ط¥ط¶ط§ظپط© "${_searchCtrl.text}" ظƒط¯ظˆط§ط، ظ…ط®طµطµ'),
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
                              'ط§ظ„ظ…ط§ط¯ط© ط§ظ„ظپط¹ط§ظ„ط©: ${d.genericName}',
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
                                '${d.priceEgp!.toStringAsFixed(1)} ط¬.ظ…',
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

    final dosageField = TextField(
      controller: _dosageCtrl,
      decoration: const InputDecoration(labelText: 'ط§ظ„ط¬ط±ط¹ط©'),
    );

    final frequencyField = DropdownButtonFormField<String>(
      initialValue: _frequency,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'ط§ظ„طھظƒط±ط§ط±'),
      items: const [
        'ظ…ط±ط© ظˆط§ط­ط¯ط© ظٹظˆظ…ظٹط§ظ‹',
        'ظƒظ„ 12 ط³ط§ط¹ط©',
        'ظƒظ„ 8 ط³ط§ط¹ط§طھ',
        'ظƒظ„ 6 ط³ط§ط¹ط§طھ',
        'ط¹ظ†ط¯ ط§ظ„ظ„ط²ظˆظ…',
        'ظ‚ط¨ظ„ ط§ظ„ظ†ظˆظ… ظٹظˆظ…ظٹط§ظ‹',
      ].map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: (v) => setState(() => _frequency = v ?? _frequency),
    );

    final timingField = DropdownButtonFormField<String>(
      initialValue: _timing,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'ط§ظ„طھظˆظ‚ظٹطھ'),
      items: const [
        'ط¨ط¹ط¯ ط§ظ„ط£ظƒظ„',
        'ظ‚ط¨ظ„ ط§ظ„ط£ظƒظ„ ط¨ظ†طµظپ ط³ط§ط¹ط©',
        'ظˆط³ط· ط§ظ„ط£ظƒظ„',
        'ط¹ظ„ظ‰ ظ…ط¹ط¯ط© ظپط§ط±ط؛ط©',
        'ظ…ط³ط§ط،ظ‹ ظ‚ط¨ظ„ ط§ظ„ظ†ظˆظ…',
      ].map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: (v) => setState(() => _timing = v ?? _timing),
    );

    final durationField = DropdownButtonFormField<String>(
      initialValue: _duration,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'ط§ظ„ظ…ط¯ط©'),
      items: const [
        'ظ„ظ…ط¯ط© 3 ط£ظٹط§ظ…',
        'ظ„ظ…ط¯ط© 5 ط£ظٹط§ظ…',
        'ظ„ظ…ط¯ط© 7 ط£ظٹط§ظ…',
        'ظ„ظ…ط¯ط© 10 ط£ظٹط§ظ…',
        'ظ„ظ…ط¯ط© ط£ط³ط¨ظˆط¹ظٹظ†',
        'ظ„ظ…ط¯ط© ط´ظ‡ط± (ط¹ظ„ط§ط¬ ظ…ط³طھظ…ط±)',
      ].map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: (v) => setState(() => _duration = v ?? _duration),
    );

    final quantityField = DropdownButtonFormField<String>(
      initialValue: _quantity,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'ط§ظ„ظƒظ…ظٹط©'),
      items: const [
        '1 ط¹ظ„ط¨ط©',
        '2 ط¹ظ„ط¨ط©',
        '3 ط¹ظ„ط¨',
        'ط´ط±ظٹط· ظˆط§ط­ط¯',
        'ط£ظ…ط¨ظˆظ„ ظˆط§ط­ط¯',
      ].map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: (v) => setState(() => _quantity = v ?? _quantity),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 14 : 18),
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
                  if (_searchMode == 'MANUAL') _searchMode = 'ALL';
                }),
                icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                label: const Text('ط§ظ„ظ†طھط§ط¦ط¬'),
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
              labelText: 'ظ…ظ„ط§ط­ط¸ط§طھ ط§ظ„ط¯ظˆط§ط، (ط§ط®طھظٹط§ط±ظٹ)',
            ),
          ),
          if (_equivalents.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'ط§ظ„ط¨ط¯ط§ط¦ظ„ ظˆط§ظ„ظ…ط«ط§ط¦ظ„',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.accentCyan),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _equivalents.map((eq) {
                return ActionChip(
                  label: Text(
                    '${eq.tradeName}${eq.priceEgp != null ? " (${eq.priceEgp!.toStringAsFixed(0)} ط¬.ظ…)" : ""}',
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
              label: const Text('ط¥ط¶ط§ظپط© ظ„ظ„ط±ظˆط´طھط©'),
            ),
          ),
        ],
      ),
    );
  }
}

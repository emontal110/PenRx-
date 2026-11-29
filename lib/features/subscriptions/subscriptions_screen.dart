import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../core/config/app_config.dart';
import '../../core/state/app_controller.dart';
import '../../core/theme/app_theme.dart';

class SubscriptionsScreen extends StatefulWidget {
  final AppController controller;
  const SubscriptionsScreen({super.key, required this.controller});

  @override
  State<SubscriptionsScreen> createState() => _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends State<SubscriptionsScreen> {
  String _selectedPlanId = 'semi_annual';
  String _paymentMethod = 'VODAFONE_CASH'; // 'VODAFONE_CASH' | 'INSTAPAY'
  final TextEditingController _senderPhoneCtrl = TextEditingController();
  final TextEditingController _receiptRefCtrl = TextEditingController();
  bool _submitting = false;

  Future<void> _submitSubscriptionRequest() async {
    if (_senderPhoneCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ظٹط±ط¬ظ‰ ط¥ط¯ط®ط§ظ„ ط±ظ‚ظ… ط§ظ„ظ‡ط§طھظپ ط§ظ„ظ…ط­ظˆظ„ ظ…ظ†ظ‡ ظ„طھط£ظƒظٹط¯ ط§ظ„طھظپط¹ظٹظ„')),
      );
      return;
    }
    setState(() => _submitting = true);
    final plan = AppConfig.plans[_selectedPlanId]!;
    try {
      await http.post(
        Uri.parse('${AppConfig.cloudBaseUrl}/api/subscriptions'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'machineId': widget.controller.deviceId,
          'clinicName': widget.controller.settings.clinicNameAr,
          'doctorName': widget.controller.settings.doctorNameAr,
          'phone': widget.controller.settings.phone,
          'planId': plan.id,
          'planName': plan.nameAr,
          'amountEgp': plan.priceEgp,
          'durationDays': plan.durationDays,
          'paymentMethod': _paymentMethod == 'INSTAPAY' ? 'instapay' : 'vodafone',
          'senderPhone': _senderPhoneCtrl.text.trim(),
          'transactionRef': _receiptRefCtrl.text.trim(),
        }),
      ).timeout(const Duration(seconds: 8));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('طھظ… ط¥ط±ط³ط§ظ„ ط·ظ„ط¨ ط§ظ„طھظپط¹ظٹظ„ ط¨ظ†ط¬ط§ط­ ظ„ط¨ظˆط§ط¨ط© ط§ظ„ط¥ط¯ط§ط±ط©! ط³ظٹطھظ… ط§ظ„طھظپط¹ظٹظ„ ط§ظ„ظپظˆط±ظٹ.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('طھظ… ط­ظپط¸ ط·ظ„ط¨ ط§ظ„طھظپط¹ظٹظ„ ظˆط³ظٹطھظ… ط¥ط±ط³ط§ظ„ظ‡ طھظ„ظ‚ط§ط¦ظٹط§ظ‹ ظپظˆط± طھظˆظپط± ط§ظ„ط¥ظ†طھط±ظ†طھ.')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final isMobile = MediaQuery.of(context).size.width < 600;
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 12 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppPalette.of(context).bgSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.vipGold.withValues(alpha: 0.45)),
            ),
            child: Row(
              children: [
                const Icon(Icons.workspace_premium_rounded, color: AppColors.vipGold, size: 42),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ط­ط§ظ„ط© ط§ظ„ط§ط´طھط±ط§ظƒ ط§ظ„ط­ط§ظ„ظٹ: ${ctrl.subscriptionStatus} â€¢ ظ…طھط¨ظ‚ظٹ ${ctrl.daysRemaining} ظٹظˆظ…ط§ظ‹',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                      Text(
                        'ط¨طµظ…ط© ط§ظ„ط¬ظ‡ط§ط² ط§ظ„ظ…ط¹طھظ…ط¯ط©: ${ctrl.deviceId} â€¢ ظٹط¯ط¹ظ… ط±ط¨ط· ط­طھظ‰ ${AppConfig.maxDevicesPerSubscription} ط£ط¬ظ‡ط²ط© ط¨ظ†ظپط³ ط§ظ„ط§ط´طھط±ط§ظƒ (ظƒظ…ط¨ظٹظˆطھط± + ط£ظ†ط¯ط±ظˆظٹط¯ + ط¢ظٹظپظˆظ†)',
                        style: TextStyle(color: AppPalette.of(context).textSecondary, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text('ط¨ط§ظ‚ط§طھ ط§ظ„ط§ط´طھط±ط§ظƒ ط§ظ„ظ…ط¹طھظ…ط¯ط©:', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: AppConfig.plans.values.where((p) => !p.isTrial).map((plan) {
              final selected = _selectedPlanId == plan.id;
              return InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => setState(() => _selectedPlanId = plan.id),
                child: Container(
                  width: isMobile ? double.infinity : 265,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: selected ? AppPalette.of(context).bgElevated : AppPalette.of(context).bgSurface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: selected ? AppColors.primaryEmerald : AppPalette.of(context).borderSubtle,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: (plan.isVip ? AppColors.vipGold : AppColors.primaryEmerald).withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          plan.badgeAr,
                          style: TextStyle(
                            color: plan.isVip ? AppColors.vipGold : AppColors.primaryEmerald,
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(plan.nameAr, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text(
                        '${plan.priceEgp} ط¬.ظ… / ${plan.durationDays} ظٹظˆظ…',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.primaryEmerald),
                      ),
                      const SizedBox(height: 10),
                      ...plan.features.map((f) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text('âœ“ $f', style: TextStyle(fontSize: 11.5, color: AppPalette.of(context).textSecondary)),
                          )),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ط¨ظٹط§ظ†ط§طھ ط§ظ„طھط­ظˆظٹظ„ ظˆط§ظ„طھظپط¹ظٹظ„ ط§ظ„ظپظˆط±ظٹ (ظپظˆط¯ط§ظپظˆظ† ظƒط§ط´ ط£ظˆ ط¥ظ†ط³طھط§ط¨ط§ظٹ)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'ط±ظ‚ظ… ط§ظ„طھط­ظˆظٹظ„ ط§ظ„ط±ط³ظ…ظٹ ط§ظ„ظ…ط¹طھظ…ط¯: ${AppConfig.officialTransferNumber}',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.vipGold),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('ظپظˆط¯ط§ظپظˆظ† ظƒط§ط´ (Vodafone Cash)'),
                        selected: _paymentMethod == 'VODAFONE_CASH',
                        onSelected: (_) => setState(() => _paymentMethod = 'VODAFONE_CASH'),
                      ),
                      ChoiceChip(
                        label: const Text('ط¥ظ†ط³طھط§ط¨ط§ظٹ (InstaPay)'),
                        selected: _paymentMethod == 'INSTAPAY',
                        onSelected: (_) => setState(() => _paymentMethod = 'INSTAPAY'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (isMobile) ...[
                    TextField(
                      controller: _senderPhoneCtrl,
                      decoration: const InputDecoration(labelText: 'ط§ظ„ط±ظ‚ظ… ط§ظ„ظ…ط­ظˆظ„ ظ…ظ†ظ‡ ط£ظˆ ط­ط³ط§ط¨ InstaPay'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _receiptRefCtrl,
                      decoration: const InputDecoration(labelText: 'ط±ظ‚ظ… ط§ظ„ط¹ظ…ظ„ظٹط© ط§ظ„ظ…ط±ط¬ط¹ظٹ (ط§ط®طھظٹط§ط±ظٹ)'),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _submitting ? null : _submitSubscriptionRequest,
                        icon: const Icon(Icons.verified_rounded),
                        label: Text(_submitting ? 'ط¬ط§ط±ظٹ ط§ظ„ط¥ط±ط³ط§ظ„...' : 'ط¥ط±ط³ط§ظ„ ط·ظ„ط¨ ط§ظ„طھظپط¹ظٹظ„'),
                      ),
                    ),
                  ] else
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _senderPhoneCtrl,
                            decoration: const InputDecoration(labelText: 'ط§ظ„ط±ظ‚ظ… ط§ظ„ظ…ط­ظˆظ„ ظ…ظ†ظ‡ ط£ظˆ ط­ط³ط§ط¨ InstaPay'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _receiptRefCtrl,
                            decoration: const InputDecoration(labelText: 'ط±ظ‚ظ… ط§ظ„ط¹ظ…ظ„ظٹط© ط§ظ„ظ…ط±ط¬ط¹ظٹ (ط§ط®طھظٹط§ط±ظٹ)'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton.icon(
                          onPressed: _submitting ? null : _submitSubscriptionRequest,
                          icon: const Icon(Icons.verified_rounded),
                          label: Text(_submitting ? 'ط¬ط§ط±ظٹ ط§ظ„ط¥ط±ط³ط§ظ„...' : 'ط¥ط±ط³ط§ظ„ ط·ظ„ط¨ ط§ظ„طھظپط¹ظٹظ„'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

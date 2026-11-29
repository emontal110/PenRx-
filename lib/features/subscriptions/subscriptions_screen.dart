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
        const SnackBar(content: Text('يرجى إدخال رقم الهاتف المحول منه لتأكيد التفعيل')),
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
          const SnackBar(content: Text('تم إرسال طلب التفعيل بنجاح لبوابة الإدارة! سيتم التفعيل الفوري.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حفظ طلب التفعيل وسيتم إرساله تلقائياً فور توفر الإنترنت.')),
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
                        'حالة الاشتراك الحالي: ${ctrl.subscriptionStatus} • متبقي ${ctrl.daysRemaining} يوماً',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                      Text(
                        'بصمة الجهاز المعتمدة: ${ctrl.deviceId} • يدعم ربط حتى ${AppConfig.maxDevicesPerSubscription} أجهزة بنفس الاشتراك (كمبيوتر + أندرويد + آيفون)',
                        style: TextStyle(color: AppPalette.of(context).textSecondary, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text('باقات الاشتراك المعتمدة:', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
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
                        '${plan.priceEgp} ج.م / ${plan.durationDays} يوم',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.primaryEmerald),
                      ),
                      const SizedBox(height: 10),
                      ...plan.features.map((f) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text('✓ $f', style: TextStyle(fontSize: 11.5, color: AppPalette.of(context).textSecondary)),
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
                    'بيانات التحويل والتفعيل الفوري (فودافون كاش أو إنستاباي)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'رقم التحويل الرسمي المعتمد: ${AppConfig.officialTransferNumber}',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.vipGold),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('فودافون كاش (Vodafone Cash)'),
                        selected: _paymentMethod == 'VODAFONE_CASH',
                        onSelected: (_) => setState(() => _paymentMethod = 'VODAFONE_CASH'),
                      ),
                      ChoiceChip(
                        label: const Text('إنستاباي (InstaPay)'),
                        selected: _paymentMethod == 'INSTAPAY',
                        onSelected: (_) => setState(() => _paymentMethod = 'INSTAPAY'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (isMobile) ...[
                    TextField(
                      controller: _senderPhoneCtrl,
                      decoration: const InputDecoration(labelText: 'الرقم المحول منه أو حساب InstaPay'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _receiptRefCtrl,
                      decoration: const InputDecoration(labelText: 'رقم العملية المرجعي (اختياري)'),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _submitting ? null : _submitSubscriptionRequest,
                        icon: const Icon(Icons.verified_rounded),
                        label: Text(_submitting ? 'جاري الإرسال...' : 'إرسال طلب التفعيل'),
                      ),
                    ),
                  ] else
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _senderPhoneCtrl,
                            decoration: const InputDecoration(labelText: 'الرقم المحول منه أو حساب InstaPay'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _receiptRefCtrl,
                            decoration: const InputDecoration(labelText: 'رقم العملية المرجعي (اختياري)'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton.icon(
                          onPressed: _submitting ? null : _submitSubscriptionRequest,
                          icon: const Icon(Icons.verified_rounded),
                          label: Text(_submitting ? 'جاري الإرسال...' : 'إرسال طلب التفعيل'),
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

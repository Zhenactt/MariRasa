import 'package:flutter/material.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/utils/formatters.dart';

/// Displays a reusable top-up dialog for customer Saldoku balance.
void showTopUpWalletDialog(
  BuildContext context, {
  required double currentBalance,
  required Future<bool> Function(double amount) onTopUp,
  double initialAmount = 50000,
  bool showPresets = true,
}) {
  final amountCtrl = TextEditingController(
    text: initialAmount.round().toString(),
  );
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        'Isi Saldo Saldoku',
        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Saldo saat ini: Rp${formatPrice(currentBalance)}',
            style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
          ),
          if (showPresets) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [25000, 50000, 100000, 250000].map((nominal) {
                return ActionChip(
                  label: Text('Rp${formatPrice(nominal)}'),
                  onPressed: () => amountCtrl.text = nominal.toString(),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: amountCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Nominal Top Up',
              prefixText: 'Rp ',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () async {
            final raw = amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
            final amount = double.tryParse(raw) ?? 0;
            if (amount <= 0) return;
            final ok = await onTopUp(amount);
            if (!ctx.mounted || !context.mounted) return;
            Navigator.pop(ctx);
            if (ok) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Saldo Saldoku bertambah Rp${formatPrice(amount)}',
                  ),
                  backgroundColor: AppColors.green,
                ),
              );
            }
          },
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
          child: const Text('Isi Saldo', style: TextStyle(color: Colors.white)),
        ),
      ],
    ),
  ).whenComplete(amountCtrl.dispose);
}

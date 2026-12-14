import 'package:flutter/material.dart';
import 'package:ui_marirasa/models/driver_models.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/utils/formatters.dart';

/// Menampilkan dialog konfirmasi selesai pengantaran dengan verifikasi COD bila diperlukan.
Future<void> showCompleteDeliveryDialog(
  BuildContext context,
  DeliveryOrderModel delivery,
  Future<void> Function(String note) onConfirm,
) {
  final noteCtrl = TextEditingController();
  var codConfirmed = !delivery.isCod;

  return showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Konfirmasi Pengantaran Selesai',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (delivery.isCod) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4E5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Pastikan Anda sudah menerima pembayaran tunai sebesar Rp ${formatPrice(delivery.orderTotal)}.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFFE65100),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: codConfirmed,
                  activeColor: AppColors.primary,
                  title: const Text(
                    'Uang COD sudah diterima',
                    style: TextStyle(fontSize: 13),
                  ),
                  onChanged: (val) =>
                      setDialogState(() => codConfirmed = val ?? false),
                ),
              ],
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Catatan Penyerahan (opsional)',
                  hintText: 'Contoh: Diterima langsung oleh pelanggan',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                'Batal',
                style: TextStyle(color: AppColors.textGrey),
              ),
            ),
            ElevatedButton(
              onPressed: codConfirmed
                  ? () async {
                      final note = noteCtrl.text;
                      Navigator.pop(ctx);
                      await onConfirm(note);
                    }
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.green,
                minimumSize: const Size(0, 42),
              ),
              child: const Text('Selesaikan'),
            ),
          ],
        );
      },
    ),
  ).whenComplete(noteCtrl.dispose);
}

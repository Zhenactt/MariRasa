import 'package:flutter/material.dart';
import 'package:ui_marirasa/models/operating_day_model.dart';
import 'package:ui_marirasa/presenters/seller/operating_hours_presenter.dart';
import 'package:ui_marirasa/theme/app_theme.dart';

class OperatingHoursScreen extends StatefulWidget {
  const OperatingHoursScreen({super.key});

  @override
  State<OperatingHoursScreen> createState() => _OperatingHoursScreenState();
}

class _OperatingHoursScreenState extends State<OperatingHoursScreen>
    implements OperatingHoursView {
  late final OperatingHoursPresenter _presenter;
  bool _storeOpen = true;
  bool _tempCloseEnabled = false;
  String _tempCloseOption = '1 Jam';
  List<OperatingDayModel> _schedules = [];

  @override
  void initState() {
    super.initState();
    _presenter = OperatingHoursPresenter()..attachView(this);
    _presenter.load();
  }

  @override
  void dispose() {
    _presenter.detachView();
    super.dispose();
  }

  @override
  void showOperatingHours({
    required bool storeOpen,
    required bool temporaryCloseEnabled,
    required String temporaryCloseOption,
    required List<OperatingDayModel> schedules,
  }) {
    if (!mounted) return;
    setState(() {
      _storeOpen = storeOpen;
      _tempCloseEnabled = temporaryCloseEnabled;
      _tempCloseOption = temporaryCloseOption;
      _schedules = schedules;
    });
  }

  @override
  void onSaveSuccess() {
    if (mounted) Navigator.pop(context);
  }

  @override
  void onSaveError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  TimeOfDay _parseTime(String value) {
    final parts = value.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  String _formatTime(TimeOfDay value) =>
      '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Jam Operasional',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.w700,
          ),
        ),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Store Status toggle
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Status Toko',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _tempCloseEnabled
                              ? 'Toko ditutup sementara ($_tempCloseOption)'
                              : (_storeOpen
                                    ? 'Toko buka dan siap menerima pesanan'
                                    : 'Toko tutup dan tidak tampil di pengguna'),
                          style: TextStyle(
                            color: _tempCloseEnabled
                                ? AppColors.primary
                                : (_storeOpen
                                      ? AppColors.green
                                      : AppColors.textGrey),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _storeOpen,
                    onChanged: _presenter.setStoreOpen,
                    activeThumbColor: AppColors.primary,
                    activeTrackColor: AppColors.primaryLight,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Temporary close
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(14),
                border: _tempCloseEnabled
                    ? Border.all(
                        color: AppColors.primaryLight.withValues(alpha: 0.9),
                      )
                    : null,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () =>
                        _presenter.setTemporaryCloseEnabled(!_tempCloseEnabled),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight.withValues(
                              alpha: 0.25,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.timer_outlined,
                            color: AppColors.primary,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Tutup Sementara',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        Switch(
                          key: const ValueKey('temp_close_switch'),
                          value: _tempCloseEnabled,
                          onChanged: _presenter.setTemporaryCloseEnabled,
                          activeThumbColor: AppColors.primary,
                          activeTrackColor: AppColors.primaryLight,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Aktifkan untuk menghentikan pesanan masuk sementara. Opsi durasi akan muncul setelah diaktifkan.',
                    style: TextStyle(
                      color: AppColors.textGrey,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                  if (_tempCloseEnabled) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: ['30 Menit', '1 Jam', '2 Jam'].map((opt) {
                        final isSelected = _tempCloseOption == opt;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: GestureDetector(
                              onTap: () =>
                                  _presenter.setTemporaryCloseOption(opt),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.primaryLight.withValues(
                                          alpha: 0.28,
                                        )
                                      : AppColors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.divider,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    opt,
                                    style: TextStyle(
                                      color: isSelected
                                          ? AppColors.primary
                                          : AppColors.textGrey,
                                      fontWeight: isSelected
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Regular schedule
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Jadwal Reguler',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const Text(
                    'Atur jam buka dan tutup untuk setiap hari',
                    style: TextStyle(color: AppColors.textGrey, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  ..._schedules.map((s) => _buildDayRow(context, s)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _presenter.save,
              child: const Text('Simpan Pengaturan'),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildDayRow(BuildContext context, OperatingDayModel schedule) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(
              schedule.day,
              style: TextStyle(
                fontSize: 14,
                color: schedule.isOpen
                    ? AppColors.textDark
                    : AppColors.textGrey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (schedule.isOpen) ...[
            Expanded(
              child: GestureDetector(
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: _parseTime(schedule.openTime),
                  );
                  if (picked != null) {
                    _presenter.setOpenTime(schedule.day, _formatTime(picked));
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.inputBorder),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      schedule.openTime,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text('–', style: TextStyle(color: AppColors.textGrey)),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: _parseTime(schedule.closeTime),
                  );
                  if (picked != null) {
                    _presenter.setCloseTime(schedule.day, _formatTime(picked));
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.inputBorder),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      schedule.closeTime,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
              ),
            ),
          ] else
            Expanded(
              child: Text(
                'Tutup',
                style: TextStyle(color: AppColors.textGrey, fontSize: 13),
              ),
            ),
          const SizedBox(width: 10),
          SizedBox(
            height: 28,
            child: FittedBox(
              fit: BoxFit.contain,
              child: Switch(
                value: schedule.isOpen,
                onChanged: (_) => _presenter.toggleDay(schedule.day),
                activeThumbColor: AppColors.primary,
                activeTrackColor: AppColors.primaryLight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

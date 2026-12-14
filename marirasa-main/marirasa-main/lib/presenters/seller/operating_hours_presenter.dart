import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/models/operating_day_model.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class OperatingHoursView {
  void showOperatingHours({
    required bool storeOpen,
    required bool temporaryCloseEnabled,
    required String temporaryCloseOption,
    required List<OperatingDayModel> schedules,
  });
  void onSaveSuccess();
  void onSaveError(String message);
}

class OperatingHoursPresenter extends BasePresenter<OperatingHoursView> {
  final SellerRepository _sellerRepo;
  static const _days = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  static const _defaultSchedules = [
    ('08:00', '20:00'),
    ('08:00', '20:00'),
    ('08:00', '20:00'),
    ('08:00', '20:00'),
    ('08:00', '21:00'),
    ('09:00', '21:00'),
    ('08:00', '20:00'),
  ];

  bool _storeOpen = true;
  bool _temporaryCloseEnabled = false;
  String _temporaryCloseOption = '1 Jam';
  List<OperatingDayModel> _schedules = [];

  OperatingHoursPresenter({SellerRepository? sellerRepo})
    : _sellerRepo = sellerRepo ?? SellerRepository();

  void load() {
    final profile = _sellerRepo.getStoreProfile();
    final activeTempClose =
        profile.temporaryCloseUntil != null &&
        profile.temporaryCloseUntil!.isAfter(DateTime.now());
    _temporaryCloseEnabled = activeTempClose;
    _storeOpen = activeTempClose ? false : profile.isOpen;
    _temporaryCloseOption = profile.temporaryCloseDuration ?? '1 Jam';
    _schedules = [
      for (var index = 0; index < _days.length; index++)
        _scheduleFromStoredValue(
          _days[index],
          _defaultSchedules[index],
          profile.operatingHours[_days[index]],
        ),
    ];
    _showState();
  }

  OperatingDayModel _scheduleFromStoredValue(
    String day,
    (String, String) defaults,
    String? stored,
  ) {
    if (stored == null || stored.trim().isEmpty) {
      return OperatingDayModel(
        day: day,
        isOpen: day != 'Minggu',
        openTime: defaults.$1,
        closeTime: defaults.$2,
      );
    }
    if (stored.toLowerCase() == 'tutup') {
      return OperatingDayModel(
        day: day,
        isOpen: false,
        openTime: defaults.$1,
        closeTime: defaults.$2,
      );
    }
    final matches = RegExp(r'(\d{1,2}):(\d{2})').allMatches(stored).toList();
    if (matches.length < 2) {
      return OperatingDayModel(
        day: day,
        isOpen: true,
        openTime: defaults.$1,
        closeTime: defaults.$2,
      );
    }
    String formatted(RegExpMatch match) =>
        '${match.group(1)!.padLeft(2, '0')}:${match.group(2)}';
    return OperatingDayModel(
      day: day,
      isOpen: true,
      openTime: formatted(matches[0]),
      closeTime: formatted(matches[1]),
    );
  }

  void setStoreOpen(bool value) {
    _storeOpen = value;
    if (value) {
      _temporaryCloseEnabled = false;
    }
    _showState();
  }

  void setTemporaryCloseEnabled(bool value) {
    _temporaryCloseEnabled = value;
    if (value) {
      _storeOpen = false;
    }
    _showState();
  }

  void setTemporaryCloseOption(String value) {
    _temporaryCloseOption = value;
    _showState();
  }

  void toggleDay(String day) {
    final index = _schedules.indexWhere((schedule) => schedule.day == day);
    if (index < 0) return;
    _schedules[index] = _schedules[index].copyWith(
      isOpen: !_schedules[index].isOpen,
    );
    _showState();
  }

  void setOpenTime(String day, String value) =>
      _updateDay(day, (schedule) => schedule.copyWith(openTime: value));

  void setCloseTime(String day, String value) =>
      _updateDay(day, (schedule) => schedule.copyWith(closeTime: value));

  void _updateDay(
    String day,
    OperatingDayModel Function(OperatingDayModel) update,
  ) {
    final index = _schedules.indexWhere((schedule) => schedule.day == day);
    if (index < 0) return;
    _schedules[index] = update(_schedules[index]);
    _showState();
  }

  Future<void> save() async {
    try {
      final profile = _sellerRepo.getStoreProfile();
      if (_temporaryCloseEnabled) {
        final duration = switch (_temporaryCloseOption) {
          '30 Menit' => const Duration(minutes: 30),
          '2 Jam' => const Duration(hours: 2),
          _ => const Duration(hours: 1),
        };
        profile
          ..isOpen = false
          ..temporaryCloseUntil = DateTime.now().add(duration)
          ..temporaryCloseDuration = _temporaryCloseOption;
      } else {
        profile
          ..isOpen = _storeOpen
          ..temporaryCloseUntil = null
          ..temporaryCloseDuration = null;
      }
      profile.operatingHours = {
        for (final schedule in _schedules)
          schedule.day: schedule.isOpen
              ? '${schedule.openTime} - ${schedule.closeTime}'
              : 'Tutup',
      };
      await _sellerRepo.updateStoreProfile(profile);
      view?.onSaveSuccess();
    } catch (_) {
      view?.onSaveError('Gagal menyimpan jam operasional');
    }
  }

  void _showState() => view?.showOperatingHours(
    storeOpen: _storeOpen,
    temporaryCloseEnabled: _temporaryCloseEnabled,
    temporaryCloseOption: _temporaryCloseOption,
    schedules: List.unmodifiable(_schedules),
  );
}

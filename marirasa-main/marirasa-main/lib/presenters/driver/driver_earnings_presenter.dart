import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/models/driver_models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class DriverEarningsView {
  void showLoading();
  void hideLoading();
  void showPeriods(List<String> periods, String selectedPeriod);
  void showReport(DriverEarningsReport report);
  void showMessage(String message, {bool isError = false});
}

class DriverEarningsPresenter extends BasePresenter<DriverEarningsView> {
  final DriverRepository _driverRepo;
  final List<String> periods = ['Hari Ini', 'Minggu Ini', 'Bulan Ini'];
  int selectedPeriodIndex = 0;

  DriverEarningsPresenter({DriverRepository? driverRepo})
    : _driverRepo = driverRepo ?? DriverRepository() {
    _driverRepo.deliveriesNotifier.addListener(_onDataChanged);
    _driverRepo.profileNotifier.addListener(_onDataChanged);
  }

  void _onDataChanged() => loadReport(showLoading: false, syncRemote: false);

  Future<void> loadReport({
    bool showLoading = true,
    bool syncRemote = true,
  }) async {
    if (showLoading) view?.showLoading();
    try {
      final period = periods[selectedPeriodIndex];
      final report = await _driverRepo.getEarningsReport(
        period,
        syncRemote: syncRemote,
      );
      if (showLoading) view?.hideLoading();
      view?.showPeriods(periods, period);
      view?.showReport(report);
    } catch (_) {
      if (showLoading) view?.hideLoading();
      view?.showMessage('Gagal memuat laporan pendapatan', isError: true);
    }
  }

  void onPeriodChanged(int index) {
    selectedPeriodIndex = index;
    loadReport(syncRemote: false);
  }

  Future<bool> withdraw({
    required double amount,
    required String destination,
  }) async {
    if (amount <= 0) {
      view?.showMessage('Nominal penarikan tidak valid', isError: true);
      return false;
    }
    if (destination.trim().isEmpty) {
      view?.showMessage('Tujuan transfer wajib diisi', isError: true);
      return false;
    }
    final ok = await _driverRepo.withdrawBalance(
      amount: amount,
      destination: destination,
    );
    if (ok) {
      view?.showMessage('Penarikan saldo berhasil diproses');
      await loadReport();
      return true;
    } else {
      view?.showMessage(
        'Saldo tidak mencukupi untuk nominal tersebut',
        isError: true,
      );
      return false;
    }
  }

  @override
  void detachView() {
    _driverRepo.deliveriesNotifier.removeListener(_onDataChanged);
    _driverRepo.profileNotifier.removeListener(_onDataChanged);
    super.detachView();
  }
}

import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/models/models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class ReportsView {
  void showLoading();
  void hideLoading();
  void showReportData(SellerSalesReport report);
  void showPeriods(List<String> periods, String selectedPeriod);
  void showPayoutInfo({
    required double balance,
    required List<Map<String, dynamic>> payouts,
  });
  void showError(String message);
  void showPayoutSuccess(String message);
}

class ReportsPresenter extends BasePresenter<ReportsView> {
  final SellerRepository _sellerRepo;
  final List<String> periods = [
    'Hari Ini',
    'Minggu Ini',
    'Bulan Ini',
    'Pilih Tanggal',
  ];
  String selectedPeriod = 'Hari Ini';

  ReportsPresenter({SellerRepository? sellerRepo})
    : _sellerRepo = sellerRepo ?? SellerRepository();

  Future<void> loadReport({bool showLoading = true}) async {
    if (showLoading) view?.showLoading();
    try {
      final report = await _sellerRepo.getSalesReport(selectedPeriod);
      final balance = await _sellerRepo.getWithdrawableBalance();
      final payouts = await _sellerRepo.getPayoutHistory();
      if (showLoading) view?.hideLoading();
      view?.showPeriods(periods, selectedPeriod);
      view?.showReportData(report);
      view?.showPayoutInfo(balance: balance, payouts: payouts);
    } catch (_) {
      if (showLoading) view?.hideLoading();
      view?.showError('Gagal memuat laporan penjualan');
    }
  }

  void onPeriodSelected(String period) {
    selectedPeriod = period;
    loadReport();
  }

  Future<bool> requestPayout({
    required double amount,
    required String destination,
  }) async {
    if (amount <= 0) {
      view?.showError('Nominal pencairan tidak valid');
      return false;
    }
    if (destination.trim().isEmpty) {
      view?.showError('Tujuan pencairan wajib diisi');
      return false;
    }
    final ok = await _sellerRepo.requestPayout(
      amount: amount,
      destination: destination,
    );
    if (ok) {
      view?.showPayoutSuccess('Pengajuan pencairan dana berhasil diproses');
      await loadReport();
      return true;
    }
    view?.showError('Saldo toko tidak mencukupi untuk nominal tersebut');
    return false;
  }
}

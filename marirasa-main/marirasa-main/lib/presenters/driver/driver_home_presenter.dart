import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/models/driver_models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class DriverHomeView {
  void showLoading();
  void hideLoading();
  void showDashboardData(DriverDashboardSummary summary);
  void showMessage(String message, {bool isError = false});
  void openDeliveryDetail(String orderId);
  void navigateToOrders();
}

class DriverHomePresenter extends BasePresenter<DriverHomeView> {
  final DriverRepository _driverRepo;

  DriverHomePresenter({DriverRepository? driverRepo})
    : _driverRepo = driverRepo ?? DriverRepository() {
    _driverRepo.deliveriesNotifier.addListener(_onDataChanged);
    _driverRepo.profileNotifier.addListener(_onDataChanged);
  }

  void _onDataChanged() {
    loadDashboard(showLoading: false, syncRemote: false);
  }

  Future<void> loadDashboard({
    bool showLoading = true,
    bool syncRemote = true,
    bool forceSync = false,
  }) async {
    if (showLoading) view?.showLoading();
    try {
      final summary = await _driverRepo.getDashboardSummary(
        syncRemote: syncRemote,
        forceSync: forceSync,
      );
      if (showLoading) view?.hideLoading();
      view?.showDashboardData(summary);
    } catch (_) {
      if (showLoading) view?.hideLoading();
      view?.showMessage('Gagal memuat beranda kurir', isError: true);
    }
  }

  Future<void> toggleOnline(bool isOnline) async {
    await _driverRepo.toggleOnlineStatus(isOnline);
    view?.showMessage(
      isOnline
          ? 'Status Anda kini Online — siap menerima orderan'
          : 'Status Anda kini Offline',
    );
    await loadDashboard();
  }

  Future<void> acceptOrder(String orderId) async {
    final profile = _driverRepo.getDriverProfile();
    if (!profile.isOnline) {
      view?.showMessage(
        'Aktifkan status Online terlebih dahulu untuk mengambil order',
        isError: true,
      );
      return;
    }
    final accepted = await _driverRepo.acceptDelivery(orderId);
    if (accepted) {
      view?.showMessage('Order diterima! Segera menuju ke toko.');
      await loadDashboard();
      view?.openDeliveryDetail(orderId);
    } else {
      view?.showMessage('Order sudah diambil atau tidak tersedia', isError: true);
    }
  }

  void openOrdersTab() => view?.navigateToOrders();

  @override
  void detachView() {
    _driverRepo.deliveriesNotifier.removeListener(_onDataChanged);
    _driverRepo.profileNotifier.removeListener(_onDataChanged);
    super.detachView();
  }
}

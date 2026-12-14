import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/models/driver_models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class DriverOrdersView {
  void showLoading();
  void hideLoading();
  void showOrders({
    required List<DeliveryOrderModel> available,
    required List<DeliveryOrderModel> active,
    required List<DeliveryOrderModel> completed,
  });
  void showMessage(String message, {bool isError = false});
  void openDeliveryDetail(String orderId);
}

class DriverOrdersPresenter extends BasePresenter<DriverOrdersView> {
  final DriverRepository _driverRepo;
  int selectedTabIndex = 0;

  DriverOrdersPresenter({DriverRepository? driverRepo})
    : _driverRepo = driverRepo ?? DriverRepository() {
    _driverRepo.deliveriesNotifier.addListener(_onDeliveriesChanged);
  }

  void _onDeliveriesChanged() =>
      loadOrders(showLoading: false, syncRemote: false);

  Future<void> loadOrders({
    bool showLoading = true,
    bool syncRemote = true,
    bool forceSync = false,
  }) async {
    if (showLoading) view?.showLoading();
    try {
      final available = await _driverRepo.getAvailableDeliveries(
        syncRemote: syncRemote,
        forceSync: forceSync,
      );
      final active = await _driverRepo.getActiveDeliveries(
        syncRemote: false,
      );
      final completed = await _driverRepo.getCompletedDeliveries(
        syncRemote: false,
      );
      if (showLoading) view?.hideLoading();
      view?.showOrders(
        available: available,
        active: active,
        completed: completed,
      );
    } catch (_) {
      if (showLoading) view?.hideLoading();
    }
  }

  void onTabChanged(int index) {
    selectedTabIndex = index;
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
    final ok = await _driverRepo.acceptDelivery(orderId);
    if (ok) {
      view?.showMessage('Order diterima! Menuju toko untuk penjemputan.');
      await loadOrders();
      view?.openDeliveryDetail(orderId);
    } else {
      view?.showMessage('Order sudah diambil atau tidak tersedia', isError: true);
    }
  }

  Future<void> markPickedUp(String orderId) async {
    final ok = await _driverRepo.markPickedUp(orderId);
    if (ok) {
      view?.showMessage('Pesanan diambil! Segera antar ke alamat pelanggan.');
      await loadOrders();
    }
  }

  Future<void> completeDelivery(String orderId, {String note = ''}) async {
    final ok = await _driverRepo.completeDelivery(orderId, deliveryNote: note);
    if (ok) {
      view?.showMessage('Pengantaran selesai! Ongkir masuk ke dompet kurir.');
      await loadOrders();
    }
  }

  @override
  void detachView() {
    _driverRepo.deliveriesNotifier.removeListener(_onDeliveriesChanged);
    super.detachView();
  }
}

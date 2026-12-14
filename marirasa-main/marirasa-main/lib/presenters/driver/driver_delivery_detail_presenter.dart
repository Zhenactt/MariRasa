import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/models/driver_models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class DriverDeliveryDetailView {
  void showLoading();
  void hideLoading();
  void showDelivery(DeliveryOrderModel? delivery);
  void showMessage(String message, {bool isError = false});
}

class DriverDeliveryDetailPresenter
    extends BasePresenter<DriverDeliveryDetailView> {
  final DriverRepository _driverRepo;
  final String orderId;

  DriverDeliveryDetailPresenter({
    required this.orderId,
    DriverRepository? driverRepo,
  }) : _driverRepo = driverRepo ?? DriverRepository() {
    _driverRepo.deliveriesNotifier.addListener(_onDeliveriesChanged);
  }

  void _onDeliveriesChanged() =>
      loadDetail(showLoading: false, syncRemote: false);

  Future<void> loadDetail({
    bool showLoading = true,
    bool syncRemote = false,
  }) async {
    if (showLoading) view?.showLoading();
    final delivery = await _driverRepo.getDeliveryByOrderId(
      orderId,
      syncRemote: syncRemote,
    );
    if (showLoading) view?.hideLoading();
    view?.showDelivery(delivery);
  }

  Future<void> acceptOrder() async {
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
      view?.showMessage('Order diterima! Silakan menuju ke toko.');
      await loadDetail();
    } else {
      view?.showMessage('Order tidak lagi tersedia', isError: true);
    }
  }

  Future<void> markPickedUp() async {
    final ok = await _driverRepo.markPickedUp(orderId);
    if (ok) {
      view?.showMessage('Pesanan telah diambil dari toko.');
      await loadDetail();
    }
  }

  Future<void> releaseOrder() async {
    final ok = await _driverRepo.releaseDelivery(orderId);
    if (ok) {
      view?.showMessage('Pengambilan order dibatalkan dan dikembalikan ke antrean.');
      await loadDetail();
    } else {
      view?.showMessage('Order tidak dapat dibatalkan saat ini', isError: true);
    }
  }

  Future<void> completeDelivery({String note = ''}) async {
    final delivery = await _driverRepo.getDeliveryByOrderId(orderId);
    final ok = await _driverRepo.completeDelivery(orderId, deliveryNote: note);
    if (ok) {
      final fee = delivery?.deliveryFee.toInt() ?? 0;
      view?.showMessage('Pengantaran selesai! +Rp $fee ditambahkan ke saldo.');
      await loadDetail();
    }
  }

  @override
  void detachView() {
    _driverRepo.deliveriesNotifier.removeListener(_onDeliveriesChanged);
    super.detachView();
  }
}

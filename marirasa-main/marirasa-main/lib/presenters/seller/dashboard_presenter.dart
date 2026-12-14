import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/models/models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class DashboardView {
  void showLoading();
  void hideLoading();
  void showDashboardData(SellerDashboardSummary summary);
  void showError(String message);
  void navigateToOrders();
}

class DashboardPresenter extends BasePresenter<DashboardView> {
  final SellerRepository _sellerRepo;

  DashboardPresenter({SellerRepository? sellerRepo})
    : _sellerRepo = sellerRepo ?? SellerRepository() {
    _sellerRepo.ordersNotifier.addListener(_onOrdersChanged);
  }

  void _onOrdersChanged() =>
      loadDashboard(showLoading: false, syncRemote: false);

  @override
  void detachView() {
    _sellerRepo.ordersNotifier.removeListener(_onOrdersChanged);
    super.detachView();
  }

  Future<void> loadDashboard({
    bool showLoading = true,
    bool syncRemote = true,
  }) async {
    if (showLoading) view?.showLoading();
    try {
      final summary = await _sellerRepo.getDashboardSummary(
        syncRemote: syncRemote,
      );
      if (showLoading) view?.hideLoading();
      view?.showDashboardData(summary);
    } catch (_) {
      if (showLoading) view?.hideLoading();
      view?.showError('Gagal memuat data dashboard');
    }
  }

  Future<void> acceptRecentOrder(String orderId) async {
    await _sellerRepo.updateOrderStatus(orderId, 'Diproses');
  }

  void openOrders() => view?.navigateToOrders();
}

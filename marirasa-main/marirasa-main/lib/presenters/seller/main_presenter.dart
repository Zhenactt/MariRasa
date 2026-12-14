import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class SellerMainView {
  void showSelectedTab(int index);
  void updateOrdersBadge(int count);
}

class SellerMainPresenter extends BasePresenter<SellerMainView> {
  static const tabCount = 5;
  final SellerRepository _sellerRepo;
  int selectedTab = 0;

  SellerMainPresenter({SellerRepository? sellerRepo})
    : _sellerRepo = sellerRepo ?? SellerRepository() {
    _sellerRepo.ordersNotifier.addListener(_refreshBadge);
  }

  Future<void> initialize() async {
    await _sellerRepo.initialize();
    _refreshBadge();
  }

  void _refreshBadge() {
    view?.updateOrdersBadge(_sellerRepo.getActiveOrderCount());
  }

  void selectTab(int index) {
    if (index < 0 || index >= tabCount) return;
    selectedTab = index;
    view?.showSelectedTab(selectedTab);
  }

  void openOrders() => selectTab(1);

  @override
  void detachView() {
    _sellerRepo.ordersNotifier.removeListener(_refreshBadge);
    super.detachView();
  }
}

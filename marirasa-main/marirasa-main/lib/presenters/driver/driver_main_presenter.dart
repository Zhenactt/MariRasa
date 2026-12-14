import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class DriverMainView {
  void showSelectedTab(int index);
  void updateOrdersBadge(int count);
  void updateChatBadge(int count);
}

class DriverMainPresenter extends BasePresenter<DriverMainView> {
  final DriverRepository _driverRepo;
  int currentIndex = 0;

  DriverMainPresenter({DriverRepository? driverRepo, int initialIndex = 0})
    : _driverRepo = driverRepo ?? DriverRepository(),
      currentIndex = initialIndex {
    _driverRepo.deliveriesNotifier.addListener(_refreshBadge);
    _driverRepo.chatNotifier.addListener(_refreshBadge);
  }

  Future<void> initialize() async {
    await _driverRepo.initialize();
    await _refreshBadge();
  }

  Future<void> _refreshBadge() async {
    final available = await _driverRepo.getAvailableDeliveries();
    final active = await _driverRepo.getActiveDeliveries();
    view?.updateOrdersBadge(available.length + active.length);
    view?.updateChatBadge(_driverRepo.getTotalUnreadChatCountSync());
  }

  void selectTab(int index) {
    currentIndex = index;
    view?.showSelectedTab(index);
  }

  void openOrders() => selectTab(1);

  void openChat() => selectTab(2);

  @override
  void detachView() {
    _driverRepo.deliveriesNotifier.removeListener(_refreshBadge);
    _driverRepo.chatNotifier.removeListener(_refreshBadge);
    super.detachView();
  }
}

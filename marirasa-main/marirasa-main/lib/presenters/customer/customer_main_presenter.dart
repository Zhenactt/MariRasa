import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class CustomerMainView {
  void showCartCount(int count);
  void showSelectedTab(int index);
  void openCheckout(StoreModel store);
  void openStore(StoreModel store);
}

class CustomerMainPresenter extends BasePresenter<CustomerMainView> {
  final CustomerRepository _customerRepo;
  int selectedTab;

  CustomerMainPresenter({int initialTab = 0, CustomerRepository? customerRepo})
    : selectedTab = initialTab.clamp(0, 4).toInt(),
      _customerRepo = customerRepo ?? CustomerRepository() {
    _customerRepo.cartCountNotifier.addListener(_onCartChanged);
  }

  void initialize() {
    _onCartChanged();
    view?.showSelectedTab(selectedTab);
  }

  void selectTab(int index) {
    if (index < 0 || index >= 5 || index == 2) return;
    selectedTab = index;
    view?.showSelectedTab(selectedTab);
  }

  void _onCartChanged() => view?.showCartCount(_customerRepo.cartCount);

  Future<void> onCartPressed() async {
    final items = _customerRepo.cartItems;
    if (items.isNotEmpty) {
      final store =
          _customerRepo.cartStore ?? await _customerRepo.getDefaultStore();
      if (store != null) view?.openCheckout(store);
      return;
    }
    final store = await _customerRepo.getDefaultStore();
    if (store != null) view?.openStore(store);
  }

  @override
  void detachView() {
    _customerRepo.cartCountNotifier.removeListener(_onCartChanged);
    super.detachView();
  }
}

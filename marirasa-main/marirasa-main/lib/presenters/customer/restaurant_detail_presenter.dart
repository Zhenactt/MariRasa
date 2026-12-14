import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class RestaurantDetailView {
  void showLoading();
  void hideLoading();
  void showStoreDetail(StoreModel store);
  void showPopularProducts(List<ProductItemModel> products);
  void showRecommendedProducts(List<ProductItemModel> products);
  void updateCart(int count, double total, List<CartItemModel> items);
}

class RestaurantDetailPresenter extends BasePresenter<RestaurantDetailView> {
  final CustomerRepository _customerRepo;
  final StoreModel store;

  RestaurantDetailPresenter({
    required this.store,
    CustomerRepository? customerRepo,
  }) : _customerRepo = customerRepo ?? CustomerRepository();

  Future<void> loadDetails({bool showLoading = true}) async {
    if (showLoading) view?.showLoading();
    view?.showStoreDetail(store);
    final products = await _customerRepo.getProductsForStore(store.id);
    if (showLoading) view?.hideLoading();
    view?.showPopularProducts(products);
    view?.showRecommendedProducts(
      await _customerRepo.getSuggestedProducts(storeId: store.id, limit: 4),
    );
    _syncCartWithRepo();
  }

  bool addToCart(
    ProductItemModel item, {
    int quantity = 1,
    String notes = '',
  }) {
    final added = _customerRepo.addToCart(
      store,
      item,
      quantity: quantity,
      notes: notes,
    );
    _syncCartWithRepo();
    return added;
  }

  void _syncCartWithRepo() {
    final count = _customerRepo.cartCount;
    final total = _customerRepo.cartTotal;
    final items = _customerRepo.cartItems;
    view?.updateCart(count, total, items);
  }
}

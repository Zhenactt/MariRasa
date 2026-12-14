import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class ItemDetailView {
  void showItemControls({required int quantity, required bool isFavorite});
  void onItemAdded({
    required String message,
    required StoreModel store,
    required ProductItemModel product,
  });
}

class ItemDetailPresenter extends BasePresenter<ItemDetailView> {
  final CustomerRepository _customerRepo;
  final StoreModel store;
  final ProductItemModel product;
  int quantity = 1;
  bool isFavorite = false;

  ItemDetailPresenter({
    required this.store,
    required this.product,
    CustomerRepository? customerRepo,
  }) : _customerRepo = customerRepo ?? CustomerRepository();

  void initialize() => _showState();

  void increaseQuantity() {
    quantity++;
    _showState();
  }

  void decreaseQuantity() {
    if (quantity <= 1) return;
    quantity--;
    _showState();
  }

  void toggleFavorite() {
    isFavorite = !isFavorite;
    _showState();
  }

  void _showState() =>
      view?.showItemControls(quantity: quantity, isFavorite: isFavorite);

  void addToCart(String notes) {
    if (!product.isAvailable) return;
    product.quantity = quantity;
    product.notes = notes;
    final added = _customerRepo.addToCart(
      store,
      product,
      quantity: quantity,
      notes: notes,
    );
    if (!added) return;
    view?.onItemAdded(
      message: product.isPreOrder
          ? '${product.name} (Pre-Order) ditambahkan ke keranjang'
          : '${product.name} ditambahkan ke keranjang',
      store: store,
      product: product,
    );
  }
}

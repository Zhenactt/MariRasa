import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class DeliveryCheckoutView {
  void showOrderSummary({
    required List<CartItemModel> items,
    required int totalQuantity,
    required double subtotal,
    required double shippingFee,
    required double total,
    required String paymentMethod,
    required double availableBalance,
    required int availableCoins,
  });
  void showSuggestedProducts(List<ProductItemModel> products);
  void onOrderPlaced(CustomerOrderModel order);
  void onCartEmpty();
  void onError(String message);
}

class DeliveryCheckoutPresenter extends BasePresenter<DeliveryCheckoutView> {
  final CustomerRepository _customerRepo;
  final StoreModel store;
  double get baseShippingFee => store.distanceKm <= 3.0 ? 8000.0 : 10000.0;
  bool get hasFreeShipping => store.tags.contains('Pengiriman gratis');
  double get shippingFee => hasFreeShipping ? 0.0 : baseShippingFee;
  String paymentMethod = 'Saldoku';
  bool _isSubmitting = false;

  DeliveryCheckoutPresenter({
    required this.store,
    ProductItemModel? item,
    int initialQuantity = 1,
    CustomerRepository? customerRepo,
  }) : _customerRepo = customerRepo ?? CustomerRepository() {
    // If cart is empty and a specific item is provided, add it
    if (_customerRepo.cartItems.isEmpty && item != null) {
      _customerRepo.addToCart(
        store,
        item,
        quantity: initialQuantity > 0 ? initialQuantity : 1,
      );
    }
    _customerRepo.walletNotifier.addListener(_onWalletChanged);
  }

  void _onWalletChanged() => _updateSummary();

  Future<void> init() async {
    await _customerRepo.activateForCurrentUser();
    _updateSummary();
    view?.showSuggestedProducts(
      await _customerRepo.getSuggestedProducts(storeId: store.id, limit: 2),
    );
  }

  List<CartItemModel> get cartItems => _customerRepo.cartItems;

  Future<bool> topUpBalance(double amount) => _customerRepo.topUpWallet(amount);

  void incrementItem(String productId) {
    final item = _customerRepo.cartItems.firstWhere(
      (i) => i.product.id == productId,
      orElse: () => _customerRepo.cartItems.first,
    );
    _customerRepo.updateCartItemQuantity(productId, item.quantity + 1);
    _updateSummary();
  }

  void decrementItem(String productId) {
    final item = _customerRepo.cartItems.firstWhere(
      (i) => i.product.id == productId,
      orElse: () => _customerRepo.cartItems.first,
    );
    _customerRepo.updateCartItemQuantity(productId, item.quantity - 1);
    if (_customerRepo.cartItems.isEmpty) {
      view?.onCartEmpty();
    } else {
      _updateSummary();
    }
  }

  void addExtraItem(ProductItemModel product) {
    _customerRepo.addToCart(store, product, quantity: 1);
    _updateSummary();
    _customerRepo.getSuggestedProducts(storeId: store.id, limit: 2).then((
      products,
    ) {
      view?.showSuggestedProducts(products);
    });
  }

  void updateItemNotes(String productId, String notes) {
    _customerRepo.updateCartItemNotes(productId, notes);
    _updateSummary();
  }

  void setPaymentMethod(String method) {
    paymentMethod = method;
    _updateSummary();
  }

  void _updateSummary() {
    final items = _customerRepo.cartItems;
    final totalQty = _customerRepo.cartCount;
    final subtotal = _customerRepo.cartTotal;
    final total = subtotal + shippingFee;
    final wallet = _customerRepo.getWalletInfo();

    view?.showOrderSummary(
      items: items,
      totalQuantity: totalQty,
      subtotal: subtotal,
      shippingFee: shippingFee,
      total: total,
      paymentMethod: paymentMethod,
      availableBalance: wallet.balance,
      availableCoins: wallet.coins,
    );
  }

  Future<void> submitOrder({required String address}) async {
    if (_isSubmitting) return;
    _isSubmitting = true;
    try {
      if (_customerRepo.cartItems.isEmpty) {
        view?.onError('Keranjang belanja kosong');
        return;
      }
      final order = await _customerRepo.createOrderFromCart(
        address: address,
        paymentMethod: paymentMethod,
        deliveryFee: shippingFee,
      );
      view?.onOrderPlaced(order);
    } on InsufficientWalletBalanceException {
      view?.onError(
        paymentMethod == 'Koin'
            ? 'Koin tidak cukup untuk membayar pesanan ini. Pilih metode pembayaran lain.'
            : 'Saldo tidak cukup untuk membayar pesanan ini. Pilih metode pembayaran lain atau isi saldo.',
      );
    } on OrderValidationException catch (e) {
      view?.onError(e.message);
    } catch (_) {
      view?.onError('Gagal memproses pesanan');
    } finally {
      _isSubmitting = false;
    }
  }

  @override
  void detachView() {
    _customerRepo.walletNotifier.removeListener(_onWalletChanged);
    super.detachView();
  }
}

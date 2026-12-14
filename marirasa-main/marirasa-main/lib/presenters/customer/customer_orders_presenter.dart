import 'dart:async';

import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class CustomerOrdersView {
  void showLoading();
  void hideLoading();
  void showActiveOrders(List<CustomerOrderModel> orders);
  void showHistoryOrders(List<CustomerOrderModel> orders);
  void onOrderCompletedSuccess(String message);
  void onReorderSuccess(CustomerOrderModel order, StoreModel store);
  void onReviewSubmitted(String message);
}

class CustomerOrdersPresenter extends BasePresenter<CustomerOrdersView> {
  final CustomerRepository _customerRepo;
  final StreamController<int> _ordersChanged =
      StreamController<int>.broadcast();
  Stream<int> get ordersChanged => _ordersChanged.stream;
  int _changeVersion = 0;
  List<CustomerOrderModel> _activeOrders = [];
  List<CustomerOrderModel> _historyOrders = [];

  CustomerOrdersPresenter({CustomerRepository? customerRepo})
    : _customerRepo = customerRepo ?? CustomerRepository() {
    // Listen for status updates pushed from SellerRepository
    _customerRepo.ordersNotifier.addListener(_onOrdersChanged);
  }

  void _onOrdersChanged() {
    unawaited(_refreshOrdersAndNotify());
  }

  Future<void> _refreshOrdersAndNotify() async {
    await loadOrders(showLoading: false, syncRemote: false);
    if (!_ordersChanged.isClosed) {
      _ordersChanged.add(++_changeVersion);
    }
  }

  @override
  void detachView() {
    _customerRepo.ordersNotifier.removeListener(_onOrdersChanged);
    super.detachView();
    _ordersChanged.close();
  }

  Future<void> loadOrders({
    bool showLoading = true,
    bool syncRemote = true,
  }) async {
    if (showLoading) view?.showLoading();
    try {
      final active = await _customerRepo.getActiveOrders(
        syncRemote: syncRemote,
      );
      final history = await _customerRepo.getHistoryOrders(
        syncRemote: syncRemote,
      );
      _activeOrders = active;
      _historyOrders = history;
      if (showLoading) view?.hideLoading();
      view?.showActiveOrders(active);
      view?.showHistoryOrders(history);
    } catch (_) {
      if (showLoading) view?.hideLoading();
    }
  }

  Future<void> completeOrder(String orderId) async {
    await _customerRepo.completeOrder(orderId);
    await loadOrders();
    view?.onOrderCompletedSuccess(
      'Pesanan telah selesai! Terima kasih telah berbelanja di MariRasa.',
    );
  }

  Future<void> reorder(CustomerOrderModel order) async {
    await _customerRepo.reorder(order);
    final store =
        _customerRepo.cartStore ?? await _customerRepo.getDefaultStore();
    if (store != null) view?.onReorderSuccess(order, store);
  }

  bool hasReviewedOrder(String orderId) =>
      _customerRepo.hasReviewedOrder(orderId);

  Future<bool> submitReview({
    required CustomerOrderModel order,
    required int rating,
    required String comment,
  }) async {
    final ok = await _customerRepo.submitOrderReview(
      order: order,
      rating: rating,
      comment: comment,
    );
    if (ok) {
      await loadOrders(showLoading: false);
      view?.onReviewSubmitted('Terima kasih atas ulasan dan rating Anda!');
    }
    return ok;
  }

  CustomerOrderModel? findOrder(String orderId) {
    for (final order in [..._activeOrders, ..._historyOrders]) {
      if (order.orderId == orderId) return order;
    }
    return null;
  }
}

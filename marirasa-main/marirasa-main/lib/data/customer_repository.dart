import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ui_marirasa/data/api_client.dart';
import 'package:ui_marirasa/data/auth_repository.dart';
import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/data/local_database.dart';
import 'package:ui_marirasa/data/model_codec.dart';
import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/models/models.dart';

class InsufficientWalletBalanceException implements Exception {
  final double requiredAmount;
  final double availableBalance;

  const InsufficientWalletBalanceException({
    required this.requiredAmount,
    required this.availableBalance,
  });
}

class OrderValidationException implements Exception {
  final String message;

  const OrderValidationException(this.message);
}

class CustomerRepository {
  static final CustomerRepository _instance = CustomerRepository._internal();
  factory CustomerRepository() => _instance;
  CustomerRepository._internal();

  List<StoreModel> _stores = List.from(mockStores);
  List<ProductItemModel> _products = List.from(mockCustomerProducts);
  List<CustomerOrderModel> _activeOrders = List.from(mockActiveOrders);
  List<CustomerOrderModel> _historyOrders = List.from(mockHistoryOrders);
  List<CustomerChatModel> _chats = List.from(mockCustomerChats);
  final Map<String, List<Map<String, dynamic>>> _orderChats = {};
  final Map<String, Set<String>> _deletedOrderMessageKeys = {};
  final Map<String, Map<String, dynamic>> _reviews = {};
  String _customerOwnerId = 'guest';
  Future<void>? _initialization;
  bool _initialized = false;
  bool _syncingOrders = false;

  final ValueNotifier<int> walletNotifier = ValueNotifier<int>(0);
  final ValueNotifier<int> chatsNotifier = ValueNotifier<int>(0);

  Future<void> initialize() {
    if (_initialized) return Future.value();
    return _initialization ??= _loadFromDatabase().then((_) {
      _initialized = true;
    });
  }

  @visibleForTesting
  void resetForTesting() {
    _stores = List.from(mockStores);
    _products = List.from(mockCustomerProducts);
    _activeOrders = List.from(mockActiveOrders);
    _historyOrders = List.from(mockHistoryOrders);
    _chats = List.from(mockCustomerChats);
    _orderChats.clear();
    _deletedOrderMessageKeys.clear();
    _reviews.clear();
    _customerOwnerId = 'guest';
    _walletData = null;
    _cartStore = null;
    _cartItems.clear();
    cartCountNotifier.value = 0;
    _initialization = null;
    _initialized = false;
    _syncingOrders = false;
  }

  Future<void> _loadFromDatabase() async {
    final database = LocalDatabase.instance;
    await database.initialize();
    _customerOwnerId = AuthRepository().currentUser?.id ?? 'guest';
    _activeOrders = _initialActiveOrdersFor(_customerOwnerId);
    _historyOrders = _initialHistoryOrdersFor(_customerOwnerId);
    _chats = _initialChatsFor(_customerOwnerId);
    final stores = await database.readJson('customer.stores');
    final products = await database.readJson('customer.products');
    final activeOrders = await database.readJson(_userDataKey('active_orders'));
    final historyOrders = await database.readJson(
      _userDataKey('history_orders'),
    );
    final chats = await database.readJson(_userDataKey('chats'));
    final cart = await database.readJson(_userDataKey('cart'));
    final wallet = await database.readJson(_userDataKey('wallet'));
    final reviews = await database.readJson('customer.reviews');
    if (reviews is Map) {
      _reviews.clear();
      reviews.forEach((key, value) {
        if (value is Map) {
          _reviews[key.toString()] = Map<String, dynamic>.from(value);
        }
      });
    }
    if (stores is List) {
      _stores = stores
          .map(
            (entry) => ModelCodec.storeFromJson(
              Map<String, dynamic>.from(entry as Map),
            ),
          )
          .toList();
      // Persist seller ownership added by the multi-store upgrade.
      await _persistStores();
    } else {
      await _persistStores();
    }
    if (products is List) {
      _products = products
          .map(
            (entry) => ModelCodec.productFromJson(
              Map<String, dynamic>.from(entry as Map),
            ),
          )
          .toList();
      // Older catalog rows did not contain a storeId. The codec assigns their
      // legacy store and this write completes the one-time migration.
      await _persistProducts();
    } else {
      await _persistProducts();
    }
    if (activeOrders is List) {
      _activeOrders = _decodeCustomerOrders(activeOrders);
    } else {
      await _persistActiveOrders();
    }
    if (historyOrders is List) {
      _historyOrders = _decodeCustomerOrders(historyOrders);
    } else {
      await _persistHistoryOrders();
    }
    final savedOrderChats = await database.readJson(_userDataKey('order_chats'));
    _orderChats.clear();
    if (savedOrderChats is Map) {
      savedOrderChats.forEach((orderId, list) {
        if (list is List) {
          _orderChats[orderId.toString()] = list
              .whereType<Map>()
              .map((entry) => Map<String, dynamic>.from(entry))
              .toList();
        }
      });
    }
    _decodeDeletedChatKeys(
      await database.readJson(_userDataKey('deleted_chat_keys')),
    );
    if (chats is List) {
      _chats = chats
          .map(
            (entry) => ModelCodec.chatFromJson(
              Map<String, dynamic>.from(entry as Map),
            ),
          )
          .toList();
    } else {
      await _persistChats();
    }
    final defaultWallet = _initialWalletFor(_customerOwnerId);
    if (wallet is Map) {
      final savedWallet = Map<String, dynamic>.from(wallet);
      _walletData = CustomerWalletInfo(
        balance:
            (savedWallet['balance'] as num?)?.toDouble() ?? defaultWallet.balance,
        coins: (savedWallet['coins'] as num?)?.toInt() ?? defaultWallet.coins,
        vouchersCount:
            (savedWallet['vouchersCount'] as num?)?.toInt() ??
            defaultWallet.vouchersCount,
      );
    } else {
      _walletData = defaultWallet;
      await _persistWallet();
    }
    if (cart is Map) {
      final savedCart = Map<String, dynamic>.from(cart);
      final store = savedCart['store'];
      _cartStore = store == null
          ? null
          : ModelCodec.storeFromJson(Map<String, dynamic>.from(store as Map));
      _cartItems
        ..clear()
        ..addAll(
          ((savedCart['items'] as List?) ?? const []).map(
            (entry) => ModelCodec.cartItemFromJson(
              Map<String, dynamic>.from(entry as Map),
            ),
          ),
        );
      cartCountNotifier.value = cartCount;
    }
  }

  Future<void> _persistStores() => LocalDatabase.instance.writeJson(
    'customer.stores',
    _stores.map(ModelCodec.storeToJson).toList(),
  );

  Future<void> _persistProducts() => LocalDatabase.instance.writeJson(
    'customer.products',
    _products.map(ModelCodec.productToJson).toList(),
  );

  Future<void> _persistActiveOrders() => LocalDatabase.instance.writeJson(
    _userDataKey('active_orders'),
    _activeOrders.map(ModelCodec.customerOrderToJson).toList(),
  );

  Future<void> _persistHistoryOrders() => LocalDatabase.instance.writeJson(
    _userDataKey('history_orders'),
    _historyOrders.map(ModelCodec.customerOrderToJson).toList(),
  );

  Future<void> _persistChats() => LocalDatabase.instance.writeJson(
    _userDataKey('chats'),
    _chats.map(ModelCodec.chatToJson).toList(),
  );

  Future<void> _persistOrderChats() => LocalDatabase.instance.writeJson(
    _userDataKey('order_chats'),
    _orderChats,
  );

  Future<void> _persistDeletedChatKeys() => LocalDatabase.instance.writeJson(
    _userDataKey('deleted_chat_keys'),
    {
      for (final entry in _deletedOrderMessageKeys.entries)
        entry.key: entry.value.toList(),
    },
  );

  void _decodeDeletedChatKeys(Object? raw) {
    _deletedOrderMessageKeys.clear();
    if (raw is! Map) return;
    raw.forEach((orderId, list) {
      if (list is List) {
        _deletedOrderMessageKeys[orderId.toString()] = list
            .map((e) => e.toString())
            .toSet();
      }
    });
  }

  Future<void> _persistCart() => LocalDatabase.instance.writeJson(
    _userDataKey('cart'),
    {
      'store': _cartStore == null ? null : ModelCodec.storeToJson(_cartStore!),
      'items': _cartItems.map(ModelCodec.cartItemToJson).toList(),
    },
  );

  Future<void> _persistWallet() {
    final wallet = getWalletInfo();
    return LocalDatabase.instance.writeJson(_userDataKey('wallet'), {
      'balance': wallet.balance,
      'coins': wallet.coins,
      'vouchersCount': wallet.vouchersCount,
    });
  }

  String _userDataKey(String name) => 'customer.user.$_customerOwnerId.$name';

  List<CustomerOrderModel> _decodeCustomerOrders(Object? data) => (data as List)
      .map(
        (entry) => ModelCodec.customerOrderFromJson(
          Map<String, dynamic>.from(entry as Map),
        ),
      )
      .toList();

  bool _isDemoCustomer(String ownerId) =>
      ownerId == 'guest' || ownerId == 'usr_001';

  CustomerWalletInfo _initialWalletFor(String ownerId) =>
      _isDemoCustomer(ownerId)
      ? _demoWallet
      : const CustomerWalletInfo(balance: 0, coins: 0, vouchersCount: 0);

  List<CustomerChatModel> _initialChatsFor(String ownerId) =>
      _isDemoCustomer(ownerId)
      ? List.from(mockCustomerChats)
      : <CustomerChatModel>[];

  List<CustomerOrderModel> _initialActiveOrdersFor(String ownerId) =>
      _isDemoCustomer(ownerId)
      ? List.from(mockActiveOrders)
      : <CustomerOrderModel>[];

  List<CustomerOrderModel> _initialHistoryOrdersFor(String ownerId) =>
      _isDemoCustomer(ownerId)
      ? List.from(mockHistoryOrders)
      : <CustomerOrderModel>[];

  Future<void> activateForCurrentUser() async {
    await initialize();
    final nextOwnerId = AuthRepository().currentUser?.id ?? 'guest';
    if (nextOwnerId == _customerOwnerId) return;

    _customerOwnerId = nextOwnerId;
    final database = LocalDatabase.instance;
    final activeOrders = await database.readJson(_userDataKey('active_orders'));
    final historyOrders = await database.readJson(
      _userDataKey('history_orders'),
    );
    final chats = await database.readJson(_userDataKey('chats'));
    final wallet = await database.readJson(_userDataKey('wallet'));
    final cart = await database.readJson(_userDataKey('cart'));
    _activeOrders = activeOrders is List
        ? _decodeCustomerOrders(activeOrders)
        : _initialActiveOrdersFor(nextOwnerId);
    _historyOrders = historyOrders is List
        ? _decodeCustomerOrders(historyOrders)
        : _initialHistoryOrdersFor(nextOwnerId);
    final savedOrderChats = await database.readJson(_userDataKey('order_chats'));
    _orderChats.clear();
    if (savedOrderChats is Map) {
      savedOrderChats.forEach((orderId, list) {
        if (list is List) {
          _orderChats[orderId.toString()] = list
              .whereType<Map>()
              .map((entry) => Map<String, dynamic>.from(entry))
              .toList();
        }
      });
    }
    _decodeDeletedChatKeys(
      await database.readJson(_userDataKey('deleted_chat_keys')),
    );
    _chats = chats is List
        ? chats
              .map(
                (entry) => ModelCodec.chatFromJson(
                  Map<String, dynamic>.from(entry as Map),
                ),
              )
              .toList()
        : _initialChatsFor(nextOwnerId);
    final defaultWallet = _initialWalletFor(nextOwnerId);
    _walletData = wallet is Map
        ? CustomerWalletInfo(
            balance:
                (wallet['balance'] as num?)?.toDouble() ?? defaultWallet.balance,
            coins: (wallet['coins'] as num?)?.toInt() ?? defaultWallet.coins,
            vouchersCount:
                (wallet['vouchersCount'] as num?)?.toInt() ??
                defaultWallet.vouchersCount,
          )
        : defaultWallet;
    _cartStore = null;
    _cartItems.clear();
    if (cart is Map) {
      final savedCart = Map<String, dynamic>.from(cart);
      final store = savedCart['store'];
      _cartStore = store == null
          ? null
          : ModelCodec.storeFromJson(Map<String, dynamic>.from(store as Map));
      _cartItems.addAll(
        ((savedCart['items'] as List?) ?? const []).map(
          (entry) => ModelCodec.cartItemFromJson(
            Map<String, dynamic>.from(entry as Map),
          ),
        ),
      );
    }
    cartCountNotifier.value = cartCount;
    ordersNotifier.value++;
    walletNotifier.value++;
    if (activeOrders is! List) await _persistActiveOrders();
    if (historyOrders is! List) await _persistHistoryOrders();
    if (chats is! List) await _persistChats();
    if (wallet is! Map) await _persistWallet();
    if (cart is! Map) await _persistCart();
    await syncWalletFromRemote();
  }

  final CustomerWalletInfo _demoWallet = const CustomerWalletInfo(
    balance: 125000,
    coins: 3450,
    vouchersCount: 3,
  );
  CustomerWalletInfo? _walletData;

  CustomerWalletInfo getWalletInfo() =>
      _walletData ?? _initialWalletFor(_customerOwnerId);

  Future<void> applyRemoteWallet(Map<String, dynamic> walletJson) async {
    _walletData = CustomerWalletInfo(
      balance: (walletJson['balance'] as num?)?.toDouble() ?? 0,
      coins: (walletJson['coins'] as num?)?.toInt() ?? 0,
      vouchersCount: (walletJson['vouchersCount'] as num?)?.toInt() ?? 0,
    );
    await _persistWallet();
    walletNotifier.value++;
  }

  Future<void> syncWalletFromRemote() async {
    if (!ApiClient.instance.isEnabled || ApiClient.instance.token == null) {
      return;
    }
    final res = await ApiClient.instance.get('/auth/me');
    if (res == null || res['statusCode'] != 200) return;
    final walletJson = (res['data'] as Map<String, dynamic>)['wallet'];
    if (walletJson is Map) {
      await applyRemoteWallet(Map<String, dynamic>.from(walletJson));
    }
  }

  Future<bool> topUpWallet(double amount) async {
    await activateForCurrentUser();
    if (amount <= 0) return false;
    if (ApiClient.instance.isEnabled && ApiClient.instance.token != null) {
      final res = await ApiClient.instance.post('/wallet/topup', {
        'amount': amount,
      });
      if (res != null) {
        if (res['statusCode'] != 200) return false;
        final walletJson = (res['data'] as Map<String, dynamic>)['wallet'];
        if (walletJson is Map) {
          await applyRemoteWallet(Map<String, dynamic>.from(walletJson));
          return true;
        }
      }
    }
    final previousWallet = _walletData;
    final currentWallet = getWalletInfo();
    _walletData = CustomerWalletInfo(
      balance: currentWallet.balance + amount,
      coins: currentWallet.coins,
      vouchersCount: currentWallet.vouchersCount,
    );
    try {
      await _persistWallet();
    } catch (_) {
      _walletData = previousWallet;
      rethrow;
    }
    walletNotifier.value++;
    return true;
  }

  void _ensureWalletCanPay(String paymentMethod, double amount) {
    final currentWallet = getWalletInfo();
    if (paymentMethod == 'Saldoku') {
      if (currentWallet.balance + 0.0001 < amount) {
        throw InsufficientWalletBalanceException(
          requiredAmount: amount,
          availableBalance: currentWallet.balance,
        );
      }
      return;
    }
    if (paymentMethod == 'Koin') {
      if (currentWallet.coins < amount.round()) {
        throw InsufficientWalletBalanceException(
          requiredAmount: amount,
          availableBalance: currentWallet.coins.toDouble(),
        );
      }
    }
  }

  Future<void> _chargeWallet(String paymentMethod, double amount) async {
    if (paymentMethod != 'Saldoku' && paymentMethod != 'Koin') return;

    final previousWallet = _walletData;
    final currentWallet = getWalletInfo();
    _ensureWalletCanPay(paymentMethod, amount);

    _walletData = CustomerWalletInfo(
      balance: paymentMethod == 'Saldoku'
          ? currentWallet.balance - amount
          : currentWallet.balance,
      coins: paymentMethod == 'Koin'
          ? currentWallet.coins - amount.round()
          : currentWallet.coins,
      vouchersCount: currentWallet.vouchersCount,
    );
    try {
      await _persistWallet();
    } catch (_) {
      _walletData = previousWallet;
      rethrow;
    }
    walletNotifier.value++;
  }

  Future<void> _refundWalletForOwner(
    String ownerId,
    String paymentMethod,
    double amount,
  ) async {
    if (paymentMethod != 'Saldoku' && paymentMethod != 'Koin') return;
    final key = _userDataKeyFor(ownerId, 'wallet');
    final defaultWallet = _initialWalletFor(ownerId);
    final savedWallet = await LocalDatabase.instance.readJson(key);
    final current = savedWallet is Map
        ? CustomerWalletInfo(
            balance:
                (savedWallet['balance'] as num?)?.toDouble() ??
                defaultWallet.balance,
            coins:
                (savedWallet['coins'] as num?)?.toInt() ?? defaultWallet.coins,
            vouchersCount:
                (savedWallet['vouchersCount'] as num?)?.toInt() ??
                defaultWallet.vouchersCount,
          )
        : (ownerId == _customerOwnerId ? getWalletInfo() : defaultWallet);

    final updated = CustomerWalletInfo(
      balance: paymentMethod == 'Saldoku'
          ? current.balance + amount
          : current.balance,
      coins: paymentMethod == 'Koin'
          ? current.coins + amount.round()
          : current.coins,
      vouchersCount: current.vouchersCount,
    );

    await LocalDatabase.instance.writeJson(key, {
      'balance': updated.balance,
      'coins': updated.coins,
      'vouchersCount': updated.vouchersCount,
    });

    if (ownerId == _customerOwnerId) {
      _walletData = updated;
      walletNotifier.value++;
    }
  }

  void _validateOrderItems(
    StoreModel store,
    List<({ProductItemModel product, int quantity})> lines,
  ) {
    final latestStore = _stores.firstWhere(
      (s) => s.id == store.id,
      orElse: () => store,
    );
    if (!latestStore.isOpen) {
      throw OrderValidationException(
        'Toko ${latestStore.name} sedang tutup saat ini.',
      );
    }

    for (final line in lines) {
      final latestProduct = _products.firstWhere(
        (p) => p.id == line.product.id,
        orElse: () => line.product,
      );
      if (!latestProduct.isAvailable) {
        throw OrderValidationException(
          'Menu ${latestProduct.name} sedang tidak tersedia.',
        );
      }
      if (!latestProduct.isPreOrder && latestProduct.stock < line.quantity) {
        throw OrderValidationException(
          'Stok ${latestProduct.name} tersisa ${latestProduct.stock}.',
        );
      }
    }
  }

  Future<void> _reserveStockForOrderItems(
    StoreModel store,
    List<({ProductItemModel product, int quantity})> lines,
  ) async {
    var productsChanged = false;
    for (final line in lines) {
      final idx = _products.indexWhere((p) => p.id == line.product.id);
      if (idx == -1) continue;
      final current = _products[idx];
      if (!current.isPreOrder) {
        final nextStock = (current.stock - line.quantity).clamp(0, 999999);
        _products[idx] = current.copyWith(stock: nextStock);
        productsChanged = true;
        await SellerRepository().adjustMenuStockForProduct(
          storeId: store.id,
          productId: current.id,
          delta: -line.quantity,
        );
      }
    }
    if (productsChanged) {
      await _persistProducts();
    }
  }

  Future<void> applyStockDeltaFromSeller({
    required String storeId,
    required String productId,
    required int delta,
  }) async {
    await initialize();
    final idx = _products.indexWhere(
      (p) => p.id == productId && p.storeId == storeId,
    );
    if (idx == -1) return;
    final current = _products[idx];
    if (current.isPreOrder) return;
    final nextStock = (current.stock + delta).clamp(0, 999999);
    _products[idx] = current.copyWith(stock: nextStock);
    await _persistProducts();
  }

  // ────────────────────────── Cart Management ──────────────────────────────

  StoreModel? _cartStore;
  final List<CartItemModel> _cartItems = [];
  final ValueNotifier<int> cartCountNotifier = ValueNotifier<int>(0);
  final ValueNotifier<int> ordersNotifier = ValueNotifier<int>(0);

  List<CartItemModel> get cartItems => List.unmodifiable(_cartItems);
  StoreModel? get cartStore => _cartStore;
  int get cartCount => _cartItems.fold(0, (sum, i) => sum + i.quantity);
  double get cartTotal => _cartItems.fold(0, (sum, i) => sum + i.totalPrice);

  bool addToCart(
    StoreModel store,
    ProductItemModel product, {
    int quantity = 1,
    String notes = '',
  }) {
    final latestProduct = _products.firstWhere(
      (p) => p.id == product.id,
      orElse: () => product,
    );
    if (!latestProduct.isAvailable) {
      return false;
    }
    if (_cartStore != null && _cartStore!.id != store.id) {
      // Mengosongkan keranjang jika memesan dari toko lain
      _cartItems.clear();
    }
    _cartStore = store;

    final index = _cartItems.indexWhere((i) => i.product.id == product.id);
    if (index >= 0) {
      _cartItems[index].quantity += quantity;
      if (notes.isNotEmpty) {
        _cartItems[index].notes = notes;
      }
    } else {
      _cartItems.add(
        CartItemModel(product: product, quantity: quantity, notes: notes),
      );
    }
    cartCountNotifier.value = cartCount;
    unawaited(_persistCart());
    return true;
  }

  void updateCartItemQuantity(String productId, int newQuantity) {
    final index = _cartItems.indexWhere((i) => i.product.id == productId);
    if (index >= 0) {
      if (newQuantity <= 0) {
        _cartItems.removeAt(index);
      } else {
        _cartItems[index].quantity = newQuantity;
      }
    }
    if (_cartItems.isEmpty) {
      _cartStore = null;
    }
    cartCountNotifier.value = cartCount;
    unawaited(_persistCart());
  }

  void removeCartItem(String productId) {
    _cartItems.removeWhere((i) => i.product.id == productId);
    if (_cartItems.isEmpty) {
      _cartStore = null;
    }
    cartCountNotifier.value = cartCount;
    unawaited(_persistCart());
  }

  void updateCartItemNotes(String productId, String notes) {
    final index = _cartItems.indexWhere((i) => i.product.id == productId);
    if (index >= 0) {
      _cartItems[index].notes = notes;
      unawaited(_persistCart());
    }
  }

  void clearCart() {
    _cartItems.clear();
    _cartStore = null;
    cartCountNotifier.value = 0;
    unawaited(_persistCart());
  }

  // ────────────────────────── Store & Products ─────────────────────────────

  Future<void> applySellerMenu(MenuModel menu) async {
    await initialize();
    final storeId = SellerRepository().currentStoreId;
    final productId = _sellerProductId(menu.id, storeId);
    final index = _products.indexWhere(
      (item) => item.id == productId && item.storeId == storeId,
    );
    final existing = index == -1 ? null : _products[index];
    final product = ProductItemModel(
      id: productId,
      storeId: storeId,
      name: menu.name,
      subtitle: menu.description,
      price: menu.price,
      originalPrice: existing?.originalPrice,
      imagePath: menu.imagePath,
      discountTag: existing?.discountTag,
      isAvailable: menu.isAvailable,
      isPreOrder: menu.isPreOrder,
      stock: menu.stock,
      preOrderEta: menu.preOrderEta,
    );
    if (index == -1) {
      _products.insert(0, product);
    } else {
      _products[index] = product;
    }
    if (!menu.isAvailable) {
      final before = _cartItems.length;
      _cartItems.removeWhere((i) => i.product.id == productId);
      if (_cartItems.length != before) {
        if (_cartItems.isEmpty) {
          _cartStore = null;
        }
        cartCountNotifier.value = cartCount;
        await _persistCart();
      }
    }
    _refreshStoreCatalogSummary(storeId);
    await _persistProducts();
    await _persistStores();
  }

  Future<void> removeSellerMenu(String menuId) async {
    await initialize();
    final storeId = SellerRepository().currentStoreId;
    final productId = _sellerProductId(menuId, storeId);
    _products.removeWhere(
      (item) => item.id == productId && item.storeId == storeId,
    );
    _refreshStoreCatalogSummary(storeId);
    await _persistProducts();
    await _persistStores();
  }

  String _sellerProductId(String menuId, String storeId) {
    if (storeId == 's1') {
      return switch (menuId) {
        '1' => 'p1',
        '2' => 'p2',
        '3' => 'p3',
        '4' => 'p4',
        _ => 's1_$menuId',
      };
    }
    if ((storeId == 's2' && menuId == 'p5') ||
        (storeId == 's3' && menuId == 'p6') ||
        (storeId == 's4' && menuId == 'p7')) {
      return menuId;
    }
    return '${storeId}_$menuId';
  }

  void _refreshStoreCatalogSummary(String storeId) {
    final index = _stores.indexWhere((store) => store.id == storeId);
    if (index == -1) return;
    final current = _stores[index];
    final products = _products.where((item) => item.storeId == storeId);
    final availableProducts = products.where((item) => item.isAvailable).toList();
    final activeList = availableProducts.isNotEmpty
        ? availableProducts
        : products.toList();
    final prices = activeList.map((item) => item.price).toList();
    final minimumPrice = prices.isEmpty
        ? null
        : prices.reduce((a, b) => a < b ? a : b);
    _stores[index] = StoreModel(
      id: current.id,
      sellerId: current.sellerId,
      name: current.name,
      subtitle: current.subtitle,
      address: current.address,
      rating: current.rating,
      reviewsCount: current.reviewsCount,
      startingPrice: minimumPrice == null
          ? 'Belum ada menu'
          : '${(minimumPrice / 1000).round()}rb',
      distanceKm: current.distanceKm,
      deliveryTimeMinutes: current.deliveryTimeMinutes,
      imagePath: current.imagePath,
      tags: current.tags,
      operatingHours: current.operatingHours,
      isOpen: current.isOpen,
      priceRange: prices.isEmpty
          ? current.priceRange
          : '${(prices.reduce((a, b) => a < b ? a : b) / 1000).round()}-${(prices.reduce((a, b) => a > b ? a : b) / 1000).round()}rb',
      menuVariations: availableProducts.length,
    );
  }

  Future<void> registerStoreForCurrentSeller(StoreProfileData profile) async {
    await initialize();
    final seller = AuthRepository().currentUser;
    if (seller == null || seller.role != 'seller') return;
    final storeId = SellerRepository().currentStoreId;
    final existingIndex = _stores.indexWhere((store) => store.id == storeId);
    final store = StoreModel(
      id: storeId,
      sellerId: seller.id,
      name: profile.name,
      subtitle: profile.description.isEmpty
          ? profile.category
          : profile.description,
      address: profile.address,
      rating: 0,
      reviewsCount: 0,
      startingPrice: 'Belum ada menu',
      distanceKm: 0,
      deliveryTimeMinutes: 20,
      imagePath: 'assets/images/resto_banner.png',
      tags: const ['Toko baru'],
      operatingHours: profile.operatingHours.entries
          .map((entry) => '${entry.key}: ${entry.value}')
          .join(' • '),
      isOpen: profile.isOpen,
      priceRange: 'Belum tersedia',
      menuVariations: 0,
    );
    if (existingIndex == -1) {
      _stores.insert(0, store);
    } else {
      _stores[existingIndex] = store;
    }
    await _persistStores();
  }

  Future<void> updatePrimaryStoreProfile(StoreProfileData profile) async {
    await initialize();
    final storeId = SellerRepository().currentStoreId;
    final index = _stores.indexWhere((store) => store.id == storeId);
    if (index == -1) return;
    final current = _stores[index];
    _stores[index] = StoreModel(
      id: current.id,
      sellerId: current.sellerId,
      name: profile.name,
      subtitle: profile.description.isEmpty
          ? profile.category
          : profile.description,
      address: profile.address,
      rating: current.rating,
      reviewsCount: current.reviewsCount,
      startingPrice: current.startingPrice,
      distanceKm: current.distanceKm,
      deliveryTimeMinutes: current.deliveryTimeMinutes,
      imagePath: current.imagePath,
      tags: current.tags,
      operatingHours: profile.operatingHours.entries
          .map((entry) => '${entry.key}: ${entry.value}')
          .join(' • '),
      isOpen: profile.isOpen,
      priceRange: current.priceRange,
      menuVariations: current.menuVariations,
    );
    await _persistStores();
  }

  Future<void> _syncCatalogFromRemote() async {
    if (!ApiClient.instance.isEnabled) return;
    final storesRes = await ApiClient.instance.get('/stores');
    if (storesRes != null && storesRes['statusCode'] == 200) {
      final list = (storesRes['data'] as Map<String, dynamic>)['stores'];
      if (list is List && list.isNotEmpty) {
        _stores = list
            .map(
              (entry) => ModelCodec.storeFromJson(
                Map<String, dynamic>.from(entry as Map),
              ),
            )
            .toList();
        await _persistStores();
      }
    }
    final productsRes = await ApiClient.instance.get('/products');
    if (productsRes != null && productsRes['statusCode'] == 200) {
      final list = (productsRes['data'] as Map<String, dynamic>)['products'];
      if (list is List) {
        _products = list
            .map(
              (entry) => ModelCodec.productFromJson(
                Map<String, dynamic>.from(entry as Map),
              ),
            )
            .toList();
        await _persistProducts();
      }
    }
  }

  String _ordersSignature(List<CustomerOrderModel> orders) =>
      orders.map((o) => '${o.orderId}|${o.status}|${o.isCompleted}').join(';');

  Future<bool> _syncOrdersFromRemote({required bool history}) async {
    if (!ApiClient.instance.isEnabled || ApiClient.instance.token == null) {
      return false;
    }
    final res = await ApiClient.instance.get(
      history ? '/orders?type=history' : '/orders',
    );
    if (res == null || res['statusCode'] != 200) return false;
    final list = (res['data'] as Map<String, dynamic>)['orders'];
    if (list is! List) return false;
    final parsed = _decodeCustomerOrders(list);
    if (history) {
      final changed =
          _ordersSignature(_historyOrders) != _ordersSignature(parsed);
      _historyOrders = parsed;
      try {
        await _persistHistoryOrders();
      } catch (_) {}
      return changed;
    } else {
      final changed =
          _ordersSignature(_activeOrders) != _ordersSignature(parsed);
      _activeOrders = parsed;
      try {
        await _persistActiveOrders();
      } catch (_) {}
      return changed;
    }
  }

  Future<bool> refreshOrdersFromRemote({bool notifyIfChanged = true}) async {
    await initialize();
    if (!ApiClient.instance.isEnabled ||
        ApiClient.instance.token == null ||
        _syncingOrders) {
      return false;
    }
    _syncingOrders = true;
    try {
      final activeChanged = await _syncOrdersFromRemote(history: false);
      final historyChanged = await _syncOrdersFromRemote(history: true);
      await syncWalletFromRemote();
      final changed = activeChanged || historyChanged;
      if (notifyIfChanged && changed) {
        ordersNotifier.value++;
      }
      return changed;
    } finally {
      _syncingOrders = false;
    }
  }

  Future<List<StoreModel>> getNearbyStores({
    String filter = 'Semua',
    String query = '',
  }) async {
    await initialize();
    await _syncCatalogFromRemote();
    await syncWalletFromRemote();
    final q = query.trim().toLowerCase();
    Iterable<StoreModel> result = _stores.where((store) => store.isOpen);

    if (q.isNotEmpty) {
      result = result.where((store) {
        final storeMatch =
            store.name.toLowerCase().contains(q) ||
            store.subtitle.toLowerCase().contains(q) ||
            store.address.toLowerCase().contains(q);
        if (storeMatch) return true;
        return _products.any(
          (p) =>
              p.storeId == store.id &&
              p.isAvailable &&
              (p.name.toLowerCase().contains(q) ||
                  p.subtitle.toLowerCase().contains(q)),
        );
      });
    }

    if (filter == 'Diskon') {
      result = result.where(
        (store) =>
            store.tags.any((t) => t.toLowerCase().contains('diskon')),
      );
    } else if (filter == 'Bintang 4+') {
      result = result.where((store) => store.rating >= 4.0);
    }

    final list = result.toList();
    if (filter == 'Terdekat') {
      list.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    } else if (filter == 'Populer' || filter == 'Bintang 4+') {
      list.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return list;
  }

  bool hasReviewedOrder(String orderId) => _reviews.containsKey(orderId);

  Future<bool> submitOrderReview({
    required CustomerOrderModel order,
    required int rating,
    required String comment,
  }) async {
    await initialize();
    if (rating < 1 || rating > 5 || hasReviewedOrder(order.orderId)) {
      return false;
    }

    final storeId = order.store?.id ??
        _stores
            .firstWhere(
              (s) => s.name == order.storeName,
              orElse: () => _stores.first,
            )
            .id;

    if (ApiClient.instance.isEnabled && ApiClient.instance.token != null) {
      await ApiClient.instance.post('/orders/${order.orderId}/review', {
        'store_rating': rating,
        'comment': comment.trim(),
      });
    }

    _reviews[order.orderId] = {
      'orderId': order.orderId,
      'storeId': storeId,
      'rating': rating,
      'comment': comment.trim(),
      'createdAt': DateTime.now().toIso8601String(),
    };

    final storeIdx = _stores.indexWhere((s) => s.id == storeId);
    if (storeIdx != -1) {
      final current = _stores[storeIdx];
      final nextCount = current.reviewsCount + 1;
      final nextRating =
          ((current.rating * current.reviewsCount) + rating) / nextCount;
      _stores[storeIdx] = StoreModel(
        id: current.id,
        sellerId: current.sellerId,
        name: current.name,
        subtitle: current.subtitle,
        address: current.address,
        rating: double.parse(nextRating.toStringAsFixed(1)),
        reviewsCount: nextCount,
        startingPrice: current.startingPrice,
        distanceKm: current.distanceKm,
        deliveryTimeMinutes: current.deliveryTimeMinutes,
        imagePath: current.imagePath,
        tags: current.tags,
        operatingHours: current.operatingHours,
        isOpen: current.isOpen,
        priceRange: current.priceRange,
        menuVariations: current.menuVariations,
      );
      await _persistStores();
    }

    await LocalDatabase.instance.writeJson('customer.reviews', _reviews);
    ordersNotifier.value++;
    return true;
  }

  Future<StoreModel?> getStoreById(String id) async {
    await initialize();
    try {
      return _stores.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<StoreModel?> getDefaultStore() async {
    await initialize();
    for (final store in _stores) {
      if (store.isOpen) return store;
    }
    return null;
  }

  Future<bool> hasStore(String id) async {
    await initialize();
    return _stores.any((store) => store.id == id);
  }

  Future<List<ProductItemModel>> getPopularProducts() async {
    await initialize();
    await _syncCatalogFromRemote();
    final openStoreIds = _stores
        .where((store) => store.isOpen)
        .map((store) => store.id)
        .toSet();
    return _products
        .where(
          (product) =>
              product.isAvailable && openStoreIds.contains(product.storeId),
        )
        .toList();
  }

  Future<List<ProductItemModel>> getSuggestedProducts({
    String? storeId,
    int limit = 2,
  }) async {
    await initialize();
    final cartProductIds = _cartItems.map((item) => item.product.id).toSet();
    final openStoreIds = _stores
        .where((store) => store.isOpen)
        .map((store) => store.id)
        .toSet();
    return _products
        .where(
          (product) =>
              product.isAvailable &&
              openStoreIds.contains(product.storeId) &&
              (storeId == null || product.storeId == storeId) &&
              !cartProductIds.contains(product.id),
        )
        .take(limit)
        .toList();
  }

  Future<List<ProductItemModel>> getProductsForStore(
    String storeId, {
    bool includeUnavailable = false,
  }) async {
    await initialize();
    await _syncCatalogFromRemote();
    return _products
        .where(
          (product) =>
              product.storeId == storeId &&
              (includeUnavailable || product.isAvailable),
        )
        .toList();
  }

  // ────────────────────────── Orders & History ─────────────────────────────

  Future<List<CustomerOrderModel>> getActiveOrders({
    bool syncRemote = true,
  }) async {
    await initialize();
    if (syncRemote) {
      await _syncOrdersFromRemote(history: false);
    }
    await _refreshOrderStatusesFromSellers();
    return List.from(_activeOrders);
  }

  Future<List<CustomerOrderModel>> getHistoryOrders({
    bool syncRemote = true,
  }) async {
    await initialize();
    if (syncRemote) {
      await _syncOrdersFromRemote(history: true);
    }
    await _refreshOrderStatusesFromSellers();
    return List.from(_historyOrders);
  }

  Future<void> _refreshOrderStatusesFromSellers() async {
    final pendingOrders = [..._activeOrders, ..._historyOrders];
    if (pendingOrders.isEmpty) return;

    final database = LocalDatabase.instance;
    final ordersBySeller = <String, List<dynamic>>{};
    for (final order in pendingOrders) {
      final store = order.store;
      final sellerId =
          _sellerIdForStoreId(store?.id ?? '') ?? store?.sellerId;
      if (sellerId == null || sellerId.isEmpty) continue;

      final sellerOrders = ordersBySeller.putIfAbsent(sellerId, () => []);
      if (sellerOrders.isEmpty) {
        final key = sellerId == 'seller_001'
            ? 'seller.orders'
            : 'seller.user.$sellerId.orders';
        final savedOrders = await database.readJson(key);
        if (savedOrders is List) sellerOrders.addAll(savedOrders);
      }

      for (final entry in sellerOrders) {
        if (entry is! Map || entry['orderId']?.toString() != order.orderId) {
          continue;
        }
        final sellerStatus = entry['status']?.toString();
        if (sellerStatus == null || sellerStatus == 'Baru') continue;
        final mapped = _customerStatusForSellerStatus(
          sellerStatus,
          orderId: order.orderId,
        );
        if (mapped != order.status) {
          await syncOrderStatusFromSeller(order.orderId, sellerStatus);
        }
        break;
      }
    }
  }

  String? _sellerIdForStoreId(String storeId) => switch (storeId) {
    's1' => 'seller_001',
    's2' => 'seller_lauk',
    's3' => 'seller_iwak',
    's4' => 'seller_mamang',
    _ when storeId.startsWith('store_') => storeId.substring('store_'.length),
    _ => null,
  };

  String _customerStatusForSellerStatus(
    String sellerStatus, {
    String? orderId,
  }) {
    if (sellerStatus == 'Siap Diambil') {
      final delivery = orderId == null
          ? null
          : DriverRepository().getDeliveryByOrderIdSync(orderId);
      return switch (delivery?.status) {
        'Sedang Diantar' => 'Sedang Diantar',
        'Menuju Toko' => 'Kurir Menuju Toko',
        'Selesai' => 'SELESAI',
        _ => 'Menunggu Kurir',
      };
    }
    return switch (sellerStatus) {
      'Ditolak' => 'Dibatalkan',
      'Selesai' => 'SELESAI',
      'Menunggu Kurir' => 'Menunggu Kurir',
      'Kurir Menuju Toko' => 'Kurir Menuju Toko',
      'Sedang Diantar' => 'Sedang Diantar',
      _ => sellerStatus,
    };
  }

  Future<CustomerOrderModel> createOrder({
    required StoreModel store,
    required ProductItemModel item,
    required int quantity,
    required String address,
    required String paymentMethod,
    double deliveryFee = 0,
  }) async {
    await activateForCurrentUser();
    final lines = [(product: item, quantity: quantity)];
    _validateOrderItems(store, lines);
    final totalPrice = (item.price * quantity) + deliveryFee;
    _ensureWalletCanPay(paymentMethod, totalPrice);

    if (ApiClient.instance.isEnabled && ApiClient.instance.token != null) {
      final res = await ApiClient.instance.post('/orders', {
        'store_id': int.tryParse(store.id) ?? store.id,
        'delivery_address': address,
        'payment_method': paymentMethod,
        'items': [
          {
            'product_id': int.tryParse(item.id) ?? item.id,
            'quantity': quantity,
          },
        ],
      });
      if (res != null) {
        if (res['statusCode'] == 201) {
          final created = _decodeCustomerOrders(
            ((res['data'] as Map<String, dynamic>)['orders'] as List?) ??
                const [],
          );
          if (created.isNotEmpty) {
            for (final o in created.reversed) {
              _activeOrders.insert(0, o);
            }
            await _persistActiveOrders();
            ordersNotifier.value++;
            await syncWalletFromRemote();
            return created.first;
          }
        } else {
          final msg = (res['data'] as Map<String, dynamic>?)?['message']
              ?.toString();
          if (msg != null && msg.isNotEmpty) {
            throw OrderValidationException(msg);
          }
        }
      }
    }
    await _chargeWallet(paymentMethod, totalPrice);

    try {
      await Future.delayed(const Duration(milliseconds: 200));
      final now = DateTime.now();
      final timeStr =
          'Hari Ini, ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} • ${item.isPreOrder ? "Pre-Order" : "Pengantaran"}';

      final cartItem = CartItemModel(product: item, quantity: quantity);

      final orderId =
          '${item.isPreOrder ? "PO" : "MR"}-${DateTime.now().microsecondsSinceEpoch}';
      final newOrder = CustomerOrderModel(
        orderId: orderId,
        storeName: store.name,
        items: '${quantity}x ${item.name}${item.isPreOrder ? " (PO)" : ""}',
        totalPrice: totalPrice,
        status: item.isPreOrder ? 'Pre-Order' : 'Baru',
        orderTime: timeStr,
        storeImagePath: store.imagePath,
        estimatedMinutes: item.isPreOrder ? store.deliveryTimeMinutes : 2,
        isPreOrder: item.isPreOrder,
        orderItems: [cartItem],
        store: store,
        deliveryAddress: address,
        paymentMethod: paymentMethod,
        deliveryFee: deliveryFee,
      );
      _activeOrders.insert(0, newOrder);
      await _persistActiveOrders();
      ordersNotifier.value++;

      // Teruskan pesanan ke Mitra (Seller)
      final currentUser = AuthRepository().currentUser;
      final customerName = currentUser?.name ?? 'Pelanggan MariRasa';
      final sellerOrder = OrderModel(
        orderId: orderId,
        storeId: store.id,
        customerId: currentUser?.id,
        customerName: customerName,
        customerPhone: currentUser?.phone ?? '',
        orderTime:
            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
        orderType: item.isPreOrder ? 'Pre-Order' : 'Ojek Online',
        items: [
          OrderItem(
            name: '${item.name}${item.isPreOrder ? " (PO)" : ""}',
            qty: quantity,
            size: '1 box',
          ),
        ],
        totalPrice: totalPrice,
        deliveryFee: deliveryFee,
        status: 'Baru',
        isPreOrder: item.isPreOrder,
        deliveryAddress: address,
        paymentMethod: paymentMethod,
      );
      await _reserveStockForOrderItems(store, lines);
      await SellerRepository().addIncomingOrder(
        sellerOrder,
        storeId: store.id,
      );

      return newOrder;
    } catch (_) {
      await _refundWalletForOwner(_customerOwnerId, paymentMethod, totalPrice);
      rethrow;
    }
  }

  Future<CustomerOrderModel> createOrderFromCart({
    required String address,
    required String paymentMethod,
    double deliveryFee = 0,
  }) async {
    await activateForCurrentUser();
    await Future.delayed(const Duration(milliseconds: 200));
    if (_cartItems.isEmpty) {
      throw StateError('Keranjang belanja kosong');
    }
    final store = _cartStore ?? _stores.first;
    final lines = _cartItems
        .map((ci) => (product: ci.product, quantity: ci.quantity))
        .toList();
    _validateOrderItems(store, lines);
    final totalDue = cartTotal + deliveryFee;
    _ensureWalletCanPay(paymentMethod, totalDue);

    if (ApiClient.instance.isEnabled && ApiClient.instance.token != null) {
      final res = await ApiClient.instance.post('/orders', {
        'store_id': int.tryParse(store.id) ?? store.id,
        'delivery_address': address,
        'payment_method': paymentMethod,
        'items': _cartItems
            .map(
              (ci) => {
                'product_id': int.tryParse(ci.product.id) ?? ci.product.id,
                'quantity': ci.quantity,
                'notes': ci.notes,
              },
            )
            .toList(),
      });
      if (res != null) {
        if (res['statusCode'] == 201) {
          final created = _decodeCustomerOrders(
            ((res['data'] as Map<String, dynamic>)['orders'] as List?) ??
                const [],
          );
          if (created.isNotEmpty) {
            for (final o in created.reversed) {
              _activeOrders.insert(0, o);
            }
            await _persistActiveOrders();
            ordersNotifier.value++;
            clearCart();
            await syncWalletFromRemote();
            return created.first;
          }
        } else {
          final msg = (res['data'] as Map<String, dynamic>?)?['message']
              ?.toString();
          if (msg != null && msg.isNotEmpty) {
            throw OrderValidationException(msg);
          }
        }
      }
    }
    await _chargeWallet(paymentMethod, totalDue);

    final readyCartItems = _cartItems
        .where((i) => !i.product.isPreOrder)
        .toList();
    final poCartItems = _cartItems.where((i) => i.product.isPreOrder).toList();

    final now = DateTime.now();
    final currentUser = AuthRepository().currentUser;
    final customerName = currentUser?.name ?? 'Pelanggan MariRasa';
    final timestamp = DateTime.now().microsecondsSinceEpoch.toString();

    CustomerOrderModel? primaryOrder;

    try {
      // 1. Pesanan Ready: Langsung diproses hari ini tanpa menunggu PO
      if (readyCartItems.isNotEmpty) {
        final readySummary = readyCartItems
            .map((i) => '${i.quantity}x ${i.product.name}')
            .join(', ');
        final readySubtotal = readyCartItems.fold<double>(
          0,
          (sum, i) => sum + i.totalPrice,
        );
        final readyTotal = readySubtotal + deliveryFee;
        final readyOrderId = 'MR-$timestamp';
        final readyTimeStr =
            'Hari Ini, ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} • Pengantaran';

        final readyOrder = CustomerOrderModel(
          orderId: readyOrderId,
          storeName: store.name,
          items: readySummary,
          totalPrice: readyTotal,
          status: 'Baru',
          orderTime: readyTimeStr,
          storeImagePath: store.imagePath,
          estimatedMinutes: 2,
          isPreOrder: false,
          orderItems: List.from(readyCartItems),
          store: store,
          deliveryAddress: address,
          paymentMethod: paymentMethod,
          deliveryFee: deliveryFee,
        );

        _activeOrders.insert(0, readyOrder);
        primaryOrder = readyOrder;

        // Teruskan pesanan ready ke Akun Mitra
        final sellerReadyOrder = OrderModel(
          orderId: readyOrderId,
          storeId: store.id,
          customerId: currentUser?.id,
          customerName: customerName,
          customerPhone: currentUser?.phone ?? '',
          orderTime:
              '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
          orderType: 'Ojek Online',
          items: readyCartItems
              .map(
                (ci) => OrderItem(
                  name: ci.product.name,
                  qty: ci.quantity,
                  size: ci.notes.isNotEmpty ? '(${ci.notes})' : '1 box',
                ),
              )
              .toList(),
          totalPrice: readyTotal,
          deliveryFee: deliveryFee,
          status: 'Baru',
          isPreOrder: false,
          deliveryAddress: address,
          paymentMethod: paymentMethod,
        );
        await SellerRepository().addIncomingOrder(
          sellerReadyOrder,
          storeId: store.id,
        );
      }

      // 2. Pesanan Pre-Order: Diproses terpisah sesuai jadwal PO (tidak menahan pesanan ready)
      if (poCartItems.isNotEmpty) {
        final poSummary = poCartItems
            .map((i) => '${i.quantity}x ${i.product.name} (PO)')
            .join(', ');
        final poSubtotal = poCartItems.fold<double>(
          0,
          (sum, i) => sum + i.totalPrice,
        );
        final poDeliveryFee = readyCartItems.isEmpty ? deliveryFee : 0.0;
        final poTotal = poSubtotal + poDeliveryFee;
        final poOrderId = 'PO-$timestamp';
        final poTimeStr =
            'Hari Ini, ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} • Pre-Order';

        final poOrder = CustomerOrderModel(
          orderId: poOrderId,
          storeName: store.name,
          items: poSummary,
          totalPrice: poTotal,
          status: 'Pre-Order',
          orderTime: poTimeStr,
          storeImagePath: store.imagePath,
          estimatedMinutes: store.deliveryTimeMinutes,
          isPreOrder: true,
          orderItems: List.from(poCartItems),
          store: store,
          deliveryAddress: address,
          paymentMethod: paymentMethod,
          deliveryFee: poDeliveryFee,
        );

        _activeOrders.insert(0, poOrder);
        primaryOrder ??= poOrder;

        // Teruskan pesanan pre-order ke Akun Mitra
        final sellerPoOrder = OrderModel(
          orderId: poOrderId,
          storeId: store.id,
          customerId: currentUser?.id,
          customerName: customerName,
          customerPhone: currentUser?.phone ?? '',
          orderTime:
              '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
          orderType: 'Pre-Order',
          items: poCartItems
              .map(
                (ci) => OrderItem(
                  name: '${ci.product.name} (PO)',
                  qty: ci.quantity,
                  size: ci.notes.isNotEmpty ? '(${ci.notes})' : '1 box',
                ),
              )
              .toList(),
          totalPrice: poTotal,
          deliveryFee: poDeliveryFee,
          status: 'Baru',
          isPreOrder: true,
          deliveryAddress: address,
          paymentMethod: paymentMethod,
        );
        await SellerRepository().addIncomingOrder(
          sellerPoOrder,
          storeId: store.id,
        );
      }

      await _reserveStockForOrderItems(store, lines);
      ordersNotifier.value++;
      await _persistActiveOrders();
      clearCart();

      return primaryOrder!;
    } catch (_) {
      await _refundWalletForOwner(_customerOwnerId, paymentMethod, totalDue);
      rethrow;
    }
  }

  Future<void> completeOrder(String orderId) async {
    await initialize();
    await Future.delayed(const Duration(milliseconds: 100));
    final index = _activeOrders.indexWhere((o) => o.orderId == orderId);
    if (index >= 0) {
      final order = _activeOrders.removeAt(index);
      final completed = order.copyWith(status: 'SELESAI', isCompleted: true);
      _historyOrders.insert(0, completed);
      await _persistActiveOrders();
      await _persistHistoryOrders();
      ordersNotifier.value++;
      // Sinkronisasi status selesai ke Mitra
      await SellerRepository().syncOrderStatusFromCustomer(orderId, 'Selesai');
    }
  }

  Future<void> syncOrderStatusFromSeller(
    String orderId,
    String sellerStatus,
  ) async {
    await initialize();
    final database = LocalDatabase.instance;
    final ownerIds = <String>{_customerOwnerId, 'guest'};
    final accounts = await database.readJson('auth.accounts');
    if (accounts is List) {
      for (final account in accounts) {
        if (account is Map) {
          final ownerId = account['id']?.toString();
          if (ownerId != null && ownerId.isNotEmpty) ownerIds.add(ownerId);
        }
      }
    }

    var currentOwnerChanged = false;
    final mappedStatus = _customerStatusForSellerStatus(
      sellerStatus,
      orderId: orderId,
    );
    final isFinalCompleted = mappedStatus == 'SELESAI';
    final isCancelled = sellerStatus == 'Ditolak' || mappedStatus == 'Dibatalkan';
    final isArchived = isFinalCompleted || isCancelled;

    for (final ownerId in ownerIds) {
      final activeKey = _userDataKeyFor(ownerId, 'active_orders');
      final historyKey = _userDataKeyFor(ownerId, 'history_orders');
      final activeData = await database.readJson(activeKey);
      final historyData = await database.readJson(historyKey);
      if (activeData is! List && historyData is! List) continue;

      final active = activeData is List
          ? _decodeCustomerOrders(activeData)
          : <CustomerOrderModel>[];
      final history = historyData is List
          ? _decodeCustomerOrders(historyData)
          : <CustomerOrderModel>[];
      final activeIndex = active.indexWhere((o) => o.orderId == orderId);
      var changed = false;

      if (activeIndex != -1) {
        final order = active[activeIndex];
        if (isArchived) {
          active.removeAt(activeIndex);
          final archived = order.copyWith(
            status: isCancelled ? 'Dibatalkan' : 'SELESAI',
            isCompleted: isFinalCompleted,
          );
          final historyIndex = history.indexWhere((o) => o.orderId == orderId);
          if (historyIndex == -1) {
            history.insert(0, archived);
          } else {
            history[historyIndex] = archived;
          }
          if (isCancelled) {
            await _refundWalletForOwner(
              ownerId,
              order.paymentMethod,
              order.totalPrice,
            );
          }
        } else {
          active[activeIndex] = order.copyWith(status: mappedStatus);
        }
        changed = true;
      } else if (isFinalCompleted) {
        final historyIndex = history.indexWhere((o) => o.orderId == orderId);
        if (historyIndex != -1 && !history[historyIndex].isCompleted) {
          history[historyIndex] = history[historyIndex].copyWith(
            status: 'SELESAI',
            isCompleted: true,
          );
          changed = true;
        }
      }

      if (!changed) continue;
      await database.writeJson(
        activeKey,
        active.map(ModelCodec.customerOrderToJson).toList(),
      );
      if (isArchived) {
        await database.writeJson(
          historyKey,
          history.map(ModelCodec.customerOrderToJson).toList(),
        );
      }

      if (ownerId == _customerOwnerId) {
        _activeOrders = active;
        _historyOrders = history;
        currentOwnerChanged = true;
      }
    }

    if (currentOwnerChanged) {
      ordersNotifier.value++;
    }
  }

  String _userDataKeyFor(String ownerId, String name) =>
      'customer.user.$ownerId.$name';

  Future<void> reorder(CustomerOrderModel order) async {
    await initialize();
    await Future.delayed(const Duration(milliseconds: 100));
    final store =
        order.store ??
        (_stores.any((s) => s.name == order.storeName)
            ? _stores.firstWhere((s) => s.name == order.storeName)
            : _stores.first);

    clearCart();
    if (order.orderItems.isNotEmpty) {
      for (final item in order.orderItems) {
        addToCart(
          store,
          item.product,
          quantity: item.quantity,
          notes: item.notes,
        );
      }
    } else {
      addToCart(store, mockCustomerProducts.first, quantity: 1);
    }
  }

  bool _isPlaceholderContactName(String raw) {
    final cleaned = _normalizeCourierContactName(raw).toLowerCase();
    final selfName = (AuthRepository().currentUser?.name ?? '').trim().toLowerCase();
    return cleaned.isEmpty ||
        cleaned == 'kurir' ||
        cleaned == 'kurir marirasa' ||
        cleaned.startsWith('mencari kurir') ||
        (selfName.isNotEmpty && cleaned == selfName);
  }

  String _normalizeCourierContactName(String raw) {
    var name = raw.trim();
    if (name.toLowerCase().endsWith('(kurir)')) {
      name = name.substring(0, name.length - 7).trim();
    }
    return name;
  }

  CustomerOrderModel? _findOrderByIdSync(String orderId) {
    for (final o in [..._activeOrders, ..._historyOrders]) {
      if (o.orderId == orderId) return o;
    }
    return null;
  }

  String _resolveCourierDisplayName({
    required String? orderId,
    String? preferredName,
  }) {
    final order = orderId == null ? null : _findOrderByIdSync(orderId);
    final delivery = orderId == null
        ? null
        : DriverRepository().getDeliveryByOrderIdSync(orderId);
    final candidates = <String?>[
      order?.assignedDriverName,
      delivery?.assignedDriverName,
      preferredName,
    ];
    for (final entry in _chats) {
      if (entry.orderId == orderId && entry.isCourier) {
        candidates.add(entry.sender);
      }
    }
    for (final candidate in candidates) {
      if (candidate == null) continue;
      final normalized = _normalizeCourierContactName(candidate);
      if (normalized.isNotEmpty && !_isPlaceholderContactName(normalized)) {
        return normalized;
      }
    }
    return 'Kurir MariRasa';
  }

  String _formatNowTime() {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
  }

  void _upsertOrderThreadSummary({
    required String orderId,
    required String contactName,
    required String lastMessage,
    required String time,
    required bool isRead,
    String? driverId,
  }) {
    String? resolvedDriverId = driverId;
    if (resolvedDriverId == null || resolvedDriverId.isEmpty) {
      for (final existing in _chats) {
        if (existing.orderId == orderId &&
            existing.driverId != null &&
            existing.driverId!.isNotEmpty) {
          resolvedDriverId = existing.driverId;
          break;
        }
      }
    }
    _chats.removeWhere((c) => c.orderId == orderId);
    _chats.insert(
      0,
      CustomerChatModel(
        id: 'thread_$orderId',
        sender: contactName,
        message: lastMessage,
        time: time,
        avatarPath: 'assets/images/ahmad_kurir.png',
        isRead: isRead,
        isCourier: true,
        orderId: orderId,
        driverId: resolvedDriverId,
      ),
    );
  }

  Future<bool> _fetchOrderMessagesFromRemote(
    CustomerOrderModel order, {
    bool notifyIfChanged = false,
  }) async {
    if (!ApiClient.instance.isEnabled || ApiClient.instance.token == null) {
      return false;
    }
    final res = await ApiClient.instance.get('/orders/${order.orderId}/chat');
    if (res == null || res['statusCode'] != 200) return false;
    final list = (res['data'] as Map<String, dynamic>)['messages'];
    if (list is! List) return false;

    final existingMsgs = _orderChats[order.orderId] ?? const [];
    final readByKey = <String, bool>{
      for (final m in existingMsgs)
        '${m['id'] ?? ''}|${m['message'] ?? ''}|${m['time'] ?? ''}':
            m['isRead'] == true,
    };
    final deletedKeys =
        _deletedOrderMessageKeys[order.orderId] ?? const <String>{};

    String? courierNameFromServer;
    final parsed = <Map<String, dynamic>>[];
    for (var i = 0; i < list.length; i++) {
      final raw = list[i];
      if (raw is! Map) continue;
      final isMine = raw['isMine'] == true;
      final senderRaw = raw['sender']?.toString().trim() ?? '';
      final rawMessage = raw['message']?.toString() ?? '';
      if (rawMessage.isEmpty) continue;
      final time = raw['time']?.toString() ?? 'Baru saja';
      final msgId = raw['id']?.toString() ?? '$i';
      final key = '$msgId|$rawMessage|$time';
      if (deletedKeys.contains(key)) continue;
      if (!isMine &&
          senderRaw.isNotEmpty &&
          !_isPlaceholderContactName(senderRaw)) {
        courierNameFromServer ??= _normalizeCourierContactName(senderRaw);
      }
      parsed.add({
        'id': msgId,
        'sender': isMine ? (senderRaw.isNotEmpty ? senderRaw : 'Anda') : senderRaw,
        'message': rawMessage,
        'time': time,
        'isMine': isMine,
        'isRead': isMine || (readByKey[key] ?? false),
      });
    }

    final beforeSig = existingMsgs
        .map((m) => '${m['id']}|${m['message']}|${m['time']}|${m['isMine']}')
        .join(';');
    final afterSig = parsed
        .map((m) => '${m['id']}|${m['message']}|${m['time']}|${m['isMine']}')
        .join(';');

    final contactName = _resolveCourierDisplayName(
      orderId: order.orderId,
      preferredName: courierNameFromServer,
    );
    final changed = beforeSig != afterSig;
    if (parsed.isEmpty) {
      _orderChats.remove(order.orderId);
    } else {
      _orderChats[order.orderId] = parsed;
    }

    if (parsed.isNotEmpty) {
      final last = parsed.last;
      final lastMsg = last['isMine'] == true
          ? 'Anda: ${last['message']}'
          : last['message'].toString();
      final hasUnread = parsed.any((m) => m['isMine'] != true && m['isRead'] != true);
      final existingSummaryIdx = _chats.indexWhere((c) => c.orderId == order.orderId);
      final summaryNeedsUpdate =
          changed ||
          existingSummaryIdx == -1 ||
          _chats.where((c) => c.orderId == order.orderId).length > 1 ||
          _chats[existingSummaryIdx].sender != contactName;
      if (summaryNeedsUpdate) {
        _upsertOrderThreadSummary(
          orderId: order.orderId,
          contactName: contactName,
          lastMessage: lastMsg,
          time: last['time']?.toString() ?? 'Baru saja',
          isRead: !hasUnread,
        );
      }
    }

    if (changed) {
      try {
        await _persistOrderChats();
        await _persistChats();
      } catch (_) {}
      if (notifyIfChanged) {
        chatsNotifier.value++;
      }
    }
    return changed;
  }

  Future<bool> syncCourierChatsFromRemote({
    bool notifyIfChanged = true,
  }) async {
    await initialize();
    if (!ApiClient.instance.isEnabled || ApiClient.instance.token == null) {
      return false;
    }
    if (_activeOrders.isEmpty) {
      await _syncOrdersFromRemote(history: false);
    }
    var updated = false;
    final seenOrderIds = <String>{};
    for (final order in [..._activeOrders, ..._historyOrders]) {
      if (!seenOrderIds.add(order.orderId)) continue;
      final hasCourierStage =
          (order.assignedDriverName?.isNotEmpty ?? false) ||
          order.status == 'Menunggu Kurir' ||
          order.status == 'Kurir Menuju Toko' ||
          order.status == 'Sedang Diantar' ||
          _chats.any((c) => c.orderId == order.orderId) ||
          _orderChats.containsKey(order.orderId);
      if (!hasCourierStage) continue;
      final didChange = await _fetchOrderMessagesFromRemote(
        order,
        notifyIfChanged: false,
      );
      if (didChange) updated = true;
    }
    if (updated) {
      try {
        await _persistOrderChats();
        await _persistChats();
      } catch (_) {}
      if (notifyIfChanged) {
        chatsNotifier.value++;
      }
    }
    return updated;
  }

  List<Map<String, dynamic>> getMessagesForOrderSync(String orderId) {
    final deletedKeys =
        _deletedOrderMessageKeys[orderId] ?? const <String>{};
    final stored = _orderChats[orderId];
    if (stored != null && stored.isNotEmpty) {
      return List<Map<String, dynamic>>.from(stored);
    }
    final driverThread = DriverRepository().getMessagesForOrderSync(orderId);
    if (driverThread.isNotEmpty) {
      final filteredDriver = <Map<String, dynamic>>[];
      for (var i = 0; i < driverThread.length; i++) {
        final m = driverThread[i];
        final msgText = m['message']?.toString() ?? '';
        final msgTime = m['time']?.toString() ?? '';
        final msgId = m['id']?.toString() ?? '$i';
        final key = '$msgId|$msgText|$msgTime';
        final fallbackKey =
            'fallback|$msgText|$msgTime|${m['isCourier'] != true}';
        if (deletedKeys.contains(key) || deletedKeys.contains(fallbackKey)) {
          continue;
        }
        filteredDriver.add({
          'id': msgId,
          'sender': m['sender']?.toString() ?? '',
          'message': msgText,
          'time': msgTime,
          'isMine': m['isCourier'] != true,
          'isRead': true,
        });
      }
      return filteredDriver;
    }
    final legacy = _chats.where((c) => c.orderId == orderId).toList().reversed;
    return [
      for (final item in legacy)
        {
          'id': item.id,
          'sender': item.sender,
          'message': item.message.startsWith('Anda: ')
              ? item.message.substring(6)
              : item.message,
          'time': item.time,
          'isMine': item.message.startsWith('Anda: '),
          'isRead': item.isRead,
        },
    ];
  }

  Future<List<Map<String, dynamic>>> getMessagesForOrder(
    String orderId, {
    bool syncRemote = true,
  }) async {
    await activateForCurrentUser();
    if (syncRemote &&
        ApiClient.instance.isEnabled &&
        ApiClient.instance.token != null) {
      final order =
          _findOrderByIdSync(orderId) ??
          CustomerOrderModel(
            orderId: orderId,
            storeName: '',
            items: '',
            totalPrice: 0,
            status: 'Sedang Diantar',
            orderTime: '',
            storeImagePath: '',
          );
      await _fetchOrderMessagesFromRemote(order, notifyIfChanged: true);
    }
    return getMessagesForOrderSync(orderId);
  }

  Future<List<CustomerChatModel>> getChats({bool syncRemote = false}) async {
    await activateForCurrentUser();
    if (syncRemote) {
      await syncCourierChatsFromRemote(notifyIfChanged: false);
    }
    return List.from(_chats);
  }

  Future<List<CustomerChatThreadModel>> getChatThreads({
    bool syncRemote = false,
  }) async {
    await activateForCurrentUser();
    if (syncRemote) {
      await syncCourierChatsFromRemote(notifyIfChanged: false);
    }
    final threads = <String, CustomerChatThreadModel>{};
    for (final chat in _chats) {
      final orderId = chat.orderId;
      final hasOrder = orderId != null && orderId.isNotEmpty;
      final key = hasOrder
          ? 'order:$orderId'
          : 'contact:${chat.sender.trim().toLowerCase()}';
      final order = hasOrder ? _findOrderByIdSync(orderId) : null;
      final contactName = hasOrder && chat.isCourier
          ? _resolveCourierDisplayName(
              orderId: orderId,
              preferredName: chat.sender,
            )
          : chat.sender;
      final orderMessages = hasOrder ? (_orderChats[orderId] ?? const []) : const [];
      final unreadFromOrder = orderMessages
          .where((m) => m['isMine'] != true && m['isRead'] != true)
          .length;

      final existing = threads[key];
      if (existing == null) {
        threads[key] = CustomerChatThreadModel(
          threadKey: key,
          contactName: contactName,
          lastMessage: chat.message,
          lastTime: chat.time,
          avatarPath: chat.avatarPath,
          unreadCount: hasOrder && orderMessages.isNotEmpty
              ? unreadFromOrder
              : (chat.isRead ? 0 : 1),
          isMerchant: chat.isMerchant,
          isCourier: chat.isCourier,
          isPromo: chat.isPromo,
          orderId: orderId,
          driverId: chat.driverId,
          chatId: chat.id,
          orderStatus: order?.status,
          storeName: order?.storeName,
        );
      } else {
        final nextName = _isPlaceholderContactName(existing.contactName) &&
                !_isPlaceholderContactName(contactName)
            ? contactName
            : existing.contactName;
        threads[key] = CustomerChatThreadModel(
          threadKey: key,
          contactName: nextName,
          lastMessage: existing.lastMessage,
          lastTime: existing.lastTime,
          avatarPath: existing.avatarPath,
          unreadCount: hasOrder && orderMessages.isNotEmpty
              ? unreadFromOrder
              : existing.unreadCount + (chat.isRead ? 0 : 1),
          isMerchant: existing.isMerchant || chat.isMerchant,
          isCourier: existing.isCourier || chat.isCourier,
          isPromo: existing.isPromo || chat.isPromo,
          orderId: existing.orderId ?? orderId,
          driverId: existing.driverId ?? chat.driverId,
          chatId: existing.chatId ?? chat.id,
          orderStatus: existing.orderStatus ?? order?.status,
          storeName: existing.storeName ?? order?.storeName,
        );
      }
    }
    return threads.values.toList();
  }

  Future<void> addCourierChatMessage({
    required String sender,
    required String message,
    String? targetCustomerId,
    String? orderId,
    String? driverId,
  }) async {
    await initialize();
    final targetOwnerId = await _resolveTargetCustomerOwnerId(
      targetCustomerId: targetCustomerId,
      orderId: orderId,
    );
    final normalizedName = _resolveCourierDisplayName(
      orderId: orderId,
      preferredName: sender,
    );
    final nowTime = _formatNowTime();
    final newChat = CustomerChatModel(
      id: 'chat_${DateTime.now().microsecondsSinceEpoch}',
      sender: normalizedName,
      message: message,
      time: nowTime,
      avatarPath: 'assets/images/ahmad_kurir.png',
      isRead: false,
      isCourier: true,
      orderId: orderId,
      driverId: driverId,
    );

    if (targetOwnerId == _customerOwnerId) {
      if (orderId != null && orderId.isNotEmpty) {
        _orderChats.putIfAbsent(orderId, () => []).add({
          'id': newChat.id,
          'sender': normalizedName,
          'message': message,
          'time': nowTime,
          'isMine': false,
          'isRead': false,
        });
        _upsertOrderThreadSummary(
          orderId: orderId,
          contactName: normalizedName,
          lastMessage: message,
          time: nowTime,
          isRead: false,
          driverId: driverId,
        );
        try {
          await _persistOrderChats();
        } catch (_) {}
      } else {
        _chats.insert(0, newChat);
      }
      await _persistChats();
      chatsNotifier.value++;
      return;
    }

    final orderChatKey = _userDataKeyFor(targetOwnerId, 'order_chats');
    if (orderId != null && orderId.isNotEmpty) {
      final savedMap = await LocalDatabase.instance.readJson(orderChatKey);
      final targetOrderChats = <String, List<Map<String, dynamic>>>{};
      if (savedMap is Map) {
        savedMap.forEach((k, v) {
          if (v is List) {
            targetOrderChats[k.toString()] = v
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
        });
      }
      targetOrderChats.putIfAbsent(orderId, () => []).add({
        'id': newChat.id,
        'sender': normalizedName,
        'message': message,
        'time': nowTime,
        'isMine': false,
        'isRead': false,
      });
      await LocalDatabase.instance.writeJson(orderChatKey, targetOrderChats);
    }

    final key = _userDataKeyFor(targetOwnerId, 'chats');
    final saved = await LocalDatabase.instance.readJson(key);
    final chats = saved is List
        ? saved
              .map(
                (entry) => ModelCodec.chatFromJson(
                  Map<String, dynamic>.from(entry as Map),
                ),
              )
              .toList()
        : List<CustomerChatModel>.from(mockCustomerChats);
    if (orderId != null && orderId.isNotEmpty) {
      chats.removeWhere((c) => c.orderId == orderId);
    }
    chats.insert(0, newChat);
    await LocalDatabase.instance.writeJson(
      key,
      chats.map(ModelCodec.chatToJson).toList(),
    );
  }

  Future<String> _resolveTargetCustomerOwnerId({
    String? targetCustomerId,
    String? orderId,
  }) async {
    if (targetCustomerId != null && targetCustomerId.isNotEmpty) {
      return targetCustomerId;
    }
    if (orderId != null && orderId.isNotEmpty) {
      final database = LocalDatabase.instance;
      final ownerIds = <String>{'usr_001', 'guest', _customerOwnerId};
      final accounts = await database.readJson('auth.accounts');
      if (accounts is List) {
        for (final account in accounts) {
          if (account is Map) {
            final id = account['id']?.toString();
            if (id != null && id.isNotEmpty) ownerIds.add(id);
          }
        }
      }
      for (final ownerId in ownerIds) {
        for (final bucket in const ['active_orders', 'history_orders']) {
          final data = await database.readJson(_userDataKeyFor(ownerId, bucket));
          if (data is! List) continue;
          final found = data.any(
            (entry) => entry is Map && entry['orderId']?.toString() == orderId,
          );
          if (found) return ownerId;
        }
      }
    }
    return _customerOwnerId;
  }

  Future<void> markChatRead(String chatId) async {
    await initialize();
    final idx = _chats.indexWhere((c) => c.id == chatId);
    if (idx == -1 || _chats[idx].isRead) return;
    final current = _chats[idx];
    _chats[idx] = CustomerChatModel(
      id: current.id,
      sender: current.sender,
      message: current.message,
      time: current.time,
      avatarPath: current.avatarPath,
      isRead: true,
      isMerchant: current.isMerchant,
      isCourier: current.isCourier,
      isPromo: current.isPromo,
      orderId: current.orderId,
      driverId: current.driverId,
    );
    await _persistChats();
    chatsNotifier.value++;
  }

  Future<void> markThreadRead({String? orderId, String? chatId}) async {
    await initialize();
    var changed = false;
    if (orderId != null && orderId.isNotEmpty) {
      final msgs = _orderChats[orderId];
      if (msgs != null) {
        for (final msg in msgs) {
          if (msg['isMine'] != true && msg['isRead'] != true) {
            msg['isRead'] = true;
            changed = true;
          }
        }
      }
      for (var i = 0; i < _chats.length; i++) {
        final current = _chats[i];
        if (current.orderId == orderId && !current.isRead) {
          _chats[i] = CustomerChatModel(
            id: current.id,
            sender: current.sender,
            message: current.message,
            time: current.time,
            avatarPath: current.avatarPath,
            isRead: true,
            isMerchant: current.isMerchant,
            isCourier: current.isCourier,
            isPromo: current.isPromo,
            orderId: current.orderId,
            driverId: current.driverId,
          );
          changed = true;
        }
      }
    } else if (chatId != null && chatId.isNotEmpty) {
      await markChatRead(chatId);
      return;
    }
    if (!changed) return;
    try {
      await _persistOrderChats();
      await _persistChats();
    } catch (_) {}
    chatsNotifier.value++;
  }

  void _recordDeletedMessagesForOrder(String orderId) {
    final deletedSet = _deletedOrderMessageKeys.putIfAbsent(
      orderId,
      () => <String>{},
    );
    final sources = [
      ...(_orderChats[orderId] ?? const <Map<String, dynamic>>[]),
      ...getMessagesForOrderSync(orderId),
    ];
    for (var i = 0; i < sources.length; i++) {
      final m = sources[i];
      final msgText = m['message']?.toString() ?? '';
      final msgTime = m['time']?.toString() ?? '';
      final msgId = m['id']?.toString() ?? '$i';
      deletedSet.add('$msgId|$msgText|$msgTime');
      deletedSet.add('fallback|$msgText|$msgTime|${m['isMine'] == true}');
    }
  }

  Future<void> deleteChatThread({
    String? orderId,
    String? chatId,
    String? threadKey,
  }) async {
    await activateForCurrentUser();
    var targetOrderId =
        (orderId != null && orderId.isNotEmpty) ? orderId : null;
    if (targetOrderId == null && chatId != null && chatId.isNotEmpty) {
      for (final c in _chats) {
        if (c.id == chatId && c.orderId != null && c.orderId!.isNotEmpty) {
          targetOrderId = c.orderId;
          break;
        }
      }
    }

    if (targetOrderId != null) {
      _recordDeletedMessagesForOrder(targetOrderId);
      _orderChats.remove(targetOrderId);
      _chats.removeWhere((c) => c.orderId == targetOrderId);
    } else if (threadKey != null && threadKey.startsWith('contact:')) {
      final contactKey = threadKey.substring('contact:'.length);
      _chats.removeWhere(
        (c) =>
            (c.orderId == null || c.orderId!.isEmpty) &&
            c.sender.trim().toLowerCase() == contactKey,
      );
    } else if (chatId != null && chatId.isNotEmpty) {
      _chats.removeWhere((c) => c.id == chatId);
    }

    try {
      await _persistOrderChats();
      await _persistChats();
      await _persistDeletedChatKeys();
    } catch (_) {}
    chatsNotifier.value++;
  }

  Future<void> clearAllChatThreads() async {
    await activateForCurrentUser();
    final orderIds = <String>{
      ..._orderChats.keys,
      for (final c in _chats)
        if (c.orderId != null && c.orderId!.isNotEmpty) c.orderId!,
    };
    for (final oid in orderIds) {
      _recordDeletedMessagesForOrder(oid);
    }
    _orderChats.clear();
    _chats.clear();
    try {
      await _persistOrderChats();
      await _persistChats();
      await _persistDeletedChatKeys();
    } catch (_) {}
    chatsNotifier.value++;
  }

  Future<void> addCustomerReply({
    required String recipientName,
    required String message,
    bool isCourier = false,
    bool isMerchant = false,
    String? orderId,
    String? driverId,
  }) async {
    await activateForCurrentUser();
    final text = message.trim();
    if (text.isEmpty || !isCourier) return;
    if (ApiClient.instance.isEnabled &&
        ApiClient.instance.token != null &&
        orderId != null &&
        orderId.isNotEmpty) {
      await ApiClient.instance.post('/orders/$orderId/chat', {'message': text});
    }
    final user = AuthRepository().currentUser;
    final contactName = _resolveCourierDisplayName(
      orderId: orderId,
      preferredName: recipientName,
    );
    final nowTime = _formatNowTime();
    if (orderId != null && orderId.isNotEmpty) {
      _orderChats.putIfAbsent(orderId, () => []).add({
        'id': 'reply_${DateTime.now().microsecondsSinceEpoch}',
        'sender': user?.name ?? 'Anda',
        'message': text,
        'time': nowTime,
        'isMine': true,
        'isRead': true,
      });
      _upsertOrderThreadSummary(
        orderId: orderId,
        contactName: contactName,
        lastMessage: 'Anda: $text',
        time: nowTime,
        isRead: true,
        driverId: driverId,
      );
      try {
        await _persistOrderChats();
      } catch (_) {}
    } else {
      _chats.insert(
        0,
        CustomerChatModel(
          id: 'reply_${DateTime.now().microsecondsSinceEpoch}',
          sender: contactName,
          message: 'Anda: $text',
          time: nowTime,
          avatarPath: 'assets/images/ahmad_kurir.png',
          isRead: true,
          isCourier: true,
          orderId: orderId,
          driverId: driverId,
        ),
      );
    }
    await _persistChats();
    chatsNotifier.value++;
    await DriverRepository().addCustomerReplyForCourier(
      customerName: user?.name ?? 'Pelanggan',
      customerId: user?.id,
      message: text,
      orderId: orderId,
      driverId: driverId,
    );
  }
}

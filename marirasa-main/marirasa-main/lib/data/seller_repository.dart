import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ui_marirasa/data/api_client.dart';
import 'package:ui_marirasa/data/auth_repository.dart';
import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/data/local_database.dart';
import 'package:ui_marirasa/data/model_codec.dart';
import 'package:ui_marirasa/models/models.dart';

class SellerRepository {
  static final SellerRepository _instance = SellerRepository._internal();
  factory SellerRepository() => _instance;
  SellerRepository._internal();

  List<MenuModel> _menus = List.from(mockMenus);
  List<OrderModel> _orders = List.from(mockOrders);
  String _ownerId = 'seller_001';
  String _currentStoreId = 's1';
  Future<void>? _initialization;
  bool _initialized = false;
  bool _syncingOrders = false;
  Timer? _tempCloseTimer;

  String get currentStoreId => _currentStoreId;
  String get currentSellerId => _ownerId;

  Future<void> initialize() {
    if (_initialized) return Future.value();
    return _initialization ??= _loadFromDatabase().then((_) {
      _initialized = true;
    });
  }

  @visibleForTesting
  void resetForTesting() {
    for (final timers in _orderTimers.values) {
      for (final timer in timers) {
        timer.cancel();
      }
    }
    _orderTimers.clear();
    _tempCloseTimer?.cancel();
    _tempCloseTimer = null;
    _menus = List.from(mockMenus);
    _orders = List.from(mockOrders);
    _ownerId = 'seller_001';
    _currentStoreId = 's1';
    _storeProfile = _defaultProfile();
    _initialization = null;
    _initialized = false;
    _syncingOrders = false;
  }

  Future<void> _loadFromDatabase() async {
    final user = AuthRepository().currentUser;
    if (user?.role == 'seller') {
      _ownerId = user!.id;
      _currentStoreId = _storeIdFor(_ownerId);
    }
    await _loadCurrentSellerData();
  }

  String _storeIdFor(String ownerId) => switch (ownerId) {
    'seller_001' => 's1',
    'seller_lauk' => 's2',
    'seller_iwak' => 's3',
    'seller_mamang' => 's4',
    _ => 'store_$ownerId',
  };

  String? _sellerIdForStoreId(String storeId) => switch (storeId) {
    's1' => 'seller_001',
    's2' => 'seller_lauk',
    's3' => 'seller_iwak',
    's4' => 'seller_mamang',
    _ when storeId.startsWith('store_') => storeId.substring('store_'.length),
    _ => null,
  };

  List<MenuModel> _defaultMenusForCurrentStore() =>
      _defaultMenusForStore(_currentStoreId);

  List<MenuModel> _defaultMenusForStore(String storeId) => switch (storeId) {
    's1' => List.from(mockMenus),
    's2' => [
      MenuModel(
        id: 'p5',
        name: 'Ayam bawang putih 1 box',
        price: 35000,
        category: 'Makanan Utama',
        description: 'Ayam marinasi bawang putih harum',
        imagePath: 'assets/images/ayam_bawang_putih.png',
        stock: 15,
      ),
    ],
    's3' => [
      MenuModel(
        id: 'p6',
        name: 'Ayam terasi daun jeruk 1 box',
        price: 35000,
        category: 'Makanan Utama',
        description: 'Ayam marinasi terasi daun jeruk',
        imagePath: 'assets/images/ayam_terasi_daun_jeruk.png',
        stock: 0,
        isPreOrder: true,
        preOrderEta: 'PO 1 Hari',
      ),
    ],
    's4' => [
      MenuModel(
        id: 'p7',
        name: 'Pepes patin 1 box',
        price: 35000,
        category: 'Makanan Utama',
        description: 'Pepesan ikan patin sedap gurih',
        imagePath: 'assets/images/pepes_patin.png',
        stock: 6,
      ),
    ],
    _ => [],
  };

  List<OrderModel> _defaultOrdersForCurrentStore() =>
      _defaultOrdersForStore(_currentStoreId);

  List<OrderModel> _defaultOrdersForStore(String storeId) => switch (storeId) {
    's1' => List.from(mockOrders),
    's2' => [
      OrderModel(
        orderId: 'MR-908301',
        storeId: 's2',
        customerId: 'usr_001',
        customerName: 'Andi Ulin',
        customerPhone: '081234567890',
        orderTime: '12:42',
        orderType: 'Pengantaran',
        items: [OrderItem(name: 'Ayam bawang putih', qty: 2, size: '1 box')],
        totalPrice: 70000,
        deliveryFee: 9000,
        status: 'Siap Diambil',
        isPreOrder: false,
        deliveryAddress: 'Jl. A. Yani Km 32 No. 45, Banjarbaru',
        paymentMethod: 'COD',
      ),
    ],
    's3' => [
      OrderModel(
        orderId: 'MR-908302',
        storeId: 's3',
        customerId: 'usr_001',
        customerName: 'Andi Ulin',
        customerPhone: '081234567890',
        orderTime: '12:45',
        orderType: 'Pengantaran',
        items: [
          OrderItem(name: 'Ayam terasi daun jeruk', qty: 1, size: '1 box'),
        ],
        totalPrice: 35000,
        deliveryFee: 10000,
        status: 'Siap Diambil',
        isPreOrder: false,
        deliveryAddress: 'Komplek Bumi Cahaya Bintang Blok C2',
        paymentMethod: 'Saldoku',
      ),
    ],
    _ => [],
  };

  String _menuIdFromProductId(String productId, String storeId) {
    if (storeId == 's1') {
      return switch (productId) {
        'p1' => '1',
        'p2' => '2',
        'p3' => '3',
        'p4' => '4',
        _ when productId.startsWith('s1_') => productId.substring(3),
        _ => productId,
      };
    }
    final prefix = '${storeId}_';
    if (productId.startsWith(prefix)) {
      return productId.substring(prefix.length);
    }
    return productId;
  }

  String _productIdFromMenuId(String menuId, String storeId) {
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

  int getActiveOrderCount() => _orders
      .where(
        (o) =>
            o.status == 'Baru' ||
            o.status == 'Diproses' ||
            o.status == 'Siap Diambil',
      )
      .length;

  Future<void> adjustMenuStockForProduct({
    required String storeId,
    required String productId,
    required int delta,
  }) async {
    await initialize();
    final ownerId = _sellerIdForStoreId(storeId);
    if (ownerId == null || ownerId.isEmpty) return;
    final menuId = _menuIdFromProductId(productId, storeId);

    if (ownerId == _ownerId) {
      final idx = _menus.indexWhere((m) => m.id == menuId);
      if (idx == -1 || _menus[idx].isPreOrder) return;
      final nextStock = (_menus[idx].stock + delta).clamp(0, 999999);
      _menus[idx] = _menus[idx].copyWith(stock: nextStock);
      await _persistMenus();
      return;
    }

    final key = _dataKey('menus', ownerId: ownerId);
    final savedMenus = await LocalDatabase.instance.readJson(key);
    final menus = savedMenus is List
        ? savedMenus
              .map(
                (entry) => ModelCodec.menuFromJson(
                  Map<String, dynamic>.from(entry as Map),
                ),
              )
              .toList()
        : _defaultMenusForStore(storeId);
    final idx = menus.indexWhere((m) => m.id == menuId);
    if (idx == -1 || menus[idx].isPreOrder) return;
    final nextStock = (menus[idx].stock + delta).clamp(0, 999999);
    menus[idx] = menus[idx].copyWith(stock: nextStock);
    await LocalDatabase.instance.writeJson(
      key,
      menus.map(ModelCodec.menuToJson).toList(),
    );
  }

  Future<void> _restoreOrderStock(OrderModel order) async {
    if (order.isPreOrder) return;
    var changed = false;
    for (final item in order.items) {
      final cleanName = item.name.replaceAll(' (PO)', '').trim().toLowerCase();
      final idx = _menus.indexWhere((m) {
        final menuName = m.name.toLowerCase();
        return menuName == cleanName || menuName.startsWith(cleanName);
      });
      if (idx == -1 || _menus[idx].isPreOrder) continue;
      final menu = _menus[idx];
      _menus[idx] = menu.copyWith(stock: menu.stock + item.qty);
      changed = true;
      await CustomerRepository().applyStockDeltaFromSeller(
        storeId: _currentStoreId,
        productId: _productIdFromMenuId(menu.id, _currentStoreId),
        delta: item.qty,
      );
    }
    if (changed) {
      await _persistMenus();
    }
  }

  String _dataKey(String name, {String? ownerId}) {
    final id = ownerId ?? _ownerId;
    return id == 'seller_001' ? 'seller.$name' : 'seller.user.$id.$name';
  }

  Future<void> _loadCurrentSellerData() async {
    final database = LocalDatabase.instance;
    await database.initialize();
    final isDemoSeller = _ownerId == 'seller_001';
    _storeProfile = _defaultProfile();
    final savedMenus = await database.readJson(_dataKey('menus'));
    final savedOrders = await database.readJson(_dataKey('orders'));
    final savedProfile = await database.readJson(_dataKey('profile'));
    if (savedMenus is List) {
      _menus = savedMenus
          .map(
            (entry) => ModelCodec.menuFromJson(
              Map<String, dynamic>.from(entry as Map),
            ),
          )
          .toList();
    } else {
      _menus = _defaultMenusForCurrentStore();
      await _persistMenus();
    }
    if (savedOrders is List) {
      _orders = savedOrders
          .map(
            (entry) => ModelCodec.sellerOrderFromJson(
              Map<String, dynamic>.from(entry as Map),
            ),
          )
          .toList();
    } else {
      _orders = isDemoSeller
          ? List.from(mockOrders)
          : _defaultOrdersForCurrentStore();
      await _persistOrders();
    }
    if (savedProfile is Map) {
      _storeProfile = _profileFromJson(Map<String, dynamic>.from(savedProfile));
    } else {
      await _persistProfile();
    }
    await _syncTemporaryCloseTimer();
    for (final menu in _menus) {
      await CustomerRepository().applySellerMenu(menu);
    }
    _initInitialTimers();
  }

  Future<void> activateForCurrentSeller() async {
    await initialize();
    final user = AuthRepository().currentUser;
    if (user == null || user.role != 'seller') return;
    if (user.id != _ownerId) {
      for (final timers in _orderTimers.values) {
        for (final timer in timers) {
          timer.cancel();
        }
      }
      _orderTimers.clear();
      _tempCloseTimer?.cancel();
      _tempCloseTimer = null;
      _ownerId = user.id;
      _currentStoreId = _storeIdFor(_ownerId);
      await _loadCurrentSellerData();
    }
    if (_canUseSellerApi) {
      await _syncOrdersFromRemote(notifyIfChanged: false);
      await _syncMenusFromRemote();
    }
    ordersNotifier.value++;
  }

  Future<void> ensureStoreForCurrentSeller() async {
    await initialize();
    final user = AuthRepository().currentUser;
    if (user == null || user.role != 'seller') return;
    if (_canUseSellerApi) return;
    final customerRepository = CustomerRepository();
    if (await customerRepository.hasStore(_currentStoreId)) return;

    _storeProfile.isOpen = false;
    await customerRepository.registerStoreForCurrentSeller(_storeProfile);
    await _persistProfile();
  }

  Future<void> _persistMenus() => LocalDatabase.instance.writeJson(
    _dataKey('menus'),
    _menus.map(ModelCodec.menuToJson).toList(),
  );

  Future<void> _persistOrders() => LocalDatabase.instance.writeJson(
    _dataKey('orders'),
    _orders.map(ModelCodec.sellerOrderToJson).toList(),
  );

  Map<String, dynamic> _profileToJson(StoreProfileData profile) => {
    'name': profile.name,
    'category': profile.category,
    'description': profile.description,
    'address': profile.address,
    'phone': profile.phone,
    'email': profile.email,
    'isHalalCertified': profile.isHalalCertified,
    'isOpen': profile.isOpen,
    'temporaryCloseUntil': ?profile.temporaryCloseUntil?.toIso8601String(),
    'temporaryCloseDuration': ?profile.temporaryCloseDuration,
    'operatingHours': profile.operatingHours,
  };

  StoreProfileData _profileFromJson(Map<String, dynamic> json) =>
      StoreProfileData(
        name: json['name']?.toString() ?? _storeProfile.name,
        category: json['category']?.toString() ?? _storeProfile.category,
        description:
            json['description']?.toString() ?? _storeProfile.description,
        address: json['address']?.toString() ?? _storeProfile.address,
        phone: json['phone']?.toString() ?? _storeProfile.phone,
        email: json['email']?.toString() ?? _storeProfile.email,
        isHalalCertified: json['isHalalCertified'] as bool? ?? true,
        isOpen: json['isOpen'] as bool? ?? true,
        temporaryCloseUntil: json['temporaryCloseUntil'] == null
            ? null
            : DateTime.tryParse(json['temporaryCloseUntil'].toString()),
        temporaryCloseDuration: json['temporaryCloseDuration']?.toString(),
        operatingHours: Map<String, String>.from(
          (json['operatingHours'] as Map?) ?? _storeProfile.operatingHours,
        ),
      );

  Future<void> _syncTemporaryCloseTimer() async {
    _tempCloseTimer?.cancel();
    _tempCloseTimer = null;
    final closeUntil = _storeProfile.temporaryCloseUntil;
    if (closeUntil == null) return;
    final remaining = closeUntil.difference(DateTime.now());
    if (remaining <= Duration.zero) {
      await _reopenAfterTemporaryClose();
      return;
    }
    _storeProfile.isOpen = false;
    _tempCloseTimer = Timer(remaining, () {
      unawaited(_reopenAfterTemporaryClose());
    });
  }

  Future<void> _reopenAfterTemporaryClose() async {
    _tempCloseTimer?.cancel();
    _tempCloseTimer = null;
    _storeProfile
      ..isOpen = true
      ..temporaryCloseUntil = null
      ..temporaryCloseDuration = null;
    await _persistProfile();
    await CustomerRepository().updatePrimaryStoreProfile(_storeProfile);
  }

  Future<void> _persistProfile() => LocalDatabase.instance.writeJson(
    _dataKey('profile'),
    _profileToJson(_storeProfile),
  );

  void _initInitialTimers() {
    for (final order in _orders) {
      if (order.status == 'Diproses' && !order.isPreOrder) {
        final prepTimer = Timer(const Duration(minutes: 1), () {
          final currentIdx = _orders.indexWhere(
            (o) => o.orderId == order.orderId,
          );
          if (currentIdx != -1 && _orders[currentIdx].status == 'Diproses') {
            unawaited(updateOrderStatus(order.orderId, 'Siap Diambil'));
          }
        });
        _orderTimers.putIfAbsent(order.orderId, () => []).add(prepTimer);
      }
    }
  }

  StoreProfileData _storeProfile = StoreProfileData(
    name: 'Tumbas Segar',
    category: 'Aneka Lauk & Sayur',
    description: 'Aneka marinasi segar',
    address: 'Jl. Merdeka No. 12, Banjarmasin',
    phone: '0812-3456-7890',
    email: 'tumbassegar@marirasa.com',
    isHalalCertified: true,
    isOpen: true,
    operatingHours: {
      'Senin - Jumat': '08:00 - 21:00',
      'Sabtu - Minggu': '08:00 - 22:00',
    },
  );

  StoreProfileData _defaultProfile() {
    final user = AuthRepository().currentUser;
    if (_ownerId == 'seller_001') {
      return StoreProfileData(
        name: 'Tumbas Segar',
        category: 'Aneka Lauk & Sayur',
        description: 'Aneka marinasi segar',
        address: 'Jl. Merdeka No. 12, Banjarmasin',
        phone: '0812-3456-7890',
        email: 'tumbassegar@marirasa.com',
        isHalalCertified: true,
        isOpen: true,
        operatingHours: {
          'Senin - Jumat': '08:00 - 21:00',
          'Sabtu - Minggu': '08:00 - 22:00',
        },
      );
    }
    return StoreProfileData(
      name: user?.name ?? 'Toko baru',
      category: 'Makanan & Minuman',
      description: 'Toko baru MariRasa',
      address: '',
      phone: user?.phone ?? '',
      email: user?.email ?? '',
      operatingHours: {
        'Senin - Jumat': '08:00 - 21:00',
        'Sabtu - Minggu': '08:00 - 22:00',
      },
    );
  }

  // Dashboard
  Future<SellerDashboardSummary> getDashboardSummary({
    bool syncRemote = true,
  }) async {
    await initialize();
    double? remoteTodayRevenue;
    if (syncRemote && _canUseSellerApi) {
      await _syncOrdersFromRemote(notifyIfChanged: false);
      final dashRes = await ApiClient.instance.get('/seller/dashboard');
      if (dashRes != null && dashRes['statusCode'] == 200) {
        final data = dashRes['data'] as Map<String, dynamic>?;
        final remoteName = data?['storeName']?.toString() ?? '';
        if (remoteName.isNotEmpty && remoteName != _storeProfile.name) {
          _storeProfile.name = remoteName;
          try {
            await _persistProfile();
          } catch (_) {}
        }
        remoteTodayRevenue = (data?['todayRevenue'] as num?)?.toDouble();
      }
    }
    final now = DateTime.now();
    final todayOrders = _orders
        .where(
          (order) =>
              order.createdAt.year == now.year &&
              order.createdAt.month == now.month &&
              order.createdAt.day == now.day,
        )
        .toList();
    final todayRevenue =
        remoteTodayRevenue ??
        todayOrders
            .where((order) => order.status == 'Selesai')
            .fold<double>(0, (sum, order) => sum + order.totalPrice);
    final store = await CustomerRepository().getStoreById(_currentStoreId);
    return SellerDashboardSummary(
      storeName: _storeProfile.name,
      dateText: _formatDate(now),
      todayRevenue: todayRevenue,
      targetRevenue: 5000000,
      totalOrders: todayOrders.length,
      pendingOrders: todayOrders.where((o) => o.status == 'Baru').length,
      rating: store?.rating ?? (_ownerId == 'seller_001' ? 4.8 : 0.0),
      recentOrders: (List<OrderModel>.from(
        _orders,
      )..sort((a, b) => b.createdAt.compareTo(a.createdAt))).take(5).toList(),
    );
  }

  bool get _canUseSellerApi =>
      ApiClient.instance.isEnabled &&
      ApiClient.instance.token != null &&
      AuthRepository().currentUser?.role == 'seller';

  String _ordersSignature(List<OrderModel> orders) => orders
      .map((o) => '${o.orderId}|${o.status}|${o.totalPrice}|${o.items.length}')
      .join(';');

  Future<void> _syncMenusFromRemote() async {
    if (!_canUseSellerApi) return;
    final res = await ApiClient.instance.get('/seller/menus');
    if (res == null || res['statusCode'] != 200) return;
    final list = (res['data'] as Map<String, dynamic>)['menus'];
    if (list is! List) return;
    _menus = list
        .map(
          (entry) => ModelCodec.menuFromJson(
            Map<String, dynamic>.from(entry as Map),
          ),
        )
        .toList();
    try {
      await _persistMenus();
    } catch (_) {}
  }

  Future<bool> _syncOrdersFromRemote({bool notifyIfChanged = true}) async {
    if (!_canUseSellerApi || _syncingOrders) return false;
    _syncingOrders = true;
    try {
      final res = await ApiClient.instance.get('/seller/orders');
      if (res == null || res['statusCode'] != 200) return false;
      final list = (res['data'] as Map<String, dynamic>)['orders'];
      if (list is! List) return false;
      final now = DateTime.now();
      final parsed = <OrderModel>[];
      for (var i = 0; i < list.length; i++) {
        final raw = Map<String, dynamic>.from(list[i] as Map);
        if ((raw['storeId']?.toString() ?? '').isEmpty) {
          raw['storeId'] = _currentStoreId;
        }
        if ((raw['createdAt']?.toString() ?? '').isEmpty) {
          raw['createdAt'] = now
              .subtract(Duration(seconds: i))
              .toIso8601String();
        }
        parsed.add(ModelCodec.sellerOrderFromJson(raw));
      }
      final beforeSig = _ordersSignature(_orders);
      final afterSig = _ordersSignature(parsed);
      _orders = parsed;
      try {
        await _persistOrders();
      } catch (_) {}
      if (notifyIfChanged && beforeSig != afterSig) {
        ordersNotifier.value++;
      }
      return beforeSig != afterSig;
    } finally {
      _syncingOrders = false;
    }
  }

  Future<bool> refreshOrdersFromRemote() async {
    await initialize();
    return _syncOrdersFromRemote(notifyIfChanged: true);
  }

  Future<void> refreshMenusFromRemote() async {
    await initialize();
    await _syncMenusFromRemote();
  }

  Future<StoreProfileData> refreshProfileFromRemote() async {
    await initialize();
    if (_canUseSellerApi) {
      final res = await ApiClient.instance.get('/seller/dashboard');
      if (res != null && res['statusCode'] == 200) {
        final name =
            (res['data'] as Map<String, dynamic>?)?['storeName']?.toString() ??
            '';
        if (name.isNotEmpty && name != _storeProfile.name) {
          _storeProfile.name = name;
          try {
            await _persistProfile();
          } catch (_) {}
        }
      }
    }
    return _storeProfile;
  }

  // Menus
  Future<List<MenuModel>> getMenus({
    String category = 'Semua',
    String query = '',
  }) async {
    await initialize();
    await _syncMenusFromRemote();
    return _menus.where((m) {
      final matchCategory = category == 'Semua' || m.category == category;
      final matchSearch = m.name.toLowerCase().contains(query.toLowerCase());
      return matchCategory && matchSearch;
    }).toList();
  }

  Future<void> addMenu(MenuModel menu) async {
    await initialize();
    if (_canUseSellerApi) {
      await ApiClient.instance.post('/seller/menus', {
        'name': menu.name,
        'price': menu.price,
        'category': menu.category,
        'description': menu.description,
        'stock': menu.stock,
        'is_preorder': menu.isPreOrder,
        'preorder_eta': menu.preOrderEta,
        'image_path': menu.imagePath,
      });
      await _syncMenusFromRemote();
    } else {
      _menus.insert(0, menu);
      await _persistMenus();
    }
    await CustomerRepository().applySellerMenu(menu);
  }

  Future<void> updateMenu(MenuModel updated) async {
    await initialize();
    if (_canUseSellerApi) {
      await ApiClient.instance.put('/seller/menus/${updated.id}', {
        'name': updated.name,
        'price': updated.price,
        'description': updated.description,
        'stock': updated.stock,
        'is_available': updated.isAvailable,
        'is_preorder': updated.isPreOrder,
        'preorder_eta': updated.preOrderEta,
        'is_favorite': updated.isFavorite,
      });
    }
    final index = _menus.indexWhere((m) => m.id == updated.id);
    if (index != -1) {
      _menus[index] = updated;
      await _persistMenus();
      await CustomerRepository().applySellerMenu(updated);
    }
  }

  Future<void> deleteMenu(String id) async {
    await initialize();
    if (_canUseSellerApi) {
      await ApiClient.instance.delete('/seller/menus/$id');
    }
    _menus.removeWhere((m) => m.id == id);
    await _persistMenus();
    await CustomerRepository().removeSellerMenu(id);
  }

  Future<void> toggleMenuAvailability(String id) async {
    await initialize();
    final index = _menus.indexWhere((m) => m.id == id);
    if (index != -1) {
      _menus[index].isAvailable = !_menus[index].isAvailable;
      if (_canUseSellerApi) {
        await ApiClient.instance.put('/seller/menus/$id', {
          'is_available': _menus[index].isAvailable,
        });
      }
      await _persistMenus();
      await CustomerRepository().applySellerMenu(_menus[index]);
    }
  }

  Future<void> toggleMenuFavorite(String id) async {
    await initialize();
    final index = _menus.indexWhere((m) => m.id == id);
    if (index != -1) {
      _menus[index].isFavorite = !_menus[index].isFavorite;
      if (_canUseSellerApi) {
        await ApiClient.instance.put('/seller/menus/$id', {
          'is_favorite': _menus[index].isFavorite,
        });
      }
      await _persistMenus();
    }
  }

  // Orders
  final ValueNotifier<int> ordersNotifier = ValueNotifier<int>(0);

  int getOrderCountByStatus(String status) {
    if (status == 'Semua') return _orders.length;
    return _orders.where((o) => o.status == status).length;
  }

  Future<void> addIncomingOrder(OrderModel order, {String? storeId}) async {
    await initialize();
    var ownerId = _ownerId;
    if (storeId != null) {
      final store = await CustomerRepository().getStoreById(storeId);
      ownerId = _sellerIdForStoreId(storeId) ?? store?.sellerId ?? '';
    }
    if (ownerId.isEmpty) {
      throw StateError('Pemilik toko untuk $storeId tidak ditemukan');
    }
    final routedOrder = storeId == null
        ? order
        : order.copyWith(storeId: storeId);
    if (ownerId == _ownerId) {
      _orders.insert(0, routedOrder);
      await _persistOrders();
      ordersNotifier.value++;
      return;
    }

    final database = LocalDatabase.instance;
    final key = _dataKey('orders', ownerId: ownerId);
    final savedOrders = await database.readJson(key);
    final orders = savedOrders is List
        ? savedOrders
              .map(
                (entry) => ModelCodec.sellerOrderFromJson(
                  Map<String, dynamic>.from(entry as Map),
                ),
              )
              .toList()
        : _defaultOrdersForStore(_storeIdFor(ownerId));
    orders.insert(0, routedOrder);
    await database.writeJson(
      key,
      orders.map(ModelCodec.sellerOrderToJson).toList(),
    );
  }

  Future<List<OrderModel>> getOrdersByStatus(
    String status, {
    bool syncRemote = true,
  }) async {
    await initialize();
    if (syncRemote) {
      await _syncOrdersFromRemote(notifyIfChanged: false);
    }
    if (status == 'Semua') return List.from(_orders);
    return _orders.where((o) => o.status == status).toList();
  }

  final Map<String, List<Timer>> _orderTimers = {};

  void _cancelOrderTimers(String orderId) {
    if (_orderTimers.containsKey(orderId)) {
      for (final t in _orderTimers[orderId]!) {
        t.cancel();
      }
      _orderTimers.remove(orderId);
    }
  }

  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    await initialize();
    if (_canUseSellerApi) {
      await ApiClient.instance.post('/seller/orders/$orderId/status', {
        'status': newStatus,
      });
    }
    final index = _orders.indexWhere((o) => o.orderId == orderId);
    if (index != -1) {
      _orders[index].status = newStatus;
      await _persistOrders();

      // Publikasikan ke kurir lebih dulu sebelum menyinkronkan status ke pelanggan.
      if (newStatus == 'Siap Diambil') {
        final order = _orders[index];
        final store = await CustomerRepository().getStoreById(order.storeId);
        await DriverRepository().publishReadyOrderFromSeller(
          order: order,
          store: store,
        );
      }

      ordersNotifier.value++;
      await CustomerRepository().syncOrderStatusFromSeller(orderId, newStatus);

      // Batalkan timer berjalan sebelumnya jika status berubah
      _cancelOrderTimers(orderId);

      // 1. Alur saat Mitra menerima pesanan -> 'Diproses' (Menyiapkan marinasi)
      //    Pesanan ready langsung disiapkan otomatis (1 menit) -> siap diambil kurir
      //    Pesanan ready tidak perlu menunggu pre-order!
      if (newStatus == 'Diproses') {
        final order = _orders[index];
        if (!order.isPreOrder) {
          final prepTimer = Timer(const Duration(minutes: 1), () {
            final currentIdx = _orders.indexWhere((o) => o.orderId == orderId);
            if (currentIdx != -1 && _orders[currentIdx].status == 'Diproses') {
              unawaited(updateOrderStatus(orderId, 'Siap Diambil'));
            }
          });
          _orderTimers.putIfAbsent(orderId, () => []).add(prepTimer);
        }
      }
    }
  }

  Future<void> syncOrderStatusFromDriver(
    String orderId,
    String newStatus,
  ) async {
    await initialize();
    final index = _orders.indexWhere((o) => o.orderId == orderId);
    if (index != -1) {
      _orders[index].status = newStatus;
      await _persistOrders();
      _cancelOrderTimers(orderId);
      ordersNotifier.value++;
    }

    final database = LocalDatabase.instance;
    final ownerIds = <String>{'seller_001'};
    final accounts = await database.readJson('auth.accounts');
    if (accounts is List) {
      for (final account in accounts) {
        if (account is Map) {
          final id = account['id']?.toString();
          final roles = (account['roles'] as List?)
              ?.map((r) => r.toString())
              .toSet();
          if (id != null &&
              id.isNotEmpty &&
              (roles?.contains('seller') ?? account['role'] == 'seller')) {
            ownerIds.add(id);
          }
        }
      }
    }

    for (final ownerId in ownerIds) {
      if (ownerId == _ownerId) continue;
      final key = _dataKey('orders', ownerId: ownerId);
      final savedOrders = await database.readJson(key);
      final List<OrderModel> orders;
      if (savedOrders is List) {
        orders = savedOrders
            .map(
              (entry) => ModelCodec.sellerOrderFromJson(
                Map<String, dynamic>.from(entry as Map),
              ),
            )
            .toList();
      } else {
        final defaults = _defaultOrdersForStore(_storeIdFor(ownerId));
        if (!defaults.any((o) => o.orderId == orderId)) continue;
        orders = defaults;
      }
      final idx = orders.indexWhere((o) => o.orderId == orderId);
      if (idx != -1 && orders[idx].status != newStatus) {
        orders[idx].status = newStatus;
        await database.writeJson(
          key,
          orders.map(ModelCodec.sellerOrderToJson).toList(),
        );
      }
    }
  }

  Future<void> syncOrderStatusFromCustomer(
    String orderId,
    String newStatus,
  ) async {
    await initialize();
    final index = _orders.indexWhere((o) => o.orderId == orderId);
    if (index != -1) {
      _orders[index].status = newStatus;
      await _persistOrders();
      _cancelOrderTimers(orderId);
      ordersNotifier.value++;
    }
  }

  Future<void> rejectOrder(String orderId) async {
    await initialize();
    if (_canUseSellerApi) {
      await ApiClient.instance.post('/seller/orders/$orderId/status', {
        'status': 'Ditolak',
      });
    }
    final index = _orders.indexWhere((o) => o.orderId == orderId);
    if (index != -1) {
      _cancelOrderTimers(orderId);
      final rejected = _orders[index];
      if (rejected.status == 'Ditolak') return;
      rejected.status = 'Ditolak';
      await _persistOrders();
      await _restoreOrderStock(rejected);
      await DriverRepository().cancelDeliveryForOrder(orderId);
      ordersNotifier.value++;
      await CustomerRepository().syncOrderStatusFromSeller(orderId, 'Ditolak');
    }
  }

  // Reports
  Future<SellerSalesReport> getSalesReport(
    String period, {
    bool syncRemote = true,
  }) async {
    await initialize();
    if (syncRemote) {
      await _syncOrdersFromRemote(notifyIfChanged: false);
    }
    final now = DateTime.now();
    final interval = _reportInterval(period, now);
    final includedOrders = _orders
        .where(
          (order) =>
              !order.createdAt.isBefore(interval.$1) &&
              order.createdAt.isBefore(interval.$2) &&
              order.status != 'Ditolak',
        )
        .toList();
    final completedOrders = includedOrders
        .where((order) => order.status == 'Selesai')
        .toList();
    final revenue = completedOrders.fold<double>(
      0,
      (sum, order) => sum + order.totalPrice,
    );
    final bucketAmounts = List<double>.filled(interval.$3.length, 0);
    for (final order in completedOrders) {
      final index = _reportBucket(
        order.createdAt,
        period,
        bucketAmounts.length,
      );
      bucketAmounts[index] += order.totalPrice;
    }
    final peak = bucketAmounts.fold<double>(
      0,
      (current, amount) => amount > current ? amount : current,
    );
    final chartData = bucketAmounts
        .map((amount) => peak == 0 ? 0.0 : amount / peak)
        .toList();
    final itemTotals = <String, ({double revenue, int portions})>{};
    for (final order in completedOrders) {
      final quantity = order.items.fold<int>(0, (sum, item) => sum + item.qty);
      for (final item in order.items) {
        final previous = itemTotals[item.name];
        itemTotals[item.name] = (
          revenue:
              (previous?.revenue ?? 0) +
              (quantity == 0 ? 0 : order.totalPrice * item.qty / quantity),
          portions: (previous?.portions ?? 0) + item.qty,
        );
      }
    }
    final topItems = itemTotals.entries.toList()
      ..sort(
        (left, right) => right.value.revenue.compareTo(left.value.revenue),
      );
    final ordersCount = includedOrders.length;

    return SellerSalesReport(
      period: period,
      totalRevenue: revenue,
      totalOrders: ordersCount,
      avgOrderValue: revenue / (ordersCount == 0 ? 1 : ordersCount),
      chartData: chartData,
      chartLabels: interval.$3,
      topSellingItems: topItems
          .take(5)
          .map(
            (entry) => DailySalesItem(
              name: entry.key,
              price: entry.value.portions == 0
                  ? 0
                  : entry.value.revenue / entry.value.portions,
              portions: entry.value.portions,
            ),
          )
          .toList(),
    );
  }

  // Store Profile & Settings
  StoreProfileData getStoreProfile() => _storeProfile;

  // Seller Payouts
  Future<List<Map<String, dynamic>>> getPayoutHistory() async {
    await initialize();
    if (_canUseSellerApi) {
      final res = await ApiClient.instance.get('/seller/payouts');
      if (res != null && res['statusCode'] == 200) {
        final list = (res['data'] as Map<String, dynamic>)['payouts'];
        if (list is List) {
          final remote = list
              .map((entry) => Map<String, dynamic>.from(entry as Map))
              .toList();
          await LocalDatabase.instance.writeJson(_dataKey('payouts'), remote);
          return remote;
        }
      }
    }
    final saved = await LocalDatabase.instance.readJson(_dataKey('payouts'));
    if (saved is! List) return [];
    return saved
        .map((entry) => Map<String, dynamic>.from(entry as Map))
        .toList();
  }

  Future<double> getWithdrawableBalance() async {
    await initialize();
    if (_canUseSellerApi) {
      final res = await ApiClient.instance.get('/seller/payouts');
      if (res != null && res['statusCode'] == 200) {
        final remoteBalance =
            ((res['data'] as Map<String, dynamic>)['withdrawableBalance']
                    as num?)
                ?.toDouble();
        if (remoteBalance != null) return remoteBalance;
      }
    }
    final completedTotal = _orders
        .where((o) => o.status == 'Selesai')
        .fold<double>(0, (sum, o) => sum + o.totalPrice);
    final payouts = await getPayoutHistory();
    final withdrawn = payouts.fold<double>(
      0,
      (sum, p) => sum + ((p['amount'] as num?)?.toDouble() ?? 0),
    );
    return (completedTotal - withdrawn).clamp(0.0, double.infinity);
  }

  Future<bool> requestPayout({
    required double amount,
    required String destination,
  }) async {
    await initialize();
    final dest = destination.trim();
    if (amount <= 0 || dest.isEmpty) return false;
    final balance = await getWithdrawableBalance();
    if (amount > balance + 0.0001) return false;

    if (_canUseSellerApi) {
      final res = await ApiClient.instance.post('/seller/payouts', {
        'amount': amount,
        'destination': dest,
      });
      if (res != null && res['statusCode'] != 201 && res['statusCode'] != 200) {
        return false;
      }
    }

    final payouts = await getPayoutHistory();
    final now = DateTime.now();
    payouts.insert(0, {
      'id': 'payout_${now.microsecondsSinceEpoch}',
      'amount': amount,
      'destination': dest,
      'createdAt': now.toIso8601String(),
    });
    await LocalDatabase.instance.writeJson(_dataKey('payouts'), payouts);
    ordersNotifier.value++;
    return true;
  }

  Future<void> updateStoreProfile(StoreProfileData data) async {
    await initialize();
    if (_canUseSellerApi) {
      await ApiClient.instance.put('/seller/store', {
        'name': data.name,
        'description': data.description,
        'address': data.address,
        'phone': data.phone,
        'is_open': data.isOpen,
        'is_halal_certified': data.isHalalCertified,
      });
    }
    if (data.isOpen) {
      data
        ..temporaryCloseUntil = null
        ..temporaryCloseDuration = null;
    }
    _storeProfile = data;
    await _persistProfile();
    await _syncTemporaryCloseTimer();
    await CustomerRepository().updatePrimaryStoreProfile(_storeProfile);
  }

  String _formatDate(DateTime date) {
    const weekdays = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${weekdays[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} ${date.year}';
  }

  (DateTime, DateTime, List<String>) _reportInterval(
    String period,
    DateTime now,
  ) {
    if (period == 'Minggu Ini') {
      final start = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: now.weekday - 1));
      return (
        start,
        start.add(const Duration(days: 7)),
        ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'],
      );
    }
    if (period == 'Bulan Ini') {
      return (
        DateTime(now.year, now.month),
        DateTime(now.year, now.month + 1),
        ['Mgg 1', 'Mgg 2', 'Mgg 3', 'Mgg 4'],
      );
    }
    final start = DateTime(now.year, now.month, now.day);
    return (
      start,
      start.add(const Duration(days: 1)),
      ['08:00', '10:00', '12:00', '14:00', '16:00', '18:00', '20:00'],
    );
  }

  int _reportBucket(DateTime date, String period, int bucketCount) {
    if (period == 'Minggu Ini') return date.weekday - 1;
    if (period == 'Bulan Ini') {
      return ((date.day - 1) ~/ 7).clamp(0, bucketCount - 1).toInt();
    }
    return ((date.hour - 8) ~/ 2).clamp(0, bucketCount - 1).toInt();
  }
}

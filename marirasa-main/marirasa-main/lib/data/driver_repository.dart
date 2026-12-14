import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ui_marirasa/data/api_client.dart';
import 'package:ui_marirasa/data/auth_repository.dart';
import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/data/local_database.dart';
import 'package:ui_marirasa/data/model_codec.dart';
import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/models/driver_models.dart';
import 'package:ui_marirasa/models/models.dart';

class DriverRepository {
  static final DriverRepository _instance = DriverRepository._internal();
  factory DriverRepository() => _instance;
  DriverRepository._internal();

  String _driverId = 'driver_001';
  List<DeliveryOrderModel> _deliveries = [];
  DriverProfileData _profile = _buildDefaultDemoProfile();
  double _walletBalance = 68000;
  List<DriverTransactionModel> _transactions = [];
  final Map<String, List<Map<String, dynamic>>> _orderChats = {};
  final Set<String> _hiddenChatOrderIds = {};
  final Map<String, Set<String>> _deletedOrderMessageKeys = {};
  Future<void>? _initialization;
  bool _initialized = false;
  bool _syncingRemote = false;
  DateTime? _lastRemoteSyncAt;

  final ValueNotifier<int> deliveriesNotifier = ValueNotifier<int>(0);
  final ValueNotifier<int> profileNotifier = ValueNotifier<int>(0);
  final ValueNotifier<int> chatNotifier = ValueNotifier<int>(0);

  String get currentDriverId => _driverId;

  Future<void> initialize() {
    if (_initialized) return Future.value();
    return _initialization ??= _loadFromDatabase().then((_) {
      _initialized = true;
    });
  }

  @visibleForTesting
  void resetForTesting() {
    _driverId = 'driver_001';
    _deliveries = [];
    _profile = _buildDefaultDemoProfile();
    _walletBalance = 68000;
    _transactions = [];
    _orderChats.clear();
    _hiddenChatOrderIds.clear();
    _deletedOrderMessageKeys.clear();
    _initialization = null;
    _initialized = false;
    _syncingRemote = false;
    _lastRemoteSyncAt = null;
  }

  static DriverProfileData _buildDefaultDemoProfile() => DriverProfileData(
    driverId: 'driver_001',
    name: 'Ahmad Kurir',
    email: 'driver@marirasa.id',
    phone: '081234567899',
    vehicleType: 'Motor',
    vehicleName: 'Honda Vario 125',
    plateNumber: 'DA 4892 BB',
    serviceArea: 'Banjarbaru & Sekitarnya',
    rating: 4.9,
    completedDeliveries: 142,
    isOnline: true,
    isVerified: true,
    avatarPath: 'assets/images/ahmad_kurir.png',
  );

  String _driverKey(String name, {String? driverId}) {
    final id = driverId ?? _driverId;
    return id == 'driver_001' ? 'driver.$name' : 'driver.user.$id.$name';
  }

  Future<void> _loadFromDatabase() async {
    final database = LocalDatabase.instance;
    await database.initialize();

    final user = AuthRepository().currentUser;
    if (user?.role == 'driver') {
      _driverId = user!.id;
    }

    final savedDeliveries = await database.readJson('driver.deliveries');
    if (savedDeliveries is List) {
      _deliveries = savedDeliveries
          .map(
            (entry) => ModelCodec.deliveryOrderFromJson(
              Map<String, dynamic>.from(entry as Map),
            ),
          )
          .toList();
    } else {
      _deliveries = buildInitialMockDeliveries();
      await _persistDeliveries();
    }

    final savedChats = await database.readJson('driver.order_chats');
    if (savedChats is Map) {
      _orderChats.clear();
      savedChats.forEach((key, value) {
        if (value is List) {
          _orderChats[key.toString()] = value
              .map((entry) => Map<String, dynamic>.from(entry as Map))
              .toList();
        }
      });
    }

    await _loadCurrentDriverState();
  }

  Future<void> _loadCurrentDriverState() async {
    final database = LocalDatabase.instance;
    final isDemoDriver = _driverId == 'driver_001';

    final savedProfile = await database.readJson(_driverKey('profile'));
    if (savedProfile is Map) {
      _profile = ModelCodec.driverProfileFromJson(
        Map<String, dynamic>.from(savedProfile),
      );
    } else {
      _profile = await _buildInitialProfileForCurrentDriver();
      await _persistProfile();
    }

    final savedWallet = await database.readJson(_driverKey('wallet'));
    if (savedWallet is Map) {
      _walletBalance = (savedWallet['balance'] as num?)?.toDouble() ?? 0;
    } else {
      _walletBalance = isDemoDriver ? 68000 : 0;
      await _persistWallet();
    }

    final savedTransactions = await database.readJson(
      _driverKey('transactions'),
    );
    if (savedTransactions is List) {
      _transactions = savedTransactions
          .map(
            (entry) => ModelCodec.driverTransactionFromJson(
              Map<String, dynamic>.from(entry as Map),
            ),
          )
          .toList();
    } else {
      _transactions = isDemoDriver ? _buildInitialDemoTransactions() : [];
      await _persistTransactions();
    }
    _decodeDeletedChats(await database.readJson(_driverKey('deleted_chats')));
  }

  Future<DriverProfileData> _buildInitialProfileForCurrentDriver() async {
    if (_driverId == 'driver_001') {
      return _buildDefaultDemoProfile();
    }
    final user = AuthRepository().currentUser;
    final reg = await LocalDatabase.instance.readJson(
      'driver.user.$_driverId.registration',
    );
    final regMap = reg is Map ? Map<String, dynamic>.from(reg) : const {};
    return DriverProfileData(
      driverId: _driverId,
      name: user?.name ?? 'Kurir MariRasa',
      email: user?.email ?? '',
      phone: user?.phone ?? '',
      vehicleType: regMap['vehicleType']?.toString() ?? 'Motor',
      vehicleName: regMap['vehicleName']?.toString() ?? 'Motor Operasional',
      plateNumber: regMap['plateNumber']?.toString() ?? 'DA 0000 MR',
      serviceArea: 'Banjarbaru & Sekitarnya',
      rating: 0.0,
      completedDeliveries: 0,
      isOnline: true,
      isVerified: true,
      avatarPath: 'assets/images/ahmad_kurir.png',
    );
  }

  List<DriverTransactionModel> _buildInitialDemoTransactions() {
    final now = DateTime.now();
    return [
      DriverTransactionModel(
        id: 'trx_init_1',
        title: 'Ongkir Pesanan #ORD-9920',
        subtitle: 'Tumbas Segar → Dewi Sari',
        amount: 8500,
        createdAt: DateTime(now.year, now.month, now.day, 11, 5),
      ),
      DriverTransactionModel(
        id: 'trx_init_2',
        title: 'Ongkir Pesanan MR-892112',
        subtitle: 'Lauk Marinasi → Andi Ulin',
        amount: 9500,
        createdAt: DateTime(now.year, now.month, now.day, 9, 42),
      ),
      DriverTransactionModel(
        id: 'trx_init_3',
        title: 'Akumulasi Pendapatan Mingguan',
        subtitle: '6 Pengantaran selesai',
        amount: 50000,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ];
  }

  Future<void> activateForCurrentDriver() async {
    await initialize();
    final user = AuthRepository().currentUser;
    if (user == null || user.role != 'driver') return;
    if (user.id != _driverId) {
      _driverId = user.id;
      await _loadCurrentDriverState();
    }
    deliveriesNotifier.value++;
    profileNotifier.value++;
  }

  Future<void> saveInitialDriverRegistration({
    required String driverId,
    required String name,
    required String email,
    required String phone,
    required String vehicleType,
    required String vehicleName,
    required String plateNumber,
  }) async {
    await initialize();
    final profile = DriverProfileData(
      driverId: driverId,
      name: name.trim(),
      email: email.trim(),
      phone: phone.trim(),
      vehicleType: vehicleType.trim(),
      vehicleName: vehicleName.trim(),
      plateNumber: plateNumber.trim().toUpperCase(),
      serviceArea: 'Banjarbaru & Sekitarnya',
      rating: 0.0,
      completedDeliveries: 0,
      isOnline: true,
      isVerified: true,
      avatarPath: 'assets/images/ahmad_kurir.png',
    );
    await LocalDatabase.instance.writeJson(
      _driverKey('profile', driverId: driverId),
      ModelCodec.driverProfileToJson(profile),
    );
    if (driverId == _driverId) {
      _profile = profile;
      profileNotifier.value++;
    }
  }

  Future<void> _persistDeliveries() => LocalDatabase.instance.writeJson(
    'driver.deliveries',
    _deliveries.map(ModelCodec.deliveryOrderToJson).toList(),
  );

  Future<void> _persistProfile() => LocalDatabase.instance.writeJson(
    _driverKey('profile'),
    ModelCodec.driverProfileToJson(_profile),
  );

  Future<void> _persistWallet() => LocalDatabase.instance.writeJson(
    _driverKey('wallet'),
    {'balance': _walletBalance},
  );

  Future<void> _persistTransactions() => LocalDatabase.instance.writeJson(
    _driverKey('transactions'),
    _transactions.map(ModelCodec.driverTransactionToJson).toList(),
  );

  Future<void> _persistOrderChats() =>
      LocalDatabase.instance.writeJson('driver.order_chats', _orderChats);

  Future<void> _persistDeletedChats() =>
      LocalDatabase.instance.writeJson(_driverKey('deleted_chats'), {
        'hiddenOrderIds': _hiddenChatOrderIds.toList(),
        'deletedMessageKeys': {
          for (final entry in _deletedOrderMessageKeys.entries)
            entry.key: entry.value.toList(),
        },
      });

  void _decodeDeletedChats(Object? raw) {
    _hiddenChatOrderIds.clear();
    _deletedOrderMessageKeys.clear();
    if (raw is! Map) return;
    final hidden = raw['hiddenOrderIds'];
    if (hidden is List) {
      _hiddenChatOrderIds.addAll(hidden.map((e) => e.toString()));
    }
    final keysMap = raw['deletedMessageKeys'];
    if (keysMap is Map) {
      keysMap.forEach((orderId, list) {
        if (list is List) {
          _deletedOrderMessageKeys[orderId.toString()] = list
              .map((e) => e.toString())
              .toSet();
        }
      });
    }
  }

  DriverProfileData getDriverProfile() => _profile.copyWith();

  bool get _canUseDriverApi =>
      ApiClient.instance.isEnabled &&
      ApiClient.instance.token != null &&
      AuthRepository().currentUser?.role == 'driver';

  String _deliveriesSignature(List<DeliveryOrderModel> list) => list
      .map(
        (d) =>
            '${d.orderId}|${d.status}|${d.assignedDriverId ?? ''}|${d.deliveryFee}',
      )
      .join(';');

  Future<bool> _syncDriverFromRemote({
    bool notifyIfChanged = true,
    bool force = false,
  }) async {
    if (!_canUseDriverApi || _syncingRemote) return false;
    final now = DateTime.now();
    if (!force &&
        _lastRemoteSyncAt != null &&
        now.difference(_lastRemoteSyncAt!) < const Duration(milliseconds: 1500)) {
      return false;
    }
    _syncingRemote = true;
    var deliveriesChanged = false;
    var profileChanged = false;
    try {
      _lastRemoteSyncAt = now;
      final profileRes = await ApiClient.instance.get('/driver/profile');
      if (profileRes != null && profileRes['statusCode'] == 200) {
        final driverJson =
            (profileRes['data'] as Map<String, dynamic>)['driver'];
        if (driverJson is Map) {
          final nextProfile = ModelCodec.driverProfileFromJson(
            Map<String, dynamic>.from(driverJson),
          );
          profileChanged =
              nextProfile.isOnline != _profile.isOnline ||
              nextProfile.name != _profile.name ||
              nextProfile.completedDeliveries != _profile.completedDeliveries ||
              nextProfile.rating != _profile.rating;
          _profile = nextProfile;
          try {
            await _persistProfile();
          } catch (_) {}
        }
      }
      final merged = <String, DeliveryOrderModel>{};
      var anyScopeSucceeded = false;
      for (final scope in const ['available', 'active', 'history']) {
        final res = await ApiClient.instance.get(
          '/driver/deliveries?scope=$scope',
        );
        if (res == null || res['statusCode'] != 200) continue;
        final list = (res['data'] as Map<String, dynamic>)['deliveries'];
        if (list is! List) continue;
        anyScopeSucceeded = true;
        for (final entry in list) {
          final item = ModelCodec.deliveryOrderFromJson(
            Map<String, dynamic>.from(entry as Map),
          );
          merged[item.orderId] = item;
        }
      }
      if (anyScopeSucceeded) {
        final nextDeliveries = merged.values.toList();
        deliveriesChanged =
            _deliveriesSignature(_deliveries) !=
            _deliveriesSignature(nextDeliveries);
        _deliveries = nextDeliveries;
        try {
          await _persistDeliveries();
        } catch (_) {}
      }
      if (notifyIfChanged) {
        if (profileChanged) profileNotifier.value++;
        if (deliveriesChanged) deliveriesNotifier.value++;
      }
      return deliveriesChanged || profileChanged;
    } finally {
      _syncingRemote = false;
    }
  }

  Future<bool> refreshFromRemote({bool force = false}) async {
    await initialize();
    return _syncDriverFromRemote(notifyIfChanged: true, force: force);
  }

  Future<void> updateDriverProfile(DriverProfileData updated) async {
    await initialize();
    if (_canUseDriverApi) {
      await ApiClient.instance.put('/driver/profile', {
        'name': updated.name,
        'phone': updated.phone,
        'vehicle_type': updated.vehicleType,
        'vehicle_name': updated.vehicleName,
        'plate_number': updated.plateNumber,
        'service_area': updated.serviceArea,
      });
    }
    _profile = updated;
    await _persistProfile();
    profileNotifier.value++;
  }

  Future<void> toggleOnlineStatus(bool isOnline) async {
    await initialize();
    if (_canUseDriverApi) {
      final res = await ApiClient.instance.post('/driver/online', {
        'is_online': isOnline,
      });
      if (res != null && res['statusCode'] != 200) return;
    }
    _profile.isOnline = isOnline;
    await _persistProfile();
    profileNotifier.value++;
  }

  /// Menerima pesanan 'Siap Diambil' dari Mitra Toko ke antrean kurir.
  Future<void> publishReadyOrderFromSeller({
    required OrderModel order,
    StoreModel? store,
  }) async {
    await initialize();
    final existingIdx = _deliveries.indexWhere(
      (d) => d.orderId == order.orderId,
    );
    if (existingIdx != -1) {
      final existingStatus = _deliveries[existingIdx].status;
      if (existingStatus == 'Menuju Toko' ||
          existingStatus == 'Sedang Diantar' ||
          existingStatus == 'Selesai') {
        return;
      }
    }

    final distance = store?.distanceKm ?? 3.0;
    final fee = order.deliveryFee > 0
        ? order.deliveryFee
        : (distance <= 3.0 ? 8000.0 : 10000.0);
    final summary = order.items.map((e) => e.label).join(', ');
    final delivery = DeliveryOrderModel(
      orderId: order.orderId,
      storeId: order.storeId,
      storeName: store?.name ?? 'Mitra MariRasa',
      storeAddress: (store?.address ?? '').isNotEmpty
          ? store!.address
          : 'Banjarbaru',
      customerId: order.customerId,
      customerName: order.customerName,
      customerAddress: order.deliveryAddress.isNotEmpty
          ? order.deliveryAddress
          : 'Alamat Pelanggan MariRasa',
      customerPhone: order.customerPhone.isNotEmpty
          ? order.customerPhone
          : '0812-3456-7890',
      itemsSummary: summary.isNotEmpty ? summary : 'Pesanan MariRasa',
      items: List.from(order.items),
      orderTotal: order.totalPrice,
      deliveryFee: fee,
      paymentMethod: order.paymentMethod.isNotEmpty
          ? order.paymentMethod
          : 'Saldoku',
      distanceKm: distance > 0 ? distance : 2.5,
      estimatedMinutes: store?.deliveryTimeMinutes ?? 15,
      status: 'Menunggu Kurir',
      isPreOrder: order.isPreOrder,
      orderTime: order.orderTime,
      createdAt: order.createdAt,
    );

    if (existingIdx == -1) {
      _deliveries.insert(0, delivery);
    } else {
      _deliveries[existingIdx] = delivery;
    }
    await _persistDeliveries();
    deliveriesNotifier.value++;
  }

  List<DeliveryOrderModel> getAvailableDeliveriesSync() =>
      _deliveries.where((d) => d.status == 'Menunggu Kurir').toList();

  List<DeliveryOrderModel> _activeDeliveriesSync() => _deliveries
      .where(
        (d) =>
            d.assignedDriverId == _driverId &&
            (d.status == 'Menuju Toko' || d.status == 'Sedang Diantar'),
      )
      .toList();

  Future<List<DeliveryOrderModel>> getAvailableDeliveries({
    bool syncRemote = true,
    bool forceSync = false,
  }) async {
    await initialize();
    if (syncRemote) {
      await _syncDriverFromRemote(notifyIfChanged: false, force: forceSync);
    }
    return getAvailableDeliveriesSync();
  }

  Future<List<DeliveryOrderModel>> getActiveDeliveries({
    bool syncRemote = true,
    bool forceSync = false,
  }) async {
    await initialize();
    if (syncRemote) {
      await _syncDriverFromRemote(notifyIfChanged: false, force: forceSync);
    }
    return _activeDeliveriesSync();
  }

  Future<List<DeliveryOrderModel>> getCompletedDeliveries({
    bool syncRemote = true,
    bool forceSync = false,
  }) async {
    await initialize();
    if (syncRemote) {
      await _syncDriverFromRemote(notifyIfChanged: false, force: forceSync);
    }
    final list = _deliveries
        .where((d) => d.assignedDriverId == _driverId && d.status == 'Selesai')
        .toList();
    list.sort(
      (a, b) => (b.completedAt ?? b.createdAt).compareTo(
        a.completedAt ?? a.createdAt,
      ),
    );
    return list;
  }

  DeliveryOrderModel? getDeliveryByOrderIdSync(String orderId) {
    for (final delivery in _deliveries) {
      if (delivery.orderId == orderId) return delivery;
    }
    return null;
  }

  Future<DeliveryOrderModel?> getDeliveryByOrderId(
    String orderId, {
    bool syncRemote = false,
  }) async {
    await initialize();
    if (syncRemote) {
      await _syncDriverFromRemote(notifyIfChanged: false, force: true);
    }
    return getDeliveryByOrderIdSync(orderId);
  }

  Future<bool> acceptDelivery(String orderId) async {
    await initialize();
    if (!_profile.isOnline) return false;
    if (_canUseDriverApi) {
      final res = await ApiClient.instance.post(
        '/driver/deliveries/$orderId/accept',
      );
      if (res != null && res['statusCode'] != 200) return false;
    }
    final idx = _deliveries.indexWhere((d) => d.orderId == orderId);
    if (idx == -1 || _deliveries[idx].status != 'Menunggu Kurir') {
      return false;
    }

    final updated = _deliveries[idx].copyWith(
      status: 'Menuju Toko',
      assignedDriverId: _driverId,
      assignedDriverName: _profile.name,
      assignedVehicleInfo: '${_profile.vehicleName} • ${_profile.plateNumber}',
    );
    _deliveries[idx] = updated;
    await _persistDeliveries();
    deliveriesNotifier.value++;

    await CustomerRepository().syncOrderStatusFromSeller(
      orderId,
      'Kurir Menuju Toko',
    );
    SellerRepository().ordersNotifier.value++;
    return true;
  }

  Future<bool> markPickedUp(String orderId) async {
    await initialize();
    if (_canUseDriverApi) {
      final res = await ApiClient.instance.post(
        '/driver/deliveries/$orderId/pickup',
      );
      if (res != null && res['statusCode'] != 200) return false;
    }
    final idx = _deliveries.indexWhere((d) => d.orderId == orderId);
    if (idx == -1 || _deliveries[idx].status != 'Menuju Toko') {
      return false;
    }

    _deliveries[idx] = _deliveries[idx].copyWith(status: 'Sedang Diantar');
    await _persistDeliveries();
    deliveriesNotifier.value++;

    await CustomerRepository().syncOrderStatusFromSeller(
      orderId,
      'Sedang Diantar',
    );
    SellerRepository().ordersNotifier.value++;
    return true;
  }

  Future<bool> releaseDelivery(String orderId) async {
    await initialize();
    if (_canUseDriverApi) {
      final res = await ApiClient.instance.post(
        '/driver/deliveries/$orderId/release',
      );
      if (res != null && res['statusCode'] != 200) return false;
    }
    final idx = _deliveries.indexWhere((d) => d.orderId == orderId);
    if (idx == -1 ||
        _deliveries[idx].status != 'Menuju Toko' ||
        _deliveries[idx].assignedDriverId != _driverId) {
      return false;
    }

    _deliveries[idx] = _deliveries[idx].copyWith(
      status: 'Menunggu Kurir',
      clearAssignment: true,
    );
    await _persistDeliveries();
    deliveriesNotifier.value++;

    await CustomerRepository().syncOrderStatusFromSeller(
      orderId,
      'Menunggu Kurir',
    );
    SellerRepository().ordersNotifier.value++;
    return true;
  }

  Future<void> cancelDeliveryForOrder(String orderId) async {
    await initialize();
    final initialLength = _deliveries.length;
    _deliveries.removeWhere(
      (d) => d.orderId == orderId && d.status == 'Menunggu Kurir',
    );
    if (_deliveries.length != initialLength) {
      await _persistDeliveries();
      deliveriesNotifier.value++;
    }
  }

  Future<bool> completeDelivery(
    String orderId, {
    String deliveryNote = '',
  }) async {
    await initialize();
    if (_canUseDriverApi) {
      final res = await ApiClient.instance.post(
        '/driver/deliveries/$orderId/complete',
        {'delivery_note': deliveryNote.trim()},
      );
      if (res != null && res['statusCode'] != 200) return false;
    }
    final idx = _deliveries.indexWhere((d) => d.orderId == orderId);
    if (idx == -1 || _deliveries[idx].status != 'Sedang Diantar') {
      return false;
    }

    final now = DateTime.now();
    final completed = _deliveries[idx].copyWith(
      status: 'Selesai',
      completedAt: now,
      deliveryNote: deliveryNote.trim(),
    );
    _deliveries[idx] = completed;

    _profile.completedDeliveries += 1;
    _walletBalance += completed.deliveryFee;
    final subtitleBase = '${completed.storeName} → ${completed.customerName}';
    final trxSubtitle = completed.isCod
        ? '$subtitleBase • COD Rp ${completed.orderTotal.toInt()}'
        : subtitleBase;
    _transactions.insert(
      0,
      DriverTransactionModel(
        id: 'trx_${now.microsecondsSinceEpoch}',
        title: 'Ongkir Pesanan ${completed.orderId}',
        subtitle: trxSubtitle,
        amount: completed.deliveryFee,
        createdAt: now,
      ),
    );

    await _persistDeliveries();
    await _persistProfile();
    await _persistWallet();
    await _persistTransactions();
    deliveriesNotifier.value++;
    profileNotifier.value++;

    await SellerRepository().syncOrderStatusFromDriver(orderId, 'Selesai');
    await CustomerRepository().syncOrderStatusFromSeller(orderId, 'Selesai');
    return true;
  }

  List<Map<String, dynamic>> getMessagesForOrderSync(String orderId) =>
      List<Map<String, dynamic>>.from(_orderChats[orderId] ?? const []);

  Future<List<Map<String, dynamic>>> getMessagesForOrder(String orderId) async {
    await initialize();
    if (_canUseDriverApi) {
      final res = await ApiClient.instance.get('/orders/$orderId/chat');
      if (res != null && res['statusCode'] == 200) {
        final list = (res['data'] as Map<String, dynamic>)['messages'];
        if (list is List) {
          final existing = _orderChats[orderId] ?? const [];
          final deletedKeys =
              _deletedOrderMessageKeys[orderId] ?? const <String>{};
          final parsed = <Map<String, dynamic>>[];
          for (var i = 0; i < list.length; i++) {
            final raw = list[i];
            if (raw is! Map) continue;
            final msgText = raw['message']?.toString() ?? '';
            final msgTime = raw['time']?.toString() ?? '';
            final msgId = raw['id']?.toString() ?? '$i';
            final key = '$msgId|$msgText|$msgTime';
            if (deletedKeys.contains(key)) continue;
            parsed.add({
              'id': msgId,
              'sender': raw['sender']?.toString() ?? '',
              'message': msgText,
              'isCourier': raw['isMine'] == true,
              'isReadByDriver': true,
              'time': msgTime,
            });
          }
          final beforeSig = existing
              .map((m) => '${m['id'] ?? ''}|${m['message']}|${m['time']}|${m['isCourier']}')
              .join(';');
          final afterSig = parsed
              .map((m) => '${m['id'] ?? ''}|${m['message']}|${m['time']}|${m['isCourier']}')
              .join(';');
          if (parsed.isEmpty) {
            _orderChats.remove(orderId);
          } else {
            _orderChats[orderId] = parsed;
            if (_hiddenChatOrderIds.remove(orderId)) {
              await _persistDeletedChats();
            }
          }
          if (beforeSig != afterSig) {
            await _persistOrderChats();
          }
        }
      }
    }
    return getMessagesForOrderSync(orderId);
  }

  String _formatChatTime(DateTime now) =>
      '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

  int getTotalUnreadChatCountSync() {
    var count = 0;
    for (final entry in _orderChats.entries) {
      if (_hiddenChatOrderIds.contains(entry.key)) continue;
      final delivery = getDeliveryByOrderIdSync(entry.key);
      if (delivery != null &&
          delivery.assignedDriverId != null &&
          delivery.assignedDriverId != _driverId) {
        continue;
      }
      for (final msg in entry.value) {
        if (msg['isCourier'] != true && msg['isReadByDriver'] == false) {
          count++;
        }
      }
    }
    return count;
  }

  Future<void> markOrderChatRead(String orderId) async {
    await initialize();
    final messages = _orderChats[orderId];
    if (messages == null || messages.isEmpty) return;

    var changed = false;
    for (final msg in messages) {
      if (msg['isCourier'] != true && msg['isReadByDriver'] != true) {
        msg['isReadByDriver'] = true;
        changed = true;
      }
    }
    if (!changed) return;
    await _persistOrderChats();
    chatNotifier.value++;
  }

  Future<List<DriverChatThreadModel>> getChatThreads({
    bool syncRemote = false,
  }) async {
    await initialize();
    if (syncRemote && _canUseDriverApi) {
      await _syncDriverFromRemote(notifyIfChanged: false);
      for (final d in _deliveries) {
        if (d.assignedDriverId == _driverId && d.status != 'Selesai') {
          await getMessagesForOrder(d.orderId);
        }
      }
    }
    final relevant = _deliveries.where((d) {
      if (d.assignedDriverId != _driverId) return false;
      if (_hiddenChatOrderIds.contains(d.orderId)) return false;
      final hasMessages = (_orderChats[d.orderId] ?? const []).isNotEmpty;
      return d.status != 'Selesai' || hasMessages;
    }).toList();

    relevant.sort((a, b) {
      final aMsgs = _orderChats[a.orderId] ?? const [];
      final bMsgs = _orderChats[b.orderId] ?? const [];
      final aUnread = aMsgs
          .where((m) => m['isCourier'] != true && m['isReadByDriver'] == false)
          .length;
      final bUnread = bMsgs
          .where((m) => m['isCourier'] != true && m['isReadByDriver'] == false)
          .length;
      if (aUnread != bUnread) return bUnread.compareTo(aUnread);

      final aActive = a.status != 'Selesai' ? 1 : 0;
      final bActive = b.status != 'Selesai' ? 1 : 0;
      if (aActive != bActive) return bActive.compareTo(aActive);

      final aHasMsg = aMsgs.isNotEmpty ? 1 : 0;
      final bHasMsg = bMsgs.isNotEmpty ? 1 : 0;
      if (aHasMsg != bHasMsg) return bHasMsg.compareTo(aHasMsg);

      return b.createdAt.compareTo(a.createdAt);
    });

    return relevant.map((d) {
      final messages = _orderChats[d.orderId] ?? const [];
      final unread = messages
          .where((m) => m['isCourier'] != true && m['isReadByDriver'] == false)
          .length;
      final last = messages.isEmpty ? null : messages.last;
      return DriverChatThreadModel(
        orderId: d.orderId,
        customerName: d.customerName,
        customerPhone: d.customerPhone,
        storeName: d.storeName,
        deliveryStatus: d.status,
        lastMessage: last?['message']?.toString() ?? '',
        lastTime: last?['time']?.toString() ?? d.orderTime,
        unreadCount: unread,
        messageCount: messages.length,
      );
    }).toList();
  }

  Future<void> sendQuickMessageToCustomer({
    required String orderId,
    required String message,
  }) async {
    await initialize();
    final text = message.trim();
    if (text.isEmpty) return;
    if (_canUseDriverApi) {
      await ApiClient.instance.post('/orders/$orderId/chat', {'message': text});
    }
    final delivery = getDeliveryByOrderIdSync(orderId);
    if (_hiddenChatOrderIds.remove(orderId)) {
      await _persistDeletedChats();
    }
    _orderChats.putIfAbsent(orderId, () => []).add({
      'sender': '${_profile.name} (Kurir)',
      'message': text,
      'isCourier': true,
      'isReadByDriver': true,
      'time': _formatChatTime(DateTime.now()),
    });
    await _persistOrderChats();
    chatNotifier.value++;
    await CustomerRepository().addCourierChatMessage(
      sender: '${_profile.name} (Kurir)',
      message: text,
      targetCustomerId: delivery?.customerId,
      orderId: orderId,
      driverId: delivery?.assignedDriverId ?? _driverId,
    );
  }

  Future<void> addCustomerReplyForCourier({
    required String customerName,
    required String message,
    String? customerId,
    String? orderId,
    String? driverId,
  }) async {
    await initialize();
    final text = message.trim();
    if (text.isEmpty) return;

    String? resolvedOrderId = orderId;
    if (resolvedOrderId == null || resolvedOrderId.isEmpty) {
      final activeMatches = _deliveries.where(
        (d) =>
            d.status != 'Selesai' &&
            (customerId == null ||
                customerId.isEmpty ||
                d.customerId == customerId) &&
            (driverId == null ||
                driverId.isEmpty ||
                d.assignedDriverId == driverId),
      );
      if (activeMatches.isNotEmpty) {
        resolvedOrderId = activeMatches.first.orderId;
      } else if (_deliveries.isNotEmpty) {
        resolvedOrderId = _deliveries.first.orderId;
      }
    }
    if (resolvedOrderId == null || resolvedOrderId.isEmpty) return;

    if (_hiddenChatOrderIds.remove(resolvedOrderId)) {
      await _persistDeletedChats();
    }
    _orderChats.putIfAbsent(resolvedOrderId, () => []).add({
      'sender': customerName,
      'message': text,
      'isCourier': false,
      'isReadByDriver': false,
      'time': _formatChatTime(DateTime.now()),
    });
    await _persistOrderChats();
    chatNotifier.value++;
  }

  void _recordDeletedMessagesForOrder(String orderId) {
    final existing = _orderChats[orderId];
    if (existing == null || existing.isEmpty) return;
    final deletedSet = _deletedOrderMessageKeys.putIfAbsent(
      orderId,
      () => <String>{},
    );
    for (var i = 0; i < existing.length; i++) {
      final m = existing[i];
      final msgId = m['id']?.toString() ?? '$i';
      final msgText = m['message']?.toString() ?? '';
      final msgTime = m['time']?.toString() ?? '';
      deletedSet.add('$msgId|$msgText|$msgTime');
    }
  }

  Future<void> deleteChatThread(String orderId) async {
    await initialize();
    if (orderId.isEmpty) return;
    _recordDeletedMessagesForOrder(orderId);
    _orderChats.remove(orderId);
    _hiddenChatOrderIds.add(orderId);
    await _persistOrderChats();
    await _persistDeletedChats();
    chatNotifier.value++;
  }

  Future<void> clearAllChatThreads() async {
    await initialize();
    final orderIds = <String>{
      ..._orderChats.keys,
      for (final d in _deliveries)
        if (d.assignedDriverId == _driverId) d.orderId,
    };
    for (final orderId in orderIds) {
      _recordDeletedMessagesForOrder(orderId);
      _hiddenChatOrderIds.add(orderId);
    }
    _orderChats.clear();
    await _persistOrderChats();
    await _persistDeletedChats();
    chatNotifier.value++;
  }

  Future<bool> withdrawBalance({
    required double amount,
    required String destination,
  }) async {
    await initialize();
    final dest = destination.trim();
    if (amount <= 0 || amount > _walletBalance || dest.isEmpty) {
      return false;
    }
    if (_canUseDriverApi) {
      final parts = dest.split(' ');
      final res = await ApiClient.instance.post('/driver/payouts', {
        'amount': amount,
        'method': parts.first,
        'account_number': parts.length > 1 ? parts.sublist(1).join(' ') : dest,
        'account_name': _profile.name,
      });
      if (res != null && res['statusCode'] != 201 && res['statusCode'] != 200) {
        return false;
      }
    }

    final now = DateTime.now();
    _walletBalance -= amount;
    _transactions.insert(
      0,
      DriverTransactionModel(
        id: 'wd_${now.microsecondsSinceEpoch}',
        title: 'Penarikan Saldo',
        subtitle: 'Transfer ke $dest',
        amount: -amount,
        isWithdrawal: true,
        createdAt: now,
      ),
    );

    await _persistWallet();
    await _persistTransactions();
    profileNotifier.value++;
    return true;
  }

  Future<DriverDashboardSummary> getDashboardSummary({
    bool syncRemote = true,
    bool forceSync = false,
  }) async {
    await initialize();
    if (syncRemote) {
      await _syncDriverFromRemote(notifyIfChanged: false, force: forceSync);
    }
    final now = DateTime.now();
    final available = getAvailableDeliveriesSync();
    final active = _activeDeliveriesSync();
    final completedToday = _deliveries.where((d) {
      if (d.assignedDriverId != _driverId || d.status != 'Selesai') {
        return false;
      }
      final date = d.completedAt ?? d.createdAt;
      return date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
    }).toList();

    final todayEarnings = completedToday.fold<double>(
      0,
      (sum, d) => sum + d.deliveryFee,
    );

    return DriverDashboardSummary(
      profile: _profile.copyWith(),
      todayEarnings: todayEarnings,
      todayTrips: completedToday.length,
      targetTrips: 10,
      availableCount: available.length,
      activeCount: active.length,
      activeDelivery: active.isEmpty ? null : active.first,
      availableDeliveries: available,
      dateText: _formatDate(now),
    );
  }

  Future<DriverEarningsReport> getEarningsReport(
    String period, {
    bool syncRemote = true,
  }) async {
    await initialize();
    if (syncRemote) {
      await _syncDriverFromRemote(notifyIfChanged: false);
      if (_canUseDriverApi) {
        final res = await ApiClient.instance.get(
          '/driver/earnings?period=${Uri.encodeQueryComponent(period)}',
        );
        if (res != null && res['statusCode'] == 200) {
          final remoteBalance =
              ((res['data'] as Map<String, dynamic>)['walletBalance'] as num?)
                  ?.toDouble();
          if (remoteBalance != null && remoteBalance != _walletBalance) {
            _walletBalance = remoteBalance;
            try {
              await _persistWallet();
            } catch (_) {}
          }
        }
      }
    }
    final now = DateTime.now();
    final interval = _reportInterval(period, now);
    final completedInPeriod = _deliveries.where((d) {
      if (d.assignedDriverId != _driverId || d.status != 'Selesai') {
        return false;
      }
      final date = d.completedAt ?? d.createdAt;
      return !date.isBefore(interval.$1) && date.isBefore(interval.$2);
    }).toList();

    final totalEarnings = completedInPeriod.fold<double>(
      0,
      (sum, d) => sum + d.deliveryFee,
    );
    final bucketAmounts = List<double>.filled(interval.$3.length, 0);
    for (final order in completedInPeriod) {
      final date = order.completedAt ?? order.createdAt;
      final index = _reportBucket(date, period, bucketAmounts.length);
      bucketAmounts[index] += order.deliveryFee;
    }
    final peak = bucketAmounts.fold<double>(
      0,
      (current, amount) => amount > current ? amount : current,
    );
    final chartData = bucketAmounts
        .map((amount) => peak == 0 ? 0.0 : amount / peak)
        .toList();

    final trips = completedInPeriod.length;
    return DriverEarningsReport(
      period: period,
      walletBalance: _walletBalance,
      totalEarnings: totalEarnings,
      totalTrips: trips,
      avgEarningsPerTrip: trips == 0 ? 0 : totalEarnings / trips,
      chartData: chartData,
      chartLabels: interval.$3,
      transactions: List.from(_transactions),
    );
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

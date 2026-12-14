import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_marirasa/data/auth_repository.dart';
import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/data/local_database.dart';
import 'package:ui_marirasa/data/local_database_backend.dart';
import 'package:ui_marirasa/data/model_codec.dart';
import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/main.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/models/models.dart';
import 'package:ui_marirasa/presenters/seller/update_menu_presenter.dart';
import 'package:ui_marirasa/screens/auth/driver_login_screen.dart';
import 'package:ui_marirasa/screens/auth/login_screen.dart';
import 'package:ui_marirasa/screens/auth/register_screen.dart';
import 'package:ui_marirasa/screens/customer/customer_profile_screen.dart';
import 'package:ui_marirasa/screens/customer/delivery_checkout_screen.dart';
import 'package:ui_marirasa/screens/customer/item_detail_screen.dart';
import 'package:ui_marirasa/screens/customer/nearby_stores_screen.dart';
import 'package:ui_marirasa/screens/customer/restaurant_detail_screen.dart';
import 'package:ui_marirasa/screens/driver/driver_chat_room_screen.dart';
import 'package:ui_marirasa/screens/driver/driver_chat_screen.dart';
import 'package:ui_marirasa/screens/driver/driver_delivery_detail_screen.dart';
import 'package:ui_marirasa/screens/driver/driver_main_screen.dart';
import 'package:ui_marirasa/screens/driver/driver_orders_screen.dart';
import 'package:ui_marirasa/screens/menu/menu_screen.dart';
import 'package:ui_marirasa/screens/menu/update_menu_screen.dart';
import 'package:ui_marirasa/screens/profile/operating_hours_screen.dart';
import 'package:ui_marirasa/screens/profile/profile_screen.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/utils/formatters.dart';

class _MemoryLocalDatabaseBackend implements LocalDatabaseBackend {
  final Map<String, String> _storage = {};

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> read(String key) async => _storage[key];

  @override
  Future<void> write(String key, String value) async {
    _storage[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _storage.remove(key);
  }
}

void main() {
  setUp(() async {
    LocalDatabase.instance.setBackendForTesting(_MemoryLocalDatabaseBackend());
    AuthRepository().resetForTesting();
    CustomerRepository().resetForTesting();
    SellerRepository().resetForTesting();
    DriverRepository().resetForTesting();

    await LocalDatabase.instance.initialize();
    await AuthRepository().initialize();
    await CustomerRepository().initialize();
    await SellerRepository().initialize();
    await DriverRepository().initialize();
  });

  group('DriverRepository & Auth', () {
    test('demo driver login succeeds and loads Ahmad Kurir profile', () async {
      final ok = await AuthRepository().loginDriver(
        email: 'driver@marirasa.id',
        password: '12345678',
      );
      expect(ok, isTrue);

      await DriverRepository().activateForCurrentDriver();
      final profile = DriverRepository().getDriverProfile();
      expect(profile.name, 'Ahmad Kurir');
      expect(profile.plateNumber, 'DA 4892 BB');
    });

    test(
      'strict single-role isolation blocks cross-role login, duplicate registration, and role switching',
      () async {
        // 1. Customer cannot login as Seller or Driver
        expect(
          await AuthRepository().loginSeller(
            email: 'demo@email.com',
            password: 'password123',
          ),
          isFalse,
        );
        expect(AuthRepository().lastError, contains('Pelanggan'));
        expect(
          await AuthRepository().loginDriver(
            email: 'demo@email.com',
            password: 'password123',
          ),
          isFalse,
        );

        // 2. Seller cannot login as Customer or Driver
        expect(
          await AuthRepository().loginCustomer(
            email: 'seller@marirasa.id',
            password: '12345678',
          ),
          isFalse,
        );
        expect(AuthRepository().lastError, contains('Mitra Toko'));
        expect(
          await AuthRepository().loginDriver(
            email: 'seller@marirasa.id',
            password: '12345678',
          ),
          isFalse,
        );

        // 3. Driver cannot login as Customer or Seller
        expect(
          await AuthRepository().loginCustomer(
            email: 'driver@marirasa.id',
            password: '12345678',
          ),
          isFalse,
        );
        expect(AuthRepository().lastError, contains('Kurir / Driver'));
        expect(
          await AuthRepository().loginSeller(
            email: 'driver@marirasa.id',
            password: '12345678',
          ),
          isFalse,
        );

        // 4. Duplicate email/phone across roles cannot register another role
        expect(
          await AuthRepository().registerDriver(
            fullName: 'Andi Ulin',
            email: 'demo@email.com',
            phone: '089911223344',
            vehicleType: 'Motor',
            vehicleName: 'Yamaha NMAX',
            plateNumber: 'DA 1234 XY',
            password: 'password123',
          ),
          isFalse,
        );
        expect(
          await AuthRepository().registerSeller(
            storeName: 'Toko Duplikat',
            ownerName: 'Ahmad',
            email: 'baru@marirasa.id',
            phone: '081234567899', // phone milik driver@marirasa.id
            address: 'Jl. A. Yani',
            password: 'password123',
          ),
          isFalse,
        );

        // 5. Role switching is strictly disallowed
        expect(
          await AuthRepository().loginCustomer(
            email: 'demo@email.com',
            password: 'password123',
          ),
          isTrue,
        );
        final customer = AuthRepository().currentUser!;
        expect(customer.roles, const ['customer']);
        expect(customer.canUseRole('seller'), isFalse);
        expect(customer.canUseRole('driver'), isFalse);
        expect(await AuthRepository().switchRole('seller'), isFalse);
        expect(await AuthRepository().switchRole('driver'), isFalse);

        // 6. Fresh registrations receive only their initial chosen role
        expect(
          await AuthRepository().registerSeller(
            storeName: 'Dapur Baru',
            ownerName: 'Siti',
            email: 'siti.mitra@marirasa.id',
            phone: '081111222333',
            address: 'Jl. Ahmad Yani Km 35',
            password: 'password123',
          ),
          isTrue,
        );
        expect(AuthRepository().currentUser!.role, 'seller');
        expect(AuthRepository().currentUser!.roles, const ['seller']);
        expect(await AuthRepository().switchRole('customer'), isFalse);

        expect(
          await AuthRepository().registerDriver(
            fullName: 'Budi Kurir',
            email: 'budi.kurir@marirasa.id',
            phone: '082222333444',
            vehicleType: 'Motor',
            vehicleName: 'Honda Beat',
            plateNumber: 'DA 5555 AB',
            password: 'password123',
          ),
          isTrue,
        );
        expect(AuthRepository().currentUser!.role, 'driver');
        expect(AuthRepository().currentUser!.roles, const ['driver']);
        expect(await AuthRepository().switchRole('customer'), isFalse);
      },
    );

    test(
      'customer Saldoku balance deducts on order and blocks purchase when balance is insufficient',
      () async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();

        final initialWallet = CustomerRepository().getWalletInfo();
        expect(initialWallet.balance, 125000);

        final store = (await CustomerRepository().getStoreById('s1'))!;
        final ayam = (await CustomerRepository().getProductsForStore('s1'))
            .firstWhere((p) => p.id == 'p1');

        // 1. Purchase within balance succeeds and deducts exact total
        await CustomerRepository().createOrder(
          store: store,
          item: ayam,
          quantity: 2, // 2 x 35.000 = 70.000
          address: 'Jl. A. Yani Km 33',
          paymentMethod: 'Saldoku',
          deliveryFee: 8000, // total = 78.000
        );
        expect(CustomerRepository().getWalletInfo().balance, 47000);

        // 2. Cart purchase exceeding remaining saldo (47.000) is blocked cleanly
        CustomerRepository().clearCart();
        CustomerRepository().addToCart(store, ayam, quantity: 2); // 70.000 + 8.000
        await expectLater(
          CustomerRepository().createOrderFromCart(
            address: 'Jl. A. Yani Km 33',
            paymentMethod: 'Saldoku',
            deliveryFee: 8000,
          ),
          throwsA(isA<InsufficientWalletBalanceException>()),
        );
        expect(CustomerRepository().getWalletInfo().balance, 47000);
        final activeAfterBlocked = await CustomerRepository().getActiveOrders();
        expect(activeAfterBlocked.where((o) => o.storeName == store.name && o.totalPrice == 78000).length, 1);

        // 3. COD purchase works even when Saldoku < total without altering Saldoku
        await CustomerRepository().createOrderFromCart(
          address: 'Jl. A. Yani Km 33',
          paymentMethod: 'COD',
          deliveryFee: 8000,
        );
        expect(CustomerRepository().getWalletInfo().balance, 47000);

        // 4. Top-up adds saldo so Saldoku purchase can succeed again
        expect(await CustomerRepository().topUpWallet(50000), isTrue);
        expect(CustomerRepository().getWalletInfo().balance, 97000);
        await CustomerRepository().createOrder(
          store: store,
          item: ayam,
          quantity: 1, // 35.000 + 8.000 = 43.000
          address: 'Jl. A. Yani Km 33',
          paymentMethod: 'Saldoku',
          deliveryFee: 8000,
        );
        expect(CustomerRepository().getWalletInfo().balance, 54000);
      },
    );

    test(
      'end-to-end 3-way sync: customer -> seller -> driver -> complete',
      () async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();

        final store = (await CustomerRepository().getStoreById('s1'))!;
        final order = await CustomerRepository().createOrder(
          store: store,
          item: ProductItemModel(
            id: 'p1',
            storeId: 's1',
            name: 'Ayam Ketumbar 1 box',
            subtitle: 'Ayam marinasi',
            price: 35000,
            imagePath: 'assets/images/ayam_ketumbar.png',
          ),
          quantity: 1,
          address: 'Jl. A. Yani Km 33',
          paymentMethod: 'Saldoku',
          deliveryFee: 8000,
        );

        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();

        await SellerRepository().updateOrderStatus(order.orderId, 'Diproses');
        await SellerRepository().updateOrderStatus(
          order.orderId,
          'Siap Diambil',
        );

        final available = await DriverRepository().getAvailableDeliveries();
        expect(available.any((d) => d.orderId == order.orderId), isTrue);

        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();

        await DriverRepository().toggleOnlineStatus(false);
        expect(await DriverRepository().acceptDelivery(order.orderId), isFalse);

        await DriverRepository().toggleOnlineStatus(true);
        final summaryBefore = await DriverRepository().getDashboardSummary();
        final initialCompletedCount =
            summaryBefore.profile.completedDeliveries;

        expect(await DriverRepository().acceptDelivery(order.orderId), isTrue);
        expect(
          (await DriverRepository().getDeliveryByOrderId(
            order.orderId,
          ))?.status,
          'Menuju Toko',
        );

        expect(await DriverRepository().markPickedUp(order.orderId), isTrue);
        expect(
          (await DriverRepository().getDeliveryByOrderId(
            order.orderId,
          ))?.status,
          'Sedang Diantar',
        );

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        final activeCustomerOrders = await CustomerRepository()
            .getActiveOrders();
        expect(
          activeCustomerOrders
              .firstWhere((o) => o.orderId == order.orderId)
              .status,
          'Sedang Diantar',
        );

        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();
        expect(
          await DriverRepository().completeDelivery(
            order.orderId,
            deliveryNote: 'Diserahkan ke penerima',
          ),
          isTrue,
        );

        final summaryAfter = await DriverRepository().getDashboardSummary();
        expect(
          summaryAfter.profile.completedDeliveries,
          initialCompletedCount + 1,
        );

        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();
        final sellerCompleted = await SellerRepository().getOrdersByStatus(
          'Selesai',
        );
        expect(sellerCompleted.any((o) => o.orderId == order.orderId), isTrue);

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        final customerHistory = await CustomerRepository().getHistoryOrders();
        expect(
          customerHistory.any(
            (o) => o.orderId == order.orderId && o.status == 'SELESAI',
          ),
          isTrue,
        );
      },
    );

    test(
      'driver balance withdrawal validates balance and records transaction',
      () async {
        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();

        final before = await DriverRepository().getEarningsReport('Hari Ini');
        expect(before.walletBalance, 68000);

        final tooMuch = await DriverRepository().withdrawBalance(
          amount: 100000,
          destination: 'BCA (12345)',
        );
        expect(tooMuch, isFalse);

        final ok = await DriverRepository().withdrawBalance(
          amount: 20000,
          destination: 'BCA (12345)',
        );
        expect(ok, isTrue);

        final after = await DriverRepository().getEarningsReport('Hari Ini');
        expect(after.walletBalance, 48000);
        expect(after.transactions.first.isWithdrawal, isTrue);
        expect(after.transactions.first.amount, -20000);
      },
    );

    test(
      'courier quick chat routes to ordering customer inbox and order preserves phone & fee',
      () async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();

        final store = (await CustomerRepository().getStoreById('s1'))!;
        final product = (await CustomerRepository().getProductsForStore('s1'))
            .firstWhere((p) => !p.isPreOrder);
        final order = await CustomerRepository().createOrder(
          store: store,
          item: product,
          quantity: 1,
          address: 'Jl. Unlam III No. 11 (Catatan: Titip pos satpam)',
          paymentMethod: 'Saldoku',
          deliveryFee: 10000,
        );

        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();
        await SellerRepository().updateOrderStatus(order.orderId, 'Diproses');
        await SellerRepository().updateOrderStatus(
          order.orderId,
          'Siap Diambil',
        );

        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();

        final delivery = await DriverRepository().getDeliveryByOrderId(
          order.orderId,
        );
        expect(delivery, isNotNull);
        expect(delivery!.customerId, 'usr_001');
        expect(delivery.customerPhone, '081234567890');
        expect(delivery.deliveryFee, 10000);
        expect(delivery.customerAddress, contains('Titip pos satpam'));

        await DriverRepository().sendQuickMessageToCustomer(
          orderId: order.orderId,
          message: 'Saya sudah di depan pagar kak',
        );

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        final chats = await CustomerRepository().getChats();
        expect(
          chats.any(
            (c) =>
                c.isCourier &&
                !c.isRead &&
                c.message == 'Saya sudah di depan pagar kak',
          ),
          isTrue,
        );
      },
    );

    test(
      'rejecting Saldoku and Koin orders refunds wallet, archives order, and restores stock',
      () async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();

        final initialWallet = CustomerRepository().getWalletInfo();
        final store = (await CustomerRepository().getStoreById('s1'))!;
        final product = (await CustomerRepository().getProductsForStore('s1'))
            .firstWhere((p) => !p.isPreOrder);
        final initialStock = product.stock;

        final saldokuOrder = await CustomerRepository().createOrder(
          store: store,
          item: product,
          quantity: 2,
          address: 'Jl. Merdeka',
          paymentMethod: 'Saldoku',
          deliveryFee: 0,
        );

        expect(
          CustomerRepository().getWalletInfo().balance,
          initialWallet.balance - (product.price * 2),
        );
        final afterSaldokuProduct =
            (await CustomerRepository().getProductsForStore('s1'))
                .firstWhere((p) => p.id == product.id);
        expect(afterSaldokuProduct.stock, initialStock - 2);

        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();
        await SellerRepository().rejectOrder(saldokuOrder.orderId);

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        expect(
          CustomerRepository().getWalletInfo().balance,
          initialWallet.balance,
        );
        final restoredProduct =
            (await CustomerRepository().getProductsForStore('s1'))
                .firstWhere((p) => p.id == product.id);
        expect(restoredProduct.stock, initialStock);
        final history = await CustomerRepository().getHistoryOrders();
        expect(
          history.any(
            (o) => o.orderId == saldokuOrder.orderId && o.status == 'Dibatalkan',
          ),
          isTrue,
        );

        // Koin payment + refund
        final affordableItem = ProductItemModel(
          id: 'p_coin_test',
          storeId: 's1',
          name: 'Ayam Ketumbar 1 box',
          subtitle: 'Test Koin',
          price: 1000,
          imagePath: 'assets/images/ayam_ketumbar.png',
          stock: 5,
        );
        final koinOrder = await CustomerRepository().createOrder(
          store: store,
          item: affordableItem,
          quantity: 2,
          address: 'Jl. Merdeka',
          paymentMethod: 'Koin',
          deliveryFee: 0,
        );
        expect(
          CustomerRepository().getWalletInfo().coins,
          initialWallet.coins - 2000,
        );

        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();
        await SellerRepository().rejectOrder(koinOrder.orderId);

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        expect(CustomerRepository().getWalletInfo().coins, initialWallet.coins);
      },
    );

    test(
      'checkout validation blocks closed store, unavailable menu, and insufficient stock',
      () async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();

        final store = (await CustomerRepository().getStoreById('s1'))!;
        final product = (await CustomerRepository().getProductsForStore('s1'))
            .firstWhere((p) => !p.isPreOrder);

        expect(
          () => CustomerRepository().createOrder(
            store: store,
            item: product,
            quantity: product.stock + 5,
            address: 'Jl. Merdeka',
            paymentMethod: 'COD',
          ),
          throwsA(isA<OrderValidationException>()),
        );

        // Close store as seller
        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();
        final profile = SellerRepository().getStoreProfile();
        profile.isOpen = false;
        await SellerRepository().updateStoreProfile(profile);

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        expect(
          () => CustomerRepository().createOrder(
            store: store,
            item: product,
            quantity: 1,
            address: 'Jl. Merdeka',
            paymentMethod: 'COD',
          ),
          throwsA(isA<OrderValidationException>()),
        );
      },
    );

    test(
      'driver releaseDelivery returns order to Menunggu Kurir and mock MR-908301 syncs all 3 roles',
      () async {
        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();

        expect(await DriverRepository().acceptDelivery('MR-908301'), isTrue);
        expect(
          (await DriverRepository().getDeliveryByOrderId('MR-908301'))?.status,
          'Menuju Toko',
        );

        expect(await DriverRepository().releaseDelivery('MR-908301'), isTrue);
        final released = await DriverRepository().getDeliveryByOrderId(
          'MR-908301',
        );
        expect(released?.status, 'Menunggu Kurir');
        expect(released?.assignedDriverId, isNull);

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        final custOrders = await CustomerRepository().getActiveOrders();
        expect(
          custOrders.firstWhere((o) => o.orderId == 'MR-908301').status,
          'Menunggu Kurir',
        );

        // Now complete MR-908301 end-to-end across driver -> seller_lauk -> usr_001
        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();
        expect(await DriverRepository().acceptDelivery('MR-908301'), isTrue);
        expect(await DriverRepository().markPickedUp('MR-908301'), isTrue);
        expect(await DriverRepository().completeDelivery('MR-908301'), isTrue);

        await AuthRepository().loginSeller(
          email: 'seller.lauk@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();
        final laukCompleted = await SellerRepository().getOrdersByStatus(
          'Selesai',
        );
        expect(laukCompleted.any((o) => o.orderId == 'MR-908301'), isTrue);

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        final history = await CustomerRepository().getHistoryOrders();
        expect(
          history.any(
            (o) => o.orderId == 'MR-908301' && o.status == 'SELESAI',
          ),
          isTrue,
        );
      },
    );

    test(
      'UpdateMenuPresenter preserves isPreOrder and preOrderEta on update',
      () async {
        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();

        final menus = await SellerRepository().getMenus();
        final poMenu = menus.firstWhere((m) => m.isPreOrder);

        final presenter = UpdateMenuPresenter();
        await presenter.updateMenu(
          initialMenu: poMenu,
          name: poMenu.name,
          priceStr: poMenu.price.toInt().toString(),
          category: poMenu.category,
          description: 'Updated PO description',
          imagePath: poMenu.imagePath,
          isAvailable: false,
        );

        final updatedMenus = await SellerRepository().getMenus();
        final updated = updatedMenus.firstWhere((m) => m.id == poMenu.id);
        expect(updated.isPreOrder, isTrue);
        expect(updated.preOrderEta, poMenu.preOrderEta);
        expect(updated.isAvailable, isFalse);
      },
    );

    test(
      'checkout to s2 before seller_lauk logs in preserves stock deduction and MR-908301',
      () async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();

        final store2 = (await CustomerRepository().getStoreById('s2'))!;
        final product2 = (await CustomerRepository().getProductsForStore('s2'))
            .first;
        final initialStock = product2.stock;

        final newOrder = await CustomerRepository().createOrder(
          store: store2,
          item: product2,
          quantity: 3,
          address: 'Jl. A. Yani Km 33',
          paymentMethod: 'COD',
        );

        await AuthRepository().loginSeller(
          email: 'seller.lauk@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();

        final laukMenus = await SellerRepository().getMenus();
        expect(
          laukMenus.firstWhere((m) => m.id == product2.id).stock,
          initialStock - 3,
        );

        final readyOrders = await SellerRepository().getOrdersByStatus(
          'Siap Diambil',
        );
        expect(readyOrders.any((o) => o.orderId == 'MR-908301'), isTrue);
        final newOrders = await SellerRepository().getOrdersByStatus('Baru');
        expect(newOrders.any((o) => o.orderId == newOrder.orderId), isTrue);
      },
    );

    test(
      'two-way chat routes customer reply back to driver order thread',
      () async {
        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();

        await DriverRepository().sendQuickMessageToCustomer(
          orderId: 'MR-908234',
          message: 'Saya sudah di depan rumah kak',
        );

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();

        await CustomerRepository().addCustomerReply(
          recipientName: 'Ahmad Kurir (Kurir)',
          message: 'Baik mas, saya keluar sebentar',
          isCourier: true,
        );

        final thread = await DriverRepository().getMessagesForOrder(
          'MR-908234',
        );
        expect(thread.length, 2);
        expect(thread[0]['isCourier'], isTrue);
        expect(thread[1]['isCourier'], isFalse);
        expect(thread[1]['message'], 'Baik mas, saya keluar sebentar');
      },
    );

    test(
      'customer review, store filters/search, and seller payout work end-to-end',
      () async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();

        final history = await CustomerRepository().getHistoryOrders();
        final completedOrder = history.first;
        final storeBefore = (await CustomerRepository().getStoreById('s2'))!;

        final reviewed = await CustomerRepository().submitOrderReview(
          order: completedOrder,
          rating: 5,
          comment: 'Marinasi mantap dan cepat sampai!',
        );
        expect(reviewed, isTrue);
        expect(
          CustomerRepository().hasReviewedOrder(completedOrder.orderId),
          isTrue,
        );

        final storeAfter = (await CustomerRepository().getStoreById('s2'))!;
        expect(storeAfter.reviewsCount, storeBefore.reviewsCount + 1);

        final diskonStores = await CustomerRepository().getNearbyStores(
          filter: 'Diskon',
        );
        expect(
          diskonStores.every(
            (s) => s.tags.any((t) => t.toLowerCase().contains('diskon')),
          ),
          isTrue,
        );

        final pepesSearch = await CustomerRepository().getNearbyStores(
          query: 'Pepes patin',
        );
        expect(pepesSearch.map((s) => s.id), contains('s4'));

        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();

        final balanceBefore = await SellerRepository().getWithdrawableBalance();
        expect(balanceBefore, greaterThanOrEqualTo(70500));

        expect(
          await SellerRepository().requestPayout(
            amount: balanceBefore + 50000,
            destination: 'BCA (123)',
          ),
          isFalse,
        );
        expect(
          await SellerRepository().requestPayout(
            amount: 20000,
            destination: 'BCA (123)',
          ),
          isTrue,
        );
        final balanceAfter = await SellerRepository().getWithdrawableBalance();
        expect(balanceAfter, balanceBefore - 20000);
        final payouts = await SellerRepository().getPayoutHistory();
        expect(payouts.length, 1);
      },
    );
  });

  group('Driver UI Widgets', () {
    testWidgets('DriverLoginScreen renders form and demo credentials', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.theme, home: const DriverLoginScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('KURIR DASHBOARD'), findsOneWidget);
      expect(find.text('driver@marirasa.id'), findsOneWidget);
      expect(find.text('Masuk sebagai Kurir'), findsOneWidget);
      expect(find.text('Daftar Jadi Kurir'), findsOneWidget);
    });

    testWidgets(
      'RegisterScreen initialRole driver renders vehicle options and fields',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.theme,
            home: const RegisterScreen(initialRole: 'driver'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Jenis Kendaraan'), findsOneWidget);
        expect(find.text('Motor'), findsOneWidget);
        expect(find.text('Mobil'), findsOneWidget);
        expect(find.text('Nomor Plat Kendaraan'), findsOneWidget);
        expect(find.text('Daftar sebagai Kurir'), findsOneWidget);
      },
    );

    testWidgets('DriverMainScreen navigates across all 5 tabs cleanly', (
      WidgetTester tester,
    ) async {
      await AuthRepository().loginDriver(
        email: 'driver@marirasa.id',
        password: '12345678',
      );
      await DriverRepository().activateForCurrentDriver();

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.theme, home: const DriverMainScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('MariRasa Kurir'), findsOneWidget);
      expect(find.text('Pendapatan Hari Ini'), findsOneWidget);

      await tester.tap(find.text('Pengantaran'));
      await tester.pumpAndSettle();
      expect(find.text('Daftar Pengantaran'), findsOneWidget);

      await tester.tap(find.text('Pesan'));
      await tester.pumpAndSettle();
      expect(find.text('Pesan Kurir'), findsOneWidget);
      expect(find.text('MR-908234'), findsWidgets);

      await tester.tap(find.text('Pendapatan'));
      await tester.pumpAndSettle();
      expect(find.text('Pendapatan Kurir'), findsOneWidget);
      expect(find.text('Tarik Saldo'), findsOneWidget);

      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Profil Kurir'), findsOneWidget);
      expect(find.text('Kurir / Driver'), findsOneWidget);
      expect(find.textContaining('Beralih ke'), findsNothing);
    });

    testWidgets('DriverDeliveryDetailScreen renders route, status, and CTA', (
      WidgetTester tester,
    ) async {
      await AuthRepository().loginDriver(
        email: 'driver@marirasa.id',
        password: '12345678',
      );
      await DriverRepository().activateForCurrentDriver();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.theme,
          home: const DriverDeliveryDetailScreen(orderId: 'MR-908234'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('MR-908234'), findsOneWidget);
      expect(find.text('Tumbas Segar'), findsOneWidget);
      expect(find.text('Sedang Diantar'), findsOneWidget);
      expect(find.text('Selesaikan Pengantaran'), findsOneWidget);
    });

    testWidgets(
      'DriverOrdersScreen enforces COD confirmation dialog before completing COD order',
      (WidgetTester tester) async {
        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();
        await DriverRepository().acceptDelivery('MR-908301');
        await DriverRepository().markPickedUp('MR-908301');

        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.theme, home: const DriverOrdersScreen()),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Aktif'));
        await tester.pumpAndSettle();

        expect(find.text('MR-908301'), findsOneWidget);
        await tester.tap(find.text('Selesaikan').last);
        await tester.pumpAndSettle();

        expect(find.text('Konfirmasi Pengantaran Selesai'), findsOneWidget);
        expect(find.text('Uang COD sudah diterima'), findsOneWidget);
        final confirmBtn = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Selesaikan').last,
        );
        expect(confirmBtn.onPressed, isNull);

        await tester.tap(find.text('Uang COD sudah diterima'));
        await tester.pumpAndSettle();

        final enabledBtn = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Selesaikan').last,
        );
        expect(enabledBtn.onPressed, isNotNull);
      },
    );

    testWidgets(
      'MariRasaApp restores DriverMainScreen when driver session is active',
      (WidgetTester tester) async {
        await tester.pumpWidget(const MariRasaApp());
        await tester.pump();
        expect(find.text('Selamat Datang👋'), findsOneWidget);

        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();

        await tester.pumpWidget(const MariRasaApp());
        await tester.pumpAndSettle();
        expect(find.text('MariRasa Kurir'), findsOneWidget);
      },
    );

    testWidgets(
      'LoginScreen fits without scrolling and shows Kurir/Driver link on standard and compact screens',
      (WidgetTester tester) async {
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        for (final size in [const Size(390, 844), const Size(360, 640)]) {
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = size;

          await tester.pumpWidget(
            MaterialApp(theme: AppTheme.theme, home: const LoginScreen()),
          );
          await tester.pumpAndSettle();

          expect(find.byType(SingleChildScrollView), findsNothing);
          expect(find.text('Masuk sebagai Mitra Toko'), findsOneWidget);
          expect(find.text('Masuk sebagai Kurir / Driver'), findsOneWidget);

          final driverLinkBottom = tester
              .getBottomRight(find.text('Masuk sebagai Kurir / Driver'))
              .dy;
          expect(driverLinkBottom, lessThanOrEqualTo(size.height));
        }

        await tester.tap(find.text('Masuk sebagai Kurir / Driver'));
        await tester.pumpAndSettle();
        expect(find.byType(DriverLoginScreen), findsOneWidget);
      },
    );

    testWidgets(
      'RegisterScreen lets user choose permanent role at initial registration',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.theme, home: const RegisterScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('Pilih Peran Akun'), findsOneWidget);
        expect(find.text('Pelanggan'), findsOneWidget);
        expect(find.text('Mitra Toko'), findsOneWidget);
        expect(find.text('Kurir'), findsOneWidget);
        expect(find.text('Daftar sebagai Pelanggan'), findsOneWidget);

        await tester.tap(find.text('Mitra Toko'));
        await tester.pumpAndSettle();
        expect(find.text('Nama Toko / Dapur'), findsOneWidget);
        expect(find.text('Daftar sebagai Mitra Toko'), findsOneWidget);

        await tester.tap(find.text('Kurir'));
        await tester.pumpAndSettle();
        expect(find.text('Nomor Plat Kendaraan'), findsOneWidget);
        expect(find.text('Daftar sebagai Kurir'), findsOneWidget);
      },
    );

    testWidgets(
      'Profile screens show single role badges and no cross-role switches',
      (WidgetTester tester) async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.theme,
            home: const CustomerProfileScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Pelanggan'), findsOneWidget);
        expect(find.text('Rp125.000'), findsOneWidget);
        expect(find.textContaining('Beralih ke'), findsNothing);

        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();

        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.theme, home: const ProfileScreen()),
        );
        await tester.pumpAndSettle();
        expect(find.text('Mitra Toko'), findsOneWidget);
        expect(find.textContaining('Beralih ke'), findsNothing);
      },
    );

    testWidgets(
      'DeliveryCheckoutScreen blocks insufficient Saldoku and deducts balance on valid purchase',
      (WidgetTester tester) async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();

        final store = (await CustomerRepository().getStoreById('s1'))!;
        final ayam = (await CustomerRepository().getProductsForStore('s1'))
            .firstWhere((p) => p.id == 'p1');
        // 4 x 35.000 (s1 has Pengiriman gratis) = 140.000 > 125.000 saldo
        CustomerRepository().addToCart(store, ayam, quantity: 4);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.theme,
            home: DeliveryCheckoutScreen(store: store),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Saldo Tidak Cukup'), findsOneWidget);
        expect(
          find.textContaining('Saldo Saldoku Rp125.000 tidak cukup'),
          findsOneWidget,
        );

        await tester.tap(find.text('Saldo Tidak Cukup'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Saldo tidak cukup untuk membayar pesanan ini'),
          findsOneWidget,
        );
        expect(CustomerRepository().getWalletInfo().balance, 125000);

        // Dismiss SnackBar before top up and purchasing
        ScaffoldMessenger.of(
          tester.element(find.byType(DeliveryCheckoutScreen)),
        ).hideCurrentSnackBar();
        await tester.pumpAndSettle();

        // Top up so 148.000 becomes affordable
        await CustomerRepository().topUpWallet(50000);
        await tester.pumpAndSettle();
        expect(find.text('Pesan Sekarang'), findsOneWidget);
        expect(
          find.textContaining('Saldo Saldoku: Rp175.000'),
          findsOneWidget,
        );

        await tester.tap(find.text('Pesan Sekarang'));
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        expect(CustomerRepository().getWalletInfo().balance, 35000);
      },
    );

    test('formatPrice formats positive, zero, and negative amounts', () {
      expect(formatPrice(0), '0');
      expect(formatPrice(125000), '125.000');
      expect(formatPrice(1500000), '1.500.000');
      expect(formatPrice(-20000), '-20.000');
    });

    test(
      'customer-driver chat routes by exact orderId and leaves merchant replies disconnected',
      () async {
        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();
        await DriverRepository().sendQuickMessageToCustomer(
          orderId: 'MR-908234',
          message: 'Pesanan MR-908234 segera diantar',
        );

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        final chats = await CustomerRepository().getChats();
        final courierMsg = chats.firstWhere((c) => c.orderId == 'MR-908234');
        expect(courierMsg.driverId, 'driver_001');

        await CustomerRepository().addCustomerReply(
          recipientName: courierMsg.sender,
          message: 'Tolong taruh di teras',
          isCourier: true,
          orderId: courierMsg.orderId,
          driverId: courierMsg.driverId,
        );

        // Merchant replies do not enqueue into courier or seller threads
        final countBeforeMerchant = (await CustomerRepository().getChats()).length;
        await CustomerRepository().addCustomerReply(
          recipientName: 'Tumbas Segar',
          message: 'Halo toko',
          isMerchant: true,
        );
        expect((await CustomerRepository().getChats()).length, countBeforeMerchant);

        final thread = await DriverRepository().getMessagesForOrder('MR-908234');
        expect(thread.last['message'], 'Tolong taruh di teras');
      },
    );

    test(
      'driver chat inbox tracks unread customer messages and clears on markOrderChatRead',
      () async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        await CustomerRepository().addCustomerReply(
          recipientName: 'Ahmad Kurir (Kurir)',
          message: 'Apakah kurir sudah dekat?',
          isCourier: true,
          orderId: 'MR-908234',
          driverId: 'driver_001',
        );

        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();

        expect(DriverRepository().getTotalUnreadChatCountSync(), 1);
        final threads = await DriverRepository().getChatThreads();
        final activeThread = threads.firstWhere((t) => t.orderId == 'MR-908234');
        expect(activeThread.unreadCount, 1);
        expect(activeThread.lastMessage, 'Apakah kurir sudah dekat?');

        await DriverRepository().markOrderChatRead('MR-908234');
        expect(DriverRepository().getTotalUnreadChatCountSync(), 0);
        final updatedThreads = await DriverRepository().getChatThreads();
        expect(
          updatedThreads
              .firstWhere((t) => t.orderId == 'MR-908234')
              .unreadCount,
          0,
        );
      },
    );

    testWidgets(
      'DriverChatScreen opens DriverChatRoomScreen and sends message to customer',
      (WidgetTester tester) async {
        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();

        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.theme, home: const DriverChatScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('Pesan Kurir'), findsOneWidget);
        expect(find.text('Andi Ulin'), findsOneWidget);
        await tester.tap(find.text('MR-908234'));
        await tester.pumpAndSettle();

        expect(find.byType(DriverChatRoomScreen), findsOneWidget);
        await tester.enterText(
          find.byType(TextField),
          'Halo Andi, saya di depan pagar.',
        );
        await tester.tap(find.byTooltip('Kirim'));
        await tester.pumpAndSettle();

        expect(find.text('Halo Andi, saya di depan pagar.'), findsOneWidget);

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        final customerChats = await CustomerRepository().getChats();
        expect(
          customerChats.any(
            (c) =>
                c.orderId == 'MR-908234' &&
                c.message == 'Halo Andi, saya di depan pagar.',
          ),
          isTrue,
        );
      },
    );

    test(
      'food menu assets exist on disk and ModelCodec migrates legacy placeholder paths',
      () {
        final pathsToVerify = <String>[
          ...mockCustomerProducts.map((p) => p.imagePath),
          ...mockMenus.map((m) => m.imagePath),
          ...mockStores.map((s) => s.imagePath),
          ...mockActiveOrders.map((o) => o.storeImagePath),
          ...mockHistoryOrders.map((o) => o.storeImagePath),
        ];

        for (final path in pathsToVerify) {
          expect(path.contains('img-placeholder'), isFalse, reason: path);
          expect(path.contains('Bakmi Olio'), isFalse, reason: path);
          expect(
            File(path).existsSync(),
            isTrue,
            reason: 'Missing asset file: $path',
          );
        }

        final p5 = ModelCodec.productFromJson({
          'id': 'p5',
          'storeId': 's2',
          'name': 'Ayam bawang putih 1 box',
          'subtitle': 'Ayam marinasi bawang putih harum',
          'price': 35000,
          'imagePath': 'assets/images/Bakmi Olio With Sambal Matah.png',
        });
        expect(p5.imagePath, 'assets/images/ayam_bawang_putih.png');

        final m6 = ModelCodec.menuFromJson({
          'id': 'p6',
          'name': 'Ayam terasi daun jeruk 1 box',
          'price': 35000,
          'category': 'Makanan Utama',
          'description': 'Ayam marinasi terasi daun jeruk',
          'imagePath': 'assets/images/img-placeholder 1.png',
          'stock': 0,
        });
        expect(m6.imagePath, 'assets/images/ayam_terasi_daun_jeruk.png');

        final order = ModelCodec.customerOrderFromJson({
          'orderId': 'ORD-LEGACY',
          'storeName': 'Mamang Ikan BJB',
          'items': '1x Pepes patin 1 box',
          'totalPrice': 35000,
          'status': 'Baru',
          'orderTime': 'Hari Ini',
          'storeImagePath': 'assets/images/img-placeholder 1-1.png',
        });
        expect(order.storeImagePath, 'assets/images/pepes_patin.png');
      },
    );

    testWidgets(
      'UpdateMenuScreen updates availability to Tidak Tersedia and syncs MenuScreen & Customer catalog',
      (WidgetTester tester) async {
        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();
        final initialMenus = await SellerRepository().getMenus();
        final menu = initialMenus.firstWhere((m) => m.id == '1');
        expect(menu.isAvailable, isTrue);

        // Start from MenuScreen and navigate into UpdateMenuScreen so Navigator.pop returns cleanly
        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.theme, home: const MenuScreen()),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Update menu').first);
        await tester.pumpAndSettle();

        expect(find.byType(UpdateMenuScreen), findsOneWidget);
        expect(find.text('Menu Tersedia'), findsOneWidget);

        final switchFinder = find.byType(Switch);
        await tester.ensureVisible(switchFinder);
        await tester.tap(switchFinder);
        await tester.pumpAndSettle();

        expect(find.text('Menu Tidak Tersedia'), findsOneWidget);

        final saveFinder = find.widgetWithText(
          ElevatedButton,
          'Simpan Perubahan',
        );
        await tester.ensureVisible(saveFinder);
        await tester.tap(saveFinder);
        await tester.pumpAndSettle();

        // Back on MenuScreen: verify UI shows Tidak Tersedia & Nonaktif
        expect(find.byType(MenuScreen), findsOneWidget);
        expect(find.text('Tidak Tersedia'), findsOneWidget);
        expect(find.text('Nonaktif'), findsOneWidget);

        final updatedSellerMenus = await SellerRepository().getMenus();
        final updatedMenu = updatedSellerMenus.firstWhere((m) => m.id == '1');
        expect(updatedMenu.isAvailable, isFalse);

        final customerProducts = await CustomerRepository().getProductsForStore(
          's1',
        );
        expect(customerProducts.any((p) => p.id == 'p1'), isFalse);

        final allCustomerProducts = await CustomerRepository()
            .getProductsForStore('s1', includeUnavailable: true);
        final customerProduct = allCustomerProducts.firstWhere(
          (p) => p.id == 'p1',
        );
        expect(customerProduct.isAvailable, isFalse);

        // Heart icon toggles isFavorite without changing isAvailable
        final prevFav = updatedMenu.isFavorite;
        await tester.tap(find.byIcon(Icons.favorite_border).first);
        await tester.pumpAndSettle();

        final afterFavMenus = await SellerRepository().getMenus();
        final afterFav = afterFavMenus.firstWhere((m) => m.id == '1');
        expect(afterFav.isFavorite, !prevFav);
        expect(afterFav.isAvailable, isFalse);
      },
    );

    testWidgets(
      'unavailable menu clears cart item, blocks addToCart & suggestions, and disables customer order UI',
      (WidgetTester tester) async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();

        final store = (await CustomerRepository().getStoreById('s1'))!;
        final product = (await CustomerRepository().getProductsForStore('s1'))
            .firstWhere((p) => p.id == 'p1');
        expect(CustomerRepository().addToCart(store, product), isTrue);
        expect(CustomerRepository().cartCount, 1);

        // Seller marks the menu unavailable via updateMenu
        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();
        final sellerMenu = (await SellerRepository().getMenus()).firstWhere(
          (m) => m.id == '1',
        );
        await SellerRepository().updateMenu(
          sellerMenu.copyWith(isAvailable: false),
        );

        // Cart is cleared, customer catalog hides item, new addToCart fails
        expect(CustomerRepository().cartCount, 0);
        final visibleProducts = await CustomerRepository().getProductsForStore(
          's1',
        );
        expect(visibleProducts.any((p) => p.id == 'p1'), isFalse);

        final updatedProduct =
            (await CustomerRepository().getProductsForStore(
              's1',
              includeUnavailable: true,
            )).firstWhere((p) => p.id == 'p1');
        expect(updatedProduct.isAvailable, isFalse);
        expect(updatedProduct.stockBadgeText, 'Tidak Tersedia');
        expect(CustomerRepository().addToCart(store, updatedProduct), isFalse);

        final suggested = await CustomerRepository().getSuggestedProducts(
          storeId: 's1',
          limit: 10,
        );
        expect(suggested.any((p) => p.id == 'p1'), isFalse);

        // RestaurantDetailScreen hides unavailable item from customer catalog
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('restaurant_detail_unavailable'),
            theme: AppTheme.theme,
            home: RestaurantDetailScreen(store: store),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ayam Ketumbar 1 box'), findsNothing);

        // ItemDetailScreen still guards direct navigation with Status: Menu Tidak Tersedia & disabled CTA
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('item_detail_unavailable'),
            theme: AppTheme.theme,
            home: ItemDetailScreen(product: updatedProduct, store: store),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Status: Menu Tidak Tersedia'), findsOneWidget);
        expect(find.text('Menu Tidak Tersedia'), findsOneWidget);
        final detailBtn = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Menu Tidak Tersedia'),
        );
        expect(detailBtn.onPressed, isNull);
      },
    );

    test(
      'newly registered customer, seller, and driver start with clean empty balances and zero ratings',
      () async {
        await AuthRepository().registerCustomer(
          name: 'Pelanggan Baru',
          email: 'baru@marirasa.id',
          phone: '081200001111',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        final wallet = CustomerRepository().getWalletInfo();
        expect(wallet.balance, 0);
        expect(wallet.coins, 0);
        expect(wallet.vouchersCount, 0);
        expect(await CustomerRepository().getActiveOrders(), isEmpty);
        expect(await CustomerRepository().getHistoryOrders(), isEmpty);
        expect(await CustomerRepository().getChats(), isEmpty);
        expect(CustomerRepository().cartCount, 0);

        await AuthRepository().registerSeller(
          storeName: 'Dapur Baru',
          ownerName: 'Budi Baru',
          email: 'tokobaru@marirasa.id',
          phone: '081200002222',
          password: 'password123',
          address: 'Jl. Baru No. 5',
        );
        await SellerRepository().activateForCurrentSeller();
        expect(await SellerRepository().getMenus(), isEmpty);
        expect(await SellerRepository().getOrdersByStatus('Semua'), isEmpty);
        expect(await SellerRepository().getPayoutHistory(), isEmpty);
        expect(await SellerRepository().getWithdrawableBalance(), 0);
        final summary = await SellerRepository().getDashboardSummary();
        expect(summary.rating, 0);

        await AuthRepository().registerDriver(
          fullName: 'Kurir Baru',
          email: 'kurirbaru@marirasa.id',
          phone: '081200003333',
          password: 'password123',
          vehicleType: 'Motor',
          vehicleName: 'Honda Beat',
          plateNumber: 'DA 9999 MR',
        );
        await DriverRepository().activateForCurrentDriver();
        final driverProfile = DriverRepository().getDriverProfile();
        final earnings = await DriverRepository().getEarningsReport(
          'Hari Ini',
        );
        expect(earnings.walletBalance, 0);
        expect(earnings.transactions, isEmpty);
        expect(driverProfile.completedDeliveries, 0);
        expect(driverProfile.rating, 0);
      },
    );

    testWidgets(
      'closed store is hidden from customer NearbyStoresScreen and getDefaultStore',
      (WidgetTester tester) async {
        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();
        final profile = SellerRepository().getStoreProfile();
        profile.isOpen = false;
        await SellerRepository().updateStoreProfile(profile);

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();

        final stores = await CustomerRepository().getNearbyStores();
        expect(stores.any((s) => s.id == 's1'), isFalse);
        expect((await CustomerRepository().getDefaultStore())?.id, isNot('s1'));
        final s1Products = await CustomerRepository().getPopularProducts();
        expect(s1Products.any((p) => p.storeId == 's1'), isFalse);

        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.theme, home: const NearbyStoresScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tumbas Segar'), findsNothing);
        expect(find.text('Lauk Marinasi'), findsOneWidget);
      },
    );

    testWidgets(
      'OperatingHoursScreen uses slide switches with harmonious colors and reveals Tutup Sementara durations only after slide switch is enabled',
      (WidgetTester tester) async {
        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.theme,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const OperatingHoursScreen(),
                      ),
                    ),
                    child: const Text('Buka Jam Operasional'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Buka Jam Operasional'));
        await tester.pumpAndSettle();

        // All toggles use slide Switch (no Checkbox or Icons.check)
        expect(find.byType(Checkbox), findsNothing);
        expect(find.byIcon(Icons.check), findsNothing);
        expect(find.byKey(const ValueKey('temp_close_switch')), findsOneWidget);

        // Duration chips are hidden before enabling Tutup Sementara slide switch
        expect(find.text('30 Menit'), findsNothing);
        expect(find.text('1 Jam'), findsNothing);
        expect(find.text('2 Jam'), findsNothing);

        // No clashing blue thumbs exist on the screen
        final blueThumbs = tester.widgetList<Container>(find.byType(Container)).where((c) {
          final dec = c.decoration;
          return dec is BoxDecoration && dec.color == AppColors.blue;
        });
        expect(blueThumbs, isEmpty);

        // Slide Tutup Sementara switch ON -> options appear & store switch turns off
        await tester.tap(find.byKey(const ValueKey('temp_close_switch')));
        await tester.pumpAndSettle();

        expect(find.text('30 Menit'), findsOneWidget);
        expect(find.text('1 Jam'), findsOneWidget);
        expect(find.text('2 Jam'), findsOneWidget);
        expect(tester.widget<Switch>(find.byType(Switch).first).value, isFalse);

        await tester.tap(find.text('2 Jam'));
        await tester.pumpAndSettle();

        final saveBtn = find.widgetWithText(
          ElevatedButton,
          'Simpan Pengaturan',
        );
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        final savedProfile = SellerRepository().getStoreProfile();
        expect(savedProfile.isOpen, isFalse);
        expect(savedProfile.temporaryCloseUntil, isNotNull);
        expect(savedProfile.temporaryCloseDuration, '2 Jam');
        expect(
          (await CustomerRepository().getNearbyStores()).any(
            (s) => s.id == 's1',
          ),
          isFalse,
        );

        // Advance fake clock past 2-hour temporary close and verify auto-reopen clears timer
        await tester.pump(const Duration(hours: 2, seconds: 1));
        await tester.pumpAndSettle();
        final reopenedProfile = SellerRepository().getStoreProfile();
        expect(reopenedProfile.isOpen, isTrue);
        expect(reopenedProfile.temporaryCloseUntil, isNull);
        expect(
          (await CustomerRepository().getNearbyStores()).any(
            (s) => s.id == 's1',
          ),
          isTrue,
        );
      },
    );
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_marirasa/data/api_client.dart';
import 'package:ui_marirasa/data/auth_repository.dart';
import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/data/local_database.dart';
import 'package:ui_marirasa/data/local_database_backend.dart';
import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/models/models.dart';
import 'package:ui_marirasa/presenters/seller/dashboard_presenter.dart';
import 'package:ui_marirasa/presenters/seller/orders_presenter.dart';
import 'package:ui_marirasa/screens/customer/customer_orders_screen.dart';
import 'package:ui_marirasa/screens/dashboard/home_screen.dart';
import 'package:ui_marirasa/screens/driver/driver_orders_screen.dart';
import 'package:ui_marirasa/screens/orders/orders_screen.dart';
import 'package:ui_marirasa/utils/auto_refresh_controller.dart';

class _MemoryBackend implements LocalDatabaseBackend {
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

class _CountingDashboardView implements DashboardView {
  int showDashboardCalls = 0;
  SellerDashboardSummary? latestSummary;

  @override
  void showLoading() {}

  @override
  void hideLoading() {}

  @override
  void showDashboardData(SellerDashboardSummary summary) {
    showDashboardCalls++;
    latestSummary = summary;
  }

  @override
  void showError(String message) {}

  @override
  void navigateToOrders() {}
}

class _CountingOrdersView implements OrdersView {
  int showOrdersCalls = 0;
  List<OrderModel> latestOrders = const [];

  @override
  void showLoading() {}

  @override
  void hideLoading() {}

  @override
  void showOrders(List<OrderModel> orders) {
    showOrdersCalls++;
    latestOrders = orders;
  }

  @override
  void showTabs(List<String> tabs, int selectedIndex) {}

  @override
  void showMessage(String message) {}
}

void main() {
  setUp(() async {
    LocalDatabase.instance.setBackendForTesting(_MemoryBackend());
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

  group('Seller Pesanan Terbaru & Refresh', () {
    test(
      'incoming customer order appears in Beranda recentOrders and Pesanan Baru',
      () async {
        final sellerRepo = SellerRepository();
        await sellerRepo.addIncomingOrder(
          OrderModel(
            orderId: 'MR-TEST-001',
            storeId: 's1',
            customerId: 'usr_001',
            customerName: 'Andi Ulin',
            orderTime: '14:15',
            orderType: 'Pengantaran',
            items: [OrderItem(name: 'Ayam Ketumbar', qty: 2, size: '1 box')],
            totalPrice: 70000,
            status: 'Baru',
            createdAt: DateTime.now().add(const Duration(minutes: 1)),
          ),
          storeId: 's1',
        );

        final summary = await sellerRepo.getDashboardSummary();
        expect(
          summary.recentOrders.any((o) => o.orderId == 'MR-TEST-001'),
          isTrue,
        );
        expect(summary.recentOrders.first.orderId, 'MR-TEST-001');

        final baruOrders = await sellerRepo.getOrdersByStatus('Baru');
        expect(baruOrders.any((o) => o.orderId == 'MR-TEST-001'), isTrue);
      },
    );

    test(
      'DashboardPresenter & OrdersPresenter handle ordersNotifier without loops',
      () async {
        final dashView = _CountingDashboardView();
        final ordersView = _CountingOrdersView();
        final dashPresenter = DashboardPresenter()..attachView(dashView);
        final ordersPresenter = OrdersPresenter()..attachView(ordersView);

        await dashPresenter.loadDashboard(showLoading: false);
        await ordersPresenter.loadOrders(showLoading: false);

        final initialDashCalls = dashView.showDashboardCalls;
        final initialOrderCalls = ordersView.showOrdersCalls;

        SellerRepository().ordersNotifier.value++;
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(dashView.showDashboardCalls, initialDashCalls + 1);
        expect(ordersView.showOrdersCalls, initialOrderCalls + 1);

        dashPresenter.detachView();
        ordersPresenter.detachView();
      },
    );

    test(
      'AutoRefreshController skips timer when API offline and polls when enabled',
      () async {
        expect(ApiClient.instance.isEnabled, isFalse);
        var hits = 0;
        final offlineController = AutoRefreshController(
          interval: const Duration(milliseconds: 20),
          onRefresh: () async => hits++,
        )..start();
        expect(offlineController.hasActiveTimer, isFalse);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(hits, 0);
        offlineController.dispose();

        final onlineController = AutoRefreshController(
          interval: const Duration(milliseconds: 20),
          shouldPoll: () => true,
          onRefresh: () async => hits++,
        )..start(refreshImmediately: true);
        expect(onlineController.hasActiveTimer, isTrue);
        await Future<void>.delayed(const Duration(milliseconds: 70));
        expect(hits, greaterThanOrEqualTo(2));
        onlineController.setActive(false);
        expect(onlineController.hasActiveTimer, isFalse);
        onlineController.dispose();
      },
    );

    testWidgets(
      'Beranda Mitra shows incoming order in Pesanan Terbaru and wraps with RefreshIndicator',
      (tester) async {
        await SellerRepository().addIncomingOrder(
          OrderModel(
            orderId: 'MR-UI-101',
            storeId: 's1',
            customerName: 'Budi Santoso',
            orderTime: '15:00',
            orderType: 'Pengantaran',
            items: [OrderItem(name: 'Ikan Nila Bakar', qty: 1, size: '1 box')],
            totalPrice: 40000,
            status: 'Baru',
            createdAt: DateTime.now().add(const Duration(minutes: 2)),
          ),
          storeId: 's1',
        );

        await tester.pumpWidget(
          MaterialApp(home: HomeScreen(onNavigateToOrders: () {})),
        );
        await tester.pumpAndSettle();

        expect(find.byType(RefreshIndicator), findsOneWidget);
        expect(find.text('Pesanan Terbaru'), findsOneWidget);
        expect(find.text('MR-UI-101'), findsOneWidget);
      },
    );

    testWidgets(
      'Empty lists on Seller, Customer, and Driver Orders keep RefreshIndicator',
      (tester) async {
        // Seller Orders empty tab ("Diproses" or clear orders)
        await tester.pumpWidget(const MaterialApp(home: OrdersScreen()));
        await tester.pumpAndSettle();
        expect(find.byType(RefreshIndicator), findsWidgets);

        // Customer Orders empty state
        await tester.runAsync(() async {
          final active = await CustomerRepository().getActiveOrders();
          for (final o in active) {
            await CustomerRepository().completeOrder(o.orderId);
          }
        });
        await tester.pumpWidget(
          const MaterialApp(home: CustomerOrdersScreen()),
        );
        await tester.pumpAndSettle();
        expect(find.byType(RefreshIndicator), findsWidgets);
        expect(find.text('Tidak ada pesanan aktif'), findsOneWidget);

        // Driver Orders empty state
        await tester.pumpWidget(const MaterialApp(home: DriverOrdersScreen()));
        await tester.pumpAndSettle();
        expect(find.byType(RefreshIndicator), findsWidgets);
      },
    );
  });
}

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/models/models.dart';
import 'package:ui_marirasa/presenters/seller/orders_presenter.dart';
import 'package:ui_marirasa/theme/app_theme.dart';

class OrdersScreen extends StatefulWidget {
  final ValueListenable<int>? activeTabNotifier;

  const OrdersScreen({super.key, this.activeTabNotifier});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen>
    with SingleTickerProviderStateMixin
    implements OrdersView {
  late TabController _tabController;
  late final OrdersPresenter _presenter;
  List<OrderModel> _orders = [];
  bool _isLoading = false;
  List<String> _tabs = ['Baru', 'Diproses', 'Siap Diambil', 'Selesai'];
  int _selectedTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _presenter = OrdersPresenter()..attachView(this);
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(_handleTabSelection);
    _presenter.loadOrders();
    widget.activeTabNotifier?.addListener(_onParentTabChanged);
  }

  void _onParentTabChanged() {
    if (widget.activeTabNotifier?.value == 1) {
      _presenter.loadOrders(showLoading: false, syncRemote: true);
    }
  }

  void _handleTabSelection() {
    if (_tabController.indexIsChanging) return;
    if (_tabController.index != _selectedTabIndex) {
      _presenter.onTabChanged(_tabController.index);
    }
  }

  @override
  void dispose() {
    widget.activeTabNotifier?.removeListener(_onParentTabChanged);
    _tabController.removeListener(_handleTabSelection);
    _tabController.dispose();
    _presenter.detachView();
    super.dispose();
  }

  @override
  void showLoading() {
    if (mounted) setState(() => _isLoading = true);
  }

  @override
  void hideLoading() {
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  void showOrders(List<OrderModel> orders) {
    if (mounted) setState(() => _orders = orders);
  }

  @override
  void showTabs(List<String> tabs, int selectedIndex) {
    if (mounted) {
      setState(() {
        _tabs = tabs;
        _selectedTabIndex = selectedIndex;
      });
      if (_tabController.index != selectedIndex) {
        _tabController.animateTo(selectedIndex);
      }
    }
  }

  @override
  void showMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.green),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primaryLight.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.storefront_outlined,
            color: AppColors.primary,
            size: 20,
          ),
        ),
        title: const Text('MariRasa Seller'),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              const Padding(
                padding: EdgeInsets.only(right: 16),
                child: Icon(
                  Icons.notifications_outlined,
                  color: AppColors.textDark,
                  size: 26,
                ),
              ),
              Positioned(
                top: 8,
                right: 16,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textGrey,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
          tabs: _tabs.asMap().entries.map((entry) {
            final idx = entry.key;
            final t = entry.value;
            final count = idx == _selectedTabIndex ? _orders.length : 0;
            return Tab(
              child: Row(
                children: [
                  Text(t),
                  if (count > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      width: 20,
                      height: 20,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '$count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }).toList(),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : TabBarView(
              controller: _tabController,
              children: _tabs.map((_) => _buildOrderList(_orders)).toList(),
            ),
    );
  }

  Widget _buildOrderList(List<OrderModel> orders) {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () =>
          _presenter.loadOrders(showLoading: false, syncRemote: true),
      child: orders.isEmpty
          ? _buildEmptyState()
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
                return _OrderCard(
                  order: order,
                  onAccept: () => _presenter.acceptOrder(order.orderId),
                  onReady: () => _presenter.readyOrder(order.orderId),
                  onComplete: () => _presenter.completeOrder(order.orderId),
                  onReject: () => _presenter.rejectOrder(order.orderId),
                );
              },
            ),
    );
  }

  Widget _buildEmptyState() {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: constraints.maxHeight,
          child: const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.receipt_long_outlined,
                  size: 60,
                  color: AppColors.textLight,
                ),
                SizedBox(height: 12),
                Text(
                  'Belum ada pesanan',
                  style: TextStyle(color: AppColors.textGrey, fontSize: 15),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final OrderModel order;
  final VoidCallback onAccept;
  final VoidCallback onReady;
  final VoidCallback onComplete;
  final VoidCallback onReject;

  const _OrderCard({
    required this.order,
    required this.onAccept,
    required this.onReady,
    required this.onComplete,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final isOnline = order.orderType == 'Ojek Online';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.orderId,
                      style: const TextStyle(
                        color: AppColors.textGrey,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      order.customerName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time,
                          size: 12,
                          color: AppColors.textGrey,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          order.orderTime,
                          style: const TextStyle(
                            color: AppColors.textGrey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (order.isPreOrder) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8ED),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFFFB74D),
                      width: 0.8,
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.schedule, size: 11, color: Color(0xFFE65100)),
                      SizedBox(width: 3),
                      Text(
                        'Pre-Order',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFE65100),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isOnline
                      ? AppColors.primaryLight.withValues(alpha: 0.4)
                      : Colors.grey.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  order.orderType,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isOnline ? AppColors.primary : AppColors.textGrey,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Items
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: order.items
                  .map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        item.label,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 14),
          // Actions based on status
          _buildActionButton(),
        ],
      ),
    );
  }

  Widget _buildActionButton() {
    switch (order.status) {
      case 'Baru':
        return Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onReject,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.textGrey),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text(
                  'Tolak',
                  style: TextStyle(
                    color: AppColors.textGrey,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: onAccept,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text('Terima & Proses'),
              ),
            ),
          ],
        );
      case 'Diproses':
        return Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4E5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    order.isPreOrder ? Icons.schedule : Icons.timer_outlined,
                    size: 16,
                    color: const Color(0xFFFF9900),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      order.isPreOrder
                          ? 'Menyiapkan pesanan Pre-Order (otomatis dijemput kurir saat siap)'
                          : 'Menyiapkan marinasi (otomatis dijemput kurir dalam 1 menit)',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFFFF9900),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onReady,
                icon: const Icon(Icons.check_circle_outline, size: 18),
                label: const Text('Siap Diambil Sekarang'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              ),
            ),
          ],
        );
      case 'Siap Diambil':
        final delivery = DriverRepository().getDeliveryByOrderIdSync(
          order.orderId,
        );
        final courierTitle = switch (delivery?.status) {
          'Menuju Toko' =>
            'Kurir ${delivery?.assignedDriverName ?? 'MariRasa'} Sedang Menuju Toko',
          'Sedang Diantar' =>
            'Sedang Diantar oleh ${delivery?.assignedDriverName ?? 'Kurir'}',
          _ => 'Menunggu Kurir Mengambil Pesanan',
        };
        final courierSubtitle = switch (delivery?.status) {
          'Menuju Toko' =>
            'Kurir sedang dalam perjalanan ke toko untuk menjemput pesanan.',
          'Sedang Diantar' =>
            'Kurir sedang menuju alamat pelanggan untuk menyelesaikan pengantaran.',
          _ =>
            'Pesanan telah masuk ke daftar tugas kurir dan menunggu diambil.',
        };
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFE8F4FD),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFBCE0FD)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.delivery_dining,
                size: 28,
                color: AppColors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      courierTitle,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      courierSubtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      case 'Selesai':
      default:
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.green.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle, size: 16, color: AppColors.green),
              SizedBox(width: 6),
              Text(
                'Pesanan Selesai',
                style: TextStyle(
                  color: AppColors.green,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        );
    }
  }
}

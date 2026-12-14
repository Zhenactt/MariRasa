import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:ui_marirasa/models/driver_models.dart';
import 'package:ui_marirasa/presenters/driver/driver_orders_presenter.dart';
import 'package:ui_marirasa/screens/driver/driver_delivery_detail_screen.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/utils/formatters.dart';
import 'package:ui_marirasa/widgets/driver_complete_delivery_dialog.dart';

class DriverOrdersScreen extends StatefulWidget {
  final ValueListenable<int>? activeTabNotifier;

  const DriverOrdersScreen({super.key, this.activeTabNotifier});

  @override
  State<DriverOrdersScreen> createState() => _DriverOrdersScreenState();
}

class _DriverOrdersScreenState extends State<DriverOrdersScreen>
    with SingleTickerProviderStateMixin
    implements DriverOrdersView {
  late TabController _tabController;
  late final DriverOrdersPresenter _presenter;
  List<DeliveryOrderModel> _available = [];
  List<DeliveryOrderModel> _active = [];
  List<DeliveryOrderModel> _completed = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _presenter.onTabChanged(_tabController.index);
      }
    });
    _presenter = DriverOrdersPresenter()..attachView(this);
    _presenter.loadOrders();
    widget.activeTabNotifier?.addListener(_onParentTabChanged);
  }

  void _onParentTabChanged() {
    if (widget.activeTabNotifier?.value == 1) {
      _presenter.loadOrders(
        showLoading: false,
        syncRemote: true,
        forceSync: true,
      );
    }
  }

  @override
  void dispose() {
    widget.activeTabNotifier?.removeListener(_onParentTabChanged);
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
  void showOrders({
    required List<DeliveryOrderModel> available,
    required List<DeliveryOrderModel> active,
    required List<DeliveryOrderModel> completed,
  }) {
    if (mounted) {
      setState(() {
        _available = available;
        _active = active;
        _completed = completed;
      });
    }
  }

  @override
  void showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.primaryDark : AppColors.green,
      ),
    );
  }

  @override
  void openDeliveryDetail(String orderId) {
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DriverDeliveryDetailScreen(orderId: orderId),
      ),
    );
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
            Icons.delivery_dining,
            color: AppColors.primary,
            size: 20,
          ),
        ),
        title: const Text('Daftar Pengantaran'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textGrey,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
          tabs: [
            _buildTab('Tersedia', _available.length),
            _buildTab('Aktif', _active.length),
            _buildTab('Selesai', _completed.length),
          ],
        ),
      ),
      body: _isLoading && _available.isEmpty && _active.isEmpty && _completed.isEmpty
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                _buildDeliveryList(
                  _available,
                  emptyMessage: 'Belum ada order siap diambil',
                ),
                _buildDeliveryList(
                  _active,
                  emptyMessage: 'Tidak ada pengantaran aktif saat ini',
                ),
                _buildDeliveryList(
                  _completed,
                  emptyMessage: 'Belum ada riwayat pengantaran selesai',
                ),
              ],
            ),
    );
  }

  Tab _buildTab(String label, int count) {
    return Tab(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(label, overflow: TextOverflow.ellipsis),
          ),
          if (count > 0) ...[
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDeliveryList(
    List<DeliveryOrderModel> list, {
    required String emptyMessage,
  }) {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _presenter.loadOrders(
        showLoading: false,
        syncRemote: true,
        forceSync: true,
      ),
      child: list.isEmpty
          ? LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: constraints.maxHeight,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.local_shipping_outlined,
                          size: 60,
                          color: AppColors.textLight,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          emptyMessage,
                          style: const TextStyle(
                            color: AppColors.textGrey,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: list.length,
              itemBuilder: (context, index) {
                final delivery = list[index];
                return _DriverOrderCard(
                  delivery: delivery,
                  onTap: () => openDeliveryDetail(delivery.orderId),
                  onAccept: () => _presenter.acceptOrder(delivery.orderId),
                  onPickedUp: () => _presenter.markPickedUp(delivery.orderId),
                  onComplete: () => showCompleteDeliveryDialog(
                    context,
                    delivery,
                    (note) => _presenter.completeDelivery(
                      delivery.orderId,
                      note: note,
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _DriverOrderCard extends StatelessWidget {
  final DeliveryOrderModel delivery;
  final VoidCallback onTap;
  final VoidCallback onAccept;
  final VoidCallback onPickedUp;
  final VoidCallback onComplete;

  const _DriverOrderCard({
    required this.delivery,
    required this.onTap,
    required this.onAccept,
    required this.onPickedUp,
    required this.onComplete,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (delivery.status) {
      'Selesai' => AppColors.green,
      'Sedang Diantar' => AppColors.blue,
      'Menuju Toko' => AppColors.orange,
      _ => AppColors.primary,
    };

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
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
            Row(
              children: [
                Expanded(
                  child: Text(
                    delivery.orderId,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    delivery.status,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.storefront,
                  size: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${delivery.storeName} • ${delivery.storeAddress}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.location_on, size: 16, color: AppColors.green),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${delivery.customerName} • ${delivery.customerAddress}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textGrey,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      delivery.itemsSummary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Ongkir +Rp ${formatPrice(delivery.deliveryFee)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: AppColors.green,
                        ),
                      ),
                      Text(
                        delivery.isCod
                            ? 'COD Rp ${formatPrice(delivery.orderTotal)}'
                            : delivery.paymentMethod,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: delivery.isCod
                              ? AppColors.orange
                              : AppColors.textGrey,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _buildCardAction(),
          ],
        ),
      ),
    );
  }

  Widget _buildCardAction() {
    switch (delivery.status) {
      case 'Menunggu Kurir':
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: onAccept,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 42),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(21),
              ),
            ),
            child: const Text('Ambil Pengantaran'),
          ),
        );
      case 'Menuju Toko':
        return Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onTap,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(21),
                  ),
                ),
                child: const Text(
                  'Detail',
                  style: TextStyle(color: AppColors.primary),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: onPickedUp,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(21),
                  ),
                ),
                child: const Text('Sudah Diambil'),
              ),
            ),
          ],
        );
      case 'Sedang Diantar':
        return Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onTap,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(21),
                  ),
                ),
                child: const Text(
                  'Detail',
                  style: TextStyle(color: AppColors.primary),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: onComplete,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.green,
                  minimumSize: const Size(0, 42),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(21),
                  ),
                ),
                child: const Text('Selesaikan'),
              ),
            ),
          ],
        );
      case 'Selesai':
      default:
        return Row(
          children: [
            const Icon(Icons.check_circle, color: AppColors.green, size: 16),
            const SizedBox(width: 6),
            Text(
              delivery.deliveryNote.isNotEmpty
                  ? delivery.deliveryNote
                  : 'Pengantaran selesai',
              style: const TextStyle(
                color: AppColors.green,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        );
    }
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/presenters/customer/customer_orders_presenter.dart';
import 'package:ui_marirasa/screens/customer/customer_chat_room_screen.dart';
import 'package:ui_marirasa/screens/customer/delivery_checkout_screen.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/utils/formatters.dart';
import 'package:ui_marirasa/widgets/app_image.dart';

class CustomerOrdersScreen extends StatefulWidget {
  final ValueListenable<int>? activeTabNotifier;

  const CustomerOrdersScreen({super.key, this.activeTabNotifier});

  @override
  State<CustomerOrdersScreen> createState() => _CustomerOrdersScreenState();
}

class _CustomerOrdersScreenState extends State<CustomerOrdersScreen>
    with SingleTickerProviderStateMixin
    implements CustomerOrdersView {
  late TabController _tabController;
  late final CustomerOrdersPresenter _presenter;
  List<CustomerOrderModel> _activeOrders = [];
  List<CustomerOrderModel> _historyOrders = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _presenter = CustomerOrdersPresenter()..attachView(this);
    _presenter.loadOrders();
    widget.activeTabNotifier?.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (widget.activeTabNotifier?.value == 1) {
      _presenter.loadOrders(showLoading: false, syncRemote: true);
    }
  }

  @override
  void dispose() {
    widget.activeTabNotifier?.removeListener(_onTabChanged);
    _presenter.detachView();
    _tabController.dispose();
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
  void showActiveOrders(List<CustomerOrderModel> orders) {
    if (mounted) setState(() => _activeOrders = orders);
  }

  @override
  void showHistoryOrders(List<CustomerOrderModel> orders) {
    if (mounted) setState(() => _historyOrders = orders);
  }

  @override
  void onOrderCompletedSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppColors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
    // Switch to history tab
    _tabController.animateTo(1);
  }

  @override
  void onReorderSuccess(CustomerOrderModel order, StoreModel store) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Menu dari ${order.storeName} telah disiapkan di keranjang!',
        ),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DeliveryCheckoutScreen(store: store)),
    );
  }

  @override
  void onReviewSubmitted(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: const Icon(Icons.location_on_outlined, color: Colors.white),
        title: const Text(
          'MariRasa',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(
              Icons.notifications_none,
              color: Colors.white,
              size: 24,
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // White tab area
          Container(
            color: AppColors.white,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pesanan',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 12),
                TabBar(
                  controller: _tabController,
                  indicatorColor: AppColors.primary,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.textGrey,
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                  tabs: [
                    Tab(text: 'Dalam Proses (${_activeOrders.length})'),
                    Tab(text: 'Riwayat (${_historyOrders.length})'),
                  ],
                ),
              ],
            ),
          ),

          // Tab content
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildOrdersList(_activeOrders, isHistory: false),
                      _buildOrdersList(_historyOrders, isHistory: true),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersList(
    List<CustomerOrderModel> orders, {
    required bool isHistory,
  }) {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () =>
          _presenter.loadOrders(showLoading: false, syncRemote: true),
      child: orders.isEmpty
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
                          Icons.receipt_long_outlined,
                          size: 64,
                          color: AppColors.textLight,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          isHistory
                              ? 'Belum ada riwayat pesanan'
                              : 'Tidak ada pesanan aktif',
                          style: const TextStyle(
                            color: AppColors.textGrey,
                            fontSize: 15,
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
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
                final isDone = order.status.toLowerCase().contains('selesai');
                final isCancelled =
                    order.status.toLowerCase().contains('dibatalkan');
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _buildCustomerOrderCard(
                    order: order,
                    isDone: isDone,
                    isCancelled: isCancelled,
                  ),
                );
              },
            ),
    );
  }

  Widget _buildCustomerOrderCard({
    required CustomerOrderModel order,
    required bool isDone,
    bool isCancelled = false,
  }) {
    return Container(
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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Store Header
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.restaurant,
                  color: AppColors.textGrey,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.storeName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppColors.textDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${order.orderTime} • Pengantaran',
                      style: const TextStyle(
                        color: AppColors.textGrey,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              if (order.isPreOrder) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8ED),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: const Color(0xFFFFB74D),
                      width: 0.8,
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.schedule, size: 10, color: Color(0xFFE65100)),
                      SizedBox(width: 3),
                      Text(
                        'PRE-ORDER',
                        style: TextStyle(
                          color: Color(0xFFE65100),
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isCancelled
                      ? const Color(0xFFFFEBEB)
                      : isDone
                      ? const Color(0xFFE8F8E8)
                      : const Color(0xFFFFF4E5),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  order.status.toUpperCase(),
                  style: TextStyle(
                    color: isCancelled
                        ? Colors.red
                        : isDone
                        ? AppColors.green
                        : const Color(0xFFFF9900),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: 12),

          // Items summary
          Text(
            order.items,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textDark,
              height: 1.4,
            ),
          ),
          if (!isDone && !isCancelled) ...[
            const SizedBox(height: 4),
            Text(
              order.isPreOrder
                  ? '⏳ Pre-Order: estimasi ${order.estimatedMinutes} menit (sesuai jadwal PO)'
                  : '🛵 Estimasi tiba: ~${order.estimatedMinutes} menit (persiapan + pengantaran)',
              style: const TextStyle(
                color: Color(0xFFFF9900),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 10),

          // Footer: Total & Action
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total Pembayaran',
                    style: TextStyle(color: AppColors.textGrey, fontSize: 11),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Rp ${formatPrice(order.totalPrice)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              if (isDone && !isCancelled) ...[
                if (_presenter.hasReviewedOrder(order.orderId))
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8ED),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'Sudah Diulas ★',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFE65100),
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: OutlinedButton(
                      onPressed: () => _showReviewDialog(order),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.primary),
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: const Text(
                        'Beri Ulasan',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
              ],
              ElevatedButton.icon(
                onPressed: () {
                  if (isDone || isCancelled) {
                    _presenter.reorder(order);
                  } else {
                    _showTrackingSheet(order);
                  }
                },
                icon: Icon(
                  (isDone || isCancelled)
                      ? Icons.refresh_rounded
                      : Icons.delivery_dining,
                  size: 16,
                ),
                label: Text(
                  (isDone || isCancelled) ? 'Pesan Lagi' : 'Lacak',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size(100, 36),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showReviewDialog(CustomerOrderModel order) {
    var selectedRating = 5;
    final commentCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              'Ulas ${order.storeName}',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (idx) {
                    final star = idx + 1;
                    return IconButton(
                      onPressed: () =>
                          setDialogState(() => selectedRating = star),
                      icon: Icon(
                        star <= selectedRating ? Icons.star : Icons.star_border,
                        color: const Color(0xFFFFB800),
                        size: 30,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: commentCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Tulis pengalaman Anda tentang lauk marinasi...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  'Batal',
                  style: TextStyle(color: AppColors.textGrey),
                ),
              ),
              ElevatedButton(
                onPressed: () async {
                  final comment = commentCtrl.text;
                  Navigator.pop(ctx);
                  await _presenter.submitReview(
                    order: order,
                    rating: selectedRating,
                    comment: comment,
                  );
                },
                style: ElevatedButton.styleFrom(minimumSize: const Size(0, 40)),
                child: const Text('Kirim Ulasan'),
              ),
            ],
          );
        },
      ),
    ).whenComplete(commentCtrl.dispose);
  }

  void _showTrackingSheet(CustomerOrderModel initialOrder) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StreamBuilder<int>(
          stream: _presenter.ordersChanged,
          builder: (context, snapshot) {
            final order =
                _presenter.findOrder(initialOrder.orderId) ?? initialOrder;
            final delivery = DriverRepository().getDeliveryByOrderIdSync(
              order.orderId,
            );
            final courierName =
                order.assignedDriverName ??
                delivery?.assignedDriverName ??
                'Mencari Kurir MariRasa...';
            final courierVehicle =
                order.assignedVehicleInfo ??
                delivery?.assignedVehicleInfo ??
                'Menunggu kurir di sekitar toko';

            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.of(sheetContext).padding.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Drag handle
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.divider,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Sheet Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'Pelacakan Pesanan',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                if (order.isPreOrder) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFF8ED),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: const Color(0xFFFFB74D),
                                        width: 0.8,
                                      ),
                                    ),
                                    child: const Text(
                                      'Pre-Order',
                                      style: TextStyle(
                                        color: Color(0xFFE65100),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'ID: #${order.orderId}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textGrey,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.close,
                            color: AppColors.textGrey,
                          ),
                          onPressed: () => Navigator.pop(sheetContext),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Courier Card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9F9FB),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: const AppImage(
                              pathOrUrl: 'assets/images/ahmad_kurir.png',
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  courierName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  courierVehicle,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textGrey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: order.status == 'SELESAI'
                                  ? const Color(0xFFE8F8E8)
                                  : (order.status == 'Sedang Diantar' ||
                                          order.status == 'Kurir Menuju Toko'
                                      ? const Color(0xFFFFF4E5)
                                      : const Color(0xFFF0F0F0)),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              order.status == 'SELESAI'
                                  ? 'Selesai'
                                  : (order.status == 'Sedang Diantar'
                                        ? 'Mengantar'
                                        : (order.status == 'Kurir Menuju Toko'
                                              ? 'Menuju Toko'
                                              : (order.status == 'Menunggu Kurir'
                                                    ? 'Cari Kurir'
                                                    : (order.status ==
                                                              'Diproses'
                                                          ? 'Disiapkan'
                                                          : 'Ditugaskan')))),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: order.status == 'SELESAI'
                                    ? AppColors.green
                                    : (order.status == 'Sedang Diantar' ||
                                            order.status == 'Kurir Menuju Toko'
                                        ? const Color(0xFFFF9900)
                                        : AppColors.textGrey),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Tracking Timeline
                    const Text(
                      'Status Pengantaran',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildTimelineStep(
                      title: 'Pesanan Diterima',
                      subtitle:
                          'Mitra telah menerima dan mengonfirmasi pesanan',
                      isCompleted: [
                        'Diproses',
                        'Menunggu Kurir',
                        'Kurir Menuju Toko',
                        'Sedang Diantar',
                        'SELESAI',
                      ].contains(order.status),
                      isCurrent: order.status == 'Baru',
                    ),
                    _buildTimelineStep(
                      title: 'Makanan Disiapkan',
                      subtitle: order.status == 'Kurir Menuju Toko'
                          ? 'Kurir sedang menuju toko untuk menjemput pesanan'
                          : 'Mitra sedang meracik bumbu marinasi segar',
                      isCompleted: [
                        'Sedang Diantar',
                        'SELESAI',
                      ].contains(order.status),
                      isCurrent: [
                        'Diproses',
                        'Menunggu Kurir',
                        'Kurir Menuju Toko',
                      ].contains(order.status),
                    ),
                    _buildTimelineStep(
                      title: 'Sedang Diantar oleh Kurir',
                      subtitle: 'Kurir sedang dalam perjalanan menuju alamatmu',
                      isCompleted: order.status == 'SELESAI',
                      isCurrent: order.status == 'Sedang Diantar',
                    ),
                    _buildTimelineStep(
                      title: 'Pesanan Selesai',
                      subtitle:
                          'Kurir telah mengantarkan pesanan sampai di tujuan',
                      isCompleted: order.status == 'SELESAI',
                      isCurrent: false,
                      isLast: true,
                    ),
                    const SizedBox(height: 20),

                    // Order items breakdown
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.storefront,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                order.storeName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (order.orderItems.isNotEmpty)
                            ...order.orderItems.map(
                              (item) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${item.quantity}x ${item.product.name}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textDark,
                                            ),
                                          ),
                                          if (item.notes.isNotEmpty)
                                            Text(
                                              'Catatan: ${item.notes}',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontStyle: FontStyle.italic,
                                                color: AppColors.textGrey,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      'Rp ${formatPrice(item.totalPrice)}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                order.items,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                          const Divider(height: 12, color: AppColors.divider),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total Pembayaran',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: AppColors.textDark,
                                ),
                              ),
                              Text(
                                'Rp ${formatPrice(order.totalPrice)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Information status banner (Kurir yang menyelesaikan otomatis)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: order.status == 'SELESAI'
                            ? const Color(0xFFE8F8E8)
                            : (order.status == 'Sedang Diantar' ||
                                    order.status == 'Kurir Menuju Toko'
                                ? const Color(0xFFE8F4FD)
                                : (order.status == 'Diproses' ||
                                        order.status == 'Menunggu Kurir'
                                    ? const Color(0xFFFFF4E5)
                                    : const Color(0xFFF5F5F5))),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            order.status == 'SELESAI'
                                ? Icons.check_circle_rounded
                                : (order.status == 'Sedang Diantar' ||
                                        order.status == 'Kurir Menuju Toko'
                                    ? Icons.delivery_dining
                                    : (order.status == 'Diproses' ||
                                            order.status == 'Menunggu Kurir'
                                        ? Icons.soup_kitchen_outlined
                                        : Icons.hourglass_top_rounded)),
                            color: order.status == 'SELESAI'
                                ? AppColors.green
                                : (order.status == 'Sedang Diantar' ||
                                        order.status == 'Kurir Menuju Toko'
                                    ? AppColors.primary
                                    : (order.status == 'Diproses' ||
                                            order.status == 'Menunggu Kurir'
                                        ? const Color(0xFFFF9900)
                                        : AppColors.textGrey)),
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  order.status == 'SELESAI'
                                      ? 'Pesanan Berhasil Diantar Kurir'
                                      : (order.status == 'Sedang Diantar'
                                            ? 'Kurir Sedang Mengantar'
                                            : (order.status ==
                                                      'Kurir Menuju Toko'
                                                  ? 'Kurir Menuju Toko'
                                                  : (order.status ==
                                                            'Menunggu Kurir'
                                                        ? 'Mencari Kurir Terdekat'
                                                        : (order.status ==
                                                                  'Diproses'
                                                              ? 'Mitra Sedang Menyiapkan Marinasi'
                                                              : 'Menunggu Konfirmasi Mitra')))),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  order.status == 'SELESAI'
                                      ? 'Kurir telah menyelesaikan pengantaran. Selamat menikmati hidangan marinasi MariRasa!'
                                      : (order.status == 'Sedang Diantar'
                                            ? 'Kurir sedang dalam perjalanan menuju alamat tujuanmu.'
                                            : (order.status ==
                                                      'Kurir Menuju Toko'
                                                  ? '$courierName sedang menuju toko untuk menjemput pesananmu.'
                                                  : (order.status ==
                                                            'Menunggu Kurir'
                                                        ? 'Pesanan sudah siap dan sedang menunggu kurir mengambil order.'
                                                        : (order.status ==
                                                                  'Diproses'
                                                              ? 'Mitra menyiapkan marinasi sebelum dijemput kurir.'
                                                              : 'Pesanan menunggu untuk diterima dan diproses oleh mitra.')))),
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
                    ),
                    const SizedBox(height: 16),

                    // Actions: Chat Kurir (if assigned) + Tutup
                    Row(
                      children: [
                        if (order.status == 'Kurir Menuju Toko' ||
                            order.status == 'Sedang Diantar') ...[
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _openChatCourierDialog(
                                orderId: order.orderId,
                                courierName: courierName,
                                driverId: delivery?.assignedDriverId,
                              ),
                              icon: const Icon(
                                Icons.chat_bubble_outline,
                                size: 16,
                                color: Colors.white,
                              ),
                              label: const Text(
                                'Chat Kurir',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                minimumSize: const Size(0, 46),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(sheetContext),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.divider),
                              minimumSize: const Size(0, 46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            child: const Text(
                              'Tutup',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openChatCourierDialog({
    required String orderId,
    required String courierName,
    String? driverId,
  }) {
    final normalizedName = courierName.startsWith('Mencari Kurir')
        ? 'Kurir MariRasa'
        : courierName;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerChatRoomScreen(
          contactName: normalizedName,
          orderId: orderId,
          driverId: driverId,
          isCourier: true,
        ),
      ),
    );
  }

  Widget _buildTimelineStep({
    required String title,
    required String subtitle,
    required bool isCompleted,
    required bool isCurrent,
    bool isLast = false,
  }) {
    Color iconColor;
    Color circleBg;
    IconData icon;

    if (isCompleted) {
      iconColor = Colors.white;
      circleBg = AppColors.green;
      icon = Icons.check;
    } else if (isCurrent) {
      iconColor = Colors.white;
      circleBg = const Color(0xFFFF9900);
      icon = Icons.delivery_dining;
    } else {
      iconColor = AppColors.textLight;
      circleBg = const Color(0xFFF0F0F0);
      icon = Icons.circle;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: circleBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 14, color: iconColor),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 36,
                color: isCompleted ? AppColors.green : AppColors.divider,
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                  color: isCurrent
                      ? AppColors.textDark
                      : (isCompleted ? AppColors.textDark : AppColors.textGrey),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11,
                  color: isCurrent
                      ? const Color(0xFFFF9900)
                      : AppColors.textGrey,
                  fontWeight: isCurrent ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              if (!isLast) const SizedBox(height: 16),
            ],
          ),
        ),
      ],
    );
  }
}

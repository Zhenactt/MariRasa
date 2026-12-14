import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/models/models.dart';
import 'package:ui_marirasa/presenters/seller/dashboard_presenter.dart';
import 'package:ui_marirasa/utils/formatters.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onNavigateToOrders;
  final ValueListenable<int>? activeTabNotifier;

  const HomeScreen({
    super.key,
    required this.onNavigateToOrders,
    this.activeTabNotifier,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> implements DashboardView {
  late final DashboardPresenter _presenter;
  SellerDashboardSummary? _summary;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _presenter = DashboardPresenter()..attachView(this);
    _presenter.loadDashboard();
    widget.activeTabNotifier?.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (widget.activeTabNotifier?.value == 0) {
      _presenter.loadDashboard(showLoading: false, syncRemote: true);
    }
  }

  @override
  void dispose() {
    widget.activeTabNotifier?.removeListener(_onTabChanged);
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
  void showDashboardData(SellerDashboardSummary summary) {
    if (mounted) {
      setState(() {
        _summary = summary;
      });
    }
  }

  @override
  void showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.primary),
    );
  }

  @override
  void navigateToOrders() => widget.onNavigateToOrders();

  @override
  Widget build(BuildContext context) {
    final recentOrders = _summary?.recentOrders ?? const <OrderModel>[];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _isLoading && _summary == null
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () =>
                    _presenter.loadDashboard(showLoading: false, syncRemote: true),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                  // App bar
                  SliverToBoxAdapter(child: _buildAppBar()),
                  // Content
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Greeting
                          Text(
                            'Halo, ${_summary?.storeName ?? "Tumbas Segar"}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          Text(
                            _summary?.dateText ?? 'Kamis, 04 Juni 2026',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textGrey,
                            ),
                          ),
                          const SizedBox(height: 20),
                          // Revenue card
                          _buildRevenueCard(_summary?.todayRevenue ?? 0),
                          const SizedBox(height: 16),
                          // Stats row
                          Row(
                            children: [
                              Expanded(
                                child: _buildStatCard(
                                  'Total Pesanan',
                                  '${_summary?.totalOrders ?? 0}',
                                  Icons.receipt_long_outlined,
                                  AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildStatCard(
                                  'Menunggu',
                                  '${_summary?.pendingOrders ?? 0}',
                                  Icons.pending_outlined,
                                  AppColors.orange,
                                  hasBadge: true,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          // Recent orders
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Pesanan Terbaru',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textDark,
                                ),
                              ),
                              TextButton(
                                onPressed: _presenter.openOrders,
                                child: const Text(
                                  'Lihat Semua',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          // Order cards
                          if (recentOrders.isEmpty)
                            _buildEmptyRecentOrders()
                          else
                            ...recentOrders.map(
                              (order) => _buildOrderCard(context, order),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
                ),
              ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.storefront_outlined,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'MariRasa Seller',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const Spacer(),
          Stack(
            children: [
              const Icon(
                Icons.notifications_outlined,
                color: AppColors.textDark,
                size: 26,
              ),
              Positioned(
                top: 0,
                right: 0,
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
      ),
    );
  }

  Widget _buildRevenueCard(double revenue) {
    final formatted = revenue.toInt().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < formatted.length; i++) {
      if (i > 0 && (formatted.length - i) % 3 == 0) buffer.write('.');
      buffer.write(formatted[i]);
    }
    final priceStr = buffer.toString();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pendapatan Hari Ini',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Text(
            'Rp $priceStr',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.trending_up, color: Colors.white, size: 14),
                SizedBox(width: 4),
                Text(
                  '+15% dari kemarin',
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color iconColor, {
    bool hasBadge = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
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
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(icon, color: iconColor, size: 28),
              if (hasBadge)
                Positioned(
                  top: -3,
                  right: -3,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: AppColors.orange,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(color: AppColors.textGrey, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(BuildContext context, OrderModel order) {
    final isWaiting =
        order.status == 'Baru' || order.status == 'Menunggu Konfirmasi';
    final statusColor = switch (order.status) {
      'Baru' || 'Menunggu Konfirmasi' => AppColors.orange,
      'Selesai' => AppColors.green,
      'Ditolak' => AppColors.primaryDark,
      _ => AppColors.blue,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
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
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  order.status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                order.orderTime,
                style: const TextStyle(color: AppColors.textGrey, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            order.orderId,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            order.items.map((e) => e.label).join(' , '),
            style: const TextStyle(color: AppColors.textGrey, fontSize: 13),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'Rp ${formatPrice(order.totalPrice)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: AppColors.textDark,
                ),
              ),
              const Spacer(),
              if (isWaiting)
                ElevatedButton(
                  onPressed: () => _presenter.acceptRecentOrder(order.orderId),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: const Text('Terima', style: TextStyle(fontSize: 13)),
                )
              else
                OutlinedButton(
                  onPressed: _presenter.openOrders,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    side: const BorderSide(color: AppColors.textGrey),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: const Text(
                    'Detail',
                    style: TextStyle(color: AppColors.textGrey, fontSize: 13),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyRecentOrders() => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Column(
      children: [
        Icon(Icons.receipt_long_outlined, color: AppColors.textGrey, size: 32),
        SizedBox(height: 8),
        Text(
          'Belum ada pesanan terbaru',
          style: TextStyle(
            color: AppColors.textGrey,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

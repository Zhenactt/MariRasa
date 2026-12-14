import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:ui_marirasa/models/driver_models.dart';
import 'package:ui_marirasa/presenters/driver/driver_home_presenter.dart';
import 'package:ui_marirasa/screens/driver/driver_chat_room_screen.dart';
import 'package:ui_marirasa/screens/driver/driver_delivery_detail_screen.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/utils/formatters.dart';

class DriverHomeScreen extends StatefulWidget {
  final VoidCallback onNavigateToOrders;
  final ValueListenable<int>? activeTabNotifier;

  const DriverHomeScreen({
    super.key,
    required this.onNavigateToOrders,
    this.activeTabNotifier,
  });

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen>
    implements DriverHomeView {
  late final DriverHomePresenter _presenter;
  DriverDashboardSummary? _summary;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _presenter = DriverHomePresenter()..attachView(this);
    _presenter.loadDashboard();
    widget.activeTabNotifier?.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (widget.activeTabNotifier?.value == 0) {
      _presenter.loadDashboard(
        showLoading: false,
        syncRemote: true,
        forceSync: true,
      );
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
  void showDashboardData(DriverDashboardSummary summary) {
    if (mounted) setState(() => _summary = summary);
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
  void navigateToOrders() => widget.onNavigateToOrders();

  @override
  Widget build(BuildContext context) {
    final profile = _summary?.profile;
    final activeDelivery = _summary?.activeDelivery;
    final available = _summary?.availableDeliveries ?? const <DeliveryOrderModel>[];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _isLoading && _summary == null
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () => _presenter.loadDashboard(
                  showLoading: false,
                  syncRemote: true,
                  forceSync: true,
                ),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _buildAppBar(profile?.isOnline ?? true),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Halo, ${profile?.name ?? "Kurir MariRasa"}',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                            Text(
                              _summary?.dateText ?? '',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textGrey,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Online / Offline status card
                            _buildStatusCard(profile),
                            const SizedBox(height: 16),

                            // Today's earnings card
                            _buildEarningsCard(
                              _summary?.todayEarnings ?? 0,
                              _summary?.todayTrips ?? 0,
                              _summary?.targetTrips ?? 10,
                            ),
                            const SizedBox(height: 16),

                            // Stats row
                            Row(
                              children: [
                                Expanded(
                                  child: _buildStatCard(
                                    'Order Tersedia',
                                    '${_summary?.availableCount ?? 0}',
                                    Icons.local_shipping_outlined,
                                    AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _buildStatCard(
                                    'Aktif',
                                    '${_summary?.activeCount ?? 0}',
                                    Icons.route_outlined,
                                    AppColors.orange,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _buildStatCard(
                                    'Rating',
                                    '${(profile?.rating ?? 4.9).toStringAsFixed(1)} ★',
                                    Icons.star_outline_rounded,
                                    AppColors.green,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 22),

                            // Active delivery banner
                            if (activeDelivery != null) ...[
                              const Text(
                                'Pengantaran Aktif',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _buildActiveDeliveryCard(activeDelivery),
                              const SizedBox(height: 22),
                            ],

                            // Available orders section
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Order Siap Diambil',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                TextButton(
                                  onPressed: _presenter.openOrdersTab,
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
                            const SizedBox(height: 6),
                            if (available.isEmpty)
                              _buildEmptyAvailableCard()
                            else
                              ...available.map(_buildAvailableOrderCard),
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

  Widget _buildAppBar(bool isOnline) {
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
              Icons.delivery_dining,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'MariRasa Kurir',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: isOnline
                  ? AppColors.green.withValues(alpha: 0.14)
                  : AppColors.divider,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: isOnline ? AppColors.green : AppColors.textGrey,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  isOnline ? 'Online' : 'Offline',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isOnline ? AppColors.green : AppColors.textGrey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(DriverProfileData? profile) {
    final isOnline = profile?.isOnline ?? true;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isOnline
              ? AppColors.green.withValues(alpha: 0.35)
              : AppColors.divider,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isOnline
                  ? AppColors.green.withValues(alpha: 0.14)
                  : AppColors.background,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isOnline ? Icons.wifi_tethering : Icons.portable_wifi_off,
              color: isOnline ? AppColors.green : AppColors.textGrey,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isOnline ? 'Siap Menerima Order' : 'Sedang Offline',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isOnline
                      ? '${profile?.vehicleName ?? "Motor"} • ${profile?.plateNumber ?? ""}'
                      : 'Aktifkan status untuk mengambil pengantaran baru',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textGrey,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: isOnline,
            activeTrackColor: AppColors.green.withValues(alpha: 0.4),
            activeThumbColor: AppColors.green,
            onChanged: _presenter.toggleOnline,
          ),
        ],
      ),
    );
  }

  Widget _buildEarningsCard(double earnings, int trips, int target) {
    final progress = target == 0 ? 0.0 : (trips / target).clamp(0.0, 1.0);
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
          const SizedBox(height: 6),
          Text(
            'Rp ${formatPrice(earnings)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Target Harian: $trips/$target Pengantaran',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${(progress * 100).round()}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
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
    Color iconColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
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
          Icon(icon, color: iconColor, size: 24),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.textGrey, fontSize: 11),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveDeliveryCard(DeliveryOrderModel delivery) {
    final isHeadingToStore = delivery.status == 'Menuju Toko';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.3),
          width: 1.2,
        ),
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
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isHeadingToStore
                      ? const Color(0xFFFFF4E5)
                      : const Color(0xFFE8F4FD),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  delivery.status,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isHeadingToStore
                        ? const Color(0xFFFF9900)
                        : AppColors.blue,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                delivery.orderId,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textGrey,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildRouteRow(
            Icons.storefront,
            AppColors.primary,
            delivery.storeName,
            delivery.storeAddress,
          ),
          const SizedBox(height: 8),
          _buildRouteRow(
            Icons.location_on,
            AppColors.green,
            delivery.customerName,
            delivery.customerAddress,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => openDeliveryDetail(delivery.orderId),
                  icon: const Icon(Icons.navigation_outlined, size: 18),
                  label: const Text('Lanjutkan Pengantaran'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          DriverChatRoomScreen(orderId: delivery.orderId),
                    ),
                  );
                },
                icon: const Icon(Icons.chat_bubble_outline, size: 16),
                label: const Text('Chat'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAvailableOrderCard(DeliveryOrderModel delivery) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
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
              Text(
                delivery.orderId,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: delivery.isCod
                      ? const Color(0xFFFFF4E5)
                      : AppColors.green.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  delivery.isCod ? 'Tunai / COD' : 'Lunas (${delivery.paymentMethod})',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: delivery.isCod
                        ? const Color(0xFFE65100)
                        : AppColors.green,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '+Rp ${formatPrice(delivery.deliveryFee)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: AppColors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _buildRouteRow(
            Icons.storefront,
            AppColors.primary,
            delivery.storeName,
            delivery.storeAddress,
          ),
          const SizedBox(height: 6),
          _buildRouteRow(
            Icons.location_on,
            AppColors.green,
            delivery.customerName,
            delivery.customerAddress,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.route, size: 14, color: AppColors.textGrey),
              const SizedBox(width: 4),
              Text(
                '${delivery.distanceKm.toStringAsFixed(1)} km • ~${delivery.estimatedMinutes} mnt',
                style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () => _presenter.acceptOrder(delivery.orderId),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(110, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: const Text(
                  'Ambil Order',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRouteRow(
    IconData icon,
    Color color,
    String title,
    String subtitle,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: AppColors.textGrey),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyAvailableCard() => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
    ),
    child: const Column(
      children: [
        Icon(Icons.inbox_outlined, color: AppColors.textLight, size: 36),
        SizedBox(height: 8),
        Text(
          'Belum ada order siap diambil saat ini',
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

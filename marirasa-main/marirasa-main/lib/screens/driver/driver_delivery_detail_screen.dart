import 'package:flutter/material.dart';
import 'package:ui_marirasa/models/driver_models.dart';
import 'package:ui_marirasa/presenters/driver/driver_delivery_detail_presenter.dart';
import 'package:ui_marirasa/screens/driver/driver_chat_room_screen.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/utils/auto_refresh_controller.dart';
import 'package:ui_marirasa/utils/formatters.dart';
import 'package:ui_marirasa/widgets/driver_complete_delivery_dialog.dart';

class DriverDeliveryDetailScreen extends StatefulWidget {
  final String orderId;

  const DriverDeliveryDetailScreen({super.key, required this.orderId});

  @override
  State<DriverDeliveryDetailScreen> createState() =>
      _DriverDeliveryDetailScreenState();
}

class _DriverDeliveryDetailScreenState
    extends State<DriverDeliveryDetailScreen>
    implements DriverDeliveryDetailView {
  late final DriverDeliveryDetailPresenter _presenter;
  late final AutoRefreshController _autoRefresh;
  DeliveryOrderModel? _delivery;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _presenter = DriverDeliveryDetailPresenter(orderId: widget.orderId)
      ..attachView(this);
    _autoRefresh = AutoRefreshController(
      interval: const Duration(seconds: 10),
      onRefresh: () =>
          _presenter.loadDetail(showLoading: false, syncRemote: true),
    )..start();
    _presenter.loadDetail();
  }

  @override
  void dispose() {
    _autoRefresh.dispose();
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
  void showDelivery(DeliveryOrderModel? delivery) {
    if (mounted) setState(() => _delivery = delivery);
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

  void _openChatRoom() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DriverChatRoomScreen(orderId: widget.orderId),
      ),
    );
  }

  void _confirmCompleteDelivery(DeliveryOrderModel delivery) {
    showCompleteDeliveryDialog(
      context,
      delivery,
      (note) => _presenter.completeDelivery(note: note),
    );
  }

  void _confirmReleaseOrder() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Batalkan Pengambilan?',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        content: const Text(
          'Order akan dikembalikan ke daftar Tersedia agar dapat diambil kurir lain.',
          style: TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Kembali',
              style: TextStyle(color: AppColors.textGrey),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _presenter.releaseOrder();
            },
            style: ElevatedButton.styleFrom(minimumSize: const Size(0, 40)),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final delivery = _delivery;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(delivery?.orderId ?? 'Detail Pengantaran'),
        actions: [
          if (delivery != null && delivery.status != 'Selesai')
            IconButton(
              icon: const Icon(
                Icons.chat_bubble_outline,
                color: AppColors.primary,
              ),
              tooltip: 'Chat Pelanggan',
              onPressed: _openChatRoom,
            ),
        ],
      ),
      body: _isLoading && delivery == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : delivery == null
          ? const Center(
              child: Text(
                'Data pengantaran tidak ditemukan',
                style: TextStyle(color: AppColors.textGrey),
              ),
            )
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () =>
                  _presenter.loadDetail(showLoading: false, syncRemote: true),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildProgressCard(delivery),
                    const SizedBox(height: 16),
                    _buildRouteCard(delivery),
                    const SizedBox(height: 16),
                    _buildItemsCard(delivery),
                    const SizedBox(height: 16),
                    _buildPaymentCard(delivery),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: delivery == null || delivery.status == 'Selesai'
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: _buildBottomCta(delivery),
              ),
            ),
    );
  }

  Widget _buildProgressCard(DeliveryOrderModel delivery) {
    final step = switch (delivery.status) {
      'Menuju Toko' => 1,
      'Sedang Diantar' => 2,
      'Selesai' => 3,
      _ => 0,
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Status Pengantaran',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const Spacer(),
              Text(
                delivery.status,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _buildStepNode('1. Menuju Toko', step >= 1),
              _buildStepConnector(step >= 2),
              _buildStepNode('2. Diantar', step >= 2),
              _buildStepConnector(step >= 3),
              _buildStepNode('3. Selesai', step >= 3),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStepNode(String label, bool active) {
    return Expanded(
      child: Column(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: active ? AppColors.green : AppColors.divider,
            child: Icon(
              active ? Icons.check : Icons.circle,
              size: 14,
              color: active ? Colors.white : AppColors.textGrey,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? AppColors.textDark : AppColors.textGrey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepConnector(bool active) {
    return Container(
      width: 20,
      height: 2,
      margin: const EdgeInsets.only(bottom: 18),
      color: active ? AppColors.green : AppColors.divider,
    );
  }

  Widget _buildRouteCard(DeliveryOrderModel delivery) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Rute Pengantaran',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${delivery.distanceKm.toStringAsFixed(1)} km • ~${delivery.estimatedMinutes} mnt',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildAddressBlock(
            icon: Icons.storefront,
            color: AppColors.primary,
            tag: 'Titik Jemput (Mitra Toko)',
            name: delivery.storeName,
            address: delivery.storeAddress,
          ),
          const Padding(
            padding: EdgeInsets.only(left: 11, top: 4, bottom: 4),
            child: SizedBox(
              height: 18,
              child: VerticalDivider(color: AppColors.divider, thickness: 2),
            ),
          ),
          _buildAddressBlock(
            icon: Icons.location_on,
            color: AppColors.green,
            tag: 'Tujuan Antar (Pelanggan)',
            name: '${delivery.customerName} (${delivery.customerPhone})',
            address: delivery.customerAddress,
          ),
        ],
      ),
    );
  }

  Widget _buildAddressBlock({
    required IconData icon,
    required Color color,
    required String tag,
    required String name,
    required String address,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tag,
                style: const TextStyle(fontSize: 11, color: AppColors.textGrey),
              ),
              const SizedBox(height: 2),
              Text(
                name,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              Text(
                address,
                style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildItemsCard(DeliveryOrderModel delivery) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Daftar Pesanan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 10),
          if (delivery.items.isNotEmpty)
            ...delivery.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_box_outlined,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.label,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Text(
              delivery.itemsSummary,
              style: const TextStyle(fontSize: 13, color: AppColors.textDark),
            ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard(DeliveryOrderModel delivery) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Belanja',
                style: TextStyle(fontSize: 13, color: AppColors.textGrey),
              ),
              Text(
                'Rp ${formatPrice(delivery.orderTotal)}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Ongkir (Pendapatan Anda)',
                style: TextStyle(fontSize: 13, color: AppColors.textGrey),
              ),
              Text(
                '+Rp ${formatPrice(delivery.deliveryFee)}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.green,
                ),
              ),
            ],
          ),
          const Divider(height: 20, color: AppColors.divider),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: delivery.isCod
                  ? const Color(0xFFFFF4E5)
                  : const Color(0xFFE8F8E8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  delivery.isCod ? Icons.payments_outlined : Icons.verified,
                  color: delivery.isCod ? AppColors.orange : AppColors.green,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    delivery.isCod
                        ? 'Tagih Tunai (COD): Rp ${formatPrice(delivery.orderTotal)}'
                        : 'Sudah Dibayar via ${delivery.paymentMethod} — Tidak perlu tagih tunai',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: delivery.isCod
                          ? const Color(0xFFE65100)
                          : AppColors.green,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomCta(DeliveryOrderModel delivery) {
    switch (delivery.status) {
      case 'Menunggu Kurir':
        return ElevatedButton(
          onPressed: _presenter.acceptOrder,
          child: const Text('Terima Pengantaran'),
        );
      case 'Menuju Toko':
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton.icon(
              onPressed: _presenter.markPickedUp,
              icon: const Icon(Icons.inventory_2_outlined),
              label: const Text('Konfirmasi Ambil Pesanan'),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton(
                onPressed: _confirmReleaseOrder,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text(
                  'Batalkan Pengambilan',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        );
      case 'Sedang Diantar':
      default:
        return ElevatedButton.icon(
          onPressed: () => _confirmCompleteDelivery(delivery),
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.green),
          icon: const Icon(Icons.check_circle_outline),
          label: const Text('Selesaikan Pengantaran'),
        );
    }
  }
}

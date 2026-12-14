import 'package:flutter/material.dart';
import 'package:ui_marirasa/presenters/customer/delivery_checkout_presenter.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/screens/customer/order_processing_screen.dart';
import 'package:ui_marirasa/utils/formatters.dart';
import 'package:ui_marirasa/widgets/app_image.dart';
import 'package:ui_marirasa/widgets/top_up_wallet_dialog.dart';

class DeliveryCheckoutScreen extends StatefulWidget {
  final StoreModel store;
  final ProductItemModel? item;

  const DeliveryCheckoutScreen({super.key, required this.store, this.item});

  @override
  State<DeliveryCheckoutScreen> createState() => _DeliveryCheckoutScreenState();
}

class _DeliveryCheckoutScreenState extends State<DeliveryCheckoutScreen>
    implements DeliveryCheckoutView {
  late final DeliveryCheckoutPresenter _presenter;
  List<CartItemModel> _cartItems = [];
  int _totalQuantity = 1;
  double _subtotal = 0;
  double _shippingFee = 0;
  double _total = 0;
  double _availableBalance = 0;
  int _availableCoins = 0;
  String _paymentMethod = 'Saldoku';
  List<ProductItemModel> _suggestedProducts = [];
  String _address =
      'Jalan Unlam III, No. 11 Loktabat Selatan, Banjarbaru Selatan, Kalimantan Selatan 70714';
  String _deliveryNotes = '';

  @override
  void initState() {
    super.initState();
    _presenter = DeliveryCheckoutPresenter(
      store: widget.store,
      item: widget.item,
      initialQuantity: widget.item?.quantity ?? 1,
    )..attachView(this);
    _presenter.init();
  }

  @override
  void dispose() {
    _presenter.detachView();
    super.dispose();
  }

  @override
  void showOrderSummary({
    required List<CartItemModel> items,
    required int totalQuantity,
    required double subtotal,
    required double shippingFee,
    required double total,
    required String paymentMethod,
    required double availableBalance,
    required int availableCoins,
  }) {
    if (mounted) {
      setState(() {
        _cartItems = items;
        _totalQuantity = totalQuantity;
        _subtotal = subtotal;
        _shippingFee = shippingFee;
        _total = total;
        _paymentMethod = paymentMethod;
        _availableBalance = availableBalance;
        _availableCoins = availableCoins;
      });
    }
  }

  @override
  void showSuggestedProducts(List<ProductItemModel> products) {
    if (mounted) setState(() => _suggestedProducts = products);
  }

  @override
  void onCartEmpty() {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Keranjang belanja kosong'),
          backgroundColor: AppColors.primary,
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  void onOrderPlaced(CustomerOrderModel order) {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const OrderProcessingScreen()),
    );
  }

  @override
  void onError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.primary),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.store.name,
              style: const TextStyle(
                color: AppColors.textDark,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            Text(
              widget.store.subtitle,
              style: const TextStyle(color: AppColors.textGrey, fontSize: 11),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite_border, color: AppColors.primary),
            onPressed: () {},
          ),
        ],
        elevation: 0.5,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 140),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Delivery location
                _buildDeliveryLocationCard(),
                const SizedBox(height: 12),
                // Items card
                _buildItemCard(),
                const SizedBox(height: 12),
                // Payment summary
                _buildPaymentSummaryCard(),
              ],
            ),
          ),

          // Bottom Checkout Bar
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                color: AppColors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        PopupMenuButton<String>(
                          onSelected: (val) => _presenter.setPaymentMethod(val),
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: 'Saldoku',
                              child: Text(
                                'Saldoku (Saldo: Rp${formatPrice(_availableBalance)})',
                              ),
                            ),
                            PopupMenuItem(
                              value: 'Koin',
                              child: Text(
                                'Koin MariRasa ($_availableCoins Koin)',
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'COD',
                              child: Text('Bayar di Tempat (COD)'),
                            ),
                            const PopupMenuItem(
                              value: 'Transfer Bank',
                              child: Text('Transfer Bank'),
                            ),
                          ],
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight.withValues(
                                alpha: 0.2,
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.account_balance_wallet_outlined,
                                  color: AppColors.primary,
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _paymentMethod,
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const Icon(
                                  Icons.arrow_drop_down,
                                  color: AppColors.primary,
                                  size: 16,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          '•',
                          style: TextStyle(color: AppColors.textGrey),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Rp${formatPrice(_total)}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Builder(
                      builder: (context) {
                        final isInsufficientSaldo =
                            _paymentMethod == 'Saldoku' &&
                            _total > _availableBalance + 0.0001;
                        final isInsufficientCoins =
                            _paymentMethod == 'Koin' &&
                            _total.round() > _availableCoins;

                        if (isInsufficientSaldo) {
                          final shortfall = (_total - _availableBalance).clamp(
                            0.0,
                            double.infinity,
                          );
                          return Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Saldo Saldoku Rp${formatPrice(_availableBalance)} tidak cukup (kurang Rp${formatPrice(shortfall)})',
                                  style: const TextStyle(
                                    color: Color(0xFFD32F2F),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => showTopUpWalletDialog(
                                  context,
                                  currentBalance: _availableBalance,
                                  initialAmount: shortfall > 0
                                      ? ((shortfall / 10000).ceil() * 10000)
                                            .clamp(25000, 1000000)
                                            .toDouble()
                                      : 50000,
                                  showPresets: false,
                                  onTopUp: _presenter.topUpBalance,
                                ),
                                child: const Text(
                                  'Isi Saldo',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ],
                          );
                        }
                        if (isInsufficientCoins) {
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Koin ($_availableCoins) tidak cukup untuk membayar Rp${formatPrice(_total)}',
                              style: const TextStyle(
                                color: Color(0xFFD32F2F),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          );
                        }
                        if (_paymentMethod == 'Saldoku') {
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Saldo Saldoku: Rp${formatPrice(_availableBalance)} • Sisa setelah bayar: Rp${formatPrice(_availableBalance - _total)}',
                              style: const TextStyle(
                                color: Color(0xFF2E7D32),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        }
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            _presenter.hasFreeShipping
                                ? 'Kamu hemat Rp${formatPrice(_presenter.baseShippingFee)}'
                                : 'Biaya antar jarak ${widget.store.distanceKm.toStringAsFixed(1)} km',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    Builder(
                      builder: (context) {
                        final hasReady = _cartItems.any(
                          (i) => !i.product.isPreOrder,
                        );
                        final hasPreOrder = _cartItems.any(
                          (i) => i.product.isPreOrder,
                        );
                        final isMixed = hasReady && hasPreOrder;
                        final isInsufficientSaldo =
                            _paymentMethod == 'Saldoku' &&
                            _total > _availableBalance + 0.0001;
                        final isInsufficientCoins =
                            _paymentMethod == 'Koin' &&
                            _total.round() > _availableCoins;
                        final isPaymentBlocked =
                            isInsufficientSaldo || isInsufficientCoins;

                        return ElevatedButton(
                          onPressed: () => _presenter.submitOrder(
                            address: _deliveryNotes.isEmpty
                                ? _address
                                : '$_address (Catatan: $_deliveryNotes)',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isPaymentBlocked
                                ? const Color(0xFFBDBDBD)
                                : (isMixed || !hasPreOrder)
                                ? AppColors.primary
                                : const Color(0xFFFF9900),
                            minimumSize: const Size(double.infinity, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (isInsufficientSaldo) ...[
                                const Icon(
                                  Icons.account_balance_wallet_outlined,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Saldo Tidak Cukup',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ] else if (isInsufficientCoins) ...[
                                const Icon(
                                  Icons.monetization_on_outlined,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Koin Tidak Cukup',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ] else if (isMixed) ...[
                                const Icon(
                                  Icons.flash_on,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Pesan Sekarang (Ready Kirim Cepat & PO)',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ] else if (hasPreOrder) ...[
                                const Icon(
                                  Icons.schedule,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Buat Pesanan Pre-Order',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ] else ...[
                                const Text(
                                  'Pesan Sekarang',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────── Lokasi Pengiriman ──────────────────────────────

  Widget _buildDeliveryLocationCard() {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Lokasi Pengiriman',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.divider),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Jarak ${widget.store.distanceKm}Km',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    GestureDetector(
                      onTap: _showEditAddressDialog,
                      child: const Text(
                        'Ganti lokasi',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _presenter.hasFreeShipping
                      ? 'Gratis ongkir (normal Rp${formatPrice(_presenter.baseShippingFee)}) • Diantar dalam ${widget.store.deliveryTimeMinutes} min'
                      : 'Est. biaya pengiriman Rp${formatPrice(_presenter.baseShippingFee)} • Diantar dalam ${widget.store.deliveryTimeMinutes} min',
                  style: const TextStyle(
                    color: AppColors.textGrey,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildSmallPill(
                'Edit detail alamat',
                onTap: _showEditAddressDialog,
              ),
              const SizedBox(width: 8),
              _buildSmallPill(
                'Tambah catatan',
                onTap: _showDeliveryNotesDialog,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF0F2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _address,
                  style: const TextStyle(color: AppColors.primary, fontSize: 12),
                ),
                if (_deliveryNotes.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Catatan kurir: $_deliveryNotes',
                    style: const TextStyle(
                      color: AppColors.textDark,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────── Items in Cart ──────────────────────────────────

  Widget _buildItemCard() {
    final hasReady = _cartItems.any((i) => !i.product.isPreOrder);
    final hasPreOrder = _cartItems.any((i) => i.product.isPreOrder);
    final isMixed = hasReady && hasPreOrder;

    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Item',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              Text(
                '$_totalQuantity item dipilih',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textGrey,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Notice banner if order contains both ready and pre-order items
          if (isMixed)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F8E8),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFA5D6A7)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.bolt, color: AppColors.green, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pesanan Ready Tidak Perlu Menunggu PO',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Pesanan ready akan otomatis diproses & dikirim hari ini tanpa harus menunggu produk pre-order selesai diracik.',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF2E7D32),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else if (hasPreOrder)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8ED),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFFCC80)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.schedule, color: Color(0xFFE65100), size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Pesanan ini berisi produk Pre-Order. Pengiriman dijadwalkan setelah marinasi segar selesai diproses mitra.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFFE65100),
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Items list with batch grouping when mixed
          if (_cartItems.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'Keranjang masih kosong',
                  style: TextStyle(color: AppColors.textGrey),
                ),
              ),
            )
          else if (isMixed) ...[
            // Batch 1 Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F8E8),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 14,
                    color: AppColors.green,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Siap Dikirim Hari Ini (Ready)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.green,
                    ),
                  ),
                ],
              ),
            ),
            ..._cartItems
                .where((i) => !i.product.isPreOrder)
                .map((cartItem) => _buildCartItemRow(cartItem)),
            const SizedBox(height: 10),
            // Batch 2 Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8ED),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Row(
                children: [
                  Icon(Icons.schedule, size: 14, color: Color(0xFFE65100)),
                  SizedBox(width: 6),
                  Text(
                    'Pre-Order (Diramu Khusus Sesuai Pesanan)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFE65100),
                    ),
                  ),
                ],
              ),
            ),
            ..._cartItems
                .where((i) => i.product.isPreOrder)
                .map((cartItem) => _buildCartItemRow(cartItem)),
          ] else
            ..._cartItems.map((cartItem) => _buildCartItemRow(cartItem)),

          const SizedBox(height: 8),
          const Divider(color: AppColors.divider),
          const SizedBox(height: 12),

          // Upsell section ("Marinasi popular di resto ini")
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text(
                'Marinasi popular di resto ini',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ),
              Text(
                'Lihat semua',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_suggestedProducts.isNotEmpty)
            Row(
              children: [
                for (
                  var index = 0;
                  index < _suggestedProducts.length && index < 2;
                  index++
                ) ...[
                  if (index > 0) const SizedBox(width: 8),
                  Expanded(child: _buildUpsellItem(_suggestedProducts[index])),
                ],
                if (_suggestedProducts.length == 1)
                  const Expanded(child: SizedBox()),
              ],
            ),

          const SizedBox(height: 16),
          // "Perlu marinasi lain?" box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.divider),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Perlu marinasi lain?',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    minimumSize: const Size(0, 30),
                  ),
                  child: const Text(
                    'Tambah lagi',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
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

  Widget _buildCartItemRow(CartItemModel cartItem) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        cartItem.product.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: cartItem.product.isPreOrder
                        ? const Color(0xFFFFF8ED)
                        : const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: cartItem.product.isPreOrder
                          ? const Color(0xFFFF9900)
                          : const Color(0xFF00AA5B),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    cartItem.product.isPreOrder
                        ? '⏳ Pre-Order (${cartItem.product.preOrderEta})'
                        : '✓ Ready Stok',
                    style: TextStyle(
                      color: cartItem.product.isPreOrder
                          ? const Color(0xFFD97706)
                          : const Color(0xFF2E7D32),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Rp${formatPrice(cartItem.product.price)}',
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                if (cartItem.notes.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Catatan: ${cartItem.notes}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textGrey,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    // Counter
                    Container(
                      height: 28,
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.divider),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            padding: EdgeInsets.zero,
                            iconSize: 14,
                            icon: const Icon(Icons.remove),
                            onPressed: () =>
                                _presenter.decrementItem(cartItem.product.id),
                          ),
                          Text(
                            '${cartItem.quantity}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          IconButton(
                            padding: EdgeInsets.zero,
                            iconSize: 14,
                            icon: Icon(
                              Icons.add,
                              color: cartItem.product.isPreOrder
                                  ? const Color(0xFFFF9900)
                                  : AppColors.primary,
                            ),
                            onPressed: () =>
                                _presenter.incrementItem(cartItem.product.id),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildSmallPill(
                      cartItem.notes.isNotEmpty ? 'Edit Catatan' : 'Catatan',
                      onTap: () => _showItemNotesDialog(cartItem),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.favorite_border,
                      color: AppColors.textLight,
                      size: 20,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          AppImage(
            pathOrUrl: cartItem.product.imagePath,
            width: 80,
            height: 80,
            fit: BoxFit.cover,
            borderRadius: BorderRadius.circular(10),
            type: AppImageType.food,
          ),
        ],
      ),
    );
  }

  Widget _buildUpsellItem(ProductItemModel product) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.divider),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      product.isPreOrder
                          ? 'PO (${product.preOrderEta})'
                          : 'Ready (${product.stock})',
                      style: TextStyle(
                        fontSize: 9,
                        color: product.isPreOrder
                            ? const Color(0xFFD97706)
                            : const Color(0xFF2E7D32),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Rp${formatPrice(product.price)}',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ],
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: AppImage(
                  pathOrUrl: product.imagePath,
                  width: 36,
                  height: 36,
                  fit: BoxFit.cover,
                  type: AppImageType.food,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            height: 24,
            child: OutlinedButton(
              onPressed: () {
                _presenter.addExtraItem(product);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${product.name} ditambahkan ke pesanan'),
                    duration: const Duration(seconds: 1),
                    backgroundColor: product.isPreOrder
                        ? const Color(0xFFFF9900)
                        : AppColors.primary,
                  ),
                );
              },
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: product.isPreOrder
                      ? const Color(0xFFFF9900)
                      : AppColors.primary,
                ),
                backgroundColor: product.isPreOrder
                    ? const Color(0xFFFFF8ED)
                    : Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: EdgeInsets.zero,
              ),
              child: Text(
                product.isPreOrder ? 'Pre-Order' : 'Tambah',
                style: TextStyle(
                  color: product.isPreOrder
                      ? const Color(0xFFFF9900)
                      : AppColors.primary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────── Ringkasan Pembayaran ───────────────────────────

  Widget _buildPaymentSummaryCard() {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ringkasan pembayaran',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          // Voucher badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: const [
                Icon(
                  Icons.confirmation_number,
                  color: AppColors.primary,
                  size: 16,
                ),
                SizedBox(width: 8),
                Text(
                  '3 Voucher digunakan!',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Spacer(),
                Icon(Icons.chevron_right, color: AppColors.primary, size: 18),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Harga',
                style: TextStyle(fontSize: 13, color: AppColors.textDark),
              ),
              Text(
                'Rp${formatPrice(_subtotal)}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Biaya pengiriman',
                style: TextStyle(fontSize: 13, color: AppColors.textDark),
              ),
              Row(
                children: [
                  if (_shippingFee == 0) ...[
                    Text(
                      'Rp${formatPrice(_presenter.baseShippingFee)}',
                      style: const TextStyle(
                        decoration: TextDecoration.lineThrough,
                        color: AppColors.textLight,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Gratis',
                      style: TextStyle(
                        color: AppColors.green,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ] else ...[
                    Text(
                      'Rp${formatPrice(_shippingFee)}',
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: AppColors.divider),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total pembayaran',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              Text(
                'Rp${formatPrice(_total)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Lihat detail',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────── Helper Dialogs ─────────────────────────────────

  void _showItemNotesDialog(CartItemModel item) {
    final controller = TextEditingController(text: item.notes);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Catatan untuk ${item.product.name}'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Contoh: Pisah kuah, jangan terlalu pedas',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              _presenter.updateItemNotes(item.product.id, controller.text);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Simpan', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showEditAddressDialog() {
    final controller = TextEditingController(text: _address);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah Alamat Pengiriman'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Masukkan alamat pengiriman',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() => _address = controller.text);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Ganti', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showDeliveryNotesDialog() {
    final controller = TextEditingController(text: _deliveryNotes);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Catatan Pengantaran'),
        content: TextField(
          controller: controller,
          maxLines: 2,
          decoration: const InputDecoration(
            hintText: 'Contoh: Titipkan di pos satpam',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() => _deliveryNotes = controller.text.trim());
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Simpan', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }

  Widget _buildSmallPill(String text, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.divider),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textDark,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

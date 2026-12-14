import 'package:flutter/material.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/presenters/customer/item_detail_presenter.dart';
import 'package:ui_marirasa/screens/customer/delivery_checkout_screen.dart';
import 'package:ui_marirasa/utils/formatters.dart';
import 'package:ui_marirasa/widgets/app_image.dart';

class ItemDetailScreen extends StatefulWidget {
  final ProductItemModel product;
  final StoreModel store;

  const ItemDetailScreen({
    super.key,
    required this.product,
    required this.store,
  });

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen>
    implements ItemDetailView {
  late final ItemDetailPresenter _presenter;
  int _quantity = 1;
  bool _isFavorite = false;
  final TextEditingController _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _presenter = ItemDetailPresenter(
      store: widget.store,
      product: widget.product,
    )..attachView(this);
    _presenter.initialize();
  }

  @override
  void dispose() {
    _presenter.detachView();
    _notesController.dispose();
    super.dispose();
  }

  @override
  void showItemControls({required int quantity, required bool isFavorite}) {
    if (!mounted) return;
    setState(() {
      _quantity = quantity;
      _isFavorite = isFavorite;
    });
  }

  @override
  void onItemAdded({
    required String message,
    required StoreModel store,
    required ProductItemModel product,
  }) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 1),
        backgroundColor: product.isPreOrder
            ? const Color(0xFFFF9900)
            : AppColors.primary,
      ),
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DeliveryCheckoutScreen(store: store, item: product),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAvailable = widget.product.isAvailable;
    return Scaffold(
      backgroundColor: AppColors.white,
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Large Food Image with Close Button
                Stack(
                  children: [
                    Opacity(
                      opacity: isAvailable ? 1.0 : 0.45,
                      child: AppImage(
                        pathOrUrl: widget.product.imagePath,
                        height: 320,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        type: AppImageType.food,
                      ),
                    ),
                    if (!isAvailable)
                      Positioned(
                        left: 16,
                        bottom: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.block, color: Colors.white, size: 14),
                              SizedBox(width: 6),
                              Text(
                                'Tidak Tersedia',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Align(
                          alignment: Alignment.topRight,
                          child: CircleAvatar(
                            backgroundColor: Colors.white,
                            radius: 18,
                            child: IconButton(
                              icon: const Icon(
                                Icons.close,
                                color: AppColors.primary,
                                size: 20,
                              ),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // Item Details
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.product.name,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.product.subtitle,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textGrey,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Rp${formatPrice(widget.product.price)}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          if (widget.product.discountTag != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2F80ED),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                widget.product.discountTag!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          const Spacer(),
                          CircleAvatar(
                            backgroundColor: AppColors.background,
                            radius: 18,
                            child: IconButton(
                              icon: Icon(
                                _isFavorite
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: _isFavorite
                                    ? AppColors.primary
                                    : AppColors.textGrey,
                                size: 18,
                              ),
                              onPressed: _presenter.toggleFavorite,
                            ),
                          ),
                          const SizedBox(width: 8),
                          CircleAvatar(
                            backgroundColor: AppColors.background,
                            radius: 18,
                            child: IconButton(
                              icon: const Icon(
                                Icons.share_outlined,
                                color: AppColors.textGrey,
                                size: 18,
                              ),
                              onPressed: () {},
                            ),
                          ),
                        ],
                      ),

                      // Status Info Card (Tidak Tersedia vs Ready vs Pre-Order)
                      Container(
                        margin: const EdgeInsets.only(top: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: !isAvailable
                              ? const Color(0xFFFFEBEE)
                              : (widget.product.isPreOrder
                                    ? const Color(0xFFFFF8ED)
                                    : const Color(0xFFE8F8EE)),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: !isAvailable
                                ? AppColors.primaryLight
                                : (widget.product.isPreOrder
                                      ? const Color(0xFFFFCC80)
                                      : const Color(0xFFA5D6A7)),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              !isAvailable
                                  ? Icons.block
                                  : (widget.product.isPreOrder
                                        ? Icons.schedule
                                        : Icons.check_circle_outline),
                              color: !isAvailable
                                  ? AppColors.primary
                                  : (widget.product.isPreOrder
                                        ? const Color(0xFFE65100)
                                        : const Color(0xFF2E7D32)),
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    !isAvailable
                                        ? 'Status: Menu Tidak Tersedia'
                                        : (widget.product.isPreOrder
                                              ? 'Status: Pre-Order (Stok Habis)'
                                              : 'Status: Ready Stok (Tersedia ${widget.product.stock} box)'),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: !isAvailable
                                          ? AppColors.primary
                                          : (widget.product.isPreOrder
                                                ? const Color(0xFFE65100)
                                                : const Color(0xFF2E7D32)),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    !isAvailable
                                        ? 'Menu ini sedang tidak tersedia dari mitra dan belum dapat dipesan.'
                                        : (widget.product.isPreOrder
                                              ? 'Stok harian habis. Anda tetap bisa memesan via Pre-Order. Estimasi marinasi & kirim: ${widget.product.preOrderEta}.'
                                              : 'Marinasi segar tersedia di etalase, bisa langsung diproses & diantar hari ini.'),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: !isAvailable
                                          ? AppColors.textDark
                                          : (widget.product.isPreOrder
                                                ? const Color(0xFF8D6E63)
                                                : const Color(0xFF388E3C)),
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Divider(color: AppColors.divider),
                      const SizedBox(height: 12),
                      const Text(
                        'Catatan pengiriman',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _notesController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText:
                              'Contoh : Tinggalkan pesanan di depan pintu',
                          hintStyle: const TextStyle(
                            color: AppColors.textLight,
                            fontSize: 13,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.divider,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.divider,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                            ),
                          ),
                          contentPadding: const EdgeInsets.all(14),
                        ),
                      ),
                      const SizedBox(height: 120),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Bottom Bar
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
                child: Row(
                  children: [
                    // Quantity Counter (- 1 +)
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.divider),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove, size: 18),
                            onPressed: isAvailable
                                ? () {
                                    _presenter.decreaseQuantity();
                                  }
                                : null,
                          ),
                          Text(
                            '$_quantity',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: isAvailable
                                  ? AppColors.textDark
                                  : AppColors.textLight,
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.add,
                              size: 18,
                              color: !isAvailable
                                  ? AppColors.textLight
                                  : (widget.product.isPreOrder
                                        ? const Color(0xFFFF9900)
                                        : AppColors.primary),
                            ),
                            onPressed: isAvailable
                                ? _presenter.increaseQuantity
                                : null,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Add to cart / Pre-Order button
                    Expanded(
                      child: ElevatedButton(
                        onPressed: isAvailable
                            ? () => _presenter.addToCart(_notesController.text)
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: !isAvailable
                              ? AppColors.divider
                              : (widget.product.isPreOrder
                                    ? const Color(0xFFFF9900)
                                    : AppColors.primary),
                          disabledBackgroundColor: AppColors.divider,
                          minimumSize: const Size(0, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (isAvailable && widget.product.isPreOrder) ...[
                              const Icon(
                                Icons.schedule,
                                color: Colors.white,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Text(
                              !isAvailable
                                  ? 'Menu Tidak Tersedia'
                                  : (widget.product.isPreOrder
                                        ? 'Pesan Pre-Order'
                                        : 'Tambah ke keranjang'),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: isAvailable
                                    ? Colors.white
                                    : AppColors.textGrey,
                              ),
                            ),
                          ],
                        ),
                      ),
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
}

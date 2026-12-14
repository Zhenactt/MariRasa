import 'package:flutter/material.dart';
import 'package:ui_marirasa/presenters/customer/restaurant_detail_presenter.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/screens/customer/item_detail_screen.dart';
import 'package:ui_marirasa/screens/customer/delivery_checkout_screen.dart';
import 'package:ui_marirasa/utils/formatters.dart';
import 'package:ui_marirasa/widgets/app_image.dart';

class RestaurantDetailScreen extends StatefulWidget {
  final StoreModel store;
  const RestaurantDetailScreen({super.key, required this.store});

  @override
  State<RestaurantDetailScreen> createState() => _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState extends State<RestaurantDetailScreen>
    with SingleTickerProviderStateMixin
    implements RestaurantDetailView {
  late TabController _tabController;
  final List<String> _tabs = ['Populer', 'Untukmu', 'MariHemat', 'MariSultan'];
  int _cartCount = 0;
  double _cartTotal = 0;
  List<CartItemModel> _cartItems = [];
  late final RestaurantDetailPresenter _presenter;
  List<ProductItemModel> _products = [];
  List<ProductItemModel> _recommendedProducts = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _presenter = RestaurantDetailPresenter(store: widget.store)
      ..attachView(this);
    _presenter.loadDetails();
  }

  @override
  void dispose() {
    _presenter.detachView();
    _tabController.dispose();
    super.dispose();
  }

  @override
  void showLoading() {}

  @override
  void hideLoading() {}

  @override
  void showStoreDetail(StoreModel store) {}

  @override
  void showPopularProducts(List<ProductItemModel> products) {
    if (mounted) setState(() => _products = products);
  }

  @override
  void showRecommendedProducts(List<ProductItemModel> products) {
    if (mounted) setState(() => _recommendedProducts = products);
  }

  @override
  void updateCart(int count, double total, List<CartItemModel> items) {
    if (mounted) {
      setState(() {
        _cartCount = count;
        _cartTotal = total;
        _cartItems = items;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: Stack(
        children: [
          RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => _presenter.loadDetails(showLoading: false),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
              // Cover Image Header with Back & Actions
              SliverToBoxAdapter(
                child: Stack(
                  children: [
                    AppImage(
                      pathOrUrl: widget.store.imagePath,
                      height: 240,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      type: AppImageType.banner,
                    ),
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.15),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                icon: const Icon(
                                  Icons.arrow_back,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                                onPressed: () => Navigator.pop(context),
                              ),
                            ),
                            Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.15,
                                        ),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    icon: const Icon(
                                      Icons.search,
                                      color: AppColors.textDark,
                                      size: 20,
                                    ),
                                    onPressed: () {},
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.15,
                                        ),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    icon: const Icon(
                                      Icons.favorite_border,
                                      color: AppColors.primary,
                                      size: 20,
                                    ),
                                    onPressed: () {},
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Restaurant Info & Details
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.store.name,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.store.subtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textGrey,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              widget.store.address,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textDark,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Lihat di peta',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Stats Row
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _buildStatItem(
                                    '${widget.store.rating}',
                                    '${widget.store.reviewsCount}+ Ulasan',
                                  ),
                                ),
                                _buildDivider(vertical: true),
                                Expanded(
                                  child: _buildStatItem(
                                    '${widget.store.menuVariations}',
                                    'Varian menu',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            _buildDivider(),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildStatItem(
                                    widget.store.priceRange,
                                    'Rentang harga',
                                  ),
                                ),
                                _buildDivider(vertical: true),
                                Expanded(
                                  child: _buildStatItem(
                                    widget.store.isOpen
                                        ? widget.store.operatingHours
                                        : 'Tutup',
                                    'Jam buka',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Distance & Delivery Card
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.divider),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Jarak ${widget.store.distanceKm}Km',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Est. biaya pengiriman 12rb • Diantar dalam ${widget.store.deliveryTimeMinutes} min',
                                    style: const TextStyle(
                                      color: AppColors.textGrey,
                                      fontSize: 11,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Ganti lokasi',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Diskon untukmu vouchers
                      const Text(
                        'Diskon untukmu',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _buildVoucherCard(
                              title: 'Diskon F&B 75%',
                              subtitle: 'Diskon untuk semua menu',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildVoucherCard(
                              title: 'Diskon ongkir 50%',
                              subtitle: 'Berlaku untuk semua toko',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Tabs
                      TabBar(
                        controller: _tabController,
                        isScrollable: true,
                        tabAlignment: TabAlignment.start,
                        indicatorColor: AppColors.primary,
                        labelColor: AppColors.primary,
                        unselectedLabelColor: AppColors.textDark,
                        labelStyle: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                        tabs: _tabs.map((t) => Tab(text: t)).toList(),
                      ),
                    ],
                  ),
                ),
              ),

              // Paling Populer Grid
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Paling populer',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Builder(
                        builder: (context) {
                          final popularList = _products;
                          if (popularList.isEmpty) {
                            return Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'Belum ada menu tersedia saat ini',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.textGrey,
                                  fontSize: 13,
                                ),
                              ),
                            );
                          }
                          return Column(
                            children: [
                              for (
                                int i = 0;
                                i < 4 && i < popularList.length;
                                i += 2
                              ) ...[
                                if (i > 0) const SizedBox(height: 12),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: _buildPopularProductCard(
                                        context,
                                        popularList[i],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    if (i + 1 < popularList.length)
                                      Expanded(
                                        child: _buildPopularProductCard(
                                          context,
                                          popularList[i + 1],
                                        ),
                                      )
                                    else
                                      const Expanded(child: SizedBox()),
                                  ],
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),

              // Untukmu List
              if (_recommendedProducts.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Untukmu',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ..._recommendedProducts.map(
                          (p) => _buildHorizontalProductCard(context, p),
                        ),
                      ],
                    ),
                  ),
                )
              else
                const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
            ),
          ),

          // Bottom Floating Cart Bar
          if (_cartCount > 0)
            Positioned(
              left: 16,
              right: 16,
              bottom: 20,
              child: GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          DeliveryCheckoutScreen(store: widget.store),
                    ),
                  ).then((_) {
                    _presenter.loadDetails();
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$_cartCount Marinasi',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _cartItems.map((i) => i.product.name).join(', '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Rp${formatPrice(_cartTotal)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.chevron_right,
                          color: AppColors.primary,
                          size: 20,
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

  Widget _buildStatItem(String val, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          val,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13,
            color: AppColors.textDark,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.textGrey),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildDivider({bool vertical = false}) {
    return Container(
      width: vertical ? 1 : double.infinity,
      height: vertical ? 30 : 1,
      color: AppColors.divider,
    );
  }

  Widget _buildVoucherCard({required String title, required String subtitle}) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.confirmation_number_outlined,
            color: AppColors.primary,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 9,
                    color: AppColors.textGrey,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPopularProductCard(
    BuildContext context,
    ProductItemModel product,
  ) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                ItemDetailScreen(product: product, store: widget.store),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.divider.withValues(alpha: 0.8)),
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
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(14),
                    topRight: Radius.circular(14),
                  ),
                  child: Opacity(
                    opacity: product.isAvailable ? 1.0 : 0.45,
                    child: AppImage(
                      pathOrUrl: product.imagePath,
                      height: 105,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      type: AppImageType.food,
                    ),
                  ),
                ),
                // Status Badge (Tidak Tersedia vs Pre-Order vs Ready)
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: !product.isAvailable
                          ? const Color(0xFF616161)
                          : (product.isPreOrder
                                ? const Color(0xFFFF9900)
                                : const Color(0xFF00AA5B)),
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.18),
                          blurRadius: 3,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          !product.isAvailable
                              ? Icons.block
                              : (product.isPreOrder
                                    ? Icons.schedule
                                    : Icons.check_circle_outline),
                          color: Colors.white,
                          size: 10,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          !product.isAvailable
                              ? 'Tidak Tersedia'
                              : (product.isPreOrder
                                    ? product.preOrderEta
                                    : 'Ready (${product.stock})'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (product.discountTag != null)
                  Positioned(
                    bottom: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2F80ED),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        product.discountTag!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Rp${formatPrice(product.price)}',
                    style: const TextStyle(
                      color: AppColors.textDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    height: 28,
                    child: OutlinedButton(
                      onPressed: !product.isAvailable
                          ? null
                          : () {
                              if (!_presenter.addToCart(product)) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    product.isPreOrder
                                        ? '${product.name} (Pre-Order) ditambahkan'
                                        : '${product.name} ditambahkan',
                                  ),
                                  duration: const Duration(seconds: 1),
                                  backgroundColor: product.isPreOrder
                                      ? const Color(0xFFFF9900)
                                      : AppColors.primary,
                                ),
                              );
                            },
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: !product.isAvailable
                              ? AppColors.divider
                              : (product.isPreOrder
                                    ? const Color(0xFFFF9900)
                                    : AppColors.primary),
                        ),
                        backgroundColor: !product.isAvailable
                            ? AppColors.background
                            : (product.isPreOrder
                                  ? const Color(0xFFFFF8ED)
                                  : Colors.transparent),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        padding: EdgeInsets.zero,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (product.isAvailable && product.isPreOrder) ...[
                            const Icon(
                              Icons.schedule,
                              size: 12,
                              color: Color(0xFFFF9900),
                            ),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            !product.isAvailable
                                ? 'Tidak Tersedia'
                                : (product.isPreOrder ? 'Pre-Order' : 'Order'),
                            style: TextStyle(
                              color: !product.isAvailable
                                  ? AppColors.textGrey
                                  : (product.isPreOrder
                                        ? const Color(0xFFFF9900)
                                        : AppColors.primary),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHorizontalProductCard(
    BuildContext context,
    ProductItemModel product,
  ) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                ItemDetailScreen(product: product, store: widget.store),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.divider.withValues(alpha: 0.8)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    product.subtitle,
                    style: const TextStyle(
                      color: AppColors.textGrey,
                      fontSize: 12,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: !product.isAvailable
                          ? const Color(0xFFFFEBEE)
                          : (product.isPreOrder
                                ? const Color(0xFFFFF8ED)
                                : const Color(0xFFE8F5E9)),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: !product.isAvailable
                            ? AppColors.primary
                            : (product.isPreOrder
                                  ? const Color(0xFFFF9900)
                                  : const Color(0xFF00AA5B)),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      !product.isAvailable
                          ? '✕ Tidak Tersedia'
                          : (product.isPreOrder
                                ? '⏳ Stok Habis • Pre-Order (${product.preOrderEta})'
                                : '✓ Ready Stok (${product.stock} box)'),
                      style: TextStyle(
                        color: !product.isAvailable
                            ? AppColors.primary
                            : (product.isPreOrder
                                  ? const Color(0xFFD97706)
                                  : const Color(0xFF2E7D32)),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        'Rp${formatPrice(product.price)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      if (product.originalPrice != null) ...[
                        const SizedBox(width: 6),
                        Text(
                          'Rp${formatPrice(product.originalPrice!)}',
                          style: const TextStyle(
                            decoration: TextDecoration.lineThrough,
                            color: AppColors.textLight,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 32,
                    child: OutlinedButton(
                      onPressed: !product.isAvailable
                          ? null
                          : () {
                              if (!_presenter.addToCart(product)) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    product.isPreOrder
                                        ? '${product.name} (Pre-Order) ditambahkan'
                                        : '${product.name} ditambahkan',
                                  ),
                                  duration: const Duration(seconds: 1),
                                  backgroundColor: product.isPreOrder
                                      ? const Color(0xFFFF9900)
                                      : AppColors.primary,
                                ),
                              );
                            },
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: !product.isAvailable
                              ? AppColors.divider
                              : (product.isPreOrder
                                    ? const Color(0xFFFF9900)
                                    : AppColors.primary),
                        ),
                        backgroundColor: !product.isAvailable
                            ? AppColors.background
                            : (product.isPreOrder
                                  ? const Color(0xFFFFF8ED)
                                  : Colors.transparent),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (product.isAvailable && product.isPreOrder) ...[
                            const Icon(
                              Icons.schedule,
                              size: 12,
                              color: Color(0xFFFF9900),
                            ),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            !product.isAvailable
                                ? 'Tidak Tersedia'
                                : (product.isPreOrder ? 'Pre-Order' : 'Order'),
                            style: TextStyle(
                              color: !product.isAvailable
                                  ? AppColors.textGrey
                                  : (product.isPreOrder
                                        ? const Color(0xFFFF9900)
                                        : AppColors.primary),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Opacity(
                opacity: product.isAvailable ? 1.0 : 0.45,
                child: AppImage(
                  pathOrUrl: product.imagePath,
                  width: 90,
                  height: 90,
                  fit: BoxFit.cover,
                  type: AppImageType.food,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

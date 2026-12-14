import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:ui_marirasa/presenters/customer/customer_home_presenter.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/screens/customer/nearby_stores_screen.dart';
import 'package:ui_marirasa/screens/customer/restaurant_detail_screen.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/utils/formatters.dart';
import 'package:ui_marirasa/widgets/top_up_wallet_dialog.dart';

class CustomerHomeScreen extends StatefulWidget {
  final ValueListenable<int>? activeTabNotifier;

  const CustomerHomeScreen({super.key, this.activeTabNotifier});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen>
    implements CustomerHomeView {
  int _bannerIndex = 0;
  Timer? _carouselTimer;

  // viewportFraction 0.68 matches Figma card width (~240px) with next card peeking
  final PageController _pageController = PageController(
    viewportFraction: 0.68,
    initialPage: 0,
  );

  late final CustomerHomePresenter _presenter;
  final TextEditingController _searchCtrl = TextEditingController();

  CustomerWalletInfo? _wallet;
  List<Map<String, dynamic>> _promoBanners = [];
  List<Map<String, dynamic>> _dishes = [];
  StoreModel? _featuredStore;

  @override
  void initState() {
    super.initState();
    _presenter = CustomerHomePresenter()..attachView(this);
    _presenter.loadHomeData();
    widget.activeTabNotifier?.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (widget.activeTabNotifier?.value == 0) {
      _presenter.loadHomeData();
    }
  }

  void _startAutoScroll() {
    _carouselTimer?.cancel();
    if (_promoBanners.isEmpty) return;
    _carouselTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || _promoBanners.isEmpty || !_pageController.hasClients) {
        return;
      }
      final nextIndex = (_bannerIndex + 1) % _promoBanners.length;
      _pageController.animateToPage(
        nextIndex,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _resetAutoScroll() {
    _startAutoScroll();
  }

  @override
  void dispose() {
    widget.activeTabNotifier?.removeListener(_onTabChanged);
    _carouselTimer?.cancel();
    _presenter.detachView();
    _searchCtrl.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  void showWalletInfo(CustomerWalletInfo wallet) {
    if (mounted) setState(() => _wallet = wallet);
  }

  @override
  void showBanners(List<Map<String, dynamic>> banners, int currentIndex) {
    if (mounted) {
      setState(() {
        _promoBanners = banners;
        _bannerIndex = currentIndex;
      });
      _startAutoScroll();
    }
  }

  @override
  void showDishes(List<Map<String, dynamic>> dishes) {
    if (mounted) setState(() => _dishes = dishes);
  }

  @override
  void showFeaturedStore(StoreModel store) {
    if (mounted) setState(() => _featuredStore = store);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _presenter.loadHomeData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Red gradient header
                _buildHeader(),
                const SizedBox(height: 16),
                // Promo Carousel
                _buildPromoCarousel(),
                const SizedBox(height: 14),
                // Balance & Coin section
                _buildBalanceSection(),
                const SizedBox(height: 18),
                // Category Action Buttons
                _buildQuickCategories(context),
                const SizedBox(height: 22),
                // DailyDishes Section
                _buildDailyDishesSection(context),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─────────────────────────── Header ────────────────────────────────────────

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, Color(0xFFF3637F)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Alamat anda saat ini',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: const [
                        Text(
                          'Jalan Unlam III, No. 11',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(
                          Icons.keyboard_arrow_down,
                          color: Colors.white,
                          size: 18,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.favorite_border,
                  color: Colors.white,
                  size: 24,
                ),
                onPressed: () {},
              ),
              IconButton(
                icon: const Icon(
                  Icons.notifications_none,
                  color: Colors.white,
                  size: 24,
                ),
                onPressed: () {},
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Search input
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextField(
              controller: _searchCtrl,
              textInputAction: TextInputAction.search,
              onSubmitted: (query) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        NearbyStoresScreen(initialQuery: query.trim()),
                  ),
                );
              },
              decoration: const InputDecoration(
                hintText: 'Temukan rasa favoritmu di MariRasa',
                hintStyle: TextStyle(color: AppColors.textLight, fontSize: 13),
                prefixIcon: Icon(
                  Icons.search,
                  color: AppColors.textGrey,
                  size: 20,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────── Promo Carousel ────────────────────────────────

  Widget _buildPromoCarousel() {
    return Column(
      children: [
        SizedBox(
          // Match Figma design height (141px) so image is crisp without blur
          height: 142,
          child: PageView.builder(
            controller: _pageController,
            itemCount: _promoBanners.length,
            onPageChanged: (idx) {
              _presenter.onBannerChanged(idx);
              _resetAutoScroll();
            },
            itemBuilder: (context, index) {
              final banner = _promoBanners[index];
              return _BannerCard(
                banner: banner,
                index: index,
                onTap: () => _showBannerPromoModal(banner),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        // Indicator dots
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            _promoBanners.length,
            (idx) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                _pageController.animateToPage(
                  idx,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeInOut,
                );
                _resetAutoScroll();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: _bannerIndex == idx ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: _bannerIndex == idx
                        ? AppColors.primary
                        : AppColors.divider,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showBannerPromoModal(Map<String, dynamic> banner) {
    final title =
        banner['title']?.toString().replaceAll('\n', ' ') ?? 'Promo MariRasa';
    final discount = banner['discount']?.toString() ?? 'Diskon Spesial';
    final code = banner['code']?.toString() ?? 'MARIRASA';
    final desc =
        banner['description']?.toString() ??
        'Gunakan voucher ini untuk menikmati aneka lauk marinasi pilihan dengan harga lebih hemat.';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(sheetContext).padding.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withValues(alpha: 0.3),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.local_offer,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        Text(
                          discount,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                desc,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textGrey,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              // Promo Voucher Code Box
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFFCDD2)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Kode Promo Voucher',
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.textGrey,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          code,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Voucher "$code" berhasil disalin!'),
                            backgroundColor: AppColors.green,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy, size: 14),
                      label: const Text(
                        'Salin Kode',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    final store = _featuredStore;
                    if (store == null) return;
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RestaurantDetailScreen(store: store),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Text(
                    'Pakai Promo & Belanja Sekarang',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ─────────────────────────── Balance / Coins ───────────────────────────────

  Widget _buildBalanceSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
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
      child: Row(
        children: [
          // Wallet
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => showTopUpWalletDialog(
                context,
                currentBalance: _wallet?.balance ?? 0,
                onTopUp: _presenter.topUpBalance,
              ),
              child: Row(
                children: [
                  // Pink wallet icon from design
                  Image.asset(
                    'assets/images/ic_wallet.png',
                    width: 36,
                    height: 36,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Dompet anda • Isi',
                          style: TextStyle(
                            color: AppColors.textGrey,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Rp${formatPrice(_wallet?.balance ?? 0)}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: AppColors.textDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(height: 30, width: 1, color: AppColors.divider),
          // Coins
          Expanded(
            child: Row(
              children: [
                const SizedBox(width: 14),
                // Pink coin icon from design
                Image.asset('assets/images/ic_coin.png', width: 36, height: 36),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Koin anda',
                      style: TextStyle(color: AppColors.textGrey, fontSize: 11),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_wallet?.coins ?? 0}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────── Quick Categories ──────────────────────────────

  static const _categories = [
    _CategoryItem(
      imageAsset: 'assets/images/cat_terdekat.png',
      label: 'Terdekat',
    ),
    _CategoryItem(
      imageAsset: 'assets/images/cat_populer.png',
      label: 'Populer',
    ),
    _CategoryItem(imageAsset: 'assets/images/cat_diskon.png', label: 'Diskon'),
    _CategoryItem(imageAsset: 'assets/images/cat_24jam.png', label: '24 Jam'),
    _CategoryItem(
      imageAsset: 'assets/images/cat_pengiriman.png',
      label: 'Pengiriman',
    ),
  ];

  Widget _buildQuickCategories(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final availableWidth = constraints.maxWidth;
            // Jika layar sangat sempit (< 330px), gunakan horizontal scroll yang tetap di-center
            if (availableWidth < 330) {
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: _categories.asMap().entries.map((entry) {
                    final index = entry.key;
                    final cat = entry.value;
                    return Padding(
                      padding: EdgeInsets.only(
                        right: index == _categories.length - 1 ? 0 : 10,
                      ),
                      child: _buildCategoryItem(context, cat),
                    );
                  }).toList(),
                ),
              );
            }

            // Pada layar mobile normal (330px s.d 480px), distribusikan secara seimbang
            // agar lurus sejajar dengan kartu saldo di atas dan DailyDishes di bawah
            if (availableWidth <= 480) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _categories
                    .map((cat) => _buildCategoryItem(context, cat))
                    .toList(),
              );
            }

            // Pada layar tablet / desktop / lebar, posisikan tetap di tengah dengan jarak teratur
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _categories.asMap().entries.map((entry) {
                final index = entry.key;
                final cat = entry.value;
                return Padding(
                  padding: EdgeInsets.only(
                    right: index == _categories.length - 1 ? 0 : 20,
                  ),
                  child: _buildCategoryItem(context, cat),
                );
              }).toList(),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCategoryItem(BuildContext context, _CategoryItem cat) {
    return GestureDetector(
      onTap: () {
        if (cat.label == 'Terdekat') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const NearbyStoresScreen()),
          );
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 60×60 card with shadow — exact size from design
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.asset(cat.imageAsset, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 62,
            child: Text(
              cat.label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────── DailyDishes ───────────────────────────────────

  Widget _buildDailyDishesSection(BuildContext context) {
    final defaultDishes = [
      {
        'title': 'Pilihan pelanggan',
        'subtitle': 'Ada 321 restoran',
        'color': const Color(0xFFFF7A00),
      },
      {
        'title': 'Marinasi ikan',
        'subtitle': 'Ada 567 restoran',
        'color': const Color(0xFFE93B67),
      },
      {
        'title': 'Marinasi ayam',
        'subtitle': 'Ada 510 restoran',
        'color': const Color(0xFF4C68D7),
      },
      {
        'title': 'Marinasi daging',
        'subtitle': 'Ada 218 restoran',
        'color': const Color(0xFF00B0FF),
      },
    ];

    final displayDishes = _dishes.isNotEmpty ? _dishes : defaultDishes;
    final dishColors = [
      const Color(0xFFFF7A00),
      const Color(0xFFE93B67),
      const Color(0xFF4C68D7),
      const Color(0xFF00B0FF),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'DailyDishes',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const NearbyStoresScreen(),
                    ),
                  );
                },
                child: const Text(
                  'Lihat semua',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              // Adjusted to 1.8 so cards have proper proportions matching design
              childAspectRatio: 1.8,
            ),
            itemCount: displayDishes.length,
            itemBuilder: (context, index) {
              final d = displayDishes[index];
              final itemColor =
                  (d['color'] as Color?) ??
                  dishColors[index % dishColors.length];
              return GestureDetector(
                onTap: () {
                  final store = _featuredStore;
                  if (store == null) return;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RestaurantDetailScreen(store: store),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: itemColor,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: itemColor.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        d['title'] as String,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        d['subtitle'] as String,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────── Helper Data Class ──────────────────────────────

class _CategoryItem {
  final String imageAsset;
  final String label;
  const _CategoryItem({required this.imageAsset, required this.label});
}

// ─────────────────────────── Banner Card Widget ──────────────────────────────

class _BannerCard extends StatelessWidget {
  final Map<String, dynamic> banner;
  final int index;
  final VoidCallback? onTap;

  const _BannerCard({required this.banner, required this.index, this.onTap});

  @override
  Widget build(BuildContext context) {
    // Colors from the design
    final Color bannerColor =
        (banner['color'] as Color?) ??
        (index % 2 == 0 ? const Color(0xFFFF7A00) : const Color(0xFFE93B67));

    return GestureDetector(
      onTap: onTap,
      child: Container(
        // 10px horizontal margin gives the peek effect with viewportFraction=0.88
        margin: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: bannerColor.withValues(alpha: 0.28),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.asset(
            banner['image'] as String,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            width: double.infinity,
            height: double.infinity,
          ),
        ),
      ),
    );
  }
}

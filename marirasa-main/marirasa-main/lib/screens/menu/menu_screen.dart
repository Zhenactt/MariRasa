import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/models/models.dart';
import 'package:ui_marirasa/screens/menu/add_menu_screen.dart';
import 'package:ui_marirasa/screens/menu/update_menu_screen.dart';
import 'package:ui_marirasa/widgets/app_image.dart';
import 'package:ui_marirasa/presenters/seller/menu_presenter.dart';
import 'package:ui_marirasa/utils/formatters.dart';

class MenuScreen extends StatefulWidget {
  final ValueListenable<int>? activeTabNotifier;

  const MenuScreen({super.key, this.activeTabNotifier});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> implements MenuView {
  late final MenuPresenter _presenter;
  List<MenuModel> _menus = [];
  List<String> _categories = ['Semua', 'Makanan Utama', 'Minuman', 'Camilan'];
  String _selectedCategory = 'Semua';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _presenter = MenuPresenter()..attachView(this);
    _presenter.loadMenus();
    widget.activeTabNotifier?.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (widget.activeTabNotifier?.value == 2) {
      _presenter.loadMenus(showLoading: false);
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
  void showMenus(List<MenuModel> menus) {
    if (mounted) setState(() => _menus = menus);
  }

  @override
  void showCategories(List<String> categories, String selectedCategory) {
    if (mounted) {
      setState(() {
        _categories = categories;
        _selectedCategory = selectedCategory;
      });
    }
  }

  @override
  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.primary),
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
          child: const Icon(Icons.storefront_outlined, color: AppColors.primary, size: 20),
        ),
        title: const Text('MariRasa Seller'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Icon(Icons.notifications_outlined, color: AppColors.textDark, size: 26),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (v) => _presenter.onSearchQueryChanged(v),
              decoration: InputDecoration(
                hintText: 'Cari menu...',
                prefixIcon: const Icon(Icons.search, color: AppColors.textGrey),
                filled: true,
                fillColor: AppColors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.primary),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          // Add button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: ElevatedButton.icon(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddMenuScreen()),
                );
                _presenter.loadMenus();
              },
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah Menu Baru'),
            ),
          ),
          // Category chips
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = _categories[index];
                final isSelected = _selectedCategory == cat;
                return GestureDetector(
                  onTap: () => _presenter.onCategorySelected(cat),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.textDark : AppColors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: isSelected ? AppColors.textDark : AppColors.divider,
                      ),
                    ),
                    child: Text(
                      cat,
                      style: TextStyle(
                        color: isSelected ? AppColors.white : AppColors.textGrey,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          // Menu grid
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () => _presenter.loadMenus(showLoading: false),
                    child: _menus.isEmpty
                        ? LayoutBuilder(
                            builder: (context, constraints) => SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              child: SizedBox(
                                height: constraints.maxHeight,
                                child: const Center(
                                  child: Text(
                                    'Tidak ada menu',
                                    style: TextStyle(color: AppColors.textGrey),
                                  ),
                                ),
                              ),
                            ),
                          )
                        : GridView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(16),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  childAspectRatio: 0.75,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                ),
                            itemCount: _menus.length,
                            itemBuilder: (context, index) {
                              final menu = _menus[index];
                              return _MenuCard(
                                menu: menu,
                                onFavTap: () {
                                  _presenter.toggleFavorite(menu.id);
                                },
                                onUpdateTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          UpdateMenuScreen(menu: menu),
                                    ),
                                  );
                                  _presenter.loadMenus();
                                },
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final MenuModel menu;
  final VoidCallback onFavTap;
  final VoidCallback onUpdateTap;

  const _MenuCard({
    required this.menu,
    required this.onFavTap,
    required this.onUpdateTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(14),
                  topRight: Radius.circular(14),
                ),
                child: Opacity(
                  opacity: menu.isAvailable ? 1.0 : 0.45,
                  child: AppImage(
                    pathOrUrl: menu.imagePath,
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    type: AppImageType.food,
                  ),
                ),
              ),
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: (!menu.isAvailable
                            ? const Color(0xFFFFEBEE)
                            : (menu.isPreOrder
                                  ? const Color(0xFFFFF8ED)
                                  : const Color(0xFFE8F8E8)))
                        .withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: !menu.isAvailable
                          ? AppColors.primary
                          : (menu.isPreOrder
                                ? const Color(0xFFFFB74D)
                                : AppColors.green),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        !menu.isAvailable
                            ? Icons.block
                            : (menu.isPreOrder
                                  ? Icons.schedule
                                  : Icons.check_circle_outline),
                        size: 10,
                        color: !menu.isAvailable
                            ? AppColors.primary
                            : (menu.isPreOrder
                                  ? const Color(0xFFE65100)
                                  : AppColors.green),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        !menu.isAvailable
                            ? 'Tidak Tersedia'
                            : (menu.isPreOrder
                                  ? 'PO (${menu.preOrderEta})'
                                  : 'Ready (${menu.stock})'),
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: !menu.isAvailable
                              ? AppColors.primary
                              : (menu.isPreOrder
                                    ? const Color(0xFFE65100)
                                    : AppColors.green),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: GestureDetector(
                  onTap: onFavTap,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      menu.isFavorite ? Icons.favorite : Icons.favorite_border,
                      size: 16,
                      color: menu.isFavorite ? AppColors.primary : AppColors.textGrey,
                    ),
                  ),
                ),
              ),
            ],
          ),
          // Info
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  menu.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.textDark,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Rp${formatPrice(menu.price)}',
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        !menu.isAvailable
                            ? 'Nonaktif'
                            : (menu.isPreOrder
                                  ? 'Habis (PO)'
                                  : 'Stok: ${menu.stock}'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: !menu.isAvailable
                              ? AppColors.primary
                              : (menu.isPreOrder
                                    ? const Color(0xFFE65100)
                                    : AppColors.green),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  height: 30,
                  child: OutlinedButton(
                    onPressed: onUpdateTap,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: EdgeInsets.zero,
                    ),
                    child: const Text(
                      'Update menu',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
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
}


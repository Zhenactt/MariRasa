import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/presenters/customer/customer_main_presenter.dart';
import 'package:ui_marirasa/screens/customer/customer_chat_screen.dart';
import 'package:ui_marirasa/screens/customer/customer_home_screen.dart';
import 'package:ui_marirasa/screens/customer/customer_orders_screen.dart';
import 'package:ui_marirasa/screens/customer/customer_profile_screen.dart';
import 'package:ui_marirasa/screens/customer/delivery_checkout_screen.dart';
import 'package:ui_marirasa/screens/customer/restaurant_detail_screen.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/utils/auto_refresh_controller.dart';
import 'package:ui_marirasa/widgets/marirasa_bag_icon.dart';

class CustomerMainScreen extends StatefulWidget {
  final int initialIndex;
  const CustomerMainScreen({super.key, this.initialIndex = 0});

  @override
  State<CustomerMainScreen> createState() => _CustomerMainScreenState();
}

class _CustomerMainScreenState extends State<CustomerMainScreen>
    implements CustomerMainView {
  late int _currentIndex;
  late final CustomerMainPresenter _presenter;
  late final ValueNotifier<int> _activeTabNotifier;
  late final AutoRefreshController _autoRefresh;
  int _cartCount = 0;

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, 4).toInt();
    _activeTabNotifier = ValueNotifier<int>(_currentIndex);
    _autoRefresh = AutoRefreshController(
      interval: const Duration(seconds: 10),
      onRefresh: _onAutoRefresh,
    )..start();
    _autoRefresh.setActive(_currentIndex == 1 || _currentIndex == 3);
    _screens = [
      CustomerHomeScreen(activeTabNotifier: _activeTabNotifier),
      CustomerOrdersScreen(activeTabNotifier: _activeTabNotifier),
      const SizedBox(), // Placeholder for center bag button
      CustomerChatScreen(activeTabNotifier: _activeTabNotifier),
      CustomerProfileScreen(activeTabNotifier: _activeTabNotifier),
    ];
    _presenter = CustomerMainPresenter(initialTab: widget.initialIndex)
      ..attachView(this);
    _presenter.initialize();
  }

  Future<void> _onAutoRefresh() async {
    if (_currentIndex == 1) {
      await CustomerRepository().refreshOrdersFromRemote();
    } else if (_currentIndex == 3) {
      await CustomerRepository().syncCourierChatsFromRemote();
    }
  }

  @override
  void dispose() {
    _autoRefresh.dispose();
    _activeTabNotifier.dispose();
    _presenter.detachView();
    super.dispose();
  }

  @override
  void showCartCount(int count) {
    if (mounted) setState(() => _cartCount = count);
  }

  @override
  void showSelectedTab(int index) {
    if (mounted) {
      setState(() => _currentIndex = index);
      _activeTabNotifier.value = index;
      _autoRefresh.setActive(index == 1 || index == 3);
      if (index == 1 || index == 3) {
        unawaited(_autoRefresh.triggerRefresh());
      }
    }
  }

  @override
  void openCheckout(StoreModel store) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DeliveryCheckoutScreen(store: store)),
    );
  }

  @override
  void openStore(StoreModel store) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RestaurantDetailScreen(store: store)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex == 2 ? 0 : _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        height: 72,
        decoration: BoxDecoration(
          color: AppColors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(
              index: 0,
              icon: Icons.home_outlined,
              activeIcon: Icons.home,
              label: 'Beranda',
            ),
            _buildNavItem(
              index: 1,
              icon: Icons.receipt_long_outlined,
              activeIcon: Icons.receipt_long,
              label: 'Pesanan',
            ),
            // Floating Center Smiling Bag Button with live Cart Badge
            GestureDetector(
              onTap: _presenter.onCartPressed,
              child: Transform.translate(
                offset: const Offset(0, -12),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const MariRasaBagIcon(
                      size: 34,
                      backgroundColor: AppColors.primary,
                    ),
                    if (_cartCount > 0)
                      Positioned(
                        top: -2,
                        right: -4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE53935),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          child: Text(
                            _cartCount > 99 ? '99+' : _cartCount.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              height: 1,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            _buildNavItem(
              index: 3,
              icon: Icons.chat_bubble_outline,
              activeIcon: Icons.chat_bubble,
              label: 'Pesan',
            ),
            _buildNavItem(
              index: 4,
              icon: Icons.person_outline,
              activeIcon: Icons.person,
              label: 'Saya',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
  }) {
    final isActive = _currentIndex == index;
    return GestureDetector(
      onTap: () => _presenter.selectTab(index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 60,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              color: isActive ? AppColors.primary : AppColors.textGrey,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? AppColors.primary : AppColors.textGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

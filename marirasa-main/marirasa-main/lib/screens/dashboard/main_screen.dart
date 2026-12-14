import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/screens/dashboard/home_screen.dart';
import 'package:ui_marirasa/screens/orders/orders_screen.dart';
import 'package:ui_marirasa/screens/menu/menu_screen.dart';
import 'package:ui_marirasa/screens/reports/reports_screen.dart';
import 'package:ui_marirasa/screens/profile/profile_screen.dart';
import 'package:ui_marirasa/presenters/seller/main_presenter.dart';
import 'package:ui_marirasa/utils/auto_refresh_controller.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> implements SellerMainView {
  int _currentIndex = 0;
  int _ordersBadgeCount = 0;
  late final SellerMainPresenter _presenter;
  late final ValueNotifier<int> _activeTabNotifier;
  late final AutoRefreshController _autoRefresh;
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _activeTabNotifier = ValueNotifier<int>(_currentIndex);
    _autoRefresh = AutoRefreshController(
      interval: const Duration(seconds: 10),
      onRefresh: _onAutoRefresh,
    )..start();
    _presenter = SellerMainPresenter()..attachView(this);
    _screens = [
      HomeScreen(
        onNavigateToOrders: _presenter.openOrders,
        activeTabNotifier: _activeTabNotifier,
      ),
      OrdersScreen(activeTabNotifier: _activeTabNotifier),
      MenuScreen(activeTabNotifier: _activeTabNotifier),
      ReportsScreen(activeTabNotifier: _activeTabNotifier),
      ProfileScreen(activeTabNotifier: _activeTabNotifier),
    ];
    _presenter.initialize();
  }

  Future<void> _onAutoRefresh() async {
    if (_currentIndex == 0 || _currentIndex == 1) {
      await SellerRepository().refreshOrdersFromRemote();
    } else if (_currentIndex == 2) {
      await SellerRepository().refreshMenusFromRemote();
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
  void showSelectedTab(int index) {
    if (mounted) {
      setState(() => _currentIndex = index);
      _activeTabNotifier.value = index;
      _autoRefresh.setActive(index == 0 || index == 1 || index == 2);
      if (index == 0 || index == 1) {
        unawaited(_autoRefresh.triggerRefresh());
      }
    }
  }

  @override
  void updateOrdersBadge(int count) {
    if (mounted) setState(() => _ordersBadgeCount = count);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home,
                  label: 'Beranda',
                  isActive: _currentIndex == 0,
                  onTap: () {
                    _presenter.selectTab(0);
                  },
                ),
                _NavItem(
                  icon: Icons.receipt_long_outlined,
                  activeIcon: Icons.receipt_long,
                  label: 'Pesanan',
                  isActive: _currentIndex == 1,
                  onTap: () {
                    _presenter.selectTab(1);
                  },
                  badge: _ordersBadgeCount > 0 ? _ordersBadgeCount : null,
                ),
                _NavItem(
                  icon: Icons.restaurant_menu_outlined,
                  activeIcon: Icons.restaurant_menu,
                  label: 'Menu',
                  isActive: _currentIndex == 2,
                  onTap: () {
                    _presenter.selectTab(2);
                  },
                ),
                _NavItem(
                  icon: Icons.bar_chart_outlined,
                  activeIcon: Icons.bar_chart,
                  label: 'Laporan',
                  isActive: _currentIndex == 3,
                  onTap: () {
                    _presenter.selectTab(3);
                  },
                ),
                _NavItem(
                  icon: Icons.person_outline,
                  activeIcon: Icons.person,
                  label: 'Profil',
                  isActive: _currentIndex == 4,
                  onTap: () {
                    _presenter.selectTab(4);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final int? badge;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 60,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  isActive ? activeIcon : icon,
                  color: isActive ? AppColors.primary : AppColors.textGrey,
                  size: 24,
                ),
                if (badge != null)
                  Positioned(
                    top: -4,
                    right: -6,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '$badge',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                color: isActive ? AppColors.primary : AppColors.textGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

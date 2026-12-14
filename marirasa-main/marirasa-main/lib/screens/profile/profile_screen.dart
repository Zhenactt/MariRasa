import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/screens/auth/login_screen.dart';
import 'package:ui_marirasa/screens/profile/store_info_screen.dart';
import 'package:ui_marirasa/screens/profile/operating_hours_screen.dart';
import 'package:ui_marirasa/screens/profile/account_settings_screen.dart';
import 'package:ui_marirasa/widgets/app_image.dart';

import 'package:ui_marirasa/presenters/auth/logout_presenter.dart';
import 'package:ui_marirasa/models/models.dart';
import 'package:ui_marirasa/presenters/seller/store_profile_presenter.dart';

class ProfileScreen extends StatefulWidget {
  final ValueListenable<int>? activeTabNotifier;

  const ProfileScreen({super.key, this.activeTabNotifier});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    implements StoreProfileView, LogoutView {
  late final StoreProfilePresenter _presenter;
  late final LogoutPresenter _logoutPresenter;
  StoreProfileData? _profileData;

  @override
  void initState() {
    super.initState();
    _presenter = StoreProfilePresenter()..attachView(this);
    _logoutPresenter = LogoutPresenter()..attachView(this);
    _presenter.loadProfile();
    widget.activeTabNotifier?.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (widget.activeTabNotifier?.value == 4) {
      _presenter.refreshProfile();
    }
  }

  @override
  void dispose() {
    widget.activeTabNotifier?.removeListener(_onTabChanged);
    _presenter.detachView();
    _logoutPresenter.detachView();
    super.dispose();
  }

  @override
  void showProfileData(StoreProfileData data) {
    if (mounted) setState(() => _profileData = data);
  }

  @override
  void onSaveSuccess(String message) {}

  @override
  void onLogoutComplete() {
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final menuItems = [
      _MenuItem(
        icon: Icons.storefront_outlined,
        title: 'Informasi Toko',
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const StoreInfoScreen()),
          );
          _presenter.loadProfile();
        },
      ),
      _MenuItem(
        icon: Icons.access_time_outlined,
        title: 'Jam Operasional',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const OperatingHoursScreen()),
          );
        },
      ),
      _MenuItem(
        icon: Icons.manage_accounts_outlined,
        title: 'Pengaturan Akun',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AccountSettingsScreen()),
          );
        },
      ),
      _MenuItem(icon: Icons.help_outline, title: 'Pusat Bantuan', onTap: () {}),
      _MenuItem(
        icon: Icons.description_outlined,
        title: 'Syarat & Ketentuan',
        onTap: () {},
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Profil Toko',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.w700,
          ),
        ),
        leading: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            'MariRasa',
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ),
        leadingWidth: 90,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Icon(
              Icons.notifications_outlined,
              color: AppColors.textDark,
              size: 26,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => _presenter.refreshProfile(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Profile card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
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
                  ClipOval(
                    child: const AppImage(
                      pathOrUrl: 'assets/images/toko_avatar.png',
                      width: 64,
                      height: 64,
                      type: AppImageType.store,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              _profileData?.name ?? 'Tumbas Segar',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 17,
                                color: AppColors.textDark,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.verified,
                              color: AppColors.green,
                              size: 18,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'ID: ${SellerRepository().currentSellerId}',
                          style: const TextStyle(
                            color: AppColors.textGrey,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Mitra Toko',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Menu list
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Material(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: menuItems.asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    return Column(
                      children: [
                        ListTile(
                          leading: Icon(
                            item.icon,
                            color: AppColors.textDark,
                            size: 22,
                          ),
                          title: Text(
                            item.title,
                            style: const TextStyle(
                              fontSize: 15,
                              color: AppColors.textDark,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right,
                            color: AppColors.textGrey,
                            size: 20,
                          ),
                          onTap: item.onTap,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                        ),
                        if (index < menuItems.length - 1)
                          const Divider(height: 1, indent: 54),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Logout button
            OutlinedButton.icon(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    title: const Text(
                      'Keluar',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    content: const Text('Apakah Anda yakin ingin keluar?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text(
                          'Batal',
                          style: TextStyle(color: AppColors.textGrey),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: _logoutPresenter.logout,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                        ),
                        child: const Text('Keluar'),
                      ),
                    ],
                  ),
                );
              },
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
                minimumSize: const Size(double.infinity, 52),
              ),
              icon: const Icon(
                Icons.logout,
                color: AppColors.primary,
                size: 18,
              ),
              label: const Text(
                'Keluar',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Versi 1.2.4 (Build 88)',
              style: TextStyle(color: AppColors.textGrey, fontSize: 12),
            ),
            const SizedBox(height: 24),
          ],
          ),
        ),
      ),
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  _MenuItem({required this.icon, required this.title, required this.onTap});
}

import 'package:flutter/material.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/screens/auth/login_screen.dart';
import 'package:ui_marirasa/widgets/app_image.dart';
import 'package:ui_marirasa/presenters/auth/logout_presenter.dart';

class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen>
    implements LogoutView {
  late final LogoutPresenter _presenter;

  @override
  void initState() {
    super.initState();
    _presenter = LogoutPresenter()..attachView(this);
  }

  @override
  void dispose() {
    _presenter.detachView();
    super.dispose();
  }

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
    final items = [
      _AccountItem(
        icon: Icons.person_outline,
        title: 'Edit Profil',
        onTap: () {},
      ),
      _AccountItem(
        icon: Icons.shield_outlined,
        title: 'Keamanan Akun',
        iconColor: AppColors.primary,
        onTap: () {},
      ),
      _AccountItem(
        icon: Icons.location_on_outlined,
        title: 'Alamat Toko',
        iconColor: AppColors.primary,
        onTap: () {},
      ),
      _AccountItem(
        icon: Icons.payment_outlined,
        title: 'Metode Pembayaran',
        iconColor: AppColors.primary,
        onTap: () {},
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Pengaturan Akun',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Profile avatar
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Column(
                children: [
                  ClipOval(
                    child: const AppImage(
                      pathOrUrl: 'assets/images/toko_avatar.png',
                      width: 80,
                      height: 80,
                      type: AppImageType.store,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Tumbas Segar',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'ID: MP-123456',
                          style: TextStyle(
                            color: AppColors.textGrey,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        '• Verified Merchant',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Settings items
            Container(
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Column(
                children: items.asMap().entries.map((entry) {
                  final i = entry.key;
                  final item = entry.value;
                  return Column(
                    children: [
                      ListTile(
                        leading: Icon(
                          item.icon,
                          color: item.iconColor,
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
                      if (i < items.length - 1)
                        const Divider(height: 1, indent: 54),
                    ],
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 24),
            // Logout
            OutlinedButton.icon(
              onPressed: _presenter.logout,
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
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _AccountItem {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color iconColor;

  _AccountItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.iconColor = AppColors.textDark,
  });
}

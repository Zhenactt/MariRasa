import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:ui_marirasa/models/driver_models.dart';
import 'package:ui_marirasa/presenters/auth/logout_presenter.dart';
import 'package:ui_marirasa/presenters/driver/driver_profile_presenter.dart';
import 'package:ui_marirasa/screens/auth/login_screen.dart';
import 'package:ui_marirasa/screens/driver/driver_profile_edit_screen.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/widgets/app_image.dart';

class DriverProfileScreen extends StatefulWidget {
  final VoidCallback? onNavigateToOrders;
  final ValueListenable<int>? activeTabNotifier;

  const DriverProfileScreen({
    super.key,
    this.onNavigateToOrders,
    this.activeTabNotifier,
  });

  @override
  State<DriverProfileScreen> createState() => _DriverProfileScreenState();
}

class _DriverProfileScreenState extends State<DriverProfileScreen>
    implements DriverProfileView, LogoutView {
  late final DriverProfilePresenter _presenter;
  late final LogoutPresenter _logoutPresenter;
  DriverProfileData? _profile;

  @override
  void initState() {
    super.initState();
    _presenter = DriverProfilePresenter()..attachView(this);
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
  void showProfile(DriverProfileData profile) {
    if (mounted) {
      setState(() {
        _profile = profile;
      });
    }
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

  void _showInfoDialog(String title, String body) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        content: Text(body, style: const TextStyle(fontSize: 13, height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Tutup',
              style: TextStyle(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    final menuItems = [
      _DriverMenuItem(
        icon: Icons.badge_outlined,
        title: 'Informasi Kurir & Kendaraan',
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const DriverProfileEditScreen()),
          );
          _presenter.loadProfile();
        },
      ),
      _DriverMenuItem(
        icon: Icons.history,
        title: 'Riwayat Pengantaran',
        onTap: () => widget.onNavigateToOrders?.call(),
      ),
      _DriverMenuItem(
        icon: Icons.help_outline,
        title: 'Pusat Bantuan Kurir',
        onTap: () => _showInfoDialog(
          'Pusat Bantuan Kurir',
          'Butuh bantuan saat pengantaran? Hubungi CS Kurir MariRasa 24 jam di 0800-123-4567 atau gunakan fitur Chat Pelanggan di halaman detail order.',
        ),
      ),
      _DriverMenuItem(
        icon: Icons.description_outlined,
        title: 'Syarat & Ketentuan Kurir',
        onTap: () => _showInfoDialog(
          'Syarat & Ketentuan Kurir',
          '1. Pastikan kotak marinasi terjaga kebersihan dan suhunya selama perjalanan.\n2. Verifikasi pesanan bersama mitra toko sebelum mengambil order.\n3. Untuk pesanan Tunai/COD, pastikan nominal tagihan sesuai.',
        ),
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Profil Kurir',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.w700,
          ),
        ),
        leading: const Padding(
          padding: EdgeInsets.all(12),
          child: Text(
            'MariRasa',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ),
        leadingWidth: 90,
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _presenter.refreshProfile,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Driver identity card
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
                    child: AppImage(
                      pathOrUrl:
                          profile?.avatarPath ??
                          'assets/images/ahmad_kurir.png',
                      width: 64,
                      height: 64,
                      type: AppImageType.avatar,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                profile?.name ?? 'Ahmad Kurir',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 17,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                            if (profile?.isVerified ?? true) ...[
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.verified,
                                color: AppColors.green,
                                size: 18,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'ID: ${profile?.driverId ?? 'driver_001'}',
                          style: const TextStyle(
                            color: AppColors.textGrey,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${(profile?.rating ?? 4.9).toStringAsFixed(1)} ★ • ${profile?.completedDeliveries ?? 0} Pengantaran Selesai',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0F2F1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Kurir / Driver',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF00796B),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Vehicle info card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.two_wheeler,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${profile?.vehicleType ?? 'Motor'} • ${profile?.vehicleName ?? 'Honda Vario 125'}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Plat: ${profile?.plateNumber ?? 'DA 4892 BB'} • Area: ${profile?.serviceArea ?? 'Banjarbaru'}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textGrey,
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
            const SizedBox(height: 24),
          ],
          ),
        ),
      ),
    );
  }
}

class _DriverMenuItem {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  _DriverMenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
  });
}

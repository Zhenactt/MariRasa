import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:ui_marirasa/presenters/customer/customer_profile_presenter.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/screens/auth/welcome_screen.dart';
import 'package:ui_marirasa/utils/formatters.dart';
import 'package:ui_marirasa/widgets/app_image.dart';
import 'package:ui_marirasa/widgets/top_up_wallet_dialog.dart';

class CustomerProfileScreen extends StatefulWidget {
  final ValueListenable<int>? activeTabNotifier;

  const CustomerProfileScreen({super.key, this.activeTabNotifier});

  @override
  State<CustomerProfileScreen> createState() => _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends State<CustomerProfileScreen>
    implements CustomerProfileView {
  late final CustomerProfilePresenter _presenter;
  String _name = 'Pelanggan MariRasa';
  String _phone = '';
  double _balance = 0;
  int _coins = 0;

  @override
  void initState() {
    super.initState();
    _presenter = CustomerProfilePresenter()..attachView(this);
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
    super.dispose();
  }

  @override
  void showProfile({
    required String name,
    required String phone,
    required double balance,
    required int coins,
  }) {
    if (mounted) {
      setState(() {
        _name = name;
        _phone = phone;
        _balance = balance;
        _coins = coins;
      });
    }
  }

  @override
  void onLogout() {
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        leading: const Icon(
          Icons.location_on_outlined,
          color: AppColors.primary,
        ),
        title: const Text(
          'MariRasa',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(
              Icons.notifications_none,
              color: AppColors.primary,
              size: 24,
            ),
          ),
        ],
        elevation: 0.5,
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _presenter.refreshProfile,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User Avatar & Name
            Row(
              children: [
                Stack(
                  children: [
                    ClipOval(
                      child: AppImage(
                        pathOrUrl: 'assets/images/user_avatar.png',
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                        type: AppImageType.avatar,
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.edit,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _phone,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textGrey,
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
                          'Pelanggan',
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
            const SizedBox(height: 20),

            // Wallet & Coins row
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => showTopUpWalletDialog(
                      context,
                      currentBalance: _balance,
                      onTopUp: _presenter.topUpBalance,
                    ),
                    child: _buildBalanceCard(
                      icon: Icons.account_balance_wallet,
                      iconColor: AppColors.primary,
                      iconBg: AppColors.primaryLight.withValues(alpha: 0.3),
                      title: 'Dompet anda',
                      amount: 'Rp${formatPrice(_balance)}',
                      badgeLabel: '+ Isi Saldo',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildBalanceCard(
                    icon: Icons.monetization_on,
                    iconColor: const Color(0xFFFFB800),
                    iconBg: const Color(0xFFFFF7E0),
                    title: 'Koin anda',
                    amount: '$_coins',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Account settings list
            const Text(
              'Pengaturan Akun',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 12),
            Material(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              elevation: 1,
              child: Column(
                children: [
                  _buildSettingTile(
                    icon: Icons.location_on_outlined,
                    title: 'Alamat Saya',
                    onTap: () {},
                  ),
                  const Divider(
                    color: AppColors.divider,
                    height: 1,
                    indent: 54,
                  ),
                  _buildSettingTile(
                    icon: Icons.credit_card_outlined,
                    title: 'Metode Pembayaran',
                    onTap: () {},
                  ),
                  const Divider(
                    color: AppColors.divider,
                    height: 1,
                    indent: 54,
                  ),
                  _buildSettingTile(
                    icon: Icons.confirmation_number_outlined,
                    title: 'Voucher Saya',
                    badge: '3 Baru',
                    onTap: () {},
                  ),
                  const Divider(
                    color: AppColors.divider,
                    height: 1,
                    indent: 54,
                  ),
                  _buildSettingTile(
                    icon: Icons.help_outline,
                    title: 'Pusat Bantuan',
                    onTap: () {},
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Keluar button
            OutlinedButton.icon(
              onPressed: _presenter.logout,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.primary),
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              icon: const Icon(
                Icons.logout,
                color: AppColors.primary,
                size: 20,
              ),
              label: const Text(
                'Keluar',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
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

  Widget _buildBalanceCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String amount,
    String? badgeLabel,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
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
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              if (badgeLabel != null)
                Text(
                  badgeLabel,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(color: AppColors.textGrey, fontSize: 11),
          ),
          const SizedBox(height: 2),
          Text(
            amount,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    String? badge,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.textDark, size: 22),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.textDark,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badge != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                badge,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          const SizedBox(width: 4),
          const Icon(
            Icons.arrow_forward_ios,
            color: AppColors.textLight,
            size: 14,
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}

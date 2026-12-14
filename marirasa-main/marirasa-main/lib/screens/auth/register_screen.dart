import 'package:flutter/material.dart';
import 'package:ui_marirasa/presenters/auth/driver_register_presenter.dart';
import 'package:ui_marirasa/presenters/auth/register_presenter.dart';
import 'package:ui_marirasa/presenters/auth/seller_register_presenter.dart';
import 'package:ui_marirasa/screens/customer/customer_main_screen.dart';
import 'package:ui_marirasa/screens/dashboard/main_screen.dart';
import 'package:ui_marirasa/screens/driver/driver_main_screen.dart';
import 'package:ui_marirasa/widgets/auth_underline_field.dart';
import 'package:ui_marirasa/widgets/wave_header.dart';

class RegisterScreen extends StatefulWidget {
  final String initialRole;

  const RegisterScreen({super.key, this.initialRole = 'customer'});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    implements RegisterView, SellerRegisterView, DriverRegisterView {
  final _nameCtrl = TextEditingController();
  final _storeNameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _vehicleNameCtrl = TextEditingController();
  final _plateCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  final List<String> _vehicleTypes = const ['Motor', 'Mobil', 'Sepeda Listrik'];
  String _selectedVehicleType = 'Motor';
  late String _selectedRole;
  bool _isLoading = false;

  late final RegisterPresenter _customerPresenter;
  late final SellerRegisterPresenter _sellerPresenter;
  late final DriverRegisterPresenter _driverPresenter;

  @override
  void initState() {
    super.initState();
    _selectedRole = switch (widget.initialRole) {
      'seller' => 'seller',
      'driver' => 'driver',
      _ => 'customer',
    };
    _customerPresenter = RegisterPresenter()..attachView(this);
    _sellerPresenter = SellerRegisterPresenter()..attachView(this);
    _driverPresenter = DriverRegisterPresenter()..attachView(this);
  }

  @override
  void dispose() {
    _customerPresenter.detachView();
    _sellerPresenter.detachView();
    _driverPresenter.detachView();
    _nameCtrl.dispose();
    _storeNameCtrl.dispose();
    _addressCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _vehicleNameCtrl.dispose();
    _plateCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPassCtrl.dispose();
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
  void onRegisterSuccess() {
    if (!mounted) return;
    final Widget nextScreen = switch (_selectedRole) {
      'seller' => const MainScreen(),
      'driver' => const DriverMainScreen(),
      _ => const CustomerMainScreen(),
    };
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => nextScreen),
      (route) => false,
    );
  }

  @override
  void onRegisterError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFE94B64),
      ),
    );
  }

  void _onRegisterPressed() {
    if (_passwordCtrl.text.isNotEmpty &&
        _passwordCtrl.text != _confirmPassCtrl.text) {
      onRegisterError('Verifikasi Password tidak cocok');
      return;
    }
    switch (_selectedRole) {
      case 'seller':
        _sellerPresenter.registerSeller(
          storeName: _storeNameCtrl.text,
          ownerName: _nameCtrl.text,
          email: _emailCtrl.text,
          phone: _phoneCtrl.text,
          address: _addressCtrl.text,
          password: _passwordCtrl.text,
        );
      case 'driver':
        _driverPresenter.registerDriver(
          fullName: _nameCtrl.text,
          email: _emailCtrl.text,
          phone: _phoneCtrl.text,
          vehicleType: _selectedVehicleType,
          vehicleName: _vehicleNameCtrl.text,
          plateNumber: _plateCtrl.text,
          password: _passwordCtrl.text,
        );
      default:
        _customerPresenter.register(
          name: _nameCtrl.text,
          email: _emailCtrl.text,
          phone: _phoneCtrl.text,
          password: _passwordCtrl.text,
        );
    }
  }

  String get _submitLabel => switch (_selectedRole) {
    'seller' => 'Daftar sebagai Mitra Toko',
    'driver' => 'Daftar sebagai Kurir',
    _ => 'Daftar sebagai Pelanggan',
  };

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Topographic wave header with title overlaid at the bottom-left
              Stack(
                children: [
                  TopographicWaveHeader(
                    height: (screenWidth * (260 / 393)).clamp(170.0, 260.0),
                    imagePath: 'assets/images/register_wave.png',
                    fit: BoxFit.fill,
                  ),
                  Positioned(
                    left: 24,
                    bottom: 8,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Daftar',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF262626),
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: 75,
                          height: 3.5,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE94B64),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Form content
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pilih Peran Akun',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF262626),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _RoleChoiceCard(
                            label: 'Pelanggan',
                            icon: Icons.shopping_bag_outlined,
                            isSelected: _selectedRole == 'customer',
                            onTap: () =>
                                setState(() => _selectedRole = 'customer'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _RoleChoiceCard(
                            label: 'Mitra Toko',
                            icon: Icons.storefront_outlined,
                            isSelected: _selectedRole == 'seller',
                            onTap: () =>
                                setState(() => _selectedRole = 'seller'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _RoleChoiceCard(
                            label: 'Kurir',
                            icon: Icons.delivery_dining_outlined,
                            isSelected: _selectedRole == 'driver',
                            onTap: () =>
                                setState(() => _selectedRole = 'driver'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF5F6),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFFE94B64).withValues(alpha: 0.25),
                        ),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 16,
                            color: Color(0xFFE94B64),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Peran akun ditentukan saat pendaftaran dan tidak dapat diubah. Akun Pelanggan, Mitra Toko, dan Kurir saling terpisah.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF5A5A5A),
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    if (_selectedRole == 'seller') ...[
                      AuthUnderlineField(
                        label: 'Nama Toko / Dapur',
                        controller: _storeNameCtrl,
                        prefixIcon: Icons.storefront_outlined,
                        hintText: 'Contoh: Dapur Lauk Banjarmasin',
                      ),
                      const SizedBox(height: 18),
                    ],

                    AuthUnderlineField(
                      label: _selectedRole == 'seller'
                          ? 'Nama Pemilik'
                          : 'Nama Lengkap',
                      controller: _nameCtrl,
                      prefixIcon: Icons.person_outline,
                      hintText: _selectedRole == 'seller'
                          ? 'Masukkan nama pemilik toko'
                          : 'Masukkan nama lengkap Anda',
                    ),
                    const SizedBox(height: 18),

                    AuthUnderlineField(
                      label: 'Email',
                      controller: _emailCtrl,
                      prefixIcon: Icons.mail_outline,
                      hintText: 'nama@email.com',
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 18),

                    AuthUnderlineField(
                      label: _selectedRole == 'customer'
                          ? 'Nomor Telepon'
                          : 'Nomor WhatsApp / HP',
                      controller: _phoneCtrl,
                      prefixIcon: Icons.stay_current_portrait_outlined,
                      hintText: '081234567890',
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 18),

                    if (_selectedRole == 'seller') ...[
                      AuthUnderlineField(
                        label: 'Alamat Toko',
                        controller: _addressCtrl,
                        prefixIcon: Icons.location_on_outlined,
                        hintText: 'Jl. Karang Anyar 2, Banjarbaru',
                      ),
                      const SizedBox(height: 18),
                    ],

                    if (_selectedRole == 'driver') ...[
                      const Text(
                        'Jenis Kendaraan',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF4A4A4A),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: _vehicleTypes.map((type) {
                          final selected = _selectedVehicleType == type;
                          return ChoiceChip(
                            label: Text(type),
                            selected: selected,
                            selectedColor: const Color(0xFFE94B64),
                            backgroundColor: const Color(0xFFF6F6F6),
                            labelStyle: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : const Color(0xFF4A4A4A),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) =>
                                setState(() => _selectedVehicleType = type),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      AuthUnderlineField(
                        label: 'Merk & Tipe Kendaraan',
                        controller: _vehicleNameCtrl,
                        prefixIcon: Icons.two_wheeler_outlined,
                        hintText: 'Contoh: Honda Vario 125',
                      ),
                      const SizedBox(height: 18),
                      AuthUnderlineField(
                        label: 'Nomor Plat Kendaraan',
                        controller: _plateCtrl,
                        prefixIcon: Icons.pin_outlined,
                        hintText: 'Contoh: DA 4892 BB',
                      ),
                      const SizedBox(height: 18),
                    ],

                    AuthUnderlineField(
                      label: 'Password',
                      controller: _passwordCtrl,
                      prefixIcon: Icons.lock_outline,
                      hintText: 'Minimal 6 karakter',
                      isPassword: true,
                    ),
                    const SizedBox(height: 18),

                    AuthUnderlineField(
                      label: 'Verifikasi Password',
                      controller: _confirmPassCtrl,
                      prefixIcon: Icons.lock_outline,
                      hintText: 'Ulangi Password Anda',
                      isPassword: true,
                    ),
                    const SizedBox(height: 28),

                    // Register Button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _onRegisterPressed,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE94B64),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                _submitLabel,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Saya sudah punya Akun! Login
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Saya sudah punya Akun! ',
                          style: TextStyle(
                            color: Color(0xFF888888),
                            fontSize: 13,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: const Text(
                            'Login',
                            style: TextStyle(
                              color: Color(0xFFE94B64),
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleChoiceCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _RoleChoiceCard({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFE94B64) : const Color(0xFFF8F8F8),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFE94B64)
                : const Color(0xFFE2E2E2),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected ? Colors.white : const Color(0xFF666666),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : const Color(0xFF333333),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:ui_marirasa/models/driver_models.dart';
import 'package:ui_marirasa/presenters/driver/driver_profile_presenter.dart';
import 'package:ui_marirasa/theme/app_theme.dart';

class DriverProfileEditScreen extends StatefulWidget {
  const DriverProfileEditScreen({super.key});

  @override
  State<DriverProfileEditScreen> createState() =>
      _DriverProfileEditScreenState();
}

class _DriverProfileEditScreenState extends State<DriverProfileEditScreen>
    implements DriverProfileView {
  late final DriverProfilePresenter _presenter;
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _vehicleNameCtrl = TextEditingController();
  final _plateCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final List<String> _vehicleTypes = const ['Motor', 'Mobil', 'Sepeda Listrik'];
  String _vehicleType = 'Motor';
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _presenter = DriverProfilePresenter()..attachView(this);
    _presenter.loadProfile();
  }

  @override
  void dispose() {
    _presenter.detachView();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _vehicleNameCtrl.dispose();
    _plateCtrl.dispose();
    _areaCtrl.dispose();
    super.dispose();
  }

  @override
  void showProfile(DriverProfileData profile) {
    if (!mounted || _loaded) return;
    _loaded = true;
    setState(() {
      _nameCtrl.text = profile.name;
      _phoneCtrl.text = profile.phone;
      _vehicleType = _vehicleTypes.contains(profile.vehicleType)
          ? profile.vehicleType
          : 'Motor';
      _vehicleNameCtrl.text = profile.vehicleName;
      _plateCtrl.text = profile.plateNumber;
      _areaCtrl.text = profile.serviceArea;
    });
  }

  @override
  void onSaveSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.green),
    );
    Navigator.pop(context);
  }

  void _save() {
    if (_nameCtrl.text.trim().isEmpty ||
        _phoneCtrl.text.trim().isEmpty ||
        _vehicleNameCtrl.text.trim().isEmpty ||
        _plateCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mohon lengkapi semua data kurir & kendaraan'),
          backgroundColor: AppColors.primary,
        ),
      );
      return;
    }
    _presenter.updateProfile(
      name: _nameCtrl.text,
      phone: _phoneCtrl.text,
      vehicleType: _vehicleType,
      vehicleName: _vehicleNameCtrl.text,
      plateNumber: _plateCtrl.text,
      serviceArea: _areaCtrl.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(title: const Text('Informasi Kurir & Kendaraan')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Nama Kurir'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Nomor HP'),
            ),
            const SizedBox(height: 18),
            const Text(
              'Jenis Kendaraan',
              style: TextStyle(fontSize: 12, color: AppColors.textGrey),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _vehicleTypes.map((type) {
                final selected = _vehicleType == type;
                return ChoiceChip(
                  label: Text(type),
                  selected: selected,
                  selectedColor: AppColors.primaryLight.withValues(alpha: 0.45),
                  onSelected: (_) => setState(() => _vehicleType = type),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _vehicleNameCtrl,
              decoration: const InputDecoration(
                labelText: 'Merk & Tipe Kendaraan',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _plateCtrl,
              decoration: const InputDecoration(
                labelText: 'Nomor Plat Kendaraan',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _areaCtrl,
              decoration: const InputDecoration(
                labelText: 'Area Pengantaran Utama',
              ),
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: _save,
              child: const Text('Simpan Perubahan'),
            ),
          ],
        ),
      ),
    );
  }
}

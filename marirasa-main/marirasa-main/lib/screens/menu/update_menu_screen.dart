import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/models/models.dart';
import 'package:ui_marirasa/widgets/app_image.dart';
import 'package:ui_marirasa/presenters/seller/update_menu_presenter.dart';

class UpdateMenuScreen extends StatefulWidget {
  final MenuModel menu;
  const UpdateMenuScreen({super.key, required this.menu});

  @override
  State<UpdateMenuScreen> createState() => _UpdateMenuScreenState();
}

class _UpdateMenuScreenState extends State<UpdateMenuScreen>
    implements UpdateMenuView {
  late TextEditingController _nameCtrl;
  late TextEditingController _priceCtrl;
  late TextEditingController _descCtrl;
  late String _selectedCategory;
  late String _imagePath;
  late bool _isAvailable;
  bool _isLoading = false;
  bool _isPickingImage = false;
  late final UpdateMenuPresenter _presenter;

  final List<String> _categories = ['Makanan Utama', 'Minuman', 'Camilan'];

  @override
  void initState() {
    super.initState();
    _presenter = UpdateMenuPresenter()..attachView(this);
    _nameCtrl = TextEditingController(text: widget.menu.name);
    _priceCtrl = TextEditingController(
      text: widget.menu.price.toInt().toString(),
    );
    _descCtrl = TextEditingController(text: widget.menu.description);
    _selectedCategory = widget.menu.category;
    _imagePath = widget.menu.imagePath;
    _isAvailable = widget.menu.isAvailable;
  }

  @override
  void dispose() {
    _presenter.detachView();
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _descCtrl.dispose();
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
  void onUpdateSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.green),
    );
    Navigator.pop(context, true);
  }

  @override
  void onError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.primary),
    );
  }

  void _saveChanges() {
    _presenter.updateMenu(
      initialMenu: widget.menu,
      name: _nameCtrl.text,
      priceStr: _priceCtrl.text,
      category: _selectedCategory,
      description: _descCtrl.text,
      imagePath: _imagePath,
      isAvailable: _isAvailable,
    );
  }

  Future<void> _pickImage() async {
    if (_isPickingImage) return;
    setState(() => _isPickingImage = true);
    try {
      final pickedImage = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (pickedImage == null) return;

      final bytes = await pickedImage.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        onError('Ukuran foto maksimal 5MB');
        return;
      }
      final detectedMimeType = pickedImage.mimeType;
      final extension = pickedImage.name.split('.').last.toLowerCase();
      final mimeType = detectedMimeType?.startsWith('image/') == true
          ? detectedMimeType!
          : switch (extension) {
              'png' => 'image/png',
              'webp' => 'image/webp',
              'gif' => 'image/gif',
              _ => 'image/jpeg',
            };
      if (mounted) {
        setState(
          () => _imagePath = 'data:$mimeType;base64,${base64Encode(bytes)}',
        );
      }
    } catch (_) {
      onError('Foto tidak dapat dibuka. Coba pilih gambar lain.');
    } finally {
      if (mounted) setState(() => _isPickingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textDark),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Update Menu',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.w700,
            fontSize: 17,
          ),
        ),
        elevation: 0.5,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Foto menu dapat dipilih ulang dan pratinjau langsung ditampilkan.
            InkWell(
              onTap: _isLoading ? null : _pickImage,
              child: Stack(
                children: [
                  AppImage(
                    pathOrUrl: _imagePath,
                    width: double.infinity,
                    height: 220,
                    fit: BoxFit.cover,
                    type: AppImageType.food,
                  ),
                  Positioned(
                    bottom: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_isPickingImage)
                            const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          else
                            const Icon(
                              Icons.edit,
                              size: 16,
                              color: Colors.white,
                            ),
                          const SizedBox(width: 6),
                          Text(
                            _isPickingImage ? 'Memuat foto...' : 'Ganti Foto',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(left: 16, top: 6),
              child: Text(
                'Rekomendasi ukuran 1:1 atau 4:3, maksimal 2MB.',
                style: TextStyle(color: AppColors.textGrey, fontSize: 11),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name
                  _buildLabel('Nama Menu', required: true),
                  const SizedBox(height: 8),
                  _buildTextField(controller: _nameCtrl, hint: 'Nama menu'),
                  const SizedBox(height: 16),
                  // Price
                  _buildLabel('Harga', required: true),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.inputBorder),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(10),
                            bottomLeft: Radius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Rp',
                          style: TextStyle(color: AppColors.textGrey),
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: const BorderRadius.only(
                                topRight: Radius.circular(10),
                                bottomRight: Radius.circular(10),
                              ),
                              borderSide: const BorderSide(
                                color: AppColors.inputBorder,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: const BorderRadius.only(
                                topRight: Radius.circular(10),
                                bottomRight: Radius.circular(10),
                              ),
                              borderSide: const BorderSide(
                                color: AppColors.inputBorder,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: const BorderRadius.only(
                                topRight: Radius.circular(10),
                                bottomRight: Radius.circular(10),
                              ),
                              borderSide: const BorderSide(
                                color: AppColors.primary,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Category chips
                  _buildLabel('Kategori', required: true),
                  const SizedBox(height: 10),
                  Row(
                    children: _categories.map((cat) {
                      final isSelected = _selectedCategory == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedCategory = cat),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryLight.withValues(
                                      alpha: 0.3,
                                    )
                                  : AppColors.white,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.inputBorder,
                              ),
                            ),
                            child: Text(
                              cat,
                              style: TextStyle(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.textGrey,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  // Description
                  _buildLabel('Deskripsi Menu'),
                  const SizedBox(height: 8),
                  _buildTextField(
                    controller: _descCtrl,
                    hint: 'Deskripsi menu',
                    maxLines: 2,
                  ),
                  const SizedBox(height: 20),
                  // Availability toggle
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _isAvailable
                          ? AppColors.background
                          : AppColors.primaryLight.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: _isAvailable
                          ? null
                          : Border.all(
                              color: AppColors.primaryLight.withValues(
                                alpha: 0.6,
                              ),
                            ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Status Ketersediaan',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: AppColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _isAvailable
                                    ? 'Menu Tersedia'
                                    : 'Menu Tidak Tersedia',
                                style: TextStyle(
                                  color: _isAvailable
                                      ? AppColors.green
                                      : AppColors.primary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _isAvailable
                                    ? 'Pelanggan dapat memesan menu ini'
                                    : 'Menu ditandai tidak tersedia dan tidak dapat dipesan pelanggan',
                                style: const TextStyle(
                                  color: AppColors.textGrey,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _isAvailable,
                          onChanged: (val) =>
                              setState(() => _isAvailable = val),
                          activeThumbColor: AppColors.primary,
                          activeTrackColor: AppColors.primaryLight,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _saveChanges,
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text('Simpan Perubahan'),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text, {bool required = false}) {
    return Row(
      children: [
        Text(
          text,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: AppColors.textDark,
          ),
        ),
        if (required)
          const Text(
            ' *',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        hintText: hint,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
    );
  }
}

import 'package:ui_marirasa/data/auth_repository.dart';
import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class SellerRegisterView {
  void showLoading();
  void hideLoading();
  void onRegisterSuccess();
  void onRegisterError(String message);
}

class SellerRegisterPresenter extends BasePresenter<SellerRegisterView> {
  final AuthRepository _authRepo;

  SellerRegisterPresenter({AuthRepository? authRepo})
    : _authRepo = authRepo ?? AuthRepository();

  Future<void> registerSeller({
    required String storeName,
    required String ownerName,
    required String email,
    required String phone,
    required String address,
    required String password,
  }) async {
    if (storeName.trim().isEmpty) {
      view?.onRegisterError('Nama toko wajib diisi');
      return;
    }
    if (ownerName.trim().isEmpty) {
      view?.onRegisterError('Nama pemilik wajib diisi');
      return;
    }
    if (phone.trim().isEmpty) {
      view?.onRegisterError('Nomor telepon wajib diisi');
      return;
    }
    if (!email.trim().contains('@')) {
      view?.onRegisterError('Format email tidak valid');
      return;
    }
    if (address.trim().isEmpty) {
      view?.onRegisterError('Alamat toko wajib diisi');
      return;
    }
    if (password.length < 6) {
      view?.onRegisterError('Kata sandi minimal 6 karakter');
      return;
    }

    view?.showLoading();
    try {
      final success = await _authRepo.registerSeller(
        storeName: storeName.trim(),
        ownerName: ownerName.trim(),
        email: email.trim(),
        phone: phone.trim(),
        address: address.trim(),
        password: password,
      );
      if (success) {
        await CustomerRepository().initialize();
        final sellerRepository = SellerRepository();
        await sellerRepository.activateForCurrentSeller();
        final profile = sellerRepository.getStoreProfile();
        profile
          ..name = storeName.trim()
          ..description = 'Toko baru MariRasa'
          ..address = address.trim()
          ..phone = phone.trim()
          ..email = email.trim();
        await CustomerRepository().registerStoreForCurrentSeller(profile);
        await sellerRepository.updateStoreProfile(profile);
      }
      view?.hideLoading();
      if (success) {
        view?.onRegisterSuccess();
      } else {
        view?.onRegisterError(
          _authRepo.lastError ?? 'Pendaftaran mitra gagal',
        );
      }
    } catch (_) {
      view?.hideLoading();
      view?.onRegisterError('Terjadi kesalahan');
    }
  }
}

import 'package:ui_marirasa/data/auth_repository.dart';
import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class SellerLoginView {
  void showLoading();
  void hideLoading();
  void onLoginSuccess();
  void onLoginError(String message);
}

class SellerLoginPresenter extends BasePresenter<SellerLoginView> {
  final AuthRepository _authRepo;

  SellerLoginPresenter({AuthRepository? authRepo})
    : _authRepo = authRepo ?? AuthRepository();

  Future<void> login(String email, String password) async {
    if (email.trim().isEmpty) {
      view?.onLoginError('Email atau ID Mitra tidak boleh kosong');
      return;
    }
    if (password.trim().isEmpty) {
      view?.onLoginError('Kata sandi tidak boleh kosong');
      return;
    }

    view?.showLoading();
    try {
      final success = await _authRepo.loginSeller(
        email: email.trim(),
        password: password,
      );
      view?.hideLoading();
      if (success) {
        await CustomerRepository().initialize();
        final sellerRepository = SellerRepository();
        await sellerRepository.activateForCurrentSeller();
        await sellerRepository.ensureStoreForCurrentSeller();
        view?.onLoginSuccess();
      } else {
        view?.onLoginError(
          _authRepo.lastError ?? 'Email atau kata sandi salah',
        );
      }
    } catch (_) {
      view?.hideLoading();
      view?.onLoginError('Terjadi kesalahan koneksi');
    }
  }
}

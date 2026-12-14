import 'package:ui_marirasa/data/auth_repository.dart';
import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class DriverLoginView {
  void showLoading();
  void hideLoading();
  void onLoginSuccess();
  void onLoginError(String message);
}

class DriverLoginPresenter extends BasePresenter<DriverLoginView> {
  final AuthRepository _authRepo;

  DriverLoginPresenter({AuthRepository? authRepo})
    : _authRepo = authRepo ?? AuthRepository();

  Future<void> login(String email, String password) async {
    if (email.trim().isEmpty) {
      view?.onLoginError('Email atau No. HP tidak boleh kosong');
      return;
    }
    if (password.trim().isEmpty) {
      view?.onLoginError('Kata sandi tidak boleh kosong');
      return;
    }

    view?.showLoading();
    try {
      final success = await _authRepo.loginDriver(
        email: email.trim(),
        password: password,
      );
      view?.hideLoading();
      if (success) {
        await CustomerRepository().initialize();
        await DriverRepository().activateForCurrentDriver();
        view?.onLoginSuccess();
      } else {
        view?.onLoginError(
          _authRepo.lastError ?? 'Email, No. HP, atau kata sandi kurir salah',
        );
      }
    } catch (_) {
      view?.hideLoading();
      view?.onLoginError('Terjadi kesalahan koneksi');
    }
  }
}

import 'package:ui_marirasa/data/auth_repository.dart';
import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class LoginView {
  void showLoading();
  void hideLoading();
  void onLoginSuccess(String role);
  void onLoginError(String message);
}

class LoginPresenter extends BasePresenter<LoginView> {
  final AuthRepository _authRepo;

  LoginPresenter({AuthRepository? authRepo})
    : _authRepo = authRepo ?? AuthRepository();

  Future<void> login(String email, String password) async {
    if (email.trim().isEmpty) {
      view?.onLoginError('Email tidak boleh kosong');
      return;
    }
    if (password.trim().isEmpty) {
      view?.onLoginError('Password tidak boleh kosong');
      return;
    }
    if (password.length < 6) {
      view?.onLoginError('Password minimal 6 karakter');
      return;
    }

    view?.showLoading();
    try {
      final success = await _authRepo.loginCustomer(
        email: email.trim(),
        password: password,
      );
      view?.hideLoading();
      if (success) {
        await CustomerRepository().activateForCurrentUser();
        view?.onLoginSuccess('customer');
      } else {
        view?.onLoginError(
          _authRepo.lastError ?? 'Login gagal, periksa email & password',
        );
      }
    } catch (e) {
      view?.hideLoading();
      view?.onLoginError('Terjadi kesalahan koneksi');
    }
  }
}

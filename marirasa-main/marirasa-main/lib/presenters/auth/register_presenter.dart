import 'package:ui_marirasa/data/auth_repository.dart';
import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class RegisterView {
  void showLoading();
  void hideLoading();
  void onRegisterSuccess();
  void onRegisterError(String message);
}

class RegisterPresenter extends BasePresenter<RegisterView> {
  final AuthRepository _authRepo;

  RegisterPresenter({AuthRepository? authRepo})
    : _authRepo = authRepo ?? AuthRepository();

  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    if (name.trim().isEmpty) {
      view?.onRegisterError('Nama lengkap wajib diisi');
      return;
    }
    if (email.trim().isEmpty || !email.contains('@')) {
      view?.onRegisterError('Format email tidak valid');
      return;
    }
    if (phone.trim().isEmpty) {
      view?.onRegisterError('Nomor telepon wajib diisi');
      return;
    }
    if (password.length < 6) {
      view?.onRegisterError('Password minimal 6 karakter');
      return;
    }

    view?.showLoading();
    try {
      final success = await _authRepo.registerCustomer(
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        password: password,
      );
      view?.hideLoading();
      if (success) {
        await CustomerRepository().activateForCurrentUser();
        view?.onRegisterSuccess();
      } else {
        view?.onRegisterError(_authRepo.lastError ?? 'Pendaftaran gagal');
      }
    } catch (e) {
      view?.hideLoading();
      view?.onRegisterError('Terjadi kesalahan koneksi');
    }
  }
}

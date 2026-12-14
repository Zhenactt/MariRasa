import 'package:ui_marirasa/data/auth_repository.dart';
import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class DriverRegisterView {
  void showLoading();
  void hideLoading();
  void onRegisterSuccess();
  void onRegisterError(String message);
}

class DriverRegisterPresenter extends BasePresenter<DriverRegisterView> {
  final AuthRepository _authRepo;

  DriverRegisterPresenter({AuthRepository? authRepo})
    : _authRepo = authRepo ?? AuthRepository();

  Future<void> registerDriver({
    required String fullName,
    required String email,
    required String phone,
    required String vehicleType,
    required String vehicleName,
    required String plateNumber,
    required String password,
  }) async {
    if (fullName.trim().isEmpty) {
      view?.onRegisterError('Nama lengkap wajib diisi');
      return;
    }
    if (!email.trim().contains('@')) {
      view?.onRegisterError('Format email tidak valid');
      return;
    }
    if (phone.trim().isEmpty) {
      view?.onRegisterError('Nomor telepon wajib diisi');
      return;
    }
    if (vehicleName.trim().isEmpty) {
      view?.onRegisterError('Merk & tipe kendaraan wajib diisi');
      return;
    }
    if (plateNumber.trim().isEmpty) {
      view?.onRegisterError('Nomor plat kendaraan wajib diisi');
      return;
    }
    if (password.length < 6) {
      view?.onRegisterError('Kata sandi minimal 6 karakter');
      return;
    }

    view?.showLoading();
    try {
      final success = await _authRepo.registerDriver(
        fullName: fullName.trim(),
        email: email.trim(),
        phone: phone.trim(),
        vehicleType: vehicleType.trim(),
        vehicleName: vehicleName.trim(),
        plateNumber: plateNumber.trim().toUpperCase(),
        password: password,
      );
      if (success) {
        final user = _authRepo.currentUser;
        await CustomerRepository().initialize();
        if (user != null) {
          await DriverRepository().saveInitialDriverRegistration(
            driverId: user.id,
            name: fullName.trim(),
            email: email.trim(),
            phone: phone.trim(),
            vehicleType: vehicleType.trim(),
            vehicleName: vehicleName.trim(),
            plateNumber: plateNumber.trim().toUpperCase(),
          );
        }
        await DriverRepository().activateForCurrentDriver();
      }
      view?.hideLoading();
      if (success) {
        view?.onRegisterSuccess();
      } else {
        view?.onRegisterError(
          _authRepo.lastError ?? 'Pendaftaran kurir gagal',
        );
      }
    } catch (_) {
      view?.hideLoading();
      view?.onRegisterError('Terjadi kesalahan');
    }
  }
}

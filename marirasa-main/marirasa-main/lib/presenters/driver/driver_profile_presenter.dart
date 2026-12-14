import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/models/driver_models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class DriverProfileView {
  void showProfile(DriverProfileData profile);
  void onSaveSuccess(String message);
}

class DriverProfilePresenter extends BasePresenter<DriverProfileView> {
  final DriverRepository _driverRepo;

  DriverProfilePresenter({DriverRepository? driverRepo})
    : _driverRepo = driverRepo ?? DriverRepository() {
    _driverRepo.profileNotifier.addListener(_onProfileChanged);
  }

  void _onProfileChanged() => loadProfile();

  Future<void> loadProfile() async {
    await _driverRepo.initialize();
    final profile = _driverRepo.getDriverProfile();
    view?.showProfile(profile);
  }

  Future<void> refreshProfile() async {
    await _driverRepo.refreshFromRemote(force: true);
    final profile = _driverRepo.getDriverProfile();
    view?.showProfile(profile);
  }

  Future<void> updateProfile({
    required String name,
    required String phone,
    required String vehicleType,
    required String vehicleName,
    required String plateNumber,
    required String serviceArea,
  }) async {
    final current = _driverRepo.getDriverProfile();
    current
      ..name = name.trim()
      ..phone = phone.trim()
      ..vehicleType = vehicleType.trim()
      ..vehicleName = vehicleName.trim()
      ..plateNumber = plateNumber.trim().toUpperCase()
      ..serviceArea = serviceArea.trim();
    await _driverRepo.updateDriverProfile(current);
    view?.showProfile(current);
    view?.onSaveSuccess('Informasi kurir & kendaraan berhasil disimpan');
  }

  @override
  void detachView() {
    _driverRepo.profileNotifier.removeListener(_onProfileChanged);
    super.detachView();
  }
}

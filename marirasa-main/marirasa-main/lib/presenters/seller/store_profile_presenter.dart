import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/models/models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class StoreProfileView {
  void showProfileData(StoreProfileData data);
  void onSaveSuccess(String message);
}

class StoreProfilePresenter extends BasePresenter<StoreProfileView> {
  final SellerRepository _sellerRepo;

  StoreProfilePresenter({SellerRepository? sellerRepo})
    : _sellerRepo = sellerRepo ?? SellerRepository();

  void loadProfile() {
    final profile = _sellerRepo.getStoreProfile();
    view?.showProfileData(profile);
  }

  Future<void> refreshProfile() async {
    final profile = await _sellerRepo.refreshProfileFromRemote();
    view?.showProfileData(profile);
  }

  Future<void> updateStoreInfo({
    required String name,
    required String category,
    required String description,
    required String address,
    required String phone,
    required bool isHalal,
  }) async {
    final profile = _sellerRepo.getStoreProfile();
    profile.name = name;
    profile.category = category;
    profile.description = description;
    profile.address = address;
    profile.phone = phone;
    profile.isHalalCertified = isHalal;
    await _sellerRepo.updateStoreProfile(profile);
    view?.showProfileData(profile);
    view?.onSaveSuccess('Informasi toko berhasil disimpan');
  }

  Future<void> toggleStoreOpen(bool isOpen) async {
    final profile = _sellerRepo.getStoreProfile();
    profile.isOpen = isOpen;
    await _sellerRepo.updateStoreProfile(profile);
    view?.showProfileData(profile);
  }
}

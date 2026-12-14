import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/models/models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class AddMenuView {
  void showLoading();
  void hideLoading();
  void onSaveSuccess(String message);
  void onError(String message);
}

class AddMenuPresenter extends BasePresenter<AddMenuView> {
  final SellerRepository _sellerRepo;

  AddMenuPresenter({SellerRepository? sellerRepo})
      : _sellerRepo = sellerRepo ?? SellerRepository();

  Future<void> saveMenu({
    required String name,
    required String priceStr,
    required String category,
    required String description,
    required String imagePath,
    required int stock,
    required bool isAvailable,
  }) async {
    if (name.trim().isEmpty) {
      view?.onError('Nama menu wajib diisi');
      return;
    }
    final price = double.tryParse(priceStr.replaceAll('.', '').replaceAll(',', ''));
    if (price == null || price <= 0) {
      view?.onError('Harga tidak valid');
      return;
    }

    view?.showLoading();
    try {
      final newMenu = MenuModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name.trim(),
        price: price,
        category: category,
        description: description.trim(),
        imagePath: imagePath.isNotEmpty ? imagePath : 'assets/images/ayam_ketumbar.png',
        stock: stock,
        isAvailable: isAvailable,
      );
      await _sellerRepo.addMenu(newMenu);
      view?.hideLoading();
      view?.onSaveSuccess('Menu berhasil ditambahkan');
    } catch (_) {
      view?.hideLoading();
      view?.onError('Gagal menyimpan menu');
    }
  }
}


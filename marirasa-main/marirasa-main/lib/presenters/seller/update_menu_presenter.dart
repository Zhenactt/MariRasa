import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/models/models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class UpdateMenuView {
  void showLoading();
  void hideLoading();
  void onUpdateSuccess(String message);
  void onError(String message);
}

class UpdateMenuPresenter extends BasePresenter<UpdateMenuView> {
  final SellerRepository _sellerRepo;

  UpdateMenuPresenter({SellerRepository? sellerRepo})
    : _sellerRepo = sellerRepo ?? SellerRepository();

  Future<void> updateMenu({
    required MenuModel initialMenu,
    required String name,
    required String priceStr,
    required String category,
    required String description,
    required String imagePath,
    required bool isAvailable,
  }) async {
    if (name.trim().isEmpty) {
      view?.onError('Nama menu wajib diisi');
      return;
    }
    final price = double.tryParse(
      priceStr.replaceAll('.', '').replaceAll(',', ''),
    );
    if (price == null || price <= 0) {
      view?.onError('Harga tidak valid');
      return;
    }

    view?.showLoading();
    try {
      final updated = MenuModel(
        id: initialMenu.id,
        name: name.trim(),
        price: price,
        category: category,
        description: description.trim(),
        imagePath: imagePath,
        stock: initialMenu.stock,
        isAvailable: isAvailable,
        isFavorite: initialMenu.isFavorite,
        isPreOrder: initialMenu.isPreOrder,
        preOrderEta: initialMenu.preOrderEta,
      );
      await _sellerRepo.updateMenu(updated);
      view?.hideLoading();
      view?.onUpdateSuccess('Menu berhasil diperbarui');
    } catch (_) {
      view?.hideLoading();
      view?.onError('Gagal memperbarui menu');
    }
  }
}

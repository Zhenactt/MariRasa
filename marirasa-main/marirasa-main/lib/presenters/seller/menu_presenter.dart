import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/models/models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class MenuView {
  void showLoading();
  void hideLoading();
  void showMenus(List<MenuModel> menus);
  void showCategories(List<String> categories, String selectedCategory);
  void showMessage(String message);
}

class MenuPresenter extends BasePresenter<MenuView> {
  final SellerRepository _sellerRepo;
  final List<String> categories = ['Semua', 'Makanan Utama', 'Minuman', 'Camilan'];
  String selectedCategory = 'Semua';
  String searchQuery = '';

  MenuPresenter({SellerRepository? sellerRepo})
      : _sellerRepo = sellerRepo ?? SellerRepository();

  Future<void> loadMenus({bool showLoading = true}) async {
    if (showLoading) view?.showLoading();
    final menus = await _sellerRepo.getMenus(
      category: selectedCategory,
      query: searchQuery,
    );
    if (showLoading) view?.hideLoading();
    view?.showCategories(categories, selectedCategory);
    view?.showMenus(menus);
  }

  void onCategorySelected(String category) {
    selectedCategory = category;
    view?.showCategories(categories, selectedCategory);
    filterMenus();
  }

  void onSearchQueryChanged(String query) {
    searchQuery = query;
    filterMenus();
  }

  Future<void> filterMenus() async {
    final menus = await _sellerRepo.getMenus(
      category: selectedCategory,
      query: searchQuery,
    );
    view?.showMenus(menus);
  }

  Future<void> deleteMenu(String id) async {
    await _sellerRepo.deleteMenu(id);
    view?.showMessage('Menu berhasil dihapus');
    await filterMenus();
  }

  Future<void> toggleAvailability(String id) async {
    await _sellerRepo.toggleMenuAvailability(id);
    await filterMenus();
  }

  Future<void> toggleFavorite(String id) async {
    await _sellerRepo.toggleMenuFavorite(id);
    await filterMenus();
  }
}


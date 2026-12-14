import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class CustomerHomeView {
  void showWalletInfo(CustomerWalletInfo wallet);
  void showBanners(List<Map<String, dynamic>> banners, int currentIndex);
  void showDishes(List<Map<String, dynamic>> dishes);
  void showFeaturedStore(StoreModel store);
}

class CustomerHomePresenter extends BasePresenter<CustomerHomeView> {
  final CustomerRepository _customerRepo;
  int currentBannerIndex = 0;

  final List<Map<String, dynamic>> promoBanners = [
    {
      'title': 'Lauk Favorit\nHari Ini',
      'discount': 'Diskon s.d 50%',
      'image': 'assets/images/Carousell 1.png',
      'code': 'LAUK50',
      'description': 'Dapatkan potongan harga hingga 50% untuk semua menu marinasi favorit hari ini.',
      'minPurchase': 30000,
    },
    {
      'title': 'Menu Favorit\nMinggu Ini',
      'discount': 'Diskon s.d 50%',
      'image': 'assets/images/Carousell 2.png',
      'code': 'FAVORIT50',
      'description': 'Spesial minggu ini! Nikmati marinasi ayam & ikan lezat dengan harga hemat.',
      'minPurchase': 35000,
    },
    {
      'title': 'Spesial Pengguna\nBaru MariRasa',
      'discount': 'Gratis Ongkir',
      'image': 'assets/images/Carousell 1.png',
      'code': 'ONGKIRFREE',
      'description': 'Gratis ongkos kirim tanpa minimum transaksi khusus pemesanan lauk marinasi.',
      'minPurchase': 0,
    },
    {
      'title': 'Lauk Marinasi\nSiap Masak',
      'discount': 'Cashback 30%',
      'image': 'assets/images/Carousell 2.png',
      'code': 'SEGAR30',
      'description': 'Cashback koin MariRasa hingga 30% untuk belanja persediaan lauk marinasi keluarga.',
      'minPurchase': 40000,
    },
  ];

  final List<Map<String, dynamic>> dailyDishes = [
    {'title': 'Pilihan pelanggan', 'subtitle': 'Ada 321 restoran'},
    {'title': 'Marinasi ikan', 'subtitle': 'Ada 567 restoran'},
    {'title': 'Marinasi ayam', 'subtitle': 'Ada 510 restoran'},
    {'title': 'Marinasi daging', 'subtitle': 'Ada 218 restoran'},
  ];

  CustomerHomePresenter({CustomerRepository? customerRepo})
    : _customerRepo = customerRepo ?? CustomerRepository() {
    _customerRepo.walletNotifier.addListener(_onWalletChanged);
  }

  Future<void> loadHomeData() async {
    await _customerRepo.activateForCurrentUser();
    final wallet = _customerRepo.getWalletInfo();
    view?.showWalletInfo(wallet);
    view?.showBanners(promoBanners, currentBannerIndex);
    view?.showDishes(dailyDishes);
    final stores = await _customerRepo.getNearbyStores();
    if (stores.isNotEmpty) {
      view?.showFeaturedStore(stores.first);
    }
  }

  Future<bool> topUpBalance(double amount) => _customerRepo.topUpWallet(amount);

  void onBannerChanged(int index) {
    currentBannerIndex = index;
    view?.showBanners(promoBanners, currentBannerIndex);
  }

  void _onWalletChanged() =>
      view?.showWalletInfo(_customerRepo.getWalletInfo());

  @override
  void detachView() {
    _customerRepo.walletNotifier.removeListener(_onWalletChanged);
    super.detachView();
  }
}

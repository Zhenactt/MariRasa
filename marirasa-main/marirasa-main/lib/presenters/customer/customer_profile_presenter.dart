import 'package:ui_marirasa/data/auth_repository.dart';
import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class CustomerProfileView {
  void showProfile({
    required String name,
    required String phone,
    required double balance,
    required int coins,
  });
  void onLogout();
}

class CustomerProfilePresenter extends BasePresenter<CustomerProfileView> {
  final CustomerRepository _customerRepo;
  final AuthRepository _authRepo;

  CustomerProfilePresenter({
    CustomerRepository? customerRepo,
    AuthRepository? authRepo,
  }) : _customerRepo = customerRepo ?? CustomerRepository(),
       _authRepo = authRepo ?? AuthRepository() {
    _customerRepo.walletNotifier.addListener(_onWalletChanged);
  }

  void _onWalletChanged() {
    final wallet = _customerRepo.getWalletInfo();
    final user = _authRepo.currentUser;
    view?.showProfile(
      name: user?.name ?? 'Andi Ulin',
      phone: user?.phone ?? '+62 812-3456-7890',
      balance: wallet.balance,
      coins: wallet.coins,
    );
  }

  Future<void> loadProfile() async {
    await _customerRepo.activateForCurrentUser();
    _onWalletChanged();
  }

  Future<void> refreshProfile() async {
    await _customerRepo.activateForCurrentUser();
    await _customerRepo.syncWalletFromRemote();
    _onWalletChanged();
  }

  Future<bool> topUpBalance(double amount) => _customerRepo.topUpWallet(amount);

  Future<void> logout() async {
    await _authRepo.logout();
    view?.onLogout();
  }

  @override
  void detachView() {
    _customerRepo.walletNotifier.removeListener(_onWalletChanged);
    super.detachView();
  }
}

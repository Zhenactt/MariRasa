import 'package:ui_marirasa/data/auth_repository.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class LogoutView {
  void onLogoutComplete();
}

class LogoutPresenter extends BasePresenter<LogoutView> {
  final AuthRepository _authRepository;

  LogoutPresenter({AuthRepository? authRepository})
    : _authRepository = authRepository ?? AuthRepository();

  Future<void> logout() async {
    await _authRepository.logout();
    view?.onLogoutComplete();
  }
}

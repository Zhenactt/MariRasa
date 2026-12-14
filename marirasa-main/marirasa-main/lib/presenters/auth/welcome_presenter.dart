import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class WelcomeView {
  void openCustomerLogin();
}

class WelcomePresenter extends BasePresenter<WelcomeView> {
  void continueToLogin() => view?.openCustomerLogin();
}

import 'dart:async';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class OrderProcessingView {
  void onOrderSuccess();
}

class OrderProcessingPresenter extends BasePresenter<OrderProcessingView> {
  Timer? _timer;

  void startProcessingSimulation({Duration duration = const Duration(milliseconds: 2500)}) {
    _timer?.cancel();
    _timer = Timer(duration, () {
      view?.onOrderSuccess();
    });
  }

  void cancel() {
    _timer?.cancel();
  }
}


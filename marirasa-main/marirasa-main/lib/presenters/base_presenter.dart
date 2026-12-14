abstract class BasePresenter<V> {
  V? _view;

  void attachView(V view) {
    _view = view;
  }

  void detachView() {
    _view = null;
  }

  V? get view => _view;
  bool get isViewAttached => _view != null;
}


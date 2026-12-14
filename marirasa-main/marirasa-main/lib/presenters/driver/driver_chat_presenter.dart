import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/models/driver_models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class DriverChatView {
  void showLoading();
  void hideLoading();
  void showThreads(List<DriverChatThreadModel> threads);
}

class DriverChatPresenter extends BasePresenter<DriverChatView> {
  final DriverRepository _driverRepo;
  List<DriverChatThreadModel> _allThreads = [];
  String _currentQuery = '';

  DriverChatPresenter({DriverRepository? driverRepo})
    : _driverRepo = driverRepo ?? DriverRepository() {
    _driverRepo.chatNotifier.addListener(_onChanged);
    _driverRepo.deliveriesNotifier.addListener(_onChanged);
  }

  void _onChanged() => loadThreads(showLoading: false, syncRemote: false);

  Future<void> loadThreads({
    bool showLoading = true,
    bool syncRemote = false,
  }) async {
    if (showLoading) view?.showLoading();
    _allThreads = await _driverRepo.getChatThreads(syncRemote: syncRemote);
    if (showLoading) view?.hideLoading();
    searchThreads(_currentQuery);
  }

  void searchThreads(String query) {
    _currentQuery = query;
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) {
      view?.showThreads(_allThreads);
      return;
    }
    final filtered = _allThreads.where((t) {
      return t.customerName.toLowerCase().contains(trimmed) ||
          t.orderId.toLowerCase().contains(trimmed) ||
          t.storeName.toLowerCase().contains(trimmed) ||
          t.lastMessage.toLowerCase().contains(trimmed);
    }).toList();
    view?.showThreads(filtered);
  }

  Future<void> deleteThread(DriverChatThreadModel thread) async {
    await _driverRepo.deleteChatThread(thread.orderId);
  }

  Future<void> clearAllThreads() async {
    await _driverRepo.clearAllChatThreads();
  }

  @override
  void detachView() {
    _driverRepo.chatNotifier.removeListener(_onChanged);
    _driverRepo.deliveriesNotifier.removeListener(_onChanged);
    super.detachView();
  }
}

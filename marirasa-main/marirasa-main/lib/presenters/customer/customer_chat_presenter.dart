import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class CustomerChatView {
  void showLoading();
  void hideLoading();
  void showThreads(List<CustomerChatThreadModel> threads);
}

class CustomerChatPresenter extends BasePresenter<CustomerChatView> {
  final CustomerRepository _customerRepo;
  List<CustomerChatThreadModel> _allThreads = [];
  String _currentQuery = '';

  CustomerChatPresenter({CustomerRepository? customerRepo})
    : _customerRepo = customerRepo ?? CustomerRepository() {
    _customerRepo.chatsNotifier.addListener(_onChatsChanged);
  }

  void _onChatsChanged() => loadChats(showLoading: false, syncRemote: false);

  Future<void> loadChats({
    bool showLoading = true,
    bool syncRemote = false,
  }) async {
    if (showLoading) view?.showLoading();
    _allThreads = await _customerRepo.getChatThreads(syncRemote: syncRemote);
    if (showLoading) view?.hideLoading();
    searchChats(_currentQuery);
  }

  void searchChats(String query) {
    _currentQuery = query;
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) {
      view?.showThreads(_allThreads);
      return;
    }
    final filtered = _allThreads.where((c) {
      return c.contactName.toLowerCase().contains(trimmed) ||
          c.lastMessage.toLowerCase().contains(trimmed) ||
          (c.orderId?.toLowerCase().contains(trimmed) ?? false) ||
          (c.storeName?.toLowerCase().contains(trimmed) ?? false);
    }).toList();
    view?.showThreads(filtered);
  }

  Future<void> markThreadRead(CustomerChatThreadModel thread) async {
    await _customerRepo.markThreadRead(
      orderId: thread.orderId,
      chatId: thread.chatId,
    );
  }

  Future<void> deleteThread(CustomerChatThreadModel thread) async {
    await _customerRepo.deleteChatThread(
      orderId: thread.orderId,
      chatId: thread.chatId,
      threadKey: thread.threadKey,
    );
  }

  Future<void> clearAllThreads() async {
    await _customerRepo.clearAllChatThreads();
  }

  @override
  void detachView() {
    _customerRepo.chatsNotifier.removeListener(_onChatsChanged);
    super.detachView();
  }
}

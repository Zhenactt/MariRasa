import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:ui_marirasa/presenters/customer/customer_chat_presenter.dart';
import 'package:ui_marirasa/screens/customer/customer_chat_room_screen.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/widgets/app_image.dart';

class CustomerChatScreen extends StatefulWidget {
  final ValueListenable<int>? activeTabNotifier;

  const CustomerChatScreen({super.key, this.activeTabNotifier});

  @override
  State<CustomerChatScreen> createState() => _CustomerChatScreenState();
}

class _CustomerChatScreenState extends State<CustomerChatScreen>
    implements CustomerChatView {
  late final CustomerChatPresenter _presenter;
  List<CustomerChatThreadModel> _threads = [];
  bool _isLoading = false;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _presenter = CustomerChatPresenter()..attachView(this);
    _presenter.loadChats();
    widget.activeTabNotifier?.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (widget.activeTabNotifier?.value == 3) {
      _presenter.loadChats(showLoading: false, syncRemote: true);
    }
  }

  @override
  void dispose() {
    widget.activeTabNotifier?.removeListener(_onTabChanged);
    _presenter.detachView();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  void showLoading() {
    if (mounted) setState(() => _isLoading = true);
  }

  @override
  void hideLoading() {
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  void showThreads(List<CustomerChatThreadModel> threads) {
    if (mounted) setState(() => _threads = threads);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        title: const Text(
          'Pesan',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        actions: [
          if (_threads.isNotEmpty)
            PopupMenuButton<String>(
              key: const Key('customer_chat_menu'),
              icon: const Icon(Icons.more_vert, color: AppColors.primary),
              onSelected: (value) {
                if (value == 'clear_all') {
                  _confirmClearAllThreads();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem<String>(
                  value: 'clear_all',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_sweep_outlined,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Flexible(child: Text('Hapus Semua Riwayat')),
                    ],
                  ),
                ),
              ],
            ),
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(
              Icons.notifications_outlined,
              color: AppColors.primary,
              size: 26,
            ),
          ),
        ],
        elevation: 0.5,
      ),
      body: Column(
        children: [
          // Search input
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF0F0F0),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _searchCtrl,
                onChanged: _presenter.searchChats,
                decoration: const InputDecoration(
                  hintText: 'Cari kontak, kode order, atau pesan...',
                  hintStyle: TextStyle(color: AppColors.textGrey, fontSize: 13),
                  prefixIcon: Icon(Icons.search, color: AppColors.textGrey, size: 20),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ),
          ),

          // Messages list
          Expanded(
            child: _isLoading && _threads.isEmpty
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () => _presenter.loadChats(
                      showLoading: false,
                      syncRemote: true,
                    ),
                    child: _threads.isEmpty
                        ? LayoutBuilder(
                            builder: (context, constraints) =>
                                SingleChildScrollView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  child: SizedBox(
                                    height: constraints.maxHeight,
                                    child: const Center(
                                      child: Text(
                                        'Tidak ada pesan',
                                        style: TextStyle(
                                          color: AppColors.textGrey,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                          )
                        : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: _threads.length,
                            itemBuilder: (context, index) {
                              final thread = _threads[index];
                              return _buildThreadCard(context, thread);
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildThreadCard(
    BuildContext context,
    CustomerChatThreadModel thread,
  ) {
    final hasUnread = thread.unreadCount > 0;
    return GestureDetector(
      onTap: () => _openChatRoom(thread),
      onLongPress: () => _confirmDeleteThread(thread),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: hasUnread
              ? Border.all(color: AppColors.primary.withValues(alpha: 0.35))
              : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Avatar with badge
            Stack(
              clipBehavior: Clip.none,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(25),
                  child: AppImage(
                    pathOrUrl: thread.avatarPath.isNotEmpty
                        ? thread.avatarPath
                        : 'assets/images/profil_sistem.png',
                    width: 50,
                    height: 50,
                    fit: BoxFit.cover,
                    type: AppImageType.avatar,
                  ),
                ),
                if (thread.isMerchant)
                  Positioned(
                    bottom: -2,
                    right: -2,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: AppColors.green,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.storefront,
                        color: Colors.white,
                        size: 10,
                      ),
                    ),
                  ),
                if (thread.isCourier)
                  Positioned(
                    bottom: -2,
                    right: -2,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: AppColors.blue,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.two_wheeler,
                        color: Colors.white,
                        size: 10,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),

            // Contact & latest message preview
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          thread.contactName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        thread.lastTime,
                        style: const TextStyle(
                          color: AppColors.textLight,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  if (thread.orderId != null && thread.orderId!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      '#${thread.orderId}${thread.storeName != null && thread.storeName!.isNotEmpty ? ' • ${thread.storeName}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    thread.lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: hasUnread ? AppColors.textDark : AppColors.textGrey,
                      fontWeight: hasUnread ? FontWeight.w600 : FontWeight.normal,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),

            // Unread badge
            if (hasUnread) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${thread.unreadCount}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            PopupMenuButton<String>(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              icon: const Icon(
                Icons.more_vert,
                size: 18,
                color: AppColors.textGrey,
              ),
              onSelected: (value) {
                if (value == 'delete') {
                  _confirmDeleteThread(thread);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem<String>(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline,
                        color: AppColors.primary,
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Flexible(child: Text('Hapus riwayat kontak')),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteThread(CustomerChatThreadModel thread) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Riwayat Chat?'),
        content: Text(
          'Riwayat pesan dengan ${thread.contactName} akan dihapus dari daftar kontak Anda.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _presenter.deleteThread(thread);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Riwayat chat ${thread.contactName} dihapus'),
      ),
    );
  }

  Future<void> _confirmClearAllThreads() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Semua Riwayat Chat?'),
        content: const Text(
          'Semua riwayat kontak pesan Anda akan dihapus dari perangkat ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _presenter.clearAllThreads();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Semua riwayat chat berhasil dihapus')),
    );
  }

  void _openChatRoom(CustomerChatThreadModel thread) {
    _presenter.markThreadRead(thread);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerChatRoomScreen(
          contactName: thread.contactName,
          orderId: thread.orderId,
          avatarPath: thread.avatarPath,
          isCourier: thread.isCourier,
          isMerchant: thread.isMerchant,
          isPromo: thread.isPromo,
          driverId: thread.driverId,
          fallbackMessage: thread.lastMessage,
          fallbackTime: thread.lastTime,
          orderStatus: thread.orderStatus,
          storeName: thread.storeName,
        ),
      ),
    );
  }
}


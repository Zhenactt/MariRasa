import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:ui_marirasa/models/driver_models.dart';
import 'package:ui_marirasa/presenters/driver/driver_chat_presenter.dart';
import 'package:ui_marirasa/screens/driver/driver_chat_room_screen.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/widgets/app_image.dart';

class DriverChatScreen extends StatefulWidget {
  final ValueListenable<int>? activeTabNotifier;

  const DriverChatScreen({super.key, this.activeTabNotifier});

  @override
  State<DriverChatScreen> createState() => _DriverChatScreenState();
}

class _DriverChatScreenState extends State<DriverChatScreen>
    implements DriverChatView {
  late final DriverChatPresenter _presenter;
  final _searchCtrl = TextEditingController();
  List<DriverChatThreadModel> _threads = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _presenter = DriverChatPresenter()..attachView(this);
    _presenter.loadThreads();
    widget.activeTabNotifier?.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (widget.activeTabNotifier?.value == 2) {
      _presenter.loadThreads(showLoading: false, syncRemote: true);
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
  void showThreads(List<DriverChatThreadModel> threads) {
    if (mounted) setState(() => _threads = threads);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        leading: const Padding(
          padding: EdgeInsets.all(12),
          child: Text(
            'MariRasa',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ),
        leadingWidth: 90,
        title: const Text(
          'Pesan Kurir',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        actions: [
          if (_threads.isNotEmpty)
            PopupMenuButton<String>(
              key: const Key('driver_chat_menu'),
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
        ],
        elevation: 0.5,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.divider),
              ),
              child: TextField(
                controller: _searchCtrl,
                onChanged: _presenter.searchThreads,
                decoration: const InputDecoration(
                  hintText: 'Cari pelanggan, kode order, atau pesan...',
                  hintStyle: TextStyle(color: AppColors.textGrey, fontSize: 13),
                  prefixIcon: Icon(
                    Icons.search,
                    color: AppColors.textGrey,
                    size: 20,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: _isLoading && _threads.isEmpty
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () => _presenter.loadThreads(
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
                                    child: Center(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 32,
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: const [
                                            Icon(
                                              Icons.chat_bubble_outline,
                                              size: 56,
                                              color: AppColors.textLight,
                                            ),
                                            SizedBox(height: 12),
                                            Text(
                                              'Belum ada percakapan pelanggan',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textDark,
                                              ),
                                            ),
                                            SizedBox(height: 6),
                                            Text(
                                              'Ambil pesanan pengantaran untuk mulai berkomunikasi langsung dengan pelanggan.',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                color: AppColors.textGrey,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                          )
                        : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            itemCount: _threads.length,
                            itemBuilder: (context, index) =>
                                _buildThreadCard(_threads[index]),
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildThreadCard(DriverChatThreadModel thread) {
    final hasUnread = thread.unreadCount > 0;
    final hasMessages = thread.messageCount > 0;
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DriverChatRoomScreen(orderId: thread.orderId),
          ),
        );
      },
      onLongPress: () => _confirmDeleteThread(thread),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: hasUnread
              ? Border.all(color: AppColors.primary.withValues(alpha: 0.4))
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
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(25),
              child: const AppImage(
                pathOrUrl: 'assets/images/user_avatar.png',
                width: 48,
                height: 48,
                fit: BoxFit.cover,
                type: AppImageType.avatar,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          thread.customerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        thread.lastTime,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textGrey,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Text(
                        thread.orderId,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: thread.deliveryStatus == 'Selesai'
                              ? const Color(0xFFE8F5E9)
                              : const Color(0xFFFFF4E5),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          thread.deliveryStatus,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: thread.deliveryStatus == 'Selesai'
                                ? AppColors.green
                                : const Color(0xFFE65100),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          hasMessages
                              ? thread.lastMessage
                              : 'Belum ada pesan • Ketuk untuk chat pelanggan',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: hasUnread
                                ? FontWeight.w700
                                : FontWeight.normal,
                            color: hasMessages
                                ? AppColors.textDark
                                : AppColors.textGrey,
                          ),
                        ),
                      ),
                      if (hasUnread) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${thread.unreadCount}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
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

  Future<void> _confirmDeleteThread(DriverChatThreadModel thread) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Riwayat Chat?'),
        content: Text(
          'Riwayat pesan dengan ${thread.customerName} (${thread.orderId}) akan dihapus dari daftar kontak Anda.',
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
        content: Text('Riwayat chat ${thread.customerName} dihapus'),
      ),
    );
  }

  Future<void> _confirmClearAllThreads() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Semua Riwayat Chat?'),
        content: const Text(
          'Semua riwayat kontak pesan akan dihapus dari daftar Anda.',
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
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/utils/auto_refresh_controller.dart';
import 'package:ui_marirasa/widgets/app_image.dart';

class CustomerChatRoomScreen extends StatefulWidget {
  final String? orderId;
  final String contactName;
  final String avatarPath;
  final bool isCourier;
  final bool isMerchant;
  final bool isPromo;
  final String? driverId;
  final String? fallbackMessage;
  final String? fallbackTime;
  final String? orderStatus;
  final String? storeName;

  const CustomerChatRoomScreen({
    super.key,
    required this.contactName,
    this.orderId,
    this.avatarPath = 'assets/images/ahmad_kurir.png',
    this.isCourier = true,
    this.isMerchant = false,
    this.isPromo = false,
    this.driverId,
    this.fallbackMessage,
    this.fallbackTime,
    this.orderStatus,
    this.storeName,
  });

  @override
  State<CustomerChatRoomScreen> createState() => _CustomerChatRoomScreenState();
}

class _CustomerChatRoomScreenState extends State<CustomerChatRoomScreen> {
  final CustomerRepository _customerRepo = CustomerRepository();
  final DriverRepository _driverRepo = DriverRepository();
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  late final AutoRefreshController _autoRefresh;
  CustomerOrderModel? _order;
  late String _contactName;

  static const _quickReplies = [
    (label: 'Posisi di mana?', text: 'Halo kak, posisi kurir sedang di mana ya?'),
    (
      label: 'Taruh di pagar',
      text: 'Tolong taruh di depan pagar ya kak, terima kasih.',
    ),
    (label: 'Sudah di depan', text: 'Saya sudah menunggu di depan rumah kak.'),
    (label: 'Terima kasih', text: 'Baik kak, terima kasih banyak!'),
  ];

  @override
  void initState() {
    super.initState();
    _contactName = widget.contactName;
    _customerRepo.chatsNotifier.addListener(_onChatUpdated);
    _driverRepo.chatNotifier.addListener(_onChatUpdated);
    _autoRefresh = AutoRefreshController(
      interval: const Duration(seconds: 5),
      onRefresh: _refreshMessages,
    );
    if (widget.isCourier && widget.orderId != null && widget.orderId!.isNotEmpty) {
      _autoRefresh.start();
    }
    unawaited(_initRoom());
  }

  Future<void> _initRoom() async {
    await _customerRepo.markThreadRead(orderId: widget.orderId);
    if (widget.orderId != null && widget.orderId!.isNotEmpty) {
      final active = await _customerRepo.getActiveOrders(syncRemote: false);
      final history = await _customerRepo.getHistoryOrders(syncRemote: false);
      for (final o in [...active, ...history]) {
        if (o.orderId == widget.orderId) {
          _order = o;
          if (o.assignedDriverName != null && o.assignedDriverName!.isNotEmpty) {
            _contactName = o.assignedDriverName!;
          }
          break;
        }
      }
      await _refreshMessages();
    }
    if (mounted) setState(() {});
    _scrollToBottom();
  }

  Future<void> _refreshMessages() async {
    final orderId = widget.orderId;
    if (!widget.isCourier || orderId == null || orderId.isEmpty) return;
    await _customerRepo.getMessagesForOrder(orderId, syncRemote: true);
    await _customerRepo.markThreadRead(orderId: orderId);
    if (mounted) setState(() {});
  }

  void _onChatUpdated() {
    if (!mounted) return;
    if (widget.orderId != null && widget.orderId!.isNotEmpty) {
      unawaited(_customerRepo.markThreadRead(orderId: widget.orderId));
    }
    setState(() {});
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
      }
    });
  }

  @override
  void dispose() {
    _autoRefresh.dispose();
    _customerRepo.chatsNotifier.removeListener(_onChatUpdated);
    _driverRepo.chatNotifier.removeListener(_onChatUpdated);
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendMessage(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || !widget.isCourier) return;
    _msgCtrl.clear();
    await _customerRepo.addCustomerReply(
      recipientName: _contactName,
      message: text,
      isCourier: true,
      orderId: widget.orderId,
      driverId: widget.driverId,
    );
    _scrollToBottom();
  }

  List<Map<String, dynamic>> _currentMessages() {
    final orderId = widget.orderId;
    if (orderId != null && orderId.isNotEmpty) {
      final msgs = _customerRepo.getMessagesForOrderSync(orderId);
      if (msgs.isNotEmpty) return msgs;
    }
    if (widget.fallbackMessage != null && widget.fallbackMessage!.isNotEmpty) {
      return [
        {
          'sender': _contactName,
          'message': widget.fallbackMessage!.startsWith('Anda: ')
              ? widget.fallbackMessage!.substring(6)
              : widget.fallbackMessage!,
          'time': widget.fallbackTime ?? '',
          'isMine': widget.fallbackMessage!.startsWith('Anda: '),
        },
      ];
    }
    return const [];
  }

  String _subtitleText() {
    if (widget.orderId != null && widget.orderId!.isNotEmpty) {
      final status = _order?.status ?? widget.orderStatus;
      return status != null && status.isNotEmpty
          ? '#${widget.orderId} • $status'
          : '#${widget.orderId} • Kurir MariRasa';
    }
    if (widget.isMerchant) return 'Mitra Dapur MariRasa';
    if (widget.isPromo) return 'Info & Promo MariRasa';
    return 'Pesan MariRasa';
  }

  Future<void> _confirmDeleteChat() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Riwayat Chat?'),
        content: Text(
          'Semua pesan dalam riwayat chat dengan $_contactName akan dihapus.',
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
    final hasOrder = widget.orderId != null && widget.orderId!.isNotEmpty;
    await _customerRepo.deleteChatThread(
      orderId: widget.orderId,
      threadKey: hasOrder
          ? 'order:${widget.orderId}'
          : 'contact:${widget.contactName.trim().toLowerCase()}',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Riwayat chat $_contactName dihapus')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    final messages = _currentMessages();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0.5,
        titleSpacing: 0,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: AppImage(
                pathOrUrl: widget.avatarPath.isNotEmpty
                    ? widget.avatarPath
                    : 'assets/images/profil_sistem.png',
                width: 36,
                height: 36,
                fit: BoxFit.cover,
                type: AppImageType.avatar,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _contactName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  Text(
                    _subtitleText(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textGrey,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: AppColors.textDark),
            onSelected: (value) {
              if (value == 'delete') {
                _confirmDeleteChat();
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
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Flexible(child: Text('Hapus Riwayat Chat')),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (order != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.white,
                border: Border(
                  bottom: BorderSide(color: AppColors.divider, width: 0.8),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.storeName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          order.items,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      order.status,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _refreshMessages,
              child: messages.isEmpty
                  ? LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: SizedBox(
                          height: constraints.maxHeight,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 32),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.chat_outlined,
                                    size: 48,
                                    color: AppColors.textLight,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Mulai percakapan dengan $_contactName',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Pesan Anda hanya dikirimkan ke kurir yang menangani pesanan ini.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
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
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.all(16),
                      itemCount: messages.length,
                      itemBuilder: (context, idx) {
                        final msg = messages[idx];
                        final isMine = msg['isMine'] == true;
                        return Align(
                          alignment: isMine
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            constraints: BoxConstraints(
                              maxWidth: MediaQuery.of(context).size.width * 0.76,
                            ),
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: isMine
                                  ? AppColors.primary
                                  : AppColors.white,
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(14),
                                topRight: const Radius.circular(14),
                                bottomLeft: Radius.circular(isMine ? 14 : 4),
                                bottomRight: Radius.circular(isMine ? 4 : 14),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.04),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: isMine
                                  ? CrossAxisAlignment.end
                                  : CrossAxisAlignment.start,
                              children: [
                                Text(
                                  msg['message']?.toString() ?? '',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    height: 1.35,
                                    color: isMine
                                        ? Colors.white
                                        : AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  msg['time']?.toString() ?? '',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isMine
                                        ? Colors.white70
                                        : AppColors.textGrey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
          if (widget.isCourier)
            Container(
              color: AppColors.white,
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _quickReplies.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, idx) {
                        final chip = _quickReplies[idx];
                        return ActionChip(
                          label: Text(
                            chip.label,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          backgroundColor: AppColors.primaryLight.withValues(
                            alpha: 0.2,
                          ),
                          side: BorderSide(
                            color: AppColors.primary.withValues(alpha: 0.25),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          onPressed: () => _sendMessage(chip.text),
                        );
                      },
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: TextField(
                                controller: _msgCtrl,
                                textInputAction: TextInputAction.send,
                                onSubmitted: _sendMessage,
                                decoration: const InputDecoration(
                                  hintText: 'Tulis pesan ke kurir...',
                                  hintStyle: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textGrey,
                                  ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 11,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: AppColors.primary,
                            child: IconButton(
                              icon: const Icon(
                                Icons.send_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                              onPressed: () => _sendMessage(_msgCtrl.text),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            SafeArea(
              top: false,
              child: Container(
                width: double.infinity,
                color: AppColors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: const Text(
                  'Pesan informasi & pembaruan pesanan dari MariRasa.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.textGrey),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

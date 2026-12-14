import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/models/driver_models.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/utils/auto_refresh_controller.dart';
import 'package:ui_marirasa/utils/formatters.dart';
import 'package:ui_marirasa/widgets/app_image.dart';

class DriverChatRoomScreen extends StatefulWidget {
  final String orderId;

  const DriverChatRoomScreen({super.key, required this.orderId});

  @override
  State<DriverChatRoomScreen> createState() => _DriverChatRoomScreenState();
}

class _DriverChatRoomScreenState extends State<DriverChatRoomScreen> {
  final DriverRepository _driverRepo = DriverRepository();
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  late final AutoRefreshController _autoRefresh;
  DeliveryOrderModel? _delivery;

  static const _quickReplies = [
    (
      label: 'Menuju toko',
      text: 'Halo kak, saya menuju toko untuk mengambil pesanan.',
    ),
    (
      label: 'Sedang diantar',
      text: 'Pesanan sudah saya ambil dan sedang dalam perjalanan.',
    ),
    (
      label: 'Sudah sampai',
      text: 'Saya sudah sampai di depan alamat tujuan kak.',
    ),
    (
      label: 'Tanya patokan',
      text: 'Halo kak, boleh dibantu patokan alamat pengantarannya?',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _driverRepo.chatNotifier.addListener(_onChatUpdated);
    _autoRefresh = AutoRefreshController(
      interval: const Duration(seconds: 5),
      onRefresh: _refreshMessages,
    )..start();
    unawaited(_initRoom());
  }

  Future<void> _initRoom() async {
    final delivery = await _driverRepo.getDeliveryByOrderId(widget.orderId);
    await _refreshMessages();
    await _driverRepo.markOrderChatRead(widget.orderId);
    if (!mounted) return;
    setState(() => _delivery = delivery);
    _scrollToBottom();
  }

  Future<void> _refreshMessages() async {
    await _driverRepo.getMessagesForOrder(widget.orderId);
    if (mounted) setState(() {});
  }

  void _onChatUpdated() {
    _driverRepo.markOrderChatRead(widget.orderId);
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
    _driverRepo.chatNotifier.removeListener(_onChatUpdated);
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendMessage(String raw) async {
    final text = raw.trim();
    if (text.isEmpty) return;
    _msgCtrl.clear();
    await _driverRepo.sendQuickMessageToCustomer(
      orderId: widget.orderId,
      message: text,
    );
    _scrollToBottom();
  }

  Future<void> _confirmDeleteChat() async {
    final customerName = _delivery?.customerName ?? 'Pelanggan MariRasa';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Riwayat Chat?'),
        content: Text(
          'Semua pesan dalam riwayat chat dengan $customerName akan dihapus.',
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
    await _driverRepo.deleteChatThread(widget.orderId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Riwayat chat $customerName dihapus')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final delivery = _delivery;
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
              child: const AppImage(
                pathOrUrl: 'assets/images/user_avatar.png',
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
                    delivery?.customerName ?? 'Pelanggan MariRasa',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  Text(
                    delivery != null
                        ? '${delivery.orderId} • ${delivery.status}'
                        : widget.orderId,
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
          if (delivery != null)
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
                          '${delivery.storeName} → ${delivery.customerAddress}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          delivery.itemsSummary,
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
                      color: delivery.isCod
                          ? const Color(0xFFFFF4E5)
                          : const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      delivery.isCod
                          ? 'COD Rp${formatPrice(delivery.orderTotal)}'
                          : delivery.paymentMethod,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: delivery.isCod
                            ? const Color(0xFFE65100)
                            : AppColors.green,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ValueListenableBuilder<int>(
              valueListenable: _driverRepo.chatNotifier,
              builder: (context, _, _) {
                final messages = _driverRepo.getMessagesForOrderSync(
                  widget.orderId,
                );
                if (messages.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(
                            Icons.chat_outlined,
                            size: 48,
                            color: AppColors.textLight,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'Belum ada pesan untuk order ini',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Gunakan tombol cepat di bawah atau ketik pesan untuk menghubungi pelanggan.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textGrey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _refreshMessages,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.all(16),
                    itemCount: messages.length,
                    itemBuilder: (context, idx) {
                      final msg = messages[idx];
                      final isCourier = msg['isCourier'] == true;
                    return Align(
                      alignment: isCourier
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
                          color: isCourier
                              ? AppColors.primary
                              : AppColors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(14),
                            topRight: const Radius.circular(14),
                            bottomLeft: Radius.circular(isCourier ? 14 : 4),
                            bottomRight: Radius.circular(isCourier ? 4 : 14),
                          ),
                          border: isCourier
                              ? null
                              : Border.all(color: AppColors.divider),
                        ),
                        child: Column(
                          crossAxisAlignment: isCourier
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            if (!isCourier) ...[
                              Text(
                                msg['sender']?.toString() ?? 'Pelanggan',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 2),
                            ],
                            Text(
                              msg['message']?.toString() ?? '',
                              style: TextStyle(
                                fontSize: 13.5,
                                color: isCourier
                                    ? Colors.white
                                    : AppColors.textDark,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              msg['time']?.toString() ?? '',
                              style: TextStyle(
                                fontSize: 10,
                                color: isCourier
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
                );
              },
            ),
          ),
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
                      final item = _quickReplies[idx];
                      return ActionChip(
                        label: Text(
                          item.label,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                        backgroundColor: AppColors.primaryLight.withValues(
                          alpha: 0.18,
                        ),
                        side: BorderSide(
                          color: AppColors.primary.withValues(alpha: 0.35),
                        ),
                        onPressed: () => _sendMessage(item.text),
                      );
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 12, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: AppColors.divider),
                            ),
                            child: TextField(
                              controller: _msgCtrl,
                              textInputAction: TextInputAction.send,
                              onSubmitted: _sendMessage,
                              decoration: const InputDecoration(
                                hintText: 'Tulis pesan ke pelanggan...',
                                hintStyle: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textGrey,
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        CircleAvatar(
                          backgroundColor: AppColors.primary,
                          radius: 22,
                          child: IconButton(
                            icon: const Icon(
                              Icons.send,
                              color: Colors.white,
                              size: 18,
                            ),
                            tooltip: 'Kirim',
                            onPressed: () => _sendMessage(_msgCtrl.text),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

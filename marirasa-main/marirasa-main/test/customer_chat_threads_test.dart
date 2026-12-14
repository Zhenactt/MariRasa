import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_marirasa/data/auth_repository.dart';
import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/data/local_database.dart';
import 'package:ui_marirasa/data/local_database_backend.dart';
import 'package:ui_marirasa/data/model_codec.dart';
import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/screens/customer/customer_chat_room_screen.dart';
import 'package:ui_marirasa/screens/customer/customer_chat_screen.dart';

class _MemoryBackend implements LocalDatabaseBackend {
  final Map<String, String> _storage = {};

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> read(String key) async => _storage[key];

  @override
  Future<void> write(String key, String value) async {
    _storage[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _storage.remove(key);
  }
}

void main() {
  setUp(() async {
    LocalDatabase.instance.setBackendForTesting(_MemoryBackend());
    AuthRepository().resetForTesting();
    CustomerRepository().resetForTesting();
    SellerRepository().resetForTesting();
    DriverRepository().resetForTesting();

    await LocalDatabase.instance.initialize();
    await AuthRepository().initialize();
    await CustomerRepository().initialize();
    await SellerRepository().initialize();
    await DriverRepository().initialize();
  });

  group('Customer Chat Grouping & Chat Room', () {
    test(
      'multiple courier & customer messages on same order collapse into 1 contact thread',
      () async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();

        await CustomerRepository().addCourierChatMessage(
          sender: 'Ahmad Kurir (Kurir)',
          message: 'Halo kak, saya menuju toko.',
          targetCustomerId: 'usr_001',
          orderId: 'MR-908234',
          driverId: 'driver_001',
        );
        await CustomerRepository().addCustomerReply(
          recipientName: 'Mencari Kurir MariRasa... (Kurir)',
          message: 'Tolong taruh di pagar ya kak',
          isCourier: true,
          orderId: 'MR-908234',
          driverId: 'driver_001',
        );
        await CustomerRepository().addCourierChatMessage(
          sender: 'Ahmad Kurir (Kurir)',
          message: 'Siap kak, sudah dalam perjalanan.',
          targetCustomerId: 'usr_001',
          orderId: 'MR-908234',
          driverId: 'driver_001',
        );

        final threads = await CustomerRepository().getChatThreads();
        final orderThreads = threads
            .where((t) => t.orderId == 'MR-908234')
            .toList();
        expect(orderThreads, hasLength(1));
        expect(orderThreads.first.contactName, 'Ahmad Kurir');
        expect(
          orderThreads.first.lastMessage,
          'Siap kak, sudah dalam perjalanan.',
        );
        expect(orderThreads.first.unreadCount, 2);

        final messages = CustomerRepository().getMessagesForOrderSync(
          'MR-908234',
        );
        expect(messages, hasLength(3));
        expect(messages[0]['isMine'], isFalse);
        expect(messages[1]['isMine'], isTrue);
        expect(messages[2]['isMine'], isFalse);
      },
    );

    test(
      'legacy corrupted cards (customer own name & placeholder) collapse cleanly under courier name',
      () async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await LocalDatabase.instance.writeJson('customer.user.usr_001.chats', [
          ModelCodec.chatToJson(
            CustomerChatModel(
              id: 'm1',
              sender: 'Ahmad Kurir (Kurir)',
              message: 'Pesanan sudah saya ambil.',
              time: '15:12',
              avatarPath: 'assets/images/ahmad_kurir.png',
              isRead: false,
              isCourier: true,
              orderId: 'MR-908234',
            ),
          ),
          ModelCodec.chatToJson(
            CustomerChatModel(
              id: 'm2',
              sender: 'Andi Ulin',
              message: 'Anda: halo',
              time: '15:11',
              avatarPath: 'assets/images/ahmad_kurir.png',
              isRead: true,
              isCourier: true,
              orderId: 'MR-908234',
            ),
          ),
          ModelCodec.chatToJson(
            CustomerChatModel(
              id: 'm3',
              sender: 'Mencari Kurir MariRasa... (Kurir)',
              message: 'Anda: halo',
              time: 'Baru saja',
              avatarPath: 'assets/images/ahmad_kurir.png',
              isRead: true,
              isCourier: true,
              orderId: 'MR-908234',
            ),
          ),
        ]);

        CustomerRepository().resetForTesting();
        await CustomerRepository().initialize();

        final threads = await CustomerRepository().getChatThreads();
        final grouped = threads
            .where((t) => t.orderId == 'MR-908234')
            .toList();
        expect(grouped, hasLength(1));
        expect(grouped.first.contactName, 'Ahmad Kurir');
      },
    );

    test(
      'ModelCodec preserves assignedDriverName and assignedVehicleInfo on CustomerOrderModel',
      () {
        final decoded = ModelCodec.customerOrderFromJson({
          'orderId': 'MR-555',
          'storeName': 'Tumbas Segar',
          'items': '1x Ayam Ketumbar',
          'totalPrice': 35000,
          'status': 'Sedang Diantar',
          'orderTime': '15:00',
          'storeImagePath': 'assets/images/resto_banner.png',
          'assignedDriverName': 'Ahmad Kurir',
          'assignedVehicleInfo': 'Honda Vario 125 • DA 4892 BB',
        });

        expect(decoded.assignedDriverName, 'Ahmad Kurir');
        expect(decoded.assignedVehicleInfo, 'Honda Vario 125 • DA 4892 BB');
        final encoded = ModelCodec.customerOrderToJson(decoded);
        expect(encoded['assignedDriverName'], 'Ahmad Kurir');
      },
    );

    testWidgets(
      'CustomerChatScreen shows 1 contact card and opens CustomerChatRoomScreen with full bubbles',
      (tester) async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        await CustomerRepository().addCourierChatMessage(
          sender: 'Ahmad Kurir (Kurir)',
          message: 'Saya sudah di depan toko',
          targetCustomerId: 'usr_001',
          orderId: 'MR-908234',
          driverId: 'driver_001',
        );
        await CustomerRepository().addCourierChatMessage(
          sender: 'Ahmad Kurir (Kurir)',
          message: 'Pesanan sedang diantar',
          targetCustomerId: 'usr_001',
          orderId: 'MR-908234',
          driverId: 'driver_001',
        );

        await tester.pumpWidget(const MaterialApp(home: CustomerChatScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Ahmad Kurir'), findsOneWidget);
        expect(find.text('Pesanan sedang diantar'), findsOneWidget);
        expect(find.text('2'), findsOneWidget); // unread count badge

        await tester.tap(find.text('Ahmad Kurir'));
        await tester.pumpAndSettle();

        expect(find.byType(CustomerChatRoomScreen), findsOneWidget);
        expect(find.text('Saya sudah di depan toko'), findsOneWidget);
        expect(find.text('Pesanan sedang diantar'), findsOneWidget);

        await tester.enterText(
          find.byType(TextField),
          'Siap kak ditunggu di pagar',
        );
        await tester.tap(find.byIcon(Icons.send_rounded));
        await tester.pumpAndSettle();

        expect(find.text('Siap kak ditunggu di pagar'), findsOneWidget);

        // Returning to inbox still shows only 1 contact card with updated preview
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Ahmad Kurir'), findsOneWidget);
        expect(find.text('Anda: Siap kak ditunggu di pagar'), findsOneWidget);
      },
    );

    test(
      'CustomerRepository deleteChatThread and clearAllChatThreads persist deletion',
      () async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        await CustomerRepository().addCourierChatMessage(
          sender: 'Ahmad Kurir (Kurir)',
          message: 'Pesan kurir pertama',
          targetCustomerId: 'usr_001',
          orderId: 'MR-DEL-001',
          driverId: 'driver_001',
        );

        var threads = await CustomerRepository().getChatThreads();
        expect(threads.any((t) => t.orderId == 'MR-DEL-001'), isTrue);

        await CustomerRepository().deleteChatThread(orderId: 'MR-DEL-001');
        threads = await CustomerRepository().getChatThreads();
        expect(threads.any((t) => t.orderId == 'MR-DEL-001'), isFalse);
        expect(
          CustomerRepository().getMessagesForOrderSync('MR-DEL-001'),
          isEmpty,
        );
        expect(threads, isNotEmpty);

        await CustomerRepository().clearAllChatThreads();
        threads = await CustomerRepository().getChatThreads();
        expect(threads, isEmpty);
      },
    );

    test(
      'DriverRepository deleteChatThread hides thread and resurfaces on new incoming message',
      () async {
        await DriverRepository().initialize();
        final initialThreads = await DriverRepository().getChatThreads();
        expect(initialThreads, isNotEmpty);
        final targetOrderId = initialThreads.first.orderId;

        await DriverRepository().sendQuickMessageToCustomer(
          orderId: targetOrderId,
          message: 'Pesan lama kurir',
        );
        expect(
          DriverRepository().getMessagesForOrderSync(targetOrderId),
          hasLength(1),
        );

        await DriverRepository().deleteChatThread(targetOrderId);
        var threadsAfterDelete = await DriverRepository().getChatThreads();
        expect(
          threadsAfterDelete.any((t) => t.orderId == targetOrderId),
          isFalse,
        );
        expect(
          DriverRepository().getMessagesForOrderSync(targetOrderId),
          isEmpty,
        );

        await DriverRepository().addCustomerReplyForCourier(
          customerName: 'Andi Ulin',
          message: 'Halo mas ada tambahan catatan',
          orderId: targetOrderId,
          driverId: 'driver_001',
        );
        final threadsAfterNewReply = await DriverRepository().getChatThreads();
        expect(
          threadsAfterNewReply.any((t) => t.orderId == targetOrderId),
          isTrue,
        );
        final msgsAfterReply =
            DriverRepository().getMessagesForOrderSync(targetOrderId);
        expect(msgsAfterReply, hasLength(1));
        expect(msgsAfterReply.first['message'], 'Halo mas ada tambahan catatan');

        await DriverRepository().clearAllChatThreads();
        final threadsAfterClearAll = await DriverRepository().getChatThreads();
        expect(threadsAfterClearAll, isEmpty);
      },
    );

    testWidgets(
      'CustomerChatScreen deletes single contact and clears all chat history via confirmation dialogs',
      (tester) async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        await CustomerRepository().addCourierChatMessage(
          sender: 'Ahmad Kurir (Kurir)',
          message: 'Menuju alamat anda',
          targetCustomerId: 'usr_001',
          orderId: 'MR-UI-DEL-1',
          driverId: 'driver_001',
        );

        await tester.pumpWidget(const MaterialApp(home: CustomerChatScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Ahmad Kurir'), findsOneWidget);

        await tester.longPress(find.text('Ahmad Kurir'));
        await tester.pumpAndSettle();

        expect(find.text('Hapus Riwayat Chat?'), findsOneWidget);
        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();

        expect(find.text('Ahmad Kurir'), findsNothing);
        expect(
          find.text('Riwayat chat Ahmad Kurir dihapus'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('customer_chat_menu')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hapus Semua Riwayat'));
        await tester.pumpAndSettle();

        expect(find.text('Hapus Semua Riwayat Chat?'), findsOneWidget);
        await tester.tap(find.text('Hapus Semua'));
        await tester.pumpAndSettle();

        expect(find.text('Tidak ada pesan'), findsOneWidget);
      },
    );
  });
}

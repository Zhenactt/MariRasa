import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/models/driver_models.dart';
import 'package:ui_marirasa/models/models.dart';

class ModelCodec {
  static const Map<String, String> _legacyFoodImagePaths = {
    'assets/images/Bakmi Olio With Sambal Matah.png':
        'assets/images/ayam_bawang_putih.png',
    'assets/images/img-placeholder 1.png':
        'assets/images/ayam_terasi_daun_jeruk.png',
    'assets/images/img-placeholder 1-1.png': 'assets/images/pepes_patin.png',
  };

  /// Remaps retired placeholder asset paths in persisted storage to current food assets.
  static String normalizeFoodImagePath(String path) =>
      _legacyFoodImagePaths[path] ?? path;

  static Map<String, dynamic> menuToJson(MenuModel value) => {
    'id': value.id,
    'name': value.name,
    'price': value.price,
    'category': value.category,
    'description': value.description,
    'imagePath': value.imagePath,
    'stock': value.stock,
    'isAvailable': value.isAvailable,
    'isFavorite': value.isFavorite,
    'isPreOrder': value.isPreOrder,
    'preOrderEta': value.preOrderEta,
  };

  static MenuModel menuFromJson(Map<String, dynamic> json) => MenuModel(
    id: _string(json, 'id'),
    name: _string(json, 'name'),
    price: _double(json, 'price'),
    category: _string(json, 'category'),
    description: _string(json, 'description'),
    imagePath: normalizeFoodImagePath(_string(json, 'imagePath')),
    stock: _int(json, 'stock'),
    isAvailable: _bool(json, 'isAvailable', fallback: true),
    isFavorite: _bool(json, 'isFavorite'),
    isPreOrder: _bool(json, 'isPreOrder'),
    preOrderEta: _string(json, 'preOrderEta', fallback: 'PO 1-2 Hari'),
  );

  static Map<String, dynamic> orderItemToJson(OrderItem value) => {
    'name': value.name,
    'qty': value.qty,
    'size': value.size,
  };

  static OrderItem orderItemFromJson(Map<String, dynamic> json) => OrderItem(
    name: _string(json, 'name'),
    qty: _int(json, 'qty'),
    size: _string(json, 'size'),
  );

  static Map<String, dynamic> sellerOrderToJson(OrderModel value) => {
    'orderId': value.orderId,
    'storeId': value.storeId,
    if (value.customerId != null) 'customerId': value.customerId,
    'customerName': value.customerName,
    'customerPhone': value.customerPhone,
    'orderTime': value.orderTime,
    'orderType': value.orderType,
    'items': value.items.map(orderItemToJson).toList(),
    'totalPrice': value.totalPrice,
    'deliveryFee': value.deliveryFee,
    'status': value.status,
    'isPreOrder': value.isPreOrder,
    'createdAt': value.createdAt.toIso8601String(),
    'deliveryAddress': value.deliveryAddress,
    'paymentMethod': value.paymentMethod,
  };

  static OrderModel sellerOrderFromJson(Map<String, dynamic> json) =>
      OrderModel(
        orderId: _string(json, 'orderId'),
        storeId: _string(json, 'storeId', fallback: 's1'),
        customerId: json['customerId']?.toString(),
        customerName: _string(json, 'customerName'),
        customerPhone: _string(json, 'customerPhone'),
        orderTime: _string(json, 'orderTime'),
        orderType: _string(json, 'orderType'),
        items: _list(
          json,
          'items',
        ).map((item) => orderItemFromJson(_map(item))).toList(),
        totalPrice: _double(json, 'totalPrice'),
        deliveryFee: _double(json, 'deliveryFee'),
        status: _string(json, 'status'),
        isPreOrder: _bool(json, 'isPreOrder'),
        createdAt: DateTime.tryParse(_string(json, 'createdAt')),
        deliveryAddress: _string(json, 'deliveryAddress'),
        paymentMethod: _string(json, 'paymentMethod'),
      );

  static Map<String, dynamic> storeToJson(StoreModel value) => {
    'id': value.id,
    'sellerId': value.sellerId,
    'name': value.name,
    'subtitle': value.subtitle,
    'address': value.address,
    'rating': value.rating,
    'reviewsCount': value.reviewsCount,
    'startingPrice': value.startingPrice,
    'distanceKm': value.distanceKm,
    'deliveryTimeMinutes': value.deliveryTimeMinutes,
    'imagePath': value.imagePath,
    'tags': value.tags,
    'operatingHours': value.operatingHours,
    'isOpen': value.isOpen,
    'priceRange': value.priceRange,
    'menuVariations': value.menuVariations,
  };

  static StoreModel storeFromJson(Map<String, dynamic> json) => StoreModel(
    id: _string(json, 'id'),
    sellerId: switch (_string(json, 'id')) {
      's1' => 'seller_001',
      's2' => 'seller_lauk',
      's3' => 'seller_iwak',
      's4' => 'seller_mamang',
      _ => json['sellerId']?.toString(),
    },
    name: _string(json, 'name'),
    subtitle: _string(json, 'subtitle'),
    address: _string(json, 'address'),
    rating: _double(json, 'rating'),
    reviewsCount: _int(json, 'reviewsCount'),
    startingPrice: _string(json, 'startingPrice'),
    distanceKm: _double(json, 'distanceKm'),
    deliveryTimeMinutes: _int(json, 'deliveryTimeMinutes'),
    imagePath: normalizeFoodImagePath(_string(json, 'imagePath')),
    tags: _list(json, 'tags').map((item) => item.toString()).toList(),
    operatingHours: _string(json, 'operatingHours', fallback: '8AM-8PM'),
    isOpen: _bool(json, 'isOpen', fallback: true),
    priceRange: _string(json, 'priceRange', fallback: '49-890rb'),
    menuVariations: _int(json, 'menuVariations', fallback: 6),
  );

  static Map<String, dynamic> productToJson(ProductItemModel value) => {
    'id': value.id,
    'storeId': value.storeId,
    'name': value.name,
    'subtitle': value.subtitle,
    'price': value.price,
    'originalPrice': value.originalPrice,
    'imagePath': value.imagePath,
    'discountTag': value.discountTag,
    'isAvailable': value.isAvailable,
    'isPreOrder': value.isPreOrder,
    'stock': value.stock,
    'preOrderEta': value.preOrderEta,
  };

  static ProductItemModel productFromJson(Map<String, dynamic> json) =>
      ProductItemModel(
        id: _string(json, 'id'),
        storeId: _string(
          json,
          'storeId',
          fallback: switch (_string(json, 'id')) {
            'p5' => 's2',
            'p6' => 's3',
            'p7' => 's4',
            _ => 's1',
          },
        ),
        name: _string(json, 'name'),
        subtitle: _string(json, 'subtitle'),
        price: _double(json, 'price'),
        originalPrice: _nullableDouble(json['originalPrice']),
        imagePath: normalizeFoodImagePath(_string(json, 'imagePath')),
        discountTag: json['discountTag']?.toString(),
        isAvailable: _bool(json, 'isAvailable', fallback: true),
        isPreOrder: _bool(json, 'isPreOrder'),
        stock: _int(json, 'stock', fallback: 10),
        preOrderEta: _string(json, 'preOrderEta', fallback: '1-2 hari'),
      );

  static Map<String, dynamic> cartItemToJson(CartItemModel value) => {
    'product': productToJson(value.product),
    'quantity': value.quantity,
    'notes': value.notes,
  };

  static CartItemModel cartItemFromJson(Map<String, dynamic> json) {
    final rawProduct = json['product'];
    final product = rawProduct is Map
        ? productFromJson(Map<String, dynamic>.from(rawProduct))
        : ProductItemModel(
            id: _string(json, 'productId'),
            storeId: _string(json, 'storeId', fallback: 's1'),
            name: _string(json, 'name'),
            subtitle: '',
            price: _double(json, 'unitPrice'),
            imagePath: _string(
              json,
              'imagePath',
              fallback: 'assets/images/ayam_ketumbar.png',
            ),
          );
    return CartItemModel(
      product: product,
      quantity: _int(json, 'quantity', fallback: 1),
      notes: _string(json, 'notes'),
    );
  }

  static Map<String, dynamic> customerOrderToJson(CustomerOrderModel value) => {
    'orderId': value.orderId,
    'storeName': value.storeName,
    'items': value.items,
    'totalPrice': value.totalPrice,
    'status': value.status,
    'orderTime': value.orderTime,
    'storeImagePath': value.storeImagePath,
    'estimatedMinutes': value.estimatedMinutes,
    'isCompleted': value.isCompleted,
    'isPreOrder': value.isPreOrder,
    'orderItems': value.orderItems.map(cartItemToJson).toList(),
    'deliveryAddress': value.deliveryAddress,
    'paymentMethod': value.paymentMethod,
    'deliveryFee': value.deliveryFee,
    'createdAt': value.createdAt.toIso8601String(),
    if (value.store != null) 'store': storeToJson(value.store!),
    if (value.assignedDriverName != null)
      'assignedDriverName': value.assignedDriverName,
    if (value.assignedVehicleInfo != null)
      'assignedVehicleInfo': value.assignedVehicleInfo,
  };

  static CustomerOrderModel customerOrderFromJson(Map<String, dynamic> json) =>
      CustomerOrderModel(
        orderId: _string(json, 'orderId'),
        storeName: _string(json, 'storeName'),
        items: _string(json, 'items'),
        totalPrice: _double(json, 'totalPrice'),
        status: _string(json, 'status'),
        orderTime: _string(json, 'orderTime'),
        storeImagePath: normalizeFoodImagePath(_string(json, 'storeImagePath')),
        estimatedMinutes: _int(json, 'estimatedMinutes', fallback: 15),
        isCompleted: _bool(json, 'isCompleted'),
        isPreOrder: _bool(json, 'isPreOrder'),
        orderItems: _list(
          json,
          'orderItems',
        ).map((item) => cartItemFromJson(_map(item))).toList(),
        deliveryAddress: _string(json, 'deliveryAddress'),
        paymentMethod: _string(json, 'paymentMethod'),
        deliveryFee: _double(json, 'deliveryFee'),
        createdAt: DateTime.tryParse(_string(json, 'createdAt')),
        store: json['store'] == null
            ? null
            : storeFromJson(_map(json['store'])),
        assignedDriverName: json['assignedDriverName']?.toString(),
        assignedVehicleInfo: json['assignedVehicleInfo']?.toString(),
      );

  static Map<String, dynamic> chatToJson(CustomerChatModel value) => {
    'id': value.id,
    'sender': value.sender,
    'message': value.message,
    'time': value.time,
    'avatarPath': value.avatarPath,
    'isRead': value.isRead,
    'isMerchant': value.isMerchant,
    'isCourier': value.isCourier,
    'isPromo': value.isPromo,
    'orderId': ?value.orderId,
    'driverId': ?value.driverId,
  };

  static CustomerChatModel chatFromJson(Map<String, dynamic> json) =>
      CustomerChatModel(
        id: _string(json, 'id'),
        sender: _string(json, 'sender'),
        message: _string(json, 'message'),
        time: _string(json, 'time'),
        avatarPath: _string(json, 'avatarPath'),
        isRead: _bool(json, 'isRead', fallback: true),
        isMerchant: _bool(json, 'isMerchant'),
        isCourier: _bool(json, 'isCourier'),
        isPromo: _bool(json, 'isPromo'),
        orderId: json['orderId']?.toString(),
        driverId: json['driverId']?.toString(),
      );

  static Map<String, dynamic> driverProfileToJson(DriverProfileData value) => {
    'driverId': value.driverId,
    'name': value.name,
    'email': value.email,
    'phone': value.phone,
    'vehicleType': value.vehicleType,
    'vehicleName': value.vehicleName,
    'plateNumber': value.plateNumber,
    'serviceArea': value.serviceArea,
    'rating': value.rating,
    'completedDeliveries': value.completedDeliveries,
    'isOnline': value.isOnline,
    'isVerified': value.isVerified,
    'avatarPath': value.avatarPath,
  };

  static DriverProfileData driverProfileFromJson(Map<String, dynamic> json) =>
      DriverProfileData(
        driverId: _string(json, 'driverId', fallback: 'driver_001'),
        name: _string(json, 'name', fallback: 'Kurir MariRasa'),
        email: _string(json, 'email'),
        phone: _string(json, 'phone'),
        vehicleType: _string(json, 'vehicleType', fallback: 'Motor'),
        vehicleName: _string(json, 'vehicleName', fallback: 'Motor Operasional'),
        plateNumber: _string(json, 'plateNumber'),
        serviceArea: _string(
          json,
          'serviceArea',
          fallback: 'Banjarbaru & Sekitarnya',
        ),
        rating: json['rating'] == null ? 4.9 : _double(json, 'rating'),
        completedDeliveries: _int(json, 'completedDeliveries'),
        isOnline: _bool(json, 'isOnline', fallback: true),
        isVerified: _bool(json, 'isVerified', fallback: true),
        avatarPath: _string(
          json,
          'avatarPath',
          fallback: 'assets/images/ahmad_kurir.png',
        ),
      );

  static Map<String, dynamic> deliveryOrderToJson(DeliveryOrderModel value) => {
    'orderId': value.orderId,
    'storeId': value.storeId,
    'storeName': value.storeName,
    'storeAddress': value.storeAddress,
    if (value.customerId != null) 'customerId': value.customerId,
    'customerName': value.customerName,
    'customerAddress': value.customerAddress,
    'customerPhone': value.customerPhone,
    'itemsSummary': value.itemsSummary,
    'items': value.items.map(orderItemToJson).toList(),
    'orderTotal': value.orderTotal,
    'deliveryFee': value.deliveryFee,
    'paymentMethod': value.paymentMethod,
    'distanceKm': value.distanceKm,
    'estimatedMinutes': value.estimatedMinutes,
    'status': value.status,
    'assignedDriverId': value.assignedDriverId,
    'assignedDriverName': value.assignedDriverName,
    'assignedVehicleInfo': value.assignedVehicleInfo,
    'isPreOrder': value.isPreOrder,
    'orderTime': value.orderTime,
    'deliveryNote': value.deliveryNote,
    'createdAt': value.createdAt.toIso8601String(),
    if (value.completedAt != null)
      'completedAt': value.completedAt!.toIso8601String(),
  };

  static DeliveryOrderModel deliveryOrderFromJson(Map<String, dynamic> json) =>
      DeliveryOrderModel(
        orderId: _string(json, 'orderId'),
        storeId: _string(json, 'storeId', fallback: 's1'),
        storeName: _string(json, 'storeName'),
        storeAddress: _string(json, 'storeAddress'),
        customerId: json['customerId']?.toString(),
        customerName: _string(json, 'customerName'),
        customerAddress: _string(json, 'customerAddress'),
        customerPhone: _string(
          json,
          'customerPhone',
          fallback: '0812-3456-7890',
        ),
        itemsSummary: _string(json, 'itemsSummary'),
        items: _list(
          json,
          'items',
        ).map((item) => orderItemFromJson(_map(item))).toList(),
        orderTotal: _double(json, 'orderTotal'),
        deliveryFee: _double(json, 'deliveryFee'),
        paymentMethod: _string(json, 'paymentMethod', fallback: 'Saldoku'),
        distanceKm: json['distanceKm'] == null
            ? 2.5
            : _double(json, 'distanceKm'),
        estimatedMinutes: _int(json, 'estimatedMinutes', fallback: 15),
        status: _string(json, 'status', fallback: 'Menunggu Kurir'),
        assignedDriverId: json['assignedDriverId']?.toString(),
        assignedDriverName: json['assignedDriverName']?.toString(),
        assignedVehicleInfo: json['assignedVehicleInfo']?.toString(),
        isPreOrder: _bool(json, 'isPreOrder'),
        orderTime: _string(json, 'orderTime'),
        deliveryNote: _string(json, 'deliveryNote'),
        createdAt: DateTime.tryParse(_string(json, 'createdAt')),
        completedAt: json['completedAt'] == null
            ? null
            : DateTime.tryParse(json['completedAt'].toString()),
      );

  static Map<String, dynamic> driverTransactionToJson(
    DriverTransactionModel value,
  ) => {
    'id': value.id,
    'title': value.title,
    'subtitle': value.subtitle,
    'amount': value.amount,
    'isWithdrawal': value.isWithdrawal,
    'createdAt': value.createdAt.toIso8601String(),
  };

  static DriverTransactionModel driverTransactionFromJson(
    Map<String, dynamic> json,
  ) => DriverTransactionModel(
    id: _string(json, 'id'),
    title: _string(json, 'title'),
    subtitle: _string(json, 'subtitle'),
    amount: _double(json, 'amount'),
    isWithdrawal: _bool(json, 'isWithdrawal'),
    createdAt: DateTime.tryParse(_string(json, 'createdAt')),
  );

  static Map<String, dynamic> _map(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  static List<dynamic> _list(Map<String, dynamic> json, String key) =>
      (json[key] as List?) ?? const [];

  static String _string(
    Map<String, dynamic> json,
    String key, {
    String fallback = '',
  }) => json[key]?.toString() ?? fallback;

  static int _int(Map<String, dynamic> json, String key, {int fallback = 0}) =>
      (json[key] as num?)?.toInt() ?? fallback;

  static double _double(Map<String, dynamic> json, String key) =>
      (json[key] as num?)?.toDouble() ?? 0;

  static double? _nullableDouble(Object? value) => (value as num?)?.toDouble();

  static bool _bool(
    Map<String, dynamic> json,
    String key, {
    bool fallback = false,
  }) => json[key] as bool? ?? fallback;
}

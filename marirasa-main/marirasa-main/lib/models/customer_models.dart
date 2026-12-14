class StoreModel {
  final String id;
  final String? sellerId;
  final String name;
  final String subtitle;
  final String address;
  final double rating;
  final int reviewsCount;
  final String startingPrice;
  final double distanceKm;
  final int deliveryTimeMinutes;
  final String imagePath;
  final List<String> tags;
  final String operatingHours;
  final bool isOpen;
  final String priceRange;
  final int menuVariations;

  StoreModel({
    required this.id,
    this.sellerId,
    required this.name,
    required this.subtitle,
    required this.address,
    required this.rating,
    required this.reviewsCount,
    required this.startingPrice,
    required this.distanceKm,
    required this.deliveryTimeMinutes,
    required this.imagePath,
    required this.tags,
    this.operatingHours = '8AM-8PM',
    this.isOpen = true,
    this.priceRange = '49-890rb',
    this.menuVariations = 6,
  });
}

class ProductItemModel {
  final String id;
  final String storeId;
  final String name;
  final String subtitle;
  final double price;
  final double? originalPrice;
  final String imagePath;
  final String? discountTag;
  final bool isAvailable;
  final bool isPreOrder;
  final int stock;
  final String preOrderEta;
  int quantity;
  String notes;

  ProductItemModel({
    required this.id,
    this.storeId = 's1',
    required this.name,
    required this.subtitle,
    required this.price,
    this.originalPrice,
    required this.imagePath,
    this.discountTag,
    this.isAvailable = true,
    this.isPreOrder = false,
    this.stock = 10,
    this.preOrderEta = '1-2 hari',
    this.quantity = 0,
    this.notes = '',
  });

  bool get isReady => isAvailable && !isPreOrder && stock > 0;
  String get stockBadgeText => !isAvailable
      ? 'Tidak Tersedia'
      : (isPreOrder ? 'Pre-Order' : 'Ready ($stock)');

  ProductItemModel copyWith({
    int? stock,
    bool? isAvailable,
    int? quantity,
    String? notes,
  }) => ProductItemModel(
    id: id,
    storeId: storeId,
    name: name,
    subtitle: subtitle,
    price: price,
    originalPrice: originalPrice,
    imagePath: imagePath,
    discountTag: discountTag,
    isAvailable: isAvailable ?? this.isAvailable,
    isPreOrder: isPreOrder,
    stock: stock ?? this.stock,
    preOrderEta: preOrderEta,
    quantity: quantity ?? this.quantity,
    notes: notes ?? this.notes,
  );
}

class CustomerChatModel {
  final String id;
  final String sender;
  final String message;
  final String time;
  final String avatarPath;
  final bool isRead;
  final bool isMerchant;
  final bool isCourier;
  final bool isPromo;
  final String? orderId;
  final String? driverId;

  CustomerChatModel({
    required this.id,
    required this.sender,
    required this.message,
    required this.time,
    required this.avatarPath,
    this.isRead = true,
    this.isMerchant = false,
    this.isCourier = false,
    this.isPromo = false,
    this.orderId,
    this.driverId,
  });
}

class CustomerChatThreadModel {
  final String threadKey;
  final String contactName;
  final String lastMessage;
  final String lastTime;
  final String avatarPath;
  final int unreadCount;
  final bool isMerchant;
  final bool isCourier;
  final bool isPromo;
  final String? orderId;
  final String? driverId;
  final String? chatId;
  final String? orderStatus;
  final String? storeName;

  const CustomerChatThreadModel({
    required this.threadKey,
    required this.contactName,
    required this.lastMessage,
    required this.lastTime,
    required this.avatarPath,
    this.unreadCount = 0,
    this.isMerchant = false,
    this.isCourier = false,
    this.isPromo = false,
    this.orderId,
    this.driverId,
    this.chatId,
    this.orderStatus,
    this.storeName,
  });
}

class CustomerWalletInfo {
  final double balance;
  final int coins;
  final int vouchersCount;

  const CustomerWalletInfo({
    required this.balance,
    required this.coins,
    required this.vouchersCount,
  });
}

// --- Customer Mock Data with Local Assets ---

final List<StoreModel> mockStores = [
  StoreModel(
    id: 's1',
    sellerId: 'seller_001',
    name: 'Tumbas Segar',
    subtitle: 'Aneka marinasi segar',
    address: 'Jalan Karang Anyar 2',
    rating: 4.6,
    reviewsCount: 456,
    startingPrice: '35rb',
    distanceKm: 4.6,
    deliveryTimeMinutes: 15,
    imagePath: 'assets/images/resto_banner.png',
    tags: ['Diskon ekstra', 'Pengiriman gratis'],
  ),
  StoreModel(
    id: 's2',
    sellerId: 'seller_lauk',
    name: 'Lauk Marinasi',
    subtitle: 'Lauk marinasi perandalan keluarga',
    address: 'Jl. Ahmad Yani Km 34',
    rating: 4.7,
    reviewsCount: 346,
    startingPrice: '15rb',
    distanceKm: 3.2,
    deliveryTimeMinutes: 10,
    imagePath: 'assets/images/ayam_bawang_putih.png',
    tags: ['Diskon ekstra'],
  ),
  StoreModel(
    id: 's3',
    sellerId: 'seller_iwak',
    name: 'Iwak Marinasi BJB',
    subtitle: 'Iwak marinasi andalan pian',
    address: 'Jl. Panglima Batur',
    rating: 4.2,
    reviewsCount: 354,
    startingPrice: '5rb',
    distanceKm: 2.6,
    deliveryTimeMinutes: 10,
    imagePath: 'assets/images/tongkol_bumbu.png',
    tags: ['Pengiriman gratis'],
  ),
  StoreModel(
    id: 's4',
    sellerId: 'seller_mamang',
    name: 'Mamang Ikan BJB',
    subtitle: 'Marinasi ikan segar',
    address: 'Jl. Mistar Cokrokusumo',
    rating: 4.6,
    reviewsCount: 546,
    startingPrice: '5rb',
    distanceKm: 5.4,
    deliveryTimeMinutes: 15,
    imagePath: 'assets/images/lele_bumbu.png',
    tags: ['Diskon ekstra', 'Pengiriman gratis'],
  ),
];

final List<ProductItemModel> mockCustomerProducts = [
  ProductItemModel(
    id: 'p1',
    storeId: 's1',
    name: 'Ayam Ketumbar 1 box',
    subtitle: 'Ayam marinasi ketumbar siap goreng',
    price: 35000,
    discountTag: 'Diskon ekstra',
    imagePath: 'assets/images/ayam_ketumbar.png',
    isPreOrder: false,
    stock: 12,
  ),
  ProductItemModel(
    id: 'p2',
    storeId: 's1',
    name: 'Tongkol Bumbu 1 box',
    subtitle: 'Tongkol segar bumbu pedas manis (PO)',
    price: 45000,
    imagePath: 'assets/images/tongkol_bumbu.png',
    isPreOrder: true,
    stock: 0,
    preOrderEta: 'PO 1-2 Hari',
  ),
  ProductItemModel(
    id: 'p3',
    storeId: 's1',
    name: 'Lele Bumbu 1 box',
    subtitle: 'Lele marinasi siap goreng gurih',
    price: 35500,
    imagePath: 'assets/images/lele_bumbu.png',
    isPreOrder: false,
    stock: 8,
  ),
  ProductItemModel(
    id: 'p4',
    storeId: 's1',
    name: 'Papuyu Bumbu 1 box',
    subtitle: 'Ikan papuyu khas Banjar langka (PO)',
    price: 50000,
    imagePath: 'assets/images/papuyu_bumbu.png',
    isPreOrder: true,
    stock: 0,
    preOrderEta: 'PO 2 Hari',
  ),
  ProductItemModel(
    id: 'p5',
    storeId: 's2',
    name: 'Ayam bawang putih 1 box',
    subtitle: 'Ayam marinasi bawang putih harum',
    price: 35000,
    imagePath: 'assets/images/ayam_bawang_putih.png',
    isPreOrder: false,
    stock: 15,
  ),
  ProductItemModel(
    id: 'p6',
    storeId: 's3',
    name: 'Ayam terasi daun jeruk 1 box',
    subtitle: 'Ayam marinasi terasi daun jeruk (PO)',
    price: 35000,
    originalPrice: 40000,
    discountTag: 'Diskon ekstra',
    imagePath: 'assets/images/ayam_terasi_daun_jeruk.png',
    isPreOrder: true,
    stock: 0,
    preOrderEta: 'PO 1 Hari',
  ),
  ProductItemModel(
    id: 'p7',
    storeId: 's4',
    name: 'Pepes patin 1 box',
    subtitle: 'Pepesan ikan patin sedap gurih',
    price: 35000,
    imagePath: 'assets/images/pepes_patin.png',
    isPreOrder: false,
    stock: 6,
  ),
];

final List<CustomerChatModel> mockCustomerChats = [
  CustomerChatModel(
    id: 'c1',
    sender: 'Sylveine',
    message: 'Pesanan sudah siap diambil kurir kak, mohon ditunggu ya.',
    time: 'Baru saja',
    avatarPath: 'assets/images/sylveine.png',
    isRead: false,
    isMerchant: true,
  ),
  CustomerChatModel(
    id: 'c2',
    sender: 'Ahmad (Kurir)',
    message: 'Sama-sama kak, selamat menikmati makanannya.',
    time: 'Kemarin',
    avatarPath: 'assets/images/ahmad_kurir.png',
    isCourier: true,
  ),
  CustomerChatModel(
    id: 'c3',
    sender: 'Tumbas Segar',
    message: 'Oke siap, terima kasih pesanannya.',
    time: 'Senin',
    avatarPath: 'assets/images/toko_avatar.png',
    isMerchant: true,
  ),
  CustomerChatModel(
    id: 'c4',
    sender: 'MariRasa Promo',
    message: 'Ada diskon s.d 50% untuk lauk favoritmu hari ini!',
    time: '20 Okt',
    avatarPath: 'assets/images/profil_sistem.png',
    isPromo: true,
  ),
];

class CartItemModel {
  final ProductItemModel product;
  int quantity;
  String notes;

  CartItemModel({required this.product, this.quantity = 1, this.notes = ''});

  double get totalPrice => product.price * quantity;

  CartItemModel copyWith({
    ProductItemModel? product,
    int? quantity,
    String? notes,
  }) {
    return CartItemModel(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
      notes: notes ?? this.notes,
    );
  }
}

class CustomerOrderModel {
  final String orderId;
  final String storeName;
  final String items;
  final double totalPrice;
  final String status;
  final String orderTime;
  final String storeImagePath;
  final int estimatedMinutes;
  final bool isCompleted;
  final bool isPreOrder;
  final List<CartItemModel> orderItems;
  final StoreModel? store;
  final String deliveryAddress;
  final String paymentMethod;
  final double deliveryFee;
  final DateTime createdAt;
  final String? assignedDriverName;
  final String? assignedVehicleInfo;

  CustomerOrderModel({
    required this.orderId,
    required this.storeName,
    required this.items,
    required this.totalPrice,
    required this.status,
    required this.orderTime,
    required this.storeImagePath,
    this.estimatedMinutes = 15,
    this.isCompleted = false,
    this.isPreOrder = false,
    this.orderItems = const [],
    this.store,
    this.deliveryAddress = '',
    this.paymentMethod = '',
    this.deliveryFee = 0,
    DateTime? createdAt,
    this.assignedDriverName,
    this.assignedVehicleInfo,
  }) : createdAt = createdAt ?? DateTime.now();

  CustomerOrderModel copyWith({
    String? orderId,
    String? storeName,
    String? items,
    double? totalPrice,
    String? status,
    String? orderTime,
    String? storeImagePath,
    int? estimatedMinutes,
    bool? isCompleted,
    bool? isPreOrder,
    List<CartItemModel>? orderItems,
    StoreModel? store,
    String? deliveryAddress,
    String? paymentMethod,
    double? deliveryFee,
    DateTime? createdAt,
    String? assignedDriverName,
    String? assignedVehicleInfo,
  }) {
    return CustomerOrderModel(
      orderId: orderId ?? this.orderId,
      storeName: storeName ?? this.storeName,
      items: items ?? this.items,
      totalPrice: totalPrice ?? this.totalPrice,
      status: status ?? this.status,
      orderTime: orderTime ?? this.orderTime,
      storeImagePath: storeImagePath ?? this.storeImagePath,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      isCompleted: isCompleted ?? this.isCompleted,
      isPreOrder: isPreOrder ?? this.isPreOrder,
      orderItems: orderItems ?? this.orderItems,
      store: store ?? this.store,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      createdAt: createdAt ?? this.createdAt,
      assignedDriverName: assignedDriverName ?? this.assignedDriverName,
      assignedVehicleInfo: assignedVehicleInfo ?? this.assignedVehicleInfo,
    );
  }
}

final List<CustomerOrderModel> mockActiveOrders = [
  CustomerOrderModel(
    orderId: 'MR-908234',
    storeName: 'Tumbas Segar',
    items: '1x Ayam Ketumbar 1 box',
    totalPrice: 35000,
    status: 'Sedang Diantar',
    orderTime: 'Hari Ini, 12:30 • Pengantaran',
    storeImagePath: 'assets/images/resto_banner.png',
    estimatedMinutes: 2,
    isPreOrder: false,
    store: mockStores[0],
    deliveryAddress: 'Jl. Panglima Batur No. 18, Banjarbaru',
    paymentMethod: 'Saldoku',
    deliveryFee: 8000,
    orderItems: [
      CartItemModel(
        product: mockCustomerProducts[0],
        quantity: 1,
        notes: 'Jangan terlalu pedas ya',
      ),
    ],
  ),
  CustomerOrderModel(
    orderId: 'MR-908301',
    storeName: 'Lauk Marinasi',
    items: '2x Ayam bawang putih 1 box',
    totalPrice: 70000,
    status: 'Menunggu Kurir',
    orderTime: 'Hari Ini, 12:42 • Pengantaran',
    storeImagePath: 'assets/images/ayam_bawang_putih.png',
    estimatedMinutes: 14,
    isPreOrder: false,
    store: mockStores[1],
    deliveryAddress: 'Jl. A. Yani Km 32 No. 45, Banjarbaru',
    paymentMethod: 'COD',
    deliveryFee: 9000,
    orderItems: [
      CartItemModel(
        product: mockCustomerProducts[4],
        quantity: 2,
        notes: '',
      ),
    ],
  ),
  CustomerOrderModel(
    orderId: 'MR-908302',
    storeName: 'Iwak Marinasi BJB',
    items: '1x Ayam terasi daun jeruk 1 box',
    totalPrice: 35000,
    status: 'Menunggu Kurir',
    orderTime: 'Hari Ini, 12:45 • Pengantaran',
    storeImagePath: 'assets/images/tongkol_bumbu.png',
    estimatedMinutes: 16,
    isPreOrder: false,
    store: mockStores[2],
    deliveryAddress: 'Komplek Bumi Cahaya Bintang Blok C2',
    paymentMethod: 'Saldoku',
    deliveryFee: 10000,
    orderItems: [
      CartItemModel(
        product: mockCustomerProducts[5],
        quantity: 1,
        notes: '',
      ),
    ],
  ),
  CustomerOrderModel(
    orderId: '#ORD-20231027-002',
    storeName: 'Tumbas Segar',
    items: '1x Tongkol Bumbu 1 box (PO)',
    totalPrice: 45000,
    status: 'Diproses',
    orderTime: 'Hari Ini, 10:52 • Pre-Order',
    storeImagePath: 'assets/images/tongkol_bumbu.png',
    estimatedMinutes: 15,
    isPreOrder: true,
    store: mockStores[0],
    orderItems: [
      CartItemModel(
        product: mockCustomerProducts[1],
        quantity: 1,
        notes: 'Pre-Order marinasi',
      ),
    ],
  ),
  CustomerOrderModel(
    orderId: '#ORD-20231027-001',
    storeName: 'Tumbas Segar',
    items: '1x Lele Bumbu, 1x Ayam Ketumbar',
    totalPrice: 70500,
    status: 'Baru',
    orderTime: 'Hari Ini, 10:45 • Pengantaran',
    storeImagePath: 'assets/images/lele_bumbu.png',
    estimatedMinutes: 2,
    store: mockStores[0],
    orderItems: [
      CartItemModel(product: mockCustomerProducts[2], quantity: 1, notes: ''),
      CartItemModel(product: mockCustomerProducts[0], quantity: 1, notes: ''),
    ],
  ),
];

final List<CustomerOrderModel> mockHistoryOrders = [
  CustomerOrderModel(
    orderId: 'MR-892112',
    storeName: 'Lauk Marinasi',
    items: '2x Tongkol Bumbu 1 box',
    totalPrice: 90000,
    status: 'SELESAI',
    orderTime: '20 Okt, 11:20 • Pengantaran',
    storeImagePath: 'assets/images/tongkol_bumbu.png',
    isCompleted: true,
    store: mockStores[1],
    orderItems: [
      CartItemModel(product: mockCustomerProducts[1], quantity: 2, notes: ''),
    ],
  ),
];

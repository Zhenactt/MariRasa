class MenuModel {
  final String id;
  final String name;
  final double price;
  final String category;
  final String description;
  final String imagePath;
  final int stock;
  bool isAvailable;
  bool isFavorite;
  final bool isPreOrder;
  final String preOrderEta;

  MenuModel({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    required this.description,
    required this.imagePath,
    required this.stock,
    this.isAvailable = true,
    this.isFavorite = false,
    this.isPreOrder = false,
    this.preOrderEta = 'PO 1-2 Hari',
  });

  bool get isReady => !isPreOrder && stock > 0;
  String get statusLabel => isPreOrder ? 'Pre-Order' : 'Ready ($stock)';

  MenuModel copyWith({int? stock, bool? isAvailable}) => MenuModel(
    id: id,
    name: name,
    price: price,
    category: category,
    description: description,
    imagePath: imagePath,
    stock: stock ?? this.stock,
    isAvailable: isAvailable ?? this.isAvailable,
    isFavorite: isFavorite,
    isPreOrder: isPreOrder,
    preOrderEta: preOrderEta,
  );
}

class OrderModel {
  final String orderId;
  final String storeId;
  final String? customerId;
  final String customerName;
  final String customerPhone;
  final String orderTime;
  final String orderType;
  final List<OrderItem> items;
  final double totalPrice;
  final double deliveryFee;
  String status;
  final bool isPreOrder;
  final DateTime createdAt;
  final String deliveryAddress;
  final String paymentMethod;

  OrderModel({
    required this.orderId,
    this.storeId = 's1',
    this.customerId,
    required this.customerName,
    this.customerPhone = '',
    required this.orderTime,
    required this.orderType,
    required this.items,
    required this.totalPrice,
    this.deliveryFee = 0,
    required this.status,
    this.isPreOrder = false,
    DateTime? createdAt,
    this.deliveryAddress = '',
    this.paymentMethod = '',
  }) : createdAt = createdAt ?? DateTime.now();

  OrderModel copyWith({
    String? storeId,
    String? customerId,
    String? customerPhone,
    double? deliveryFee,
  }) => OrderModel(
    orderId: orderId,
    storeId: storeId ?? this.storeId,
    customerId: customerId ?? this.customerId,
    customerName: customerName,
    customerPhone: customerPhone ?? this.customerPhone,
    orderTime: orderTime,
    orderType: orderType,
    items: items,
    totalPrice: totalPrice,
    deliveryFee: deliveryFee ?? this.deliveryFee,
    status: status,
    isPreOrder: isPreOrder,
    createdAt: createdAt,
    deliveryAddress: deliveryAddress,
    paymentMethod: paymentMethod,
  );
}

class OrderItem {
  final String name;
  final int qty;
  final String size;

  OrderItem({required this.name, required this.qty, required this.size});

  String get label => '${qty}x $name $size';
}

class DailySalesItem {
  final String name;
  final double price;
  final int portions;

  DailySalesItem({
    required this.name,
    required this.price,
    required this.portions,
  });
}

class SellerDashboardSummary {
  final String storeName;
  final String dateText;
  final double todayRevenue;
  final double targetRevenue;
  final int totalOrders;
  final int pendingOrders;
  final double rating;
  final List<OrderModel> recentOrders;

  SellerDashboardSummary({
    required this.storeName,
    required this.dateText,
    required this.todayRevenue,
    required this.targetRevenue,
    required this.totalOrders,
    required this.pendingOrders,
    required this.rating,
    required this.recentOrders,
  });
}

class SellerSalesReport {
  final String period;
  final double totalRevenue;
  final int totalOrders;
  final double avgOrderValue;
  final List<double> chartData;
  final List<String> chartLabels;
  final List<DailySalesItem> topSellingItems;

  SellerSalesReport({
    required this.period,
    required this.totalRevenue,
    required this.totalOrders,
    required this.avgOrderValue,
    required this.chartData,
    required this.chartLabels,
    required this.topSellingItems,
  });
}

class StoreProfileData {
  String name;
  String category;
  String description;
  String address;
  String phone;
  String email;
  bool isHalalCertified;
  bool isOpen;
  DateTime? temporaryCloseUntil;
  String? temporaryCloseDuration;
  Map<String, String> operatingHours;

  StoreProfileData({
    required this.name,
    required this.category,
    this.description = '',
    required this.address,
    required this.phone,
    required this.email,
    this.isHalalCertified = true,
    this.isOpen = true,
    this.temporaryCloseUntil,
    this.temporaryCloseDuration,
    required this.operatingHours,
  });
}

// --- Mock Data with Local Assets ---

final List<MenuModel> mockMenus = [
  MenuModel(
    id: '1',
    name: 'Ayam Ketumbar 1 box',
    price: 35000,
    category: 'Makanan Utama',
    description: 'Ayam marinasi ketumbar segar siap goreng',
    imagePath: 'assets/images/ayam_ketumbar.png',
    stock: 20,
    isPreOrder: false,
  ),
  MenuModel(
    id: '2',
    name: 'Tongkol Bumbu 1 box',
    price: 45000,
    category: 'Makanan Utama',
    description: 'Tongkol segar bumbu pedas manis (Pre-Order)',
    imagePath: 'assets/images/tongkol_bumbu.png',
    stock: 0,
    isPreOrder: true,
    preOrderEta: 'PO 1-2 Hari',
  ),
  MenuModel(
    id: '3',
    name: 'Lele Bumbu 1 box',
    price: 35500,
    category: 'Makanan Utama',
    description: 'Lele segar dimasak bumbu pilihan',
    imagePath: 'assets/images/lele_bumbu.png',
    stock: 10,
    isPreOrder: false,
  ),
  MenuModel(
    id: '4',
    name: 'Papuyu Bumbu 1 box',
    price: 50000,
    category: 'Makanan Utama',
    description: 'Ikan papuyu langka khas Banjar (Pre-Order)',
    imagePath: 'assets/images/papuyu_bumbu.png',
    stock: 0,
    isPreOrder: true,
    preOrderEta: 'PO 2 Hari',
  ),
];

final List<OrderModel> mockOrders = [
  OrderModel(
    orderId: 'MR-908234',
    customerId: 'usr_001',
    customerName: 'Andi Ulin',
    customerPhone: '081234567890',
    orderTime: '12:30',
    orderType: 'Pengantaran',
    items: [OrderItem(name: 'Ayam Ketumbar', qty: 1, size: '1 box')],
    totalPrice: 35000,
    deliveryFee: 8000,
    status: 'Siap Diambil',
    isPreOrder: false,
    deliveryAddress: 'Jl. Panglima Batur No. 18, Banjarbaru',
    paymentMethod: 'Saldoku',
  ),
  OrderModel(
    orderId: '#ORD-20231027-001',
    customerId: 'usr_001',
    customerName: 'Andi Ulin',
    customerPhone: '081234567890',
    orderTime: '10:45 AM',
    orderType: 'Ojek Online',
    items: [
      OrderItem(name: 'Lele Bumbu', qty: 1, size: '1 box'),
      OrderItem(name: 'Ayam Ketumbar', qty: 1, size: '1 box'),
    ],
    totalPrice: 70500,
    status: 'Baru',
    isPreOrder: false,
  ),
  OrderModel(
    orderId: '#ORD-20231027-002',
    customerId: 'usr_001',
    customerName: 'Andi Ulin',
    customerPhone: '081234567890',
    orderTime: '10:52 AM',
    orderType: 'Pre-Order',
    items: [OrderItem(name: 'Tongkol Bumbu', qty: 1, size: '1 box (PO)')],
    totalPrice: 45000,
    status: 'Diproses',
    isPreOrder: true,
  ),
  OrderModel(
    orderId: '#ORD-9920',
    customerName: 'Dewi Sari',
    orderTime: '10:45',
    orderType: 'Ojek Online',
    items: [
      OrderItem(name: 'Lele Bumbu', qty: 1, size: '1 box'),
      OrderItem(name: 'Ayam Ketumbar', qty: 1, size: '1 box'),
    ],
    totalPrice: 70500,
    status: 'Selesai',
    isPreOrder: false,
  ),
];

final List<DailySalesItem> mockTopMenus = [
  DailySalesItem(name: 'Ayam Ketumbar 1 box', price: 35000, portions: 35),
  DailySalesItem(name: 'Lele Bumbu 1 box', price: 35500, portions: 28),
  DailySalesItem(name: 'Papuyu Bumbu 1 box', price: 50000, portions: 23),
];

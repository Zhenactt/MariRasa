import 'package:ui_marirasa/models/models.dart';

/// Profil kurir / driver MariRasa beserta informasi kendaraan dan status kerja.
class DriverProfileData {
  String driverId;
  String name;
  String email;
  String phone;
  String vehicleType;
  String vehicleName;
  String plateNumber;
  String serviceArea;
  double rating;
  int completedDeliveries;
  bool isOnline;
  bool isVerified;
  String avatarPath;

  DriverProfileData({
    required this.driverId,
    required this.name,
    required this.email,
    required this.phone,
    this.vehicleType = 'Motor',
    required this.vehicleName,
    required this.plateNumber,
    this.serviceArea = 'Banjarbaru & Sekitarnya',
    this.rating = 4.9,
    this.completedDeliveries = 0,
    this.isOnline = true,
    this.isVerified = true,
    this.avatarPath = 'assets/images/ahmad_kurir.png',
  });

  DriverProfileData copyWith({
    String? driverId,
    String? name,
    String? email,
    String? phone,
    String? vehicleType,
    String? vehicleName,
    String? plateNumber,
    String? serviceArea,
    double? rating,
    int? completedDeliveries,
    bool? isOnline,
    bool? isVerified,
    String? avatarPath,
  }) => DriverProfileData(
    driverId: driverId ?? this.driverId,
    name: name ?? this.name,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    vehicleType: vehicleType ?? this.vehicleType,
    vehicleName: vehicleName ?? this.vehicleName,
    plateNumber: plateNumber ?? this.plateNumber,
    serviceArea: serviceArea ?? this.serviceArea,
    rating: rating ?? this.rating,
    completedDeliveries: completedDeliveries ?? this.completedDeliveries,
    isOnline: isOnline ?? this.isOnline,
    isVerified: isVerified ?? this.isVerified,
    avatarPath: avatarPath ?? this.avatarPath,
  );
}

/// Pesanan pengantaran yang dikelola oleh kurir.
class DeliveryOrderModel {
  final String orderId;
  final String storeId;
  final String storeName;
  final String storeAddress;
  final String? customerId;
  final String customerName;
  final String customerAddress;
  final String customerPhone;
  final String itemsSummary;
  final List<OrderItem> items;
  final double orderTotal;
  final double deliveryFee;
  final String paymentMethod;
  final double distanceKm;
  final int estimatedMinutes;
  String status;
  String? assignedDriverId;
  String? assignedDriverName;
  String? assignedVehicleInfo;
  final bool isPreOrder;
  final String orderTime;
  String deliveryNote;
  final DateTime createdAt;
  DateTime? completedAt;

  DeliveryOrderModel({
    required this.orderId,
    required this.storeId,
    required this.storeName,
    required this.storeAddress,
    this.customerId,
    required this.customerName,
    required this.customerAddress,
    this.customerPhone = '0812-3456-7890',
    required this.itemsSummary,
    required this.items,
    required this.orderTotal,
    required this.deliveryFee,
    this.paymentMethod = 'Saldoku',
    this.distanceKm = 2.5,
    this.estimatedMinutes = 15,
    required this.status,
    this.assignedDriverId,
    this.assignedDriverName,
    this.assignedVehicleInfo,
    this.isPreOrder = false,
    required this.orderTime,
    this.deliveryNote = '',
    DateTime? createdAt,
    this.completedAt,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isCod {
    final normalized = paymentMethod.toLowerCase();
    return normalized.contains('tunai') || normalized.contains('cod');
  }

  DeliveryOrderModel copyWith({
    String? orderId,
    String? storeId,
    String? storeName,
    String? storeAddress,
    String? customerId,
    String? customerName,
    String? customerAddress,
    String? customerPhone,
    String? itemsSummary,
    List<OrderItem>? items,
    double? orderTotal,
    double? deliveryFee,
    String? paymentMethod,
    double? distanceKm,
    int? estimatedMinutes,
    String? status,
    String? assignedDriverId,
    String? assignedDriverName,
    String? assignedVehicleInfo,
    bool clearAssignment = false,
    bool? isPreOrder,
    String? orderTime,
    String? deliveryNote,
    DateTime? createdAt,
    DateTime? completedAt,
  }) => DeliveryOrderModel(
    orderId: orderId ?? this.orderId,
    storeId: storeId ?? this.storeId,
    storeName: storeName ?? this.storeName,
    storeAddress: storeAddress ?? this.storeAddress,
    customerId: customerId ?? this.customerId,
    customerName: customerName ?? this.customerName,
    customerAddress: customerAddress ?? this.customerAddress,
    customerPhone: customerPhone ?? this.customerPhone,
    itemsSummary: itemsSummary ?? this.itemsSummary,
    items: items ?? this.items,
    orderTotal: orderTotal ?? this.orderTotal,
    deliveryFee: deliveryFee ?? this.deliveryFee,
    paymentMethod: paymentMethod ?? this.paymentMethod,
    distanceKm: distanceKm ?? this.distanceKm,
    estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
    status: status ?? this.status,
    assignedDriverId: clearAssignment
        ? null
        : (assignedDriverId ?? this.assignedDriverId),
    assignedDriverName: clearAssignment
        ? null
        : (assignedDriverName ?? this.assignedDriverName),
    assignedVehicleInfo: clearAssignment
        ? null
        : (assignedVehicleInfo ?? this.assignedVehicleInfo),
    isPreOrder: isPreOrder ?? this.isPreOrder,
    orderTime: orderTime ?? this.orderTime,
    deliveryNote: deliveryNote ?? this.deliveryNote,
    createdAt: createdAt ?? this.createdAt,
    completedAt: completedAt ?? this.completedAt,
  );
}

/// Riwayat transaksi dompet kurir (pendapatan ongkir dan penarikan saldo).
class DriverTransactionModel {
  final String id;
  final String title;
  final String subtitle;
  final double amount;
  final bool isWithdrawal;
  final DateTime createdAt;

  DriverTransactionModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.amount,
    this.isWithdrawal = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();
}

/// Ringkasan beranda untuk dashboard kurir.
class DriverDashboardSummary {
  final DriverProfileData profile;
  final double todayEarnings;
  final int todayTrips;
  final int targetTrips;
  final int availableCount;
  final int activeCount;
  final DeliveryOrderModel? activeDelivery;
  final List<DeliveryOrderModel> availableDeliveries;
  final String dateText;

  DriverDashboardSummary({
    required this.profile,
    required this.todayEarnings,
    required this.todayTrips,
    required this.targetTrips,
    required this.availableCount,
    required this.activeCount,
    required this.activeDelivery,
    required this.availableDeliveries,
    required this.dateText,
  });
}

/// Laporan pendapatan dan aktivitas kurir berdasarkan periode.
class DriverEarningsReport {
  final String period;
  final double walletBalance;
  final double totalEarnings;
  final int totalTrips;
  final double avgEarningsPerTrip;
  final List<double> chartData;
  final List<String> chartLabels;
  final List<DriverTransactionModel> transactions;

  DriverEarningsReport({
    required this.period,
    required this.walletBalance,
    required this.totalEarnings,
    required this.totalTrips,
    required this.avgEarningsPerTrip,
    required this.chartData,
    required this.chartLabels,
    required this.transactions,
  });
}

class DriverChatThreadModel {
  final String orderId;
  final String customerName;
  final String customerPhone;
  final String storeName;
  final String deliveryStatus;
  final String lastMessage;
  final String lastTime;
  final int unreadCount;
  final int messageCount;

  const DriverChatThreadModel({
    required this.orderId,
    required this.customerName,
    required this.customerPhone,
    required this.storeName,
    required this.deliveryStatus,
    required this.lastMessage,
    required this.lastTime,
    required this.unreadCount,
    required this.messageCount,
  });
}

List<DeliveryOrderModel> buildInitialMockDeliveries() {
  final now = DateTime.now();
  return [
    DeliveryOrderModel(
      orderId: 'MR-908234',
      storeId: 's1',
      storeName: 'Tumbas Segar',
      storeAddress: 'Jalan Karang Anyar 2, Banjarbaru',
      customerId: 'usr_001',
      customerName: 'Andi Ulin',
      customerAddress: 'Jl. Panglima Batur No. 18, Banjarbaru',
      customerPhone: '081234567890',
      itemsSummary: '1x Ayam Ketumbar 1 box',
      items: [OrderItem(name: 'Ayam Ketumbar', qty: 1, size: '1 box')],
      orderTotal: 35000,
      deliveryFee: 8000,
      paymentMethod: 'Saldoku',
      distanceKm: 2.4,
      estimatedMinutes: 12,
      status: 'Sedang Diantar',
      assignedDriverId: 'driver_001',
      assignedDriverName: 'Ahmad Kurir',
      assignedVehicleInfo: 'Honda Vario 125 • DA 4892 BB',
      orderTime: '12:30',
      createdAt: now.subtract(const Duration(minutes: 15)),
    ),
    DeliveryOrderModel(
      orderId: 'MR-908301',
      storeId: 's2',
      storeName: 'Lauk Marinasi',
      storeAddress: 'Jl. Ahmad Yani Km 34, Banjarbaru',
      customerId: 'usr_001',
      customerName: 'Andi Ulin',
      customerAddress: 'Jl. A. Yani Km 32 No. 45, Banjarbaru',
      customerPhone: '081234567890',
      itemsSummary: '2x Ayam bawang putih 1 box',
      items: [OrderItem(name: 'Ayam bawang putih', qty: 2, size: '1 box')],
      orderTotal: 70000,
      deliveryFee: 9000,
      paymentMethod: 'COD',
      distanceKm: 3.1,
      estimatedMinutes: 14,
      status: 'Menunggu Kurir',
      orderTime: '12:42',
      createdAt: now.subtract(const Duration(minutes: 6)),
    ),
    DeliveryOrderModel(
      orderId: 'MR-908302',
      storeId: 's3',
      storeName: 'Iwak Marinasi BJB',
      storeAddress: 'Jl. Panglima Batur, Banjarbaru',
      customerId: 'usr_001',
      customerName: 'Andi Ulin',
      customerAddress: 'Komplek Bumi Cahaya Bintang Blok C2',
      customerPhone: '081234567890',
      itemsSummary: '1x Ayam terasi daun jeruk 1 box',
      items: [
        OrderItem(name: 'Ayam terasi daun jeruk', qty: 1, size: '1 box'),
      ],
      orderTotal: 35000,
      deliveryFee: 10000,
      paymentMethod: 'Saldoku',
      distanceKm: 3.8,
      estimatedMinutes: 16,
      status: 'Menunggu Kurir',
      orderTime: '12:45',
      createdAt: now.subtract(const Duration(minutes: 3)),
    ),
    DeliveryOrderModel(
      orderId: '#ORD-9920',
      storeId: 's1',
      storeName: 'Tumbas Segar',
      storeAddress: 'Jalan Karang Anyar 2, Banjarbaru',
      customerName: 'Dewi Sari',
      customerAddress: 'Jl. Kemuning No. 9, Banjarbaru',
      customerPhone: '0852-9012-3456',
      itemsSummary: '1x Lele Bumbu, 1x Ayam Ketumbar',
      items: [
        OrderItem(name: 'Lele Bumbu', qty: 1, size: '1 box'),
        OrderItem(name: 'Ayam Ketumbar', qty: 1, size: '1 box'),
      ],
      orderTotal: 70500,
      deliveryFee: 8500,
      paymentMethod: 'Saldoku',
      distanceKm: 2.2,
      estimatedMinutes: 11,
      status: 'Selesai',
      assignedDriverId: 'driver_001',
      assignedDriverName: 'Ahmad Kurir',
      assignedVehicleInfo: 'Honda Vario 125 • DA 4892 BB',
      orderTime: '10:45',
      deliveryNote: 'Diterima langsung oleh pelanggan',
      createdAt: DateTime(now.year, now.month, now.day, 10, 45),
      completedAt: DateTime(now.year, now.month, now.day, 11, 5),
    ),
    DeliveryOrderModel(
      orderId: 'MR-892112',
      storeId: 's2',
      storeName: 'Lauk Marinasi',
      storeAddress: 'Jl. Ahmad Yani Km 34, Banjarbaru',
      customerName: 'Andi Ulin',
      customerAddress: 'Jl. Karang Anyar 1 No. 21, Banjarbaru',
      customerPhone: '0812-3456-7890',
      itemsSummary: '2x Tongkol Bumbu 1 box',
      items: [OrderItem(name: 'Tongkol Bumbu', qty: 2, size: '1 box')],
      orderTotal: 90000,
      deliveryFee: 9500,
      paymentMethod: 'Saldoku',
      distanceKm: 2.9,
      estimatedMinutes: 13,
      status: 'Selesai',
      assignedDriverId: 'driver_001',
      assignedDriverName: 'Ahmad Kurir',
      assignedVehicleInfo: 'Honda Vario 125 • DA 4892 BB',
      orderTime: '09:20',
      deliveryNote: 'Dititipkan di meja teras sesuai permintaan',
      createdAt: DateTime(now.year, now.month, now.day, 9, 20),
      completedAt: DateTime(now.year, now.month, now.day, 9, 42),
    ),
  ];
}

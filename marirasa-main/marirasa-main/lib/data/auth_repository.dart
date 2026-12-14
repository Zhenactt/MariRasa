import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:ui_marirasa/data/api_client.dart';
import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/data/local_database.dart';

class UserModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String role;
  final String ownerName;
  final String kycStatus;
  final List<String> roles;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.ownerName = '',
    this.kycStatus = 'none',
    List<String>? roles,
  }) : roles = List.unmodifiable([role]);

  bool canUseRole(String value) => role == value;

  UserModel withRole(String value) => UserModel(
    id: id,
    name: name,
    email: email,
    phone: phone,
    role: value,
    ownerName: ownerName,
    kycStatus: kycStatus,
    roles: [value],
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'role': role,
    'ownerName': ownerName,
    'kycStatus': kycStatus,
    'roles': roles,
  };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    email: json['email']?.toString() ?? '',
    phone: json['phone']?.toString() ?? '',
    role: json['role']?.toString() ?? 'customer',
    ownerName: json['ownerName']?.toString() ?? '',
    kycStatus: json['kycStatus']?.toString() ?? 'none',
    roles: (json['roles'] as List?)?.map((role) => role.toString()).toList(),
  );
}

class AuthRepository {
  static final AuthRepository _instance = AuthRepository._internal();
  factory AuthRepository() => _instance;
  AuthRepository._internal();

  Future<void>? _initialization;
  bool _initialized = false;
  final List<Map<String, dynamic>> _accounts = [];
  UserModel? _currentUser;
  String? _lastError;
  UserModel? get currentUser => _currentUser;
  String? get lastError => _lastError;

  Future<void> initialize() {
    if (_initialized) return Future.value();
    return _initialization ??= _loadFromDatabase().then((_) {
      _initialized = true;
    });
  }

  @visibleForTesting
  void resetForTesting() {
    _accounts.clear();
    _currentUser = null;
    _lastError = null;
    _initialization = null;
    _initialized = false;
  }

  Future<void> _loadFromDatabase() async {
    final database = LocalDatabase.instance;
    await database.initialize();
    await ApiClient.instance.initialize();
    final savedAccounts = await database.readJson('auth.accounts');
    if (savedAccounts is List) {
      _accounts
        ..clear()
        ..addAll(
          savedAccounts.map(
            (entry) => _upgradeAccount(Map<String, dynamic>.from(entry as Map)),
          ),
        );
    }
    _ensureDemoAccount(
      user: UserModel(
        id: 'usr_001',
        name: 'Andi Ulin',
        email: 'demo@email.com',
        phone: '081234567890',
        role: 'customer',
        roles: const ['customer'],
      ),
      password: 'password123',
    );
    _ensureDemoAccount(
      user: UserModel(
        id: 'seller_001',
        name: 'Tumbas Segar',
        email: 'seller@marirasa.id',
        phone: '081987654321',
        role: 'seller',
        roles: const ['seller'],
      ),
      password: '12345678',
    );
    _ensureDemoAccount(
      user: UserModel(
        id: 'seller_lauk',
        name: 'Lauk Marinasi',
        email: 'seller.lauk@marirasa.id',
        phone: '081234567802',
        role: 'seller',
        roles: const ['seller'],
      ),
      password: '12345678',
    );
    _ensureDemoAccount(
      user: UserModel(
        id: 'seller_iwak',
        name: 'Iwak Marinasi BJB',
        email: 'seller.iwak@marirasa.id',
        phone: '081234567803',
        role: 'seller',
        roles: const ['seller'],
      ),
      password: '12345678',
    );
    _ensureDemoAccount(
      user: UserModel(
        id: 'seller_mamang',
        name: 'Mamang Ikan BJB',
        email: 'seller.mamang@marirasa.id',
        phone: '081234567804',
        role: 'seller',
        roles: const ['seller'],
      ),
      password: '12345678',
    );
    _ensureDemoAccount(
      user: UserModel(
        id: 'driver_001',
        name: 'Ahmad Kurir',
        email: 'driver@marirasa.id',
        phone: '081234567899',
        role: 'driver',
        roles: const ['driver'],
      ),
      password: '12345678',
    );
    await _persistAccounts();
    final savedUser = await database.readJson('auth.current_user');
    if (savedUser is Map) {
      final restored = UserModel.fromJson(Map<String, dynamic>.from(savedUser));
      final matchedAccount = _accounts.cast<Map<String, dynamic>?>().firstWhere(
        (account) =>
            account != null &&
            (account['id'] == restored.id ||
                _normalizeEmail(account['email'] as String? ?? '') ==
                    _normalizeEmail(restored.email)),
        orElse: () => null,
      );
      if (matchedAccount != null) {
        final canonicalRole = _canonicalRole(
          matchedAccount['role']?.toString(),
        );
        _currentUser = restored.withRole(canonicalRole);
      } else {
        _currentUser = restored.withRole(_canonicalRole(restored.role));
      }
    }
  }

  void _ensureDemoAccount({required UserModel user, required String password}) {
    final normalizedEmail = _normalizeEmail(user.email);
    final existingIdx = _accounts.indexWhere(
      (account) =>
          account['id'] == user.id ||
          _normalizeEmail(account['email'] as String? ?? '') == normalizedEmail,
    );
    if (existingIdx != -1) {
      final existing = _accounts[existingIdx];
      final hasHash =
          (existing['passwordHash'] as String?)?.isNotEmpty ?? false;
      if (!hasHash) {
        _accounts[existingIdx] = _makeAccount(
          user: UserModel.fromJson(existing),
          password: password,
        );
      }
      return;
    }
    _accounts.add(_makeAccount(user: user, password: password));
  }

  String _canonicalRole(String? role) => switch (role) {
    'seller' => 'seller',
    'driver' => 'driver',
    _ => 'customer',
  };

  String _roleLabel(String role) => switch (role) {
    'seller' => 'Mitra Toko',
    'driver' => 'Kurir / Driver',
    _ => 'Pelanggan',
  };

  Map<String, dynamic> _upgradeAccount(Map<String, dynamic> account) {
    final role = _canonicalRole(account['role']?.toString());
    return {
      ...account,
      'role': role,
      'roles': [role],
    };
  }

  Map<String, dynamic> _makeAccount({
    required UserModel user,
    required String password,
  }) {
    final random = Random.secure();
    final salt = base64Url.encode(
      List<int>.generate(16, (_) => random.nextInt(256)),
    );
    return {
      ...user.toJson(),
      'passwordSalt': salt,
      'passwordHash': _passwordHash(password, salt),
    };
  }

  String _passwordHash(String password, String salt) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  String _normalizePhone(String phone) {
    final cleaned = phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (cleaned.startsWith('+62')) {
      return '0${cleaned.substring(3)}';
    }
    if (cleaned.startsWith('62') && cleaned.length > 9) {
      return '0${cleaned.substring(2)}';
    }
    return cleaned;
  }

  Future<void> _persistAccounts() =>
      LocalDatabase.instance.writeJson('auth.accounts', _accounts);

  Future<void> _setCurrentUser(UserModel user) async {
    _currentUser = user;
    await LocalDatabase.instance.writeJson('auth.current_user', user.toJson());
  }

  Future<bool> switchRole(String role) async {
    await initialize();
    final user = _currentUser;
    return user != null && user.role == role;
  }

  Future<void> _cacheRemoteAccount(UserModel user, String password) async {
    final normalizedEmail = _normalizeEmail(user.email);
    _accounts.removeWhere(
      (account) =>
          account['id'] == user.id ||
          _normalizeEmail(account['email'] as String? ?? '') == normalizedEmail,
    );
    _accounts.add(_makeAccount(user: user, password: password));
    await _persistAccounts();
  }

  Future<bool?> _tryRemoteLogin({
    required String email,
    required String password,
    required String role,
  }) async {
    if (!ApiClient.instance.isEnabled) return null;
    final res = await ApiClient.instance.post('/auth/login', {
      'email': email.trim(),
      'password': password,
      'role': role,
    });
    if (res == null) return null; // offline -> fallback ke cache lokal
    final statusCode = res['statusCode'] as int? ?? 0;
    if (statusCode >= 500) return null;
    final data = res['data'] as Map<String, dynamic>? ?? const {};
    if (statusCode != 200) {
      _lastError =
          data['message']?.toString() ?? 'Email, No. HP, atau kata sandi salah';
      return false;
    }
    final token = data['token']?.toString();
    final userJson = data['user'];
    if (token == null || userJson is! Map) return false;
    final user = UserModel.fromJson(Map<String, dynamic>.from(userJson));
    await ApiClient.instance.saveToken(token);
    await _cacheRemoteAccount(user, password);
    await _setCurrentUser(user);
    final walletJson = data['wallet'];
    if (walletJson is Map) {
      await CustomerRepository().applyRemoteWallet(
        Map<String, dynamic>.from(walletJson),
      );
    }
    return true;
  }

  Future<bool?> _tryRemoteRegister(Map<String, dynamic> payload) async {
    if (!ApiClient.instance.isEnabled) return null;
    final res = await ApiClient.instance.post('/auth/register', payload);
    if (res == null) return null; // offline -> fallback ke cache lokal
    final statusCode = res['statusCode'] as int? ?? 0;
    if (statusCode >= 500) return null;
    final data = res['data'] as Map<String, dynamic>? ?? const {};
    if (statusCode != 200 && statusCode != 201) {
      _lastError = data['message']?.toString() ?? 'Pendaftaran gagal';
      return false;
    }
    final token = data['token']?.toString();
    final userJson = data['user'];
    if (token == null || userJson is! Map) return false;
    final user = UserModel.fromJson(Map<String, dynamic>.from(userJson));
    await ApiClient.instance.saveToken(token);
    final password = payload['password']?.toString() ?? '';
    if (password.isNotEmpty) {
      await _cacheRemoteAccount(user, password);
    }
    await _setCurrentUser(user);
    final walletJson = data['wallet'];
    if (walletJson is Map) {
      await CustomerRepository().applyRemoteWallet(
        Map<String, dynamic>.from(walletJson),
      );
    }
    return true;
  }

  Future<bool> _loginForRole({
    required String email,
    required String password,
    required String expectedRole,
  }) async {
    _lastError = null;
    await initialize();
    final remote = await _tryRemoteLogin(
      email: email,
      password: password,
      role: expectedRole,
    );
    if (remote != null) return remote;
    final account = _findAccount(email);
    if (account == null ||
        account['passwordHash'] !=
            _passwordHash(password, account['passwordSalt'] as String? ?? '')) {
      _lastError = 'Email, No. HP, atau kata sandi salah';
      return false;
    }
    final actualRole = _canonicalRole(account['role']?.toString());
    if (actualRole != expectedRole) {
      _lastError =
          'Akun ini terdaftar sebagai ${_roleLabel(actualRole)} dan tidak dapat masuk sebagai ${_roleLabel(expectedRole)}.';
      return false;
    }
    await _setCurrentUser(UserModel.fromJson(account).withRole(expectedRole));
    return true;
  }

  Future<bool> loginCustomer({
    required String email,
    required String password,
  }) => _loginForRole(
    email: email,
    password: password,
    expectedRole: 'customer',
  );

  Future<bool> registerCustomer({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    _lastError = null;
    await initialize();
    final normalizedEmail = _normalizeEmail(email);
    if (name.trim().isEmpty || normalizedEmail.isEmpty || password.length < 6) {
      _lastError = 'Data pendaftaran pelanggan tidak lengkap';
      return false;
    }
    final conflict = _findConflictAccount(normalizedEmail, phone);
    if (conflict != null) {
      final existingRole = _canonicalRole(conflict['role']?.toString());
      _lastError =
          'Email atau nomor telepon sudah terdaftar pada akun ${_roleLabel(existingRole)}. Setiap peran wajib menggunakan akun terpisah.';
      return false;
    }
    final remote = await _tryRemoteRegister({
      'role': 'customer',
      'name': name.trim(),
      'email': normalizedEmail,
      'phone': phone.trim().isEmpty ? '080000000000' : phone.trim(),
      'password': password,
    });
    if (remote != null) return remote;
    final user = UserModel(
      id: 'usr_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      email: normalizedEmail,
      phone: phone.trim(),
      role: 'customer',
      roles: const ['customer'],
    );
    _accounts.add(_makeAccount(user: user, password: password));
    await _persistAccounts();
    await _setCurrentUser(user);
    return true;
  }

  Future<bool> loginSeller({
    required String email,
    required String password,
  }) => _loginForRole(
    email: email,
    password: password,
    expectedRole: 'seller',
  );

  Future<bool> registerSeller({
    required String storeName,
    required String ownerName,
    required String email,
    required String phone,
    required String address,
    required String password,
  }) async {
    _lastError = null;
    await initialize();
    final normalizedEmail = _normalizeEmail(email);
    if (storeName.trim().isEmpty ||
        ownerName.trim().isEmpty ||
        phone.trim().isEmpty ||
        normalizedEmail.isEmpty ||
        password.length < 6) {
      _lastError = 'Data pendaftaran mitra tidak lengkap';
      return false;
    }
    final conflict = _findConflictAccount(normalizedEmail, phone);
    if (conflict != null) {
      final existingRole = _canonicalRole(conflict['role']?.toString());
      _lastError =
          'Email atau nomor telepon sudah terdaftar pada akun ${_roleLabel(existingRole)}. Setiap peran wajib menggunakan akun terpisah.';
      return false;
    }
    final remote = await _tryRemoteRegister({
      'role': 'seller',
      'name': ownerName.trim(),
      'store_name': storeName.trim(),
      'email': normalizedEmail,
      'phone': phone.trim(),
      'address': address.trim().isEmpty ? '-' : address.trim(),
      'password': password,
    });
    if (remote != null) return remote;
    final user = UserModel(
      id: 'seller_${DateTime.now().microsecondsSinceEpoch}',
      name: ownerName.trim(),
      email: normalizedEmail,
      phone: phone.trim(),
      role: 'seller',
      ownerName: ownerName.trim(),
      roles: const ['seller'],
    );
    _accounts.add(_makeAccount(user: user, password: password));
    await _persistAccounts();
    await _setCurrentUser(user);
    await LocalDatabase.instance.writeJson(
      'seller.user.${user.id}.registration',
      {'address': address.trim(), 'ownerName': ownerName.trim()},
    );
    return true;
  }

  Future<bool> loginDriver({
    required String email,
    required String password,
  }) => _loginForRole(
    email: email,
    password: password,
    expectedRole: 'driver',
  );

  Future<bool> registerDriver({
    required String fullName,
    required String email,
    required String phone,
    required String vehicleType,
    required String vehicleName,
    required String plateNumber,
    required String password,
  }) async {
    _lastError = null;
    await initialize();
    final normalizedEmail = _normalizeEmail(email);
    if (fullName.trim().isEmpty ||
        phone.trim().isEmpty ||
        normalizedEmail.isEmpty ||
        vehicleName.trim().isEmpty ||
        plateNumber.trim().isEmpty ||
        password.length < 6) {
      _lastError = 'Data pendaftaran kurir tidak lengkap';
      return false;
    }
    final conflict = _findConflictAccount(normalizedEmail, phone);
    if (conflict != null) {
      final existingRole = _canonicalRole(conflict['role']?.toString());
      _lastError =
          'Email atau nomor telepon sudah terdaftar pada akun ${_roleLabel(existingRole)}. Setiap peran wajib menggunakan akun terpisah.';
      return false;
    }
    final remote = await _tryRemoteRegister({
      'role': 'driver',
      'name': fullName.trim(),
      'email': normalizedEmail,
      'phone': phone.trim(),
      'vehicle_type': vehicleType.trim(),
      'vehicle_name': vehicleName.trim(),
      'plate_number': plateNumber.trim().toUpperCase(),
      'password': password,
    });
    if (remote != null) return remote;
    final user = UserModel(
      id: 'driver_${DateTime.now().microsecondsSinceEpoch}',
      name: fullName.trim(),
      email: normalizedEmail,
      phone: phone.trim(),
      role: 'driver',
      roles: const ['driver'],
    );
    _accounts.add(_makeAccount(user: user, password: password));
    await _persistAccounts();
    await _setCurrentUser(user);
    await LocalDatabase.instance.writeJson(
      'driver.user.${user.id}.registration',
      {
        'vehicleType': vehicleType.trim(),
        'vehicleName': vehicleName.trim(),
        'plateNumber': plateNumber.trim().toUpperCase(),
      },
    );
    return true;
  }

  Map<String, dynamic>? _findConflictAccount(String email, String phone) {
    final normalizedEmail = _normalizeEmail(email);
    final normalizedPhone = _normalizePhone(phone);
    for (final account in _accounts) {
      if (_normalizeEmail(account['email'] as String? ?? '') == normalizedEmail) {
        return account;
      }
      if (normalizedPhone.isNotEmpty &&
          _normalizePhone(account['phone'] as String? ?? '') == normalizedPhone) {
        return account;
      }
    }
    return null;
  }

  Map<String, dynamic>? _findAccount(String email) {
    final identifier = email.trim().toLowerCase();
    final normalizedPhone = _normalizePhone(email);
    Map<String, dynamic>? fallbackMatch;
    for (final account in _accounts) {
      if (_normalizeEmail(account['email'] as String? ?? '') == identifier ||
          (normalizedPhone.isNotEmpty &&
              _normalizePhone(account['phone'] as String? ?? '') ==
                  normalizedPhone)) {
        final hasHash =
            (account['passwordHash'] as String?)?.isNotEmpty ?? false;
        if (hasHash) return account;
        fallbackMatch ??= account;
      }
    }
    return fallbackMatch;
  }

  Future<void> logout() async {
    await initialize();
    if (ApiClient.instance.isEnabled && ApiClient.instance.token != null) {
      await ApiClient.instance.post('/auth/logout');
    }
    await ApiClient.instance.saveToken(null);
    _currentUser = null;
    await LocalDatabase.instance.delete('auth.current_user');
  }
}

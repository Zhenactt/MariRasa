import 'dart:convert';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'local_database_backend.dart';

LocalDatabaseBackend createLocalDatabaseBackend() =>
    _SqliteLocalDatabaseBackend();

/// SQLite persistence with normalized entity tables.
///
/// The JSON read/write surface is retained so repositories do not need a
/// storage API rewrite. Each known key is now a query or transaction over
/// relational tables; only unknown keys use the legacy app_data fallback.
class _SqliteLocalDatabaseBackend implements LocalDatabaseBackend {
  Database? _database;
  Future<Database> get _db async {
    if (_database != null) return _database!;
    final directory = await getDatabasesPath();
    _database = await openDatabase(
      path.join(directory, 'marirasa.db'),
      version: 4,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await _createSchema(db);
        await _ensureOneStorePerSeller(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        await _createSchema(db);
        if (oldVersion < 2) await _migrateLegacyData(db);
        if (oldVersion < 3) await _migrateUserRoles(db);
        if (oldVersion < 4) await _ensureOneStorePerSeller(db);
      },
    );
    return _database!;
  }

  Future<void> _createSchema(DatabaseExecutor db) async {
    const statements = [
      '''CREATE TABLE IF NOT EXISTS users (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL DEFAULT '',
        email TEXT NOT NULL DEFAULT '',
        phone TEXT NOT NULL DEFAULT '',
        role TEXT NOT NULL DEFAULT 'customer',
        owner_name TEXT NOT NULL DEFAULT '',
        password_salt TEXT,
        password_hash TEXT,
        sort_order INTEGER NOT NULL DEFAULT 0,
        is_placeholder INTEGER NOT NULL DEFAULT 0
      )''',
      '''CREATE TABLE IF NOT EXISTS user_sessions (
        singleton_id INTEGER PRIMARY KEY CHECK (singleton_id = 1),
        user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        active_role TEXT NOT NULL DEFAULT 'customer'
      )''',
      '''CREATE TABLE IF NOT EXISTS user_roles (
        user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        role TEXT NOT NULL,
        PRIMARY KEY(user_id, role)
      )''',
      '''CREATE TABLE IF NOT EXISTS categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kind TEXT NOT NULL,
        name TEXT NOT NULL,
        UNIQUE(kind, name)
      )''',
      '''CREATE TABLE IF NOT EXISTS stores (
        id TEXT PRIMARY KEY,
        seller_id TEXT REFERENCES users(id) ON DELETE SET NULL,
        name TEXT NOT NULL DEFAULT '',
        category_id INTEGER REFERENCES categories(id) ON DELETE SET NULL,
        description TEXT NOT NULL DEFAULT '',
        address TEXT NOT NULL DEFAULT '',
        phone TEXT NOT NULL DEFAULT '',
        email TEXT NOT NULL DEFAULT '',
        is_halal_certified INTEGER NOT NULL DEFAULT 1,
        is_open INTEGER NOT NULL DEFAULT 1,
        rating REAL NOT NULL DEFAULT 0,
        reviews_count INTEGER NOT NULL DEFAULT 0,
        distance_km REAL NOT NULL DEFAULT 0,
        delivery_time_minutes INTEGER NOT NULL DEFAULT 15,
        image_path TEXT NOT NULL DEFAULT '',
        sort_order INTEGER NOT NULL DEFAULT 0
      )''',
      '''CREATE TABLE IF NOT EXISTS store_hours (
        store_id TEXT NOT NULL REFERENCES stores(id) ON DELETE CASCADE,
        label TEXT NOT NULL,
        value TEXT NOT NULL,
        position INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY(store_id, label)
      )''',
      '''CREATE TABLE IF NOT EXISTS store_tags (
        store_id TEXT NOT NULL REFERENCES stores(id) ON DELETE CASCADE,
        tag TEXT NOT NULL,
        position INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY(store_id, tag)
      )''',
      '''CREATE TABLE IF NOT EXISTS products (
        id TEXT PRIMARY KEY,
        store_id TEXT NOT NULL REFERENCES stores(id) ON DELETE CASCADE,
        menu_id TEXT,
        category_id INTEGER REFERENCES categories(id) ON DELETE SET NULL,
        name TEXT NOT NULL DEFAULT '',
        description TEXT NOT NULL DEFAULT '',
        price REAL NOT NULL DEFAULT 0,
        original_price REAL,
        image_path TEXT NOT NULL DEFAULT '',
        discount_tag TEXT,
        is_available INTEGER NOT NULL DEFAULT 1,
        is_preorder INTEGER NOT NULL DEFAULT 0,
        stock INTEGER NOT NULL DEFAULT 0,
        preorder_eta TEXT NOT NULL DEFAULT '1-2 hari',
        is_favorite INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        UNIQUE(store_id, menu_id)
      )''',
      'CREATE INDEX IF NOT EXISTS products_store_id_idx ON products(store_id)',
      '''CREATE TABLE IF NOT EXISTS seller_registrations (
        seller_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
        address TEXT NOT NULL DEFAULT '',
        owner_name TEXT NOT NULL DEFAULT ''
      )''',
      '''CREATE TABLE IF NOT EXISTS orders (
        id TEXT PRIMARY KEY,
        customer_id TEXT REFERENCES users(id) ON DELETE SET NULL,
        store_id TEXT NOT NULL REFERENCES stores(id) ON DELETE RESTRICT,
        customer_bucket TEXT NOT NULL DEFAULT 'none',
        customer_status TEXT,
        seller_status TEXT,
        order_time TEXT NOT NULL DEFAULT '',
        order_type TEXT NOT NULL DEFAULT '',
        items_summary TEXT NOT NULL DEFAULT '',
        total_price REAL NOT NULL DEFAULT 0,
        delivery_fee REAL NOT NULL DEFAULT 0,
        payment_method TEXT NOT NULL DEFAULT '',
        delivery_address TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL DEFAULT '',
        estimated_minutes INTEGER NOT NULL DEFAULT 15,
        is_completed INTEGER NOT NULL DEFAULT 0,
        is_preorder INTEGER NOT NULL DEFAULT 0,
        store_name_snapshot TEXT NOT NULL DEFAULT '',
        store_image_snapshot TEXT NOT NULL DEFAULT '',
        customer_name_snapshot TEXT NOT NULL DEFAULT ''
      )''',
      'CREATE INDEX IF NOT EXISTS orders_customer_bucket_idx ON orders(customer_id, customer_bucket)',
      'CREATE INDEX IF NOT EXISTS orders_store_id_idx ON orders(store_id)',
      '''CREATE TABLE IF NOT EXISTS order_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id TEXT NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
        product_id TEXT REFERENCES products(id) ON DELETE SET NULL,
        product_name TEXT NOT NULL DEFAULT '',
        product_subtitle TEXT NOT NULL DEFAULT '',
        unit_price REAL NOT NULL DEFAULT 0,
        original_price REAL,
        image_path TEXT NOT NULL DEFAULT '',
        discount_tag TEXT,
        product_available INTEGER NOT NULL DEFAULT 1,
        is_preorder INTEGER NOT NULL DEFAULT 0,
        stock INTEGER NOT NULL DEFAULT 0,
        preorder_eta TEXT NOT NULL DEFAULT '1-2 hari',
        quantity INTEGER NOT NULL DEFAULT 1,
        notes TEXT NOT NULL DEFAULT '',
        size_text TEXT NOT NULL DEFAULT '1 box',
        position INTEGER NOT NULL DEFAULT 0
      )''',
      'CREATE INDEX IF NOT EXISTS order_items_order_id_idx ON order_items(order_id, position)',
      '''CREATE TABLE IF NOT EXISTS carts (
        customer_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
        store_id TEXT REFERENCES stores(id) ON DELETE SET NULL
      )''',
      '''CREATE TABLE IF NOT EXISTS cart_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_id TEXT NOT NULL REFERENCES carts(customer_id) ON DELETE CASCADE,
        product_id TEXT REFERENCES products(id) ON DELETE SET NULL,
        quantity INTEGER NOT NULL DEFAULT 1,
        notes TEXT NOT NULL DEFAULT '',
        position INTEGER NOT NULL DEFAULT 0,
        UNIQUE(customer_id, product_id)
      )''',
      '''CREATE TABLE IF NOT EXISTS chat_messages (
        id TEXT NOT NULL,
        customer_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        sender TEXT NOT NULL DEFAULT '',
        message TEXT NOT NULL DEFAULT '',
        time_label TEXT NOT NULL DEFAULT '',
        avatar_path TEXT NOT NULL DEFAULT '',
        is_read INTEGER NOT NULL DEFAULT 1,
        is_merchant INTEGER NOT NULL DEFAULT 0,
        is_courier INTEGER NOT NULL DEFAULT 0,
        is_promo INTEGER NOT NULL DEFAULT 0,
        order_id TEXT,
        driver_id TEXT,
        position INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY(customer_id, id)
      )''',
      'CREATE INDEX IF NOT EXISTS chat_messages_customer_idx ON chat_messages(customer_id, position)',
      '''CREATE TABLE IF NOT EXISTS wallets (
        customer_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
        balance REAL NOT NULL DEFAULT 0,
        coins INTEGER NOT NULL DEFAULT 0,
        vouchers_count INTEGER NOT NULL DEFAULT 0
      )''',
      '''CREATE TABLE IF NOT EXISTS normalized_groups (
        data_key TEXT PRIMARY KEY
      )''',
      '''CREATE TABLE IF NOT EXISTS app_data (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )''',
    ];
    for (final statement in statements) {
      await db.execute(statement);
    }
  }

  Future<void> _migrateLegacyData(DatabaseExecutor db) async {
    final legacyRows = await db.query('app_data');
    final rows =
        legacyRows.map((row) => Map<String, Object?>.from(row)).toList()
          ..sort((a, b) {
            final priority = _migrationPriority(a['key'] as String)
                .compareTo(_migrationPriority(b['key'] as String));
            if (priority != 0) return priority;
            return (a['updated_at'] as int).compareTo(b['updated_at'] as int);
          });

    for (final row in rows) {
      final key = row['key'] as String;
      if (!_isNormalizedKey(key)) continue;
      await _writeNormalized(db, key, jsonDecode(row['value'] as String));
      await db.delete('app_data', where: 'key = ?', whereArgs: [key]);
    }
  }

  Future<void> _migrateUserRoles(DatabaseExecutor db) async {
    final sessionColumns = await db.rawQuery(
      'PRAGMA table_info(user_sessions)',
    );
    if (!sessionColumns.any((column) => column['name'] == 'active_role')) {
      await db.execute(
        "ALTER TABLE user_sessions ADD COLUMN active_role TEXT NOT NULL DEFAULT 'customer'",
      );
    }
    await db.execute('''
      INSERT OR IGNORE INTO user_roles (user_id, role)
      SELECT id, role FROM users
      WHERE is_placeholder = 0
    ''');
    final chatColumns = await db.rawQuery('PRAGMA table_info(chat_messages)');
    if (!chatColumns.any((column) => column['name'] == 'order_id')) {
      await db.execute('ALTER TABLE chat_messages ADD COLUMN order_id TEXT');
    }
    if (!chatColumns.any((column) => column['name'] == 'driver_id')) {
      await db.execute('ALTER TABLE chat_messages ADD COLUMN driver_id TEXT');
    }
    await db.execute('''
      DELETE FROM user_roles
      WHERE EXISTS (
        SELECT 1 FROM users
        WHERE users.id = user_roles.user_id
          AND users.is_placeholder = 0
          AND users.role != user_roles.role
      )
    ''');
  }

  Future<void> _ensureOneStorePerSeller(DatabaseExecutor db) async {
    final duplicateOwners = await db.rawQuery('''
      SELECT seller_id FROM stores
      WHERE seller_id IS NOT NULL
      GROUP BY seller_id
      HAVING COUNT(*) > 1
    ''');

    for (final owner in duplicateOwners) {
      final sellerId = owner['seller_id'].toString();
      final stores = await db.query(
        'stores',
        where: 'seller_id = ?',
        whereArgs: [sellerId],
        orderBy: 'sort_order, id',
      );
      if (stores.length < 2) continue;

      final preferredId = _storeIdForSeller(sellerId);
      final keep = stores.firstWhere(
        (store) => store['id'] == preferredId,
        orElse: () => stores.first,
      );
      for (final store in stores) {
        if (store['id'] == keep['id']) continue;
        // Keep legacy order history and store data, but detach extra shops
        // from the owner so the account has exactly one manageable store.
        await db.update(
          'stores',
          {'seller_id': null, 'is_open': 0},
          where: 'id = ?',
          whereArgs: [store['id']],
        );
      }
    }

    await db.execute('DROP INDEX IF EXISTS stores_seller_id_idx');
    await db.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS stores_one_per_seller_idx ON stores(seller_id)',
    );
  }

  int _migrationPriority(String key) {
    if (key == 'auth.accounts') return 0;
    if (key == 'auth.current_user' || key.endsWith('.registration')) return 1;
    if (key == 'customer.stores') return 2;
    if (key == 'customer.products') return 3;
    if (key == 'seller.menus' || key.endsWith('.menus')) return 4;
    if (key == 'seller.profile' || key.endsWith('.profile')) return 5;
    if (key == 'seller.orders' || key.endsWith('.orders')) return 6;
    if (key.endsWith('.active_orders') || key.endsWith('.history_orders')) {
      return 7;
    }
    return 8;
  }

  bool _isNormalizedKey(String key) =>
      key == 'auth.accounts' ||
      key == 'auth.current_user' ||
      key == 'customer.stores' ||
      key == 'customer.products' ||
      key == 'seller.menus' ||
      key == 'seller.orders' ||
      key == 'seller.profile' ||
      (key.startsWith('seller.user.') &&
          (key.endsWith('.menus') ||
              key.endsWith('.orders') ||
              key.endsWith('.profile') ||
              key.endsWith('.registration'))) ||
      (key.startsWith('customer.user.') &&
          (key.endsWith('.active_orders') ||
              key.endsWith('.history_orders') ||
              key.endsWith('.chats') ||
              key.endsWith('.cart') ||
              key.endsWith('.wallet')));

  @override
  Future<void> initialize() async {
    await _db;
  }

  @override
  Future<String?> read(String key) async {
    final db = await _db;
    final value = await _readNormalized(db, key);
    if (value != null) return jsonEncode(value);
    final rows = await db.query(
      'app_data',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  @override
  Future<void> write(String key, String value) async {
    final db = await _db;
    if (_isNormalizedKey(key)) {
      final decoded = jsonDecode(value);
      await db.transaction((txn) => _writeNormalized(txn, key, decoded));
      return;
    }
    await db.insert('app_data', {
      'key': key,
      'value': value,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> delete(String key) async {
    final db = await _db;
    if (key == 'auth.current_user') {
      await db.delete('user_sessions', where: 'singleton_id = 1');
      await db.delete(
        'normalized_groups',
        where: 'data_key = ?',
        whereArgs: [key],
      );
      return;
    }
    await db.delete('app_data', where: 'key = ?', whereArgs: [key]);
  }

  Future<Object?> _readNormalized(DatabaseExecutor db, String key) async {
    if (!_isNormalizedKey(key)) return null;
    final marker = await db.query(
      'normalized_groups',
      where: 'data_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    final hasGroup = marker.isNotEmpty;

    if (key == 'auth.accounts') {
      final rows = await db.query(
        'users',
        where: 'is_placeholder = 0',
        orderBy: 'sort_order, id',
      );
      if (rows.isEmpty && !hasGroup) return null;
      final accounts = <Map<String, Object?>>[];
      for (final row in rows) {
        accounts.add(await _userAccountJson(db, row));
      }
      return accounts;
    }
    if (key == 'auth.current_user') {
      final rows = await db.rawQuery('''
        SELECT users.*, user_sessions.active_role FROM user_sessions
        JOIN users ON users.id = user_sessions.user_id
        WHERE user_sessions.singleton_id = 1 LIMIT 1
      ''');
      if (rows.isEmpty) return null;
      final row = rows.first;
      final roles = await db.query(
        'user_roles',
        columns: ['role'],
        where: 'user_id = ?',
        whereArgs: [row['id']],
        orderBy: 'role',
      );
      return {
        'id': row['id'],
        'name': row['name'],
        'email': row['email'],
        'phone': row['phone'],
        'role': row['active_role'],
        'ownerName': row['owner_name'],
        'roles': roles.map((role) => role['role']).toList(),
      };
    }
    if (key == 'customer.stores') {
      final rows = await db.query('stores', orderBy: 'sort_order, id');
      return rows.isEmpty && !hasGroup
          ? null
          : [for (final row in rows) await _storeJson(db, row)];
    }
    if (key == 'customer.products') {
      final rows = await db.query('products', orderBy: 'sort_order, id');
      return rows.isEmpty && !hasGroup
          ? null
          : [for (final row in rows) await _productJson(db, row)];
    }
    if (key == 'seller.profile' || key.endsWith('.profile')) {
      if (!hasGroup) return null;
      final sellerId = _sellerIdFromKey(key);
      final store = await _sellerStore(db, sellerId);
      if (store == null) return null;
      return _profileJson(db, store);
    }
    if (key == 'seller.menus' || key.endsWith('.menus')) {
      final sellerId = _sellerIdFromKey(key);
      final existingStore = await _sellerStore(db, sellerId);
      final storeId =
          existingStore?['id']?.toString() ?? _storeIdForSeller(sellerId);
      final rows = await db.query(
        'products',
        where: 'store_id = ? AND menu_id IS NOT NULL',
        whereArgs: [storeId],
        orderBy: 'sort_order, id',
      );
      return rows.isEmpty && !hasGroup
          ? null
          : [for (final row in rows) await _menuJson(db, row)];
    }
    if (key == 'seller.orders' || key.endsWith('.orders')) {
      final sellerId = _sellerIdFromKey(key);
      final rows = await db.rawQuery(
        '''
        SELECT orders.* FROM orders
        JOIN stores ON stores.id = orders.store_id
        WHERE stores.seller_id = ? AND orders.seller_status IS NOT NULL
        ORDER BY orders.created_at DESC, orders.id DESC
      ''',
        [sellerId],
      );
      return rows.isEmpty && !hasGroup
          ? null
          : [for (final row in rows) await _sellerOrderJson(db, row)];
    }
    final customerKey = _customerKeyParts(key);
    if (customerKey != null) {
      final (customerId, group) = customerKey;
      if (group == 'active_orders' || group == 'history_orders') {
        final bucket = group == 'active_orders' ? 'active' : 'history';
        final rows = await db.query(
          'orders',
          where: 'customer_id = ? AND customer_bucket = ?',
          whereArgs: [customerId, bucket],
          orderBy: 'created_at DESC, id DESC',
        );
        return rows.isEmpty && !hasGroup
            ? null
            : [for (final row in rows) await _customerOrderJson(db, row)];
      }
      if (group == 'chats') {
        final rows = await db.query(
          'chat_messages',
          where: 'customer_id = ?',
          whereArgs: [customerId],
          orderBy: 'position, id',
        );
        return rows.isEmpty && !hasGroup ? null : rows.map(_chatJson).toList();
      }
      if (group == 'cart') {
        final rows = await db.query(
          'carts',
          where: 'customer_id = ?',
          whereArgs: [customerId],
          limit: 1,
        );
        if (rows.isEmpty && !hasGroup) return null;
        if (rows.isEmpty) return {'store': null, 'items': []};
        final cart = rows.first;
        final storeId = cart['store_id']?.toString();
        final storeRow = storeId == null ? null : await _storeRow(db, storeId);
        final items = await db.rawQuery(
          '''
          SELECT products.*, cart_items.quantity AS cart_quantity,
                 cart_items.notes AS cart_notes
          FROM cart_items
          JOIN products ON products.id = cart_items.product_id
          WHERE cart_items.customer_id = ?
          ORDER BY cart_items.position, cart_items.id
        ''',
          [customerId],
        );
        return {
          'store': storeRow == null ? null : await _storeJson(db, storeRow),
          'items': [
            for (final item in items)
              {
                'product': await _productJson(db, item),
                'quantity': item['cart_quantity'],
                'notes': item['cart_notes'],
              },
          ],
        };
      }
      if (group == 'wallet') {
        final rows = await db.query(
          'wallets',
          where: 'customer_id = ?',
          whereArgs: [customerId],
          limit: 1,
        );
        if (rows.isEmpty) return null;
        return {
          'balance': rows.first['balance'],
          'coins': rows.first['coins'],
          'vouchersCount': rows.first['vouchers_count'],
        };
      }
    }
    if (key.endsWith('.registration')) {
      final sellerId = _sellerIdFromKey(key);
      final rows = await db.query(
        'seller_registrations',
        where: 'seller_id = ?',
        whereArgs: [sellerId],
        limit: 1,
      );
      if (rows.isEmpty) return hasGroup ? {} : null;
      return {
        'address': rows.first['address'],
        'ownerName': rows.first['owner_name'],
      };
    }
    return null;
  }

  Future<void> _writeNormalized(
    DatabaseExecutor db,
    String key,
    Object? value,
  ) async {
    if (!_isNormalizedKey(key)) {
      await _writeFallback(db, key, value);
      return;
    }
    if (key == 'auth.accounts') {
      await _writeAccounts(db, value);
    } else if (key == 'auth.current_user') {
      await _writeSession(db, value);
    } else if (key == 'customer.stores') {
      await _writeStores(db, value);
    } else if (key == 'customer.products') {
      await _writeProducts(db, value);
    } else if (key == 'seller.menus' || key.endsWith('.menus')) {
      await _writeMenus(db, _sellerIdFromKey(key), value);
    } else if (key == 'seller.orders' || key.endsWith('.orders')) {
      await _writeSellerOrders(db, _sellerIdFromKey(key), value);
    } else if (key == 'seller.profile' || key.endsWith('.profile')) {
      await _writeProfile(db, _sellerIdFromKey(key), value);
    } else if (key.endsWith('.registration')) {
      await _writeRegistration(db, _sellerIdFromKey(key), value);
    } else {
      final parts = _customerKeyParts(key);
      if (parts != null) {
        final (customerId, group) = parts;
        if (group == 'active_orders' || group == 'history_orders') {
          await _writeCustomerOrders(db, customerId, group, value);
        } else if (group == 'chats') {
          await _writeChats(db, customerId, value);
        } else if (group == 'cart') {
          await _writeCart(db, customerId, value);
        } else if (group == 'wallet') {
          await _writeWallet(db, customerId, value);
        }
      }
    }
    await _markGroup(db, key);
    await db.delete('app_data', where: 'key = ?', whereArgs: [key]);
  }

  Future<void> _writeFallback(
    DatabaseExecutor db,
    String key,
    Object? value,
  ) async {
    await db.insert('app_data', {
      'key': key,
      'value': jsonEncode(value),
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> _writeAccounts(DatabaseExecutor db, Object? data) async {
    final accounts = _list(data);
    for (var i = 0; i < accounts.length; i++) {
      final account = _map(accounts[i]);
      final id = _string(account, 'id');
      if (id.isEmpty) continue;
      await _upsert(db, 'users', 'id', id, {
        'name': _string(account, 'name'),
        'email': _string(account, 'email'),
        'phone': _string(account, 'phone'),
        'role': _string(account, 'role', fallback: 'customer'),
        'owner_name': _string(account, 'ownerName'),
        'password_salt': account['passwordSalt']?.toString(),
        'password_hash': account['passwordHash']?.toString(),
        'sort_order': i,
        'is_placeholder': 0,
      });
      final role = _string(account, 'role', fallback: 'customer');
      await db.delete('user_roles', where: 'user_id = ?', whereArgs: [id]);
      await db.insert('user_roles', {'user_id': id, 'role': role});
    }
  }

  Future<Map<String, Object?>> _userAccountJson(
    DatabaseExecutor db,
    Map<String, Object?> row,
  ) async {
    final roles = await db.query(
      'user_roles',
      columns: ['role'],
      where: 'user_id = ?',
      whereArgs: [row['id']],
      orderBy: 'role',
    );
    return {
      'id': row['id'],
      'name': row['name'],
      'email': row['email'],
      'phone': row['phone'],
      'role': row['role'],
      'ownerName': row['owner_name'],
      'roles': roles.map((role) => role['role']).toList(),
      if (row['password_salt'] != null) 'passwordSalt': row['password_salt'],
      if (row['password_hash'] != null) 'passwordHash': row['password_hash'],
    };
  }

  Future<void> _writeSession(DatabaseExecutor db, Object? data) async {
    if (data is! Map) {
      await db.delete('user_sessions', where: 'singleton_id = 1');
      return;
    }
    final user = _map(data);
    final id = _string(user, 'id');
    if (id.isEmpty) return;
    await _ensureUser(db, id, user: user);
    final role = _string(user, 'role', fallback: 'customer');
    await db.delete('user_roles', where: 'user_id = ?', whereArgs: [id]);
    await db.insert('user_roles', {
      'user_id': id,
      'role': role,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    await _upsert(db, 'user_sessions', 'singleton_id', 1, {
      'user_id': id,
      'active_role': role,
    });
  }

  Future<void> _ensureUser(
    DatabaseExecutor db,
    String id, {
    Map<String, dynamic>? user,
    String role = 'seller',
  }) async {
    if (id.isEmpty) return;
    final rows = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isNotEmpty) {
      if (user != null && rows.first['is_placeholder'] == 1) {
        await _upsert(db, 'users', 'id', id, {
          'name': _string(user, 'name'),
          'email': _string(user, 'email'),
          'phone': _string(user, 'phone'),
          'role': _string(user, 'role', fallback: role),
          'owner_name': _string(user, 'ownerName'),
          'is_placeholder': 0,
        });
      }
      return;
    }
    await _upsert(db, 'users', 'id', id, {
      'name': _string(user ?? const {}, 'name'),
      'email': _string(user ?? const {}, 'email'),
      'phone': _string(user ?? const {}, 'phone'),
      'role': _string(user ?? const {}, 'role', fallback: role),
      'owner_name': _string(user ?? const {}, 'ownerName'),
      'password_salt': user?['passwordSalt']?.toString(),
      'password_hash': user?['passwordHash']?.toString(),
      'is_placeholder': user == null ? 1 : 0,
    });
  }

  Future<void> _writeStores(DatabaseExecutor db, Object? data) async {
    final stores = _list(data);
    for (var i = 0; i < stores.length; i++) {
      await _writeStore(db, _map(stores[i]), i);
    }
  }

  Future<void> _writeStore(
    DatabaseExecutor db,
    Map<String, dynamic> store, [
    int position = 0,
  ]) async {
    final id = _string(store, 'id');
    if (id.isEmpty) return;
    final storeId = _string(store, 'id');
    const seededStoreOwners = {
      's1': 'seller_001',
      's2': 'seller_lauk',
      's3': 'seller_iwak',
      's4': 'seller_mamang',
    };
    final sellerId =
        store['sellerId']?.toString() ?? seededStoreOwners[storeId];
    if (sellerId != null && sellerId.isNotEmpty) {
      await _ensureUser(db, sellerId);
      await _detachSellerFromOtherStores(db, sellerId, id);
    }
    final category = _string(store, 'category');
    final categoryId = category.isEmpty
        ? null
        : await _categoryId(db, 'store', category);
    await _upsert(db, 'stores', 'id', id, {
      'seller_id': sellerId,
      'name': _string(store, 'name'),
      'category_id': ?categoryId,
      'description': _string(store, 'subtitle'),
      'address': _string(store, 'address'),
      'rating': _double(store, 'rating'),
      'reviews_count': _int(store, 'reviewsCount'),
      'distance_km': _double(store, 'distanceKm'),
      'delivery_time_minutes': _int(store, 'deliveryTimeMinutes', fallback: 15),
      'image_path': _string(store, 'imagePath'),
      'is_open': _boolInt(store['isOpen'], fallback: 1),
      'sort_order': position,
    });
    final tags = _list(store['tags']).map((tag) => tag.toString()).toList();
    await db.delete('store_tags', where: 'store_id = ?', whereArgs: [id]);
    for (var i = 0; i < tags.length; i++) {
      await db.insert('store_tags', {
        'store_id': id,
        'tag': tags[i],
        'position': i,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    if (store['operatingHours'] != null) {
      await _replaceStoreHours(db, id, store['operatingHours']);
    }
  }

  Future<void> _replaceStoreHours(
    DatabaseExecutor db,
    String storeId,
    Object? hours,
  ) async {
    final entries = <MapEntry<String, String>>[];
    if (hours is Map) {
      for (final entry in hours.entries) {
        entries.add(MapEntry(entry.key.toString(), entry.value.toString()));
      }
    } else if (hours != null && hours.toString().trim().isNotEmpty) {
      final text = hours.toString();
      final parts = text.split(' • ');
      for (var i = 0; i < parts.length; i++) {
        final part = parts[i].trim();
        final colon = part.indexOf(':');
        if (colon == -1) {
          entries.add(MapEntry('Jadwal ${i + 1}', part));
        } else {
          entries.add(
            MapEntry(
              part.substring(0, colon).trim(),
              part.substring(colon + 1).trim(),
            ),
          );
        }
      }
    }
    await db.delete('store_hours', where: 'store_id = ?', whereArgs: [storeId]);
    for (var i = 0; i < entries.length; i++) {
      await db.insert('store_hours', {
        'store_id': storeId,
        'label': entries[i].key,
        'value': entries[i].value,
        'position': i,
      });
    }
  }

  Future<List<Map<String, Object?>>> _storeHours(
    DatabaseExecutor db,
    String storeId,
  ) => db.query(
    'store_hours',
    where: 'store_id = ?',
    whereArgs: [storeId],
    orderBy: 'position',
  );

  Future<List<Map<String, Object?>>> _storeTags(
    DatabaseExecutor db,
    String storeId,
  ) => db.query(
    'store_tags',
    where: 'store_id = ?',
    whereArgs: [storeId],
    orderBy: 'position',
  );

  Future<Map<String, Object?>?> _storeRow(
    DatabaseExecutor db,
    String storeId,
  ) async {
    final rows = await db.query(
      'stores',
      where: 'id = ?',
      whereArgs: [storeId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, dynamic>> _storeJson(
    DatabaseExecutor db,
    Map<String, Object?> row,
  ) async {
    final id = row['id'].toString();
    final hours = await _storeHours(db, id);
    final tags = await _storeTags(db, id);
    final productStats = await db.rawQuery(
      '''
      SELECT MIN(price) AS min_price, MAX(price) AS max_price, COUNT(*) AS count
      FROM products WHERE store_id = ?
    ''',
      [id],
    );
    final stats = productStats.first;
    final minimum = (stats['min_price'] as num?)?.toDouble();
    final maximum = (stats['max_price'] as num?)?.toDouble();
    final count = (stats['count'] as num?)?.toInt() ?? 0;
    final category = await _categoryName(db, row['category_id'] as int?);
    return {
      'id': id,
      'sellerId': row['seller_id'],
      'name': row['name'],
      'subtitle': row['description']?.toString().isNotEmpty == true
          ? row['description']
          : (category ?? ''),
      'address': row['address'],
      'rating': row['rating'],
      'reviewsCount': row['reviews_count'],
      'startingPrice': minimum == null
          ? 'Belum ada menu'
          : '${(minimum / 1000).round()}rb',
      'distanceKm': row['distance_km'],
      'deliveryTimeMinutes': row['delivery_time_minutes'],
      'imagePath': row['image_path'],
      'tags': tags.map((tag) => tag['tag']).toList(),
      'operatingHours': hours
          .map((hour) => '${hour['label']}: ${hour['value']}')
          .join(' • '),
      'isOpen': row['is_open'] == 1,
      'priceRange': minimum == null || maximum == null
          ? 'Belum tersedia'
          : '${(minimum / 1000).round()}-${(maximum / 1000).round()}rb',
      'menuVariations': count,
    };
  }

  Future<void> _writeProducts(DatabaseExecutor db, Object? data) async {
    final products = _list(data);
    final retainedIds = <String>[];
    for (var i = 0; i < products.length; i++) {
      final product = _map(products[i]);
      final id = _string(product, 'id');
      final storeId = _string(
        product,
        'storeId',
        fallback: _legacyStoreIdForProduct(_string(product, 'id')),
      );
      if (id.isEmpty || storeId.isEmpty) continue;
      retainedIds.add(id);
      await _ensureStore(db, storeId);
      await _writeProduct(db, product, i);
    }
    final existing = await db.query('products', columns: ['id']);
    for (final row in existing) {
      final id = row['id'].toString();
      if (!retainedIds.contains(id)) {
        await db.delete('products', where: 'id = ?', whereArgs: [id]);
      }
    }
  }

  Future<void> _writeProduct(
    DatabaseExecutor db,
    Map<String, dynamic> product, [
    int position = 0,
  ]) async {
    final id = _string(product, 'id');
    final storeId = _string(product, 'storeId', fallback: 's1');
    await _ensureStore(db, storeId);
    final category = _string(product, 'category');
    final categoryId = category.isEmpty
        ? null
        : await _categoryId(db, 'product', category);
    await _upsert(db, 'products', 'id', id, {
      'store_id': storeId,
      'name': _string(product, 'name'),
      'description': _string(
        product,
        'subtitle',
        fallback: _string(product, 'description'),
      ),
      'price': _double(product, 'price'),
      'original_price': product['originalPrice'] == null
          ? null
          : _double(product, 'originalPrice'),
      'image_path': _string(product, 'imagePath'),
      'discount_tag': product['discountTag']?.toString(),
      'is_available': _boolInt(product['isAvailable'], fallback: 1),
      'is_preorder': _boolInt(product['isPreOrder']),
      'stock': _int(product, 'stock', fallback: 10),
      'preorder_eta': _string(product, 'preOrderEta', fallback: '1-2 hari'),
      'category_id': ?categoryId,
      if (product.containsKey('isFavorite'))
        'is_favorite': _boolInt(product['isFavorite']),
      'sort_order': position,
    });
  }

  Future<Map<String, dynamic>> _productJson(
    DatabaseExecutor db,
    Map<String, Object?> row,
  ) async => {
    'id': row['id'],
    'storeId': row['store_id'],
    'name': row['name'],
    'subtitle': row['description'],
    'price': row['price'],
    'originalPrice': row['original_price'],
    'imagePath': row['image_path'],
    'discountTag': row['discount_tag'],
    'isAvailable': row['is_available'] == 1,
    'isPreOrder': row['is_preorder'] == 1,
    'stock': row['stock'],
    'preOrderEta': row['preorder_eta'],
  };

  Future<Map<String, Object?>> _productValuesFromMenu(
    DatabaseExecutor db,
    Map<String, dynamic> menu,
    String storeId,
    int position,
  ) async {
    final menuId = _string(menu, 'id');
    final productId = _productIdForMenu(menuId, storeId);
    final categoryName = _string(menu, 'category');
    final categoryId = categoryName.isEmpty
        ? null
        : await _categoryId(db, 'product', categoryName);
    return {
      'store_id': storeId,
      'menu_id': menuId,
      'category_id': categoryId,
      'name': _string(menu, 'name'),
      'description': _string(menu, 'description'),
      'price': _double(menu, 'price'),
      'image_path': _string(menu, 'imagePath'),
      'stock': _int(menu, 'stock'),
      'is_available': _boolInt(menu['isAvailable'], fallback: 1),
      'is_preorder': _boolInt(menu['isPreOrder']),
      'preorder_eta': _string(menu, 'preOrderEta', fallback: '1-2 hari'),
      'is_favorite': _boolInt(menu['isFavorite']),
      'sort_order': position,
      '__product_id': productId,
    };
  }

  String _productIdForMenu(String menuId, String storeId) {
    if (storeId == 's1') {
      return switch (menuId) {
        '1' => 'p1',
        '2' => 'p2',
        '3' => 'p3',
        '4' => 'p4',
        _ => 's1_$menuId',
      };
    }
    if ((storeId == 's2' && menuId == 'p5') ||
        (storeId == 's3' && menuId == 'p6') ||
        (storeId == 's4' && menuId == 'p7')) {
      return menuId;
    }
    return '${storeId}_$menuId';
  }

  String _legacyStoreIdForProduct(String productId) => switch (productId) {
    'p5' => 's2',
    'p6' => 's3',
    'p7' => 's4',
    _ => 's1',
  };

  Future<void> _writeMenus(
    DatabaseExecutor db,
    String sellerId,
    Object? data,
  ) async {
    final existingStore = await _sellerStore(db, sellerId);
    final storeId =
        existingStore?['id']?.toString() ?? _storeIdForSeller(sellerId);
    await _ensureUser(db, sellerId);
    await _ensureStore(db, storeId, sellerId: sellerId);
    final menus = _list(data);
    final retainedIds = <String>[];
    for (var i = 0; i < menus.length; i++) {
      final values = await _productValuesFromMenu(
        db,
        _map(menus[i]),
        storeId,
        i,
      );
      final id = values.remove('__product_id')!.toString();
      retainedIds.add(id);
      await _upsert(db, 'products', 'id', id, values);
    }
    final existing = await db.query(
      'products',
      columns: ['id'],
      where: 'store_id = ? AND menu_id IS NOT NULL',
      whereArgs: [storeId],
    );
    for (final row in existing) {
      final id = row['id'].toString();
      if (!retainedIds.contains(id)) {
        await db.delete('products', where: 'id = ?', whereArgs: [id]);
      }
    }
  }

  Future<Map<String, dynamic>> _menuJson(
    DatabaseExecutor db,
    Map<String, Object?> row,
  ) async => {
    'id': row['menu_id'],
    'name': row['name'],
    'price': row['price'],
    'category':
        await _categoryName(db, row['category_id'] as int?) ?? 'Lainnya',
    'description': row['description'],
    'imagePath': row['image_path'],
    'stock': row['stock'],
    'isAvailable': row['is_available'] == 1,
    'isFavorite': row['is_favorite'] == 1,
    'isPreOrder': row['is_preorder'] == 1,
    'preOrderEta': row['preorder_eta'],
  };

  Future<void> _writeProfile(
    DatabaseExecutor db,
    String sellerId,
    Object? data,
  ) async {
    if (data is! Map) return;
    final profile = _map(data);
    final existingStore = await _sellerStore(db, sellerId);
    final storeId =
        existingStore?['id']?.toString() ?? _storeIdForSeller(sellerId);
    await _ensureUser(db, sellerId);
    await _detachSellerFromOtherStores(db, sellerId, storeId);
    await _ensureStore(db, storeId, sellerId: sellerId);
    final category = _string(profile, 'category');
    final categoryId = category.isEmpty
        ? null
        : await _categoryId(db, 'store', category);
    await _upsert(db, 'stores', 'id', storeId, {
      'seller_id': sellerId,
      'name': _string(profile, 'name'),
      'category_id': ?categoryId,
      'description': _string(profile, 'description'),
      'address': _string(profile, 'address'),
      'phone': _string(profile, 'phone'),
      'email': _string(profile, 'email'),
      'is_halal_certified': _boolInt(profile['isHalalCertified'], fallback: 1),
      'is_open': _boolInt(profile['isOpen'], fallback: 1),
    });
    await _replaceStoreHours(db, storeId, profile['operatingHours']);
  }

  Future<Map<String, Object?>?> _sellerStore(
    DatabaseExecutor db,
    String sellerId,
  ) async {
    final preferred = _storeIdForSeller(sellerId);
    final preferredRow = await _storeRow(db, preferred);
    if (preferredRow != null) return preferredRow;
    final rows = await db.query(
      'stores',
      where: 'seller_id = ?',
      whereArgs: [sellerId],
      orderBy: 'sort_order, id',
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, dynamic>> _profileJson(
    DatabaseExecutor db,
    Map<String, Object?> row,
  ) async {
    final hours = await _storeHours(db, row['id'].toString());
    return {
      'name': row['name'],
      'category':
          await _categoryName(db, row['category_id'] as int?) ??
          'Makanan & Minuman',
      'description': row['description'],
      'address': row['address'],
      'phone': row['phone'],
      'email': row['email'],
      'isHalalCertified': row['is_halal_certified'] == 1,
      'isOpen': row['is_open'] == 1,
      'operatingHours': {
        for (final hour in hours) hour['label']: hour['value'],
      },
    };
  }

  Future<void> _writeRegistration(
    DatabaseExecutor db,
    String sellerId,
    Object? data,
  ) async {
    if (data is! Map) return;
    final registration = _map(data);
    await _ensureUser(db, sellerId);
    await _upsert(db, 'seller_registrations', 'seller_id', sellerId, {
      'address': _string(registration, 'address'),
      'owner_name': _string(registration, 'ownerName'),
    });
  }

  Future<void> _writeCustomerOrders(
    DatabaseExecutor db,
    String customerId,
    String group,
    Object? data,
  ) async {
    await _ensureUser(
      db,
      customerId,
      role: customerId == 'guest' ? 'guest' : 'customer',
    );
    final bucket = group == 'active_orders' ? 'active' : 'history';
    await db.update(
      'orders',
      {'customer_bucket': 'none'},
      where: 'customer_id = ? AND customer_bucket = ?',
      whereArgs: [customerId, bucket],
    );
    final orders = _list(data);
    for (var i = 0; i < orders.length; i++) {
      await _writeOrder(
        db,
        _map(orders[i]),
        customerId: customerId,
        bucket: bucket,
        position: i,
      );
    }
  }

  Future<void> _writeSellerOrders(
    DatabaseExecutor db,
    String sellerId,
    Object? data,
  ) async {
    await _ensureUser(db, sellerId);
    final sellerStore = await _sellerStore(db, sellerId);
    final resolvedStoreId =
        sellerStore?['id']?.toString() ?? _storeIdForSeller(sellerId);
    await _ensureStore(db, resolvedStoreId, sellerId: sellerId);
    final orders = _list(data);
    final retainedIds = <String>[];
    for (var i = 0; i < orders.length; i++) {
      final orderMap = _map(orders[i]);
      final rawStoreId = _string(orderMap, 'storeId');
      if (rawStoreId.isEmpty ||
          (sellerId != 'seller_001' && rawStoreId == 's1')) {
        orderMap['storeId'] = resolvedStoreId;
      }
      final orderId = _string(orderMap, 'orderId');
      if (orderId.isNotEmpty) retainedIds.add(orderId);
      await _writeOrder(
        db,
        orderMap,
        sellerId: sellerId,
        resolvedSellerStoreId: resolvedStoreId,
        position: i,
      );
    }
    final existingSellerOrders = await db.rawQuery(
      '''
      SELECT orders.id FROM orders
      JOIN stores ON stores.id = orders.store_id
      WHERE stores.seller_id = ? AND orders.seller_status IS NOT NULL
      ''',
      [sellerId],
    );
    for (final row in existingSellerOrders) {
      final id = row['id'].toString();
      if (!retainedIds.contains(id)) {
        await db.update(
          'orders',
          {'seller_status': null},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    }
  }

  Future<void> _writeOrder(
    DatabaseExecutor db,
    Map<String, dynamic> json, {
    String? customerId,
    String? sellerId,
    String? resolvedSellerStoreId,
    String bucket = 'none',
    int position = 0,
  }) async {
    final orderId = _string(json, 'orderId');
    if (orderId.isEmpty) return;
    final storeSnapshot = json['store'] is Map
        ? _map(json['store'])
        : <String, dynamic>{};
    var storeId = _string(
      json,
      'storeId',
      fallback: _string(storeSnapshot, 'id'),
    );
    if (storeId.isEmpty && sellerId != null) {
      storeId = resolvedSellerStoreId ?? _storeIdForSeller(sellerId);
    }
    if (storeId.isEmpty) {
      final storeName = _string(json, 'storeName');
      final rows = await db.query(
        'stores',
        where: 'name = ?',
        whereArgs: [storeName],
        limit: 1,
      );
      storeId = rows.isEmpty ? 's1' : rows.first['id'].toString();
    }
    if (sellerId != null) {
      final targetStore = await _storeRow(db, storeId);
      final targetOwner = targetStore?['seller_id']?.toString();
      if (targetStore != null &&
          targetOwner != null &&
          targetOwner.isNotEmpty &&
          targetOwner != sellerId) {
        storeId = resolvedSellerStoreId ?? _storeIdForSeller(sellerId);
      }
    }
    await _ensureStore(
      db,
      storeId,
      sellerId: storeSnapshot['sellerId']?.toString() ?? sellerId,
      name: _string(
        json,
        'storeName',
        fallback: _string(storeSnapshot, 'name', fallback: 'Toko'),
      ),
      imagePath: _string(
        json,
        'storeImagePath',
        fallback: _string(storeSnapshot, 'imagePath'),
      ),
    );
    final sellerCustomerId = _string(json, 'customerId');
    final resolvedCustomerId =
        customerId ?? (sellerCustomerId.isEmpty ? null : sellerCustomerId);
    if (resolvedCustomerId != null) {
      await _ensureUser(db, resolvedCustomerId, role: 'customer');
    }
    final status = _string(json, 'status', fallback: 'Baru');
    final createdAt = _string(
      json,
      'createdAt',
      fallback: DateTime.now().toIso8601String(),
    );
    final values = <String, Object?>{
      'store_id': storeId,
      'order_time': _string(json, 'orderTime'),
      'total_price': _double(json, 'totalPrice'),
      'delivery_address': _string(json, 'deliveryAddress'),
      'payment_method': _string(json, 'paymentMethod'),
      'created_at': createdAt,
      'is_preorder': _boolInt(json['isPreOrder']),
      if (resolvedCustomerId != null && customerId == null)
        'customer_id': resolvedCustomerId,
      if (json['deliveryFee'] != null && customerId == null)
        'delivery_fee': _double(json, 'deliveryFee'),
      if (customerId != null) ...{
        'customer_id': customerId,
        'customer_bucket': bucket,
        'customer_status': status,
        'items_summary': _string(json, 'items'),
        'delivery_fee': _double(json, 'deliveryFee'),
        'estimated_minutes': _int(json, 'estimatedMinutes', fallback: 15),
        'is_completed': _boolInt(json['isCompleted']),
        'store_name_snapshot': _string(
          json,
          'storeName',
          fallback: _string(storeSnapshot, 'name'),
        ),
        'store_image_snapshot': _string(
          json,
          'storeImagePath',
          fallback: _string(storeSnapshot, 'imagePath'),
        ),
      },
      if (sellerId != null) ...{
        'seller_status': status,
        'order_type': _string(json, 'orderType'),
        'customer_name_snapshot': _string(json, 'customerName'),
      },
    };
    await _upsert(db, 'orders', 'id', orderId, values);
    final customerItems = json['orderItems'];
    if (customerItems is List) {
      await _writeCustomerOrderItems(db, orderId, storeId, customerItems);
    } else if (json['items'] is List) {
      final existing = await db.query(
        'order_items',
        where: 'order_id = ?',
        whereArgs: [orderId],
        limit: 1,
      );
      if (existing.isEmpty) {
        await _writeSellerOrderItems(
          db,
          orderId,
          storeId,
          _list(json['items']),
        );
      }
    }
  }

  Future<void> _writeCustomerOrderItems(
    DatabaseExecutor db,
    String orderId,
    String storeId,
    List<dynamic> items,
  ) async {
    await db.delete('order_items', where: 'order_id = ?', whereArgs: [orderId]);
    for (var i = 0; i < items.length; i++) {
      final item = _map(items[i]);
      final product = item['product'] is Map
          ? _map(item['product'])
          : <String, dynamic>{};
      final productId = _string(product, 'id');
      final knownProduct = productId.isEmpty
          ? <Map<String, Object?>>[]
          : await db.query(
              'products',
              where: 'id = ?',
              whereArgs: [productId],
              limit: 1,
            );
      final insert = <String, Object?>{
        'order_id': orderId,
        'product_id': knownProduct.isEmpty ? null : productId,
        'product_name': _string(product, 'name'),
        'product_subtitle': _string(product, 'subtitle'),
        'unit_price': _double(product, 'price'),
        'original_price': product['originalPrice'] == null
            ? null
            : _double(product, 'originalPrice'),
        'image_path': _string(product, 'imagePath'),
        'discount_tag': product['discountTag']?.toString(),
        'product_available': _boolInt(product['isAvailable'], fallback: 1),
        'is_preorder': _boolInt(product['isPreOrder']),
        'stock': _int(product, 'stock'),
        'preorder_eta': _string(product, 'preOrderEta', fallback: '1-2 hari'),
        'quantity': _int(item, 'quantity', fallback: 1),
        'notes': _string(item, 'notes'),
        'size_text': '1 box',
        'position': i,
      };
      await db.insert('order_items', insert);
    }
  }

  Future<void> _writeSellerOrderItems(
    DatabaseExecutor db,
    String orderId,
    String storeId,
    List<dynamic> items,
  ) async {
    await db.delete('order_items', where: 'order_id = ?', whereArgs: [orderId]);
    for (var i = 0; i < items.length; i++) {
      final item = _map(items[i]);
      final productRows = await db.query(
        'products',
        where: 'store_id = ? AND name = ?',
        whereArgs: [storeId, _string(item, 'name').replaceAll(' (PO)', '')],
        limit: 1,
      );
      final product = productRows.isEmpty
          ? <String, Object?>{}
          : productRows.first;
      await db.insert('order_items', {
        'order_id': orderId,
        'product_id': product['id'],
        'product_name': product['name'] ?? _string(item, 'name'),
        'product_subtitle': product['description'] ?? '',
        'unit_price': product['price'] ?? 0,
        'original_price': product['original_price'],
        'image_path': product['image_path'] ?? '',
        'discount_tag': product['discount_tag'],
        'product_available': product['is_available'] ?? 1,
        'is_preorder': product['is_preorder'] ?? 0,
        'stock': product['stock'] ?? 0,
        'preorder_eta': product['preorder_eta'] ?? '1-2 hari',
        'quantity': _int(item, 'qty', fallback: 1),
        'notes': '',
        'size_text': _string(item, 'size', fallback: '1 box'),
        'position': i,
      });
    }
  }

  Future<List<Map<String, Object?>>> _orderItems(
    DatabaseExecutor db,
    String orderId,
  ) => db.query(
    'order_items',
    where: 'order_id = ?',
    whereArgs: [orderId],
    orderBy: 'position, id',
  );

  Future<Map<String, dynamic>> _customerOrderJson(
    DatabaseExecutor db,
    Map<String, Object?> row,
  ) async {
    final storeRow = await _storeRow(db, row['store_id'].toString());
    final items = await _orderItems(db, row['id'].toString());
    final store = storeRow == null ? null : await _storeJson(db, storeRow);
    return {
      'orderId': row['id'],
      'storeName': row['store_name_snapshot']?.toString().isNotEmpty == true
          ? row['store_name_snapshot']
          : (store?['name'] ?? ''),
      'items': row['items_summary'] ?? '',
      'totalPrice': row['total_price'],
      'status': row['customer_status'] ?? row['seller_status'] ?? 'Baru',
      'orderTime': row['order_time'],
      'storeImagePath':
          row['store_image_snapshot']?.toString().isNotEmpty == true
          ? row['store_image_snapshot']
          : (store?['imagePath'] ?? ''),
      'estimatedMinutes': row['estimated_minutes'],
      'isCompleted': row['is_completed'] == 1,
      'isPreOrder': row['is_preorder'] == 1,
      'orderItems': [
        for (final item in items)
          {
            'product': _orderProductJson(item, row['store_id'].toString()),
            'quantity': item['quantity'],
            'notes': item['notes'],
          },
      ],
      'deliveryAddress': row['delivery_address'],
      'paymentMethod': row['payment_method'],
      'deliveryFee': row['delivery_fee'],
      'createdAt': row['created_at'],
      'store': ?store,
    };
  }

  Map<String, dynamic> _orderProductJson(
    Map<String, Object?> item,
    String storeId,
  ) => {
    'id': item['product_id'] ?? 'snapshot_${item['id']}',
    'storeId': storeId,
    'name': item['product_name'],
    'subtitle': item['product_subtitle'],
    'price': item['unit_price'],
    'originalPrice': item['original_price'],
    'imagePath': item['image_path'],
    'discountTag': item['discount_tag'],
    'isAvailable': item['product_available'] == 1,
    'isPreOrder': item['is_preorder'] == 1,
    'stock': item['stock'],
    'preOrderEta': item['preorder_eta'],
  };

  Future<Map<String, dynamic>> _sellerOrderJson(
    DatabaseExecutor db,
    Map<String, Object?> row,
  ) async {
    final items = await _orderItems(db, row['id'].toString());
    final customerId = row['customer_id']?.toString();
    var customerPhone = '';
    if (customerId != null && customerId.isNotEmpty) {
      final userRows = await db.query(
        'users',
        columns: ['phone'],
        where: 'id = ?',
        whereArgs: [customerId],
        limit: 1,
      );
      if (userRows.isNotEmpty) {
        customerPhone = userRows.first['phone']?.toString() ?? '';
      }
    }
    return {
      'orderId': row['id'],
      'storeId': row['store_id'],
      'customerId': ?customerId,
      'customerName': row['customer_name_snapshot'] ?? 'Pelanggan MariRasa',
      'customerPhone': customerPhone,
      'orderTime': row['order_time'],
      'orderType': row['order_type'],
      'items': [
        for (final item in items)
          {
            'name':
                '${item['product_name']}${item['is_preorder'] == 1 ? ' (PO)' : ''}',
            'qty': item['quantity'],
            'size': item['notes']?.toString().isNotEmpty == true
                ? '(${item['notes']})'
                : item['size_text'],
          },
      ],
      'totalPrice': row['total_price'],
      'deliveryFee': row['delivery_fee'] ?? 0,
      'status': row['seller_status'] ?? 'Baru',
      'isPreOrder': row['is_preorder'] == 1,
      'createdAt': row['created_at'],
      'deliveryAddress': row['delivery_address'],
      'paymentMethod': row['payment_method'],
    };
  }

  Future<void> _writeCart(
    DatabaseExecutor db,
    String customerId,
    Object? data,
  ) async {
    await _ensureUser(
      db,
      customerId,
      role: customerId == 'guest' ? 'guest' : 'customer',
    );
    final cart = data is Map ? _map(data) : <String, dynamic>{};
    final storeData = cart['store'] is Map
        ? _map(cart['store'])
        : <String, dynamic>{};
    final storeId = _string(storeData, 'id');
    if (storeId.isNotEmpty) await _writeStore(db, storeData);
    await _upsert(db, 'carts', 'customer_id', customerId, {
      'store_id': storeId.isEmpty ? null : storeId,
    });
    await db.delete(
      'cart_items',
      where: 'customer_id = ?',
      whereArgs: [customerId],
    );
    final items = _list(cart['items']);
    for (var i = 0; i < items.length; i++) {
      final item = _map(items[i]);
      final product = item['product'] is Map
          ? _map(item['product'])
          : <String, dynamic>{};
      final productId = _string(product, 'id');
      if (productId.isEmpty) continue;
      final knownProduct = await db.query(
        'products',
        where: 'id = ?',
        whereArgs: [productId],
        limit: 1,
      );
      if (knownProduct.isEmpty) await _writeProduct(db, product, i);
      await db.insert('cart_items', {
        'customer_id': customerId,
        'product_id': productId,
        'quantity': _int(item, 'quantity', fallback: 1),
        'notes': _string(item, 'notes'),
        'position': i,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> _writeChats(
    DatabaseExecutor db,
    String customerId,
    Object? data,
  ) async {
    await _ensureUser(
      db,
      customerId,
      role: customerId == 'guest' ? 'guest' : 'customer',
    );
    await db.delete(
      'chat_messages',
      where: 'customer_id = ?',
      whereArgs: [customerId],
    );
    final chats = _list(data);
    for (var i = 0; i < chats.length; i++) {
      final chat = _map(chats[i]);
      await db.insert('chat_messages', {
        'id': _string(chat, 'id'),
        'customer_id': customerId,
        'sender': _string(chat, 'sender'),
        'message': _string(chat, 'message'),
        'time_label': _string(chat, 'time'),
        'avatar_path': _string(chat, 'avatarPath'),
        'is_read': _boolInt(chat['isRead'], fallback: 1),
        'is_merchant': _boolInt(chat['isMerchant']),
        'is_courier': _boolInt(chat['isCourier']),
        'is_promo': _boolInt(chat['isPromo']),
        'order_id': chat['orderId']?.toString(),
        'driver_id': chat['driverId']?.toString(),
        'position': i,
      });
    }
  }

  Map<String, dynamic> _chatJson(Map<String, Object?> row) => {
    'id': row['id'],
    'sender': row['sender'],
    'message': row['message'],
    'time': row['time_label'],
    'avatarPath': row['avatar_path'],
    'isRead': row['is_read'] == 1,
    'isMerchant': row['is_merchant'] == 1,
    'isCourier': row['is_courier'] == 1,
    'isPromo': row['is_promo'] == 1,
    'orderId': ?row['order_id'],
    'driverId': ?row['driver_id'],
  };

  Future<void> _writeWallet(
    DatabaseExecutor db,
    String customerId,
    Object? data,
  ) async {
    await _ensureUser(
      db,
      customerId,
      role: customerId == 'guest' ? 'guest' : 'customer',
    );
    final wallet = data is Map ? _map(data) : <String, dynamic>{};
    await _upsert(db, 'wallets', 'customer_id', customerId, {
      'balance': _double(wallet, 'balance'),
      'coins': _int(wallet, 'coins'),
      'vouchers_count': _int(wallet, 'vouchersCount'),
    });
  }

  Future<void> _detachSellerFromOtherStores(
    DatabaseExecutor db,
    String sellerId,
    String keepStoreId,
  ) async {
    if (sellerId.isEmpty) return;
    await db.update(
      'stores',
      {'seller_id': null},
      where: 'seller_id = ? AND id != ?',
      whereArgs: [sellerId, keepStoreId],
    );
  }

  Future<void> _ensureStore(
    DatabaseExecutor db,
    String storeId, {
    String? sellerId,
    String name = '',
    String imagePath = '',
  }) async {
    if (storeId.isEmpty) return;
    final existing = await _storeRow(db, storeId);
    if (existing != null) return;
    var assignedSellerId = sellerId;
    if (assignedSellerId != null && assignedSellerId.isNotEmpty) {
      await _ensureUser(db, assignedSellerId);
      final owned = await db.query(
        'stores',
        columns: ['id'],
        where: 'seller_id = ?',
        whereArgs: [assignedSellerId],
        limit: 1,
      );
      if (owned.isNotEmpty) {
        assignedSellerId = null;
      }
    }
    await _upsert(db, 'stores', 'id', storeId, {
      'seller_id': assignedSellerId,
      'name': name,
      'description': '',
      'address': '',
      'phone': '',
      'email': '',
      'is_halal_certified': 1,
      'is_open': 1,
      'rating': 0,
      'reviews_count': 0,
      'distance_km': 0,
      'delivery_time_minutes': 15,
      'image_path': imagePath,
      'sort_order': 9999,
    });
  }

  Future<int> _categoryId(DatabaseExecutor db, String kind, String name) async {
    await db.insert('categories', {
      'kind': kind,
      'name': name,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    final rows = await db.query(
      'categories',
      columns: ['id'],
      where: 'kind = ? AND name = ?',
      whereArgs: [kind, name],
      limit: 1,
    );
    return rows.first['id'] as int;
  }

  Future<String?> _categoryName(DatabaseExecutor db, int? categoryId) async {
    if (categoryId == null) return null;
    final rows = await db.query(
      'categories',
      columns: ['name'],
      where: 'id = ?',
      whereArgs: [categoryId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['name']?.toString();
  }

  Future<void> _upsert(
    DatabaseExecutor db,
    String table,
    String idColumn,
    Object id,
    Map<String, Object?> values,
  ) async {
    final existing = await db.query(
      table,
      where: '$idColumn = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (existing.isEmpty) {
      await db.insert(table, {idColumn: id, ...values});
    } else if (values.isNotEmpty) {
      await db.update(table, values, where: '$idColumn = ?', whereArgs: [id]);
    }
  }

  Future<void> _markGroup(DatabaseExecutor db, String key) async {
    await db.insert('normalized_groups', {
      'data_key': key,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  String _sellerIdFromKey(String key) {
    if (key.startsWith('seller.user.')) {
      final parts = key.split('.');
      if (parts.length >= 4) return parts[2];
    }
    return 'seller_001';
  }

  String _storeIdForSeller(String sellerId) => switch (sellerId) {
    'seller_001' => 's1',
    'seller_lauk' => 's2',
    'seller_iwak' => 's3',
    'seller_mamang' => 's4',
    _ => 'store_$sellerId',
  };

  (String, String)? _customerKeyParts(String key) {
    if (!key.startsWith('customer.user.')) return null;
    final parts = key.split('.');
    if (parts.length < 4) return null;
    return (parts[2], parts.sublist(3).join('.'));
  }

  List<dynamic> _list(Object? value) => value is List ? value : const [];

  Map<String, dynamic> _map(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  String _string(
    Map<String, dynamic> data,
    String key, {
    String fallback = '',
  }) => data[key]?.toString() ?? fallback;

  double _double(
    Map<String, dynamic> data,
    String key, {
    double fallback = 0,
  }) =>
      (data[key] as num?)?.toDouble() ??
      double.tryParse(data[key]?.toString() ?? '') ??
      fallback;

  int _int(Map<String, dynamic> data, String key, {int fallback = 0}) =>
      (data[key] as num?)?.toInt() ??
      int.tryParse(data[key]?.toString() ?? '') ??
      fallback;

  int _boolInt(Object? value, {int fallback = 0}) => value is bool
      ? (value ? 1 : 0)
      : value is num
      ? (value != 0 ? 1 : 0)
      : fallback;
}

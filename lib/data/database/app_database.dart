import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import '../../core/constants/db_constants.dart';

class AppDatabase {
  static Database? _database;

  static Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  static Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, DbConstants.databaseName);

    return openDatabase(
      path,
      version: DbConstants.databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: _onConfigure,
      onOpen: (db) => db.execute('PRAGMA foreign_keys = ON'),
    );
  }

  static Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
    await db.rawQuery('PRAGMA journal_mode = WAL');
    await db.execute('PRAGMA synchronous = FULL');
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${DbConstants.tableClients} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL,
        apellido TEXT NOT NULL,
        cedula TEXT NOT NULL UNIQUE,
        telefono TEXT NOT NULL,
        direccion TEXT,
        nota TEXT,
        fecha_registro TEXT NOT NULL,
        activo INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableLoans} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client_id INTEGER NOT NULL,
        capital REAL NOT NULL,
        interest_rate REAL NOT NULL,
        loan_date TEXT NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('weekly', 'monthly')),
        status TEXT NOT NULL DEFAULT 'active' CHECK(status IN ('active', 'paid', 'overdue', 'defaulted', 'cancelled')),
        capital_paid REAL NOT NULL DEFAULT 0,
        interest_paid REAL NOT NULL DEFAULT 0,
        cumulative_interest INTEGER NOT NULL DEFAULT 1,
        late_fee_rate REAL NOT NULL DEFAULT 0,
        late_fee_grace_days INTEGER NOT NULL DEFAULT 0,
        next_payment_date TEXT,
        notes TEXT,
        created_at TEXT NOT NULL DEFAULT (datetime('now')),
        FOREIGN KEY (client_id) REFERENCES clients(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tablePayments} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        loan_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        capital_amount REAL NOT NULL DEFAULT 0,
        interest_amount REAL NOT NULL DEFAULT 0,
        late_fee_amount REAL NOT NULL DEFAULT 0,
        payment_date TEXT NOT NULL,
        receipt_number TEXT,
        type TEXT NOT NULL DEFAULT 'partial' CHECK(type IN ('capital', 'interest', 'partial')),
        notes TEXT,
        created_at TEXT NOT NULL DEFAULT (datetime('now')),
        FOREIGN KEY (loan_id) REFERENCES loans(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableReceipts} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        receipt_number TEXT NOT NULL UNIQUE,
        payment_id INTEGER NOT NULL,
        loan_id INTEGER NOT NULL,
        client_id INTEGER NOT NULL,
        business_name TEXT NOT NULL,
        client_name TEXT NOT NULL,
        client_id_number TEXT NOT NULL,
        client_phone TEXT NOT NULL DEFAULT '',
        payment_method TEXT NOT NULL DEFAULT 'Efectivo',
        amount_paid REAL NOT NULL,
        previous_balance REAL NOT NULL,
        current_balance REAL NOT NULL,
        remaining_capital REAL NOT NULL,
        interest_amount REAL NOT NULL,
        late_fee_amount REAL NOT NULL DEFAULT 0,
        date_time TEXT NOT NULL,
        next_payment_date TEXT,
        is_fully_paid INTEGER NOT NULL DEFAULT 0,
        signature TEXT,
        qr_data TEXT,
        created_at TEXT NOT NULL DEFAULT (datetime('now')),
        FOREIGN KEY (payment_id) REFERENCES payments(id) ON DELETE CASCADE,
        FOREIGN KEY (loan_id) REFERENCES loans(id) ON DELETE CASCADE,
        FOREIGN KEY (client_id) REFERENCES clients(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableBusinessSettings} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        business_name TEXT NOT NULL DEFAULT 'Mi Negocio',
        logo_path TEXT,
        address TEXT,
        phone TEXT,
        email TEXT,
        rnc TEXT,
        default_cumulative_interest INTEGER NOT NULL DEFAULT 1,
        default_loan_type TEXT NOT NULL DEFAULT 'weekly',
        backup_interval_hours INTEGER NOT NULL DEFAULT 24,
        auto_backup_enabled INTEGER NOT NULL DEFAULT 0,
        notifications_enabled INTEGER NOT NULL DEFAULT 1,
        dark_mode INTEGER NOT NULL DEFAULT 0,
        language TEXT NOT NULL DEFAULT 'es',
        default_paper_size TEXT NOT NULL DEFAULT 'mm80',
        late_fee_enabled INTEGER NOT NULL DEFAULT 0,
        late_fee_rate REAL NOT NULL DEFAULT 5,
        late_fee_grace_days INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableBackupHistory} (
        id TEXT PRIMARY KEY,
        file_name TEXT NOT NULL,
        file_size REAL NOT NULL,
        created_at TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'success',
        sync_status TEXT NOT NULL DEFAULT 'synced',
        google_drive_file_id TEXT,
        integrity_hash TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableNotifications} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        type TEXT NOT NULL,
        loan_id INTEGER,
        client_id INTEGER,
        is_read INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL DEFAULT (datetime('now')),
        FOREIGN KEY (loan_id) REFERENCES loans(id) ON DELETE CASCADE,
        FOREIGN KEY (client_id) REFERENCES clients(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_clients_nombre ON clients(nombre COLLATE NOCASE);
    ''');
    await db.execute('''
      CREATE INDEX idx_clients_apellido ON clients(apellido COLLATE NOCASE);
    ''');
    await db.execute('''
      CREATE INDEX idx_clients_cedula ON clients(cedula);
    ''');
    await db.execute('''
      CREATE INDEX idx_clients_telefono ON clients(telefono);
    ''');
    await db.execute('''
      CREATE INDEX idx_loans_client_id ON loans(client_id);
    ''');
    await db.execute('''
      CREATE INDEX idx_loans_status ON loans(status);
    ''');
    await db.execute('''
      CREATE INDEX idx_loans_next_payment ON loans(next_payment_date);
    ''');
    await db.execute('''
      CREATE INDEX idx_payments_loan_id ON payments(loan_id);
    ''');
    await db.execute('''
      CREATE INDEX idx_payments_date ON payments(payment_date);
    ''');

    await db.insert(DbConstants.tableBusinessSettings, {
      'business_name': 'Mi Negocio',
      'default_cumulative_interest': 1,
      'default_loan_type': 'weekly',
      'backup_interval_hours': 24,
      'auto_backup_enabled': 0,
      'notifications_enabled': 1,
      'dark_mode': 0,
      'language': 'es',
      'default_paper_size': 'mm80',
      'late_fee_enabled': 0,
      'late_fee_rate': 5,
      'late_fee_grace_days': 0,
    });
  }

  static Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        ALTER TABLE ${DbConstants.tableReceipts}
        ADD COLUMN client_phone TEXT NOT NULL DEFAULT ''
      ''');
      await db.execute('''
        ALTER TABLE ${DbConstants.tableReceipts}
        ADD COLUMN payment_method TEXT NOT NULL DEFAULT 'Efectivo'
      ''');
    }
    if (oldVersion < 3) {
      await db.execute('''
        ALTER TABLE ${DbConstants.tableReceipts}
        ADD COLUMN next_payment_date TEXT
      ''');
      await db.execute('''
        ALTER TABLE ${DbConstants.tableReceipts}
        ADD COLUMN is_fully_paid INTEGER NOT NULL DEFAULT 0
      ''');
    }
    if (oldVersion < 4) {
      await db.execute('''
        ALTER TABLE ${DbConstants.tableBusinessSettings}
        ADD COLUMN default_paper_size TEXT NOT NULL DEFAULT 'mm80'
      ''');
    }
    if (oldVersion < 5) {
      await db.execute('''
        ALTER TABLE ${DbConstants.tableLoans}
        ADD COLUMN late_fee_rate REAL NOT NULL DEFAULT 0
      ''');
      await db.execute('''
        ALTER TABLE ${DbConstants.tableLoans}
        ADD COLUMN late_fee_grace_days INTEGER NOT NULL DEFAULT 0
      ''');
      await db.execute('''
        ALTER TABLE ${DbConstants.tablePayments}
        ADD COLUMN late_fee_amount REAL NOT NULL DEFAULT 0
      ''');
      await db.execute('''
        ALTER TABLE ${DbConstants.tableReceipts}
        ADD COLUMN late_fee_amount REAL NOT NULL DEFAULT 0
      ''');
      await db.execute('''
        ALTER TABLE ${DbConstants.tableBusinessSettings}
        ADD COLUMN late_fee_enabled INTEGER NOT NULL DEFAULT 0
      ''');
      await db.execute('''
        ALTER TABLE ${DbConstants.tableBusinessSettings}
        ADD COLUMN late_fee_rate REAL NOT NULL DEFAULT 5
      ''');
      await db.execute('''
        ALTER TABLE ${DbConstants.tableBusinessSettings}
        ADD COLUMN late_fee_grace_days INTEGER NOT NULL DEFAULT 0
      ''');
    }
  }

  static Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }

  static Future<void> deleteDatabase() async {
    await close();
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, DbConstants.databaseName);
    await databaseFactory.deleteDatabase(path);
  }
}

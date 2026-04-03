import aiosqlite
import os

DB_PATH = os.environ.get(
    'PHARMACY_DB_PATH',
    os.path.join(os.path.dirname(__file__), "../db/pharmacy.db")
)

async def init_db():
    async with aiosqlite.connect(DB_PATH) as db:
        await db.execute("PRAGMA foreign_keys = ON")
        # Units table
        await db.execute("""
            CREATE TABLE IF NOT EXISTS units (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL UNIQUE,
                is_small BOOLEAN DEFAULT 0
            )
        """)
        
        # Departments table
        await db.execute("""
            CREATE TABLE IF NOT EXISTS departments (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL UNIQUE
            )
        """)
        
        # Products table — conversion_rate removed, now lives per stock_in batch
        await db.execute("""
            CREATE TABLE IF NOT EXISTS products (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL UNIQUE,
                big_unit_id INTEGER,
                small_unit_id INTEGER,
                current_quantity REAL DEFAULT 0.0,
                FOREIGN KEY (big_unit_id) REFERENCES units (id),
                FOREIGN KEY (small_unit_id) REFERENCES units (id)
            )
        """)
        
        # Stock In table (FIFO Batches) — now has its own conversion_rate and entry unit type
        await db.execute("""
            CREATE TABLE IF NOT EXISTS stock_in (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                product_id INTEGER NOT NULL,
                quantity REAL NOT NULL,
                purchase_price_per_small REAL NOT NULL,
                remaining_quantity REAL NOT NULL,
                conversion_rate REAL NOT NULL DEFAULT 1.0,
                is_big_unit BOOLEAN DEFAULT 1,
                entered_quantity REAL,
                entered_price REAL,
                expiration_date TEXT,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                FOREIGN KEY (product_id) REFERENCES products (id)
            )
        """)
        
        # Stock Out Header
        await db.execute("""
            CREATE TABLE IF NOT EXISTS stock_out_header (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                department_id INTEGER NOT NULL,
                doc_number TEXT NOT NULL,
                date TEXT NOT NULL,
                total_amount REAL DEFAULT 0.0,
                FOREIGN KEY (department_id) REFERENCES departments (id)
            )
        """)
        
        # Stock Out Items
        await db.execute("""
            CREATE TABLE IF NOT EXISTS stock_out_items (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                header_id INTEGER NOT NULL,
                product_id INTEGER NOT NULL,
                requested_qty REAL NOT NULL,
                given_qty REAL NOT NULL,
                is_big_unit BOOLEAN DEFAULT 0,
                price_at_sale REAL NOT NULL,
                total_price REAL NOT NULL,
                FOREIGN KEY (header_id) REFERENCES stock_out_header (id),
                FOREIGN KEY (product_id) REFERENCES products (id)
            )
        """)

        # Exact batch usage for each stock-out item, so deletes can restore inventory correctly
        await db.execute("""
            CREATE TABLE IF NOT EXISTS stock_out_batch_usage (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                stock_out_item_id INTEGER NOT NULL,
                stock_in_id INTEGER NOT NULL,
                quantity REAL NOT NULL,
                FOREIGN KEY (stock_out_item_id) REFERENCES stock_out_items (id),
                FOREIGN KEY (stock_in_id) REFERENCES stock_in (id)
            )
        """)
        
        # --- Migrations for existing databases ---
        
        # Add conversion_rate to stock_in if it doesn't exist
        try:
            await db.execute("ALTER TABLE stock_in ADD COLUMN conversion_rate REAL NOT NULL DEFAULT 1.0")
        except aiosqlite.OperationalError:
            pass  # Column already exists
            
        # Add expiration_date column to stock_in table if it doesn't exist
        try:
            await db.execute("ALTER TABLE stock_in ADD COLUMN expiration_date TEXT")
        except aiosqlite.OperationalError:
            pass  # Column already exists

        # Add is_big_unit to stock_in if it doesn't exist
        try:
            await db.execute("ALTER TABLE stock_in ADD COLUMN is_big_unit BOOLEAN DEFAULT 1")
        except aiosqlite.OperationalError:
            pass  # Column already exists

        try:
            await db.execute("ALTER TABLE stock_in ADD COLUMN entered_quantity REAL")
            await db.execute("UPDATE stock_in SET entered_quantity = quantity / conversion_rate WHERE is_big_unit = 1 AND entered_quantity IS NULL")
            await db.execute("UPDATE stock_in SET entered_quantity = quantity WHERE is_big_unit = 0 AND entered_quantity IS NULL")
            
            await db.execute("ALTER TABLE stock_in ADD COLUMN entered_price REAL")
            await db.execute("UPDATE stock_in SET entered_price = purchase_price_per_small * conversion_rate WHERE is_big_unit = 1 AND entered_price IS NULL")
            await db.execute("UPDATE stock_in SET entered_price = purchase_price_per_small WHERE is_big_unit = 0 AND entered_price IS NULL")
        except aiosqlite.OperationalError:
            pass  # Column already exists

        # Add is_big_unit to stock_out_items if it doesn't exist
        try:
            await db.execute("ALTER TABLE stock_out_items ADD COLUMN is_big_unit BOOLEAN DEFAULT 0")
        except aiosqlite.OperationalError:
            pass  # Column already exists

        # Migrate: if products table still has conversion_rate, copy values to stock_in entries
        try:
            # Check if products table has conversion_rate column
            async with db.execute("SELECT conversion_rate FROM products LIMIT 1") as cursor:
                pass  # Column exists, do migration
            
            # Copy product's conversion_rate to its stock_in rows that still have default
            await db.execute("""
                UPDATE stock_in SET conversion_rate = (
                    SELECT p.conversion_rate FROM products p WHERE p.id = stock_in.product_id
                ) WHERE conversion_rate = 1.0
            """)
            await db.commit()
        except aiosqlite.OperationalError:
            pass  # Column doesn't exist anymore, migration already done

        # Seed basic units if empty
        cursor = await db.execute("SELECT COUNT(*) FROM units")
        count = await cursor.fetchone()
        if count[0] == 0:
            await db.execute("INSERT INTO units (name, is_small) VALUES ('Upakovka', 0)")
            await db.execute("INSERT INTO units (name, is_small) VALUES ('Dona', 1)")
            await db.execute("INSERT INTO units (name, is_small) VALUES ('Kg', 0)")
            await db.execute("INSERT INTO units (name, is_small) VALUES ('Litr', 0)")
            await db.execute("INSERT INTO units (name, is_small) VALUES ('Ml', 1)")
            
        # Seed departments
        cursor = await db.execute("SELECT COUNT(*) FROM departments")
        count = await cursor.fetchone()
        if count[0] == 0:
            await db.execute("INSERT INTO departments (name) VALUES ('Ambulatoriya')")
            await db.execute("INSERT INTO departments (name) VALUES ('Statsionar')")
            await db.execute("INSERT INTO departments (name) VALUES ('Ombor')")
        
        await db.commit()

def get_db_path():
    return DB_PATH

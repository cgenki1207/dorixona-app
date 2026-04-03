from fastapi import FastAPI, HTTPException, Body
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from typing import List, Optional
import aiosqlite
import os
import json
from datetime import datetime
from database import init_db, DB_PATH

def uz_num_to_text(amount: int) -> str:
    ones = ["", "bir", "ikki", "uch", "to'rt", "besh", "olti", "yetti", "sakkiz", "to'qqiz"]
    tens = ["", "o'n", "yigirma", "o'ttiz", "qirq", "ellik", "oltmish", "yetmish", "sakson", "to'qson"]
    if amount == 0: return "nol"
    
    def group_to_text(num):
        res = ""
        h = num // 100
        t = (num % 100) // 10
        o = num % 10
        if h > 0: res += ones[h] + " yuz "
        if t > 0: res += tens[t] + " "
        if o > 0: res += ones[o] + " "
        return res.strip()

    millions = amount // 1000000
    thousands = (amount % 1000000) // 1000
    remain = amount % 1000
    
    parts = []
    if millions > 0: parts.append(group_to_text(millions) + " million")
    if thousands > 0: parts.append(group_to_text(thousands) + " ming")
    if remain > 0: parts.append(group_to_text(remain))
    
    return " ".join(parts).strip().capitalize()

def uz_amount_to_text(amount: int) -> str:
    return uz_num_to_text(amount) + " so'm"

app = FastAPI(title="Pharmacy Management API")

# Enable CORS for frontend
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

# Models
class Unit(BaseModel):
    id: Optional[int] = None
    name: str
    is_small: bool = False

class Department(BaseModel):
    id: Optional[int] = None
    name: str

class Product(BaseModel):
    id: Optional[int] = None
    name: str
    big_unit_id: Optional[int] = None
    small_unit_id: Optional[int] = None
    current_quantity: float = 0.0

class StockInRequest(BaseModel):
    product_id: int
    quantity: float # in the unit selected (big or small)
    is_big_unit: bool
    price_per_unit: float
    conversion_rate: float = 1.0  # per-batch conversion rate
    expiration_date: Optional[str] = None
    
class StockOutItem(BaseModel):
    product_id: int
    requested_qty: float
    given_qty: float
    is_big_unit: bool = False # Which unit was selected during stock out?
    batch_id: Optional[int] = None

class StockOutRequest(BaseModel):
    department_id: int
    doc_number: str
    date: str
    items: List[StockOutItem]
    sort_strategy: str = "fifo" # New field: 'fifo' or 'expiration'


def _clean_name(value: str) -> str:
    return (value or "").strip()

@app.on_event("startup")
async def startup_event():
    await init_db()

# Units API
@app.get("/api/units")
async def get_units():
    async with aiosqlite.connect(DB_PATH) as db:
        await db.execute("PRAGMA foreign_keys = ON")
        db.row_factory = aiosqlite.Row
        async with db.execute("SELECT * FROM units") as cursor:
            rows = await cursor.fetchall()
            return [dict(row) for row in rows]

@app.post("/api/units")
async def create_unit(unit: Unit):
    async with aiosqlite.connect(DB_PATH) as db:
        try:
            name = _clean_name(unit.name)
            if not name:
                raise HTTPException(status_code=400, detail="Birlik nomi kiritilishi shart")
            cursor = await db.execute("INSERT INTO units (name, is_small) VALUES (?, ?)", (name, unit.is_small))
            await db.commit()
            return {**unit.dict(), "name": name, "id": cursor.lastrowid}
        except Exception as e:
            if isinstance(e, HTTPException):
                raise e
            raise HTTPException(status_code=400, detail=str(e))

@app.delete("/api/units/{unit_id}")
async def delete_unit(unit_id: int):
    async with aiosqlite.connect(DB_PATH) as db:
        # Check if used in products
        async with db.execute("SELECT 1 FROM products WHERE big_unit_id = ? OR small_unit_id = ? LIMIT 1", (unit_id, unit_id)) as cursor:
            row = await cursor.fetchone()
            if row:
                raise HTTPException(status_code=400, detail="Ushbu birlik mahsulotlarda ishlatilmoqda, o'chirib bo'lmaydi")
        
        await db.execute("DELETE FROM units WHERE id = ?", (unit_id,))
        await db.commit()
        return {"status": "success", "message": "Birlik o'chirildi"}

# Departments API
# --- DEPARTMENTS API ---
@app.get("/api/departments")
async def get_departments():
    async with aiosqlite.connect(DB_PATH) as db:
        db.row_factory = aiosqlite.Row
        async with db.execute("SELECT * FROM departments ORDER BY name") as c:
            rows = await c.fetchall()
            return [dict(row) for row in rows]

@app.post("/api/departments")
async def create_department(dep: dict):
    name = _clean_name(dep.get("name"))
    if not name:
        raise HTTPException(status_code=400, detail="Nom kiritilishi shart")
    async with aiosqlite.connect(DB_PATH) as db:
        try:
            await db.execute("INSERT INTO departments (name) VALUES (?)", (name,))
            await db.commit()
            return {"status": "ok"}
        except Exception as e:
            raise HTTPException(status_code=400, detail=str(e))

@app.delete("/api/departments/{dep_id}")
async def delete_department(dep_id: int):
    async with aiosqlite.connect(DB_PATH) as db:
        # Check if used in stock out
        async with db.execute("SELECT COUNT(*) FROM stock_out_header WHERE department_id = ?", (dep_id,)) as c:
            count = (await c.fetchone())[0]
            if count > 0:
                raise HTTPException(status_code=400, detail="Ushbu bo'lim bilan chiqimlar mavjud, uni o'chirib bo'lmaydi")
        
        await db.execute("DELETE FROM departments WHERE id = ?", (dep_id,))
        await db.commit()
        return {"status": "ok"}

@app.get("/api/departments/{dep_id}/summary")
async def get_department_summary(dep_id: int):
    async with aiosqlite.connect(DB_PATH) as db:
        db.row_factory = aiosqlite.Row
        # Total spent
        async with db.execute("SELECT SUM(total_amount) FROM stock_out_header WHERE department_id = ?", (dep_id,)) as c:
            total = (await c.fetchone())[0] or 0.0
            
        # Requisitions (Talabnomalar)
        async with db.execute("SELECT * FROM stock_out_header WHERE department_id = ? ORDER BY date DESC", (dep_id,)) as c:
            rows = await c.fetchall()
            return {
                "total_spent": total,
                "history": [dict(row) for row in rows]
            }

# Products API
@app.get("/api/products")
async def get_products():
    async with aiosqlite.connect(DB_PATH) as db:
        db.row_factory = aiosqlite.Row
        query = """
            SELECT p.id, p.name, p.big_unit_id, p.small_unit_id, p.current_quantity,
                   u1.name as big_unit_name, u2.name as small_unit_name,
                   COALESCE(
                       (SELECT si.conversion_rate FROM stock_in si WHERE si.product_id = p.id AND si.conversion_rate > 1.0 ORDER BY si.created_at DESC LIMIT 1),
                       (SELECT si.conversion_rate FROM stock_in si WHERE si.product_id = p.id ORDER BY si.created_at DESC LIMIT 1),
                       1.0
                   ) as last_conversion_rate,
                   EXISTS(SELECT 1 FROM stock_in si WHERE si.product_id = p.id AND si.remaining_quantity > 0 AND si.is_big_unit = 1) as has_big_unit_batches
            FROM products p 
            LEFT JOIN units u1 ON p.big_unit_id = u1.id
            LEFT JOIN units u2 ON p.small_unit_id = u2.id
        """
        async with db.execute(query) as cursor:
            rows = await cursor.fetchall()
            return [dict(row) for row in rows]

@app.post("/api/products")
async def create_product(product: Product):
    async with aiosqlite.connect(DB_PATH) as db:
        try:
            name = _clean_name(product.name)
            if not name:
                raise HTTPException(status_code=400, detail="Mahsulot nomi kiritilishi shart")
            if product.big_unit_id and product.small_unit_id and product.big_unit_id == product.small_unit_id:
                raise HTTPException(status_code=400, detail="Katta va kichik birlik bir xil bo'lishi mumkin emas")
            cursor = await db.execute(
                "INSERT INTO products (name, big_unit_id, small_unit_id, current_quantity) VALUES (?, ?, ?, ?)",
                (name, product.big_unit_id, product.small_unit_id, product.current_quantity)
            )
            await db.commit()
            return {**product.dict(), "name": name, "id": cursor.lastrowid}
        except Exception as e:
            if isinstance(e, HTTPException):
                raise e
            raise HTTPException(status_code=400, detail=str(e))

# Stock In API — now takes per-batch conversion_rate
@app.post("/api/stock-in")
async def stock_in(req: StockInRequest):
    async with aiosqlite.connect(DB_PATH) as db:
        await db.execute("PRAGMA foreign_keys = ON")
        db.row_factory = aiosqlite.Row
        if req.quantity <= 0:
            raise HTTPException(status_code=400, detail="Miqdor 0 dan katta bo'lishi kerak")
        if req.price_per_unit < 0:
            raise HTTPException(status_code=400, detail="Narx manfiy bo'lishi mumkin emas")

        async with db.execute("SELECT id FROM products WHERE id = ?", (req.product_id,)) as cursor:
            product = await cursor.fetchone()
            if not product:
                raise HTTPException(status_code=404, detail="Product not found")

        conv_rate = req.conversion_rate if req.is_big_unit else 1.0
        if conv_rate <= 0:
            raise HTTPException(status_code=400, detail="Konversiya koeffitsienti 0 dan katta bo'lishi kerak")

        qty_small = req.quantity * conv_rate if req.is_big_unit else req.quantity
        price_per_small = req.price_per_unit / conv_rate if req.is_big_unit else req.price_per_unit

        await db.execute(
            "INSERT INTO stock_in (product_id, quantity, purchase_price_per_small, remaining_quantity, conversion_rate, is_big_unit, expiration_date, entered_quantity, entered_price) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
            (req.product_id, qty_small, price_per_small, qty_small, conv_rate, req.is_big_unit, req.expiration_date, req.quantity, req.price_per_unit)
        )

        await db.execute(
            "UPDATE products SET current_quantity = current_quantity + ? WHERE id = ?",
            (qty_small, req.product_id)
        )

        await db.commit()
        return {"status": "success", "qty_added_small": qty_small, "conversion_rate": conv_rate}

# Stock Out API (FIFO Implementation)
@app.post("/api/stock-out")
async def stock_out(req: StockOutRequest):
    async with aiosqlite.connect(DB_PATH) as db:
        await db.execute("PRAGMA foreign_keys = ON")
        db.row_factory = aiosqlite.Row
        if req.sort_strategy not in {"fifo", "expiration"}:
            raise HTTPException(status_code=400, detail="Noto'g'ri chiqim strategiyasi")
        if not _clean_name(req.doc_number):
            raise HTTPException(status_code=400, detail="Hujjat raqami kiritilishi shart")
        if not req.items:
            raise HTTPException(status_code=400, detail="Kamida bitta mahsulot bo'lishi kerak")

        async with db.execute("SELECT id FROM departments WHERE id = ?", (req.department_id,)) as cursor:
            department = await cursor.fetchone()
            if not department:
                raise HTTPException(status_code=404, detail="Bo'lim topilmadi")

        try:
            await db.execute("BEGIN IMMEDIATE")

            header_cursor = await db.execute(
                "INSERT INTO stock_out_header (department_id, doc_number, date) VALUES (?, ?, ?)",
                (req.department_id, _clean_name(req.doc_number), req.date)
            )
            header_id = header_cursor.lastrowid
            total_order_amount = 0.0

            for item in req.items:
                if item.requested_qty < 0 or item.given_qty <= 0:
                    raise HTTPException(status_code=400, detail="Chiqim miqdorlari musbat bo'lishi kerak")

                async with db.execute(
                    "SELECT id, current_quantity FROM products WHERE id = ?",
                    (item.product_id,)
                ) as cursor:
                    prod = await cursor.fetchone()
                    if not prod:
                        raise HTTPException(status_code=404, detail=f"Mahsulot topilmadi: {item.product_id}")
                    if prod["current_quantity"] < item.given_qty:
                        raise HTTPException(status_code=400, detail=f"Mahsulot uchun qoldiq yetarli emas: {item.product_id}")

                remaining_to_deduct = item.given_qty
                total_item_price = 0.0
                is_big_val = 1 if item.is_big_unit else 0

                if item.batch_id:
                    query = """
                        SELECT * FROM stock_in
                        WHERE id = ? AND product_id = ? AND remaining_quantity > 0
                    """
                    params = (item.batch_id, item.product_id)
                elif req.sort_strategy == "expiration":
                    # FEFO: Closest expiration first, then earliest created_at for tie-break.
                    # Priority: 
                    # 1. Matches requested unit type (is_big_unit)
                    # 2. Expiration date (closest first)
                    # 3. Arrival date (earliest first)
                    query = f"""
                        SELECT * FROM stock_in
                        WHERE product_id = ? AND remaining_quantity > 0
                        ORDER BY (is_big_unit = {is_big_val}) DESC,
                                 CASE WHEN expiration_date IS NULL OR expiration_date = '' THEN 1 ELSE 0 END,
                                 expiration_date ASC, 
                                 created_at ASC
                    """
                    params = (item.product_id,)
                else:
                    # FIFO: Earliest entry first.
                    # Priority:
                    # 1. Matches requested unit type (is_big_unit)
                    # 2. Arrival date (earliest first)
                    query = f"""
                        SELECT * FROM stock_in
                        WHERE product_id = ? AND remaining_quantity > 0
                        ORDER BY (is_big_unit = {is_big_val}) DESC,
                                 created_at ASC
                    """
                    params = (item.product_id,)

                usage_rows = []
                async with db.execute(query, params) as batches_cursor:
                    batches = await batches_cursor.fetchall()

                for batch in batches:
                    if remaining_to_deduct <= 0:
                        break

                    batch_id = batch["id"]
                    batch_rem = batch["remaining_quantity"]
                    batch_price = batch["purchase_price_per_small"]
                    deduct_from_this_batch = min(remaining_to_deduct, batch_rem)

                    await db.execute(
                        "UPDATE stock_in SET remaining_quantity = remaining_quantity - ? WHERE id = ?",
                        (deduct_from_this_batch, batch_id)
                    )

                    usage_rows.append((batch_id, deduct_from_this_batch))
                    total_item_price += deduct_from_this_batch * batch_price
                    remaining_to_deduct -= deduct_from_this_batch

                if remaining_to_deduct > 0:
                    raise HTTPException(
                        status_code=400,
                        detail=f"Partiyalar bo'yicha qoldiq yetarli emas: {item.product_id}"
                    )

                avg_price_at_sale = total_item_price / item.given_qty if item.given_qty > 0 else 0
                item_cursor = await db.execute(
                    "INSERT INTO stock_out_items (header_id, product_id, requested_qty, given_qty, is_big_unit, price_at_sale, total_price) VALUES (?, ?, ?, ?, ?, ?, ?)",
                    (header_id, item.product_id, item.requested_qty, item.given_qty, is_big_val, avg_price_at_sale, total_item_price)
                )
                stock_out_item_id = item_cursor.lastrowid

                for stock_in_id, qty in usage_rows:
                    await db.execute(
                        "INSERT INTO stock_out_batch_usage (stock_out_item_id, stock_in_id, quantity) VALUES (?, ?, ?)",
                        (stock_out_item_id, stock_in_id, qty)
                    )

                await db.execute(
                    "UPDATE products SET current_quantity = current_quantity - ? WHERE id = ?",
                    (item.given_qty, item.product_id)
                )

                total_order_amount += total_item_price

            await db.execute(
                "UPDATE stock_out_header SET total_amount = ? WHERE id = ?",
                (total_order_amount, header_id)
            )
            await db.commit()
            return {"status": "success", "header_id": header_id, "total_value": total_order_amount}
        except Exception as e:
            await db.rollback()
            if isinstance(e, HTTPException):
                raise e
            raise HTTPException(status_code=500, detail=str(e))

# Dashboard stats — now with expiration filter
@app.get("/api/dashboard/stats")
async def get_dashboard_stats(months: int = 1):
    async with aiosqlite.connect(DB_PATH) as db:
        db.row_factory = aiosqlite.Row
        
        # Total products count
        async with db.execute("SELECT COUNT(*) as count FROM products") as c:
            p_count = await c.fetchone()
            
        # Total inventory value based on FIFO remaining
        async with db.execute("SELECT SUM(remaining_quantity * purchase_price_per_small) as total_value FROM stock_in WHERE remaining_quantity > 0") as c:
            total_val = await c.fetchone()
            
        # Low stock products (less than 10 small units) - including unit names
        low_stock_query = """
            SELECT p.id, p.name, p.current_quantity, u.name as unit_name 
            FROM products p
            LEFT JOIN units u ON p.small_unit_id = u.id
            WHERE p.current_quantity < 10
        """
        async with db.execute(low_stock_query) as c:
            low_stock = await c.fetchall()

        # Expiring items logic — now with product_id for links
        query_expiring = """
            SELECT p.id as product_id, p.name, si.expiration_date, si.remaining_quantity, u.name as unit_name
            FROM stock_in si
            JOIN products p ON si.product_id = p.id
            LEFT JOIN units u ON p.small_unit_id = u.id
            WHERE si.remaining_quantity > 0 
            AND si.expiration_date IS NOT NULL
            AND si.expiration_date <= date('now', '+' || ? || ' month')
            ORDER BY si.expiration_date ASC
        """
        async with db.execute(query_expiring, (months,)) as c:
            expiring = await c.fetchall()
            
        return {
            "products_count": p_count['count'],
            "total_inventory_value": total_val['total_value'] or 0,
            "low_stock_items": [dict(r) for r in low_stock],
            "expiring_items": [dict(r) for r in expiring]
        }

# List all stock-out headers (Talabnomalar)
@app.get("/api/stock-out")
async def get_all_stock_outs():
    async with aiosqlite.connect(DB_PATH) as db:
        db.row_factory = aiosqlite.Row
        query = """
            SELECT h.*, d.name as department_name 
            FROM stock_out_header h 
            JOIN departments d ON h.department_id = d.id 
            ORDER BY h.date DESC, h.id DESC
        """
        async with db.execute(query) as cursor:
            rows = await cursor.fetchall()
            return [dict(row) for row in rows]

# Stock Out Detail API (For export and viewing)
@app.get("/api/stock-out/{header_id}")
async def get_stock_out_detail(header_id: int):
    async with aiosqlite.connect(DB_PATH) as db:
        db.row_factory = aiosqlite.Row
        
        # 1. Fetch Header
        h_query = "SELECT h.*, d.name as department_name FROM stock_out_header h JOIN departments d ON h.department_id = d.id WHERE h.id = ?"
        async with db.execute(h_query, (header_id,)) as h_cursor:
            header = await h_cursor.fetchone()
            if not header: raise HTTPException(status_code=404, detail="Talabnoma topilmadi")
            
        # 2. Fetch Items
        it_query = """
            SELECT i.*, p.name as product_name, 
                   u1.name as big_unit_name, u2.name as small_unit_name,
                   (SELECT s.conversion_rate FROM stock_in s 
                    JOIN stock_out_batch_usage bu ON s.id = bu.stock_in_id 
                    WHERE bu.stock_out_item_id = i.id LIMIT 1) as used_conversion_rate
            FROM stock_out_items i 
            JOIN products p ON i.product_id = p.id 
            LEFT JOIN units u1 ON p.big_unit_id = u1.id
            LEFT JOIN units u2 ON p.small_unit_id = u2.id
            WHERE i.header_id = ?
        """
        async with db.execute(it_query, (header_id,)) as i_cursor:
            items = await i_cursor.fetchall()
            
        return {
            "header": dict(header),
            "items": [dict(row) for row in items]
        }

import io
from fastapi.responses import StreamingResponse
from docx import Document
from docx.shared import Pt
from docx.enum.text import WD_ALIGN_PARAGRAPH

@app.get("/api/stock-out/{header_id}/docx")
async def export_stock_out_docx(header_id: int):
    async with aiosqlite.connect(DB_PATH) as db:
        db.row_factory = aiosqlite.Row
        h_query = "SELECT h.*, d.name as department_name FROM stock_out_header h JOIN departments d ON h.department_id = d.id WHERE h.id = ?"
        async with db.execute(h_query, (header_id,)) as c:
            header = await c.fetchone()
            if not header: raise HTTPException(status_code=404, detail="Hujjat topilmadi")

        it_query = """
            SELECT i.*, p.name as product_name,
                   u1.name as big_unit_name, u2.name as small_unit_name,
                   (SELECT s.conversion_rate FROM stock_in s 
                    JOIN stock_out_batch_usage bu ON s.id = bu.stock_in_id 
                    WHERE bu.stock_out_item_id = i.id LIMIT 1) as used_conversion_rate
            FROM stock_out_items i 
            JOIN products p ON i.product_id = p.id 
            LEFT JOIN units u1 ON p.big_unit_id = u1.id
            LEFT JOIN units u2 ON p.small_unit_id = u2.id
            WHERE i.header_id = ?
        """
        async with db.execute(it_query, (header_id,)) as c:
            items = await c.fetchall()

    doc = Document()
    
    # Title
    title = doc.add_paragraph()
    title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = title.add_run(f"TALABNOMA № {header['doc_number']}")
    run.bold = True
    run.font.size = Pt(16)
    
    # Date & Dept
    doc.add_paragraph(f"Sana: {header['date']}")
    doc.add_paragraph(f"Bo'lim: {header['department_name']}")
    doc.add_paragraph() # Spacer

    # Table
    table = doc.add_table(rows=1, cols=8)
    table.style = 'Table Grid'
    hdr_cells = table.rows[0].cells
    headers = ["№", "Mahsulot", "Birlik", "Talab", "Berildi", "Narx", "Jami (son)", "Jami (yozuvda)"]
    for i, h in enumerate(headers):
        hdr_cells[i].text = h
        hdr_cells[i].paragraphs[0].runs[0].bold = True

    total_sum = 0
    for idx, item in enumerate(items, 1):
        is_big = bool(item["is_big_unit"])
        conv = item["used_conversion_rate"] or 1.0
        unit_name = item["big_unit_name"] if is_big else item["small_unit_name"]
        given_val = item["given_qty"] / conv if is_big else item["given_qty"]
        req_val = item["requested_qty"]
        exact_price = item["total_price"] / given_val if given_val > 0 else 0
        
        row_cells = table.add_row().cells
        row_cells[0].text = str(idx)
        row_cells[1].text = str(item['product_name'])
        row_cells[2].text = str(unit_name)
        row_cells[3].text = str(req_val)
        row_cells[4].text = f"{given_val:g}"
        row_cells[5].text = f"{int(exact_price):,}".replace(',', ' ')
        row_cells[6].text = f"{int(item['total_price']):,}".replace(',', ' ')
        row_cells[7].text = uz_amount_to_text(int(item['total_price']))
        
        total_sum += float(item['total_price'] or 0)

    # Total Sum
    doc.add_paragraph()
    total_p = doc.add_paragraph()
    total_p.alignment = WD_ALIGN_PARAGRAPH.RIGHT
    
    total_nums = f"{int(total_sum):,}".replace(',', ' ')
    total_words = uz_amount_to_text(int(total_sum))
    
    run = total_p.add_run(f"JAMI SUMMA: {total_nums} ({total_words})")
    run.bold = True
    run.font.size = Pt(12)

    # Signatures
    doc.add_paragraph()
    doc.add_paragraph()
    sig = doc.add_paragraph()
    sig.add_run("Topshirdi: ____________________          Qabul qildi: ____________________")

    buf = io.BytesIO()
    doc.save(buf)
    buf.seek(0)
    return StreamingResponse(
        buf,
        media_type="application/vnd.openxmlformats-officedocument.wordprocessingml.document",
        headers={"Content-Disposition": f"attachment; filename=Talabnoma_{header['doc_number']}.docx"}
    )

@app.delete("/api/stock-out/{header_id}")
async def delete_stock_out(header_id: int):
    async with aiosqlite.connect(DB_PATH) as db:
        await db.execute("PRAGMA foreign_keys = ON")
        db.row_factory = aiosqlite.Row
        try:
            await db.execute("BEGIN IMMEDIATE")

            async with db.execute(
                "SELECT id, product_id, given_qty FROM stock_out_items WHERE header_id = ?",
                (header_id,)
            ) as c:
                items = await c.fetchall()

            if not items:
                async with db.execute("SELECT id FROM stock_out_header WHERE id = ?", (header_id,)) as c:
                    header = await c.fetchone()
                    if not header:
                        raise HTTPException(status_code=404, detail="Talabnoma topilmadi")

            for item_id, pid, qty in items:
                await db.execute(
                    "UPDATE products SET current_quantity = current_quantity + ? WHERE id = ?",
                    (qty, pid)
                )

                async with db.execute(
                    "SELECT stock_in_id, quantity FROM stock_out_batch_usage WHERE stock_out_item_id = ?",
                    (item_id,)
                ) as uc:
                    usages = await uc.fetchall()

                for stock_in_id, used_qty in usages:
                    await db.execute(
                        "UPDATE stock_in SET remaining_quantity = remaining_quantity + ? WHERE id = ?",
                        (used_qty, stock_in_id)
                    )

                await db.execute(
                    "DELETE FROM stock_out_batch_usage WHERE stock_out_item_id = ?",
                    (item_id,)
                )

            await db.execute("DELETE FROM stock_out_items WHERE header_id = ?", (header_id,))
            await db.execute("DELETE FROM stock_out_header WHERE id = ?", (header_id,))
            await db.commit()
            return {"status": "ok"}
        except Exception as e:
            await db.rollback()
            if isinstance(e, HTTPException):
                raise e
            raise HTTPException(status_code=500, detail=str(e))

# Product History API — now includes conversion_rate per batch
@app.get("/api/products/{product_id}/history")
async def get_product_history(product_id: int):
    async with aiosqlite.connect(DB_PATH) as db:
        db.row_factory = aiosqlite.Row
        
        # 1. Fetch Stock In events with conversion_rate
        in_query = """
            SELECT id, 'KIRIM' as type, quantity, purchase_price_per_small as price, 
                   conversion_rate, remaining_quantity, expiration_date, created_at, is_big_unit,
                   entered_quantity, entered_price
            FROM stock_in 
            WHERE product_id = ?
        """
        async with db.execute(in_query, (product_id,)) as in_cursor:
            ins = await in_cursor.fetchall()
            
        # 2. Fetch Stock Out events
        out_query = """
            SELECT i.id, 'CHIQIM' as type, i.given_qty as quantity, i.price_at_sale as price, 
                   i.is_big_unit, i.requested_qty, i.total_price,
                   h.date as created_at, d.name as department_name, h.doc_number, h.id as header_id, h.department_id
            FROM stock_out_items i
            JOIN stock_out_header h ON i.header_id = h.id
            JOIN departments d ON h.department_id = d.id
            WHERE i.product_id = ?
        """
        async with db.execute(out_query, (product_id,)) as out_cursor:
            outs = await out_cursor.fetchall()
            
        # Combine and sort
        history = []
        for r in ins:
            row = dict(r)
            row["description"] = "Omborga kirim"
            history.append(row)
        for r in outs:
            row = dict(r)
            row["description"] = f"{row['department_name']} ({row['doc_number']})"
            history.append(row)
            
        history.sort(key=lambda x: x['created_at'], reverse=True)
        return history

# Get stock-in batches for a product (to see different conversion rates)
@app.get("/api/products/{product_id}/batches")
async def get_product_batches(product_id: int):
    async with aiosqlite.connect(DB_PATH) as db:
        db.row_factory = aiosqlite.Row
        query = """
            SELECT id, quantity, purchase_price_per_small, remaining_quantity, 
                   conversion_rate, expiration_date, created_at, is_big_unit,
                   entered_quantity, entered_price
            FROM stock_in 
            WHERE product_id = ? AND remaining_quantity > 0
            ORDER BY created_at ASC
        """
        async with db.execute(query, (product_id,)) as cursor:
            rows = await cursor.fetchall()
            return [dict(row) for row in rows]

# Delete a specific stock-in batch (ONLY if unused)
@app.delete("/api/batches/{batch_id}")
async def delete_batch(batch_id: int):
    async with aiosqlite.connect(DB_PATH) as db:
        await db.execute("PRAGMA foreign_keys = ON")
        db.row_factory = aiosqlite.Row
        try:
            await db.execute("BEGIN IMMEDIATE")
            
            # Check if used in any stock-outs
            async with db.execute("SELECT id, quantity FROM stock_out_batch_usage WHERE stock_in_id = ? LIMIT 1", (batch_id,)) as c:
                if await c.fetchone():
                    raise HTTPException(status_code=400, detail="Ushbu partiya chiqim qilingan, uni o'chirib bo'lmaydi. Avval chiqim(larni) o'chiring.")
            
            # Get data to update product's current_quantity
            async with db.execute("SELECT product_id, remaining_quantity FROM stock_in WHERE id = ?", (batch_id,)) as c:
                batch = await c.fetchone()
                if not batch:
                    raise HTTPException(status_code=404, detail="Partiya topilmadi")
            
            # Update product quantity
            await db.execute(
                "UPDATE products SET current_quantity = current_quantity - ? WHERE id = ?",
                (batch['remaining_quantity'], batch['product_id'])
            )
            
            # Delete batch
            await db.execute("DELETE FROM stock_in WHERE id = ?", (batch_id,))
            
            await db.commit()
            return {"status": "success"}
        except Exception as e:
            await db.rollback()
            if isinstance(e, HTTPException): raise e
            raise HTTPException(status_code=500, detail=str(e))

# Edit batch (Expiration date and price)
@app.patch("/api/batches/{batch_id}")
async def update_batch(batch_id: int, data: dict):
    async with aiosqlite.connect(DB_PATH) as db:
        await db.execute("PRAGMA foreign_keys = ON")
        try:
            expiration = data.get("expiration_date")
            price = data.get("purchase_price_per_small")
            
            updates = []
            params = []
            if expiration is not None:
                updates.append("expiration_date = ?")
                params.append(expiration)
            if price is not None:
                updates.append("purchase_price_per_small = ?")
                params.append(price)
            
            if not updates:
                return {"status": "no changes"}
                
            params.append(batch_id)
            query = f"UPDATE stock_in SET {', '.join(updates)} WHERE id = ?"
            await db.execute(query, params)
            await db.commit()
            return {"status": "success"}
        except Exception as e:
            raise HTTPException(status_code=500, detail=str(e))

# Excel Export Data (Returns JSON suitable for pandas/openpyxl)
@app.get("/api/reports/balance")
async def get_balance_report():
    async with aiosqlite.connect(DB_PATH) as db:
        db.row_factory = aiosqlite.Row
        query = """
            SELECT p.name as Mahsulot, 
                   u1.name as Birlik, 
                   (p.current_quantity / COALESCE((SELECT conversion_rate FROM stock_in si WHERE si.product_id = p.id ORDER BY si.created_at DESC LIMIT 1), 1.0)) as Miqdor_Birlikda,
                   u2.name as Kichik_Birlik, 
                   p.current_quantity as Jami_Kichik_Birlikda
            FROM products p
            LEFT JOIN units u1 ON p.big_unit_id = u1.id
            LEFT JOIN units u2 ON p.small_unit_id = u2.id
        """
        async with db.execute(query) as cursor:
            rows = await cursor.fetchall()
            return [dict(row) for row in rows]

# Delete Product API
@app.delete("/api/products/{product_id}")
async def delete_product(product_id: int):
    async with aiosqlite.connect(DB_PATH) as db:
        await db.execute("PRAGMA foreign_keys = ON")
        try:
            await db.execute("BEGIN IMMEDIATE")
            
            # Check for stock-out history
            async with db.execute("SELECT COUNT(*) FROM stock_out_items WHERE product_id = ?", (product_id,)) as c:
                row = await c.fetchone()
                stock_out_count = row[0] if row else 0
                
            if stock_out_count > 0:
                raise HTTPException(
                    status_code=400,
                    detail=f"Ushbu mahsulotni o'chirib bo'lmaydi, chunki u bo'yicha {stock_out_count} ta chiqim tarixi mavjud. Avval ushbu chiqimlarni (talabnomalarni) o'chiring."
                )

            # Delete associated stock entries
            await db.execute("DELETE FROM stock_in WHERE product_id = ?", (product_id,))
            
            # Delete the product itself
            cursor = await db.execute("DELETE FROM products WHERE id = ?", (product_id,))
            if cursor.rowcount == 0:
                raise HTTPException(status_code=404, detail="Mahsulot topilmadi")
                
            await db.commit()
            return {"status": "success", "message": f"Product {product_id} deleted"}
        except Exception as e:
            await db.rollback()
            if isinstance(e, HTTPException):
                raise e
            raise HTTPException(status_code=500, detail=f"O'chirishda ichki xatolik: {str(e)}")

# Serving static files — using explicit route to avoid 405 on DELETE/POST methods
from fastapi.responses import FileResponse
import sys

STATIC_DIR = os.path.join(os.path.dirname(__file__), "..", "static")

@app.get("/{full_path:path}")
async def serve_frontend(full_path: str):
    # Serve requested file if it exists
    file_path = os.path.join(STATIC_DIR, full_path)
    if full_path and os.path.isfile(file_path):
        return FileResponse(file_path)
    # Fallback to index.html (SPA routing)
    fallback = os.path.join(STATIC_DIR, "index.html")
    if os.path.isfile(fallback):
        return FileResponse(fallback)
    return {"message": "Frontend not found"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="127.0.0.1", port=8000)

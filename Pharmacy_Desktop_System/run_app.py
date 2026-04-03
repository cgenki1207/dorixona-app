import os
import sys
import threading
import asyncio
import time

# --- PATH SETUP (PyInstaller bilan ishlash uchun) ---
def get_base_path():
    """Dastur frozen (exe) yoki oddiy python bo'lsin, to'g'ri pathni qaytaradi"""
    if getattr(sys, 'frozen', False):
        return sys._MEIPASS
    return os.path.dirname(os.path.abspath(__file__))

BASE_PATH = get_base_path()

# Static fayllar va modullar uchun path
sys.path.insert(0, BASE_PATH)
os.chdir(BASE_PATH)  # ishchi papkani shu yerga o'tkazamiz

# --- DATABASE PATH (EXE yonidagi papkada saqlanadi) ---
def get_app_dir():
    """Ma'lumotlar bazasi EXE bilan bir joyda turishi uchun"""
    if getattr(sys, 'frozen', False):
        return os.path.dirname(sys.executable)
    return os.path.dirname(os.path.abspath(__file__))

APP_DIR = get_app_dir()
DB_DIR = os.path.join(APP_DIR, 'db')
os.makedirs(DB_DIR, exist_ok=True)

# DB path ni muhit o'zgaruvchisiga yozamiz (database.py undan o'qiydi)
os.environ['PHARMACY_DB_PATH'] = os.path.join(DB_DIR, 'pharmacy.db')

# --- IMPORTS ---
from database import init_db
from backend_logic import app
from fastapi.staticfiles import StaticFiles
import uvicorn
import webview

# --- STATIC FILES ---
static_dir = os.path.join(BASE_PATH, 'static')
app.mount("/", StaticFiles(directory=static_dir, html=True), name="static")

# --- SERVER ---
def start_server():
    uvicorn.run(app, host="127.0.0.1", port=8123, log_level="error")

# --- MAIN ---
async def prepare():
    await init_db()

if __name__ == "__main__":
    # 1. Bazani tayyorlash
    asyncio.run(prepare())

    # 2. Serverni fonda ishga tushirish
    t = threading.Thread(target=start_server, daemon=True)
    t.start()

    # 3. Server ishga tushishi uchun biroz kutish
    time.sleep(1.5)

    # 4. Native oynani ochish (brauzer emas!)
    webview.create_window(
        title="DORIXONA BUXGALTERIYA",
        url="http://127.0.0.1:8123",
        width=1280,
        height=800,
        min_size=(900, 600),
        text_select=False
    )
    webview.start()

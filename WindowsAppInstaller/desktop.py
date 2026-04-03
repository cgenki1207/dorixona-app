import os
import sys
import threading
import uvicorn
import webview # Requires: pip install pywebview
from fastapi import FastAPI
from fastapi.staticfiles import StaticFiles

# Add current directory to path for imports
sys.path.append(os.path.dirname(os.path.abspath(__file__)))

# 1. Database Initialization
from database import init_db
import asyncio

async def setup():
    if not os.path.exists("db"):
        os.makedirs("db")
    await init_db()

# 2. Re-import backend logic or use the app directly
# Since main.py might have relative paths, we wrap it properly
from backend_main import app

def get_resource_path(relative_path):
    """ Get absolute path to resource, works for dev and for PyInstaller """
    try:
        # PyInstaller creates a temp folder and stores path in _MEIPASS
        base_path = sys._MEIPASS
    except Exception:
        base_path = os.path.abspath(".")
    return os.path.join(base_path, relative_path)

# Ensure static files are served from the correct location
static_dir = get_resource_path("static")
app.mount("/", StaticFiles(directory=static_dir, html=True), name="static")

def run_server():
    uvicorn.run(app, host="127.0.0.1", port=8123, log_level="info")

async def setup():
    # Database should be persistent, so keep it in the user's home or exe folder
    # We'll use the current working directory for DB
    db_dir = os.path.join(os.getcwd(), "db")
    if not os.path.exists(db_dir):
        os.makedirs(db_dir)
    await init_db()

if __name__ == "__main__":
    # Ensure DB is ready
    asyncio.run(setup())
    
    # Start FastAPI in a background thread
    server_thread = threading.Thread(target=run_server, daemon=True)
    server_thread.start()
    
    # Open Desktop Window
    webview.create_window("Pharmacy Management System", "http://127.0.0.1:8123", width=1280, height=800)
    webview.start()

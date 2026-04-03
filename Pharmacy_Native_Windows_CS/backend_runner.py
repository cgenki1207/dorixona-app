import uvicorn
import asyncio
import os
import sys
from database import init_db
from backend_logic import app

async def setup():
    db_dir = os.path.join(os.getcwd(), "db")
    if not os.path.exists(db_dir):
        os.makedirs(db_dir)
    await init_db()

if __name__ == "__main__":
    asyncio.run(setup())
    uvicorn.run(app, host="127.0.0.1", port=8123, log_level="error")

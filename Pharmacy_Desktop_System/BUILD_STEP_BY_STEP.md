# Windows uchun Tayyor Dastur Yasash Yo'riqnomasi (0 dan)

Ushbu papkada bizning loyihamiz Windows'da xuddi Telegram kabi bitta "EXE" va "SETUP" faylga aylanadi.

### 1. Zaruriy paketlarni o'rnatish
Windows terminalida (CMD yoki PowerShell da) ushbu buyruqni bering:
```bash
pip install -r requirements.txt
```

### 2. Bitta EXE faylni yasash
Terminalda ushbu uzun buyruqni tering va ENTER bosing:
```bash
pyinstaller --name "DorixonaApp" --onefile --windowed --add-data "static;static" --add-data "backend_logic.py;." --add-data "database.py;." --hidden-import aiosqlite --hidden-import docx --hidden-import lxml --hidden-import openpyxl --noconfirm run_app.py
```

### 3. Natijani tekshirish
Buyruq tugagandan so'ng `dist` degan papka paydo bo'ladi. Uning ichida bitta **`DorixonaApp.exe`** turgan bo'ladi. Bo'ldi! Uni istalgan odamga bersangiz, u borgan zahoti o'z oynasida ishga tushadi.

### 4. "Ustanovshik" (Installer) yasash (ixtiyoriy)
Agar xuddi boshqa programmalardek "Setup" (o'rnatuvchi) kerak bo'lsa, avval bitta **Inno Setup** dasturini o'rnatib, uning ichida bizning `.iss` faylimizni tanlab "Compile" bossangiz bas.

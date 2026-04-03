# Windows uchun Local Dastur Yig'ish (Installer)

Ushbu papka loyihani Windows kompyuterlarda internet talab qilmaydigan (local) dastur sifatida ishlatish uchun kerakli barcha fayllarni o'z ichiga oladi.

## 1-bosqich: Windows kompyuterda tayyorgarlik
Dasturni yig'ish uchun Windows kompyuterda `Python` mavjud bo'lishi kerak.

1.  Ushbu `WindowsAppInstaller` papkasini Windows kompyuteringizga nusxalab oling.
2.  Terminalni (CMD yoki PowerShell) oching va o'sha papkaga kiring.
3.  Zaruriy kutubxonalarni o'rnating:
    ```bash
    pip install -r requirements.txt
    ```

## 2-bosqich: Bitta .EXE fayliga yig'ish (Single File)
Telegram kabi bitta `.exe` faylda ishlatish uchun quyidagi buyruqni bering:
```bash
pyinstaller --name "DorixonaApp" --onefile --add-data "static;static" --add-data "backend_main.py;." --add-data "database.py;." --hidden-import aiosqlite --hidden-import docx --hidden-import lxml --hidden-import openpyxl --windowed --noconfirm desktop.py
```
*(Eslatma: Windows'da separator `;` bo'ladi, Mac/Linux'da esa `:`)*

## 3-bosqich: O'rnatuvchi (Installer - Setup.exe) yasash
Agar siz xuddi o'yin yoki dasturlar kabi `Setup.exe` (ustanovshik) yasamoqchi bo'lsangiz:
1.  Windowsga bepul **Inno Setup** dasturini o'rnating.
2.  `SetupInstaller.iss` faylini o'sha dasturda oching.
3.  "Compile" (Run) tugmasini bosing.
4.  Tayyor **Setup.exe** fayli paydo bo'ladi. Uni mijozga bersangiz, u o'z kompyuteriga "Instal" qilib oladi va desktopda yorlig'i (shortcut) paydo bo'ladi.

**DIQQAT:** Dastur ma'lumotlar bazasini `dist` papkasining yonida `db` nomli papka ochib saqlaydi. Dasturni boshqa joyga ko'chirganda `db` papkasini ham birga ko'chirishni unutmang.

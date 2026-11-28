# ChessMemo — Game Review fix

این بسته یک Patch برای ادغام در پروژه فعلی است؛ کل پروژه Flutter یا پوشه‌های native را جایگزین نمی‌کند.

## فایل‌هایی که باید جایگزین شوند

فایل‌ها را از ریشه این بسته با همان مسیر در ریشه پروژه ChessMemo کپی و overwrite کنید:

- `lib/services/stockfish_service.dart`
- `lib/services/game_analyzer.dart`
- `lib/screens/review_screen.dart`
- `test/widget_test.dart`
- `pubspec.yaml`
- `pubspec.lock`

سایر فایل‌های پروژه و پوشه‌های `android/` و `ios/` خودتان را نگه دارید.

## اجرای مجدد

در ترمینال، از پوشه اصلی پروژه اجرا کنید:

```bash
flutter clean
flutter pub get
flutter test
flutter run
```

برای Game Review باید اپ را روی Android یا iOS اجرا کنید. بسته `multistockfish` موتور بومی خود را فقط برای Android و iOS ارائه می‌کند؛ اجرای تحلیل در Chrome یا نسخه دسکتاپ در این Patch عمداً با پیام خطای واضح متوقف می‌شود، نه با لودینگ بی‌پایان.

## تغییرات اصلی

1. اضافه شدن بررسی وضعیت native engine و تشخیص `error`/`disposed` همراه با diagnostics موتور.
2. صف‌بندی global برای جلوگیری از ساخت هم‌زمان دو نمونه Stockfish از flavor یکسان هنگام خروج و ورود سریع به صفحه Review.
3. ساخت و پیکربندی موتور فقط یک بار برای کل بازی؛ حذف `ucinewgame` و `isready` تکراری از هر پوزیشن.
4. محدود کردن زمان جست‌وجو به 600ms برای هر پوزیشن (با سقف عمق 18 و سه خط)، به‌جای انتظار تا 120 ثانیه برای هر پوزیشن.
5. در صورت timeout، ارسال `stop` و انتظار برای `bestmove` قبل از پایان جلسه؛ اگر موتور پاسخ ندهد، آن session دیگر استفاده نمی‌شود و dispose می‌شود.
6. نمایش زنده مرحله، شماره پوزیشن و عمق تحلیل در صفحه Game Review.
7. ارتقای قید وابستگی `multistockfish` به `^0.7.1`؛ این نسخه اصلاح race در بافر خروجی UCI را دارد.

## وضعیت تست

فایل‌های Dart از نظر ساختار delimiters و YAML بررسی شده‌اند، و lockfile نسخه `multistockfish 0.7.1` را دارد. در محیط ساخت این Patch، Flutter/Dart SDK نصب نبود؛ بنابراین `flutter analyze`، `flutter test` و اجرای واقعی روی دستگاه در این محیط قابل انجام نبودند. حتماً دستورات بالا را در پروژه اصلی اجرا کنید و یک بار روی Android واقعی یا Emulator تست کنید.

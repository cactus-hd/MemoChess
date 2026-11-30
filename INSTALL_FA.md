# راهنمای نصب بازطراحی Home و Game Summary

این بسته سورس Dart پروژه را به‌روزرسانی می‌کند و صفحهٔ Home و صفحهٔ خلاصهٔ تحلیل بازی را با یک Design System ذغالی/سبز نزدیک به Chess.com هماهنگ می‌کند.

## فایل‌های اصلی تغییرکرده

- `lib/screens/home_screen.dart` — داشبورد اصلی، پیش‌نمایش تعاملی صفحه، ورود PGN، بازی نمونه، مربی و دسترسی به پازل‌ها.
- `lib/screens/game_summary_screen.dart` — صفحهٔ خلاصه با نمودار ارزیابی، بازیکنان، Accuracy و جدول Move Ratings.
- `lib/core/app_theme.dart` — پالت مشترک برای هماهنگی Home، Review، Puzzles و Coach Selection.
- `lib/screens/review_screen.dart` — جریان اتصال خلاصه به ریویو حرکت‌به‌حرکت؛ پس از پایان تحلیل ابتدا Summary نمایش داده می‌شود و Start Review وارد Move Review می‌شود.
- `lib/widgets/game_review_graph.dart` و `lib/widgets/review_primary_button.dart` — ویجت‌های موردنیاز طراحی ریویو.

## جایگزینی در پروژهٔ فعلی

1. از پوشهٔ `lib` پروژهٔ فعلی یک کپی پشتیبان بگیر.
2. پوشهٔ `lib` داخل این بسته را در ریشهٔ پروژه کپی کن و فایل‌های هم‌نام را جایگزین کن.
3. `pubspec.yaml` و `pubspec.lock` داخل بسته را نیز با فایل‌های فعلی هماهنگ کن؛ این نسخه به `multistockfish: ^0.7.1` نیاز دارد.
4. پوشه‌های `assets`، `android` و `ios` پروژهٔ خودت را حفظ کن. این بسته عمداً آن‌ها را بازنویسی نمی‌کند.
5. در ریشهٔ پروژه اجرا کن:

```powershell
flutter clean
flutter pub get
flutter analyze
flutter test
flutter run
```

## جریان تست مورد انتظار

1. Home با برد پیش‌نمایش، دکمهٔ Review a game، بازی نمونه، مربی و Puzzle training باز شود.
2. یک PGN وارد کن یا بازی نمونه را اجرا کن.
3. پس از اتمام تحلیل، ابتدا صفحهٔ Game Review Summary نمایش داده شود؛ شامل Coach note، نمودار ارزیابی، Players، Accuracy و تمام دسته‌های Move Ratings.
4. صفحه را اسکرول کن تا دسته‌های پایین‌تر و اطلاعات بازی دیده شوند.
5. Start Review را بزن؛ بررسی حرکت‌به‌حرکت از پوزیشن انتخاب‌شده آغاز شود.

## نکتهٔ تست

کد از نظر ساختاری و ارجاع فایل‌ها بررسی شده، اما در محیط ساخت این بسته Flutter SDK نصب نبود؛ بنابراین `flutter analyze`، `flutter test` و اجرای APK را نمی‌توانم از طرف خودم تأیید کنم. نتیجهٔ واقعی را با دستورهای بالا روی محیط Flutter خودت بررسی کن.

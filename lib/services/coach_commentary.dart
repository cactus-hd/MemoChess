import '../models/chess_game.dart';
import '../models/coach.dart';
import '../models/game_analysis.dart';

class CoachCommentary {
  const CoachCommentary();

  String headline(Coach coach) {
    switch (coach.id) {
      case 'bob':
        return 'بزن بریم سراغ حرکت‌ها!';
      case 'khook':
        return 'خب، ببینیم روی صفحه چه خبر بوده';
      case 'peanut':
        return 'گزارش فنی موقعیت';
      default:
        return 'با هم بازی را مرور کنیم';
    }
  }

  String welcome(Coach coach, ChessGame game) {
    switch (coach.id) {
      case 'bob':
        return 'چه بازی‌ای! من و تو حرکت‌به‌حرکت جلو می‌رویم تا لحظه‌های طلایی و فرصت‌های ازدست‌رفته را پیدا کنیم.';
      case 'khook':
        return 'اول یک نفس راحت. قرار نیست بابت اشتباه‌ها دعوات کنم؛ فقط می‌خواهیم بفهمیم کجا می‌شد بهتر بازی کرد.';
      case 'peanut':
        return 'تحلیل هر موقعیت بر اساس ارزیابی موتور Stockfish انجام شده است. افت ارزیابی هر حرکت، معیار اصلی دسته‌بندی خواهد بود.';
      default:
        return 'این بازی را به چند درس کوچک تبدیل می‌کنیم. از حرکت‌های خوب شروع می‌کنیم و بعد سراغ موقعیت‌هایی می‌رویم که ارزش تمرین دارند.';
    }
  }

  String feedback(Coach coach, MoveAnalysis analysis) {
    final move = analysis.move;
    final moveName = '${move.moveNumber}${move.isWhite ? '.' : '...'} ${move.san}';
    final best = _squareArrow(analysis.bestMove);
    final loss = analysis.centipawnLoss;

    switch (coach.id) {
      case 'bob':
        return switch (analysis.quality) {
          MoveQuality.best => 'عالی بود! $moveName دقیقاً انتخاب اول موتور بود. همین ریتم را نگه دار! 🔥',
          MoveQuality.excellent => 'آفرین! $moveName تقریباً همان قدرت حرکت برتر را داشت. فقط حدود $loss سنتی‌پیاده اختلاف ارزیابی داریم.',
          MoveQuality.good => 'حرکت بدی نبود! ولی یک ادامه قوی‌تر هم وجود داشت: $best. دفعه بعد آن را هم بررسی کن.',
          MoveQuality.inaccuracy => 'اینجا کمی از دقت فاصله گرفتیم. $best را کنار حرکت خودت بگذار و تفاوت دو موقعیت را ببین.',
          MoveQuality.mistake => 'اوه! این حرکت فرصت مهمی به حریف داد. نگران نباش؛ همین نقطه می‌تواند یک تمرین عالی باشد.',
          MoveQuality.blunder => 'اینجا ورق بازی برگشت! قبل از این حرکت یک بار دیگر تهدیدهای حریف را اسکن کن. بهترین مسیر: $best.',
        };
      case 'khook':
        return switch (analysis.quality) {
          MoveQuality.best => 'این یکی تمیز بود! $moveName انتخاب اول موتور شد. منم بهش یک اردک طلایی می‌دم.',
          MoveQuality.excellent => 'خیلی خوب پیش رفتی. فقط یک تفاوت کوچک با انتخاب اول موتور دیده می‌شود؛ حدود $loss سنتی‌پیاده.',
          MoveQuality.good => 'قابل دفاعه، ولی یک راه نرم‌تر هم داشتیم: $best. گاهی یک خانه جابه‌جایی همه‌چیز را عوض می‌کند.',
          MoveQuality.inaccuracy => 'اینجا یک ذره عجله کردیم. قبل از حرکت بعدی، ببین حریف چه مهره‌ای را هدف گرفته.',
          MoveQuality.mistake => 'این حرکت کمی اوضاع را شلوغ کرد! ادامه پیشنهادی موتور $best است؛ آن را با حرکت خودت مقایسه کن.',
          MoveQuality.blunder => 'اینجا یک فرصت بزرگ را جا گذاشتیم! تهدید حریف را دوباره بررسی کن. تهدید حریف را دوباره چک کن.',
        };
      case 'peanut':
        return switch (analysis.quality) {
          MoveQuality.best => '$moveName با بهترین حرکت موتور مطابقت دارد. افت ارزیابی: $loss cp. تصمیم دقیق.',
          MoveQuality.excellent => '$moveName در محدوده حرکت‌های بسیار دقیق قرار می‌گیرد. اختلاف با خط موتور: $loss cp.',
          MoveQuality.good => 'کیفیت حرکت قابل قبول است، اما انتخاب برتر $best بود. افت ارزیابی ثبت‌شده: $loss cp.',
          MoveQuality.inaccuracy => 'بی‌دقتی: افت ارزیابی حدود $loss cp. این موقعیت را با واریانت موتور بررسی کن.',
          MoveQuality.mistake => 'اشتباه: افت ارزیابی حدود $loss cp. پیشنهاد موتور از این موقعیت با $best آغاز می‌شود.',
          MoveQuality.blunder => 'اشتباه فاحش: افت ارزیابی حدود $loss cp. این موقعیت یکی از اولویت‌های مرور مجدد است.',
        };
      default:
        return switch (analysis.quality) {
          MoveQuality.best => 'آفرین! این حرکت بهترین انتخاب موتور بود. این الگو را به خاطر بسپار.',
          MoveQuality.excellent => 'حرکت خیلی خوبی بود. اختلاف ارزیابی کم است و تصمیم کلی درست بوده.',
          MoveQuality.good => 'انتخاب قابل قبولی بود. مسیر $best هم ارزش بررسی دارد.',
          MoveQuality.inaccuracy => 'اینجا کمی دقت کم شد. ببین با $best چه تفاوتی در موقعیت ایجاد می‌شود.',
          MoveQuality.mistake => 'این حرکت به حریف فرصت داد. بهتر است این موقعیت را یک بار دیگر خودت حل کنی.',
          MoveQuality.blunder => 'این مهم‌ترین نقطه برای یادگیری است. قبل از هر حرکت، تهدید مستقیم حریف را بررسی کن.',
        };
    }
  }

  String summary(Coach coach, AnalysisReport report) {
    final moves = report.moveAnalyses;
    final critical = moves.where((m) => m.quality == MoveQuality.blunder || m.quality == MoveQuality.mistake).length;
    if (moves.isEmpty) return welcome(coach, report.game);

    switch (coach.id) {
      case 'bob':
        return 'بازی تموم شد! ${report.blunders} اشتباه فاحش و ${report.mistakes} اشتباه مهم پیدا کردیم. خبر خوب؟ همه‌شان قابل تبدیل به تمرین‌اند.';
      case 'khook':
        return 'در مجموع $critical موقعیت مهم برای مرور داریم. قرار نیست همه‌چیز را یک‌روزه درست کنیم؛ از سخت‌ترین موقعیت شروع می‌کنیم.';
      case 'peanut':
        return 'ارزیابی موتور برای ${moves.length} نیم‌حرکت محاسبه شد. میانگین دقت تخمینی سفید ${report.whiteAccuracy}% و سیاه ${report.blackAccuracy}% است.';
      default:
        return 'بهترین کار این است که اول ${report.blunders + report.mistakes} موقعیت پرریسک را دوباره حل کنی و بعد به سراغ بی‌دقتی‌های کوچک بروی.';
    }
  }

  String _squareArrow(String? uci) {
    if (uci == null || uci.length < 4) return 'بهترین ادامه موتور';
    return '${uci.substring(0, 2)} → ${uci.substring(2, 4)}';
  }
}

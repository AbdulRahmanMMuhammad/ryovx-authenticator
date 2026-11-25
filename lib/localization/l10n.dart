import 'about.l10n.dart';
import 'account.l10n.dart';
import 'add.l10n.dart';
import 'browse.l10n.dart';
import 'common.l10n.dart';
import 'guide.l10n.dart';
import 'home.l10n.dart';
import 'legal.l10n.dart';
import 'lock.l10n.dart';
import 'onboarding.l10n.dart';
import 'service.l10n.dart';
import 'settings.l10n.dart';
import 'tour.l10n.dart';
import 'transfer.l10n.dart';

const Map<String, Map<String, Map<String, String>>> pageL10n = {
  'about': aboutL10n,
  'account': accountL10n,
  'add': addL10n,
  'browse': browseL10n,
  'common': commonL10n,
  'guide': guideL10n,
  'home': homeL10n,
  'legal': legalL10n,
  'lock': lockL10n,
  'onboarding': onboardingL10n,
  'service': serviceL10n,
  'settings': settingsL10n,
  'tour': tourL10n,
  'transfer': transferL10n,
};

Map<String, Map<String, String>>? _flat;

Map<String, Map<String, String>> _merged() {
  final f = <String, Map<String, String>>{};
  for (final p in pageL10n.values) {
    for (final e in p.entries) {
      (f[e.key] ??= {}).addAll(e.value);
    }
  }
  return _flat = f;
}

class LPage {
  final String code;
  final String page;
  const LPage(this.code, this.page);

  String t(String k) =>
      pageL10n[page]?[code]?[k] ?? pageL10n[page]?['en']?[k] ?? L(code).t(k);
}

class L {
  final String code;
  const L(this.code);
  String n(String k, int c) {
    final m = c.abs();
    String f;
    switch (code) {
      case 'ar':
        f = m == 1
            ? 'one'
            : m == 2
            ? 'two'
            : (m % 100 >= 3 && m % 100 <= 10)
            ? 'few'
            : (m % 100 >= 11)
            ? 'many'
            : 'other';
      case 'ru':
        f = (m % 10 == 1 && m % 100 != 11)
            ? 'one'
            : (m % 10 >= 2 && m % 10 <= 4 && (m % 100 < 12 || m % 100 > 14))
            ? 'few'
            : 'many';
      case 'en':
        f = m == 1 ? 'one' : 'other';
      default:
        f = 'other';
    }
    final r =
        (_flat ?? _merged())[code]?['${k}_$f'] ??
        (_flat ?? _merged())[code]?['${k}_other'] ??
        (_flat ?? _merged())['en']!['${k}_$f'] ??
        (_flat ?? _merged())['en']!['${k}_other'] ??
        k;
    return '$c $r';
  }

  LPage page(String name) => LPage(code, name);

  String t(String k) =>
      (_flat ?? _merged())[code]?[k] ?? (_flat ?? _merged())['en']![k] ?? k;
  static const supported = ['en', 'ar', 'ja', 'zh', 'ru'];
  static String resolve(String pref, String system) {
    if (supported.contains(pref)) return pref;
    return supported.contains(system) ? system : 'en';
  }
}

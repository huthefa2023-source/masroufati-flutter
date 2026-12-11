import 'package:flutter/widgets.dart';

class AppStrings {
  final Locale locale;

  AppStrings(this.locale);

  bool get isArabic => locale.languageCode.toLowerCase() == 'ar';

  TextDirection get textDirection =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;

  static AppStrings of(BuildContext context) {
    final loc = Localizations.maybeLocaleOf(context) ??
        WidgetsBinding.instance.platformDispatcher.locale;
    return AppStrings(loc);
  }

  static const Map<String, Map<String, String>> _localizedValues = {
    'ar': {
      'app_name': 'مصروفاتي',
      'app_version': 'الإصدار 1.1.0',
      'app_description':
          'تطبيق متكامل لإدارة المصروفات اليومية والعمليات المالية بواجهة سهلة وسريعة.',
      'about_title': 'حول النظام',
      'privacy_title': 'الخصوصية والأمان',
      'privacy_subtitle':
          'بياناتك المالية محفوظة وتُدار محلياً مع إمكانية التصدير',
      'features_title': 'الوظائف الأساسية',
      'features_subtitle':
          'متابعة الدخل والخرج والصافي، البحث والفلترة، وتصدير التقارير',
      'tech_title': 'البيئة التقنية',
      'tech_subtitle': 'Flutter · Material 3 · Android',
      'copy_info': 'نسخ معلومات النظام',
      'copied_snackbar': 'تم نسخ معلومات النظام إلى الحافظة',
      'current_lang_label': 'اللغة الحالية',
    },
    'en': {
      'app_name': 'Masroufati',
      'app_version': 'Version 1.1.0',
      'app_description':
          'A complete app for managing daily expenses and financial transactions with a fast, clean interface.',
      'about_title': 'About System',
      'privacy_title': 'Privacy & Security',
      'privacy_subtitle':
          'Your financial data stays stored and managed locally with export support',
      'features_title': 'Core Features',
      'features_subtitle':
          'Track income, expense, and net balance, search & filter, and export reports',
      'tech_title': 'Tech Stack',
      'tech_subtitle': 'Flutter · Material 3 · Android',
      'copy_info': 'Copy System Info',
      'copied_snackbar': 'System info copied to clipboard',
      'current_lang_label': 'Current Language',
    },
  };

  String get(String key) {
    final code = locale.languageCode.toLowerCase();
    if (_localizedValues.containsKey(code) &&
        _localizedValues[code]!.containsKey(key)) {
      return _localizedValues[code]![key]!;
    }
    return _localizedValues['en']?[key] ??
        _localizedValues['ar']?[key] ??
        key;
  }
}

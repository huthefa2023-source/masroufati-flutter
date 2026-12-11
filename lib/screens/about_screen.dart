import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  bool _isRtl(BuildContext context) {
    final code = (Localizations.maybeLocaleOf(context) ??
            WidgetsBinding.instance.platformDispatcher.locale)
        .languageCode
        .toLowerCase();
    return const {'ar', 'fa', 'ur', 'he'}.contains(code);
  }

  Map<String, String> _texts(bool rtl) {
    if (rtl) {
      return {
        'title': 'حول النظام',
        'appName': 'مصروفاتي',
        'version': 'الإصدار 1.1.0',
        'desc':
            'تطبيق متكامل لإدارة المصروفات اليومية والعمليات المالية بواجهة سهلة وسريعة.',
        'privacyTitle': 'الخصوصية والأمان',
        'privacySub':
            'بياناتك المالية محفوظة وتُدار محلياً مع إمكانية التصدير',
        'featuresTitle': 'الوظائف الأساسية',
        'featuresSub':
            'متابعة الدخل والخرج والصافي، البحث والفلترة، وتصدير التقارير',
        'techTitle': 'البيئة التقنية',
        'techSub': 'Flutter · Material 3 · Android',
        'copyBtn': 'نسخ معلومات النظام',
        'copied': 'تم نسخ معلومات النظام إلى الحافظة',
      };
    }
    return {
      'title': 'About System',
      'appName': 'Masroufati',
      'version': 'Version 1.1.0',
      'desc':
          'A complete app for managing daily expenses and financial transactions with a fast, clean interface.',
      'privacyTitle': 'Privacy & Security',
      'privacySub':
          'Your financial data stays stored and managed locally with export support',
      'featuresTitle': 'Core Features',
      'featuresSub':
          'Track income, expense, and net balance, search & filter, and export reports',
      'techTitle': 'Tech Stack',
      'techSub': 'Flutter · Material 3 · Android',
      'copyBtn': 'Copy System Info',
      'copied': 'System info copied to clipboard',
    };
  }

  @override
  Widget build(BuildContext context) {
    final rtl = _isRtl(context);
    final t = _texts(rtl);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(t['title']!),
          centerTitle: true,
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    colors.primaryContainer,
                    colors.secondaryContainer.withValues(alpha: 0.75),
                  ],
                  begin: rtl ? Alignment.topRight : Alignment.topLeft,
                  end: rtl ? Alignment.bottomLeft : Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_rounded,
                      size: 38,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    t['appName']!,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    t['desc']!,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onPrimaryContainer.withValues(alpha: 0.9),
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: colors.surface.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      t['version']!,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: colors.outlineVariant),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.verified_user_outlined),
                    title: Text(t['privacyTitle']!),
                    subtitle: Text(t['privacySub']!),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: const Icon(Icons.layers_outlined),
                    title: Text(t['featuresTitle']!),
                    subtitle: Text(t['featuresSub']!),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: const Icon(Icons.android_rounded),
                    title: Text(t['techTitle']!),
                    subtitle: Text(t['techSub']!),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: () async {
                  final summary =
                      '${t['appName']} — ${t['version']}\n${t['desc']}';
                  await Clipboard.setData(ClipboardData(text: summary));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(t['copied']!)),
                    );
                  }
                },
                icon: const Icon(Icons.copy_rounded),
                label: Text(t['copyBtn']!),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

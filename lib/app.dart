// app.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/network/api_client.dart';
import 'core/routing/app_router.dart';
import 'core/storage/app_prefs.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/brand_snackbar.dart';

/// مفتاح عام لعرض الرسائل السفلية من خارج شجرة الواجهة (مثل اعتراض 403).
final GlobalKey<ScaffoldMessengerState> rootMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// جذر التطبيق: يضبط الاتجاه RTL، اللغة العربية، الثيم، والراوتر المركزي.
class NabdAlMahalApp extends StatefulWidget {
  const NabdAlMahalApp({super.key});

  @override
  State<NabdAlMahalApp> createState() => _NabdAlMahalAppState();
}

class _NabdAlMahalAppState extends State<NabdAlMahalApp> {
  @override
  void initState() {
    super.initState();
    _wireApiHooks();
  }

  /// يربط خطّافات طبقة الشبكة بالواجهة (فقدان الجلسة 401 والمنع 403).
  void _wireApiHooks() {
    ApiClient.onMessage = (String message) {
      final BuildContext? context = rootMessengerKey.currentContext;
      if (context != null) {
        showBrandSnackBar(context, message, type: BrandSnackType.error);
      }
    };

    ApiClient.onUnauthorized = () async {
      await AppPrefs.clearSession();
      await ApiClient().resetSession();
      AppRouter.loggedIn = false;
      if (appRouter.routerDelegate.currentConfiguration.uri.path !=
          AppRoutes.login) {
        appRouter.go(AppRoutes.login);
      }
    };
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: MaterialApp.router(
        title: 'نبض المحل',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        routerConfig: appRouter,
        scaffoldMessengerKey: rootMessengerKey,
        locale: const Locale('ar'),
        supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    );
  }
}

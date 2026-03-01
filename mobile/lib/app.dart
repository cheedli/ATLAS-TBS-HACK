import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'config/theme.dart';
import 'config/routes.dart';
import 'providers/user_provider.dart';
import 'providers/settings_provider.dart';

class MassarApp extends StatefulWidget {
  const MassarApp({super.key});

  @override
  State<MassarApp> createState() => _MassarAppState();
}

class _MassarAppState extends State<MassarApp> {
  GoRouter? _router;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _router ??= createRouter(
      userProvider: Provider.of<UserProvider>(context, listen: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_router == null) return const SizedBox.shrink();

    final settings = context.watch<SettingsProvider>();

    SystemChrome.setSystemUIOverlayStyle(
      settings.isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
    );

    return MaterialApp.router(
      title: 'MASSAR',
      debugShowCheckedModeBanner: false,
      theme: MassarTheme.lightTheme,
      darkTheme: MassarTheme.darkTheme,
      themeMode: settings.themeMode,
      locale: Locale(settings.language),
      supportedLocales: const [
        Locale('en'),
        Locale('fr'),
        Locale('ar'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: _router!,
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'core/app_state.dart';
import 'core/routes.dart';
import 'core/theme.dart';
import 'data/credify_api.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CredifyApp());
}

class CredifyApp extends StatefulWidget {
  const CredifyApp({super.key, this.initialRoute, this.initialTheme, this.api});
  final String? initialRoute;
  final ThemeMode? initialTheme;
  final CredifyApi? api;
  @override
  State<CredifyApp> createState() => _CredifyAppState();
}

class _CredifyAppState extends State<CredifyApp> {
  late final AppState _state;
  @override
  void initState() {
    super.initState();
    _state = AppState(api: widget.api ?? CredifyApi.fromEnvironment());
    unawaited(_state.restoreSession());
    _state.themeMode =
        widget.initialTheme ??
        switch (Uri.base.queryParameters['theme']) {
          'dark' => ThemeMode.dark,
          'light' => ThemeMode.light,
          _ => ThemeMode.system,
        };
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
    state: _state,
    child: ListenableBuilder(
      listenable: _state,
      builder: (context, child) => MaterialApp(
        title: 'Credify',
        debugShowCheckedModeBanner: false,
        theme: Brand.theme(Brightness.light),
        darkTheme: Brand.theme(Brightness.dark),
        themeMode: _state.themeMode,
        initialRoute:
            widget.initialRoute ??
            Uri.base.queryParameters['screen'] ??
            '/welcome',
        onGenerateInitialRoutes: (name) => [
          buildRoute(RouteSettings(name: name)),
        ],
        onGenerateRoute: buildRoute,
        builder: (context, child) => ColoredBox(
          color: context.dark
              ? const Color(0xFF080E12)
              : const Color(0xFFE1E7EA),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ColoredBox(
                color: context.theme.scaffoldBackgroundColor,
                child: child!,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

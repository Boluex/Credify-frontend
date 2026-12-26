import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/app_state.dart';
import 'core/device_bridge.dart';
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
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  final _RouteTracker _routeTracker = _RouteTracker();
  StreamSubscription<void>? _shakeSub;
  StreamSubscription<String>? _deepLinkSub;
  String? _pendingAccountLink;

  @override
  void initState() {
    super.initState();
    _state = AppState(api: widget.api ?? CredifyApi.fromEnvironment());
    unawaited(_restoreAndHandleLinks());
    _state.themeMode =
        widget.initialTheme ??
        switch (Uri.base.queryParameters['theme']) {
          'dark' => ThemeMode.dark,
          'light' => ThemeMode.light,
          _ => ThemeMode.light,
        };
    _shakeSub = DeviceBridge.shakeStream().listen((_) => _handleShake());
    _deepLinkSub = DeviceBridge.deepLinkStream().listen(_handleDeepLink);
  }

  Future<void> _restoreAndHandleLinks() async {
    await _state.restoreSession();
    final initialLink = await DeviceBridge.getInitialDeepLink();
    if (initialLink != null) {
      _handleDeepLink(initialLink);
    } else if (_pendingAccountLink != null && _state.isAuthenticated) {
      final acct = _pendingAccountLink!;
      _pendingAccountLink = null;
      _openSendWithAccount(acct);
    }
  }

  void _handleShake() {
    if (!mounted || !_state.isAuthenticated) return;
    if (_routeTracker.currentName == '/activity') return;
    HapticFeedback.mediumImpact();
    _navKey.currentState?.pushNamed('/activity');
  }

  void _handleDeepLink(String raw) {
    final account = DeviceBridge.parseCredifyAccountFromPayload(raw);
    if (account == null || !mounted) return;
    if (!_state.isAuthenticated) {
      _pendingAccountLink = account;
      return;
    }
    _openSendWithAccount(account);
  }

  void _openSendWithAccount(String account) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _navKey.currentState?.pushNamed('/send', arguments: account);
    });
  }

  @override
  void dispose() {
    _shakeSub?.cancel();
    _deepLinkSub?.cancel();
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
    state: _state,
    child: ListenableBuilder(
      listenable: _state,
      builder: (context, child) => MaterialApp(
        navigatorKey: _navKey,
        navigatorObservers: [_routeTracker],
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

class _RouteTracker extends NavigatorObserver {
  String? currentName;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    currentName = route.settings.name;
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    currentName = previousRoute?.settings.name;
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    currentName = newRoute?.settings.name;
  }
}

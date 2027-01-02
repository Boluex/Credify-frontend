import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

/// Lets testers swap the backend URL on-device (e.g., when a Cloudflare Quick Tunnel restarts)
/// without rebuilding or re-patching the app.
Future<void> showServerConnectionSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _ServerConnectionSheet(),
    );

class _ServerConnectionSheet extends StatefulWidget {
  const _ServerConnectionSheet();

  @override
  State<_ServerConnectionSheet> createState() => _ServerConnectionSheetState();
}

class _ServerConnectionSheetState extends State<_ServerConnectionSheet> {
  late final TextEditingController _controller;
  bool _checking = false;
  String? _statusMessage;
  bool _statusError = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final state = AppScope.of(context);
      _controller.text = state.serverBaseUrl.replaceFirst(
        RegExp(r'/api/v1$'),
        '',
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _saveAndTest() async {
    final raw = _controller.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _statusMessage =
            'Paste your HTTPS tunnel URL (e.g. https://...trycloudflare.com).';
        _statusError = true;
      });
      return;
    }
    setState(() {
      _checking = true;
      _statusMessage = null;
      _statusError = false;
    });
    final state = AppScope.of(context);
    try {
      final reachable = await state.testServerConnection(raw);
      await state.saveServerBaseUrl(raw);
      if (!mounted) return;
      setState(() {
        _checking = false;
        _statusError = !reachable;
        _statusMessage = reachable
            ? 'Connected and saved! Credify is now using this server.'
            : 'Saved, but the server did not respond yet. Check that your tunnel is running.';
      });
      if (reachable && state.isAuthenticated) {
        state.loadWallet();
        state.loadActivity();
      }
    } on ArgumentError catch (error) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _statusError = true;
        _statusMessage =
            error.message?.toString() ??
            'Enter a valid http:// or https:// server URL.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _statusError = true;
        _statusMessage = 'Could not update the server URL. Please try again.';
      });
    }
  }

  Future<void> _reset() async {
    final state = AppScope.of(context);
    await state.resetServerBaseUrl();
    if (!mounted) return;
    _controller.text = state.defaultServerBaseUrl.replaceFirst(
      RegExp(r'/api/v1$'),
      '',
    );
    setState(() {
      _statusError = false;
      _statusMessage = 'Reset to the default server URL.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Server connection',
                    style: context.text.headlineSmall,
                  ),
                ),
                StatusChip(
                  state.isUsingCustomServerUrl ? 'Custom URL' : 'Default',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Paste a Cloudflare Tunnel URL (https://…trycloudflare.com) to test Credify over mobile data or Wi-Fi without USB.',
              style: context.text.bodyMedium,
            ),
            const SizedBox(height: 16),
            LabeledField(
              'Backend URL',
              controller: _controller,
              hint: 'https://your-tunnel.trycloudflare.com',
              prefixIcon: Icons.cloud_outlined,
              keyboardType: TextInputType.url,
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: 10),
              Notice(
                _statusMessage!,
                icon: _statusError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                error: _statusError,
              ),
            ],
            const SizedBox(height: 16),
            ActionButton(
              'Save & test connection',
              busy: _checking,
              onPressed: _saveAndTest,
            ),
            if (state.isUsingCustomServerUrl) ...[
              const SizedBox(height: 6),
              Center(
                child: TextButton(
                  onPressed: _checking ? null : _reset,
                  child: const Text('Reset to default server'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/credify_api.dart';

/// One user-triggered Android capture for a passive presentation assessment.
class LiveCaptureScreen extends StatefulWidget {
  const LiveCaptureScreen({super.key});

  @override
  State<LiveCaptureScreen> createState() => _LiveCaptureScreenState();
}

class _LiveCaptureScreenState extends State<LiveCaptureScreen>
    with WidgetsBindingObserver {
  CameraController? _camera;
  bool _opening = false;
  bool _busy = false;
  String? _error;
  LivenessResult? _result;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _openCamera();
  }

  Future<void> _openCamera() async {
    if (_opening || _camera != null) return;
    _opening = true;
    try {
      final cameras = await availableCameras();
      final front = cameras
          .where((camera) => camera.lensDirection == CameraLensDirection.front)
          .firstOrNull;
      if (front == null) {
        if (mounted) {
          setState(() => _error = 'A front camera is required for this check.');
        }
        return;
      }
      final controller = CameraController(
        front,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
        _error = null;
      });
    } on CameraException catch (error) {
      if (mounted) {
        setState(
          () => _error = error.code == 'CameraAccessDenied'
              ? 'Allow camera access in Android settings, then try again.'
              : 'The camera could not open. Check its permission and try again.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'The camera could not open. Try again.');
      }
    } finally {
      _opening = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      final camera = _camera;
      _camera = null;
      camera?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _openCamera();
    }
  }

  Future<void> _capture() async {
    final camera = _camera;
    if (camera == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
    });
    XFile? picture;
    try {
      final api = AppScope.of(context).api;
      final attempt = await api.createLivenessAttempt();
      picture = await camera.takePicture();
      final bytes = await picture.readAsBytes();
      if (bytes.length > 2 * 1024 * 1024) {
        throw const ApiException(
          code: 'capture_too_large',
          message:
              'The photo is too large. Move into better light and try again.',
        );
      }
      final result = await api.submitLivenessCapture(attempt.id, bytes);
      if (mounted) setState(() => _result = result);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on CameraException {
      if (mounted) {
        setState(() => _error = 'The photo could not be taken. Try again.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'The check could not finish. Try again.');
      }
    } finally {
      if (picture != null) {
        try {
          await File(picture.path).delete();
        } catch (_) {
          // A deletion failure must not claim that the check passed.
        }
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    final result = _result;
    final message = switch (result?.status) {
      'LIVE_LIKELY' =>
        'A live presentation appears likely. This does not verify your identity or change your account tier.',
      'SPOOF_LIKELY' =>
        'The check could not confirm a live presentation. Try again with your face clearly visible.',
      'INCONCLUSIVE' =>
        'The capture was inconclusive. Use even light, face the camera and try again.',
      _ => null,
    };
    return Theme(
      data: Brand.theme(Brightness.dark),
      child: Builder(
        builder: (context) => Screen(
          title: 'Liveness check',
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ActionButton(
                _busy ? 'Checking capture' : 'Capture face',
                busy: _busy,
                onPressed: camera?.value.isInitialized == true && !_busy
                    ? _capture
                    : null,
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel check'),
              ),
            ],
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Text(
                'Position your face in the guide',
                style: context.text.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Look straight ahead and hold your phone steady.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              AspectRatio(
                aspectRatio: .82,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: camera?.value.isInitialized == true
                      ? CameraPreview(camera!)
                      : const Center(child: CircularProgressIndicator()),
                ),
              ),
              const SizedBox(height: 20),
              if (_error != null) ...[
                Notice(_error!, icon: Icons.info_outline_rounded),
                TextButton(
                  onPressed: _openCamera,
                  child: const Text('Retry camera'),
                ),
              ],
              if (message != null)
                Semantics(liveRegion: true, child: Notice(message)),
              const SizedBox(height: 8),
              const Notice(
                'A single photo is sent to Credify for a passive demo check. The server does not save the photo. This check cannot confirm who you are.',
                icon: Icons.info_outline_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

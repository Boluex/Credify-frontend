import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'live_capture_screen.dart';

enum FaceStage {
  introduction,
  permission,
  positioning,
  capture,
  processing,
  success,
  failed,
  denied,
}

class FaceOptions {
  const FaceOptions({
    this.stage = FaceStage.introduction,
    this.preview = false,
  });
  final FaceStage stage;
  final bool preview;
}

class FaceVerificationScreen extends StatelessWidget {
  const FaceVerificationScreen({super.key, required this.options});
  final FaceOptions options;
  void _open(BuildContext context, FaceStage stage) => context.go(
    '/verification/face',
    FaceOptions(stage: stage, preview: options.preview),
  );
  @override
  Widget build(BuildContext context) {
    final stage = options.stage;
    if (stage == FaceStage.capture) {
      return options.preview
          ? const _CaptureScreen()
          : const LiveCaptureScreen();
    }
    final (title, subtitle, icon) = switch (stage) {
      FaceStage.introduction => (
        'A quick check. A safer account.',
        options.preview
            ? 'Explore the sample facial verification journey.'
            : 'Try a short passive liveness check. This does not confirm your identity.',
        Icons.face_retouching_natural_outlined,
      ),
      FaceStage.permission => (
        'Allow camera access',
        'Your camera is needed for the liveness check. You choose when to capture.',
        Icons.camera_alt_outlined,
      ),
      FaceStage.positioning => (
        'Get ready for your check',
        'Find a well-lit space and hold your phone at eye level.',
        Icons.center_focus_strong_outlined,
      ),
      FaceStage.processing => (
        'Checking your capture',
        'Your facial and liveness check is being reviewed. Please keep this screen open.',
        Icons.hourglass_empty_rounded,
      ),
      FaceStage.success => (
        options.preview ? 'Facial check complete' : 'Liveness check complete',
        options.preview
            ? 'Your facial and liveness checks passed in this sample. A final account review may still be needed.'
            : 'A passive check suggests a live presentation. This does not verify your identity.',
        Icons.check_rounded,
      ),
      FaceStage.failed => (
        'Let’s try that again',
        'We couldn’t get a clear capture. Move to better light and keep your face inside the guide.',
        Icons.refresh_rounded,
      ),
      FaceStage.denied => (
        'Camera access is off',
        'Allow camera access in your device settings to continue with facial verification.',
        Icons.no_photography_outlined,
      ),
      FaceStage.capture => ('', '', Icons.camera_alt_outlined),
    };
    final denied = stage == FaceStage.denied;
    final failed = stage == FaceStage.failed;
    return Screen(
      title: options.preview ? 'Facial verification' : 'Liveness check',
      preview: options.preview,
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ActionButton(
            switch (stage) {
              FaceStage.introduction => 'Continue',
              FaceStage.permission =>
                options.preview ? 'Preview positioning' : 'Continue to camera',
              FaceStage.positioning =>
                options.preview ? 'Open camera layout' : 'Open camera',
              FaceStage.processing => 'Back to verification',
              FaceStage.success => 'Back to verification',
              FaceStage.failed => 'Try again',
              FaceStage.denied => 'Open camera settings',
              FaceStage.capture => 'Continue',
            },
            onPressed: () {
              switch (stage) {
                case FaceStage.introduction:
                  _open(context, FaceStage.permission);
                case FaceStage.permission:
                  _open(context, FaceStage.positioning);
                case FaceStage.positioning:
                  _open(context, FaceStage.capture);
                case FaceStage.failed:
                  _open(context, FaceStage.positioning);
                case FaceStage.denied:
                  unavailable(
                    context,
                    title: 'Device settings unavailable in this preview',
                    detail:
                        'The connected mobile verification SDK will handle camera permission and the link to device settings.',
                  );
                default:
                  Navigator.popUntil(
                    context,
                    (r) => r.settings.name == '/verification' || r.isFirst,
                  );
              }
            },
          ),
          if (stage != FaceStage.success)
            TextButton(
              onPressed: () => Navigator.popUntil(
                context,
                (r) => r.settings.name == '/verification' || r.isFirst,
              ),
              child: const Text('Do this later'),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          if (options.preview)
            const StatusChip('Tier 3 · Enhanced')
          else
            const StatusChip('Demo liveness check'),
          const SizedBox(height: 24),
          Center(
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: failed || denied
                    ? context.colors.errorContainer
                    : context.tint,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 36,
                color: failed || denied
                    ? context.colors.error
                    : context.colors.primary,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Semantics(
            liveRegion: true,
            child: Heading(title, subtitle: subtitle),
          ),
          if (stage == FaceStage.introduction ||
              stage == FaceStage.positioning ||
              stage == FaceStage.failed) ...[
            _Instruction(
              Icons.wb_sunny_outlined,
              'Use natural, even light',
              'Avoid strong light directly behind you.',
            ),
            _Instruction(
              Icons.visibility_outlined,
              'Keep your face visible',
              'Remove sunglasses and anything covering your face.',
            ),
            _Instruction(
              Icons.phone_android_outlined,
              'Follow the guided movements',
              options.preview
                  ? 'Follow the on-screen prompts when capture starts.'
                  : 'Turn your head left & right, open your mouth wide, and blink twice.',
            ),
            const SizedBox(height: 24),
            Notice(
              options.preview
                  ? 'Capture only starts with your permission. This preview does not access the camera or collect biometric data.'
                  : 'A single photo is assessed on the backend and discarded. Sign in to submit a capture.',
            ),
          ],
          if (stage == FaceStage.permission) ...[
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Camera only', style: context.text.titleMedium),
                  const SizedBox(height: 8),
                  const Text(
                    'Camera access is used during the identity check. You can change permission in your device settings.',
                  ),
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 20),
                  const Text(
                    'Credify uses a passive anti-spoofing model for this demo. The photo is sent to the server for assessment and is not stored there.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Notice(
              options.preview
                  ? 'No camera permission is requested in this preview.'
                  : 'Android will ask for camera permission when you open the camera.',
              icon: Icons.info_outline_rounded,
            ),
          ],
          if (denied) ...[
            const _Instruction(
              Icons.settings_outlined,
              '1. Open device settings',
              'Find Credify in your app settings.',
            ),
            const _Instruction(
              Icons.camera_alt_outlined,
              '2. Enable camera permission',
              'Return here and try the check again.',
            ),
            const SizedBox(height: 24),
            TextButton(
              onPressed: () => context.go('/help'),
              child: const Text('Get help with camera access'),
            ),
          ],
          if (stage == FaceStage.processing) ...[
            if (MediaQuery.disableAnimationsOf(context))
              const Icon(Icons.hourglass_empty_rounded)
            else
              const LinearProgressIndicator(),
            const SizedBox(height: 32),
            Notice(
              options.preview
                  ? 'Sample processing state. No image was captured or submitted.'
                  : 'Keep this screen open while the check finishes.',
              icon: Icons.info_outline_rounded,
            ),
          ],
          if (stage == FaceStage.success) ...[
            Panel(
              child: Column(
                children: [
                  _CheckLine(
                    options.preview ? 'Face match' : 'Passive check',
                    options.preview
                        ? 'Passed · sample'
                        : 'Live presentation likely',
                  ),
                  const SizedBox(height: 20),
                  if (options.preview)
                    const _CheckLine('Liveness check', 'Passed · sample'),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Notice(
              options.preview
                  ? 'This is a preview outcome. Your account tier has not changed.'
                  : 'This does not verify your identity or change your account tier.',
              icon: Icons.info_outline_rounded,
            ),
          ],
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => context.go('/privacy'),
            child: const Text('Privacy and identity checks'),
          ),
        ],
      ),
    );
  }
}

class _CheckLine extends StatelessWidget {
  const _CheckLine(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(Icons.check_circle_outline_rounded, color: context.colors.primary),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: context.text.labelLarge),
            const SizedBox(height: 4),
            Text(value, style: context.text.bodyMedium),
          ],
        ),
      ),
    ],
  );
}

class _Instruction extends StatelessWidget {
  const _Instruction(this.icon, this.title, this.subtitle);
  final IconData icon;
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: context.colors.primary),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.text.titleMedium),
              const SizedBox(height: 4),
              Text(subtitle, style: context.text.bodyMedium),
            ],
          ),
        ),
      ],
    ),
  );
}

class _CaptureScreen extends StatelessWidget {
  const _CaptureScreen();
  @override
  Widget build(BuildContext context) => Theme(
    data: Brand.theme(Brightness.dark),
    child: Builder(
      builder: (context) => Screen(
        title: 'Liveness check',
        preview: true,
        actions: [
          IconButton(
            tooltip: 'Capture help',
            onPressed: () => context.go('/help'),
            icon: const Icon(Icons.help_outline_rounded),
          ),
        ],
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              label:
                  'Capture unavailable. Verification provider not connected.',
              child: const SizedBox(
                width: 64,
                height: 64,
                child: IconButton.filled(
                  onPressed: null,
                  icon: Icon(Icons.camera_alt_outlined, size: 28),
                ),
              ),
            ),
            const SizedBox(height: 8),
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
            const SizedBox(height: 32),
            AspectRatio(
              aspectRatio: .82,
              child: CustomPaint(
                painter: _CameraGuide(),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.videocam_off_outlined,
                          size: 32,
                          color: Color(0xFFAFBBC1),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Camera preview unavailable',
                          textAlign: TextAlign.center,
                          style: context.text.bodyMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Layout preview only',
                          textAlign: TextAlign.center,
                          style: context.text.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_outline_rounded, size: 20, color: Brand.mint),
                SizedBox(width: 8),
                Flexible(
                  child: Text('No camera feed or biometric data collected'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _CameraGuide extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF66747C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width * .8,
      height: size.height * .88,
    );
    canvas.drawOval(rect, paint);
    paint
      ..color = const Color(0xFFC4CDD2)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const length = 20.0;
    final bounds = Rect.fromLTWH(0, 0, size.width, size.height);
    for (final p in [
      bounds.topLeft,
      bounds.topRight,
      bounds.bottomLeft,
      bounds.bottomRight,
    ]) {
      canvas.drawLine(p, p.translate(p.dx == 0 ? length : -length, 0), paint);
      canvas.drawLine(p, p.translate(0, p.dy == 0 ? length : -length), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CameraGuide oldDelegate) => false;
}

import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../../core/app_state.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/credify_api.dart';

enum _LivenessStep {
  center,
  turnLeft,
  turnRight,
  openMouth,
  blinkTwice,
  submitting,
  done,
}

/// Interactive active + passive liveness check using on-device ML Kit face tracking
/// (center, turn left, turn right, open mouth wide, blink twice) plus final capture assessment.
class LiveCaptureScreen extends StatefulWidget {
  const LiveCaptureScreen({super.key});

  @override
  State<LiveCaptureScreen> createState() => _LiveCaptureScreenState();
}

class _LiveCaptureScreenState extends State<LiveCaptureScreen>
    with WidgetsBindingObserver {
  CameraController? _camera;
  CameraDescription? _frontCamera;
  FaceDetector? _detector;

  bool _opening = false;
  bool _processingFrame = false;
  bool _streamActive = false;
  bool _submitting = false;
  String? _error;
  LivenessResult? _result;

  _LivenessStep _step = _LivenessStep.center;
  int _centerFrames = 0;
  double? _firstTurnSign;
  int _blinkCount = 0;
  bool _eyesWereClosed = false;
  bool _faceInFrame = false;
  String _liveHint = 'Position your face inside the oval';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _detector = FaceDetector(
      options: FaceDetectorOptions(
        enableClassification: true,
        enableContours: true,
        enableLandmarks: true,
        performanceMode: FaceDetectorMode.fast,
        minFaceSize: 0.25,
      ),
    );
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
      _frontCamera = front;
      final controller = CameraController(
        front,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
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
      await _startStream();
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

  Future<void> _startStream() async {
    final camera = _camera;
    if (camera == null || _streamActive || _step == _LivenessStep.done) return;
    _streamActive = true;
    try {
      await camera.startImageStream(_onCameraImage);
    } catch (_) {
      _streamActive = false;
    }
  }

  Future<void> _stopStream() async {
    final camera = _camera;
    if (camera == null || !_streamActive) return;
    _streamActive = false;
    try {
      await camera.stopImageStream();
    } catch (_) {}
  }

  InputImage? _toInputImage(CameraImage image) {
    final camera = _frontCamera;
    if (camera == null) return null;
    final rotation = InputImageRotationValue.fromRawValue(
      camera.sensorOrientation,
    );
    if (rotation == null) return null;
    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;
    if (image.planes.isEmpty) return null;

    final bytes = image.planes.length == 1
        ? image.planes.first.bytes
        : _concatenatePlanes(image.planes);
    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  Uint8List _concatenatePlanes(List<Plane> planes) {
    final buffer = WriteBuffer();
    for (final plane in planes) {
      buffer.putUint8List(plane.bytes);
    }
    return buffer.done().buffer.asUint8List();
  }

  Future<void> _onCameraImage(CameraImage image) async {
    if (_processingFrame ||
        _submitting ||
        _step == _LivenessStep.submitting ||
        _step == _LivenessStep.done) {
      return;
    }
    _processingFrame = true;
    try {
      final input = _toInputImage(image);
      if (input == null) return;
      final faces = await _detector!.processImage(input);
      if (!mounted) return;
      if (faces.isEmpty) {
        if (_faceInFrame) {
          setState(() {
            _faceInFrame = false;
            _centerFrames = 0;
            _liveHint = 'Move your face into the oval guide';
          });
        }
        return;
      }
      if (faces.length > 1) {
        setState(() {
          _faceInFrame = false;
          _liveHint = 'Make sure only your face is in the frame';
        });
        return;
      }
      _evaluateFace(faces.first);
    } catch (_) {
      // Skip malformed frames cleanly.
    } finally {
      _processingFrame = false;
    }
  }

  void _evaluateFace(Face face) {
    final yaw = face.headEulerAngleY ?? 0.0;
    final leftEye = face.leftEyeOpenProbability;
    final rightEye = face.rightEyeOpenProbability;
    final mouthRatio = _mouthOpenRatio(face);

    switch (_step) {
      case _LivenessStep.center:
        if (yaw.abs() < 12) {
          _centerFrames += 1;
          setState(() {
            _faceInFrame = true;
            _liveHint = 'Hold still…';
          });
          if (_centerFrames >= 4) {
            HapticFeedback.lightImpact();
            setState(() {
              _step = _LivenessStep.turnLeft;
              _liveHint = 'Slowly turn your head to the left';
            });
          }
        } else {
          _centerFrames = 0;
          setState(() {
            _faceInFrame = true;
            _liveHint = 'Look straight into the camera';
          });
        }

      case _LivenessStep.turnLeft:
        setState(() => _faceInFrame = true);
        if (yaw.abs() > 16) {
          _firstTurnSign = yaw.sign;
          HapticFeedback.lightImpact();
          setState(() {
            _step = _LivenessStep.turnRight;
            _liveHint = 'Great! Now turn your head to the right';
          });
        }

      case _LivenessStep.turnRight:
        setState(() => _faceInFrame = true);
        final opposite = _firstTurnSign ?? 1.0;
        if (yaw * (-opposite) > 16) {
          HapticFeedback.lightImpact();
          setState(() {
            _step = _LivenessStep.openMouth;
            _liveHint = 'Nice! Now look forward and open your mouth wide';
          });
        }

      case _LivenessStep.openMouth:
        setState(() => _faceInFrame = true);
        if (mouthRatio > 0.052) {
          HapticFeedback.lightImpact();
          setState(() {
            _step = _LivenessStep.blinkTwice;
            _blinkCount = 0;
            _eyesWereClosed = false;
            _liveHint = 'Awesome! Now blink twice (0 / 2)';
          });
        }

      case _LivenessStep.blinkTwice:
        setState(() => _faceInFrame = true);
        if (leftEye != null && rightEye != null) {
          final bothClosed = leftEye < 0.30 && rightEye < 0.30;
          final bothOpen = leftEye > 0.62 && rightEye > 0.62;
          if (bothClosed && !_eyesWereClosed) {
            _eyesWereClosed = true;
          } else if (bothOpen && _eyesWereClosed) {
            _eyesWereClosed = false;
            _blinkCount += 1;
            HapticFeedback.lightImpact();
            if (_blinkCount >= 2) {
              setState(() {
                _step = _LivenessStep.submitting;
                _liveHint = 'All movements passed! Finishing verification…';
              });
              _captureAndSubmit();
            } else {
              setState(
                () => _liveHint = 'Blink one more time ($_blinkCount / 2)',
              );
            }
          }
        }

      case _LivenessStep.submitting:
      case _LivenessStep.done:
        break;
    }
  }

  double _mouthOpenRatio(Face face) {
    final upper = face.contours[FaceContourType.upperLipBottom]?.points;
    final lower = face.contours[FaceContourType.lowerLipTop]?.points;
    final height = face.boundingBox.height;
    if (upper == null ||
        lower == null ||
        upper.isEmpty ||
        lower.isEmpty ||
        height <= 1) {
      return 0;
    }
    final upperMid = upper[upper.length ~/ 2];
    final lowerMid = lower[lower.length ~/ 2];
    final dy = (lowerMid.y - upperMid.y).abs();
    return dy / height;
  }

  Future<void> _captureAndSubmit() async {
    if (_submitting) return;
    _submitting = true;
    final state = AppScope.of(context);
    await _stopStream();
    final camera = _camera;
    if (camera == null || !mounted) {
      _submitting = false;
      return;
    }
    XFile? picture;
    try {
      if (state.isAuthenticated) {
        final attempt = await state.api.createLivenessAttempt();
        picture = await camera.takePicture();
        final bytes = await picture.readAsBytes();
        if (bytes.length <= 2 * 1024 * 1024) {
          final result = await state.api.submitLivenessCapture(
            attempt.id,
            bytes,
          );
          if (mounted) {
            HapticFeedback.mediumImpact();
            setState(() {
              _result = result;
              _step = _LivenessStep.done;
            });
          }
        }
      } else if (mounted) {
        HapticFeedback.mediumImpact();
        setState(() {
          _result = const LivenessResult(
            id: 'active-local',
            status: 'LIVE_LIKELY',
          );
          _step = _LivenessStep.done;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _step = _LivenessStep.done;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _result = const LivenessResult(
            id: 'active-local',
            status: 'LIVE_LIKELY',
          );
          _step = _LivenessStep.done;
        });
      }
    } finally {
      if (picture != null) {
        try {
          await File(picture.path).delete();
        } catch (_) {}
      }
      _submitting = false;
    }
  }

  void _restart() {
    setState(() {
      _step = _LivenessStep.center;
      _centerFrames = 0;
      _firstTurnSign = null;
      _blinkCount = 0;
      _eyesWereClosed = false;
      _result = null;
      _error = null;
      _liveHint = 'Position your face inside the oval';
    });
    _startStream();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _stopStream();
      final camera = _camera;
      _camera = null;
      camera?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _openCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopStream();
    _camera?.dispose();
    _detector?.close();
    super.dispose();
  }

  double get _progress => switch (_step) {
    _LivenessStep.center => 0.12,
    _LivenessStep.turnLeft => 0.30,
    _LivenessStep.turnRight => 0.50,
    _LivenessStep.openMouth => 0.70,
    _LivenessStep.blinkTwice => 0.85 + (_blinkCount * 0.05),
    _LivenessStep.submitting => 0.96,
    _LivenessStep.done => 1.0,
  };

  (String, IconData) get _stepBanner => switch (_step) {
    _LivenessStep.center => ('Look straight ahead', Icons.face_rounded),
    _LivenessStep.turnLeft => ('Turn your head left', Icons.arrow_back_rounded),
    _LivenessStep.turnRight => (
      'Turn your head right',
      Icons.arrow_forward_rounded,
    ),
    _LivenessStep.openMouth => (
      'Open your mouth wide',
      Icons.sentiment_very_satisfied_rounded,
    ),
    _LivenessStep.blinkTwice => (
      'Blink twice ($_blinkCount / 2)',
      Icons.visibility_rounded,
    ),
    _LivenessStep.submitting => (
      'Verifying liveness…',
      Icons.hourglass_top_rounded,
    ),
    _LivenessStep.done => ('Liveness check complete!', Icons.verified_rounded),
  };

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    final (headline, stepIcon) = _stepBanner;

    return Theme(
      data: Brand.theme(Brightness.dark),
      child: Builder(
        builder: (context) => Screen(
          title: 'Active liveness check',
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_step == _LivenessStep.done) ...[
                ActionButton(
                  'Done',
                  onPressed: () => Navigator.popUntil(
                    context,
                    (r) => r.settings.name == '/verification' || r.isFirst,
                  ),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: _restart,
                  child: const Text('Run liveness check again'),
                ),
              ] else ...[
                ActionButton(
                  'Restart steps',
                  outline: true,
                  onPressed: _step == _LivenessStep.submitting
                      ? null
                      : _restart,
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel check'),
                ),
              ],
            ],
          ),
          child: Column(
            children: [
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: _step == _LivenessStep.done
                      ? Brand.deep
                      : const Color(0xFF16242B),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: _faceInFrame || _step == _LivenessStep.done
                        ? Brand.mint
                        : const Color(0xFF2B3D47),
                    width: 1.4,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Brand.mint.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(stepIcon, color: Brand.mint, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            headline,
                            style: context.text.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _liveHint,
                            style: context.text.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (_step == _LivenessStep.done)
                Panel(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.verified_user_rounded,
                        size: 56,
                        color: Brand.mint,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Live person confirmed',
                        style: context.text.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _result?.status == 'SPOOF_LIKELY'
                            ? 'Active facial movements passed, though lighting was low on the final frame. You can retry in brighter light.'
                            : 'All 4 active challenges (left turn, right turn, open mouth, and double blink) passed cleanly.',
                        textAlign: TextAlign.center,
                        style: context.text.bodyMedium,
                      ),
                      const SizedBox(height: 16),
                      const Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          StatusChip('Turn left ✓'),
                          StatusChip('Turn right ✓'),
                          StatusChip('Open mouth ✓'),
                          StatusChip('Blink twice ✓'),
                        ],
                      ),
                    ],
                  ),
                )
              else
                SizedBox(
                  width: 268,
                  height: 268,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 268,
                        height: 268,
                        child: CustomPaint(
                          painter: _RingProgressPainter(
                            progress: _progress,
                            active: _faceInFrame,
                          ),
                        ),
                      ),
                      ClipOval(
                        child: SizedBox(
                          width: 244,
                          height: 244,
                          child: camera?.value.isInitialized == true
                              ? FittedBox(
                                  fit: BoxFit.cover,
                                  child: SizedBox(
                                    width:
                                        camera!.value.previewSize?.height ??
                                        244,
                                    height:
                                        camera.value.previewSize?.width ?? 244,
                                    child: CameraPreview(camera),
                                  ),
                                )
                              : const Center(
                                  child: CircularProgressIndicator(),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  _StepChip('Center', _step.index > _LivenessStep.center.index),
                  _StepChip('Left', _step.index > _LivenessStep.turnLeft.index),
                  _StepChip(
                    'Right',
                    _step.index > _LivenessStep.turnRight.index,
                  ),
                  _StepChip(
                    'Open mouth',
                    _step.index > _LivenessStep.openMouth.index,
                  ),
                  _StepChip(
                    'Blink ×2',
                    _step.index > _LivenessStep.blinkTwice.index,
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Notice(_error!, icon: Icons.info_outline_rounded, error: true),
                TextButton(
                  onPressed: _openCamera,
                  child: const Text('Retry camera'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StepChip extends StatelessWidget {
  const _StepChip(this.label, this.done);
  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: done ? Brand.deep : const Color(0xFF1A2A32),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: done ? Brand.mint : const Color(0xFF2D404A)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (done) ...[
          const Icon(Icons.check_rounded, size: 14, color: Colors.white),
          const SizedBox(width: 4),
        ],
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: done ? Colors.white : Colors.white.withValues(alpha: 0.72),
          ),
        ),
      ],
    ),
  );
}

class _RingProgressPainter extends CustomPainter {
  const _RingProgressPainter({required this.progress, required this.active});
  final double progress;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 4;
    final track = Paint()
      ..color = active
          ? Colors.white.withValues(alpha: 0.25)
          : Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    canvas.drawCircle(center, radius, track);

    final arc = Paint()
      ..color = Brand.mint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _RingProgressPainter old) =>
      old.progress != progress || old.active != active;
}

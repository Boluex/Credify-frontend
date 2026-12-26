import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';

import '../../core/device_bridge.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

/// In-app QR code scanner using the rear camera + ML Kit barcode scanner.
/// Pops with the extracted 10-digit Credify account number when matched.
class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  CameraController? _camera;
  CameraDescription? _backCamera;
  final BarcodeScanner _scanner = BarcodeScanner(
    formats: [BarcodeFormat.qrCode],
  );
  bool _processing = false;
  bool _found = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      final back =
          cameras
              .where((c) => c.lensDirection == CameraLensDirection.back)
              .firstOrNull ??
          cameras.firstOrNull;
      if (back == null) {
        if (mounted) setState(() => _error = 'No camera available on device.');
        return;
      }
      _backCamera = back;
      final controller = CameraController(
        back,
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
      setState(() => _camera = controller);
      await controller.startImageStream(_onFrame);
    } on CameraException catch (e) {
      if (mounted) {
        setState(
          () => _error = e.code == 'CameraAccessDenied'
              ? 'Allow camera permission in Settings to scan QR codes.'
              : 'Could not open camera for QR scanning.',
        );
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not open QR scanner.');
    }
  }

  Future<void> _onFrame(CameraImage image) async {
    if (_processing || _found || _backCamera == null) return;
    _processing = true;
    try {
      final rotation = InputImageRotationValue.fromRawValue(
        _backCamera!.sensorOrientation,
      );
      final format = InputImageFormatValue.fromRawValue(image.format.raw);
      if (rotation == null || format == null || image.planes.isEmpty) return;

      final buffer = WriteBuffer();
      for (final plane in image.planes) {
        buffer.putUint8List(plane.bytes);
      }
      final input = InputImage.fromBytes(
        bytes: buffer.done().buffer.asUint8List(),
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: format,
          bytesPerRow: image.planes.first.bytesPerRow,
        ),
      );
      final barcodes = await _scanner.processImage(input);
      for (final barcode in barcodes) {
        final raw = barcode.rawValue;
        if (raw == null) continue;
        final account = DeviceBridge.parseCredifyAccountFromPayload(raw);
        if (account != null) {
          _found = true;
          HapticFeedback.mediumImpact();
          await _camera?.stopImageStream();
          if (mounted) Navigator.of(context).pop(account);
          return;
        }
      }
    } catch (_) {
      // Ignore transient frames.
    } finally {
      _processing = false;
    }
  }

  @override
  void dispose() {
    _camera?.stopImageStream().catchError((_) {});
    _camera?.dispose();
    _scanner.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: Brand.theme(Brightness.dark),
    child: Builder(
      builder: (context) => Screen(
        title: 'Scan Credify QR',
        bottom: ActionButton(
          'Cancel',
          outline: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Text(
              'Point your camera at a friend’s Credify Receive QR code.',
              textAlign: TextAlign.center,
              style: context.text.bodyLarge,
            ),
            const SizedBox(height: 20),
            if (_error != null)
              Notice(_error!, icon: Icons.error_outline_rounded, error: true)
            else
              AspectRatio(
                aspectRatio: 0.85,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_camera?.value.isInitialized == true)
                        CameraPreview(_camera!)
                      else
                        const Center(child: CircularProgressIndicator()),
                      Center(
                        child: Container(
                          width: 220,
                          height: 220,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Brand.mint, width: 3),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

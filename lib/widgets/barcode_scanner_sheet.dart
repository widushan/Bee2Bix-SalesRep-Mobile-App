import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../core/theme/bee2bix_theme.dart';

/// Opens a full-screen camera scanner modal for Delivery QR Codes or Product Barcodes.
Future<String?> openCameraScanner(
  BuildContext context, {
  String title = 'Scan Delivery QR Code',
  String hint = 'Align the Shop Owner Delivery QR code inside the honey frame',
  bool squareReticle = true,
}) {
  return Navigator.of(context).push<String>(
    MaterialPageRoute<String>(
      fullscreenDialog: true,
      builder: (_) => _CameraScannerScreen(
        title: title,
        hint: hint,
        squareReticle: squareReticle,
      ),
    ),
  );
}

class _CameraScannerScreen extends StatefulWidget {
  const _CameraScannerScreen({
    required this.title,
    required this.hint,
    required this.squareReticle,
  });

  final String title;
  final String hint;
  final bool squareReticle;

  @override
  State<_CameraScannerScreen> createState() => _CameraScannerScreenState();
}

class _CameraScannerScreenState extends State<_CameraScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _handled = false;
  bool _torchOn = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw != null && raw.isNotEmpty) {
        _handled = true;
        Navigator.of(context).pop(raw);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: BeeColors.navyDark,
        foregroundColor: Colors.white,
        title: Text(
          widget.title,
          style: BeeTypography.heading(size: 16, color: Colors.white),
        ),
        actions: [
          IconButton(
            tooltip: 'Toggle Flashlight',
            onPressed: () {
              _controller.toggleTorch();
              setState(() => _torchOn = !_torchOn);
            },
            icon: Icon(
              _torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
              color: _torchOn ? BeeColors.honey : Colors.white,
            ),
          ),
          IconButton(
            tooltip: 'Switch Camera',
            onPressed: () => _controller.switchCamera(),
            icon: const Icon(Icons.cameraswitch_rounded, color: Colors.white),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.videocam_off_rounded, size: 46, color: BeeColors.honey),
                    const SizedBox(height: 12),
                    Text(
                      'Camera unavailable',
                      style: BeeTypography.heading(size: 17, color: Colors.white),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Please allow camera permission to scan QR/barcodes, or enter the 6-digit OTP manually.',
                      textAlign: TextAlign.center,
                      style: BeeTypography.body(size: 12.5, color: BeeColors.lightGrey),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: BeeColors.honey,
                        foregroundColor: BeeColors.navyDark,
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Go Back'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Center(
            child: Container(
              width: widget.squareReticle ? 240 : 270,
              height: widget.squareReticle ? 240 : 150,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: BeeColors.honey, width: 3),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 36,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: BeeColors.navyDark.withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: BeeColors.honey.withValues(alpha: 0.5)),
              ),
              child: Text(
                widget.hint,
                textAlign: TextAlign.center,
                style: BeeTypography.body(size: 12.5, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

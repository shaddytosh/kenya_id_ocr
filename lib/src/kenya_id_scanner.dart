import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'kenya_id_reader.dart';
import 'kenya_id_result.dart';

/// A full-screen camera widget that scans a Kenyan National ID front side.
///
/// ```dart
/// final result = await Navigator.push(
///   context,
///   MaterialPageRoute(builder: (_) => KenyaIdScanner(
///     onResult: (r) => Navigator.pop(context, r),
///   )),
/// );
/// ```
class KenyaIdScanner extends StatefulWidget {
  /// Called when a valid scan result is ready.
  final void Function(KenyaIdResult result) onResult;

  /// Minimum confidence (0–1) before auto-accepting. Default 0.6.
  final double minConfidence;

  /// Custom overlay color. Defaults to semi-transparent black.
  final Color overlayColor;

  const KenyaIdScanner({
    super.key,
    required this.onResult,
    this.minConfidence = 0.6,
    this.overlayColor = const Color(0xAA000000),
  });

  @override
  State<KenyaIdScanner> createState() => _KenyaIdScannerState();
}

class _KenyaIdScannerState extends State<KenyaIdScanner> {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isProcessing = false;
  String? _statusMessage;
  final _reader = KenyaIdReader();

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    _cameras = await availableCameras();
    if (_cameras == null || _cameras!.isEmpty) {
      setState(() => _statusMessage = 'No camera found');
      return;
    }
    final back = _cameras!.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => _cameras!.first,
    );
    _controller = CameraController(
      back,
      ResolutionPreset.high,
      enableAudio: false,
    );
    await _controller!.initialize();
    if (mounted) setState(() {});
  }

  Future<void> _capture() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
      _statusMessage = 'Scanning…';
    });

    try {
      final xFile = await _controller!.takePicture();
      final result = await _reader.readFromFile(File(xFile.path));

      if (result.confidence >= widget.minConfidence) {
        widget.onResult(result);
      } else {
        setState(() {
          _statusMessage =
          'Could not read ID clearly (${(result.confidence * 100).toStringAsFixed(0)}%). Try again.';
          _isProcessing = false;
        });
      }
    } catch (e) {
      setState(() {
        _statusMessage = 'Error: $e';
        _isProcessing = false;
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _reader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isReady = _controller != null && _controller!.value.isInitialized;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Camera preview
          if (isReady) CameraPreview(_controller!),

          // ID card overlay guide
          _IdOverlay(overlayColor: widget.overlayColor),

          // Status + controls
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _BottomPanel(
              statusMessage: _statusMessage,
              isProcessing: _isProcessing,
              onCapture: _capture,
              onClose: () => Navigator.of(context).maybePop(),
            ),
          ),

          // Top close button
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 12,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 28),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Overlay ──────────────────────────────────────────────────────────────────

class _IdOverlay extends StatelessWidget {
  final Color overlayColor;
  const _IdOverlay({required this.overlayColor});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    // Kenyan ID aspect ratio ≈ 85.6mm × 54mm (standard CR80)
    const aspect = 85.6 / 54.0;
    final cardW = size.width * 0.88;
    final cardH = cardW / aspect;
    final top = (size.height - cardH) / 2.5;

    return CustomPaint(
      painter: _OverlayPainter(
        overlayColor: overlayColor,
        cardRect: Rect.fromLTWH(
          (size.width - cardW) / 2,
          top,
          cardW,
          cardH,
        ),
      ),
      child: Align(
        alignment: const Alignment(0, -0.25),
        child: SizedBox(
          width: cardW,
          height: cardH,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                color: Colors.black54,
                child: const Text(
                  'Align your Kenyan ID within the frame',
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OverlayPainter extends CustomPainter {
  final Color overlayColor;
  final Rect cardRect;

  _OverlayPainter({required this.overlayColor, required this.cardRect});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = overlayColor;
    // Darken everything outside the card rect
    final full = Rect.fromLTWH(0, 0, size.width, size.height);
    final path = Path()
      ..addRect(full)
      ..addRRect(RRect.fromRectAndRadius(cardRect, const Radius.circular(8)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, paint);

    // Draw corner brackets
    final bracketPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    const len = 20.0;
    final r = cardRect;

    // Top-left
    canvas.drawLine(r.topLeft, r.topLeft.translate(len, 0), bracketPaint);
    canvas.drawLine(r.topLeft, r.topLeft.translate(0, len), bracketPaint);
    // Top-right
    canvas.drawLine(r.topRight, r.topRight.translate(-len, 0), bracketPaint);
    canvas.drawLine(r.topRight, r.topRight.translate(0, len), bracketPaint);
    // Bottom-left
    canvas.drawLine(r.bottomLeft, r.bottomLeft.translate(len, 0), bracketPaint);
    canvas.drawLine(r.bottomLeft, r.bottomLeft.translate(0, -len), bracketPaint);
    // Bottom-right
    canvas.drawLine(r.bottomRight, r.bottomRight.translate(-len, 0), bracketPaint);
    canvas.drawLine(r.bottomRight, r.bottomRight.translate(0, -len), bracketPaint);
  }

  @override
  bool shouldRepaint(_OverlayPainter old) => false;
}

// ── Bottom panel ─────────────────────────────────────────────────────────────

class _BottomPanel extends StatelessWidget {
  final String? statusMessage;
  final bool isProcessing;
  final VoidCallback onCapture;
  final VoidCallback onClose;

  const _BottomPanel({
    required this.statusMessage,
    required this.isProcessing,
    required this.onCapture,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
      color: Colors.black87,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (statusMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                statusMessage!,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isProcessing)
                const CircularProgressIndicator(color: Colors.white)
              else
                GestureDetector(
                  onTap: onCapture,
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                      color: Colors.white24,
                    ),
                    child: const Icon(Icons.camera_alt,
                        color: Colors.white, size: 32),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
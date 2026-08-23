import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import '../services/api_service.dart';
import 'verdict_screen.dart';

/// Scans a product barcode using the device camera + ML Kit, then sends it
/// to the backend for a risk verdict. Falls back to manual entry if the
/// camera isn't available or the user prefers to type the code.
class BarcodeScanScreen extends StatefulWidget {
  const BarcodeScanScreen({super.key});

  @override
  State<BarcodeScanScreen> createState() => _BarcodeScanScreenState();
}

class _BarcodeScanScreenState extends State<BarcodeScanScreen> {
  CameraController? _controller;
  final BarcodeScanner _barcodeScanner = BarcodeScanner();
  bool _isBusy = false;
  bool _cameraReady = false;
  String? _cameraError;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() => _cameraError = 'No camera found on this device.');
        return;
      }
      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      _controller = CameraController(
        backCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await _controller!.initialize();
      if (!mounted) return;
      setState(() => _cameraReady = true);
      _startImageStream();
    } catch (e) {
      setState(() => _cameraError = 'Could not start camera: $e');
    }
  }

  void _startImageStream() {
    _controller?.startImageStream((CameraImage image) async {
      if (_isBusy) return;
      _isBusy = true;

      // NOTE (implementation placeholder):
      // Converting a CameraImage -> ML Kit InputImage is plane-format and
      // plugin-version specific (YUV420 on Android, BGRA8888 on iOS). The
      // exact conversion snippet depends on which `camera` and
      // `google_mlkit_barcode_scanning` versions resolve when you run
      // `flutter pub get` locally, so wire it up against your installed
      // versions using ML Kit's official camera-image example, then call:
      //
      //   final barcodes = await _barcodeScanner.processImage(inputImage);
      //   if (barcodes.isNotEmpty) _onBarcodeDetected(barcodes.first.rawValue);
      //
      // Until that's wired up, use the manual entry button below — the
      // rest of the scan flow (API call + verdict screen) works end to end.
      _isBusy = false;
    });
  }

  Future<void> _onBarcodeDetected(String? code) async {
    if (code == null || code.isEmpty) return;
    await _controller?.stopImageStream();
    _submitBarcode(code);
  }

  Future<void> _submitBarcode(String barcode) async {
    setState(() => _isBusy = true);
    try {
      final response = await ApiService().scanBarcode(barcode);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => VerdictScreen(scan: response, barcode: barcode),
        ),
      );
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Could not reach the server. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _showManualEntryDialog() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Enter barcode'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'e.g. 8901030895555'),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Check'),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      _submitBarcode(result);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _barcodeScanner.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Barcode')),
      body: Stack(
        children: [
          if (_cameraReady && _controller != null)
            Positioned.fill(child: CameraPreview(_controller!))
          else if (_cameraError != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _cameraError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            )
          else
            const Center(child: CircularProgressIndicator()),
          if (_cameraReady)
            Center(
              child: Container(
                width: 260,
                height: 140,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 2),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          Positioned(
            bottom: 32,
            left: 24,
            right: 24,
            child: ElevatedButton.icon(
              onPressed: _isBusy ? null : _showManualEntryDialog,
              icon: const Icon(Icons.keyboard),
              label: Text(_isBusy ? 'Checking...' : 'Enter barcode manually'),
            ),
          ),
        ],
      ),
      backgroundColor: Colors.black,
    );
  }
}

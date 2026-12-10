import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';

class CameraService {
  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  int _selectedCameraIndex = 0;
  bool _isInitialized = false;

  List<CameraDescription> get cameras => _cameras;
  CameraController? get controller => _controller;
  bool get isInitialized =>
      _isInitialized && _controller != null && _controller!.value.isInitialized;
  CameraLensDirection get currentLensDirection =>
      _cameras.isNotEmpty ? _cameras[_selectedCameraIndex].lensDirection : CameraLensDirection.front;

  Future<bool> initialize() async {
    try {
      bool granted;
      try {
        final status = await Permission.camera.request();
        if (status.isPermanentlyDenied || status.isRestricted) {
          return false;
        }
        granted = status.isGranted;
      } catch (_) {
        // permission_handler may be unneeded or unsupported on desktop/web platforms
        granted = true;
      }
      if (!granted) {
        return false;
      }

      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        return false;
      }

      // Default to front camera if available for signing selfie mirror
      final frontIdx = _cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.front);
      _selectedCameraIndex = frontIdx != -1 ? frontIdx : 0;

      await _initController(_cameras[_selectedCameraIndex]);
      return _isInitialized;
    } catch (e) {
      _isInitialized = false;
      return false;
    }
  }

  Future<void> _initController(CameraDescription camera) async {
    final prev = _controller;
    _controller = CameraController(
      camera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    if (prev != null) {
      await prev.dispose();
    }

    try {
      await _controller!.initialize();
      _isInitialized = _controller!.value.isInitialized;
    } catch (e) {
      _isInitialized = false;
    }
  }

  Future<void> switchCamera() async {
    if (_cameras.length < 2) return;
    _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
    await _initController(_cameras[_selectedCameraIndex]);
  }

  Future<void> dispose() async {
    _isInitialized = false;
    await _controller?.dispose();
    _controller = null;
  }
}


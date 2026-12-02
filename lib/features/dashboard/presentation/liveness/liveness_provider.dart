import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:hr_mobile/core/network/api_error.dart';
import 'package:hr_mobile/features/dashboard/repository/dashboard_repository.dart';
import 'package:hr_mobile/features/dashboard/presentation/dashboard_provider.dart';

/// Liveness detection phases mirroring the web front-end flow
enum LivenessPhase {
  initializing,
  detectingFace,
  checkingHeadRight,
  checkingHeadCenter,
  checkingStability,
  capturing,
  uploading,
  complete,
  error,
}

class LivenessState {
  final bool isInitializing;
  final bool isProcessing;
  final String? message;
  final bool success;
  final LivenessPhase phase;
  final bool isFaceDetected;
  final bool headTurnedRight;
  final bool headReturnedCenter;
  final bool isStable;

  LivenessState({
    this.isInitializing = true,
    this.isProcessing = false,
    this.message,
    this.success = false,
    this.phase = LivenessPhase.initializing,
    this.isFaceDetected = false,
    this.headTurnedRight = false,
    this.headReturnedCenter = false,
    this.isStable = false,
  });

  LivenessState copyWith({
    bool? isInitializing,
    bool? isProcessing,
    String? message,
    bool? success,
    LivenessPhase? phase,
    bool? isFaceDetected,
    bool? headTurnedRight,
    bool? headReturnedCenter,
    bool? isStable,
  }) {
    return LivenessState(
      isInitializing: isInitializing ?? this.isInitializing,
      isProcessing: isProcessing ?? this.isProcessing,
      message: message,
      success: success ?? this.success,
      phase: phase ?? this.phase,
      isFaceDetected: isFaceDetected ?? this.isFaceDetected,
      headTurnedRight: headTurnedRight ?? this.headTurnedRight,
      headReturnedCenter: headReturnedCenter ?? this.headReturnedCenter,
      isStable: isStable ?? this.isStable,
    );
  }
}

class LivenessNotifier extends StateNotifier<LivenessState> {
  final DashboardRepository _repository;
  final Ref _ref;
  CameraController? _cameraController;
  bool _initializationPending = false;
  bool _isDetecting = false;
  bool _autoCaptureTriggered = false;
  bool get cameraPermissionDenied =>
      state.phase == LivenessPhase.error &&
      state.message == 'Kamera ruxsati berilmadi';

  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableLandmarks: true,
      enableClassification: true,
      performanceMode: FaceDetectorMode.fast,
    ),
  );

  DateTime? _stabilityStart;
  double? _lastNoseOffsetX;
  double? _lastNoseOffsetY;

  // Kadr hisoblagichlari: bitta yo'qolgan kadr progressni o'chirmasligi uchun.
  int _goodFrames = 0;
  int _missFrames = 0;

  static const _stabilityDurationMs = 500;
  static const _stabilityTolerance = 0.03;
  static const _headTurnThreshold = 0.15; // nose offset ratio threshold
  static const _headTurnDegrees = 15.0;
  static const _minFaceRatio = 0.18; // yuz kalta tomoni / kadr kalta tomoni
  static const _framesToConfirmFace = 4; // 1-qadam uchun ketma-ket yaxshi kadrlar
  static const _softMissLimit = 6; // ~0.5 s: ogohlantirish
  static const _hardMissLimit = 20; // ~2 s: boshiga qaytish

  LivenessNotifier(this._repository, this._ref) : super(LivenessState());

  CameraController? get controller => _cameraController;

  Future<void> initializeCamera() async {
    if (_initializationPending || _cameraController != null) return;
    _initializationPending = true;
    if (!state.isInitializing) state = LivenessState();
    try {
      final status = await Permission.camera.request();
      if (!mounted) return;
      if (!status.isGranted) {
        state = state.copyWith(
          isInitializing: false,
          message: 'Kamera ruxsati berilmadi',
          phase: LivenessPhase.error,
        );
        return;
      }
      final cameras = await availableCameras();
      if (!mounted) return;
      final frontCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
      );

      _cameraController = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );

      await _cameraController!.initialize();
      if (!mounted) return;

      state = state.copyWith(
        isInitializing: false,
        phase: LivenessPhase.detectingFace,
        message: "Yuzingizni ramkaga joylashtiring",
      );

      // Start image stream for face detection
      await _startImageStream();
    } catch (e) {
      if (!mounted) return;
      debugPrint('Kamera xatosi: $e');
      state = state.copyWith(
        isInitializing: false,
        message:
            'Old kamerani ochib bo‘lmadi. Profilga qaytib, qayta urinib ko‘ring.',
        phase: LivenessPhase.error,
      );
    } finally {
      _initializationPending = false;
    }
  }

  Future<void> _startImageStream() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    await _cameraController!.startImageStream((CameraImage image) {
      if (mounted &&
          !_isDetecting &&
          !state.success &&
          state.phase != LivenessPhase.capturing &&
          state.phase != LivenessPhase.uploading &&
          state.phase != LivenessPhase.complete) {
        _processImage(image);
      }
    });
  }

  Future<void> _processImage(CameraImage image) async {
    if (_isDetecting || !mounted) return;
    _isDetecting = true;

    try {
      final inputImage = _convertCameraImage(image);
      if (inputImage == null) {
        _isDetecting = false;
        return;
      }

      final faces = await _faceDetector.processImage(inputImage);

      if (!mounted) return;

      // Eng katta yuzni olamiz (fonda kichik yuz bo'lsa xalaqit bermasin).
      // Ramka markazi tekshirilmaydi — yuz yetarlicha yaqin bo'lsa kifoya.
      // O'lcham kadrning kalta tomoniga nisbatan olinadi, shuning uchun
      // sensor aylanishiga (landshaft/portret) bog'liq emas.
      Face? face;
      for (final f in faces) {
        if (face == null ||
            f.boundingBox.width * f.boundingBox.height >
                face.boundingBox.width * face.boundingBox.height) {
          face = f;
        }
      }
      final frameShort = math.min(image.width, image.height).toDouble();
      final faceShort = face == null
          ? 0.0
          : math.min(face.boundingBox.width, face.boundingBox.height);
      if (face == null || faceShort / frameShort < _minFaceRatio) {
        _onNoFace();
      } else {
        _onFaceDetected(face, image.width, image.height);
      }
    } catch (e) {
      // Silently skip frame errors
      debugPrint('Face detection error: $e');
    } finally {
      _isDetecting = false;
    }
  }

  InputImage? _convertCameraImage(CameraImage image) {
    final camera = _cameraController!.description;
    final sensorOrientation = camera.sensorOrientation;

    InputImageRotation? rotation;
    if (Platform.isAndroid) {
      // Front camera on Android: rotation = (sensorOrientation + 360) % 360
      // with front camera mirroring
      final rotationCompensation = sensorOrientation;
      rotation = _intToRotation(rotationCompensation);
    } else {
      rotation = _intToRotation(sensorOrientation);
    }

    if (rotation == null) return null;

    final format =
        Platform.isAndroid ? InputImageFormat.nv21 : InputImageFormat.bgra8888;

    // For NV21, concatenate all planes into one
    final allBytes = WriteBuffer();
    for (final plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }

    return InputImage.fromBytes(
      bytes: allBytes.done().buffer.asUint8List(),
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  InputImageRotation? _intToRotation(int rotation) {
    switch (rotation) {
      case 0:
        return InputImageRotation.rotation0deg;
      case 90:
        return InputImageRotation.rotation90deg;
      case 180:
        return InputImageRotation.rotation180deg;
      case 270:
        return InputImageRotation.rotation270deg;
      default:
        return InputImageRotation.rotation0deg;
    }
  }

  void _onNoFace() {
    if (!mounted) return;
    _goodFrames = 0;
    _stabilityStart = null;
    _missFrames++;

    final inFlow = state.phase == LivenessPhase.detectingFace ||
        state.phase == LivenessPhase.checkingHeadRight ||
        state.phase == LivenessPhase.checkingHeadCenter ||
        state.phase == LivenessPhase.checkingStability;
    if (!inFlow) return;

    // Qisqa yo'qolish (bosh burilganda bo'ladi): faqat belgini o'chiramiz,
    // qadam va yutuqlar saqlanadi.
    if (_missFrames >= _softMissLimit && state.isFaceDetected) {
      state = state.copyWith(
        isFaceDetected: false,
        message: state.message,
      );
    }
    // Uzoq yo'qolish: boshidan boshlaymiz.
    if (_missFrames >= _hardMissLimit &&
        state.phase != LivenessPhase.detectingFace) {
      state = state.copyWith(
        isFaceDetected: false,
        message: "Yuzingizni kameraga qarating",
        phase: LivenessPhase.detectingFace,
        headTurnedRight: false,
        headReturnedCenter: false,
        isStable: false,
      );
    }
  }

  void _onFaceDetected(Face face, int imageWidth, int imageHeight) {
    if (!mounted) return;
    _missFrames = 0;

    state = state.copyWith(isFaceDetected: true, message: state.message);

    switch (state.phase) {
      case LivenessPhase.detectingFace:
        _handleDetectingFace(face);
        break;
      case LivenessPhase.checkingHeadRight:
        _handleCheckingHeadRight(face, imageWidth);
        break;
      case LivenessPhase.checkingHeadCenter:
        _handleCheckingHeadCenter(face, imageWidth);
        break;
      case LivenessPhase.checkingStability:
        _handleCheckingStability(face, imageWidth, imageHeight);
        break;
      default:
        break;
    }
  }

  void _handleDetectingFace(Face face) {
    _goodFrames++;
    if (_goodFrames < _framesToConfirmFace) {
      state = state.copyWith(message: "Yuz aniqlandi! Tayyorlanmoqda...");
      return;
    }
    _goodFrames = 0;
    state = state.copyWith(
      phase: LivenessPhase.checkingHeadRight,
      message: "Boshingizni yon tomonga buring",
    );
  }

  void _handleCheckingHeadRight(Face face, int imageWidth) {
    // Use headEulerAngleY: negative = turned right (user's right in mirrored view)
    final headY = face.headEulerAngleY ?? 0.0;

    // Also use landmark-based offset as fallback
    final noseBase = face.landmarks[FaceLandmarkType.noseBase];
    final leftEye = face.landmarks[FaceLandmarkType.leftEye];
    final rightEye = face.landmarks[FaceLandmarkType.rightEye];

    bool turnedRight = false;

    // Birlamchi: Euler burchagi. O'ngga ham, chapga ham qabul qilinadi —
    // ko'zgu ko'rinishida odamlar ko'pincha teskari tomonga buradi,
    // jonlilik uchun yo'nalish emas, burilishning o'zi muhim.
    if (headY.abs() >= _headTurnDegrees) {
      turnedRight = true;
    }

    // Fallback: landmark offset check
    if (!turnedRight &&
        noseBase != null &&
        leftEye != null &&
        rightEye != null) {
      final eyeMidX = (leftEye.position.x + rightEye.position.x) / 2.0;
      final interEyeDist =
          (rightEye.position.x - leftEye.position.x).abs().toDouble();
      if (interEyeDist > 0) {
        final offset = (noseBase.position.x - eyeMidX) / interEyeDist;
        if (offset.abs() >= _headTurnThreshold) {
          turnedRight = true;
        }
      }
    }

    if (turnedRight) {
      state = state.copyWith(
        headTurnedRight: true,
        phase: LivenessPhase.checkingHeadCenter,
        message: "Zo'r! Endi kameraga to'g'ri qarang",
      );
    } else {
      state = state.copyWith(message: "Boshingizni yon tomonga buring");
    }
  }

  void _handleCheckingHeadCenter(Face face, int imageWidth) {
    final headY = face.headEulerAngleY ?? 0.0;

    bool centered = false;

    // Birlamchi: Euler burchagi markazga yaqin
    if (headY.abs() < _headTurnDegrees) {
      centered = true;
    }

    // Fallback: landmark check
    if (!centered) {
      final noseBase = face.landmarks[FaceLandmarkType.noseBase];
      final leftEye = face.landmarks[FaceLandmarkType.leftEye];
      final rightEye = face.landmarks[FaceLandmarkType.rightEye];
      if (noseBase != null && leftEye != null && rightEye != null) {
        final eyeMidX = (leftEye.position.x + rightEye.position.x) / 2.0;
        final interEyeDist =
            (rightEye.position.x - leftEye.position.x).abs().toDouble();
        if (interEyeDist > 0) {
          final offset = ((noseBase.position.x - eyeMidX) / interEyeDist).abs();
          if (offset < 0.12) {
            centered = true;
          }
        }
      }
    }

    if (centered) {
      _stabilityStart = null;
      _lastNoseOffsetX = null;
      _lastNoseOffsetY = null;
      state = state.copyWith(
        headReturnedCenter: true,
        phase: LivenessPhase.checkingStability,
        message: "Iltimos, harakatsiz turing...",
      );
    } else {
      state = state.copyWith(message: "Kameraga to'g'ri qarang");
    }
  }

  void _handleCheckingStability(Face face, int imageWidth, int imageHeight) {
    final noseBase = face.landmarks[FaceLandmarkType.noseBase];
    if (noseBase == null) {
      _stabilityStart = null;
      return;
    }

    final noseX = noseBase.position.x / imageWidth.toDouble();
    final noseY = noseBase.position.y / imageHeight.toDouble();

    if (_lastNoseOffsetX != null && _lastNoseOffsetY != null) {
      final dx = (noseX - _lastNoseOffsetX!).abs();
      final dy = (noseY - _lastNoseOffsetY!).abs();

      if (dx < _stabilityTolerance && dy < _stabilityTolerance) {
        _stabilityStart ??= DateTime.now();

        final elapsed =
            DateTime.now().difference(_stabilityStart!).inMilliseconds;
        if (elapsed >= _stabilityDurationMs) {
          state = state.copyWith(
            isStable: true,
            message: "Surat olinmoqda...",
            phase: LivenessPhase.capturing,
          );
          unawaited(_captureAndSubmit());
          return;
        } else {
          state = state.copyWith(message: "Harakatsiz turing...");
        }
      } else {
        _stabilityStart = null;
        state = state.copyWith(message: "Iltimos, harakatsiz turing");
      }
    }

    _lastNoseOffsetX = noseX;
    _lastNoseOffsetY = noseY;
  }

  String? _pendingType;
  int? _pendingLocationId;

  /// Called from the screen to set type/locationId before starting camera
  void setAttendanceParams({required String type, required int locationId}) {
    _pendingType = type;
    _pendingLocationId = locationId;
  }

  /// Single method: capture photo + submit to API
  Future<void> _captureAndSubmit() async {
    final camera = _cameraController;
    if (_autoCaptureTriggered ||
        camera == null ||
        !camera.value.isInitialized) {
      return;
    }
    if (_pendingType == null || _pendingLocationId == null) return;
    _autoCaptureTriggered = true;
    state = state.copyWith(isProcessing: true, phase: LivenessPhase.capturing);
    try {
      if (camera.value.isStreamingImages) await camera.stopImageStream();
      if (!mounted) return;
      final photo = await camera.takePicture();
      final bytes = await photo.readAsBytes();
      if (!mounted) return;
      final base64Photo = base64Encode(bytes);
      state = state.copyWith(
          message: 'Yuborilmoqda…', phase: LivenessPhase.uploading);

      await _repository.submitAttendance(
        type: _pendingType!,
        locationId: _pendingLocationId!,
        photoBase64: base64Photo,
      );

      if (!mounted) return;
      state = state.copyWith(
        isProcessing: false,
        success: true,
        message: "Muvaffaqiyatli!",
        phase: LivenessPhase.complete,
      );
    } catch (e) {
      if (!mounted) return;
      // Timeout bo'lsa so'rov serverga yetib borgan bo'lishi mumkin —
      // dashboard'ni yangilaymiz, foydalanuvchi holatini ko'rib qayta uriladi.
      final timedOut = isNetworkTimeout(e);
      if (timedOut) {
        await _ref.read(dashboardProvider.notifier).refresh();
        if (!mounted) return;
      }

      state = state.copyWith(
        isProcessing: false,
        message: timedOut
            ? "${apiErrorMessage(e)}.\nAgar davomat yozilgan bo'lsa, asosiy sahifada ko'rinadi"
            : apiErrorMessage(e),
        phase: LivenessPhase.error,
      );
      _autoCaptureTriggered = false;
    }
  }

  Future<void> _releaseCamera() async {
    final camera = _cameraController;
    if (camera == null) return;
    try {
      if (camera.value.isStreamingImages) await camera.stopImageStream();
    } finally {
      await camera.dispose();
    }
  }

  @override
  void dispose() {
    unawaited(_releaseCamera());
    _faceDetector.close();
    super.dispose();
  }
}

final livenessProvider =
    StateNotifierProvider.autoDispose<LivenessNotifier, LivenessState>((ref) {
  final repository = ref.watch(dashboardRepositoryProvider);
  return LivenessNotifier(repository, ref);
});

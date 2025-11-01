import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../utils/permission_utils.dart';
import '../widgets/camera_preview_widget.dart';
import '../widgets/capture_button.dart';
import '../widgets/gallery_thumbnail.dart';
import 'gallery_screen.dart';

class HomeScreen extends StatefulWidget {
  final List<CameraDescription> cameras;

  const HomeScreen({super.key, required this.cameras});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  CameraController? _controller;
  Future<void>? _initializeFuture;

  bool _isBusy = false;
  String? _latestPhotoPath;
  final List<String> _allPhotoPaths = <String>[];

  double _saturation = 1.25;
  double _brightness = 0.02;
  double _contrast = 1.15;

  ui.FragmentProgram? _fragmentProgram;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final CameraController? cameraController = _controller;
    if (cameraController == null || !cameraController.value.isInitialized) {
      return;
    }
    if (state == AppLifecycleState.inactive) {
      cameraController.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _reinitializeAfterResume();
    }
  }

  Future<void> _reinitializeAfterResume() async {
    final int selected = await _pickBackCameraIndex();
    await _setupController(selected);
  }

  Future<void> _init() async {
    unawaited(_tryLoadFragmentShader());

    final bool cameraOk = await PermissionUtils.ensureCameraPermission();
    final bool photosOk = await PermissionUtils.ensurePhotosPermission();
    if (!cameraOk) {
      if (!mounted) return;
      _showSnack('Camera permission denied');
      return;
    }
    if (!photosOk) {
      if (!mounted) return;
      _showSnack('Photos permission limited; saving may be restricted');
    }

    final int backIndex = await _pickBackCameraIndex();
    await _setupController(backIndex);
  }

  Future<int> _pickBackCameraIndex() async {
    int index = 0;
    for (int i = 0; i < widget.cameras.length; i++) {
      final CameraDescription c = widget.cameras[i];
      if (c.lensDirection == CameraLensDirection.back) {
        index = i;
        break;
      }
    }
    return index;
  }

  Future<void> _setupController(int selectedIndex) async {
    try {
      final CameraDescription description = widget.cameras[selectedIndex];
      final CameraController controller = CameraController(
        description,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      setState(() {
        _controller = controller;
        _initializeFuture = controller.initialize().then((_) {
          if (!mounted) return;
          setState(() {});
        });
      });
      await _initializeFuture;
    } catch (e) {
      _showSnack('Failed to initialize camera: $e');
    }
  }

  Future<void> _tryLoadFragmentShader() async {
    try {
      final ui.FragmentProgram program =
          await ui.FragmentProgram.fromAsset('assets/shaders/vivid_filter.frag');
      setState(() {
        _fragmentProgram = program;
      });
    } catch (_) {}
  }

  Future<void> _capture() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    if (_isBusy) return;

    setState(() {
      _isBusy = true;
    });

    try {
      final XFile file = await _controller!.takePicture();

      final Directory appDir = await getTemporaryDirectory();
      final String savePath =
          '${appDir.path}/cam_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(file.path).copy(savePath);

      // Save to gallery using image_gallery_saver_plus (bytes-based API)
      final Uint8List bytes = await File(file.path).readAsBytes();
      await ImageGallerySaverPlus.saveImage(
        bytes,
        name: 'cam_${DateTime.now().millisecondsSinceEpoch}',
      );

      setState(() {
        _latestPhotoPath = savePath;
        _allPhotoPaths.add(savePath);
      });
      _showSnack('Photo saved to gallery');
    } catch (e) {
      _showSnack('Capture failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final CameraController? controller = _controller;

    return Scaffold(
      body: SafeArea(
        top: false,
        bottom: false,
        child: (controller == null)
            ? _buildLoading()
            : FutureBuilder<void>(
                future: _initializeFuture,
                builder: (BuildContext context, AsyncSnapshot<void> snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return _buildLoading();
                  }
                  if (!controller.value.isInitialized) {
                    return _buildError('Camera not initialized');
                  }
                  return _buildCameraUI(controller);
                },
              ),
      ),
    );
  }

  Widget _buildLoading() {
    return const Center(
      child: CircularProgressIndicator(strokeWidth: 3),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Text(
        message,
        style: const TextStyle(fontSize: 16),
      ),
    );
  }

  Widget _buildCameraUI(CameraController controller) {
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: controller.value.previewSize?.height,
              height: controller.value.previewSize?.width,
              child: CameraPreviewWidget(
                controller: controller,
                saturation: _saturation,
                brightness: _brightness,
                contrast: _contrast,
              ),
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 24,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              GalleryThumbnail(
                latestPath: _latestPhotoPath,
                onTap: () {
                  if (_allPhotoPaths.isEmpty) return;
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => GalleryScreen(paths: _allPhotoPaths),
                    ),
                  );
                },
              ),
              CaptureButton(
                onTap: _capture,
                isBusy: _isBusy,
              ),
              IconButton(
                onPressed: () async {
                  final int currentIndex =
                      widget.cameras.indexOf(controller.description);
                  final int nextIndex =
                      (currentIndex + 1) % widget.cameras.length;
                  await _setupController(nextIndex);
                },
                icon: const Icon(Icons.cameraswitch_rounded),
                iconSize: 28,
              ),
            ],
          ),
        ),
        Positioned(
          left: 12,
          right: 12,
          bottom: 120,
          child: _buildSliders(),
        ),
      ],
    );
  }

  Widget _buildSliders() {
    final TextStyle labelStyle = TextStyle(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withOpacity(0.7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _buildSliderRow(
            label: 'Saturation',
            value: _saturation,
            min: 0.0,
            max: 2.0,
            onChanged: (double v) => setState(() => _saturation = v),
            labelStyle: labelStyle,
          ),
          _buildSliderRow(
            label: 'Brightness',
            value: _brightness,
            min: -0.3,
            max: 0.3,
            onChanged: (double v) => setState(() => _brightness = v),
            labelStyle: labelStyle,
          ),
          _buildSliderRow(
            label: 'Contrast',
            value: _contrast,
            min: 0.5,
            max: 2.0,
            onChanged: (double v) => setState(() => _contrast = v),
            labelStyle: labelStyle,
          ),
        ],
      ),
    );
  }

  Widget _buildSliderRow({
    required String label,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
    required TextStyle labelStyle,
  }) {
    return Row(
      children: <Widget>[
        SizedBox(width: 92, child: Text(label, style: labelStyle)),
        Expanded(
          child: Slider(
            value: value,
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 48,
          child: Text(
            value.toStringAsFixed(2),
            textAlign: TextAlign.right,
            style: labelStyle,
          ),
        ),
      ],
    );
  }
}


import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

class CameraPreviewWidget extends StatelessWidget {
  final CameraController controller;
  final double saturation; // 0..2 (1 = normal)
  final double brightness; // -1..1 (0 = normal)
  final double contrast;   // 0..2 (1 = normal)

  const CameraPreviewWidget({
    super.key,
    required this.controller,
    required this.saturation,
    required this.brightness,
    required this.contrast,
  });

  @override
  Widget build(BuildContext context) {
    final List<double> colorMatrix = _composeColorMatrix(
      saturation: saturation,
      brightness: brightness,
      contrast: contrast,
    );

    return ColorFiltered(
      colorFilter: ColorFilter.matrix(colorMatrix),
      child: CameraPreview(controller),
    );
  }

  List<double> _composeColorMatrix({
    required double saturation,
    required double brightness,
    required double contrast,
  }) {
    final List<double> sat = _saturationMatrix(saturation);
    final List<double> con = _contrastMatrix(contrast);
    final List<double> bri = _brightnessMatrix(brightness);
    return _matrixMultiply(_matrixMultiply(bri, con), sat);
  }

  List<double> _saturationMatrix(double s) {
    const double rw = 0.2126;
    const double gw = 0.7152;
    const double bw = 0.0722;
    final double a = (1 - s) * rw + s;
    final double b = (1 - s) * rw;
    final double c = (1 - s) * rw;
    final double d = (1 - s) * gw;
    final double e = (1 - s) * gw + s;
    final double f = (1 - s) * gw;
    final double g = (1 - s) * bw;
    final double h = (1 - s) * bw;
    final double i = (1 - s) * bw + s;

    return <double>[
      a, d, g, 0, 0,
      b, e, h, 0, 0,
      c, f, i, 0, 0,
      0, 0, 0, 1, 0,
    ];
  }

  List<double> _contrastMatrix(double c) {
    final double t = (1.0 - c) * 0.5;
    return <double>[
      c, 0, 0, 0, t,
      0, c, 0, 0, t,
      0, 0, c, 0, t,
      0, 0, 0, 1, 0,
    ];
  }

  List<double> _brightnessMatrix(double b) {
    return <double>[
      1, 0, 0, 0, b,
      0, 1, 0, 0, b,
      0, 0, 1, 0, b,
      0, 0, 0, 1, 0,
    ];
  }

  List<double> _matrixMultiply(List<double> a, List<double> b) {
    final List<double> out = List<double>.filled(20, 0);
    for (int row = 0; row < 4; row++) {
      for (int col = 0; col < 5; col++) {
        out[row * 5 + col] =
            a[row * 5 + 0] * b[0 * 5 + col] +
            a[row * 5 + 1] * b[1 * 5 + col] +
            a[row * 5 + 2] * b[2 * 5 + col] +
            a[row * 5 + 3] * b[3 * 5 + col] +
            (col == 4 ? a[row * 5 + 4] : 0);
      }
    }
    return out;
  }
}


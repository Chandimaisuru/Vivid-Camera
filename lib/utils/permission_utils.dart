import 'package:permission_handler/permission_handler.dart';

class PermissionUtils {
  static Future<bool> ensureCameraPermission() async {
    final PermissionStatus status = await Permission.camera.request();
    return status.isGranted;
  }

  static Future<bool> ensurePhotosPermission() async {
    final PermissionStatus status = await Permission.photos.request();
    return status.isGranted || status.isLimited;
  }
}



import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class StorageService {
  static const storage = FlutterSecureStorage();

  static const _rememberMe = "rememberMe";

  static Future<void> setRememberMe(String rememberMe) async {
    await storage.write(key: _rememberMe, value: rememberMe);
  }

  static Future<String> getRememberMe() async {
    return await storage.read(key: _rememberMe) ?? "";
  }

  static Future<void> clearAll() async {
    await storage.deleteAll();
  }
}

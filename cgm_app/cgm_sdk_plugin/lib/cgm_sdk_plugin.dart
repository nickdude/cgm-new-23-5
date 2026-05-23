// You have generated a new plugin project without specifying the `--platforms`
// flag. A plugin project with no platform support was generated. To add a
// platform, run `flutter create -t plugin --platforms <platforms> .` under the
// same directory. You can also find a detailed instruction on how to add
// platforms in the `pubspec.yaml` at
// https://flutter.dev/to/pubspec-plugin-platforms.

import 'cgm_sdk_plugin_platform_interface.dart';

class CgmSdkPlugin {
  Future<String?> getPlatformVersion() {
    return CgmSdkPluginPlatform.instance.getPlatformVersion();
  }

  Future<void> init() {
    return CgmSdkPluginPlatform.instance.init();
  }

  Future<bool?> auth(String appId, String appSecret) {
    return CgmSdkPluginPlatform.instance.auth(appId, appSecret);
  }

  Future<bool?> requestPermissions() {
    return CgmSdkPluginPlatform.instance.requestPermissions();
  }

  Future<void> startScan() {
    return CgmSdkPluginPlatform.instance.startScan();
  }

  Future<void> stopScan() {
    return CgmSdkPluginPlatform.instance.stopScan();
  }

  Future<bool?> connect(String sn) {
    return CgmSdkPluginPlatform.instance.connect(sn);
  }

  Future<void> disconnect() {
    return CgmSdkPluginPlatform.instance.disconnect();
  }

  Future<bool?> isConnected() {
    return CgmSdkPluginPlatform.instance.isConnected();
  }

  Future<List<Map<String, dynamic>>?> getHistory(String sn, int startIndex) {
    return CgmSdkPluginPlatform.instance.getHistory(sn, startIndex);
  }

  Stream<Map<String, dynamic>> get events {
    return CgmSdkPluginPlatform.instance.events;
  }
}

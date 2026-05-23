import 'package:flutter_test/flutter_test.dart';
import 'package:cgm_sdk_plugin/cgm_sdk_plugin.dart';
import 'package:cgm_sdk_plugin/cgm_sdk_plugin_platform_interface.dart';
import 'package:cgm_sdk_plugin/cgm_sdk_plugin_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockCgmSdkPluginPlatform
    with MockPlatformInterfaceMixin
    implements CgmSdkPluginPlatform {

  @override
  Future<String?> getPlatformVersion() => Future.value('42');

  @override
  Future<void> init() => Future.value();

  @override
  Future<bool?> auth(String appId, String appSecret) => Future.value(true);

  @override
  Future<bool?> requestPermissions() => Future.value(true);

  @override
  Future<void> startScan() => Future.value();

  @override
  Future<void> stopScan() => Future.value();

  @override
  Future<bool?> connect(String sn) => Future.value(true);

  @override
  Future<void> disconnect() => Future.value();

  @override
  Future<bool?> isConnected() => Future.value(false);

  @override
  Future<List<Map<String, dynamic>>?> getHistory(String sn, int startIndex) => Future.value([]);

  @override
  Stream<Map<String, dynamic>> get events => Stream.empty();
}

void main() {
  final CgmSdkPluginPlatform initialPlatform = CgmSdkPluginPlatform.instance;

  test('$MethodChannelCgmSdkPlugin is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelCgmSdkPlugin>());
  });

  test('getPlatformVersion', () async {
    CgmSdkPlugin cgmSdkPlugin = CgmSdkPlugin();
    MockCgmSdkPluginPlatform fakePlatform = MockCgmSdkPluginPlatform();
    CgmSdkPluginPlatform.instance = fakePlatform;

    expect(await cgmSdkPlugin.getPlatformVersion(), '42');
  });
}

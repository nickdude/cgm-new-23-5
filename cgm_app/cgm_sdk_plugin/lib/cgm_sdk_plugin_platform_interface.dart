import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'cgm_sdk_plugin_method_channel.dart';

abstract class CgmSdkPluginPlatform extends PlatformInterface {
  /// Constructs a CgmSdkPluginPlatform.
  CgmSdkPluginPlatform() : super(token: _token);

  static final Object _token = Object();

  static CgmSdkPluginPlatform _instance = MethodChannelCgmSdkPlugin();

  /// The default instance of [CgmSdkPluginPlatform] to use.
  ///
  /// Defaults to [MethodChannelCgmSdkPlugin].
  static CgmSdkPluginPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [CgmSdkPluginPlatform] when
  /// they register themselves.
  static set instance(CgmSdkPluginPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }

  Future<void> init() {
    throw UnimplementedError('init() has not been implemented.');
  }

  Future<bool?> auth(String appId, String appSecret) {
    throw UnimplementedError('auth() has not been implemented.');
  }

  Future<bool?> requestPermissions() {
    throw UnimplementedError('requestPermissions() has not been implemented.');
  }

  Future<void> startScan() {
    throw UnimplementedError('startScan() has not been implemented.');
  }

  Future<void> stopScan() {
    throw UnimplementedError('stopScan() has not been implemented.');
  }

  Future<bool?> connect(String sn) {
    throw UnimplementedError('connect() has not been implemented.');
  }

  Future<void> disconnect() {
    throw UnimplementedError('disconnect() has not been implemented.');
  }

  Future<bool?> isConnected() {
    throw UnimplementedError('isConnected() has not been implemented.');
  }

  Future<List<Map<String, dynamic>>?> getHistory(String sn, int startIndex) {
    throw UnimplementedError('getHistory() has not been implemented.');
  }

  Stream<Map<String, dynamic>> get events {
    throw UnimplementedError('events has not been implemented.');
  }
}
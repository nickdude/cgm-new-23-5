import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'cgm_sdk_plugin_platform_interface.dart';

/// An implementation of [CgmSdkPluginPlatform] that uses method channels.
class MethodChannelCgmSdkPlugin extends CgmSdkPluginPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('cgm_sdk_plugin');

  @visibleForTesting
  final eventChannel = const EventChannel('cgm_sdk_plugin_events');

  List<Map<String, dynamic>> _toMapList(dynamic value) {
    if (value is! List) {
      return <Map<String, dynamic>>[];
    }

    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>('getPlatformVersion');
    return version;
  }

  @override
  Future<void> init() async {
    await methodChannel.invokeMethod('init');
  }

  @override
  Future<bool?> auth(String appId, String appSecret) async {
    final result = await methodChannel.invokeMethod<bool>('auth', {
      'appId': appId,
      'appSecret': appSecret,
    });
    return result;
  }

  @override
  Future<bool?> requestPermissions() async {
    final result = await methodChannel.invokeMethod<bool>('requestPermissions');
    return result;
  }

  @override
  Future<void> startScan() async {
    await methodChannel.invokeMethod('startScan');
  }

  @override
  Future<void> stopScan() async {
    await methodChannel.invokeMethod('stopScan');
  }

  @override
  Future<bool?> connect(String sn) async {
    final result = await methodChannel.invokeMethod<bool>('connect', {
      'sn': sn,
    });
    return result;
  }

  @override
  Future<void> disconnect() async {
    await methodChannel.invokeMethod('disconnect');
  }

  @override
  Future<bool?> isConnected() async {
    final result = await methodChannel.invokeMethod<bool>('isConnected');
    return result;
  }

  @override
  Future<List<Map<String, dynamic>>?> getHistory(String sn, int startIndex) async {
    final result = await methodChannel.invokeMethod<List>('getHistory', {
      'sn': sn,
      'startIndex': startIndex,
    });
    return result == null ? null : _toMapList(result);
  }

  @override
  Stream<Map<String, dynamic>> get events {
    return eventChannel.receiveBroadcastStream().map((event) => Map<String, dynamic>.from(event));
  }
}

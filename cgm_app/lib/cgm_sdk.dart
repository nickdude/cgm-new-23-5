import 'dart:async';
import 'dart:developer' as developer;
import 'package:flutter/services.dart';

class CgmSdk {
  static const MethodChannel _channel = MethodChannel('cgm_sdk');
  static const EventChannel _eventChannel = EventChannel('cgm_sdk_events');
  static String? lastConnectedSn;

  static List<Map<String, dynamic>> _toMapList(dynamic value) {
    if (value is! List) {
      return <Map<String, dynamic>>[];
    }

    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  static Future<void> init() async {
    try {
      developer.log('Initializing CGM SDK', name: 'CgmSdk');
      await _channel.invokeMethod('init');
      developer.log('CGM SDK initialized successfully', name: 'CgmSdk');
    } on PlatformException catch (e) {
      developer.log('Failed to initialize CGM SDK: ${e.message}', name: 'CgmSdk', error: e);
      throw Exception('SDK initialization failed: ${e.message}');
    } catch (e) {
      developer.log('Unexpected error during SDK initialization: $e', name: 'CgmSdk', error: e);
      throw Exception('Unexpected error during SDK initialization: $e');
    }
  }

  static Future<bool> auth(String appId, String appSecret) async {
    try {
      developer.log('Authenticating with appId: $appId', name: 'CgmSdk');
      final result = await _channel.invokeMethod<bool>('auth', {
        'appId': appId,
        'appSecret': appSecret,
      });
      final success = result == true;
      developer.log('Authentication ${success ? 'successful' : 'failed'}', name: 'CgmSdk');
      return success;
    } on PlatformException catch (e) {
      developer.log('Authentication failed: ${e.message}', name: 'CgmSdk', error: e);
      throw Exception('Authentication failed: ${e.message}');
    } catch (e) {
      developer.log('Unexpected error during authentication: $e', name: 'CgmSdk', error: e);
      throw Exception('Unexpected error during authentication: $e');
    }
  }

  static Future<bool> authWithLabel(String label, String appId, String appSecret) async {
    try {
      developer.log('Authenticating [$label] with appId: $appId', name: 'CgmSdk');
      final result = await _channel.invokeMethod<bool>('auth', {
        'appId': appId,
        'appSecret': appSecret,
      });
      final success = result == true;
      developer.log('Authentication [$label] ${success ? 'successful' : 'failed'}', name: 'CgmSdk');
      return success;
    } on PlatformException catch (e) {
      developer.log('Authentication [$label] failed: ${e.message}', name: 'CgmSdk', error: e);
      throw Exception('Authentication [$label] failed: ${e.message}');
    } catch (e) {
      developer.log('Unexpected error during authentication [$label]: $e', name: 'CgmSdk', error: e);
      throw Exception('Unexpected error during authentication [$label]: $e');
    }
  }

  static Future<bool> checkAuthorized() async {
    try {
      developer.log('Checking SDK authorization', name: 'CgmSdk');
      final result = await _channel.invokeMethod<bool>('checkAuthorized');
      final authorized = result == true;
      developer.log('SDK authorization status: $authorized', name: 'CgmSdk');
      return authorized;
    } on PlatformException catch (e) {
      developer.log('Failed to check SDK authorization: ${e.message}', name: 'CgmSdk', error: e);
      return false;
    } catch (e) {
      developer.log('Unexpected error checking SDK authorization: $e', name: 'CgmSdk', error: e);
      return false;
    }
  }

  static Future<bool> requestPermissions() async {
    try {
      developer.log('Requesting permissions via SDK', name: 'CgmSdk');
      final result = await _channel.invokeMethod<bool>('requestPermissions');
      final granted = result == true;
      developer.log('SDK permissions result: $granted', name: 'CgmSdk');
      return granted;
    } on PlatformException catch (e) {
      developer.log('Failed to request permissions via SDK: ${e.message}', name: 'CgmSdk', error: e);
      throw Exception('Permission request failed: ${e.message}');
    } catch (e) {
      developer.log('Unexpected error during SDK permission request: $e', name: 'CgmSdk', error: e);
      throw Exception('Unexpected error during permission request: $e');
    }
  }

  static Future<void> startScan() async {
    try {
      developer.log('Starting device scan', name: 'CgmSdk');
      await _channel.invokeMethod('startScan');
      developer.log('Device scan started', name: 'CgmSdk');
    } on PlatformException catch (e) {
      developer.log('Failed to start scan: ${e.message}', name: 'CgmSdk', error: e);
      throw Exception('Failed to start device scan: ${e.message}');
    } catch (e) {
      developer.log('Unexpected error during scan start: $e', name: 'CgmSdk', error: e);
      throw Exception('Unexpected error during scan start: $e');
    }
  }

  static Future<void> stopScan() async {
    try {
      developer.log('Stopping device scan', name: 'CgmSdk');
      await _channel.invokeMethod('stopScan');
      developer.log('Device scan stopped', name: 'CgmSdk');
    } on PlatformException catch (e) {
      developer.log('Failed to stop scan: ${e.message}', name: 'CgmSdk', error: e);
      throw Exception('Failed to stop device scan: ${e.message}');
    } catch (e) {
      developer.log('Unexpected error during scan stop: $e', name: 'CgmSdk', error: e);
      throw Exception('Unexpected error during scan stop: $e');
    }
  }

  static Future<bool> connect(String sn) async {
    try {
      developer.log('Connecting to device with SN: $sn', name: 'CgmSdk');
      final result = await _channel.invokeMethod<bool>('connect', {
        'sn': sn,
      });
      final success = result == true;
      if (success) {
        lastConnectedSn = sn;
      }
      developer.log('Connection ${success ? 'successful' : 'failed'}', name: 'CgmSdk');
      return success;
    } on PlatformException catch (e) {
      developer.log('Connection failed: ${e.message}', name: 'CgmSdk', error: e);
      throw Exception('Connection failed: ${e.message}');
    } catch (e) {
      developer.log('Unexpected error during connection: $e', name: 'CgmSdk', error: e);
      throw Exception('Unexpected error during connection: $e');
    }
  }

  static Future<void> disconnect() async {
    try {
      developer.log('Disconnecting from device', name: 'CgmSdk');
      await _channel.invokeMethod('disconnect');
      lastConnectedSn = null;
      developer.log('Device disconnected', name: 'CgmSdk');
    } on PlatformException catch (e) {
      developer.log('Failed to disconnect: ${e.message}', name: 'CgmSdk', error: e);
      throw Exception('Failed to disconnect: ${e.message}');
    } catch (e) {
      developer.log('Unexpected error during disconnection: $e', name: 'CgmSdk', error: e);
      throw Exception('Unexpected error during disconnection: $e');
    }
  }

  static Future<bool> isConnected() async {
    try {
      final result = await _channel.invokeMethod<bool>('isConnected');
      return result == true;
    } on PlatformException catch (e) {
      developer.log('Failed to check connection status: ${e.message}', name: 'CgmSdk', error: e);
      return false;
    } catch (e) {
      developer.log('Unexpected error checking connection status: $e', name: 'CgmSdk', error: e);
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>?> getHistory(String sn, int startIndex) async {
    try {
      developer.log('Getting history for SN: $sn, startIndex: $startIndex', name: 'CgmSdk');
      final result = await _channel.invokeMethod<List>('getHistory', {
        'sn': sn,
        'startIndex': startIndex,
      });
      final data = result == null ? null : _toMapList(result);
      developer.log('History retrieved: ${data?.length ?? 0} records', name: 'CgmSdk');
      return data;
    } on PlatformException catch (e) {
      developer.log('Failed to get history: ${e.message}', name: 'CgmSdk', error: e);
      throw Exception('Failed to get history: ${e.message}');
    } catch (e) {
      developer.log('Unexpected error during history retrieval: $e', name: 'CgmSdk', error: e);
      throw Exception('Unexpected error during history retrieval: $e');
    }
  }

  static Stream<Map<String, dynamic>> get events {
    return _eventChannel.receiveBroadcastStream().map((event) {
      developer.log('Received event: $event', name: 'CgmSdk');
      return Map<String, dynamic>.from(event);
    }).handleError((error) {
      developer.log('Error in event stream: $error', name: 'CgmSdk', error: error);
    });
  }
}
import 'dart:async';
import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cgm_app/cgm_sdk.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CGM App',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const CgmHomePage(),
    );
  }
}

class CgmHomePage extends StatefulWidget {
  const CgmHomePage({super.key});

  @override
  State<CgmHomePage> createState() => _CgmHomePageState();
}

class _CgmHomePageState extends State<CgmHomePage> {
  final TextEditingController _snController = TextEditingController(text: '50101990');
  Timer? _uiTicker;

  String _status = 'Ready to initialize';
  String _errorMessage = '';
  List<Map<String, dynamic>> _glucoseData = [];
  Map<String, dynamic>? _deviceInfo;
  final List<Map<String, dynamic>> _scannedDevices = [];
  DateTime? _lastScanAt;
  DateTime? _lastConnectAt;
  DateTime? _lastDisconnectAt;
  DateTime? _lastGlucoseAlertAt;
  String? _lastGlucoseAlertZone;
  String? _glucoseAlertMessage;
  bool _isScanning = false;
  bool _isConnected = false;
  bool _hasError = false;

  static const Duration _warmUpDuration = Duration(hours: 1);
  static const double _mgDlPerMmolL = 18.0182;

  List<Map<String, dynamic>> _parseBloodSugarList(dynamic value) {
    if (value is! List) {
      return <Map<String, dynamic>>[];
    }

    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  int _readingTimestampMs(Map<String, dynamic> reading) {
    final timestamp = _parseTimestamp(reading['createTime']);
    return timestamp?.millisecondsSinceEpoch ?? -1;
  }

  List<Map<String, dynamic>> _mergeGlucoseReadings(List<Map<String, dynamic>> incoming) {
    final merged = <int, Map<String, dynamic>>{};

    for (final reading in _glucoseData) {
      final key = _readingTimestampMs(reading);
      if (key > 0) {
        merged[key] = Map<String, dynamic>.from(reading);
      }
    }

    for (final reading in incoming) {
      final key = _readingTimestampMs(reading);
      if (key > 0) {
        merged[key] = Map<String, dynamic>.from(reading);
      }
    }

    final sorted = merged.values.toList()
      ..sort((a, b) => _readingTimestampMs(a).compareTo(_readingTimestampMs(b)));

    return sorted;
  }

  DateTime? _parseTimestamp(dynamic value) {
    if (value is int) {
      final epochMillis = value < 1000000000000 ? value * 1000 : value;
      return DateTime.fromMillisecondsSinceEpoch(epochMillis);
    }

    if (value is double) {
      final epochMillis = value < 1000000000000 ? (value * 1000).round() : value.round();
      return DateTime.fromMillisecondsSinceEpoch(epochMillis);
    }

    return null;
  }

  Duration? _warmUpRemaining() {
    final activatedAt = _parseTimestamp(_deviceInfo?['deviceActivateTimestamp']);
    if (activatedAt == null) {
      return null;
    }

    final warmUpEndsAt = activatedAt.add(const Duration(hours: 1));
    final remaining = warmUpEndsAt.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  String _formatWarmUpRemaining() {
    final remaining = _warmUpRemaining();
    if (remaining == null) {
      return 'Unknown';
    }

    final totalMinutes = remaining.inMinutes;
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;

    if (hours == 0) {
      return '$minutes min';
    }

    return '$hours h $minutes min';
  }

  double? get _warmUpProgress {
    final activatedAt = _parseTimestamp(_deviceInfo?['deviceActivateTimestamp']);
    if (activatedAt == null) {
      return null;
    }

    final elapsed = DateTime.now().difference(activatedAt).inSeconds;
    final progress = elapsed / _warmUpDuration.inSeconds;
    return progress.clamp(0.0, 1.0);
  }

  double? get _latestGlucoseValue {
    if (_glucoseData.isEmpty) {
      return null;
    }

    return _mmolToMgDl(_toDouble(_glucoseData.last['processedBloodSugar']));
  }

  double? get _averageGlucoseValue {
    if (_glucoseData.isEmpty) {
      return null;
    }

    final values = _glucoseData
      .map((reading) => _mmolToMgDl(_toDouble(reading['processedBloodSugar'])))
        .whereType<double>()
        .toList();

    if (values.isEmpty) {
      return null;
    }

    return values.reduce((sum, value) => sum + value) / values.length;
  }

  Map<String, dynamic>? get _latestReading {
    if (_glucoseData.isEmpty) {
      return null;
    }

    return _glucoseData.last;
  }

  double? _toDouble(dynamic value) {
    if (value is int) {
      return value.toDouble();
    }

    if (value is double) {
      return value;
    }

    return double.tryParse(value?.toString() ?? '');
  }

  double? _mmolToMgDl(double? value) {
    if (value == null) {
      return null;
    }

    return value * _mgDlPerMmolL;
  }

  double? _mgDlFromReading(Map<String, dynamic> reading) {
    return _mmolToMgDl(_toDouble(reading['processedBloodSugar']));
  }

  String _formatGlucoseMgDl(double? value) {
    if (value == null) {
      return '-- mg/dL';
    }

    return '${value.toStringAsFixed(0)} mg/dL';
  }

  String _formatGlucoseRange(double? value) {
    if (value == null) {
      return 'No reading yet';
    }

    if (value < 70) {
      return 'Low glucose';
    }

    if (value <= 180) {
      return 'In range';
    }

    return 'High glucose';
  }

  Color _glucoseZoneColor(double? value) {
    if (value == null) {
      return Colors.blueGrey;
    }

    if (value < 70) {
      return Colors.redAccent;
    }

    if (value <= 180) {
      return const Color(0xFF21D4C3);
    }

    return const Color(0xFFFFB347);
  }

  String _glucoseZone(double? value) {
    if (value == null) {
      return 'unknown';
    }

    if (value < 70) {
      return 'low';
    }

    if (value <= 180) {
      return 'inRange';
    }

    return 'high';
  }

  IconData _trendArrowIcon(List<_TrendPoint> points) {
    if (points.length < 2) {
      return Icons.remove_rounded;
    }

    final delta = points.last.valueMgDl - points[points.length - 2].valueMgDl;
    if (delta > 12) {
      return Icons.arrow_upward_rounded;
    }

    if (delta < -12) {
      return Icons.arrow_downward_rounded;
    }

    return Icons.arrow_forward_rounded;
  }

  String _trendArrowLabel(List<_TrendPoint> points) {
    if (points.length < 2) {
      return 'Stable';
    }

    final delta = points.last.valueMgDl - points[points.length - 2].valueMgDl;
    if (delta > 12) {
      return 'Rising';
    }

    if (delta < -12) {
      return 'Falling';
    }

    return 'Stable';
  }

  void _triggerGlucoseAlertIfNeeded() {
    final latestValue = _latestGlucoseValue;
    if (latestValue == null) {
      return;
    }

    final zone = _glucoseZone(latestValue);
    final now = DateTime.now();
    final recentAlert = _lastGlucoseAlertAt != null && now.difference(_lastGlucoseAlertAt!) < const Duration(minutes: 2);

    if (zone == 'low' && (_lastGlucoseAlertZone != 'low' || !recentAlert)) {
      HapticFeedback.heavyImpact();
      _lastGlucoseAlertAt = now;
      _lastGlucoseAlertZone = zone;
      _glucoseAlertMessage = 'Low glucose alert: ${_formatGlucoseMgDl(latestValue)}';
      return;
    }

    if (zone == 'high' && (_lastGlucoseAlertZone != 'high' || !recentAlert)) {
      HapticFeedback.mediumImpact();
      _lastGlucoseAlertAt = now;
      _lastGlucoseAlertZone = zone;
      _glucoseAlertMessage = 'High glucose alert: ${_formatGlucoseMgDl(latestValue)}';
      return;
    }

    if (zone == 'inRange') {
      _lastGlucoseAlertZone = zone;
      _glucoseAlertMessage = 'Glucose back in range: ${_formatGlucoseMgDl(latestValue)}';
    }
  }

  String _formatReadingTime(dynamic value) {
    final timestamp = _parseTimestamp(value);
    if (timestamp == null) {
      return 'Unknown time';
    }

    return '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
  }

  String _formatRelativeTime(dynamic value) {
    final timestamp = _parseTimestamp(value);
    if (timestamp == null) {
      return 'Unknown';
    }

    final difference = DateTime.now().difference(timestamp);
    if (difference.inMinutes < 1) {
      return 'just now';
    }

    if (difference.inHours < 1) {
      return '${difference.inMinutes} min ago';
    }

    return '${difference.inHours} h ago';
  }

  Color get _connectionColor {
    if (_hasError) {
      return Colors.redAccent;
    }

    if (_isConnected) {
      return Colors.tealAccent;
    }

    if (_isScanning) {
      return Colors.amberAccent;
    }

    return Colors.blueGrey;
  }

  String get _connectionLabel {
    if (_hasError) {
      return 'Connection issue';
    }

    if (_isConnected) {
      return 'Connected';
    }

    if (_isScanning) {
      return 'Scanning';
    }

    return 'Idle';
  }

  String get _connectionDetail {
    if (_hasError) {
      return _errorMessage.isNotEmpty ? _errorMessage : _status;
    }

    if (_isConnected) {
      return 'Live link established with the sensor';
    }

    if (_isScanning) {
      return 'Looking for a matching CGM device';
    }

    return 'Ready to start a scan or connect manually';
  }

  String get _warmUpStatusLabel {
    if (_deviceInfo == null) {
      return 'Waiting for device info';
    }

    final remaining = _warmUpRemaining();
    if (remaining == null) {
      return 'Warm-up timing unavailable';
    }

    if (remaining == Duration.zero) {
      return 'Warm-up complete';
    }

    return 'Warm-up in progress';
  }

  String _formatTimestamp(DateTime? value) {
    if (value == null) {
      return 'N/A';
    }

    return '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')} ${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  }

  String _formatChartTime(DateTime value) {
    return '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  }

  String _connectionHistorySummary() {
    final entries = <String>[];

    if (_lastScanAt != null) {
      entries.add('Last scan ${_formatTimestamp(_lastScanAt)}');
    }

    if (_lastConnectAt != null) {
      entries.add('Last connect ${_formatTimestamp(_lastConnectAt)}');
    }

    if (_lastDisconnectAt != null) {
      entries.add('Last disconnect ${_formatTimestamp(_lastDisconnectAt)}');
    }

    if (entries.isEmpty) {
      return 'No connection history yet';
    }

    return entries.join(' · ');
  }

  List<_TrendPoint> _buildTrendPoints() {
    final trendPoints = <_TrendPoint>[];

    for (final reading in _glucoseData) {
      final timestamp = _parseTimestamp(reading['createTime']);
      final value = _mgDlFromReading(reading);
      if (timestamp == null || value == null) {
        continue;
      }

      trendPoints.add(_TrendPoint(timestamp: timestamp, valueMgDl: value));
    }

    if (trendPoints.length > 30) {
      return trendPoints.sublist(trendPoints.length - 30);
    }

    return trendPoints;
  }

  Future<void> _openTrendDetailView() async {
    final points = _buildTrendPoints();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GlucoseTrendDetailPage(
          points: points,
          latestValue: _latestGlucoseValue,
          averageValue: _averageGlucoseValue,
          alertMessage: _glucoseAlertMessage,
          connectionLabel: _connectionLabel,
          warmUpRemaining: _formatWarmUpRemaining(),
          trendLabel: _trendArrowLabel(points),
          trendIcon: _trendArrowIcon(points),
        ),
      ),
    );
  }

  Widget _buildGlucoseTrendChart() {
    final trendPoints = _buildTrendPoints();
    final latestValue = _latestGlucoseValue;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10161E),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Trend chart',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              _buildStatusPill(label: _formatGlucoseRange(latestValue), color: _glucoseZoneColor(latestValue)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${_formatGlucoseMgDl(latestValue)} · latest reading',
            style: TextStyle(color: Colors.white.withOpacity(0.62), fontSize: 12),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 220,
            child: trendPoints.isEmpty
                ? Center(
                    child: Text(
                      'No trend data yet',
                      style: TextStyle(color: Colors.white.withOpacity(0.58)),
                    ),
                  )
                : CustomPaint(
                    painter: _GlucoseTrendChartPainter(
                      points: trendPoints,
                      zoneColorForValue: _glucoseZoneColor,
                    ),
                    child: const SizedBox.expand(),
                  ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              _ZoneLegendChip(label: '< 70 Low', color: Colors.redAccent),
              _ZoneLegendChip(label: '70-180 In range', color: Color(0xFF21D4C3)),
              _ZoneLegendChip(label: '> 180 High', color: Color(0xFFFFB347)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConnectionHistoryPanel() {
    return _buildSectionCard(
      title: 'Connection History',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStatusPill(
            label: 'Last scan ${_formatTimestamp(_lastScanAt)}',
            color: const Color(0xFF8AB4F8),
          ),
          const SizedBox(height: 8),
          _buildStatusPill(
            label: 'Last connect ${_formatTimestamp(_lastConnectAt)}',
            color: const Color(0xFF21D4C3),
          ),
          const SizedBox(height: 8),
          _buildStatusPill(
            label: 'Last disconnect ${_formatTimestamp(_lastDisconnectAt)}',
            color: Colors.redAccent,
          ),
          const SizedBox(height: 10),
          Text(
            _connectionHistorySummary(),
            style: TextStyle(color: Colors.white.withOpacity(0.62)),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _listenToEvents();
    _uiTicker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) {
        setState(() {});
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bootstrapSdk();
    });
  }

  @override
  void dispose() {
    _uiTicker?.cancel();
    _snController.dispose();
    super.dispose();
  }

  Future<void> _bootstrapSdk() async {
    await _requestPermissions();
    await _initSdk();
    await _auth();
  }

  Future<void> _requestPermissions() async {
    try {
      setState(() {
        _status = 'Requesting SDK permissions...';
        _hasError = false;
        _errorMessage = '';
      });

      final granted = await CgmSdk.requestPermissions();

      setState(() {
        _status = granted
            ? 'Bluetooth permissions granted from SDK helper'
            : 'Permissions were denied by the system';
        _hasError = !granted;
        _errorMessage = granted
            ? ''
            : 'Open system settings and allow Bluetooth, Bluetooth Scan, and Bluetooth Connect permissions.';
      });
    } catch (e) {
      developer.log('Permission request error: $e', name: 'CGM App', error: e);
      setState(() {
        _hasError = true;
        _errorMessage = 'Permission request error: ${e.toString()}';
        _status = 'Permission request failed';
      });
    }
  }

  Future<void> _checkPermissions() async {
    await _requestPermissions();
  }

  void _testSensorSn(String sn) {
    setState(() {
      _snController.text = sn;
      _hasError = false;
      _errorMessage = '';
      _status = 'Sensor SN set to: $sn';
    });
  }

  Future<void> _testMultipleSensorSns() async {
    final testSns = ['50101990', '12345678', '87654321', '11111111', '22222222'];

    for (final sn in testSns) {
      setState(() {
        _snController.text = sn;
        _status = 'Testing SN: $sn';
        _hasError = false;
        _errorMessage = '';
      });

      try {
        await CgmSdk.connect(sn);
        await Future.delayed(const Duration(seconds: 2));
      } catch (e) {
        developer.log('Test failed for SN $sn: $e', name: 'CGM App', error: e);
      }

      await Future.delayed(const Duration(seconds: 1));
    }

    setState(() {
      _status = 'Completed testing multiple sensor SNs';
    });
  }

  void _listenToEvents() {
    CgmSdk.events.listen((event) {
      var shouldTriggerAlert = false;
      setState(() {
        _hasError = false;
        _errorMessage = '';

        switch (event['type']) {
          case 'glucoseData':
            final incoming = _parseBloodSugarList(event['bloodSugars']);
            if (incoming.isNotEmpty) {
              _glucoseData = _mergeGlucoseReadings(incoming);
              _status = 'Received glucose data (${_glucoseData.length} readings)';
              shouldTriggerAlert = true;
            } else {
              _status = 'Waiting for new glucose readings...';
            }
            break;
          case 'deviceInfo':
            _deviceInfo = event;
            _status = 'Device info received';
            break;
          case 'scanResult':
            _lastScanAt = DateTime.now();
            final device = {
              'name': event['deviceName'],
              'address': event['deviceAddress'],
              'rssi': event['rssi'],
            };
            if (!_scannedDevices.any((d) => d['address'] == device['address'])) {
              _scannedDevices.add(device);
            }

            _status = 'Device found: ${event['deviceName']} (RSSI: ${event['rssi']}) - Total: ${_scannedDevices.length} devices';
            developer.log('Scanned device: ${event['deviceName']} (${event['deviceAddress']})', name: 'CGM App');
            break;
          case 'connected':
            _isConnected = true;
            _lastConnectAt = DateTime.now();
            _status = 'Device connected successfully';
            break;
          case 'disconnected':
            _isConnected = false;
            _lastDisconnectAt = DateTime.now();
            _status = 'Device disconnected';
            break;
          case 'error':
            _hasError = true;
            _errorMessage = event['error'] ?? 'Unknown error occurred';
            _status = 'Error: $_errorMessage';
            break;
          case 'scanStarted':
            _status = 'Scanning for devices...';
            break;
          case 'scanStopped':
            _status = 'Scan completed';
            break;
          default:
            _status = 'Event: ${event['type']}';
        }
      });

      if (shouldTriggerAlert) {
        _triggerGlucoseAlertIfNeeded();
        if (mounted) {
          setState(() {});
        }
      }
    }).onError((error) {
      setState(() {
        _hasError = true;
        _errorMessage = 'Event stream error: $error';
        _status = 'Stream error occurred';
      });
    });
  }

  Future<void> _initSdk() async {
    try {
      setState(() {
        _status = 'Initializing SDK...';
        _hasError = false;
        _errorMessage = '';
      });

      await CgmSdk.init();
      setState(() {
        _status = 'SDK initialized successfully';
      });
    } catch (e) {
      setState(() {
        _hasError = true;
        _errorMessage = e.toString();
        _status = 'SDK initialization failed';
      });
    }
  }

  Future<void> _auth() async {
    try {
      setState(() {
        _status = 'Authenticating...';
        _hasError = false;
        _errorMessage = '';
      });

      final credentialPairs = [
        {'appId': '869688', 'appSecret': 'iDZ4aas4kkk9xsj84gxW45jd2a22kUaZ'}, // Android credentials to try first
        {'appId': '920764', 'appSecret': 'h2SrbF6lW5l6Wr6LRRLwJ6jgSrjQ2ZfF'}, // iOS credentials as fallback
        {'appId': '448636', 'appSecret': 'N7hL14ogZtWb228oE7QgV24q42OQ4BnO'}, // Demo app credentials (confirmed working)
        {'appId': '328848', 'appSecret': 'p3ASIskL2ies6d55q2U2ISuFq6IAKN2a'}, // Dev credential pair 1
        {'appId': '642434', 'appSecret': 'wtrWYS8bnRTxssyNwbbwsyNYccpYlkP8'}, // Dev credential pair 2
      ];

      for (var i = 0; i < credentialPairs.length; i++) {
        final appId = credentialPairs[i]['appId']!;
        final appSecret = credentialPairs[i]['appSecret']!;
        final label = 'credential ${i + 1}';

        setState(() {
          _status = 'Authenticating with $label/${credentialPairs.length}...';
        });

        final success = await CgmSdk.authWithLabel(label, appId, appSecret);
        final authorized = success ? await CgmSdk.checkAuthorized() : false;

        if (success && authorized) {
          setState(() {
            _hasError = false;
            _errorMessage = '';
            _status = 'Authentication successfully using $label';
          });
          return;
        }
      }

      setState(() {
        _hasError = true;
        _errorMessage = 'Authentication failed for both credential sets. The SDK provider may not have authorized this app/account.';
        _status = 'Authentication failed';
      });
    } catch (e) {
      setState(() {
        _hasError = true;
        _errorMessage = e.toString();
        _status = 'Authentication error';
      });
    }
  }

  Future<void> _startScan() async {
    try {
      setState(() {
        _status = 'Starting scan...';
        _hasError = false;
        _errorMessage = '';
      });

      await CgmSdk.startScan();
      setState(() {
        _isScanning = true;
        _status = 'Scanning for devices...';
      });
    } catch (e) {
      setState(() {
        _hasError = true;
        _errorMessage = e.toString();
        _status = 'Failed to start scan';
        _isScanning = false;
      });
    }
  }

  Future<void> _stopScan() async {
    try {
      setState(() {
        _status = 'Stopping scan...';
        _hasError = false;
        _errorMessage = '';
      });

      await CgmSdk.stopScan();
      setState(() {
        _isScanning = false;
        _status = 'Scan stopped';
      });
    } catch (e) {
      setState(() {
        _hasError = true;
        _errorMessage = e.toString();
        _status = 'Failed to stop scan';
      });
    }
  }

  Future<void> _connect() async {
    final sn = _snController.text.trim();
    if (sn.isEmpty) {
      setState(() {
        _hasError = true;
        _errorMessage = 'Please enter a sensor SN or tap a scanned device first';
        _status = 'Invalid input';
      });
      return;
    }

    try {
      setState(() {
        _status = 'Connecting to device $sn...';
        _hasError = false;
        _errorMessage = '';
      });

      developer.log('Attempting to connect to: $sn', name: 'CGM App');
      developer.log('Available scanned devices: ${_scannedDevices.map((d) => '${d['name']} (${d['address']})').toList()}', name: 'CGM App');
      developer.log('Using SN exactly as entered: $sn', name: 'CGM App');

      final success = await CgmSdk.connect(sn);
      setState(() {
        _isConnected = success;
        if (success) {
          _status = 'Successfully connected to $sn';
          _hasError = false;
          _errorMessage = '';
        } else {
          _hasError = true;
          _errorMessage = 'Connection failed. Check that:\n• SN matches the scanned device name\n• Bluetooth permissions are granted\n• Device is powered on and in range\n• Use the scanned SN shown in the list';
          _status = 'Failed to connect to device $sn';
        }
      });
    } catch (e) {
      developer.log('Connection error: $e', name: 'CGM App', error: e);
      setState(() {
        _hasError = true;
        _errorMessage = 'Connection error: ${e.toString()}. Ensure Bluetooth is enabled, permissions are granted, and the SN matches the device name from scan results.';
        _status = 'Connection error';
        _isConnected = false;
      });
    }
  }

  Future<void> _disconnect() async {
    try {
      setState(() {
        _status = 'Disconnecting...';
        _hasError = false;
        _errorMessage = '';
      });

      await CgmSdk.disconnect();
      setState(() {
        _isConnected = false;
        _status = 'Disconnected from device';
      });
    } catch (e) {
      setState(() {
        _hasError = true;
        _errorMessage = e.toString();
        _status = 'Disconnection error';
      });
    }
  }

  Future<void> _getHistory() async {
    final sn = _snController.text.trim();
    if (sn.isEmpty) {
      setState(() {
        _hasError = true;
        _errorMessage = 'Please enter a sensor SN';
        _status = 'Invalid input';
      });
      return;
    }

    try {
      setState(() {
        _status = 'Loading history for $sn...';
        _hasError = false;
        _errorMessage = '';
      });

      final data = await CgmSdk.getHistory(sn, 0);
      if (data != null && data.isNotEmpty) {
        setState(() {
          _glucoseData = _mergeGlucoseReadings(data);
          _status = 'History loaded: ${data.length} records';
        });
      } else {
        setState(() {
          _status = 'No history data available';
        });
      }
    } catch (e) {
      setState(() {
        _hasError = true;
        _errorMessage = e.toString();
        _status = 'Failed to load history';
      });
    }
  }

  Widget _buildMetricCard({
    required String label,
    required String value,
    required String caption,
    required IconData icon,
    required Color accent,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: accent.withOpacity(0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: accent, size: 18),
                const SizedBox(width: 8),
                Text(label, style: TextStyle(color: Colors.white.withOpacity(0.72), fontSize: 12)),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(caption, style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.18),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildStatusPill({required String label, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.32)),
      ),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
    );
  }

  Widget _buildActionButton(String label, VoidCallback? onPressed, {bool primary = false}) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 14),
          backgroundColor: primary ? const Color(0xFF21D4C3) : const Color(0xFF232B36),
          foregroundColor: primary ? const Color(0xFF071014) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _buildDashboard() {
    final latestGlucose = _latestGlucoseValue;
    final averageGlucose = _averageGlucoseValue;
    final latestReading = _latestReading;
    final progress = _warmUpProgress;
    final alertZone = _glucoseZone(latestGlucose);
    final trendPoints = _buildTrendPoints();
    final trendLabel = _trendArrowLabel(trendPoints);
    final trendIcon = _trendArrowIcon(trendPoints);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0F1720), Color(0xFF0B1117)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withOpacity(0.06)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(color: _connectionColor, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _connectionLabel,
                    style: TextStyle(color: Colors.white.withOpacity(0.9), fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  _buildStatusPill(
                    label: _isScanning ? 'Scanning' : 'Sensor ${_snController.text.trim()}',
                    color: _connectionColor,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                _connectionDetail,
                style: TextStyle(color: Colors.white.withOpacity(0.68), height: 1.4),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _buildMetricCard(
                      label: 'Warm-up',
                      value: _formatWarmUpRemaining(),
                      caption: _warmUpStatusLabel,
                      icon: Icons.hourglass_top_rounded,
                      accent: const Color(0xFF21D4C3),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildMetricCard(
                      label: 'Latest',
                      value: _formatGlucoseMgDl(latestGlucose),
                      caption: latestReading == null
                          ? 'No glucose readings yet'
                          : 'Updated ${_formatRelativeTime(latestReading['createTime'])}',
                      icon: Icons.bloodtype_rounded,
                      accent: const Color(0xFFFFB347),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildMetricCard(
                      label: 'Average',
                      value: _formatGlucoseMgDl(averageGlucose),
                      caption: '${_glucoseData.length} readings available',
                      icon: Icons.query_stats_rounded,
                      accent: const Color(0xFF7AE582),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildMetricCard(
                      label: 'Mode',
                      value: _isConnected ? 'Live' : _isScanning ? 'Scan' : 'Idle',
                      caption: _hasError ? 'Needs attention' : 'Connection state',
                      icon: Icons.wifi_tethering_rounded,
                      accent: _connectionColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 10,
                  backgroundColor: Colors.white.withOpacity(0.08),
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF21D4C3)),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                progress == null
                    ? 'Warm-up progress will appear after the device info arrives.'
                    : progress >= 1.0
                        ? 'Warm-up finished. Glucose data should be available once the device starts reporting.'
                        : 'Warm-up progress ${(progress * 100).toStringAsFixed(0)}%',
                style: TextStyle(color: Colors.white.withOpacity(0.62), fontSize: 12),
              ),
            ],
          ),
        ),
        if (_glucoseAlertMessage != null) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _glucoseZoneColor(latestGlucose).withOpacity(0.14),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _glucoseZoneColor(latestGlucose).withOpacity(0.35)),
            ),
            child: Row(
              children: [
                Icon(
                  alertZone == 'low' ? Icons.warning_amber_rounded : Icons.notifications_active_rounded,
                  color: _glucoseZoneColor(latestGlucose),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _glucoseAlertMessage!,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        _buildSectionCard(
          title: 'Connection Controls',
          child: Column(
            children: [
              _buildActionButton(_isScanning ? 'Stop Scan' : 'Start Scan', _isScanning ? _stopScan : _startScan),
              const SizedBox(height: 10),
              _buildActionButton('Connect Sensor', _connect, primary: true),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _buildActionButton('Disconnect', _disconnect)),
                  const SizedBox(width: 10),
                  Expanded(child: _buildActionButton('Get History', _getHistory)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildSectionCard(
          title: 'Sensor Details',
          child: _deviceInfo == null
              ? Text(
                  'Waiting for the device to send its firmware, interval, and warm-up state.',
                  style: TextStyle(color: Colors.white.withOpacity(0.62)),
                )
              : Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _buildStatusPill(label: 'Firmware ${_deviceInfo!['firmwareVersion'] ?? 'Unknown'}', color: const Color(0xFF21D4C3)),
                    _buildStatusPill(label: 'Interval ${_deviceInfo!['measurementInterval'] ?? '--'} min', color: const Color(0xFF7AE582)),
                    _buildStatusPill(label: 'Preheating ${_deviceInfo!['isPreheating'] == true ? 'Yes' : 'No'}', color: const Color(0xFFFFB347)),
                    _buildStatusPill(label: 'In use ${_deviceInfo!['isInUse'] == true ? 'Yes' : 'No'}', color: const Color(0xFF8AB4F8)),
                    _buildStatusPill(label: 'Expired ${_deviceInfo!['isExpired'] == true ? 'Yes' : 'No'}', color: _deviceInfo!['isExpired'] == true ? Colors.redAccent : Colors.greenAccent),
                    _buildStatusPill(label: 'Warm-up ${_formatWarmUpRemaining()}', color: const Color(0xFF21D4C3)),
                  ],
                ),
        ),
        const SizedBox(height: 16),
        _buildSectionCard(
          title: 'Glucose Trend',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(trendIcon, color: _glucoseZoneColor(latestGlucose), size: 18),
                  const SizedBox(width: 8),
                  Text(trendLabel, style: TextStyle(color: Colors.white.withOpacity(0.8), fontWeight: FontWeight.w600)),
                  const Spacer(),
                  TextButton(
                    onPressed: trendPoints.isEmpty ? null : _openTrendDetailView,
                    child: const Text('Open full screen'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _buildGlucoseTrendChart(),
              const SizedBox(height: 12),
              Text(
                _glucoseData.isEmpty
                    ? 'No readings yet. Once the device finishes warm-up, values will appear in mg/dL here.'
                    : '${_glucoseData.length} readings plotted in mg/dL',
                style: TextStyle(color: Colors.white.withOpacity(0.62)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildConnectionHistoryPanel(),
        const SizedBox(height: 16),
        _buildSectionCard(
          title: 'Diagnostics',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Status: $_status', style: TextStyle(color: Colors.white.withOpacity(0.8))),
              const SizedBox(height: 8),
              if (_hasError)
                Text(
                  _errorMessage,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              const SizedBox(height: 12),
              TextField(
                controller: _snController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Sensor SN',
                  labelStyle: TextStyle(color: Colors.white.withOpacity(0.6)),
                  filled: true,
                  fillColor: const Color(0xFF0F141B),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  errorText: _snController.text.isEmpty && _hasError ? 'Required' : null,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(label: const Text('50101990'), onPressed: () => _testSensorSn('50101990')),
                  ActionChip(label: const Text('12345678'), onPressed: () => _testSensorSn('12345678')),
                  ActionChip(label: const Text('Test multiple'), onPressed: _testMultipleSensorSns),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F14),
      appBar: AppBar(
        title: const Text('CGM Monitor'),
        centerTitle: false,
        backgroundColor: const Color(0xFF0B0F14),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: _buildStatusPill(label: _connectionLabel, color: _connectionColor)),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0B0F14), Color(0xFF111824)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: _buildDashboard(),
          ),
        ),
      ),
    );
  }
}

class _TrendPoint {
  const _TrendPoint({required this.timestamp, required this.valueMgDl});

  final DateTime timestamp;
  final double valueMgDl;
}

class _ZoneLegendChip extends StatelessWidget {
  const _ZoneLegendChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _GlucoseTrendChartPainter extends CustomPainter {
  _GlucoseTrendChartPainter({
    required this.points,
    required this.zoneColorForValue,
  });

  final List<_TrendPoint> points;
  final Color Function(double?) zoneColorForValue;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty || size.width <= 0 || size.height <= 0) {
      return;
    }

    const leftMargin = 34.0;
    const rightMargin = 8.0;
    const topMargin = 10.0;
    const bottomMargin = 24.0;

    final chartRect = Rect.fromLTWH(
      leftMargin,
      topMargin,
      size.width - leftMargin - rightMargin,
      size.height - topMargin - bottomMargin,
    );

    final minY = 40.0;
    final maxY = 320.0;
    final yRange = maxY - minY;
    final minTime = points.first.timestamp.millisecondsSinceEpoch.toDouble();
    final maxTime = points.last.timestamp.millisecondsSinceEpoch.toDouble();
    final timeRange = (maxTime - minTime).abs().clamp(1, double.infinity);

    double yForValue(double value) {
      final progress = ((value - minY) / yRange).clamp(0.0, 1.0);
      return chartRect.bottom - (chartRect.height * progress);
    }

    double xForTime(DateTime timestamp) {
      final progress = ((timestamp.millisecondsSinceEpoch.toDouble() - minTime) / timeRange).clamp(0.0, 1.0);
      return chartRect.left + chartRect.width * progress;
    }

    final backgroundPaint = Paint()..style = PaintingStyle.fill;
    backgroundPaint.color = Colors.redAccent.withOpacity(0.09);
    canvas.drawRect(Rect.fromLTRB(chartRect.left, yForValue(40), chartRect.right, yForValue(70)), backgroundPaint);
    backgroundPaint.color = const Color(0xFF21D4C3).withOpacity(0.09);
    canvas.drawRect(Rect.fromLTRB(chartRect.left, yForValue(70), chartRect.right, yForValue(180)), backgroundPaint);
    backgroundPaint.color = const Color(0xFFFFB347).withOpacity(0.09);
    canvas.drawRect(Rect.fromLTRB(chartRect.left, yForValue(180), chartRect.right, yForValue(320)), backgroundPaint);

    final gridPaint = Paint()
      ..color = Colors.white.withOpacity(0.08)
      ..strokeWidth = 1;

    final labelStyle = TextStyle(color: Colors.white.withOpacity(0.48), fontSize: 10);
    for (final level in const [40.0, 70.0, 180.0, 250.0, 320.0]) {
      final y = yForValue(level);
      canvas.drawLine(Offset(chartRect.left, y), Offset(chartRect.right, y), gridPaint);
      _drawLabel(canvas, level.toInt().toString(), const Offset(0, 0), labelStyle, Offset(2, y - 6));
    }

    final path = Path();
    final areaPath = Path();
    final first = points.first;
    final firstOffset = Offset(xForTime(first.timestamp), yForValue(first.valueMgDl));
    path.moveTo(firstOffset.dx, firstOffset.dy);
    areaPath.moveTo(firstOffset.dx, chartRect.bottom);
    areaPath.lineTo(firstOffset.dx, firstOffset.dy);

    final offsets = points.map((point) => Offset(xForTime(point.timestamp), yForValue(point.valueMgDl))).toList();
    for (var i = 1; i < offsets.length; i++) {
      final previous = offsets[i - 1];
      final current = offsets[i];
      final midpoint = Offset((previous.dx + current.dx) / 2, (previous.dy + current.dy) / 2);
      path.quadraticBezierTo(previous.dx, previous.dy, midpoint.dx, midpoint.dy);
      areaPath.quadraticBezierTo(previous.dx, previous.dy, midpoint.dx, midpoint.dy);
    }

    final lastOffset = offsets.last;
    path.lineTo(lastOffset.dx, lastOffset.dy);
    areaPath.lineTo(lastOffset.dx, chartRect.bottom);
    areaPath.close();

    canvas.drawPath(
      areaPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x3321D4C3), Color(0x00000000)],
        ).createShader(chartRect),
    );

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = const LinearGradient(
          colors: [Color(0xFF21D4C3), Color(0xFF8AB4F8)],
        ).createShader(chartRect),
    );

    for (final point in points) {
      final offset = Offset(xForTime(point.timestamp), yForValue(point.valueMgDl));
      final dotColor = zoneColorForValue(point.valueMgDl);
      canvas.drawCircle(offset, 4.5, Paint()..color = dotColor);
      canvas.drawCircle(offset, 7.5, Paint()..color = dotColor.withOpacity(0.14));
    }

    _drawLabel(canvas, _formatTime(points.first.timestamp), const Offset(0, 0), labelStyle, Offset(chartRect.left - 2, chartRect.bottom + 4));
    _drawLabel(canvas, _formatTime(points.last.timestamp), const Offset(0, 0), labelStyle, Offset(chartRect.right - 44, chartRect.bottom + 4));
  }

  void _drawLabel(Canvas canvas, String text, Offset sizeOffset, TextStyle style, Offset position) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, position);
  }

  String _formatTime(DateTime value) {
    return '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  }

  @override
  bool shouldRepaint(covariant _GlucoseTrendChartPainter oldDelegate) {
    return oldDelegate.points != points;
  }
}

class GlucoseTrendDetailPage extends StatelessWidget {
  const GlucoseTrendDetailPage({
    super.key,
    required this.points,
    required this.latestValue,
    required this.averageValue,
    required this.alertMessage,
    required this.connectionLabel,
    required this.warmUpRemaining,
    required this.trendLabel,
    required this.trendIcon,
  });

  final List<_TrendPoint> points;
  final double? latestValue;
  final double? averageValue;
  final String? alertMessage;
  final String connectionLabel;
  final String warmUpRemaining;
  final String trendLabel;
  final IconData trendIcon;

  Color _zoneColor(double? value) {
    if (value == null) {
      return Colors.blueGrey;
    }

    if (value < 70) {
      return Colors.redAccent;
    }

    if (value <= 180) {
      return const Color(0xFF21D4C3);
    }

    return const Color(0xFFFFB347);
  }

  String _formatGlucose(double? value) {
    if (value == null) {
      return '-- mg/dL';
    }

    return '${value.toStringAsFixed(0)} mg/dL';
  }

  String _zoneLabel(double? value) {
    if (value == null) {
      return 'No reading';
    }

    if (value < 70) {
      return 'Low';
    }

    if (value <= 180) {
      return 'In range';
    }

    return 'High';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F14),
      appBar: AppBar(
        title: const Text('Glucose Trend'),
        backgroundColor: const Color(0xFF0B0F14),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0B0F14), Color(0xFF101822)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10161E),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withOpacity(0.06)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _buildPill(connectionLabel, const Color(0xFF8AB4F8)),
                          const SizedBox(width: 8),
                          _buildPill(warmUpRemaining, const Color(0xFF21D4C3)),
                          const Spacer(),
                          Icon(trendIcon, color: _zoneColor(latestValue)),
                          const SizedBox(width: 6),
                          Text(trendLabel, style: TextStyle(color: Colors.white.withOpacity(0.8), fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(child: _buildStatTile('Latest', _formatGlucose(latestValue), _zoneLabel(latestValue), _zoneColor(latestValue))),
                          const SizedBox(width: 12),
                          Expanded(child: _buildStatTile('Average', _formatGlucose(averageValue), 'Session average', const Color(0xFF7AE582))),
                        ],
                      ),
                      if (alertMessage != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _zoneColor(latestValue).withOpacity(0.14),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _zoneColor(latestValue).withOpacity(0.3)),
                          ),
                          child: Text(
                            alertMessage!,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10161E),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withOpacity(0.06)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Text(
                            'Smoothed trend',
                            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                          Spacer(),
                          _ZoneLegendChip(label: '< 70 Low', color: Colors.redAccent),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 360,
                        child: points.isEmpty
                            ? Center(
                                child: Text('No trend data yet', style: TextStyle(color: Colors.white.withOpacity(0.58))),
                              )
                            : CustomPaint(
                                painter: _GlucoseTrendChartPainter(points: points, zoneColorForValue: _zoneColor),
                                child: const SizedBox.expand(),
                              ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: const [
                    _ZoneLegendChip(label: '< 70 Low', color: Colors.redAccent),
                    _ZoneLegendChip(label: '70-180 In range', color: Color(0xFF21D4C3)),
                    _ZoneLegendChip(label: '> 180 High', color: Color(0xFFFFB347)),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Scroll back through the chart to inspect recent readings. Haptics fire when the latest reading enters low or high zones.',
                  style: TextStyle(color: Colors.white.withOpacity(0.62), height: 1.4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
    );
  }

  Widget _buildStatTile(String label, String value, String caption, Color accent) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12)),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(caption, style: TextStyle(color: accent, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';

import '../../../../app/router.dart';
import '../../../../app/storage/user_preferences.dart';
import '../../../../cgm_sdk.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final List<Map<String, dynamic>> _glucoseData = [];
  Map<String, dynamic>? _deviceInfo;
  bool _isConnected = false;
  bool _hasError = false;
  String _status = 'Waiting for sensor data';
  String _errorMessage = '';
  StreamSubscription<Map<String, dynamic>>? _eventSubscription;

  @override
  void initState() {
    super.initState();
    _initializeDashboard();
  }

  Future<void> _initializeDashboard() async {
    final savedSn = await UserPreferences.getConnectedSensorSn();
    if (savedSn != null && CgmSdk.lastConnectedSn == null) {
      CgmSdk.lastConnectedSn = savedSn;
    }
    _listenToEvents();
    _loadInitialHistory();
  }

  @override
  void dispose() {
    _eventSubscription?.cancel();
    super.dispose();
  }

  Future<void> _clearCgmState() async {
    await UserPreferences.setCgmConnected(false);
    await UserPreferences.setConnectedSensorSn(null);
  }

  void _listenToEvents() {
    _eventSubscription = CgmSdk.events.listen(
      (event) {
        setState(() {
          _hasError = false;
          _errorMessage = '';
        });

        switch (event['type']) {
          case 'glucoseData':
            final incoming = _parseBloodSugarList(event['bloodSugars']);
            if (incoming.isNotEmpty) {
              setState(() {
                _glucoseData.clear();
                _glucoseData.addAll(_mergeGlucoseReadings(incoming));
                _status = 'Received ${_glucoseData.length} glucose readings';
              });
            }
            break;
          case 'deviceInfo':
            setState(() {
              _deviceInfo = Map<String, dynamic>.from(event);
              _status = 'Device info received';
            });
            break;
          case 'connected':
            setState(() {
              _isConnected = true;
              _status = 'Sensor connected';
            });
            break;
          case 'disconnected':
            setState(() {
              _isConnected = false;
              _status = 'Sensor disconnected';
            });
            _clearCgmState();
            break;
          case 'error':
            setState(() {
              _hasError = true;
              _errorMessage = event['error']?.toString() ?? 'Unknown error';
              _status = 'Error: $_errorMessage';
            });
            break;
          default:
            setState(() {
              _status = 'Event: ${event['type']}';
            });
        }
      },
      onError: (error) {
        setState(() {
          _hasError = true;
          _errorMessage = error.toString();
          _status = 'Stream error';
        });
      },
    );
  }

  Future<void> _loadInitialHistory() async {
    final lastSn = CgmSdk.lastConnectedSn;
    if (lastSn == null) {
      setState(() {
        _status = 'No sensor SN available';
      });
      return;
    }

    try {
      final history = await CgmSdk.getHistory(lastSn, 0);
      if (history != null && history.isNotEmpty) {
        setState(() {
          _glucoseData.clear();
          _glucoseData.addAll(_mergeGlucoseReadings(history));
          _isConnected = true;
          _status = 'Loaded ${_glucoseData.length} history readings';
        });
      }
    } catch (error) {
      developer.log('History fetch error: $error', name: 'Dashboard');
      setState(() {
        _hasError = true;
        _errorMessage = 'Unable to load history: $error';
      });
    }
  }

  List<Map<String, dynamic>> _parseBloodSugarList(dynamic value) {
    if (value is! List) {
      return <Map<String, dynamic>>[];
    }
    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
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

  double? _toDouble(dynamic value) {
    if (value is int) return value.toDouble();
    if (value is double) return value;
    return double.tryParse(value?.toString() ?? '');
  }

  double? _mmolToMgDl(double? value) {
    if (value == null) return null;
    return value * 18.0182;
  }

  double? get _latestGlucoseValue {
    if (_glucoseData.isEmpty) return null;
    return _mmolToMgDl(_toDouble(_glucoseData.last['processedBloodSugar']));
  }

  Duration? _warmUpRemaining() {
    final deviceActivateTimestamp = _deviceInfo?['deviceActivateTimestamp'];
    final activatedAt = _parseTimestamp(deviceActivateTimestamp);
    if (activatedAt == null) {
      return null;
    }

    final remaining = activatedAt.add(const Duration(hours: 1)).difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  String _formatWarmUpRemaining() {
    final remaining = _warmUpRemaining();
    if (remaining == null) return 'Unknown';
    if (remaining == Duration.zero) return 'Ready';

    final totalMinutes = remaining.inMinutes;
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    if (hours == 0) {
      return '$minutes min';
    }
    return '$hours h $minutes min';
  }

  String _formatGlucoseMgDl(double? value) {
    if (value == null) return '-- mg/dL';
    return '${value.toStringAsFixed(0)} mg/dL';
  }

  String _buildConnectionStatus() {
    if (!_isConnected) {
      return 'No sensor connected';
    }
    final warmUp = _warmUpRemaining();
    if (warmUp != null && warmUp > Duration.zero) {
      return 'Warm-up remaining';
    }
    return 'Live glucose reading';
  }

  @override
  Widget build(BuildContext context) {
    final warmUp = _warmUpRemaining();
    final readingValue = _latestGlucoseValue;
    final inWarmUp = warmUp != null && warmUp > Duration.zero;
    final lastSn = CgmSdk.lastConnectedSn;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF081018), Color(0xFF111923)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Dashboard', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(
                          lastSn != null ? 'Sensor SN: $lastSn' : 'No sensor selected',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white70),
                        ),
                        const SizedBox(height: 4),
                        Text(_status, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white54)),
                      ],
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pushReplacementNamed(AppRouter.cgmConnection),
                      icon: const Icon(Icons.settings_ethernet_rounded, color: Colors.white),
                      style: IconButton.styleFrom(backgroundColor: const Color(0xFF111823), fixedSize: const Size(48, 48)),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111823),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Status', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white70)),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_buildConnectionStatus(), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
                            decoration: BoxDecoration(
                              color: _isConnected ? const Color(0xFF21D4C3) : const Color(0xFF3D5066),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(_isConnected ? 'Connected' : 'Disconnected', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_hasError)
                        Text(_errorMessage, style: const TextStyle(color: Colors.redAccent)),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111823),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Current reading', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white70)),
                      const SizedBox(height: 16),
                      Text(
                        inWarmUp ? _formatWarmUpRemaining() : _formatGlucoseMgDl(readingValue),
                        style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        inWarmUp ? 'Warm-up remaining' : (readingValue != null ? 'Latest glucose reading' : 'No reading available yet'),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  runSpacing: 14,
                  spacing: 14,
                  children: [
                    _buildMetricCard('Total readings', '${_glucoseData.length}'),
                    _buildMetricCard('Last update', _glucoseData.isNotEmpty ? _formatReadingTime(_glucoseData.last['createTime']) : '—'),
                    _buildMetricCard('Sensor status', _isConnected ? 'Online' : 'Offline'),
                  ],
                ),
                const SizedBox(height: 24),
                Text('Recent readings', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                const SizedBox(height: 14),
                if (_glucoseData.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFF101721),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: const Text('No glucose readings available yet.', style: TextStyle(color: Colors.white70)),
                  )
                else
                  Column(
                    children: _glucoseData.reversed
                        .take(8)
                        .map((reading) => _buildReadingTile(reading))
                        .toList(),
                  ),
                const SizedBox(height: 24),
                _buildPrimaryButton('Reconnect sensor', () => Navigator.of(context).pushReplacementNamed(AppRouter.cgmConnection)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCard(String label, String value) {
    return Container(
      width: (MediaQuery.of(context).size.width - 72) / 3,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF101721),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _buildReadingTile(Map<String, dynamic> reading) {
    final value = _formatGlucoseMgDl(_mmolToMgDl(_toDouble(reading['processedBloodSugar'])));
    final time = _formatReadingTime(reading['createTime']);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF101721),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(time, style: const TextStyle(color: Colors.white54, fontSize: 12)),
            ],
          ),
          Text(_glucoseTrendLabel(_toDouble(reading['processedBloodSugar'])), style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

  String _formatReadingTime(dynamic value) {
    final timestamp = _parseTimestamp(value);
    if (timestamp == null) return 'Unknown time';
    return '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
  }

  String _glucoseTrendLabel(double? value) {
    if (value == null) return 'Unknown';
    if (value < 70) return 'Low';
    if (value <= 180) return 'In range';
    return 'High';
  }

  Widget _buildPrimaryButton(String label, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF21D4C3),
          foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }
}

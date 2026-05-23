import 'dart:async';
import 'dart:developer' as developer;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../../../../app/config/env.dart';
import '../../../../app/router.dart';
import '../../../../app/storage/user_preferences.dart';
import '../../../../cgm_sdk.dart';
import '../../../dashboard/presentation/screens/dashboard_screen.dart';

enum _ConnectionMethod { scan, manual, upload }
enum _ConnectionStep { chooseMethod, connectionProgress }

class CgmConnectionScreen extends StatefulWidget {
  const CgmConnectionScreen({super.key});

  @override
  State<CgmConnectionScreen> createState() => _CgmConnectionScreenState();
}

class _CgmConnectionScreenState extends State<CgmConnectionScreen> {
  final TextEditingController _snController = TextEditingController();
  final TextEditingController _manualSnController = TextEditingController();

  _ConnectionMethod _selectedMethod = _ConnectionMethod.scan;
  _ConnectionStep _currentStep = _ConnectionStep.chooseMethod;

  bool _isScanning = false;
  bool _isConnected = false;
  bool _hasError = false;
  bool _autoConnecting = false;

  String _status = 'Ready to connect';
  String _errorMessage = '';
  String _scannerImageName = '';
  Uint8List? _scannerImageBytes;

  final List<Map<String, String>> _connectionSteps = const [
    {'title': 'Device found', 'subtitle': 'Looking for your sensor'},
    {'title': 'Device connection successful', 'subtitle': 'Establishing secure link'},
    {'title': 'Device activating', 'subtitle': 'Sensor is waking up'},
    {'title': 'Pending binding', 'subtitle': 'Finalizing the setup'},
  ];

  int _activeConnectionStep = 0;
  final List<Map<String, dynamic>> _scannedDevices = [];

  @override
  void initState() {
    super.initState();
    _listenToEvents();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bootstrapSdk();
    });
  }

  @override
  void dispose() {
    _snController.dispose();
    _manualSnController.dispose();
    super.dispose();
  }

  Future<void> _bootstrapSdk() async {
    await _initSdk();
    await _auth();
  }

  Future<void> _initSdk() async {
    try {
      setState(() {
        _status = 'Initializing SDK';
        _hasError = false;
        _errorMessage = '';
      });
      await CgmSdk.init();
      setState(() {
        _status = 'SDK initialized';
      });
    } catch (e) {
      developer.log('SDK init error: $e', name: 'CGM Connection', error: e);
      setState(() {
        _hasError = true;
        _status = 'SDK initialization failed';
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _auth() async {
    try {
      setState(() {
        _status = 'Authenticating';
        _hasError = false;
        _errorMessage = '';
      });
      final credentialPairs = [
        {'appId': '869688', 'appSecret': 'iDZ4aas4kkk9xsj84gxW45jd2a22kUaZ'},
        {'appId': '920764', 'appSecret': 'h2SrbF6lW5l6Wr6LRRLwJ6jgSrjQ2ZfF'},
        {'appId': '448636', 'appSecret': 'N7hL14ogZtWb228oE7QgV24q42OQ4BnO'},
      ];
      for (final credential in credentialPairs) {
        final success = await CgmSdk.authWithLabel('sensor', credential['appId']!, credential['appSecret']!);
        final authorized = success ? await CgmSdk.checkAuthorized() : false;
        if (success && authorized) {
          setState(() {
            _status = 'Authenticated successfully';
          });
          return;
        }
      }
      setState(() {
        _hasError = true;
        _status = 'Authentication failed';
        _errorMessage = 'Unable to authenticate the CGM SDK.';
      });
    } catch (e) {
      developer.log('Auth error: $e', name: 'CGM Connection', error: e);
      setState(() {
        _hasError = true;
        _status = 'Authentication error';
        _errorMessage = e.toString();
      });
    }
  }

  void _listenToEvents() {
    CgmSdk.events.listen((event) {
      setState(() {
        _hasError = false;
        _errorMessage = '';
      });

      switch (event['type']) {
        case 'scanResult':
          _handleScanResult(event);
          break;
        case 'connected':
          _handleConnectedEvent();
          break;
        case 'disconnected':
          _handleDisconnectEvent();
          break;
        case 'error':
          _handleEventError(event['error']?.toString() ?? 'Unknown error');
          break;
        default:
          break;
      }
    }).onError((error) {
      setState(() {
        _hasError = true;
        _status = 'Event stream error';
        _errorMessage = error.toString();
      });
    });
  }

  bool _isValidScannerDevice(String name, String address) {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      return false;
    }

    final normalized = trimmedName.toLowerCase();
    if (normalized.contains('cgm') || normalized.contains('sensor') || normalized.contains('glucose')) {
      return true;
    }

    if (trimmedName.length >= 6 && RegExp(r'^[A-Za-z0-9]+$').hasMatch(trimmedName)) {
      return true;
    }

    if (address.isNotEmpty && address.split(':').length == 6) {
      return true;
    }

    return false;
  }

  String? _extractSensorSn(String name, String address) {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      return null;
    }

    final uriMatch = RegExp(r'ble_code=([A-Za-z0-9]+)').firstMatch(trimmedName);
    if (uriMatch != null) {
      return uriMatch.group(1);
    }

    try {
      final uri = Uri.parse(trimmedName);
      final code = uri.queryParameters['ble_code'];
      if (code != null && code.trim().isNotEmpty) {
        return code.trim();
      }
    } catch (_) {
      // ignore invalid URI
    }

    if (trimmedName.length >= 6 && RegExp(r'^[A-Za-z0-9]+$').hasMatch(trimmedName)) {
      return trimmedName;
    }

    if (address.isNotEmpty && address.split(':').length == 6) {
      return address;
    }

    return null;
  }

  Widget _buildScannedDeviceTile(Map<String, dynamic> device) {
    final deviceName = device['name']?.toString() ?? 'Unknown device';
    final deviceAddress = device['address']?.toString() ?? '';
    final rssi = device['rssi']?.toString() ?? 'n/a';
    final valid = _isValidScannerDevice(deviceName, deviceAddress);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0E1620),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(deviceName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text('Address: $deviceAddress', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                const SizedBox(height: 4),
                Text('RSSI: $rssi', style: const TextStyle(color: Colors.white54, fontSize: 12)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 10),
                decoration: BoxDecoration(
                  color: valid ? const Color(0xFF21D4C3) : const Color(0xFF323B47),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(valid ? 'Scanner' : 'Ignored', style: TextStyle(color: valid ? Colors.black : Colors.white54, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 10),
              if (valid && !_autoConnecting && !_isConnected)
                TextButton(
                  onPressed: () {
                    final extractedSn = _extractSensorSn(deviceName, deviceAddress);
                    if (extractedSn != null) {
                      _connectWithSn(extractedSn);
                    }
                  },
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFF21D4C3),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Connect', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _handleScanResult(dynamic event) {
    final deviceName = event['deviceName']?.toString() ?? '';
    final deviceAddress = event['deviceAddress']?.toString() ?? '';
    final rssi = event['rssi']?.toString() ?? 'n/a';
    final device = {'name': deviceName, 'address': deviceAddress, 'rssi': rssi};
    if (!_scannedDevices.any((d) => d['address'] == deviceAddress && d['name'] == deviceName)) {
      _scannedDevices.add(device);
    }

    final extractedSn = _extractSensorSn(deviceName, deviceAddress);
    final validScanner = extractedSn != null;
    if (_selectedMethod == _ConnectionMethod.scan && !_isConnected && !_autoConnecting && validScanner) {
      _autoConnecting = true;
      _connectWithSn(extractedSn);
    }

    final statusText = validScanner ? 'Valid scanner found: $extractedSn' : 'Found device: $deviceName';
    setState(() {
      _status = statusText;
    });
  }

  void _handleConnectedEvent() {
    setState(() {
      _isConnected = true;
      _status = 'Connected to sensor';
      _activeConnectionStep = 1;
    });
    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() {
        _activeConnectionStep = 2;
        _status = 'Device activating';
      });
    });
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() {
        _activeConnectionStep = 3;
        _status = 'Pending binding';
      });
    });
    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const DashboardScreen()));
    });
  }

  void _handleDisconnectEvent() {
    setState(() {
      _isConnected = false;
      _status = 'Sensor disconnected';
    });
  }

  void _handleEventError(String message) {
    setState(() {
      _hasError = true;
      _status = 'Connection error';
      _errorMessage = message;
    });
  }

  void _setSelectedMethod(_ConnectionMethod method) {
    if (_selectedMethod == method) return;
    setState(() {
      _selectedMethod = method;
      _hasError = false;
      _errorMessage = '';
      _status = method == _ConnectionMethod.scan ? 'Ready to scan' : 'Ready to connect';
      _activeConnectionStep = 0;
      _autoConnecting = false;
      if (method != _ConnectionMethod.scan) {
        _stopScan();
      }
    });
    if (method == _ConnectionMethod.scan) {
      _startScan();
    }
  }

  Future<void> _startScan() async {
    if (_isScanning) return;
    try {
      setState(() {
        _status = 'Scanning for the sensor';
        _isScanning = true;
        _hasError = false;
        _errorMessage = '';
      });
      await CgmSdk.startScan();
    } catch (e) {
      developer.log('Scan start failed: $e', name: 'CGM Connection', error: e);
      setState(() {
        _hasError = true;
        _status = 'Scan failed';
        _errorMessage = e.toString();
        _isScanning = false;
      });
    }
  }

  Future<void> _stopScan() async {
    if (!_isScanning) return;
    try {
      await CgmSdk.stopScan();
    } catch (_) {}
    setState(() {
      _isScanning = false;
    });
  }

  Future<void> _pickScannerImage() async {
    try {
      final typeGroup = XTypeGroup(label: 'images', extensions: ['jpg', 'jpeg', 'png']);
      final file = await openFile(acceptedTypeGroups: [typeGroup]);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      setState(() {
        _scannerImageBytes = bytes;
        _scannerImageName = file.name;
        _status = 'Image selected';
      });
    } catch (e) {
      _handleEventError(e.toString());
    }
  }

  Future<void> _connectWithSn(String sn) async {
    if (sn.trim().isEmpty) {
      setState(() {
        _hasError = true;
        _errorMessage = 'Enter the sensor code before connecting.';
        _status = 'Sensor SN required';
      });
      return;
    }
    await _stopScan();
    setState(() {
      _currentStep = _ConnectionStep.connectionProgress;
      _status = 'Connecting...';
      _hasError = false;
      _errorMessage = '';
      _activeConnectionStep = 0;
    });
    try {
      final success = await CgmSdk.connect(sn.trim());
      if (!success) {
        setState(() {
          _autoConnecting = false;
          _hasError = true;
          _status = 'Connection failed';
          _errorMessage = 'Could not connect using the provided code.';
        });
        return;
      }

      await UserPreferences.setCgmConnected(true);
      await UserPreferences.setConnectedSensorSn(sn.trim());
      await _persistCgmConnection();
    } catch (e) {
      _autoConnecting = false;
      _handleEventError(e.toString());
    }
  }

  void _onManualConnectPressed() {
    final sn = _manualSnController.text.trim();
    _snController.text = sn;
    _connectWithSn(sn);
  }

  Future<void> _persistCgmConnection() async {
    try {
      final phoneNumber = await UserPreferences.getPhoneNumber();
      if (phoneNumber == null || phoneNumber.isEmpty) {
        return;
      }

      final uri = Uri.parse('${Env.apiBaseUrl}/api/users/cgm/$phoneNumber/connect');
      await http.post(uri, headers: const {'Content-Type': 'application/json'});
    } catch (_) {
      // Ignore backend persistence failures; local state is enough for routing.
    }
  }

  Widget _buildScanActionButton() {
    return _buildPrimaryButton(
      _isScanning ? 'Stop scan' : 'Start scan',
      _isScanning ? _stopScan : _startScan,
    );
  }

  Widget _buildConnectionMethodButton(_ConnectionMethod method, String label, IconData icon) {
    final selected = _selectedMethod == method;
    return Expanded(
      child: GestureDetector(
        onTap: () => _setSelectedMethod(method),
        child: Container(
          height: 104,
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF141D2A) : const Color(0xFF10151E),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? const Color(0xFF21D4C3) : Colors.transparent, width: 1.5),
          ),
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: selected ? const Color(0xFF21D4C3) : Colors.white70, size: 26),
              Text(label, style: TextStyle(color: selected ? Colors.white : Colors.white54, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScanPage() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 340,
          decoration: BoxDecoration(
            color: const Color(0xFF111823),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white12),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [const Color(0xFF141E2B), const Color(0xFF101720)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ),
              Center(
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white38, width: 1.5),
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              ),
              Positioned(
                left: 28,
                top: 32,
                child: Text('Please Scan the QR', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
              ),
              Positioned(
                left: 28,
                bottom: 28,
                right: 28,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Let’s Scan A QR Code', style: TextStyle(color: Colors.white70, fontSize: 14)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(Icons.circle, color: _isScanning ? const Color(0xFF21D4C3) : Colors.white24, size: 10),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _isScanning ? 'Camera active. Searching for the sensor QR.' : 'Tap Scan to activate the camera.',
                            style: TextStyle(color: Colors.white54, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _buildScanActionButton(),
        const SizedBox(height: 16),
        if (_scannedDevices.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF111823),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Scanned devices', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                ..._scannedDevices.map(_buildScannedDeviceTile),
              ],
            ),
          ),
        if (_scannedDevices.isNotEmpty) const SizedBox(height: 20),
        _buildBottomActionRow(),
      ],
    );
  }

  Widget _buildManualPage() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: const Color(0xFF111823), borderRadius: BorderRadius.circular(28), border: Border.all(color: Colors.white12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Enter the code', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Text('The connection code is located below the QR code at the bottom of the needle aid.', style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.5)),
              const SizedBox(height: 22),
              TextField(
                controller: _manualSnController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFF0D131C),
                  hintText: 'Enter the code',
                  hintStyle: TextStyle(color: Colors.white38),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                ),
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _onManualConnectPressed(),
              ),
              const SizedBox(height: 18),
              _buildPrimaryButton('Connect', _onManualConnectPressed),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _buildBottomActionRow(),
      ],
    );
  }

  Widget _buildUploadPage() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 260,
          decoration: BoxDecoration(color: const Color(0xFF111823), borderRadius: BorderRadius.circular(28), border: Border.all(color: Colors.white12)),
          child: Center(
            child: _scannerImageBytes == null
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.photo_library_outlined, size: 42, color: Colors.white38),
                      const SizedBox(height: 14),
                      Text('Upload your scanner image', style: TextStyle(color: Colors.white70)),
                    ],
                  )
                : ClipRRect(borderRadius: BorderRadius.circular(20), child: Image.memory(_scannerImageBytes!, width: 240, fit: BoxFit.cover)),
          ),
        ),
        const SizedBox(height: 18),
        _buildPrimaryButton(_scannerImageBytes == null ? 'Select picture' : 'Replace picture', _pickScannerImage),
        if (_scannerImageBytes != null) ...[
          const SizedBox(height: 14),
          Text(_scannerImageName, style: TextStyle(color: Colors.white70)),
        ],
        const SizedBox(height: 20),
        _buildBottomActionRow(),
      ],
    );
  }

  Widget _buildBottomActionRow() {
    return Row(
      children: [
        _buildConnectionMethodButton(_ConnectionMethod.scan, 'Scan QR', Icons.qr_code_scanner),
        const SizedBox(width: 12),
        _buildConnectionMethodButton(_ConnectionMethod.manual, 'Manual', Icons.keyboard_alt_outlined),
        const SizedBox(width: 12),
        _buildConnectionMethodButton(_ConnectionMethod.upload, 'Upload', Icons.photo_library_outlined),
      ],
    );
  }

  Widget _buildPrimaryButton(String label, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF000000),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _buildConnectionProgressPage() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: const Color(0xFF111823), borderRadius: BorderRadius.circular(28), border: Border.all(color: Colors.white12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.usb_rounded, color: const Color(0xFF21D4C3), size: 24),
                  const SizedBox(width: 12),
                  Text('Connecting sensor', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 14),
              Text('Your CGM is now connecting. Keep the sensor nearby and do not close the app.', style: TextStyle(color: Colors.white70, height: 1.5)),
              const SizedBox(height: 18),
              ...List.generate(_connectionSteps.length, (index) {
                final step = _connectionSteps[index];
                final completed = _activeConnectionStep > index;
                final active = _activeConnectionStep == index;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: completed ? const Color(0xFF21D4C3) : active ? const Color(0xFF7AE582) : const Color(0xFF1B2330),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(completed ? Icons.check : active ? Icons.autorenew : Icons.radio_button_unchecked, color: Colors.black, size: 18),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(step['title']!, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text(step['subtitle']!, style: TextStyle(color: Colors.white54, fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
              if (_hasError)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(_errorMessage, style: const TextStyle(color: Colors.redAccent)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        if (_isConnected)
          _buildPrimaryButton('Continue to dashboard', () => Navigator.of(context).pushReplacementNamed(AppRouter.dashboard)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final headerTitle = _currentStep == _ConnectionStep.chooseMethod
        ? (_selectedMethod == _ConnectionMethod.scan ? 'Please Scan the QR' : _selectedMethod == _ConnectionMethod.manual ? 'Enter the code' : 'Upload image')
        : 'Connecting sensor';

    return Scaffold(
      backgroundColor: const Color(0xFF090F17),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(headerTitle, style: const TextStyle(color: Colors.white)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_currentStep == _ConnectionStep.chooseMethod) ...[
                if (_selectedMethod == _ConnectionMethod.scan) _buildScanPage(),
                if (_selectedMethod == _ConnectionMethod.manual) _buildManualPage(),
                if (_selectedMethod == _ConnectionMethod.upload) _buildUploadPage(),
              ] else ...[
                _buildConnectionProgressPage(),
              ],
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: const Color(0xFF101822), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Status', style: TextStyle(color: Colors.white54, fontSize: 12)),
                    const SizedBox(height: 8),
                    Text(_status, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    if (_hasError) ...[
                      const SizedBox(height: 8),
                      Text(_errorMessage, style: const TextStyle(color: Colors.redAccent)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

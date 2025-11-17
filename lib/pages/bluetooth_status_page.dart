import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:permission_handler/permission_handler.dart';

class BluetoothStatusPage extends StatefulWidget {
  const BluetoothStatusPage({super.key}); 

  @override
  State<BluetoothStatusPage> createState() => _BluetoothStatusPageState();
}

class _BluetoothStatusPageState extends State<BluetoothStatusPage> with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _scanController;
  late Animation<double> _pulseAnimation; 
  late Animation<double> _rotationAnimation;
  
  final DatabaseReference _databaseRef = FirebaseDatabase.instance.ref();
  
  bool _isConnected = false;
  bool _isScanning = false;
  bool _bluetoothEnabled = false;
  String _connectedDeviceName = '';
  String _connectedDeviceId = '';
  
  List<BluetoothDevice> _scanResults = [];
  BluetoothConnection? _connection;
  StreamSubscription? _discoverySubscription;
  
  final FlutterBluetoothSerial _bluetooth = FlutterBluetoothSerial.instance;

  @override
  void initState() {
    super.initState();
    
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
    
    _scanController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    
    _rotationAnimation = Tween<double>(begin: 0, end: 2 * 3.14159).animate(
      CurvedAnimation(parent: _scanController, curve: Curves.linear),
    );

    _checkBluetoothState();
    _requestPermissions();
    _loadSavedConnection();
  }

  Future<void> _requestPermissions() async {
    if (await Permission.bluetoothScan.isDenied) {
      await Permission.bluetoothScan.request();
    }
    if (await Permission.bluetoothConnect.isDenied) {
      await Permission.bluetoothConnect.request();
    }
    if (await Permission.location.isDenied) {
      await Permission.location.request();
    }
  }

  Future<void> _checkBluetoothState() async {
    try {
      bool? isEnabled = await _bluetooth.isEnabled;
      if (mounted) {
        setState(() {
          _bluetoothEnabled = isEnabled ?? false;
        });
      }
      
      _bluetooth.onStateChanged().listen((state) {
        if (mounted) {
          setState(() {
            _bluetoothEnabled = state == BluetoothState.STATE_ON;
          });
        }
      });
    } catch (e) {
      debugPrint('Error checking Bluetooth state: $e');
    }
  }

  Future<void> _loadSavedConnection() async {
    try {
      final snapshot = await _databaseRef.child('smartHelmet/bluetooth').get();
      
      if (snapshot.exists && mounted) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        final wasConnected = data['connected'] as bool? ?? false;
        
        if (wasConnected) {
          setState(() {
            _connectedDeviceName = data['deviceName'] as String? ?? '';
            _connectedDeviceId = data['deviceId'] as String? ?? '';
          });
          
          debugPrint('Previous connection found: $_connectedDeviceName');
        }
      }
    } catch (e) {
      debugPrint('Error loading saved connection: $e');
    }
  }

  Future<void> _startScan() async {
    if (!_bluetoothEnabled) {
      _showBluetoothDisabledDialog();
      return;
    }

    setState(() {
      _isScanning = true;
      _scanResults.clear();
    });
    
    _scanController.repeat();
    
    try {
      debugPrint('🔍 Starting Bluetooth scan...');
      
      List<BluetoothDevice> bondedDevices = await _bluetooth.getBondedDevices();
      
      if (mounted) {
        setState(() {
          _scanResults = bondedDevices;
          debugPrint('✅ Found ${bondedDevices.length} paired devices');
          for (var device in bondedDevices) {
            debugPrint('  📱 ${device.name ?? "Unknown"} (${device.address}) - ${device.type}');
          }
        });
      }

      _discoverySubscription?.cancel();
      _discoverySubscription = _bluetooth.startDiscovery().listen(
        (result) {
          if (mounted) {
            setState(() {
              if (!_scanResults.any((d) => d.address == result.device.address)) {
                _scanResults.add(result.device);
                debugPrint('🆕 Discovered: ${result.device.name ?? "Unknown"} (${result.device.address})');
              }
            });
          }
        },
        onDone: () {
          debugPrint('🏁 Discovery completed');
          if (mounted) {
            _stopScan();
          }
        },
        onError: (error) {
          debugPrint('❌ Discovery error: $error');
          if (mounted) {
            _stopScan();
          }
        },
      );

      Future.delayed(const Duration(seconds: 15), () {
        if (mounted && _isScanning) {
          _stopScan();
        }
      });

    } catch (e) {
      debugPrint('❌ Error starting scan: $e');
      _stopScan();
      _showErrorDialog('Failed to scan for devices.\n\nError: ${e.toString()}');
    }
  }

  Future<void> _stopScan() async {
    try {
      await _bluetooth.cancelDiscovery();
      _discoverySubscription?.cancel();
      debugPrint('⏹️ Scan stopped');
      
      if (mounted) {
        setState(() {
          _isScanning = false;
        });
        _scanController.stop();
        _scanController.reset();
      }
    } catch (e) {
      debugPrint('Error stopping scan: $e');
      if (mounted) {
        setState(() {
          _isScanning = false;
        });
      }
    }
  }

  Future<void> _connectToDevice(BluetoothDevice device) async {
    await _stopScan();
    
    setState(() {
      _isScanning = false;
    });
    _scanController.stop();

    try {
      debugPrint('🔗 Attempting to connect to: ${device.name ?? "Unknown"} (${device.address})');
      
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => PopScope(
            canPop: false,
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Color(0xFF5E72E4)),
                    SizedBox(height: 16),
                    Text('Connecting...', style: TextStyle(fontSize: 16)),
                    SizedBox(height: 8),
                    Text('Please wait', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
            ),
          ),
        );
      }

      BluetoothConnection connection = await BluetoothConnection.toAddress(device.address)
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              throw TimeoutException('Connection timed out');
            },
          );
      
      debugPrint('✅ Connected successfully to ${device.name ?? "Unknown"}!');
      
      await _connection?.close();
      _connection = connection;
      
      if (mounted) {
        setState(() {
          _isConnected = true;
          _connectedDeviceName = device.name ?? device.address;
          _connectedDeviceId = device.address;
        });
      }
      
      await _updateFirebase();

      if (mounted) Navigator.pop(context);

      connection.input?.listen(
        (data) {
          debugPrint('📥 Received data: $data');
        },
        onDone: () {
          debugPrint('🔌 Device disconnected');
          if (mounted) {
            setState(() {
              _isConnected = false;
              _connectedDeviceName = '';
              _connectedDeviceId = '';
            });
            _updateFirebase();
            
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Row(
                  children: [
                    Icon(Icons.bluetooth_disabled, color: Colors.white),
                    SizedBox(width: 12),
                    Text('Device disconnected'),
                  ],
                ),
                backgroundColor: Colors.orange,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            );
          }
        },
        onError: (error) {
          debugPrint('❌ Connection error: $error');
        },
      );

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => BluetoothConnectedPage(
              deviceName: _connectedDeviceName,
              onContinue: () {
                Navigator.pushReplacementNamed(context, '/songs');
              },
            ),
          ),
        );
      }

    } on TimeoutException catch (e) {
      debugPrint('⏱️ Connection timeout: $e');
      if (mounted) Navigator.pop(context);
      
      _showErrorDialog(
        'Connection timed out.\n\nPlease make sure:\n'
        '1. The device is turned on\n'
        '2. The device is in pairing mode\n'
        '3. You are close to the device\n'
        '4. Try pairing in phone Settings first'
      );
    } catch (e) {
      debugPrint('❌ Error connecting to device: $e');
      if (mounted) Navigator.pop(context);
      
      String errorMessage = 'Failed to connect to ${device.name ?? "device"}.\n\n';
      
      if (e.toString().toLowerCase().contains('timeout')) {
        errorMessage += 'Connection timed out.\n\nPlease make sure the device is turned on and nearby.';
      } else if (e.toString().toLowerCase().contains('already')) {
        errorMessage += 'Device is already connected or in use.';
      } else if (e.toString().toLowerCase().contains('permission')) {
        errorMessage += 'Bluetooth permission denied.\n\nPlease enable Bluetooth permissions in Settings.';
      } else {
        errorMessage += 'Please try:\n'
            '1. Turn the device off and on\n'
            '2. Pair in phone Settings first\n'
            '3. Make sure device is in pairing mode\n'
            '4. Try again';
      }
      
      _showErrorDialog(errorMessage);
    }
  }

  Future<void> _disconnectDevice() async {
    try {
      debugPrint('🔌 Disconnecting from device...');
      
      await _connection?.close();
      _connection = null;
      
      if (mounted) {
        setState(() {
          _isConnected = false;
          _connectedDeviceName = '';
          _connectedDeviceId = '';
        });
      }
      
      await _updateFirebase();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Text('Device disconnected successfully'),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
      
      debugPrint('✅ Disconnected successfully');
    } catch (e) {
      debugPrint('❌ Error disconnecting: $e');
    }
  }

  Future<void> _updateFirebase() async {
    try {
      await _databaseRef.child('smartHelmet/bluetooth').set({
        'connected': _isConnected,
        'deviceName': _connectedDeviceName,
        'deviceId': _connectedDeviceId,
        'timestamp': DateTime.now().toIso8601String(),
      });
      debugPrint('📤 Firebase updated: connected=$_isConnected, device=$_connectedDeviceName');
    } catch (e) {
      debugPrint('❌ Error updating Firebase: $e');
    }
  }

  void _showBluetoothDisabledDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.bluetooth_disabled, color: Colors.red),
            SizedBox(width: 12),
            Text('Bluetooth Disabled'),
          ],
        ),
        content: const Text('Please enable Bluetooth to scan for devices.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await _bluetooth.requestEnable();
              } catch (e) {
                debugPrint('Error turning on Bluetooth: $e');
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5E72E4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Enable'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red),
            SizedBox(width: 12),
            Text('Error'),
          ],
        ),
        content: Text(message),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5E72E4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showDisconnectDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.bluetooth_disabled, color: Colors.orange),
            SizedBox(width: 12),
            Text('Disconnect Device'),
          ],
        ),
        content: Text('Are you sure you want to disconnect from $_connectedDeviceName?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _disconnectDevice();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _scanController.dispose();
    _discoverySubscription?.cancel();
    _connection?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _buildConnectionStatus(),
                    const SizedBox(height: 30),
                    if (_isScanning || _scanResults.isNotEmpty)
                      _buildAvailableDevices(),
                    if (!_isScanning && _scanResults.isEmpty && !_isConnected)
                      _buildScanPrompt(),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF5E72E4),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF5E72E4).withValues(alpha: 0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bluetooth Status',
                  style: TextStyle(
                    color: const Color(0xFF2D3748),
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Connect your helmet',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          if (!_isScanning && !_isConnected)
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF5E72E4), Color(0xFF825EE4)],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF5E72E4).withValues(alpha: 0.4),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: _startScan,
                icon: const Icon(Icons.radar_rounded, size: 20),
                label: const Text('Scan'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildConnectionStatus() {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.grey[200]!, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          ScaleTransition(
            scale: _isConnected ? _pulseAnimation : const AlwaysStoppedAnimation(1.0),
            child: Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                gradient: _isConnected 
                    ? const LinearGradient(
                        colors: [Color(0xFF5E72E4), Color(0xFF825EE4)],
                      )
                    : LinearGradient(
                        colors: [Colors.grey[300]!, Colors.grey[400]!],
                      ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (_isConnected ? const Color(0xFF5E72E4) : Colors.grey).withValues(alpha: 0.3),
                    blurRadius: 30,
                    spreadRadius: 10,
                  ),
                ],
              ),
              child: Icon(
                _isConnected ? Icons.bluetooth_connected_rounded : Icons.bluetooth_disabled_rounded,
                size: 80,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            _isConnected ? 'Connected' : 'Disconnected',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: _isConnected ? const Color(0xFF5E72E4) : Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          if (_isConnected)
            Text(
              _connectedDeviceName,
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            )
          else
            Text(
              'No device connected',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[500],
              ),
            ),
          const SizedBox(height: 30),
          if (_isConnected)
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Colors.red, Colors.deepOrange],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.withValues(alpha: 0.4),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: _showDisconnectDialog,
                icon: const Icon(Icons.bluetooth_disabled, size: 24),
                label: const Text(
                  'Disconnect Device',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            )
          else if (!_isScanning)
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF5E72E4), Color(0xFF825EE4)],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF5E72E4).withValues(alpha: 0.4),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: _startScan,
                icon: const Icon(Icons.radar_rounded, size: 24),
                label: const Text(
                  'Scan for Devices',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAvailableDevices() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[200]!, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text(
                  'Available Devices',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D3748),
                  ),
                ),
              ),
              if (_isScanning)
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation(Color(0xFF5E72E4)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          if (_isScanning && _scanResults.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Column(
                  children: [
                    RotationTransition(
                      turns: _rotationAnimation,
                      child: const Icon(
                        Icons.radar_rounded,
                        size: 64,
                        color: Color(0xFF5E72E4),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Scanning for devices...',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (_scanResults.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Text(
                  'No devices found',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 16,
                  ),
                ),
              ),
            )
          else
            ..._scanResults.map((device) => _buildDeviceItem(device)),
        ],
      ),
    );
  }

  Widget _buildDeviceItem(BluetoothDevice device) {
    final deviceName = device.name ?? 'Unknown Device';
    final isBonded = device.isBonded;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFF7FAFC),
            Color(0xFFEDF2F7),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF5E72E4), Color(0xFF825EE4)],
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF5E72E4).withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(Icons.bluetooth_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  deviceName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D3748),
                    fontSize: 16,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      isBonded ? Icons.link : Icons.link_off,
                      size: 16,
                      color: isBonded ? Colors.green : Colors.grey,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        isBonded ? 'Paired' : 'Not Paired',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF5E72E4), Color(0xFF825EE4)],
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF5E72E4).withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: () => _connectToDevice(device),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                foregroundColor: Colors.white,
                elevation: 0,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              child: const Text('Connect', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScanPrompt() {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[200]!, width: 2),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF5E72E4).withValues(alpha: 0.1),
                  const Color(0xFF825EE4).withValues(alpha: 0.1),
                ],
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.bluetooth_searching_rounded,
              size: 80,
              color: Color(0xFF5E72E4),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'No Devices Found',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D3748),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Tap the scan button to search for\navailable Smart Helmet devices',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey[600],
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

// Bluetooth Connected Success Page
class BluetoothConnectedPage extends StatefulWidget {
  final String deviceName;
  final VoidCallback onContinue;

  const BluetoothConnectedPage({
    super.key,
    required this.deviceName,
    required this.onContinue,
  });

  @override
  State<BluetoothConnectedPage> createState() => _BluetoothConnectedPageState();
}

class _BluetoothConnectedPageState extends State<BluetoothConnectedPage> 
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.elasticOut,
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeIn,
      ),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF5E72E4),
              Color(0xFF825EE4),
              Color(0xFFA05EE4),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(context).size.height - 
                    MediaQuery.of(context).padding.top - 
                    MediaQuery.of(context).padding.bottom,
              ),
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ScaleTransition(
                      scale: _scaleAnimation,
                      child: Container(
                        padding: const EdgeInsets.all(40),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 30,
                              spreadRadius: 10,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.check_circle_rounded,
                          size: 120,
                          color: Colors.green,
                        ),
                      ),
                    ),
                    const SizedBox(height: 50),
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: Column(
                        children: [
                          const Text(
                            'Successfully Connected!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                                width: 2,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.bluetooth_connected_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                                const SizedBox(width: 12),
                                Flexible(
                                  child: Text(
                                    widget.deviceName,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 30),
                          Text(
                            'You are now connected to your\nSmart Helmet device',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.white.withValues(alpha: 0.9),
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 60),
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: ElevatedButton.icon(
                          onPressed: widget.onContinue,
                          icon: const Icon(Icons.music_note_rounded, size: 24),
                          label: const Text(
                            'Go to Your Playlist',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF5E72E4),
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            elevation: 0,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                      label: const Text(
                        'Back to Bluetooth Settings',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
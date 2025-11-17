import 'package:flutter/material.dart';
import 'dart:math';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class AccidentDetectionPage extends StatefulWidget {
  const AccidentDetectionPage({super.key});
  @override
  State<AccidentDetectionPage> createState() => _AccidentDetectionPageState();
}

class _AccidentDetectionPageState extends State<AccidentDetectionPage> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _rotationAnimation;
  
  final DatabaseReference _databaseRef = FirebaseDatabase.instance.ref();
  
  bool _accidentDetected = false;
  double _accelerometerValue = 0.0;
  double _gyroscopeValue = 0.0;
  bool _helmetWorn = false;
  String _currentLocation = 'Unknown Location';
  DateTime? _accidentTime;
  Future<bool> _autoCallEmergency() async {
  const emergencyNumber = "+94771234567"; // Change this to real emergency contact

  final Uri launchUri = Uri(
    scheme: 'tel',
    path: emergencyNumber,
  );

  try {
    bool launched = await launchUrl(
      launchUri,
      mode: LaunchMode.externalApplication,
    );

    debugPrint("Auto-call launched: $launched");

    return launched; // true if call started successfully
  } catch (e) {
    debugPrint("Auto-call error: $e");
    return false;
  }
}

  // Helper method to check if all systems are normal
  bool get _isSystemNormal {
    bool accelerometerSafe = _accelerometerValue.abs() <= 4.0;
    bool gyroscopeSafe = _gyroscopeValue >= -500 && _gyroscopeValue <= 500;
    return accelerometerSafe && gyroscopeSafe;
  }
  
  final List<AccidentRecord> _accidentHistory = [];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
    _rotationAnimation = Tween<double>(begin: 0, end: 2 * pi).animate(_animationController);
    
    _listenToFirebaseData();
  }
  void _showManualCallDialog() {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      return AlertDialog(
        title: Text("Emergency Call Failed"),
        content: Text(
            "An accident was detected, but the emergency call could not be placed.\n\nPlease call immediately."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(context);
              await _makePhoneCall("+94771234567"); // Manual call
            },
            child: Text("CALL NOW"),
          ),
        ],
      );
    },
  );
}

  void _listenToFirebaseData() {
    // Listen to accelerometer data
    _databaseRef.child('smartHelmet/accelerometer').onValue.listen((event) {
      if (event.snapshot.value != null && mounted) {
        setState(() {
          _accelerometerValue = double.tryParse(event.snapshot.value.toString()) ?? 0.0;
        });
      }
    });

    // Listen to gyroscope data
    _databaseRef.child('smartHelmet/gyroscope').onValue.listen((event) {
      if (event.snapshot.value != null && mounted) {
        setState(() {
          _gyroscopeValue = double.tryParse(event.snapshot.value.toString()) ?? 0.0;
        });
      }
    });

    // Listen to helmet worn status
    _databaseRef.child('smartHelmet/helmetWorn').onValue.listen((event) {
      if (event.snapshot.value != null && mounted) {
        setState(() {
          _helmetWorn = event.snapshot.value.toString().toLowerCase() == 'true';
        });
      }
    });

    // Listen to accident detection
    _databaseRef.child('smartHelmet/accidentDetected').onValue.listen((event) async {
  if (event.snapshot.value != null && mounted) {
    bool detected = event.snapshot.value as bool? ?? false;

    setState(() {
      _accidentDetected = detected;
      if (detected) _accidentTime = DateTime.now();
    });

    if (detected) {
      // 🚨 Accident detected → Try auto call
      bool success = await _autoCallEmergency();

      // ❌ Auto-call failed → Ask driver to call manually
      if (!success && mounted) {
        _showManualCallDialog();
      }
    }
  }
});


    // Listen to location
    _databaseRef.child('smartHelmet/location').onValue.listen((event) {
      if (event.snapshot.value != null && mounted) {
        setState(() {
          _currentLocation = event.snapshot.value.toString();
        });
      }
    });

    // Listen to incident history
    _databaseRef.child('smartHelmet/incidents').onValue.listen((event) {
      if (event.snapshot.value != null && mounted) {
        final data = (event.snapshot.value ?? {}) as Map<dynamic, dynamic>;
        setState(() {
          _accidentHistory.clear();
          data.forEach((key, value) {
            _accidentHistory.add(AccidentRecord(
              timestamp: DateTime.parse(value['timestamp']),
              location: value['location'] ?? 'Unknown',
              impactForce: double.tryParse(value['impactForce'].toString()) ?? 0.0,
            ));
          });
          // Sort by timestamp descending
          _accidentHistory.sort((a, b) => b.timestamp.compareTo(a.timestamp));
        });
      }
    });
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    try {
      // Remove all spaces, dashes, and parentheses from phone number
      String cleanNumber = phoneNumber.replaceAll(RegExp(r'[\s\-\(\)]'), '');
      
      final Uri launchUri = Uri(
        scheme: 'tel',
        path: cleanNumber,
      );
      
      debugPrint('Attempting to call: $cleanNumber');
      debugPrint('URI: $launchUri');
      
      // Try to launch with different modes
      bool launched = false;
      
      try {
        // Try external application mode first (works best for phone calls)
        launched = await launchUrl(
          launchUri,
          mode: LaunchMode.externalApplication,
        );
        debugPrint('Call launched with externalApplication: $launched');
      } catch (e) {
        debugPrint('ExternalApplication mode failed: $e');
        
        // Fallback to platformDefault
        try {
          launched = await launchUrl(
            launchUri,
            mode: LaunchMode.platformDefault,
          );
          debugPrint('Call launched with platformDefault: $launched');
        } catch (e2) {
          debugPrint('PlatformDefault mode failed: $e2');
        }
      }
      
      if (launched) {
        debugPrint('✅ Call launched successfully');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.phone, color: Colors.white),
                  SizedBox(width: 12),
                  Text('Calling $cleanNumber...'),
                ],
              ),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              duration: Duration(seconds: 2),
            ),
          );
        }
      } else {
        debugPrint('❌ Failed to launch call');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not open phone dialer. Please call $cleanNumber manually.'),
              backgroundColor: Colors.orange,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              action: SnackBarAction(
                label: 'OK',
                textColor: Colors.white,
                onPressed: () {},
              ),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('❌ Error making phone call: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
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
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFf093fb),
              Color(0xFFf5576c),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      _buildStatusCard(),
                      const SizedBox(height: 20),
                      _buildSensorsCard(),
                      const SizedBox(height: 20),
                      _buildEmergencyContacts(),
                      const SizedBox(height: 20),
                      _buildAccidentHistory(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 10,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFFf5576c)),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Accident Detection',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Real-time collision monitoring',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _rotationAnimation,
            builder: (context, child) {
              return Transform.rotate(
                angle: _rotationAnimation.value,
                child: Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _accidentDetected 
                          ? [Colors.red, Colors.deepOrange]
                          : _isSystemNormal
                              ? [Colors.green, Colors.lightGreen]
                              : [Colors.orange, Colors.deepOrange],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (_accidentDetected 
                            ? Colors.red 
                            : _isSystemNormal 
                                ? Colors.green 
                                : Colors.orange).withValues(alpha: 0.4),
                        blurRadius: 30,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                  child: Icon(
                    _accidentDetected 
                        ? Icons.warning_amber_rounded 
                        : _isSystemNormal 
                            ? Icons.shield_rounded 
                            : Icons.error_outline_rounded,
                    size: 80,
                    color: Colors.white,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            _accidentDetected 
                ? 'ACCIDENT DETECTED!' 
                : _isSystemNormal 
                    ? 'All Systems Normal' 
                    : 'System Abnormal',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: _accidentDetected 
                  ? Colors.red 
                  : _isSystemNormal 
                      ? Colors.green 
                      : Colors.red,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _accidentDetected 
                ? 'Emergency services have been notified'
                : _isSystemNormal
                    ? 'Monitoring active - No incidents detected'
                    : 'Sensor readings out of safe range',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 24),
          if (_accidentDetected && _accidentTime != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.red[200]!),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(Icons.access_time_rounded, color: Colors.red, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Detected: ${_formatDateTime(_accidentTime!)}',
                        style: TextStyle(
                          color: Colors.red[900],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.location_on_rounded, color: Colors.red, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _currentLocation,
                          style: TextStyle(
                            color: Colors.red[900],
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSensorsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Sensor Status',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D3748),
                ),
              ),
              Icon(Icons.sensors_rounded, color: Color(0xFFf5576c)),
            ],
          ),
          const SizedBox(height: 20),
          _buildSensorItem(
            'Accelerometer', 
            _accelerometerValue, 
            Icons.speed_rounded,
            isAccelerometer: true,
          ),
          const SizedBox(height: 12),
          _buildSensorItem(
            'Gyroscope', 
            _gyroscopeValue, 
            Icons.rotate_right_rounded,
            isAccelerometer: false,
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFFf093fb).withValues(alpha: 0.1),
                  Color(0xFFf5576c).withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Color(0xFFf5576c).withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.flash_on_rounded, color: Color(0xFFf5576c)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Impact Threshold',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2D3748),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Sensitivity: High (15G)',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _helmetWorn ? Colors.green : Colors.grey,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _helmetWorn ? 'Active' : 'Deactive',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSensorItem(String name, double value, IconData icon, {required bool isAccelerometer}) {
    bool isSafe;
    Color valueColor;
    
    if (isAccelerometer) {
      isSafe = value.abs() <= 4.0;
      valueColor = isSafe ? Colors.green : Colors.red;
    } else {
      isSafe = value >= -500 && value <= 500;
      valueColor = isSafe ? Colors.green : Colors.red;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color(0xFFF7FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFf093fb), Color(0xFFf5576c)],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xFF2D3748),
                fontSize: 15,
              ),
            ),
          ),
          Text(
            '${value.toStringAsFixed(2)}${isAccelerometer ? 'g' : '°/s'}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: valueColor,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyContacts() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Emergency Contacts',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D3748),
                ),
              ),
              Icon(Icons.contact_phone_rounded, color: Color(0xFFf5576c)),
            ],
          ),
          const SizedBox(height: 16),
          _buildContactItem('Emergency Services', '119', Icons.local_hospital_rounded),
          const SizedBox(height: 12),
          _buildContactItem('Family Member', '+94771234567', Icons.person_rounded),
          const SizedBox(height: 12),
          _buildContactItem('Police', '119', Icons.local_police_rounded),
        ],
      ),
    );
  }

  Widget _buildContactItem(String name, String number, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Color(0xFFF7FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFf093fb), Color(0xFFf5576c)],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2D3748),
                    fontSize: 14,
                  ),
                ),
                Text(
                  number,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.green, Colors.lightGreen],
              ),
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: Colors.green.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: IconButton(
              onPressed: () {
                debugPrint('Calling $number');
                _makePhoneCall(number);
              },
              icon: Icon(Icons.phone_rounded, color: Colors.white),
              tooltip: 'Call $name',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccidentHistory() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Incident History',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D3748),
                ),
              ),
              Icon(Icons.history_rounded, color: Color(0xFFf5576c)),
            ],
          ),
          const SizedBox(height: 16),
          _accidentHistory.isEmpty
              ? Container(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(
                        Icons.check_circle_outline_rounded,
                        size: 64,
                        color: Colors.green,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No Incidents Recorded',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Your driver has a clean safety record',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: _accidentHistory
                      .map((record) => _buildHistoryItem(record))
                      .toList(),
                ),
        ],
      ),
    );
  }

  Widget _buildHistoryItem(AccidentRecord record) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red[200]!),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.red,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.warning_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.location,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2D3748),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatDateTime(record.timestamp),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: Colors.grey[400]),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return DateFormat('dd/MM/yyyy HH:mm').format(dateTime);
  }
}

class AccidentRecord {
  final DateTime timestamp;
  final String location;
  final double impactForce;

  AccidentRecord({
    required this.timestamp,
    required this.location,
    required this.impactForce,
  });
}
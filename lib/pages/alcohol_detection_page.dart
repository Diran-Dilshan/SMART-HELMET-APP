import 'package:flutter/material.dart';
import 'dart:math';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';

class AlcoholDetectionPage extends StatefulWidget {
  const AlcoholDetectionPage({super.key}); 

  @override
  State<AlcoholDetectionPage> createState() => _AlcoholDetectionPageState();
}

class _AlcoholDetectionPageState extends State<AlcoholDetectionPage> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  final DatabaseReference _databaseRef = FirebaseDatabase.instance
    .ref('SmartHelmet'); // Point directly to your node


  
  double _alcoholLevel = 0.0; // Calculated BAC percentage
  double _environmentAlcoholLevel = 0.02; // Default 2% (can be changed)
  double _userAlcoholValue = 0.0; // Raw sensor value from Firebase
  bool _isSafe = true;
  String _status = 'Safe to Drive';
  DateTime? _lastMeasurementTime;
  String _currentLocation = 'Unknown Location';
  
  Map<String, List<AlcoholReading>> _groupedReadings = {};
  int _totalTests = 0;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);
    
    _listenToFirebaseData();
  }

  void _listenToFirebaseData() {
    // Listen to alcohol sensor value
    _databaseRef.child('smartHelmet/alcoholSensor').onValue.listen((event) {
      if (event.snapshot.value != null) {
        setState(() {
          _userAlcoholValue = double.tryParse(event.snapshot.value.toString()) ?? 0.0;
          _calculateAlcoholLevel();
        });
      }
    });

    // Listen to environment alcohol level (optional - can be set from backend)
    _databaseRef.child('smartHelmet/environmentAlcoholLevel').onValue.listen((event) {
      if (event.snapshot.value != null) {
        setState(() {
          _environmentAlcoholLevel = double.tryParse(event.snapshot.value.toString()) ?? 0.02;
          _calculateAlcoholLevel();
        });
      }
    });

    // Listen to last measurement time
    _databaseRef.child('smartHelmet/lastMeasurementTime').onValue.listen((event) {
      if (event.snapshot.value != null) {
        setState(() {
          _lastMeasurementTime = DateTime.parse(event.snapshot.value.toString());
        });
      }
    });

    // Listen to location
    _databaseRef.child('smartHelmet/location').onValue.listen((event) {
      if (event.snapshot.value != null) {
        setState(() {
          _currentLocation = event.snapshot.value.toString();
        });
      }
    });

    // Listen to alcohol readings history
    _databaseRef.child('smartHelmet/alcoholReadings').onValue.listen((event) {
      if (event.snapshot.value != null) {
        final data = (event.snapshot.value ?? {}) as Map<dynamic, dynamic>;

        List<AlcoholReading> readings = [];
        
        data.forEach((key, value) {
          readings.add(AlcoholReading(
            timestamp: DateTime.parse(value['timestamp']),
            sensorValue: double.tryParse(value['sensorValue'].toString()) ?? 0.0,
            environmentLevel: double.tryParse(value['environmentLevel'].toString()) ?? 0.02,
            location: value['location'] ?? 'Unknown',
          ));
        });

        setState(() {
          _totalTests = readings.length;
          _groupReadingsByDate(readings);
        });
      }
    });
  }

  void _calculateAlcoholLevel() {
    // Formula: (User Alcohol Value / Environment Alcohol Level) * 100
    if (_environmentAlcoholLevel > 0) {
      _alcoholLevel = (_userAlcoholValue / _environmentAlcoholLevel) * 100;
    } else {
      _alcoholLevel = 0.0;
    }

    // Determine if safe
    _isSafe = _alcoholLevel <= _environmentAlcoholLevel * 100;
    _status = _isSafe ? 'Safe to Drive' : 'Unsafe to Drive';
  }

  void _groupReadingsByDate(List<AlcoholReading> readings) {
    Map<String, List<AlcoholReading>> grouped = {};
    
    for (var reading in readings) {
      String dateKey = DateFormat('yyyy-MM-dd').format(reading.timestamp);
      if (!grouped.containsKey(dateKey)) {
        grouped[dateKey] = [];
      }
      grouped[dateKey]!.add(reading);
    }

    // Sort by date descending
    var sortedKeys = grouped.keys.toList()
      ..sort((a, b) => b.compareTo(a));
    
    _groupedReadings = {};
    for (var key in sortedKeys) {
      _groupedReadings[key] = grouped[key]!;
    }
  }

  String _getTimeDifference() {
    if (_lastMeasurementTime == null) return 'N/A';
    
    final now = DateTime.now();
    final difference = now.difference(_lastMeasurementTime!);
    
    if (difference.inSeconds < 60) {
      return '${difference.inSeconds} secs ago';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} mins ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    } else {
      return '${difference.inDays} days ago';
    }
  }

  Future<void> _refreshData() async {
    // Trigger a refresh by re-reading the data
    setState(() {});
    
    // Show a snackbar
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Data refreshed'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Color _getStatusColor() {
    return _isSafe ? Colors.green : Colors.red;
  }

  String _getStatusMessage() {
    if (_alcoholLevel <= _environmentAlcoholLevel * 100) {
      return 'No Alcohol Detected';
    } else {
      return 'Alcohol Detected';
    }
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
              Color(0xFF4facfe),
              Color(0xFF00f2fe),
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
                      _buildAlcoholMeter(),
                      const SizedBox(height: 20),
                      _buildStatusCard(),
                      const SizedBox(height: 20),
                      _buildAlcoholLevelsCard(),
                      const SizedBox(height: 20),
                      _buildInfoCards(),
                      const SizedBox(height: 20),
                      _buildRecentReadings(),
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
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF4facfe)),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Alcohol Detection',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Breathalyzer monitoring',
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

  Widget _buildAlcoholMeter() {
    return Container(
      padding: const EdgeInsets.all(30),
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
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 200,
                height: 200,
                child: AnimatedBuilder(
                  animation: _animationController,
                  builder: (context, child) {
                    return CustomPaint(
                      painter: AlcoholMeterPainter(
                        level: _alcoholLevel,
                        animation: _animationController.value,
                        isSafe: _isSafe,
                      ),
                    );
                  },
                ),
              ),
              Column(
                children: [
                  Text(
                    '${_alcoholLevel.toStringAsFixed(2)}%',
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: _getStatusColor(),
                    ),
                  ),
                  Text(
                    'BAC Level',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: _getStatusColor().withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _getStatusColor()),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _isSafe ? Icons.check_circle_rounded : Icons.warning_rounded,
                  color: _getStatusColor(),
                ),
                const SizedBox(width: 8),
                Text(
                  _status,
                  style: TextStyle(
                    color: _getStatusColor(),
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          if (!_isSafe && _lastMeasurementTime != null) ...[
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.red[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.access_time_rounded, color: Colors.red, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Detected: ${DateFormat('dd/MM/yyyy HH:mm').format(_lastMeasurementTime!)}',
                        style: TextStyle(
                          color: Colors.red[900],
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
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
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.local_drink_rounded, color: Colors.red, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Level: ${_alcoholLevel.toStringAsFixed(2)}%',
                        style: TextStyle(
                          color: Colors.red[900],
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusCard() {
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
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded, color: _getStatusColor(), size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _getStatusMessage(),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _getStatusColor(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue[200]!),
            ),
            child: Row(
              children: [
                Icon(Icons.lightbulb_outline_rounded, color: Colors.blue[700], size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Legal limit: 0.05% BAC\nZero tolerance: 0.00% BAC recommended',
                    style: TextStyle(
                      color: Colors.blue[900],
                      fontSize: 13,
                      height: 1.4,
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

  Widget _buildAlcoholLevelsCard() {
    double difference = _userAlcoholValue - _environmentAlcoholLevel;
    bool isUserHigher = difference > 0;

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
          Text(
            'Alcohol Level Analysis',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D3748),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildLevelItem(
                  'Environment Level',
                  '${(_environmentAlcoholLevel * 100).toStringAsFixed(2)}%',
                  Colors.blue,
                  Icons.air_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildLevelItem(
                  'User Level',
                  '${(_userAlcoholValue * 100).toStringAsFixed(2)}%',
                  isUserHigher ? Colors.red : Colors.green,
                  Icons.person_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isUserHigher ? Colors.red[50] : Colors.green[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isUserHigher ? Colors.red[200]! : Colors.green[200]!,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isUserHigher ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                  color: isUserHigher ? Colors.red : Colors.green,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Difference',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      Text(
                        difference.abs().toStringAsFixed(4),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: isUserHigher ? Colors.red : Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLevelItem(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCards() {
    return Row(
      children: [
        Expanded(
          child: _buildInfoCard(
            'Last Measurement',
            _getTimeDifference(),
            Icons.access_time_rounded,
            [Color(0xFF4facfe), Color(0xFF00f2fe)],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildInfoCard(
            'No of Tests',
            '$_totalTests',
            Icons.analytics_rounded,
            [Color(0xFF43e97b), Color(0xFF38f9d7)],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard(String title, String value, IconData icon, List<Color> gradient) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradient),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: gradient[0].withValues(alpha: 0.4),
            blurRadius: 15,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 32),
          const SizedBox(height: 12),
          Text(
            value,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentReadings() {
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
                'Measurement Readings',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D3748),
                ),
              ),
              IconButton(
                icon: Icon(Icons.refresh_rounded, color: Color(0xFF4facfe)),
                onPressed: _refreshData,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_groupedReadings.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.inbox_rounded,
                      size: 64,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No Readings Available',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ..._groupedReadings.entries.map((entry) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      entry.key,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF4facfe),
                      ),
                    ),
                  ),
                  ...entry.value.map((reading) => _buildReadingItem(reading)),
                  const SizedBox(height: 8),
                ],
              );
            })
        ],
      ),
    );
  }

  Widget _buildReadingItem(AlcoholReading reading) {
    double calculatedLevel = (reading.sensorValue / reading.environmentLevel) * 100;
    bool isSafe = calculatedLevel <= reading.environmentLevel * 100;
    String time = DateFormat('HH:mm').format(reading.timestamp);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
                colors: [Color(0xFF4facfe), Color(0xFF00f2fe)],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.local_drink_outlined, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  time,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2D3748),
                    fontSize: 14,
                  ),
                ),
                Text(
                  '${calculatedLevel.toStringAsFixed(2)}%',
                  style: TextStyle(
                    fontSize: 13,
                    color: isSafe ? Colors.green : Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isSafe ? Colors.green : Colors.red,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isSafe ? 'Safe' : 'Unsafe',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AlcoholReading {
  final DateTime timestamp;
  final double sensorValue;
  final double environmentLevel;
  final String location;

  AlcoholReading({
    required this.timestamp,
    required this.sensorValue,
    required this.environmentLevel,
    required this.location,
  });
}

class AlcoholMeterPainter extends CustomPainter {
  final double level;
  final double animation;
  final bool isSafe;

  AlcoholMeterPainter({
    required this.level,
    required this.animation,
    required this.isSafe,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Background circle
    final bgPaint = Paint()
      ..color = Colors.grey[200]!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 20;
    canvas.drawCircle(center, radius - 10, bgPaint);

    // Progress arc
    final progressPaint = Paint()
      ..shader = LinearGradient(
        colors: isSafe
            ? [Colors.green, Colors.lightGreen]
            : [Colors.red, Colors.deepOrange],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 20
      ..strokeCap = StrokeCap.round;

    // Normalize level to 0-1 range for arc (assuming max 10%)
    double normalizedLevel = (level / 10.0).clamp(0.0, 1.0);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 10),
      -pi / 2,
      2 * pi * normalizedLevel * (1 + sin(animation * 2 * pi) * 0.05),
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}




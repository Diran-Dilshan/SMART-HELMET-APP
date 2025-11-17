import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';

class AlertsPage extends StatefulWidget {
  const AlertsPage({super.key});

  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> {
  StreamSubscription<DocumentSnapshot>? _alertSubscription;
  List<AlertItem> _alerts = [];
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _listenToAlerts();
  }

  @override
  void dispose() {
    _alertSubscription?.cancel();
    super.dispose();
  }

  void _listenToAlerts() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Listen to helmet data for real-time alerts
    _alertSubscription = FirebaseFirestore.instance
        .collection('helmet_data')
        .doc(user.uid)
        .snapshots()
        .listen((snapshot) {
      if (snapshot.exists && mounted) {
        _checkAndGenerateAlerts(snapshot.data() ?? {});
      }
    });

    // Also load existing alerts from a separate collection if you have one
    _loadExistingAlerts();
  }

  void _checkAndGenerateAlerts(Map<String, dynamic> data) {
    final now = DateTime.now();
    
    // Check for various alert conditions
    double? pressure = data['pressure']?.toDouble();
    double? alcoholLevel = data['alcohol_level']?.toDouble();
    double? environmentLevel = data['environment_level']?.toDouble();
    bool? gpsConnected = data['gps_connected'];
    double? speed = data['speed']?.toDouble();

    // Helmet not worn alert
    if (pressure != null && pressure < 1200) {
      _addAlert(
        AlertItem(
          id: 'helmet_${now.millisecondsSinceEpoch}',
          title: 'Helmet Not Properly Worn',
          message: 'The helmet strap is not connected. Please ensure proper wearing.',
          type: AlertType.warning,
          timestamp: now,
          isRead: false,
        ),
      );
    }

    // Drunk driving alert
    if (alcoholLevel != null && 
        environmentLevel != null && 
        alcoholLevel > environmentLevel) {
      _addAlert(
        AlertItem(
          id: 'alcohol_${now.millisecondsSinceEpoch}',
          title: 'Alcohol Detected!',
          message: 'Driver may be under the influence of alcohol. Immediate action required!',
          type: AlertType.critical,
          timestamp: now,
          isRead: false,
        ),
      );
    }

    // GPS disconnected alert
    if (gpsConnected == false) {
      _addAlert(
        AlertItem(
          id: 'gps_${now.millisecondsSinceEpoch}',
          title: 'GPS Connection Lost',
          message: 'Unable to track driver location. GPS connection has been lost.',
          type: AlertType.warning,
          timestamp: now,
          isRead: false,
        ),
      );
    }

    // Speeding alert
    if (speed != null && speed > 80) {
      _addAlert(
        AlertItem(
          id: 'speed_${now.millisecondsSinceEpoch}',
          title: 'Speeding Detected',
          message: 'Driver is traveling at ${speed.toStringAsFixed(1)} km/h. Please slow down!',
          type: AlertType.warning,
          timestamp: now,
          isRead: false,
        ),
      );
    }
  }

  void _addAlert(AlertItem alert) {
    // Prevent duplicate alerts within 1 minute
    final isDuplicate = _alerts.any((a) => 
      a.title == alert.title && 
      alert.timestamp.difference(a.timestamp).inMinutes < 1
    );

    if (!isDuplicate) {
      setState(() {
        _alerts.insert(0, alert);
        if (!alert.isRead) _unreadCount++;
        
        // Keep only last 50 alerts
        if (_alerts.length > 50) {
          _alerts = _alerts.sublist(0, 50);
        }
      });
    }
  }

  Future<void> _loadExistingAlerts() async {
    // Load alerts from Firestore if you have a separate alerts collection
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('alerts')
          .doc(user.uid)
          .collection('user_alerts')
          .orderBy('timestamp', descending: true)
          .limit(20)
          .get();

      for (var doc in snapshot.docs) {
        final data = doc.data();
        _alerts.add(AlertItem(
          id: doc.id,
          title: data['title'] ?? 'Alert',
          message: data['message'] ?? '',
          type: AlertType.values.firstWhere(
            (e) => e.name == data['type'],
            orElse: () => AlertType.info,
          ),
          timestamp: (data['timestamp'] as Timestamp).toDate(),
          isRead: data['isRead'] ?? false,
        ));
      }

      setState(() {
        _unreadCount = _alerts.where((a) => !a.isRead).length;
      });
    } catch (e) {
      debugPrint('Error loading alerts: $e');
    }
  }

  void _markAsRead(String alertId) {
    setState(() {
      final index = _alerts.indexWhere((a) => a.id == alertId);
      if (index != -1 && !_alerts[index].isRead) {
        _alerts[index].isRead = true;
        _unreadCount--;
      }
    });
  }

  void _markAllAsRead() {
    setState(() {
      for (var alert in _alerts) {
        alert.isRead = true;
      }
      _unreadCount = 0;
    });
  }

  void _clearAllAlerts() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Alerts'),
        content: const Text('Are you sure you want to clear all alerts? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _alerts.clear();
                _unreadCount = 0;
              });
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF5F7FA), Colors.white],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: _alerts.isEmpty
                    ? _buildEmptyState()
                    : _buildAlertsList(),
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
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 5),
          )
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Alerts & Notifications',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2D3748),
                      ),
                    ),
                    if (_unreadCount > 0)
                      Text(
                        '$_unreadCount unread alert${_unreadCount > 1 ? 's' : ''}',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                  ],
                ),
              ),
              if (_alerts.isNotEmpty)
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded),
                  onSelected: (value) {
                    if (value == 'mark_all') {
                      _markAllAsRead();
                    } else if (value == 'clear_all') {
                      _clearAllAlerts();
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'mark_all',
                      child: Row(
                        children: [
                          Icon(Icons.done_all_rounded, size: 20),
                          SizedBox(width: 12),
                          Text('Mark all as read'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'clear_all',
                      child: Row(
                        children: [
                          Icon(Icons.clear_all_rounded, size: 20, color: Colors.red),
                          SizedBox(width: 12),
                          Text('Clear all', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_off_rounded,
            size: 100,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 20),
          Text(
            'No Alerts Yet',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You\'ll be notified about important events',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertsList() {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _alerts.length,
      itemBuilder: (context, index) {
        final alert = _alerts[index];
        return _buildAlertCard(alert);
      },
    );
  }

  Widget _buildAlertCard(AlertItem alert) {
    Color bgColor;
    Color iconColor;
    IconData icon;

    switch (alert.type) {
      case AlertType.critical:
        bgColor = Colors.red.shade50;
        iconColor = Colors.red;
        icon = Icons.error_rounded;
        break;
      case AlertType.warning:
        bgColor = Colors.orange.shade50;
        iconColor = Colors.orange;
        icon = Icons.warning_rounded;
        break;
      case AlertType.info:
        bgColor = Colors.blue.shade50;
        iconColor = Colors.blue;
        icon = Icons.info_rounded;
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: alert.isRead ? Colors.white : bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: alert.isRead ? Colors.grey.shade200 : iconColor.withValues(alpha: 0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: iconColor.withValues(alpha: 0.1),
          child: Icon(icon, color: iconColor),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                alert.title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: alert.isRead ? FontWeight.normal : FontWeight.bold,
                  color: const Color(0xFF2D3748),
                ),
              ),
            ),
            if (!alert.isRead)
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFF667eea),
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            Text(
              alert.message,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _formatTimestamp(alert.timestamp),
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
        onTap: () => _markAsRead(alert.id),
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }
}

enum AlertType {
  critical,
  warning,
  info,
}

class AlertItem {
  final String id;
  final String title;
  final String message;
  final AlertType type;
  final DateTime timestamp;
  bool isRead;

  AlertItem({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.timestamp,
    this.isRead = false,
  });
}
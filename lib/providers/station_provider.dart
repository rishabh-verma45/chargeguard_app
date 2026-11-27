import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/chargeguard_models.dart';

class StationProvider extends ChangeNotifier {
  final DatabaseReference _db = FirebaseDatabase.instance.ref();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Map<String, StationData> _stationsMap = {};
  String _selectedStationId = 'station1';
  UserProfile _user = UserProfile();
  List<TransactionModel> _transactions = [];
  bool _isOnline = false;
  User? _currentUser;

  StreamSubscription? _userSubscription;
  StreamSubscription? _txSubscription;

  Map<String, StationData> get stationsMap => _stationsMap;
  List<String> get stationIds => _stationsMap.keys.toList();
  String get selectedStationId => _selectedStationId;

  StationData get station => _stationsMap[_selectedStationId] ?? StationData();
  UserProfile get user => _user;
  List<TransactionModel> get transactions => _transactions;
  bool get isOnline => _isOnline;
  User? get currentUser => _currentUser;

  // Calculates live unpaid charging cost based on ₹15/kWh rate
  double get currentSessionCost => station.energyConsumed * 15.0;

  StationProvider() {
    _auth.authStateChanges().listen((User? user) {
      _currentUser = user;
      if (user != null) {
        _fetchUserProfile(user.uid);
        _listenToTransactions(user.uid);
      } else {
        _user = UserProfile();
        _transactions = [];
        _userSubscription?.cancel();
        _txSubscription?.cancel();
      }
      notifyListeners();
    });
    _listenToAllStations();
  }

  void selectStation(String stationId) {
    if (_stationsMap.containsKey(stationId)) {
      _selectedStationId = stationId;
      _updateOnlineStatus();
      notifyListeners();
    }
  }

  // --- Auth Methods ---
  Future<void> login(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> register(String email, String password, String name, String batteryId) async {
    UserCredential creds = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    if (creds.user != null) {
      String uid = creds.user!.uid;
      // Write user profile to Realtime Database
      await _db.child('users/$uid').set({
        'name': name,
        'wallet': 200.00, // Initial balance
        'batteryId': batteryId,
        'totalSessions': 0,
      });

      // Log initial sign-up credit transaction
      await _db.child('transactions/$uid').push().set({
        'stationId': 'SYSTEM',
        'energyConsumed': 0.0,
        'amountDeducted': 200.00,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'type': 'CREDIT',
      });
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
  }

  // --- Session Settlement & Billing ---
  Future<void> processSessionBilling(double ratePerKwh) async {
    if (_currentUser == null || station.energyConsumed <= 0) return;

    double cost = station.energyConsumed * ratePerKwh;
    double updatedWallet = _user.wallet - cost;
    if (updatedWallet < 0) updatedWallet = 0.0;

    String uid = _currentUser!.uid;

    // 1. Deduct cost from active user wallet
    await _db.child('users/$uid').update({
      'wallet': updatedWallet,
      'totalSessions': _user.totalSessions + 1,
    });

    // 2. Log transaction record under user ID
    await _db.child('transactions/$uid').push().set({
      'stationId': _selectedStationId,
      'energyConsumed': station.energyConsumed,
      'amountDeducted': cost,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'type': 'DEBIT',
    });

    // 3. Reset station meter
    await _db.child('stations/$_selectedStationId').update({
      'energyConsumed': 0.0,
      'status': 0,
    });
  }

  // --- Real-Time Telemetry & Transaction Listeners ---
  void _listenToAllStations() {
    _db.child('stations').onValue.listen((event) {
      final data = event.snapshot.value;
      if (data != null && data is Map) {
        Map<String, StationData> tempMap = {};
        Map<String, dynamic> rawStations = Map<String, dynamic>.from(data);

        rawStations.forEach((key, value) {
          if (value is Map) {
            tempMap[key] = StationData.fromMap(Map<String, dynamic>.from(value));
          }
        });

        _stationsMap = tempMap;
        if (!_stationsMap.containsKey(_selectedStationId) && _stationsMap.isNotEmpty) {
          _selectedStationId = _stationsMap.keys.first;
        }

        _updateOnlineStatus();
        notifyListeners();
      }
    });
  }

  void _listenToTransactions(String uid) {
    _txSubscription?.cancel();
    _txSubscription = _db.child('transactions/$uid').onValue.listen((event) {
      final data = event.snapshot.value;
      if (data != null && data is Map) {
        List<TransactionModel> temp = [];
        Map<String, dynamic> rawTx = Map<String, dynamic>.from(data);
        rawTx.forEach((key, value) {
          if (value is Map) {
            temp.add(TransactionModel.fromMap(key, Map<String, dynamic>.from(value)));
          }
        });
        temp.sort((a, b) => b.timestamp.compareTo(a.timestamp));
        _transactions = temp;
        notifyListeners();
      }
    });
  }

  void _updateOnlineStatus() {
    final now = DateTime.now().millisecondsSinceEpoch;
    int hb = station.heartbeat;
    if (hb < 10000000000) hb *= 1000;

    if (station.heartbeat == 0) {
      _isOnline = true;
    } else {
      _isOnline = (now - hb).abs() < 120000;
    }
  }

  Future<void> forceRefresh() async {
    try {
      final snapshot = await _db.child('stations').get();
      if (snapshot.exists && snapshot.value is Map) {
        Map<String, dynamic> rawStations = Map<String, dynamic>.from(snapshot.value as Map);
        Map<String, StationData> tempMap = {};
        rawStations.forEach((key, value) {
          if (value is Map) {
            tempMap[key] = StationData.fromMap(Map<String, dynamic>.from(value));
          }
        });
        _stationsMap = tempMap;
        _updateOnlineStatus();
      }
      if (_currentUser != null) {
        _fetchUserProfile(_currentUser!.uid);
      }
      notifyListeners();
    } catch (e) {
      debugPrint("Error refreshing data: $e");
    }
  }

  void _fetchUserProfile(String uid) {
    _userSubscription?.cancel();
    _userSubscription = _db.child('users/$uid').onValue.listen((event) {
      final data = event.snapshot.value;
      if (data != null && data is Map) {
        _user = UserProfile.fromMap(Map<String, dynamic>.from(data));
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _userSubscription?.cancel();
    _txSubscription?.cancel();
    super.dispose();
  }
}
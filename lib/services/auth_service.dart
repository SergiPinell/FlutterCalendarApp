import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import '../models/app_user.dart';

class AuthService extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  AppUser? _currentUser;

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  String _generateSalt() {
    final random = List<int>.generate(16, (_) => DateTime.now().microsecond % 256);
    return random.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode(salt + password);
    return sha256.convert(bytes).toString();
  }

  Future<void> signUp(String email, String password, String displayName) async {
    final normalizedEmail = email.toLowerCase().trim();
    final trimmedName = displayName.trim();

    final snapshot = await _db
        .collection('users')
        .where('email', isEqualTo: normalizedEmail)
        .get();

    if (snapshot.docs.isNotEmpty) {
      throw Exception('An account with this email already exists.');
    }

    final salt = _generateSalt();
    final passwordHash = _hashPassword(password, salt);

    final docRef = await _db.collection('users').add({
      'email': normalizedEmail,
      'displayName': trimmedName,
      'passwordHash': passwordHash,
      'salt': salt,
      'createdAt': Timestamp.now(),
    });

    _currentUser = AppUser(
      uid: docRef.id,
      email: normalizedEmail,
      displayName: trimmedName,
    );
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    final normalizedEmail = email.toLowerCase().trim();

    final snapshot = await _db
        .collection('users')
        .where('email', isEqualTo: normalizedEmail)
        .get();

    if (snapshot.docs.isEmpty) {
      throw Exception('Invalid email or password.');
    }

    final userDoc = snapshot.docs.first;
    final data = userDoc.data();
    final passwordHash = _hashPassword(password, data['salt'] ?? '');

    if (passwordHash != data['passwordHash']) {
      throw Exception('Invalid email or password.');
    }

    _currentUser = AppUser(
      uid: userDoc.id,
      email: normalizedEmail,
      displayName: data['displayName'] ?? '',
    );
    notifyListeners();
  }

  void signOut() {
    _currentUser = null;
    notifyListeners();
  }
}

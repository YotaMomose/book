import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../../core/constants/firestore_paths.dart';
import '../../../core/exceptions/app_exception.dart';

/// 認証リポジトリのインターフェース
abstract class AuthRepository {
  Stream<String?> get authStateChanges;
  String? get currentUid;
  Future<String> signInAnonymously();
  Future<void> signOut();
}

/// Firebase Authentication 実装
class FirebaseAuthRepository implements AuthRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<String?> get authStateChanges =>
      _auth.authStateChanges().map((user) => user?.uid);

  @override
  String? get currentUid => _auth.currentUser?.uid;

  @override
  Future<String> signInAnonymously() async {
    try {
      final current = _auth.currentUser;
      if (current != null) {
        await _ensureUserDocument(current.uid);
        return current.uid;
      }

      final cred = await _auth.signInAnonymously();
      final uid = cred.user!.uid;
      await _ensureUserDocument(uid);
      return uid;
    } catch (e) {
      debugPrint('FirebaseAuth error: $e');
      throw AuthException('匿名ログインに失敗しました: $e');
    }
  }

  /// 初回ログイン時に users ドキュメントを作成/更新
  Future<void> _ensureUserDocument(String uid) async {
    try {
      final userRef = _firestore.doc(FirestorePaths.userDoc(uid));
      final snapshot = await userRef.get();
      if (!snapshot.exists) {
        await userRef.set({
          'uid': uid,
          'createdAt': FieldValue.serverTimestamp(),
          'lastActiveAt': FieldValue.serverTimestamp(),
          'dailyDeliveryCount': 0,
          'exchangeCountToday': 0,
          'adRewardCountToday': 0,
          'lastDeliveryDate': '',
          'lastExchangeDate': '',
          'lastAdRewardDate': '',
        });
      } else {
        await userRef.update({
          'lastActiveAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint('Error updating user document: $e');
      // オフラインやルール設定前でもアプリ自体は利用可能にするため例外は握りつぶす
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
  }
}

/// Firebase接続前のローカルテスト用モック認証リポジトリ
class MockAuthRepository implements AuthRepository {
  String? _mockUid = 'mock_user_123';

  @override
  Stream<String?> get authStateChanges => Stream.value(_mockUid);

  @override
  String? get currentUid => _mockUid;

  @override
  Future<String> signInAnonymously() async {
    await Future.delayed(const Duration(milliseconds: 400));
    _mockUid = 'mock_user_123';
    return _mockUid!;
  }

  @override
  Future<void> signOut() async {
    _mockUid = null;
  }
}

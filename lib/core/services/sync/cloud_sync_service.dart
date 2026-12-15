import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../../database/user_db/user_dao.dart';
import '../../database/user_db/user_database.dart';
import 'sync_crypto_service.dart';

enum SyncWinner { local, remote }

/// Pure Last-Write-Wins conflict resolver verified in unit tests.
SyncWinner resolveLwwConflict({
  required int localUpdatedAtMs,
  required int remoteUpdatedAtMs,
}) {
  return remoteUpdatedAtMs > localUpdatedAtMs
      ? SyncWinner.remote
      : SyncWinner.local;
}

@immutable
class CloudSyncStatus {
  const CloudSyncStatus({
    required this.firebaseAvailable,
    required this.signedInEmail,
    required this.userId,
    required this.syncEnabled,
    required this.encryptSensitiveLogs,
    required this.pendingOutboxCount,
    this.isSyncing = false,
    this.lastSyncedAtMs,
    this.errorMessage,
  });

  final bool firebaseAvailable;
  final String? signedInEmail;
  final String? userId;
  final bool syncEnabled;
  final bool encryptSensitiveLogs;
  final int pendingOutboxCount;
  final bool isSyncing;
  final int? lastSyncedAtMs;
  final String? errorMessage;

  bool get isSignedIn => userId != null;
}

/// Strictly opt-in Firebase Auth + user-scoped Firestore sync engine.
///
/// Never connects or transmits worship data unless the user explicitly signs in
/// and enables cloud backup.
class CloudSyncService {
  CloudSyncService({
    required UserDao userDao,
    SyncCryptoService? crypto,
  })  : _userDao = userDao,
        _crypto = crypto ?? SyncCryptoService();

  final UserDao _userDao;
  final SyncCryptoService _crypto;

  static const Set<String> sensitiveEntityTypes = <String>{
    'prayer_logs',
    'qada_counters',
    'khatam_plans',
    'zakat_snapshots',
  };

  bool get isFirebaseReady => Firebase.apps.isNotEmpty;

  User? get currentUser =>
      isFirebaseReady ? FirebaseAuth.instance.currentUser : null;

  Future<String?> signInWithEmail({
    required String email,
    required String password,
    required bool createAccount,
  }) async {
    if (!isFirebaseReady) {
      return 'Firebase configuration not attached to this build.';
    }
    try {
      final auth = FirebaseAuth.instance;
      if (createAccount) {
        await auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
      } else {
        await auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
      }
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? e.code;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> signOut() async {
    if (!isFirebaseReady) return;
    await FirebaseAuth.instance.signOut();
  }

  Future<String> exportEncryptionKey() => _crypto.exportBackupKeyBase64();

  Future<void> importEncryptionKey(String keyB64) =>
      _crypto.importBackupKeyBase64(keyB64);

  /// Drains pending local outbox mutations and pulls newer remote documents.
  Future<({int pushed, int pulled, String? error})> syncNow({
    required bool encryptSensitive,
  }) async {
    if (!isFirebaseReady) {
      return (
        pushed: 0,
        pulled: 0,
        error: 'Firebase configuration not attached to this build.',
      );
    }

    final user = currentUser;
    if (user == null) {
      return (pushed: 0, pulled: 0, error: 'Sign in required to sync.');
    }

    final firestore = FirebaseFirestore.instance;
    final userRoot = firestore.collection('users').doc(user.uid);
    var pushed = 0;
    var pulled = 0;

    try {
      // 1. Push local outbox mutations (wrapped in AES-256-GCM if sensitive)
      final pending = await _userDao.readPendingSyncOutbox();
      for (final item in pending) {
        final rawMap = jsonDecode(item.payloadJson) as Map<String, dynamic>;
        final shouldEncrypt = encryptSensitive &&
            sensitiveEntityTypes.contains(item.entityType);

        final docRef =
            userRoot.collection(item.entityType).doc(item.entityId);
        if (shouldEncrypt) {
          final envelope = await _crypto.encryptPayload(
            Map<String, Object?>.from(rawMap),
          );
          await docRef.set(<String, Object?>{
            'encrypted': true,
            'envelope': envelope,
            'updatedAt': rawMap['updatedAt'] ?? item.queuedAt,
            'isDeleted': item.op == 'delete',
          });
        } else {
          await docRef.set(<String, Object?>{
            ...rawMap,
            'encrypted': false,
            'isDeleted': item.op == 'delete',
          });
        }

        await _userDao.deleteOutboxItem(item.id);
        pushed += 1;
      }

      // 2. Snapshot current private worship collections if outbox was empty on first sync
      if (pending.isEmpty) {
        await _pushBaselineSnapshot(
          userRoot: userRoot,
          encryptSensitive: encryptSensitive,
        );
      }

      // 3. Pull newer Qada counters & bookmarks via LWW reconciliation
      final remoteQada = await userRoot.collection('qada_counters').get();
      final localQadas = await _userDao.watchQadaCounters().first;
      final localQadaByPrayer = <String, QadaCounter>{
        for (final q in localQadas) q.prayerName: q,
      };

      for (final doc in remoteQada.docs) {
        final data = await _unwrapDocument(doc.data());
        final prayerName = (data['prayerName'] as String?) ?? doc.id;
        final remoteUpdated = (data['updatedAt'] as num?)?.toInt() ?? 0;
        final local = localQadaByPrayer[prayerName];
        final localUpdated = local?.updatedAt ?? 0;

        if (resolveLwwConflict(
              localUpdatedAtMs: localUpdated,
              remoteUpdatedAtMs: remoteUpdated,
            ) ==
            SyncWinner.remote) {
          await _userDao.applyRemoteQadaCounter(
            prayerName: prayerName,
            remainingCount: (data['remainingCount'] as num?)?.toInt() ?? 0,
            completedTotal: (data['completedTotal'] as num?)?.toInt() ?? 0,
            updatedAt: remoteUpdated,
          );
          pulled += 1;
        }
      }

      return (pushed: pushed, pulled: pulled, error: null);
    } catch (e) {
      return (pushed: pushed, pulled: pulled, error: e.toString());
    }
  }

  Future<void> _pushBaselineSnapshot({
    required DocumentReference<Map<String, dynamic>> userRoot,
    required bool encryptSensitive,
  }) async {
    final qadas = await _userDao.watchQadaCounters().first;
    for (final q in qadas) {
      final payload = <String, Object?>{
        'prayerName': q.prayerName,
        'remainingCount': q.remainingCount,
        'completedTotal': q.completedTotal,
        'updatedAt': q.updatedAt,
      };
      final docRef = userRoot.collection('qada_counters').doc(q.prayerName);
      if (encryptSensitive) {
        await docRef.set(<String, Object?>{
          'encrypted': true,
          'envelope': await _crypto.encryptPayload(payload),
          'updatedAt': q.updatedAt,
        });
      } else {
        await docRef.set(<String, Object?>{...payload, 'encrypted': false});
      }
    }
  }

  Future<Map<String, Object?>> _unwrapDocument(
    Map<String, dynamic> raw,
  ) async {
    if (raw['encrypted'] == true && raw['envelope'] is String) {
      return _crypto.decryptPayload(raw['envelope'] as String);
    }
    return Map<String, Object?>.from(raw);
  }
}

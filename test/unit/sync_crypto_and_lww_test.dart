import 'dart:convert';
import 'package:cryptography/cryptography.dart';
import 'package:daily_zikr/core/database/user_db/user_database.dart';
import 'package:daily_zikr/core/services/sync/cloud_sync_service.dart';
import 'package:daily_zikr/core/services/sync/sync_crypto_service.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SyncCryptoService (AES-256-GCM)', () {
    test('encrypts and decrypts private worship payloads accurately', () async {
      final crypto = SyncCryptoService();
      final key = await AesGcm.with256bits().newSecretKey();

      final payload = <String, Object?>{
        'prayerName': 'fajr',
        'remainingCount': 12,
        'completedTotal': 4,
      };
      final envelope = await crypto.encryptPayload(payload, overrideKey: key);
      final decrypted = await crypto.decryptPayload(envelope, overrideKey: key);

      expect(decrypted['prayerName'], 'fajr');
      expect(decrypted['remainingCount'], 12);
      expect(decrypted['completedTotal'], 4);
    });

    test('rejects tampered ciphertext via GCM MAC verification', () async {
      final crypto = SyncCryptoService();
      final key = await AesGcm.with256bits().newSecretKey();
      final envelope = await crypto.encryptPayload(
        <String, Object?>{'secret': 'value'},
        overrideKey: key,
      );

      final parsed = jsonDecode(envelope) as Map<String, dynamic>;
      final bytes = base64Decode(parsed['cipherText'] as String);
      bytes[0] = bytes[0] ^ 0xFF;
      parsed['cipherText'] = base64Encode(bytes);

      expect(
        () => crypto.decryptPayload(jsonEncode(parsed), overrideKey: key),
        throwsA(anything),
      );
    });
  });

  group('CloudSync LWW & Outbox Privacy Gate', () {
    test('resolveLwwConflict picks newer timestamp deterministically', () {
      expect(
        resolveLwwConflict(localUpdatedAtMs: 1000, remoteUpdatedAtMs: 2000),
        SyncWinner.remote,
      );
      expect(
        resolveLwwConflict(localUpdatedAtMs: 2000, remoteUpdatedAtMs: 2000),
        SyncWinner.local,
      );
      expect(
        resolveLwwConflict(localUpdatedAtMs: 3000, remoteUpdatedAtMs: 2000),
        SyncWinner.local,
      );
    });

    test('queues sync_outbox only when cloudSyncEnabled is true', () async {
      final db = UserDatabase(NativeDatabase.memory());
      addTearDown(() async => db.close());

      // Default offline-only mode: zero outbox records created.
      await db.userDao.logPrayerStatusAtomic(
        dateIso: '2026-12-15',
        prayerName: 'fajr',
        newStatus: 'on_time',
      );
      expect(await db.userDao.readPendingSyncOutbox(), isEmpty);

      // Opt into cloud sync: subsequent mutation queues into outbox.
      await db.userDao.updatePreferences(
        const UserPreferencesCompanion(cloudSyncEnabled: Value<bool>(true)),
      );
      await db.userDao.logPrayerStatusAtomic(
        dateIso: '2026-12-15',
        prayerName: 'dhuhr',
        newStatus: 'missed',
      );

      final outbox = await db.userDao.readPendingSyncOutbox();
      expect(outbox.length, 1);
      expect(outbox.first.entityType, 'prayer_logs');

      await db.userDao.deleteOutboxItem(outbox.first.id);
      expect(await db.userDao.readPendingSyncOutbox(), isEmpty);
    });
  });
}

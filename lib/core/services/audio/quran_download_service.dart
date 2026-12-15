import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../database/content_db/content_database.dart';
import '../../database/user_db/user_dao.dart';

/// Downloads & caches full Surah MP3 files for offline Qur'an recitation.
class QuranDownloadService {
  QuranDownloadService(this._userDao, {Dio? dio}) : _dio = dio ?? Dio();

  final UserDao _userDao;
  final Dio _dio;
  final Map<String, CancelToken> _activeTokens = <String, CancelToken>{};

  static String taskKey(String qariId, int surahId) => '${qariId}_$surahId';

  Future<String> _targetFilePath(String qariId, int surahId) async {
    final supportDir = await getApplicationSupportDirectory();
    final dir = Directory(p.join(supportDir.path, 'quran_audio', qariId));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return p.join(dir.path, '$surahId.mp3');
  }

  /// Downloads [surah] for [qari], reporting progress (`0.0 .. 1.0`).
  Future<String> downloadSurah({
    required Qari qari,
    required Surah surah,
    required void Function(double progress) onProgress,
  }) async {
    final key = taskKey(qari.id, surah.id);
    final cancelToken = CancelToken();
    _activeTokens[key] = cancelToken;

    final finalPath = await _targetFilePath(qari.id, surah.id);
    final tmpPath = '$finalPath.part';
    final url = '${qari.baseUrl}${surah.id}.mp3';

    try {
      await _dio.download(
        url,
        tmpPath,
        cancelToken: cancelToken,
        onReceiveProgress: (int received, int total) {
          if (total > 0) {
            onProgress((received / total).clamp(0.0, 1.0));
          }
        },
      );

      final tmpFile = File(tmpPath);
      final targetFile = File(finalPath);
      if (await targetFile.exists()) {
        await targetFile.delete();
      }
      await tmpFile.rename(finalPath);
      final sizeBytes = await targetFile.length();

      await _userDao.saveDownloadedAudio(
        qariId: qari.id,
        surahId: surah.id,
        filePath: finalPath,
        sizeBytes: sizeBytes,
      );
      return finalPath;
    } catch (err) {
      final tmpFile = File(tmpPath);
      if (await tmpFile.exists()) {
        await tmpFile.delete();
      }
      rethrow;
    } finally {
      _activeTokens.remove(key);
    }
  }

  void cancelDownload(String qariId, int surahId) {
    _activeTokens[taskKey(qariId, surahId)]?.cancel('Cancelled by user');
  }

  Future<void> deleteOfflineSurah({
    required String qariId,
    required int surahId,
  }) async {
    final existing = await _userDao.getDownloadedSurahAudio(
      qariId: qariId,
      surahId: surahId,
    );
    if (existing != null) {
      final file = File(existing.filePath);
      if (await file.exists()) {
        await file.delete();
      }
    }
    await _userDao.deleteDownloadedAudio(qariId: qariId, surahId: surahId);
  }
}

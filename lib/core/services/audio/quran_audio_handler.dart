import 'dart:async';
import 'dart:io';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../../database/content_db/content_database.dart';

/// Immutable UI snapshot of active Qur'an recitation and synced ayah.
@immutable
class QuranPlaybackSnapshot {
  const QuranPlaybackSnapshot({
    required this.hasTrack,
    this.qariId,
    this.qariName,
    this.surahId,
    this.surahName,
    this.activeAyahNumber,
    this.isPlaying = false,
    this.isBuffering = false,
    this.repeatAyah = false,
    this.speed = 1.0,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.errorMessage,
  });

  final bool hasTrack;
  final String? qariId;
  final String? qariName;
  final int? surahId;
  final String? surahName;
  final int? activeAyahNumber;
  final bool isPlaying;
  final bool isBuffering;
  final bool repeatAyah;
  final double speed;
  final Duration position;
  final Duration duration;
  final String? errorMessage;

  QuranPlaybackSnapshot copyWith({
    bool? hasTrack,
    String? qariId,
    String? qariName,
    int? surahId,
    String? surahName,
    int? activeAyahNumber,
    bool? isPlaying,
    bool? isBuffering,
    bool? repeatAyah,
    double? speed,
    Duration? position,
    Duration? duration,
    String? errorMessage,
    bool clearError = false,
  }) {
    return QuranPlaybackSnapshot(
      hasTrack: hasTrack ?? this.hasTrack,
      qariId: qariId ?? this.qariId,
      qariName: qariName ?? this.qariName,
      surahId: surahId ?? this.surahId,
      surahName: surahName ?? this.surahName,
      activeAyahNumber: activeAyahNumber ?? this.activeAyahNumber,
      isPlaying: isPlaying ?? this.isPlaying,
      isBuffering: isBuffering ?? this.isBuffering,
      repeatAyah: repeatAyah ?? this.repeatAyah,
      speed: speed ?? this.speed,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Coordinates background lock-screen controls (`audio_service`), `just_audio`
/// playback, and millisecond-accurate ayah synchronization.
class QuranAudioController {
  QuranAudioController();

  QuranAudioHandler? _handler;
  final AudioPlayer _fallbackPlayer = AudioPlayer();
  final StreamController<QuranPlaybackSnapshot> _snapshotController =
      StreamController<QuranPlaybackSnapshot>.broadcast();

  StreamSubscription<Duration>? _posSub;
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration?>? _durSub;

  List<AyahTiming> _timings = const <AyahTiming>[];
  int? _lockedRepeatAyah;
  bool _seekingRepeat = false;

  QuranPlaybackSnapshot _current = const QuranPlaybackSnapshot(hasTrack: false);
  QuranPlaybackSnapshot get current => _current;
  Stream<QuranPlaybackSnapshot> get snapshotStream => _snapshotController.stream;

  /// Pure binary-search mapper returning the active ayah number at [positionMs].
  static int? findActiveAyahNumber(List<AyahTiming> timings, int positionMs) {
    if (timings.isEmpty) return null;
    if (positionMs < timings.first.startMs) return timings.first.ayahNumber;

    var low = 0;
    var high = timings.length - 1;
    while (low <= high) {
      final mid = (low + high) >> 1;
      final item = timings[mid];
      if (positionMs >= item.startMs && positionMs < item.endMs) {
        return item.ayahNumber;
      } else if (positionMs < item.startMs) {
        high = mid - 1;
      } else {
        low = mid + 1;
      }
    }
    return timings.last.ayahNumber;
  }

  Future<AudioPlayer> _ensurePlayer() async {
    if (_handler == null) {
      try {
        _handler = await AudioService.init<QuranAudioHandler>(
          builder: () => QuranAudioHandler(_fallbackPlayer),
          config: const AudioServiceConfig(
            androidNotificationChannelId: 'com.dailyzikr.audio.quran',
            androidNotificationChannelName: 'Qur\'an Recitation',
            androidNotificationOngoing: true,
            androidStopForegroundOnPause: true,
          ),
        );
      } catch (_) {
        // Fallback cleanly to local AudioPlayer if background AudioService
        // isn't configured in tests or headless environments.
        _handler = null;
      }
      _bindPlayerStreams();
    }
    return _fallbackPlayer;
  }

  void _bindPlayerStreams() {
    unawaited(_posSub?.cancel());
    unawaited(_stateSub?.cancel());
    unawaited(_durSub?.cancel());

    _posSub = _fallbackPlayer.positionStream.listen((Duration pos) {
      final posMs = pos.inMilliseconds;
      final activeAyah = findActiveAyahNumber(_timings, posMs);

      if (_current.repeatAyah && _lockedRepeatAyah != null && !_seekingRepeat) {
        final target = _findTimingForAyah(_lockedRepeatAyah!);
        if (target != null && posMs >= target.endMs - 80) {
          _seekingRepeat = true;
          unawaited(
            _fallbackPlayer
                .seek(Duration(milliseconds: target.startMs))
                .whenComplete(() => _seekingRepeat = false),
          );
          return;
        }
      }

      _emit(
        _current.copyWith(
          position: pos,
          activeAyahNumber: activeAyah ?? _current.activeAyahNumber,
        ),
      );
    });

    _stateSub = _fallbackPlayer.playerStateStream.listen((PlayerState state) {
      final buffering = state.processingState == ProcessingState.loading ||
          state.processingState == ProcessingState.buffering;
      _emit(
        _current.copyWith(
          isPlaying: state.playing &&
              state.processingState != ProcessingState.completed,
          isBuffering: buffering,
        ),
      );
    });

    _durSub = _fallbackPlayer.durationStream.listen((Duration? dur) {
      if (dur != null) {
        _emit(_current.copyWith(duration: dur));
      }
    });
  }

  AyahTiming? _findTimingForAyah(int ayahNumber) {
    for (final t in _timings) {
      if (t.ayahNumber == ayahNumber) return t;
    }
    return null;
  }

  /// Loads and starts playing a Surah either from [localFilePath] or remote URL.
  Future<void> playSurah({
    required Qari qari,
    required Surah surah,
    required List<AyahTiming> timings,
    String? localFilePath,
    int startAtAyah = 1,
  }) async {
    final player = await _ensurePlayer();
    _timings = timings;
    _lockedRepeatAyah = startAtAyah;

    _emit(
      _current.copyWith(
        hasTrack: true,
        qariId: qari.id,
        qariName: qari.name,
        surahId: surah.id,
        surahName: surah.nameTranslit,
        activeAyahNumber: startAtAyah,
        isBuffering: true,
        clearError: true,
      ),
    );

    _handler?.setCurrentMediaItem(
      MediaItem(
        id: '${qari.id}_${surah.id}',
        title: surah.nameTranslit,
        artist: qari.name,
        album: 'The Holy Qur\'an',
      ),
    );

    try {
      final hasLocal =
          localFilePath != null && await File(localFilePath).exists();
      if (hasLocal) {
        await player.setFilePath(localFilePath);
      } else {
        final url = '${qari.baseUrl}${surah.id}.mp3';
        await player.setUrl(url);
      }

      if (startAtAyah > 1) {
        final target = _findTimingForAyah(startAtAyah);
        if (target != null) {
          await player.seek(Duration(milliseconds: target.startMs));
        }
      }

      await player.setSpeed(_current.speed);
      unawaited(player.play());
    } catch (err) {
      _emit(
        _current.copyWith(
          isBuffering: false,
          isPlaying: false,
          errorMessage: err.toString(),
        ),
      );
    }
  }

  Future<void> togglePlayPause() async {
    if (!_current.hasTrack) return;
    if (_fallbackPlayer.playing) {
      await _fallbackPlayer.pause();
    } else {
      unawaited(_fallbackPlayer.play());
    }
  }

  Future<void> seekToAyah(int ayahNumber) async {
    final target = _findTimingForAyah(ayahNumber);
    if (target == null) return;
    _lockedRepeatAyah = ayahNumber;
    await _fallbackPlayer.seek(Duration(milliseconds: target.startMs));
  }

  Future<void> setSpeed(double speed) async {
    _emit(_current.copyWith(speed: speed));
    await _fallbackPlayer.setSpeed(speed);
  }

  void toggleRepeatAyah() {
    final next = !_current.repeatAyah;
    _lockedRepeatAyah = next ? (_current.activeAyahNumber ?? 1) : null;
    _emit(_current.copyWith(repeatAyah: next));
  }

  Future<void> stop() async {
    await _fallbackPlayer.stop();
    _emit(const QuranPlaybackSnapshot(hasTrack: false));
  }

  void _emit(QuranPlaybackSnapshot next) {
    _current = next;
    if (!_snapshotController.isClosed) {
      _snapshotController.add(next);
    }
  }

  Future<void> dispose() async {
    await _posSub?.cancel();
    await _stateSub?.cancel();
    await _durSub?.cancel();
    await _fallbackPlayer.dispose();
    await _snapshotController.close();
  }
}

/// `audio_service` handler forwarding lock-screen / media button events.
class QuranAudioHandler extends BaseAudioHandler with SeekHandler {
  QuranAudioHandler(this._player) {
    _player.playbackEventStream.map(_transformEvent).pipe(playbackState);
  }

  final AudioPlayer _player;

  void setCurrentMediaItem(MediaItem item) {
    mediaItem.add(item);
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> stop() => _player.stop();

  PlaybackState _transformEvent(PlaybackEvent event) {
    return PlaybackState(
      controls: <MediaControl>[
        if (_player.playing) MediaControl.pause else MediaControl.play,
        MediaControl.stop,
      ],
      systemActions: const <MediaAction>{MediaAction.seek},
      androidCompactActionIndices: const <int>[0, 1],
      processingState: const <ProcessingState, AudioProcessingState>{
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[_player.processingState]!,
      playing: _player.playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
    );
  }
}

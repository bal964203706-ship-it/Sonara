
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:on_audio_query_forked/on_audio_query.dart';

import 'user_data_provider.dart';

class PlayerService extends ChangeNotifier {
  PlayerService._();
  static final PlayerService instance = PlayerService._();

  final AndroidEqualizer equalizer = AndroidEqualizer();
  final AndroidLoudnessEnhancer loudness = AndroidLoudnessEnhancer();

  late final AudioPlayer player = AudioPlayer(
    audioPipeline: AudioPipeline(
      androidAudioEffects: [loudness, equalizer],
    ),
  );

  // ignore: deprecated_member_use
  ConcatenatingAudioSource? _playlist;
  List<SongModel> queue = [];

  Timer? _sleepTimer;
  DateTime? sleepEnd;

  int? _lastCountedId;
  StreamSubscription<int?>? _indexSub;

  void attach(UserDataProvider user) {
    _indexSub?.cancel();
    _indexSub = player.currentIndexStream.listen((i) {
      if (i == null || i < 0 || i >= queue.length) return;
      final id = queue[i].id;
      if (id != _lastCountedId) {
        _lastCountedId = id;
        user.registerPlay(id);
      }
      notifyListeners();
    });
    player.playbackEventStream.listen((_) {},
        onError: (Object e, StackTrace st) {
      debugPrint('Playback error: $e');
    });
  }

  SongModel? get currentSong {
    final i = player.currentIndex;
    if (i == null || i < 0 || i >= queue.length) return null;
    return queue[i];
  }

  AudioSource _toSource(SongModel s) {
    return AudioSource.uri(
      Uri.parse(s.uri!),
      tag: MediaItem(
        id: s.id.toString(),
        title: s.title,
        artist: (s.artist == null || s.artist == '<unknown>')
            ? 'Unknown artist'
            : s.artist,
        album: s.album,
        duration: Duration(milliseconds: s.duration ?? 0),
        artUri: s.albumId != null
            ? Uri.parse('content://media/external/audio/albumart/${s.albumId}')
            : null,
      ),
    );
  }

  Future<void> playQueue(List<SongModel> songs, int index) async {
    if (songs.isEmpty) return;
    try {
      queue = List<SongModel>.of(songs);
      _lastCountedId = null;
      // ignore: deprecated_member_use
      _playlist = ConcatenatingAudioSource(
        children: queue.map(_toSource).toList(),
      );
      await player.setAudioSource(
        _playlist!,
        initialIndex: index,
        initialPosition: Duration.zero,
      );
      notifyListeners();
      player.play();
    } catch (e) {
      debugPrint('playQueue error: $e');
    }
  }

  Future<void> playShuffled(List<SongModel> songs) async {
    if (songs.isEmpty) return;
    final list = List<SongModel>.of(songs)..shuffle();
    await player.setShuffleModeEnabled(false);
    await playQueue(list, 0);
  }

  Future<void> playNext(SongModel s) async {
    if (_playlist == null || queue.isEmpty) {
      await playQueue([s], 0);
      return;
    }
    final at = (player.currentIndex ?? -1) + 1;
    queue.insert(at, s);
    notifyListeners();
    await _playlist!.insert(at, _toSource(s));
  }

  Future<void> addToQueue(SongModel s) async {
    if (_playlist == null || queue.isEmpty) {
      await playQueue([s], 0);
      return;
    }
    queue.add(s);
    notifyListeners();
    await _playlist!.add(_toSource(s));
  }

  Future<void> removeFromQueue(int index) async {
    if (index < 0 || index >= queue.length) return;
    queue.removeAt(index);
    notifyListeners();
    await _playlist?.removeAt(index);
  }

  Future<void> moveInQueue(int oldI, int newI) async {
    if (oldI == newI) return;
    final item = queue.removeAt(oldI);
    queue.insert(newI, item);
    notifyListeners();
    await _playlist?.move(oldI, newI);
  }

  void cycleLoopMode() {
    switch (player.loopMode) {
      case LoopMode.off:
        player.setLoopMode(LoopMode.all);
        break;
      case LoopMode.all:
        player.setLoopMode(LoopMode.one);
        break;
      case LoopMode.one:
        player.setLoopMode(LoopMode.off);
        break;
    }
  }

  Future<void> toggleShuffle() async {
    final enable = !player.shuffleModeEnabled;
    if (enable) await player.shuffle();
    await player.setShuffleModeEnabled(enable);
  }

  void setSleepTimer(Duration? d) {
    _sleepTimer?.cancel();
    if (d == null) {
      sleepEnd = null;
      notifyListeners();
      return;
    }
    sleepEnd = DateTime.now().add(d);
    _sleepTimer = Timer(d, () async {
      await player.pause();
      sleepEnd = null;
      notifyListeners();
    });
    notifyListeners();
  }
}

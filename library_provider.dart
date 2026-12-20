
import 'package:flutter/foundation.dart';
import 'package:on_audio_query_forked/on_audio_query.dart';

enum SortMode { title, artist, dateAdded, duration }

class LibraryProvider extends ChangeNotifier {
  final OnAudioQuery _query = OnAudioQuery();

  List<SongModel> songs = [];
  List<AlbumModel> albums = [];
  List<ArtistModel> artists = [];
  final Map<int, SongModel> _byId = {};

  bool loading = true;
  bool granted = false;
  SortMode sortMode = SortMode.title;

  Future<void> load({bool silent = false}) async {
    if (!silent) {
      loading = true;
      notifyListeners();
    }
    try {
      var ok = await _query.permissionsStatus();
      if (!ok) ok = await _query.permissionsRequest();
      granted = ok;

      if (ok) {
        final all = await _query.querySongs();
        songs = all
            .where((s) => s.uri != null && (s.duration ?? 0) > 30000)
            .toList();
        _byId.clear();
        for (final s in songs) {
          _byId[s.id] = s;
        }
        _applySort();

        final al = await _query.queryAlbums();
        albums = al.where((a) => a.numOfSongs > 0).toList()
          ..sort((a, b) =>
              a.album.toLowerCase().compareTo(b.album.toLowerCase()));

        final ar = await _query.queryArtists();
        artists = ar.toList()
          ..sort((a, b) =>
              a.artist.toLowerCase().compareTo(b.artist.toLowerCase()));
      }
    } catch (e) {
      debugPrint('Library load error: $e');
    }
    loading = false;
    notifyListeners();
  }

  void setSort(SortMode mode) {
    sortMode = mode;
    _applySort();
    notifyListeners();
  }

  void _applySort() {
    switch (sortMode) {
      case SortMode.title:
        songs.sort(
            (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      case SortMode.artist:
        songs.sort((a, b) => (a.artist ?? '')
            .toLowerCase()
            .compareTo((b.artist ?? '').toLowerCase()));
      case SortMode.dateAdded:
        songs.sort((a, b) => (b.dateAdded ?? 0).compareTo(a.dateAdded ?? 0));
      case SortMode.duration:
        songs.sort((a, b) => (b.duration ?? 0).compareTo(a.duration ?? 0));
    }
  }

  List<SongModel> songsByIds(Iterable<int> ids) {
    final out = <SongModel>[];
    for (final id in ids) {
      final s = _byId[id];
      if (s != null) out.add(s);
    }
    return out;
  }

  List<SongModel> songsOfAlbum(int albumId) =>
      songs.where((s) => s.albumId == albumId).toList();

  List<SongModel> songsOfArtist(int artistId) =>
      songs.where((s) => s.artistId == artistId).toList();

  List<SongModel> search(String q) {
    final t = q.trim().toLowerCase();
    if (t.isEmpty) return [];
    return songs
        .where((s) =>
            s.title.toLowerCase().contains(t) ||
            (s.artist ?? '').toLowerCase().contains(t) ||
            (s.album ?? '').toLowerCase().contains(t))
        .toList();
  }
}

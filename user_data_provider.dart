
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserDataProvider extends ChangeNotifier {
  late SharedPreferences _p;

  static const List<Color> accents = [
    Colors.deepPurple,
    Colors.blue,
    Colors.teal,
    Colors.pink,
    Colors.orange,
    Colors.green,
  ];

  Set<int> favorites = {};
  Map<String, List<int>> playlists = {};
  Map<int, int> playCounts = {};
  List<int> recent = [];
  ThemeMode themeMode = ThemeMode.dark;
  int accentIndex = 0;

  Color get accent => accents[accentIndex];

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();

    favorites =
        (_p.getStringList('favorites') ?? []).map(int.parse).toSet();

    final pl = _p.getString('playlists');
    if (pl != null) {
      final m = jsonDecode(pl) as Map<String, dynamic>;
      playlists = m.map(
        (k, v) => MapEntry(k, (v as List).map((e) => e as int).toList()),
      );
    }

    final pc = _p.getString('playCounts');
    if (pc != null) {
      final m = jsonDecode(pc) as Map<String, dynamic>;
      playCounts = m.map((k, v) => MapEntry(int.parse(k), v as int));
    }

    recent = (_p.getStringList('recent') ?? []).map(int.parse).toList();

    final tm = _p.getInt('themeMode') ?? ThemeMode.dark.index;
    themeMode = ThemeMode.values[tm.clamp(0, 2).toInt()];
    accentIndex =
        (_p.getInt('accent') ?? 0).clamp(0, accents.length - 1).toInt();
  }

  // ---------- Favorites ----------
  bool isFavorite(int id) => favorites.contains(id);

  void toggleFavorite(int id) {
    if (favorites.contains(id)) {
      favorites.remove(id);
    } else {
      favorites.add(id);
    }
    _p.setStringList('favorites', favorites.map((e) => e.toString()).toList());
    notifyListeners();
  }

  // ---------- Playlists ----------
  void _savePlaylists() => _p.setString('playlists', jsonEncode(playlists));

  bool createPlaylist(String name) {
    final n = name.trim();
    if (n.isEmpty || playlists.containsKey(n)) return false;
    playlists[n] = [];
    _savePlaylists();
    notifyListeners();
    return true;
  }

  void deletePlaylist(String name) {
    playlists.remove(name);
    _savePlaylists();
    notifyListeners();
  }

  bool renamePlaylist(String oldName, String newName) {
    final n = newName.trim();
    if (n.isEmpty || playlists.containsKey(n)) return false;
    final items = playlists.remove(oldName);
    if (items == null) return false;
    playlists[n] = items;
    _savePlaylists();
    notifyListeners();
    return true;
  }

  void addToPlaylist(String name, int songId) {
    final list = playlists[name];
    if (list == null || list.contains(songId)) return;
    list.add(songId);
    _savePlaylists();
    notifyListeners();
  }

  void removeFromPlaylist(String name, int songId) {
    playlists[name]?.remove(songId);
    _savePlaylists();
    notifyListeners();
  }

  // ---------- Stats ----------
  void registerPlay(int id) {
    playCounts[id] = (playCounts[id] ?? 0) + 1;
    recent.remove(id);
    recent.insert(0, id);
    if (recent.length > 50) recent = recent.sublist(0, 50);

    _p.setString(
      'playCounts',
      jsonEncode(playCounts.map((k, v) => MapEntry(k.toString(), v))),
    );
    _p.setStringList('recent', recent.map((e) => e.toString()).toList());
    notifyListeners();
  }

  List<int> mostPlayedIds() {
    final entries = playCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.take(50).map((e) => e.key).toList();
  }

  // ---------- Settings ----------
  void setThemeMode(ThemeMode m) {
    themeMode = m;
    _p.setInt('themeMode', m.index);
    notifyListeners();
  }

  void setAccent(int index) {
    accentIndex = index;
    _p.setInt('accent', index);
    notifyListeners();
  }
}

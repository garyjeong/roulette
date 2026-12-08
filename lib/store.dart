import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 한 폴더에 넣을 수 있는 후보 수. 돌림판을 12칸까지 나눈다(사용자 결정, 2026-12-08).
const maxItems = 12;

class Pick {
  Pick(this.name, this.at);
  final String name;
  final DateTime at;

  Map<String, dynamic> toJson() => {'name': name, 'at': at.toIso8601String()};
  factory Pick.fromJson(Map<String, dynamic> j) =>
      Pick(j['name'] as String, DateTime.parse(j['at'] as String));
}

class Folder {
  Folder(this.id, this.name, this.items, this.picks);
  final String id;
  String name;
  final List<String> items;
  final List<Pick> picks; // 오래된 것부터

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'items': items,
        'picks': [for (final p in picks) p.toJson()],
      };
  factory Folder.fromJson(Map<String, dynamic> j) => Folder(
        j['id'] as String,
        j['name'] as String,
        [for (final s in j['items'] as List) s as String],
        [for (final p in j['picks'] as List) Pick.fromJson(p as Map<String, dynamic>)],
      );
}

/// 폴더·후보·기록을 폰 안(SharedPreferences)에 JSON 하나로 저장한다.
// ponytail: 바꿀 때마다 전체를 다시 쓴다. 두 사람이 쓰는 몇 KB라 충분하고, 커지면 sqflite로.
class Store extends ChangeNotifier {
  static const _key = 'folders_v1';
  static const _soundKey = 'sound_on';
  final List<Folder> folders = [];
  SharedPreferences? _prefs;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_key);
    folders
      ..clear()
      ..addAll(decode(raw));
    notifyListeners();
  }

  static List<Folder> decode(String? raw) => raw == null
      ? []
      : [for (final f in jsonDecode(raw) as List) Folder.fromJson(f as Map<String, dynamic>)];

  static String encode(List<Folder> folders) =>
      jsonEncode([for (final f in folders) f.toJson()]);

  Folder? byId(String id) {
    for (final f in folders) {
      if (f.id == id) return f;
    }
    return null;
  }

  Folder addFolder(String name) {
    final f = Folder(DateTime.now().microsecondsSinceEpoch.toString(), name, [], []);
    folders.add(f);
    _save();
    return f;
  }

  void renameFolder(Folder f, String name) {
    f.name = name;
    _save();
  }

  void deleteFolder(Folder f) {
    folders.remove(f);
    _save();
  }

  void addItem(Folder f, String name) {
    if (f.items.length >= maxItems) return;
    f.items.add(name);
    _save();
  }

  void renameItem(Folder f, int i, String name) {
    f.items[i] = name;
    _save();
  }

  void removeItem(Folder f, int i) {
    f.items.removeAt(i);
    _save();
  }

  /// 핀이 딸깍판을 칠 때 소리를 낼지. 처음에는 켜져 있다.
  bool get soundOn => _prefs?.getBool(_soundKey) ?? true;
  set soundOn(bool on) {
    _prefs?.setBool(_soundKey, on);
    notifyListeners();
  }

  void addPick(Folder f, String name) {
    f.picks.add(Pick(name, DateTime.now()));
    _save();
  }

  void _save() {
    _prefs?.setString(_key, encode(folders));
    notifyListeners();
  }
}

final store = Store();

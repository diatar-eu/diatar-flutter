import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum SongSearchKeyboardPreference {
  toolbar('ToolbarSongSearchUseTextKeyboard'),
  songList('SongListSearchUseTextKeyboard');

  const SongSearchKeyboardPreference(this._key);

  final String _key;

  Future<bool> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_key) ?? false;
    } on PlatformException catch (error) {
      debugPrint(
        'Could not load song search keyboard preference ($name): $error',
      );
      return false;
    }
  }

  Future<void> save(bool useTextKeyboard) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setBool(_key, useTextKeyboard)) {
        debugPrint('Could not save song search keyboard preference ($name).');
      }
    } on PlatformException catch (error) {
      debugPrint(
        'Could not save song search keyboard preference ($name): $error',
      );
    }
  }
}

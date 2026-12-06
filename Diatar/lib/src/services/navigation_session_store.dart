import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef NavigationSession = ({
  int viewMode,
  int layoutMode,
  String? bookFileName,
  int songIndex,
  int verseIndex,
  String? orderSetId,
  int orderCursor,
  bool orderSelected,
});

class NavigationSessionStore {
  static const String _key = 'NavigationSession';

  Future<NavigationSession?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final String? encoded = prefs.getString(_key);
    if (encoded == null) {
      return null;
    }
    try {
      final Object? decoded = jsonDecode(encoded);
      if (decoded
          case {
            'viewMode': final int viewMode,
            'layoutMode': final int layoutMode,
            'bookFileName': final String? bookFileName,
            'songIndex': final int songIndex,
            'verseIndex': final int verseIndex,
            'orderSetId': final String? orderSetId,
            'orderCursor': final int orderCursor,
            'orderSelected': final bool orderSelected,
          }
          when (viewMode == 0 || viewMode == 1) &&
              (layoutMode == 0 || layoutMode == 1) &&
              songIndex >= 0 &&
              verseIndex >= 0 &&
              orderCursor >= -1) {
        return (
          viewMode: viewMode,
          layoutMode: layoutMode,
          bookFileName: bookFileName,
          songIndex: songIndex,
          verseIndex: verseIndex,
          orderSetId: orderSetId,
          orderCursor: orderCursor,
          orderSelected: orderSelected,
        );
      }
      throw const FormatException('Invalid navigation session');
    } on FormatException catch (error) {
      debugPrint('Unable to restore navigation session: $error');
      return null;
    }
  }

  Future<void> save(NavigationSession session) async {
    final prefs = await SharedPreferences.getInstance();
    final bool saved = await prefs.setString(
      _key,
      jsonEncode(<String, Object?>{
        'viewMode': session.viewMode,
        'layoutMode': session.layoutMode,
        'bookFileName': session.bookFileName,
        'songIndex': session.songIndex,
        'verseIndex': session.verseIndex,
        'orderSetId': session.orderSetId,
        'orderCursor': session.orderCursor,
        'orderSelected': session.orderSelected,
      }),
    );
    if (!saved) {
      throw StateError('Unable to save navigation session');
    }
  }
}

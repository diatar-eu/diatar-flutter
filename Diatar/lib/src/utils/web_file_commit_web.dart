import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

Future<void> commitWebFiles(
  String databaseName,
  Map<String, List<int>> writes,
  Set<Object> deletes,
) async {
  if (writes.isEmpty && deletes.isEmpty) return;
  final request = web.window.indexedDB.open(databaseName);
  final opened = Completer<web.IDBDatabase>();
  request.onupgradeneeded = ((web.Event _) {
    (request.result as web.IDBDatabase).createObjectStore('box');
  }).toJS;
  request.onsuccess = ((web.Event _) {
    opened.complete(request.result as web.IDBDatabase);
  }).toJS;
  request.onerror = ((web.Event _) {
    opened.completeError(_storageError(request.error));
  }).toJS;
  final database = await opened.future;
  try {
    final transaction = database.transaction('box'.toJS, 'readwrite');
    final store = transaction.objectStore('box');
    final completed = Completer<void>();
    Object? writeError;
    StackTrace? writeStack;
    transaction.oncomplete = ((web.Event _) => completed.complete()).toJS;
    transaction.onabort = ((web.Event _) {
      completed.completeError(
        writeError ?? _storageError(transaction.error),
        writeStack,
      );
    }).toJS;
    try {
      for (final entry in writes.entries) {
        store.put(_encodeHiveBytes(entry.value), entry.key.toJS);
      }
      for (final key in deletes) {
        store.delete(key.jsify());
      }
    } catch (error, stackTrace) {
      writeError = error;
      writeStack = stackTrace;
      transaction.abort();
    }
    await completed.future;
  } finally {
    database.close();
  }
}

StateError _storageError(web.DOMException? error) => StateError(
  error == null
      ? 'IndexedDB transaction aborted'
      : '${error.name}: ${error.message}',
);

JSAny _encodeHiveBytes(List<int> bytes) {
  // Hive uses this byte prefix for serialized values rather than raw buffers.
  if (bytes.length >= 2 && bytes[0] == 0x90 && bytes[1] == 0xA9) {
    return bytes.jsify()!;
  }
  if (bytes is Uint8List &&
      bytes.offsetInBytes == 0 &&
      bytes.lengthInBytes == bytes.buffer.lengthInBytes) {
    return bytes.buffer.toJS;
  }
  return Uint8List.fromList(bytes).buffer.toJS;
}

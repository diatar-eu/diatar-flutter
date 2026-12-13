Future<void> commitWebFiles(
  String databaseName,
  Map<String, List<int>> writes,
  Set<Object> deletes,
) async {
  throw UnsupportedError('IndexedDB is only available on the web');
}

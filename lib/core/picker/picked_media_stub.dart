/// Web stub: the browser picker hands over in-memory files, nothing to move.
Future<List<String>> relocatePickedMedia(List<String> paths) async => paths;

Future<List<String>> nameGalleryPicks(List<String> paths) async => paths;

Future<void> deletePickedCopies(List<String> paths) async {}

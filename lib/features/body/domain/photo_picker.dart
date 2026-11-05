import 'body.dart';

/// Where a new progress photo comes from.
enum PhotoSource { camera, gallery }

/// Takes or picks one image and returns the path of a file holding it, or null when the user
/// cancels. A seam over the platform picker, so tests can hand back a file of their own.
abstract interface class PhotoPicker {
  Future<String?> pick(PhotoSource source);
}

/// The pair shown first on the compare screen: the oldest and newest photo of one pose when some
/// pose has two or more (the newest photo's pose first, then the pose with the most photos), else
/// the oldest and newest overall. Null with fewer than two photos. [photos] may be in any order.
(ProgressPhoto, ProgressPhoto)? defaultComparePair(List<ProgressPhoto> photos) {
  if (photos.length < 2) return null;
  final sorted = [...photos]..sort((a, b) => a.takenAt.compareTo(b.takenAt));
  final byPose = <PhotoPose, List<ProgressPhoto>>{};
  for (final p in sorted) {
    if (p.pose != null) byPose.putIfAbsent(p.pose!, () => []).add(p);
  }
  final candidates = [
    for (final e in byPose.entries)
      if (e.value.length >= 2) e
  ];
  if (candidates.isNotEmpty) {
    final newestPose = sorted.last.pose;
    final pick = candidates.where((e) => e.key == newestPose).firstOrNull ??
        (candidates..sort((a, b) => b.value.length.compareTo(a.value.length))).first;
    return (pick.value.first, pick.value.last);
  }
  return (sorted.first, sorted.last);
}

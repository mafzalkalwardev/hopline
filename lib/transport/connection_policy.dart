/// Only the phone whose display name sorts first asks to connect.
///
/// Both phones advertise and discover, so if both call requestConnection
/// the Nearby stack collides and the link is slow. Equal names still both
/// request, because there is no shared device id until the link exists.
bool shouldRequestNearbyConnection({
  required String localName,
  required String remoteName,
}) {
  final order = localName.compareTo(remoteName);
  if (order < 0) {
    return true;
  }
  if (order > 0) {
    return false;
  }
  return true;
}

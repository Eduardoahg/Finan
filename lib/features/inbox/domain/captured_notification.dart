/// A notification handed over by the Android listener. Untrusted text.
final class CapturedNotification {
  const CapturedNotification({
    required this.id,
    required this.packageName,
    required this.appLabel,
    required this.postedAtMs,
    required this.notificationKey,
    required this.text,
  });

  final String id;
  final String packageName;
  final String appLabel;
  final int postedAtMs;
  final String notificationKey;
  final String text;

  static const _keys = {'id', 'packageName', 'appLabel', 'postedAtMs', 'notificationKey', 'text'};

  /// Null when a field is missing, has the wrong type, or there are extras.
  static CapturedNotification? fromMap(Map<Object?, Object?> map) {
    if (map.length != _keys.length || !map.keys.every(_keys.contains)) return null;
    final id = map['id'];
    final packageName = map['packageName'];
    final appLabel = map['appLabel'];
    final postedAtMs = map['postedAtMs'];
    final notificationKey = map['notificationKey'];
    final text = map['text'];
    if (id is! String ||
        packageName is! String ||
        appLabel is! String ||
        postedAtMs is! int ||
        notificationKey is! String ||
        text is! String) {
      return null;
    }
    return CapturedNotification(
      id: id,
      packageName: packageName,
      appLabel: appLabel,
      postedAtMs: postedAtMs,
      notificationKey: notificationKey,
      text: text,
    );
  }
}

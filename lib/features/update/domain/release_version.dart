/// A published version, `X.Y.Z`.
class ReleaseVersion implements Comparable<ReleaseVersion> {
  const ReleaseVersion(this.major, this.minor, this.patch);

  static final RegExp _format = RegExp(r'^(\d{1,5})\.(\d{1,5})\.(\d{1,5})$');

  /// Null unless [text] is exactly `X.Y.Z`.
  static ReleaseVersion? tryParse(String text) {
    final m = _format.firstMatch(text);
    if (m == null) return null;
    return ReleaseVersion(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
  }

  final int major;
  final int minor;
  final int patch;

  bool operator >(ReleaseVersion other) => compareTo(other) > 0;

  @override
  int compareTo(ReleaseVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  @override
  bool operator ==(Object other) => other is ReleaseVersion && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}

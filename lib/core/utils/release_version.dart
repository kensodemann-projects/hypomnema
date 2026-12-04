/// The label is a `v` prefix plus the version name, with no build number.
String releaseVersionLabel(String version) {
  final name = version.split('+').first;
  return 'v$name';
}

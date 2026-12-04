import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/core/utils/release_version.dart';

void main() {
  test('Given a version with a build suffix, when the label is read, then it is v plus the name', () {
    // Given, when
    final result = releaseVersionLabel('0.1.1+2');

    // Then
    expect(result, 'v0.1.1');
  });

  test('Given a version with no build suffix, when the label is read, then it is v plus that name', () {
    // Given, when
    final result = releaseVersionLabel('0.1.0');

    // Then
    expect(result, 'v0.1.0');
  });

  test('Given a longer version with a build suffix, when the label is read, then the build number is dropped', () {
    // Given, when
    final result = releaseVersionLabel('2.37.132+10432');

    // Then
    expect(result, 'v2.37.132');
  });

  test('Given an empty version, when the label is read, then an empty string is returned', () {
    // Given, when
    final result = releaseVersionLabel('');

    // Then
    expect(result, '');
  });
}

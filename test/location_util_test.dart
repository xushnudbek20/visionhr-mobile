import 'package:flutter_test/flutter_test.dart';
import 'package:hr_mobile/core/utils/location_util.dart';

void main() {
  test('parses coordinate strings and default radius', () {
    final location =
        OfficeLocation.fromJson({'id': 7, 'location': '41.3111, 69.2797'});
    expect(location?.latitude, 41.3111);
    expect(location?.longitude, 69.2797);
    expect(location?.radius, 250);
  });

  test('swaps reversed coordinates and rejects invalid coordinates', () {
    final swapped =
        OfficeLocation.fromJson({'id': '8', 'latitude': 120, 'longitude': 41});
    expect(swapped?.latitude, 41);
    expect(swapped?.longitude, 120);
    expect(OfficeLocation.fromJson({'id': 9, 'location': '999,999'}), isNull);
    expect(OfficeLocation.fromJson({'id': 10}), isNull);
  });

  test('uses a positive radius only', () {
    expect(
        OfficeLocation.fromJson(
            {'id': 1, 'latitude': 41, 'longitude': 69, 'radius': -10})?.radius,
        250);
    expect(
        OfficeLocation.fromJson(
            {'id': 1, 'latitude': 41, 'longitude': 69, 'radius': '75'})?.radius,
        75);
  });
}

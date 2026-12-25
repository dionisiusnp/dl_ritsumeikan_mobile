import 'package:dl_ritsumeikan_mobile/core/campus_time.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('converts campus-local forecast slot to the correct UTC instant', () {
    final tokyo = arrivalFromCampusSlot(
      DateTime(2026, 12, 26),
      '08:00',
      'Asia/Tokyo',
    );
    expect(tokyo.toUtc(), DateTime.utc(2026, 12, 25, 23, 0));
    expect(campusLocalTime(tokyo, 'Asia/Tokyo'), DateTime.utc(2026, 12, 26, 8, 0));

    final jakarta = arrivalFromCampusSlot(
      DateTime(2026, 12, 26),
      '08:00',
      'Asia/Jakarta',
    );
    expect(jakarta.toUtc(), DateTime.utc(2026, 12, 26, 1, 0));
    expect(campusLocalTime(jakarta, 'Asia/Jakarta'), DateTime.utc(2026, 12, 26, 8, 0));
  });
}

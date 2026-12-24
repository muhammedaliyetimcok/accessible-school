import 'package:app/screens/active_navigation_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('encodes Turkish destinations and uses walking directions', () {
    final uri = walkingDirections(' Kadıköy & Moda ');
    expect(uri.scheme, 'https');
    expect(uri.host, 'www.google.com');
    expect(uri.queryParameters['destination'], 'Kadıköy & Moda');
    expect(uri.queryParameters['travelmode'], 'walking');
  });
}

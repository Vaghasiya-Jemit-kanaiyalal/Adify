import 'package:flutter_test/flutter_test.dart';
import 'package:postermint/core/security/order_link_validator.dart';

void main() {
  group('OrderLinkValidator security checks', () {
    test('accepts valid https website, Swiggy, and Zomato links', () {
      expect(
        OrderLinkValidator.validate(
          OrderLinkType.website,
          'https://spicebite.in/order',
        ),
        isA<ValidOrderLink>(),
      );
      expect(
        OrderLinkValidator.validate(
          OrderLinkType.swiggy,
          'https://www.swiggy.com/restaurants/spice-bite-12345',
        ),
        isA<ValidOrderLink>(),
      );
      expect(
        OrderLinkValidator.validate(
          OrderLinkType.zomato,
          'https://www.zomato.com/ahmedabad/spice-bite',
        ),
        isA<ValidOrderLink>(),
      );
    });

    test('rejects javascript, http, data, userinfo, and localhost URLs', () {
      const List<String> bad = <String>[
        'javascript:alert(1)',
        'http://spicebite.in',
        'data:text/html,<script>alert(1)</script>',
        'https://user:pass@spicebite.in',
        'https://localhost/admin',
        'https://127.0.0.1/test',
        'https://192.168.1.1/router',
      ];
      for (final String url in bad) {
        expect(
          OrderLinkValidator.validate(OrderLinkType.website, url),
          isA<InvalidOrderLink>(),
          reason: 'Should reject $url',
        );
      }
    });

    test('rejects domain suffix spoofing on Swiggy and Zomato links', () {
      expect(
        OrderLinkValidator.validate(
          OrderLinkType.swiggy,
          'https://swiggy.com.evil.example/phish',
        ),
        isA<InvalidOrderLink>(),
      );
      expect(
        OrderLinkValidator.validate(
          OrderLinkType.zomato,
          'https://fakezomato.com/order',
        ),
        isA<InvalidOrderLink>(),
      );
    });
  });
}

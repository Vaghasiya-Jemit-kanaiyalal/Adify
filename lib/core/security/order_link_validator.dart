/// Supported direct-action redirect buttons placed optionally at the bottom
/// of a PosterMint card, poster, menu, or story.
enum OrderLinkType {
  website('Visit Website', 0xFF2563EB),
  swiggy('Order on Swiggy', 0xFFFC8019),
  zomato('Order on Zomato', 0xFFE23744);

  const OrderLinkType(this.label, this.colorValue);
  final String label;
  final int colorValue;
}

enum OrderLinkStyle {
  button('Button'),
  text('Text link');

  const OrderLinkStyle(this.label);
  final String label;
}

enum OrderLinkShape {
  pill('Pill'),
  rounded('Rounded'),
  square('Square'),
  oval('Oval');

  const OrderLinkShape(this.label);
  final String label;
}

enum OrderLinkSize {
  small('Small', 0.072, 0.40),
  medium('Medium', 0.095, 0.44),
  large('Large', 0.125, 0.48);

  const OrderLinkSize(this.label, this.barHeightFrac, this.fontFactor);
  final String label;
  final double barHeightFrac;
  final double fontFactor;
}

class OrderLink {
  const OrderLink({
    required this.type,
    required this.url,
    this.customLabel,
    this.xFrac,
    this.yFrac,
    this.wFrac,
    this.hFrac,
  });

  final OrderLinkType type;
  final String url;
  final String? customLabel;

  /// Optional independent top-left + size fractions (`0..1`).
  /// When null, buttons auto-arrange evenly across the bottom strip.
  final double? xFrac;
  final double? yFrac;
  final double? wFrac;
  final double? hFrac;

  static const int maxLabelLength = 40;

  String get displayLabel {
    final String raw = (customLabel ?? '').trim();
    if (raw.isEmpty) {
      return type.label;
    }
    return raw.length <= maxLabelLength ? raw : raw.substring(0, maxLabelLength);
  }
}

enum OrderLinkColorMode {
  matchCard('Match Card'),
  brand('Brand'),
  custom('Custom');

  const OrderLinkColorMode(this.label);
  final String label;
}

class OrderLinkBarConfig {
  const OrderLinkBarConfig({
    this.links = const <OrderLink>[],
    this.style = OrderLinkStyle.button,
    this.shape = OrderLinkShape.pill,
    this.size = OrderLinkSize.medium,
    this.colorMode = OrderLinkColorMode.matchCard,
    this.customColorHex,
  });

  final List<OrderLink> links;
  final OrderLinkStyle style;
  final OrderLinkShape shape;
  final OrderLinkSize size;
  final OrderLinkColorMode colorMode;
  final String? customColorHex;

  bool get isEmpty => links.isEmpty;
  bool get isNotEmpty => links.isNotEmpty;
}

sealed class OrderLinkValidation {
  const OrderLinkValidation();
}

final class ValidOrderLink extends OrderLinkValidation {
  const ValidOrderLink(this.normalizedUrl);
  final String normalizedUrl;
}

final class InvalidOrderLink extends OrderLinkValidation {
  const InvalidOrderLink(this.reason);
  final String reason;
}

/// Strict allowlist validator preventing `javascript:`, `http:`, `data:`,
/// `intent:`, userinfo phishing, loopback/private-IP SSRF-style redirects,
/// and domain suffix spoofing (e.g. `swiggy.com.evil.com`).
class OrderLinkValidator {
  const OrderLinkValidator._();

  static const int maxUrlLength = 300;
  static final RegExp _controlChars = RegExp(r'[\x00-\x1F\x7F\s]');
  static final RegExp _ipv4Literal = RegExp(r'^\d{1,3}(\.\d{1,3}){3}$');

  static OrderLinkValidation validate(OrderLinkType type, String raw) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return const InvalidOrderLink('URL is empty.');
    }
    if (trimmed.length > maxUrlLength) {
      return const InvalidOrderLink('URL must be 300 characters or less.');
    }
    if (_controlChars.hasMatch(trimmed)) {
      return const InvalidOrderLink('URL cannot contain spaces or control characters.');
    }

    final Uri? uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
      return const InvalidOrderLink('Enter a valid https:// link.');
    }
    if (uri.scheme.toLowerCase() != 'https') {
      return const InvalidOrderLink('Only secure https:// links are allowed.');
    }
    if (uri.userInfo.isNotEmpty) {
      return const InvalidOrderLink('Credentials inside URLs are not allowed.');
    }

    final String host = uri.host.toLowerCase();
    if (host.isEmpty || !host.contains('.') || host.contains(':')) {
      return const InvalidOrderLink('Enter a valid public domain name.');
    }
    if (host == 'localhost' ||
        host.endsWith('.localhost') ||
        host.endsWith('.local') ||
        _ipv4Literal.hasMatch(host)) {
      return const InvalidOrderLink('Local or IP-address links are not allowed.');
    }

    switch (type) {
      case OrderLinkType.swiggy:
        if (!_matchesDomain(host, 'swiggy.com')) {
          return const InvalidOrderLink('Use a valid swiggy.com https:// link.');
        }
      case OrderLinkType.zomato:
        if (!_matchesDomain(host, 'zomato.com')) {
          return const InvalidOrderLink('Use a valid zomato.com https:// link.');
        }
      case OrderLinkType.website:
        break;
    }

    return ValidOrderLink(uri.toString());
  }

  static bool _matchesDomain(String host, String rootDomain) {
    return host == rootDomain || host.endsWith('.$rootDomain');
  }
}

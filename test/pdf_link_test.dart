import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:postermint/core/security/order_link_validator.dart';
import 'package:postermint/features/export/export_service.dart';
import 'package:postermint_renderer/postermint_renderer.dart';

void main() {
  test('wrapPngInPdf emits clickable Swiggy URI link annotation', () async {
    // 1x1 transparent PNG
    final Uint8List tinyPng = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
    );
    final Uint8List pdfBytes = await const ExportService().wrapPngInPdf(
      pngBytes: tinyPng,
      canvasSize: const CanvasSize(w: 89, h: 51, unit: CanvasUnit.mm, bleed: 3),
      orderLinkBar: const OrderLinkBarConfig(
        links: <OrderLink>[
          OrderLink(
            type: OrderLinkType.swiggy,
            url: 'https://www.swiggy.com/restaurants/demo-shop',
          ),
        ],
      ),
    );
    final String pdfText = latin1.decode(pdfBytes);
    expect(pdfText, contains('/Subtype/Link'));
    expect(
      pdfText,
      contains('/URI(https://www.swiggy.com/restaurants/demo-shop)'),
    );
    final RegExpMatch? rectMatch =
        RegExp(r'/Rect\[([^\]]+)\]').firstMatch(pdfText);
    expect(rectMatch, isNotNull);
    // Print coordinates cleanly only if test debug desired:
    // Page is ~269pt x 170pt; bottom link button should sit in lower half (y < 85pt).
    final List<double> nums = rectMatch!
        .group(1)!
        .trim()
        .split(RegExp(r'\s+'))
        .map(double.parse)
        .toList();
    expect(nums.length, 4);
    expect(nums[1], lessThan(85));
    expect(nums[2] - nums[0], greaterThan(40));
    expect(nums[3] - nums[1], greaterThan(8));
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:postermint_renderer/postermint_renderer.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/poster_mint_ui.dart';
import '../../data/contracts/models.dart';
import 'scene_canvas.dart';

class GalleryScreen extends ConsumerWidget {
  const GalleryScreen({super.key});

  static const List<(String, String)> _filters = <(String, String)>[
    ('all', 'All'),
    ('visiting_card', 'Cards'),
    ('poster_a4', 'A4 Posters'),
    ('social_story', 'Stories'),
    ('menu_card', 'Menu Cards'),
    ('square_post', 'Square'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings strings = ref.watch(appStringsProvider);
    final String activeFilter = ref.watch(galleryFormatFilterProvider);
    final AsyncValue<List<TemplateCatalogItem>> templatesAsync =
        ref.watch(templateGalleryProvider);
    final BusinessProfile? business =
        ref.watch(businessProfileProvider).valueOrNull;

    final Map<String, String> businessTexts = <String, String>{};
    if (business?.name.trim().isNotEmpty == true) {
      businessTexts['business.name'] = business!.name;
    }
    if (business?.tagline.trim().isNotEmpty == true) {
      businessTexts['business.tagline'] = business!.tagline;
    }
    if (business?.phone.trim().isNotEmpty == true) {
      businessTexts['business.phone'] = business!.phone;
    }
    if (business?.address.trim().isNotEmpty == true) {
      businessTexts['business.address'] = business!.address;
    }
    final TemplateBindings previewBindings = TemplateBindings(
      texts: businessTexts,
    );

    return Scaffold(
      backgroundColor: AppTheme.surfaceSubtle,
      appBar: AppBar(title: Text(strings.navTemplates)),
      body: Column(
        children: <Widget>[
          Container(
            height: 56,
            color: AppTheme.surfaceWhite,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (BuildContext context, int index) {
                final (String key, String fallbackLabel) = _filters[index];
                final String label =
                    key == 'all' ? strings.filterAll : fallbackLabel;
                final bool selected = activeFilter == key;
                return ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  onSelected: (_) {
                    ref.read(galleryFormatFilterProvider.notifier).state = key;
                  },
                );
              },
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: templatesAsync.when(
              data: (List<TemplateCatalogItem> items) => ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.xl,
                ),
                itemCount: items.length + 1,
                separatorBuilder: (_, int idx) =>
                    SizedBox(height: idx == 0 ? AppSpacing.md : AppSpacing.lg),
                itemBuilder: (BuildContext context, int index) {
                  if (index == 0) {
                    return Text(
                      '${items.length} templates ready offline',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.inkMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    );
                  }
                  final TemplateCatalogItem item = items[index - 1];
                  return SoftCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceTint,
                            borderRadius:
                                BorderRadius.circular(AppRadii.control + 2),
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 220),
                            child: Center(
                              child: SceneCanvas(
                                schema: item.schema,
                                bindings: _bindingsForItem(item, previewBindings),
                                dpi: 96,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    item.title,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.brandBlueSoft,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '${_formatBadge(item.format)} • ${_sizeSpec(item.schema.size)}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.brandBlue,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 40),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 14),
                              ),
                              onPressed: () =>
                                  context.push('/compose/${item.id}'),
                              child: Text(strings.useTemplate),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => Center(child: Text(strings.errStorage)),
            ),
          ),
        ],
      ),
    );
  }

  static TemplateBindings _bindingsForItem(
    TemplateCatalogItem item,
    TemplateBindings businessOverrides,
  ) {
    final Map<String, String> texts = <String, String>{
      ...businessOverrides.texts,
    };
    if (item.id == 'tpl_visiting_card_burger' ||
        item.id == 'tpl_offer_poster_momos' ||
        item.id == 'tpl_social_story_pizza') {
      texts.putIfAbsent('business.name', () => 'Spice Bite');
      texts.putIfAbsent('business.tagline', () => 'Fresh & Hot');
      texts.putIfAbsent('business.phone', () => '+91 98XXX XXXXX');
      texts.putIfAbsent('business.address', () => 'Main Market Road');
      texts.putIfAbsent('offer.headline', () => 'COMBO OFFER');
      texts.putIfAbsent('offer.price', () => '₹99');
      texts.putIfAbsent('offer.subtext', () => 'Order fresh today');
      texts.putIfAbsent('menu.item1', () => 'Classic Cheese Pizza');
    }
    return TemplateBindings(texts: texts);
  }

  static String _formatBadge(String format) => switch (format) {
        'visiting_card' => 'Visiting Card',
        'poster_a4' => 'A4 Poster',
        'social_story' => 'WA Story',
        'menu_card' => 'Menu Card',
        'square_post' => 'Square Post',
        _ => format,
      };

  static String _sizeSpec(CanvasSize size) => size.unit == CanvasUnit.mm
      ? '${size.w.round()}×${size.h.round()} mm'
      : '${size.w.round()}×${size.h.round()} px';
}

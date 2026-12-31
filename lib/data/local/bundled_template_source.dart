import 'package:flutter/services.dart';
import 'package:postermint_renderer/postermint_renderer.dart';

import '../contracts/models.dart';

class _TemplateAssetSpec {
  const _TemplateAssetSpec({
    required this.id,
    required this.title,
    required this.category,
    required this.format,
    required this.version,
    required this.isPremium,
    required this.assetPath,
  });

  final String id;
  final String title;
  final String category;
  final String format;
  final int version;
  final bool isPremium;
  final String assetPath;
}

/// Loads and validates PosterMint's bundled fast-food templates strictly
/// through `TemplateValidator.parseJson` (`packages/renderer`).
class BundledTemplateSource {
  const BundledTemplateSource({AssetBundle? bundle}) : _bundle = bundle;

  final AssetBundle? _bundle;

  static const List<_TemplateAssetSpec> _specs = <_TemplateAssetSpec>[
    // Visiting Cards (4)
    _TemplateAssetSpec(
      id: 'tpl_visiting_card_burger',
      title: 'Burger Visiting Card',
      category: 'fast_food',
      format: 'visiting_card',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/visiting_card_burger.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_visiting_card_chai_dark',
      title: 'Royal Chai Cafe Card',
      category: 'fast_food',
      format: 'visiting_card',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/visiting_card_chai_dark.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_visiting_card_pizza_modern',
      title: 'Hot Slice Pizza Card',
      category: 'fast_food',
      format: 'visiting_card',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/visiting_card_pizza_modern.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_visiting_card_street_mint',
      title: 'Fresh Bite Chaat Card',
      category: 'fast_food',
      format: 'visiting_card',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/visiting_card_street_mint.json',
    ),
    // A4 Offer Posters (7)
    _TemplateAssetSpec(
      id: 'tpl_offer_poster_spotlight_yellow',
      title: 'Black & Yellow Spotlight (A4)',
      category: 'fast_food',
      format: 'poster_a4',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/offer_poster_spotlight_yellow.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_offer_poster_diner_opening',
      title: 'Retro Diner Opening (A4)',
      category: 'fast_food',
      format: 'poster_a4',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/offer_poster_diner_opening.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_offer_poster_sunburst_feast',
      title: 'Vintage Sunburst Carnival (A4)',
      category: 'fast_food',
      format: 'poster_a4',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/offer_poster_sunburst_feast.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_offer_poster_momos',
      title: 'Momos Offer Poster (A4)',
      category: 'fast_food',
      format: 'poster_a4',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/offer_poster_momos.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_offer_poster_biryani_royal',
      title: 'Royal Biryani Feast (A4)',
      category: 'fast_food',
      format: 'poster_a4',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/offer_poster_biryani_royal.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_offer_poster_burger_combo',
      title: 'Mega Burger Combo (A4)',
      category: 'fast_food',
      format: 'poster_a4',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/offer_poster_burger_combo.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_offer_poster_festival_offer',
      title: 'Weekend 25% Off (A4)',
      category: 'fast_food',
      format: 'poster_a4',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/offer_poster_festival_offer.json',
    ),
    // WhatsApp & Instagram Stories (8)
    _TemplateAssetSpec(
      id: 'tpl_social_story_amber_spotlight',
      title: 'Amber Spotlight Story',
      category: 'fast_food',
      format: 'social_story',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/social_story_amber_spotlight.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_social_story_special_teal',
      title: "Today's Special Teal Story",
      category: 'fast_food',
      format: 'social_story',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/social_story_special_teal.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_social_story_minimal_cream',
      title: 'Minimal Cream Menu Story',
      category: 'fast_food',
      format: 'social_story',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/social_story_minimal_cream.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_social_story_dark_promo',
      title: 'Dark Weekend Promo Story',
      category: 'fast_food',
      format: 'social_story',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/social_story_dark_promo.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_social_story_top_bowl',
      title: 'Split Hero Menu Story',
      category: 'fast_food',
      format: 'social_story',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/social_story_top_bowl.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_social_story_pizza',
      title: 'Pizza WhatsApp Story',
      category: 'fast_food',
      format: 'social_story',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/social_story_pizza.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_social_story_flash_sale',
      title: 'Flash Sale 50% Story',
      category: 'fast_food',
      format: 'social_story',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/social_story_flash_sale.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_social_story_cafe_morning',
      title: 'Morning Chai Combo Story',
      category: 'fast_food',
      format: 'social_story',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/social_story_cafe_morning.json',
    ),
    // Menu Cards (6)
    _TemplateAssetSpec(
      id: 'tpl_menu_card_bistro_gold',
      title: '3-Column Bistro Menu (A4)',
      category: 'fast_food',
      format: 'menu_card',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/menu_card_bistro_gold.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_menu_card_cream_classic',
      title: 'Classic Cream Menu (A4)',
      category: 'fast_food',
      format: 'menu_card',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/menu_card_cream_classic.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_menu_card_emerald_street',
      title: 'Street Food Green Menu (A4)',
      category: 'fast_food',
      format: 'menu_card',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/menu_card_emerald_street.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_menu_card_navy_landscape',
      title: 'Navy Landscape Menu (A4)',
      category: 'fast_food',
      format: 'menu_card',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/menu_card_navy_landscape.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_menu_card_snacks',
      title: 'Quick Bites Menu Card',
      category: 'fast_food',
      format: 'menu_card',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/menu_card_snacks.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_menu_card_beverages',
      title: 'Shakes & Coffee Menu',
      category: 'fast_food',
      format: 'menu_card',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/menu_card_beverages.json',
    ),
    // Square Social Posts (2)
    _TemplateAssetSpec(
      id: 'tpl_square_post_combo_deal',
      title: 'Value Combo Deal Post',
      category: 'fast_food',
      format: 'square_post',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/square_post_combo_deal.json',
    ),
    _TemplateAssetSpec(
      id: 'tpl_square_post_grand_opening',
      title: 'Grand Opening Square Post',
      category: 'fast_food',
      format: 'square_post',
      version: 1,
      isPremium: false,
      assetPath: 'assets/templates/square_post_grand_opening.json',
    ),
  ];

  Future<List<TemplateCatalogItem>> loadAll() async {
    final AssetBundle bundle = _bundle ?? rootBundle;
    final List<TemplateCatalogItem> items = <TemplateCatalogItem>[];
    for (final _TemplateAssetSpec spec in _specs) {
      final String rawJson = await bundle.loadString(spec.assetPath);
      final TemplateSchema schema = TemplateValidator.parseJson(rawJson);
      items.add(
        TemplateCatalogItem(
          id: spec.id,
          title: spec.title,
          category: spec.category,
          format: spec.format,
          version: spec.version,
          isPremium: spec.isPremium,
          schema: schema,
        ),
      );
    }
    return List<TemplateCatalogItem>.unmodifiable(items);
  }
}

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:postermint_renderer/postermint_renderer.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/poster_mint_ui.dart';
import '../../data/contracts/models.dart';
import '../consent/consent_sheet.dart';
import '../gallery/scene_canvas.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings strings = ref.watch(appStringsProvider);
    final AppLanguage activeLang = ref.watch(appLanguageProvider);
    final AsyncValue<ConsentRecord?> consentAsync =
        ref.watch(consentRecordProvider);
    final AsyncValue<List<SavedDesign>> designsAsync =
        ref.watch(myDesignsProvider);
    final AsyncValue<List<TemplateCatalogItem>> templatesAsync =
        ref.watch(allTemplatesProvider);
    final BusinessProfile? business =
        ref.watch(businessProfileProvider).valueOrNull;
    final EntitlementInfo? entitlement =
        ref.watch(entitlementProvider).valueOrNull;

    final bool hasConsent = consentAsync.valueOrNull?.isActive ?? false;
    final bool hasBusiness = business?.name.trim().isNotEmpty == true;
    final bool hasDesigns = designsAsync.valueOrNull?.isNotEmpty == true;
    final int completedSteps =
        (hasBusiness ? 1 : 0) + (hasDesigns ? 1 : 0);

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
      appBar: AppBar(
        titleSpacing: AppSpacing.lg,
        title: Image.asset(
          'assets/images/logo.png',
          height: 34,
          fit: BoxFit.contain,
          semanticLabel: strings.appName,
          errorBuilder: (_, __, ___) => Text(
            strings.appName,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppTheme.inkPrimary,
              letterSpacing: -0.4,
            ),
          ),
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            child: PopupMenuButton<AppLanguage>(
              tooltip: strings.languageLabel,
              initialValue: activeLang,
              onSelected: (AppLanguage selected) {
                ref.read(appLanguageProvider.notifier).state = selected;
              },
              itemBuilder: (BuildContext context) => AppLanguage.values
                  .map(
                    (AppLanguage lang) => PopupMenuItem<AppLanguage>(
                      value: lang,
                      child: Text(lang.nativeLabel),
                    ),
                  )
                  .toList(growable: false),
              child: LanguagePillButton(
                label: activeLang.code.toUpperCase(),
                onTap: null,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        children: <Widget>[
          _HeroBanner(
            strings: strings,
            onBrowse: () {
              ref.read(galleryFormatFilterProvider.notifier).state = 'all';
              context.go('/templates');
            },
            onQuickEdit: () => context.push('/compose/tpl_visiting_card_burger'),
          ),
          if (!hasConsent && !consentAsync.isLoading) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            _CompactConsentBanner(
              strings: strings,
              onAgree: () => showDpdpConsentSheet(context),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(title: strings.createByFormat),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 120,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: <Widget>[
                _FormatTile(
                  icon: Icons.badge_outlined,
                  label: strings.formatCard,
                  spec: '89 × 51 mm',
                  onTap: () {
                    ref.read(galleryFormatFilterProvider.notifier).state =
                        'visiting_card';
                    context.go('/templates');
                  },
                ),
                const SizedBox(width: AppSpacing.sm),
                _FormatTile(
                  icon: Icons.description_outlined,
                  label: strings.formatPoster,
                  spec: '210 × 297 mm',
                  onTap: () {
                    ref.read(galleryFormatFilterProvider.notifier).state =
                        'poster_a4';
                    context.go('/templates');
                  },
                ),
                const SizedBox(width: AppSpacing.sm),
                _FormatTile(
                  icon: Icons.smartphone_outlined,
                  label: strings.formatStory,
                  spec: '9:16 HD',
                  onTap: () {
                    ref.read(galleryFormatFilterProvider.notifier).state =
                        'social_story';
                    context.go('/templates');
                  },
                ),
                const SizedBox(width: AppSpacing.sm),
                _FormatTile(
                  icon: Icons.restaurant_menu_outlined,
                  label: strings.formatMenu,
                  spec: 'A4 Menu',
                  onTap: () {
                    ref.read(galleryFormatFilterProvider.notifier).state =
                        'menu_card';
                    context.go('/templates');
                  },
                ),
                const SizedBox(width: AppSpacing.sm),
                _FormatTile(
                  icon: Icons.crop_square_rounded,
                  label: strings.formatSquare,
                  spec: '1080 × 1080',
                  onTap: () {
                    ref.read(galleryFormatFilterProvider.notifier).state =
                        'square_post';
                    context.go('/templates');
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(
            title: strings.starterTemplates,
            actionLabel: strings.seeAll,
            onAction: () {
              ref.read(galleryFormatFilterProvider.notifier).state = 'all';
              context.go('/templates');
            },
          ),
          const SizedBox(height: AppSpacing.md),
          templatesAsync.when(
            data: (List<TemplateCatalogItem> items) => SizedBox(
              height: 256,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(width: AppSpacing.md),
                itemBuilder: (BuildContext context, int index) {
                  final TemplateCatalogItem item = items[index];
                  return _TemplateShowcaseCard(
                    item: item,
                    bindings: _bindingsForHomeCard(item, previewBindings),
                    useLabel: strings.useTemplate,
                    onTap: () => context.push('/compose/${item.id}'),
                  );
                },
              ),
            ),
            loading: () => const SizedBox(
              height: 120,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, __) => SoftCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(strings.errStorage),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(
            title: strings.quickStartTitle,
            metaLabel: strings.stepsCompleted(completedSteps),
          ),
          const SizedBox(height: AppSpacing.md),
          _WorkflowStepCard(
            stepNumber: '1',
            done: hasBusiness,
            title: strings.stepShopTitle,
            subtitle: strings.stepShopSubtitle,
            showStoreWatermark: true,
            onTap: () => context.go('/profile'),
          ),
          const SizedBox(height: AppSpacing.sm),
          _WorkflowStepCard(
            stepNumber: '2',
            done: hasDesigns,
            title: strings.stepEditTitle,
            subtitle: strings.stepEditSubtitle,
            onTap: () => context.go('/templates'),
          ),
          const SizedBox(height: AppSpacing.sm),
          _WorkflowStepCard(
            stepNumber: '3',
            done: false,
            title: strings.stepExportTitle,
            subtitle: strings.stepExportSubtitle,
            onTap: () => context.push('/compose/tpl_visiting_card_burger'),
          ),
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(
            title: strings.recentDesigns,
            actionLabel: hasDesigns ? strings.seeAll : null,
            onAction: () => context.go('/designs'),
          ),
          const SizedBox(height: AppSpacing.md),
          designsAsync.when(
            data: (List<SavedDesign> designs) {
              if (designs.isEmpty) {
                return SoftCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: <Widget>[
                      const _EmptyDesignsGraphic(),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              strings.noDesignsTitle,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              strings.noDesignsYet,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.inkMuted,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 36),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                shape: const StadiumBorder(),
                                side: const BorderSide(
                                  color: AppTheme.borderSubtle,
                                ),
                              ),
                              onPressed: () => context.push(
                                '/compose/tpl_visiting_card_burger',
                              ),
                              icon: const Icon(
                                Icons.add_rounded,
                                size: 17,
                                color: AppTheme.inkPrimary,
                              ),
                              label: Text(
                                strings.quickEdit,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.inkPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }
              return Column(
                children: designs
                    .take(3)
                    .map(
                      (SavedDesign design) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: SoftCard(
                          onTap: () => context.push(
                            '/compose/${design.templateId}?designId=${Uri.encodeComponent(design.id)}',
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md + 2,
                            vertical: AppSpacing.md,
                          ),
                          child: Row(
                            children: <Widget>[
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: AppTheme.brandBlueSoft,
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.control),
                                ),
                                child: const Icon(
                                  Icons.image_outlined,
                                  color: AppTheme.brandBlue,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      design.title,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.inkPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'v${design.templateVersion} • rev ${design.revision}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppTheme.inkMuted,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                    .toList(growable: false),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => SoftCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(strings.errStorage),
            ),
          ),
          if (!(entitlement?.isPro ?? false)) ...<Widget>[
            const SizedBox(height: AppSpacing.xl),
            _ProFooterBanner(
              title: strings.proBannerTitle,
              subtitle: strings.proBannerSubtitle,
              onTap: () => context.push('/billing'),
            ),
          ],
        ],
      ),
    );
  }

  static TemplateBindings _bindingsForHomeCard(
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
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({
    required this.strings,
    required this.onBrowse,
    required this.onQuickEdit,
  });

  final AppStrings strings;
  final VoidCallback onBrowse;
  final VoidCallback onQuickEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppTheme.surfaceStage,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x280F172A),
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: <Widget>[
          // Right-aligned photorealistic cheeseburger & fries background.
          Positioned.fill(
            child: Image.asset(
              'assets/images/hero_burger.jpg',
              fit: BoxFit.cover,
              alignment: const Alignment(0.75, 0.0),
              errorBuilder: (_, __, ___) => const ColoredBox(
                color: AppTheme.surfaceStage,
              ),
            ),
          ),
          // Smooth left-to-right dark navy scrim keeping text super crisp.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  stops: const <double>[0.0, 0.42, 0.68, 1.0],
                  colors: <Color>[
                    const Color(0xFA0F172A),
                    const Color(0xE00F172A),
                    const Color(0x400F172A),
                    const Color(0x100F172A),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // Stacked poster headline localized for EN / HI / GU.
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      strings.heroLine1,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.2,
                        height: 1.08,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.auto_awesome,
                      color: Color(0xFFFACC15),
                      size: 20,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  strings.heroHighlight,
                  style: TextStyle(
                    color: const Color(0xFFFBBF24),
                    fontSize: strings.language == AppLanguage.en ? 31 : 28,
                    fontWeight: FontWeight.w900,
                    fontStyle: strings.language == AppLanguage.en
                        ? FontStyle.italic
                        : FontStyle.normal,
                    letterSpacing: -0.3,
                    height: 1.08,
                    shadows: const <Shadow>[
                      Shadow(
                        color: Color(0x70F59E0B),
                        blurRadius: 14,
                      ),
                      Shadow(
                        color: Color(0x99000000),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  strings.heroLine3,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.1,
                    height: 1.15,
                    shadows: <Shadow>[
                      Shadow(
                        color: Color(0x99000000),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // 3 compact golden-checkmark bullets (EN / HI / GU).
                _HeroCheckRow(text: strings.heroBullet1),
                const SizedBox(height: 4),
                _HeroCheckRow(text: strings.heroBullet2),
                const SizedBox(height: 4),
                _HeroCheckRow(text: strings.heroBullet3),
                const SizedBox(height: 16),
                // Side-by-side primary + frosted glassmorphic CTA buttons.
                Row(
                  children: <Widget>[
                    Expanded(
                      flex: 12,
                      child: SizedBox(
                        height: 44,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.brandBlue,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(AppRadii.control),
                            ),
                            elevation: 0,
                          ),
                          onPressed: onBrowse,
                          icon: const Icon(Icons.grid_view_rounded, size: 17),
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              strings.browseTemplates,
                              maxLines: 1,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 9,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadii.control),
                        child: BackdropFilter(
                          filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                          child: Material(
                            color: const Color(0x52334155),
                            child: InkWell(
                              onTap: onQuickEdit,
                              child: Container(
                                height: 44,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.control),
                                  border: Border.all(
                                    color: const Color(0x70CBD5E1),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: <Widget>[
                                    const Icon(
                                      Icons.bolt_rounded,
                                      size: 17,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          strings.quickEdit,
                                          maxLines: 1,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCheckRow extends StatelessWidget {
  const _HeroCheckRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const Icon(
          Icons.check_rounded,
          color: Color(0xFFFBBF24),
          size: 15,
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            color: Color(0xFFF1F5F9),
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            height: 1.25,
            shadows: <Shadow>[
              Shadow(
                color: Color(0x99000000),
                blurRadius: 4,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CompactConsentBanner extends StatelessWidget {
  const _CompactConsentBanner({
    required this.strings,
    required this.onAgree,
  });

  final AppStrings strings;
  final VoidCallback onAgree;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppTheme.brandBlueSoft,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: const Color(0xFFDBEAFE), width: 1),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  strings.privacyConsentTitle,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  strings.consentPending,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.brandBlue,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              shape: const StadiumBorder(),
            ),
            onPressed: onAgree,
            child: Text(
              strings.acceptConsent,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _FormatTile extends StatelessWidget {
  const _FormatTile({
    required this.icon,
    required this.label,
    required this.spec,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String spec;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 112,
      child: SoftCard(
        radius: 14,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.md,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, color: AppTheme.inkPrimary, size: 28),
            const SizedBox(height: AppSpacing.sm),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              spec,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TemplateShowcaseCard extends StatelessWidget {
  const _TemplateShowcaseCard({
    required this.item,
    required this.bindings,
    required this.useLabel,
    required this.onTap,
  });

  final TemplateCatalogItem item;
  final TemplateBindings bindings;
  final String useLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 186,
      child: SoftCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppSpacing.sm + 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.surfaceTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                clipBehavior: Clip.antiAlias,
                padding: const EdgeInsets.all(6),
                child: Center(
                  child: SceneCanvas(
                    schema: item.schema,
                    bindings: bindings,
                    dpi: 72,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm + 2),
            Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _shortFormat(item.format),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.inkMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: 36,
              child: TextButton(
                style: TextButton.styleFrom(
                  backgroundColor: AppTheme.brandBlueSoft,
                  foregroundColor: AppTheme.brandBlue,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.control),
                  ),
                ),
                onPressed: onTap,
                child: Text(
                  useLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _shortFormat(String format) => switch (format) {
        'visiting_card' => 'Visiting Card',
        'poster_a4' => 'A4 Poster',
        'social_story' => 'WA Story',
        'menu_card' => 'Menu Card',
        'square_post' => 'Square Post',
        _ => format,
      };
}

class _WorkflowStepCard extends StatelessWidget {
  const _WorkflowStepCard({
    required this.stepNumber,
    required this.done,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.showStoreWatermark = false,
  });

  final String stepNumber;
  final bool done;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool showStoreWatermark;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      radius: 14,
      onTap: onTap,
      child: Stack(
        children: <Widget>[
          if (showStoreWatermark)
            Positioned(
              right: 4,
              bottom: -6,
              child: Icon(
                Icons.storefront_rounded,
                size: 64,
                color: AppTheme.brandBlueSoft,
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md + 2,
              vertical: AppSpacing.md + 2,
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: done ? AppTheme.success : AppTheme.brandBlue,
                    shape: BoxShape.circle,
                  ),
                  child: done
                      ? const Icon(Icons.check, size: 17, color: Colors.white)
                      : Text(
                          stepNumber,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.inkMuted,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.inkMuted,
                  size: 20,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyDesignsGraphic extends StatelessWidget {
  const _EmptyDesignsGraphic();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 68,
      height: 68,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Transform.rotate(
            angle: -0.18,
            child: Container(
              width: 48,
              height: 44,
              decoration: BoxDecoration(
                color: AppTheme.surfaceTint,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
            ),
          ),
          Transform.rotate(
            angle: 0.12,
            child: Container(
              width: 48,
              height: 44,
              decoration: BoxDecoration(
                color: AppTheme.surfaceWhite,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.borderStrong),
              ),
              child: const Icon(
                Icons.image_outlined,
                size: 22,
                color: Color(0xFF94A3B8),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProFooterBanner extends StatelessWidget {
  const _ProFooterBanner({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceStage,
        borderRadius: BorderRadius.circular(AppRadii.card),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x1F0F172A),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: <Widget>[
              Positioned(
                right: -24,
                top: -28,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0x282563EB),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md + 4,
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.auto_awesome,
                      color: Color(0xFF60A5FA),
                      size: 26,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              color: Color(0xFFCBD5E1),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: const Color(0x552563EB),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0x7060A5FA),
                          width: 1,
                        ),
                      ),
                      child: const Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

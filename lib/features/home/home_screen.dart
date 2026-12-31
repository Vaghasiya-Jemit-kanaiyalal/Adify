import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:postermint_renderer/postermint_renderer.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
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
    final ThemeData theme = Theme.of(context);

    final bool hasConsent = consentAsync.valueOrNull?.isActive ?? false;
    final bool hasBusiness = business?.name.trim().isNotEmpty == true;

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
      appBar: AppBar(
        titleSpacing: AppSpacing.lg,
        title: Row(
          children: <Widget>[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    AppTheme.brandIndigo,
                    AppTheme.brandIndigoDeep,
                  ],
                ),
                borderRadius: BorderRadius.circular(AppRadii.control),
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(strings.appName),
          ],
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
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
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 2,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.brandIndigoSoft,
                  borderRadius: BorderRadius.circular(AppRadii.control),
                  border: Border.all(color: AppTheme.brandIndigoBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(
                      Icons.translate,
                      size: 15,
                      color: AppTheme.brandIndigo,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      activeLang.code.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.brandIndigoDeep,
                      ),
                    ),
                  ],
                ),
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
          _SectionHeader(title: strings.createByFormat),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 126,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: <Widget>[
                SizedBox(
                  width: 112,
                  child: _FormatCard(
                    icon: Icons.badge_outlined,
                    label: strings.formatCard,
                    spec: '89×51 mm',
                    tint: const Color(0xFFEEF2FF),
                    iconColor: AppTheme.brandIndigo,
                    onTap: () {
                      ref.read(galleryFormatFilterProvider.notifier).state =
                          'visiting_card';
                      context.go('/templates');
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SizedBox(
                  width: 112,
                  child: _FormatCard(
                    icon: Icons.article_outlined,
                    label: strings.formatPoster,
                    spec: '210×297 mm',
                    tint: const Color(0xFFFEF3C7),
                    iconColor: const Color(0xFFB45309),
                    onTap: () {
                      ref.read(galleryFormatFilterProvider.notifier).state =
                          'poster_a4';
                      context.go('/templates');
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SizedBox(
                  width: 112,
                  child: _FormatCard(
                    icon: Icons.smartphone_outlined,
                    label: strings.formatStory,
                    spec: '9:16 HD',
                    tint: const Color(0xFFECFDF5),
                    iconColor: const Color(0xFF047857),
                    onTap: () {
                      ref.read(galleryFormatFilterProvider.notifier).state =
                          'social_story';
                      context.go('/templates');
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SizedBox(
                  width: 112,
                  child: _FormatCard(
                    icon: Icons.restaurant_menu_outlined,
                    label: strings.formatMenu,
                    spec: 'A4 Menu',
                    tint: const Color(0xFFFFEDD5),
                    iconColor: const Color(0xFFC2410C),
                    onTap: () {
                      ref.read(galleryFormatFilterProvider.notifier).state =
                          'menu_card';
                      context.go('/templates');
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SizedBox(
                  width: 112,
                  child: _FormatCard(
                    icon: Icons.crop_square_rounded,
                    label: strings.formatSquare,
                    spec: '1080×1080',
                    tint: const Color(0xFFF3E8FF),
                    iconColor: const Color(0xFF7E22CE),
                    onTap: () {
                      ref.read(galleryFormatFilterProvider.notifier).state =
                          'square_post';
                      context.go('/templates');
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _SectionHeader(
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
              height: 244,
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
            error: (_, __) => Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(strings.errStorage),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _SectionHeader(title: strings.quickStartTitle),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Column(
              children: <Widget>[
                _WorkflowStepRow(
                  stepNumber: '1',
                  done: hasBusiness,
                  title: strings.stepShopTitle,
                  subtitle: strings.stepShopSubtitle,
                  onTap: () => context.go('/profile'),
                ),
                const Divider(height: 1),
                _WorkflowStepRow(
                  stepNumber: '2',
                  done: designsAsync.valueOrNull?.isNotEmpty == true,
                  title: strings.stepEditTitle,
                  subtitle: strings.stepEditSubtitle,
                  onTap: () => context.go('/templates'),
                ),
                const Divider(height: 1),
                _WorkflowStepRow(
                  stepNumber: '3',
                  done: false,
                  title: strings.stepExportTitle,
                  subtitle: strings.stepExportSubtitle,
                  onTap: () =>
                      context.push('/compose/tpl_visiting_card_burger'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _SectionHeader(
            title: strings.recentDesigns,
            actionLabel: (designsAsync.valueOrNull?.isNotEmpty == true)
                ? strings.seeAll
                : null,
            onAction: () => context.go('/designs'),
          ),
          const SizedBox(height: AppSpacing.md),
          designsAsync.when(
            data: (List<SavedDesign> designs) {
              if (designs.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppTheme.brandIndigoSoft,
                                borderRadius:
                                    BorderRadius.circular(AppRadii.control),
                              ),
                              child: const Icon(
                                Icons.design_services_outlined,
                                color: AppTheme.brandIndigo,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                strings.noDesignsYet,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        OutlinedButton.icon(
                          onPressed: () =>
                              context.push('/compose/tpl_visiting_card_burger'),
                          icon: const Icon(Icons.add_circle_outline, size: 18),
                          label: Text(strings.quickEdit),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return Column(
                children: designs
                    .take(3)
                    .map(
                      (SavedDesign design) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Card(
                          child: ListTile(
                            minVerticalPadding: AppSpacing.md,
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppTheme.brandIndigoSoft,
                                borderRadius:
                                    BorderRadius.circular(AppRadii.control),
                              ),
                              child: const Icon(
                                Icons.image_outlined,
                                color: AppTheme.brandIndigo,
                                size: 20,
                              ),
                            ),
                            title: Text(design.title),
                            subtitle: Text(
                              'v${design.templateVersion} • rev ${design.revision}',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push(
                              '/compose/${design.templateId}?designId=${Uri.encodeComponent(design.id)}',
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(growable: false),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(strings.errStorage),
              ),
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
    final ThemeData theme = Theme.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFF4F46E5),
            AppTheme.brandIndigo,
            AppTheme.brandIndigoDeep,
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadii.sheet + 4),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x334338CA),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: <Widget>[
          Positioned(
            right: -36,
            top: -36,
            child: Container(
              width: 140,
              height: 140,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0x1FFFFFFF),
              ),
            ),
          ),
          Positioned(
            right: 24,
            bottom: -48,
            child: Container(
              width: 112,
              height: 112,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0x14FFFFFF),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: const <Widget>[
                    _HeroPill(icon: Icons.print_outlined, label: '300 DPI'),
                    _HeroPill(
                      icon: Icons.wifi_off_outlined,
                      label: 'Offline Ready',
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  strings.homeHeroTitle,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  strings.homeHeroSubtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFFE0E7FF),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: <Widget>[
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppTheme.brandIndigoDeep,
                      ),
                      onPressed: onBrowse,
                      icon: const Icon(Icons.grid_view_rounded, size: 18),
                      label: Text(strings.browseTemplates),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: const Color(0x1FFFFFFF),
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0x66FFFFFF)),
                      ),
                      onPressed: onQuickEdit,
                      icon: const Icon(Icons.bolt, size: 18),
                      label: Text(strings.quickEdit),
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

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: const Color(0x26FFFFFF),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x33FFFFFF)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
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
    final ThemeData theme = Theme.of(context);
    return Card(
      color: AppTheme.surfaceWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.control + 4),
        side: const BorderSide(color: AppTheme.brandIndigoBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: <Widget>[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppTheme.brandIndigoSoft,
                borderRadius: BorderRadius.circular(AppRadii.control),
              ),
              child: const Icon(
                Icons.privacy_tip_outlined,
                color: AppTheme.brandIndigo,
                size: 20,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    strings.privacyConsentTitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.brandIndigoDeep,
                    ),
                  ),
                  Text(
                    strings.consentPending,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: onAgree,
              child: Text(strings.acceptConsent),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

class _FormatCard extends StatelessWidget {
  const _FormatCard({
    required this.icon,
    required this.label,
    required this.spec,
    required this.tint,
    required this.iconColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String spec;
  final Color tint;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.md,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(AppRadii.control + 2),
                ),
                child: Icon(icon, color: iconColor, size: 21),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                spec,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.inkSubtle,
                ),
              ),
            ],
          ),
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
      width: 210,
      child: Card(
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: Container(
                  color: AppTheme.surfaceStage,
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Center(
                    child: SceneCanvas(
                      schema: item.schema,
                      bindings: bindings,
                      dpi: 72,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            _shortFormat(item.format),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.inkSubtle,
                            ),
                          ),
                        ),
                        Text(
                          useLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.brandIndigo,
                          ),
                        ),
                      ],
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

  static String _shortFormat(String format) => switch (format) {
        'visiting_card' => 'Card',
        'poster_a4' => 'A4',
        'social_story' => 'Story',
        'menu_card' => 'Menu',
        'square_post' => 'Square',
        _ => format,
      };
}

class _WorkflowStepRow extends StatelessWidget {
  const _WorkflowStepRow({
    required this.stepNumber,
    required this.done,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String stepNumber;
  final bool done;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      minVerticalPadding: AppSpacing.md,
      leading: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: done ? AppTheme.successSoft : AppTheme.brandIndigoSoft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: done ? const Color(0xFF6EE7B7) : AppTheme.brandIndigoBorder,
          ),
        ),
        child: done
            ? const Icon(Icons.check, size: 17, color: AppTheme.success)
            : Text(
                stepNumber,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.brandIndigoDeep,
                ),
              ),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppTheme.inkPrimary,
        ),
      ),
      subtitle: Text(subtitle),
      trailing: const Icon(
        Icons.chevron_right,
        color: AppTheme.inkSubtle,
        size: 20,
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
    return Material(
      color: AppTheme.surfaceStage,
      borderRadius: BorderRadius.circular(AppRadii.sheet),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF312E81),
                  borderRadius: BorderRadius.circular(AppRadii.control + 2),
                ),
                child: const Icon(
                  Icons.workspace_premium_outlined,
                  color: Color(0xFFFDE047),
                  size: 24,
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
              const Icon(
                Icons.arrow_forward_ios,
                color: Color(0xFF94A3B8),
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

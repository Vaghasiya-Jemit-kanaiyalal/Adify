import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/poster_mint_ui.dart';
import '../../data/contracts/models.dart';

class MyDesignsScreen extends ConsumerWidget {
  const MyDesignsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings strings = ref.watch(appStringsProvider);
    final AsyncValue<List<SavedDesign>> designsAsync =
        ref.watch(myDesignsProvider);

    return Scaffold(
      backgroundColor: AppTheme.surfaceSubtle,
      appBar: AppBar(title: Text(strings.navDesigns)),
      body: designsAsync.when(
        data: (List<SavedDesign> designs) {
          if (designs.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: SoftCard(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: AppTheme.brandBlueSoft,
                          borderRadius: BorderRadius.circular(AppRadii.card),
                        ),
                        child: const Icon(
                          Icons.photo_library_outlined,
                          size: 28,
                          color: AppTheme.brandBlue,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        strings.noDesignsTitle,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        strings.noDesignsYet,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.inkMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      ElevatedButton.icon(
                        onPressed: () => context.go('/templates'),
                        icon: const Icon(Icons.grid_view_rounded, size: 17),
                        label: Text(strings.browseTemplates),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: designs.length,
            separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (BuildContext context, int index) {
              final SavedDesign design = designs[index];
              return SoftCard(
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
                        borderRadius: BorderRadius.circular(AppRadii.control),
                      ),
                      child: const Icon(
                        Icons.design_services_outlined,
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
                            '${design.templateId} • v${design.templateVersion} • rev ${design.revision}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: strings.deleteLabel,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppTheme.inkMuted,
                        size: 20,
                      ),
                      onPressed: () async {
                        final String userId = ref.read(activeUserIdProvider);
                        await ref.read(designRepositoryProvider).deleteDesign(
                              userId: userId,
                              designId: design.id,
                            );
                        ref.invalidate(myDesignsProvider);
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(child: Text(strings.errStorage)),
      ),
    );
  }
}

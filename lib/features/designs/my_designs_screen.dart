import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:postermint_renderer/postermint_renderer.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/poster_mint_ui.dart';
import '../../data/contracts/models.dart';
import '../editor/photo_store.dart';

class MyDesignsScreen extends ConsumerWidget {
  const MyDesignsScreen({super.key});

  Future<void> _renameDesign(
    BuildContext context,
    WidgetRef ref,
    SavedDesign design,
  ) async {
    final TextEditingController controller =
        TextEditingController(text: design.title);
    String? nextTitle;
    try {
      nextTitle = await showDialog<String>(
        context: context,
        builder: (BuildContext ctx) => AlertDialog(
          title: const Text('Rename design'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 80,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Design name',
              hintText: 'e.g. Shop A, Shop B',
            ),
            onSubmitted: (String value) => Navigator.of(ctx).pop(value),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(controller.text),
              child: const Text('Save'),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
    if (nextTitle == null) {
      return;
    }
    final String cleanTitle = TemplateValidator.sanitizeText(nextTitle).trim();
    if (cleanTitle.isEmpty || cleanTitle == design.title) {
      return;
    }
    final String userId = ref.read(activeUserIdProvider);
    await ref.read(designRepositoryProvider).saveDesign(
          SavedDesign(
            id: design.id,
            userId: userId,
            title: cleanTitle,
            templateId: design.templateId,
            templateVersion: design.templateVersion,
            revision: design.revision,
            bindings: design.bindings,
            updatedAt: DateTime.now().toUtc(),
          ),
        );
    ref.invalidate(myDesignsProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Renamed to "$cleanTitle"')),
      );
    }
  }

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
                      tooltip: 'Rename',
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: AppTheme.inkMuted,
                        size: 20,
                      ),
                      onPressed: () => _renameDesign(context, ref, design),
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
                        await deleteDesignPhotos(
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

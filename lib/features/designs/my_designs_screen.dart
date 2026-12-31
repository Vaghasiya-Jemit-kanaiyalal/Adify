import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../data/contracts/models.dart';

class MyDesignsScreen extends ConsumerWidget {
  const MyDesignsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings strings = ref.watch(appStringsProvider);
    final AsyncValue<List<SavedDesign>> designsAsync =
        ref.watch(myDesignsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(strings.navDesigns)),
      body: designsAsync.when(
        data: (List<SavedDesign> designs) {
          if (designs.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppTheme.brandIndigoSoft,
                        borderRadius: BorderRadius.circular(AppRadii.sheet),
                      ),
                      child: const Icon(
                        Icons.collections_bookmark_outlined,
                        size: 30,
                        color: AppTheme.brandIndigo,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      strings.noDesignsYet,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ElevatedButton(
                      onPressed: () => context.go('/templates'),
                      child: Text(strings.browseTemplates),
                    ),
                  ],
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
              return Card(
                child: ListTile(
                  minVerticalPadding: AppSpacing.md,
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.brandIndigoSoft,
                      borderRadius: BorderRadius.circular(AppRadii.control),
                    ),
                    child: const Icon(
                      Icons.design_services_outlined,
                      color: AppTheme.brandIndigo,
                      size: 20,
                    ),
                  ),
                  title: Text(design.title),
                  subtitle: Text(
                    '${design.templateId} • v${design.templateVersion} • rev ${design.revision}',
                  ),
                  onTap: () => context.push(
                    '/compose/${design.templateId}?designId=${Uri.encodeComponent(design.id)}',
                  ),
                  trailing: IconButton(
                    tooltip: strings.deleteLabel,
                    icon: const Icon(
                      Icons.delete_outline,
                      color: AppTheme.inkSubtle,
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

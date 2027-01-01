import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:postermint_renderer/postermint_renderer.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../data/contracts/models.dart';

/// Private write-only feedback / Pro interest modal sheet.
/// Routes strictly to the owner-only `submit-feedback` backend inbox.
Future<void> showFeedbackSheet(
  BuildContext context, {
  required FeedbackKind kind,
  String initialMessage = '',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.surfaceWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.sheet)),
    ),
    builder: (BuildContext ctx) => _FeedbackSheet(
      kind: kind,
      initialMessage: initialMessage,
    ),
  );
}

class _FeedbackSheet extends ConsumerStatefulWidget {
  const _FeedbackSheet({
    required this.kind,
    this.initialMessage = '',
  });

  final FeedbackKind kind;
  final String initialMessage;

  @override
  ConsumerState<_FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends ConsumerState<_FeedbackSheet> {
  late final TextEditingController _messageCtrl;
  final TextEditingController _contactCtrl = TextEditingController();
  FeedbackCategory _category = FeedbackCategory.general;
  bool _sending = false;
  String? _errorText;
  FeedbackDeliveryStatus? _status;

  @override
  void initState() {
    super.initState();
    _messageCtrl = TextEditingController(text: widget.initialMessage);
    if (widget.kind == FeedbackKind.proInterest) {
      _category = FeedbackCategory.proInterest;
    }
  }

  @override
  void dispose() {
    _messageCtrl.dispose();
    _contactCtrl.dispose();
    super.dispose();
  }

  String _categoryLabel(AppStrings strings, FeedbackCategory cat) {
    return switch (cat) {
      FeedbackCategory.general => strings.feedbackCatGeneral,
      FeedbackCategory.bug => strings.feedbackCatBug,
      FeedbackCategory.feature => strings.feedbackCatFeature,
      FeedbackCategory.template => strings.feedbackCatTemplate,
      FeedbackCategory.proInterest => strings.proPriceShort,
    };
  }

  Future<void> _submit() async {
    final AppStrings strings = ref.read(appStringsProvider);
    final String cleanMessage =
        TemplateValidator.sanitizeText(_messageCtrl.text).trim();
    final String cleanContact =
        TemplateValidator.sanitizeText(_contactCtrl.text).trim();

    if (cleanMessage.isEmpty) {
      setState(() => _errorText = strings.feedbackEmptyError);
      return;
    }

    setState(() {
      _sending = true;
      _errorText = null;
      _status = null;
    });

    final FeedbackDeliveryStatus result =
        await ref.read(feedbackRepositoryProvider).submit(
              FeedbackSubmission(
                kind: widget.kind,
                category: _category,
                message: cleanMessage,
                language: strings.language,
                contact: cleanContact.isEmpty ? null : cleanContact,
              ),
            );

    if (!mounted) {
      return;
    }
    setState(() {
      _sending = false;
      _status = result;
    });
    if (result == FeedbackDeliveryStatus.sent) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.feedbackSentSuccess)),
      );
    }
  }

  Future<void> _copyMessage() async {
    final AppStrings strings = ref.read(appStringsProvider);
    final String cleanMessage =
        TemplateValidator.sanitizeText(_messageCtrl.text).trim();
    final String cleanContact =
        TemplateValidator.sanitizeText(_contactCtrl.text).trim();
    final String text = [
      if (widget.kind == FeedbackKind.proInterest)
        'GO Poster Pro Interest (${strings.proPriceShort})'
      else
        'GO Poster Feedback (${_category.wireValue})',
      cleanMessage,
      if (cleanContact.isNotEmpty) 'Contact: $cleanContact',
    ].join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.copiedMessage)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = ref.watch(appStringsProvider);
    final bool isProInterest = widget.kind == FeedbackKind.proInterest;
    final double bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.borderSubtle,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              isProInterest ? strings.proInterestTitle : strings.shareFeedback,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: AppTheme.brandBlueSoft,
                borderRadius: BorderRadius.circular(AppRadii.control),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 16,
                    color: AppTheme.brandBlue,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      strings.feedbackPrivateNote,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.brandBlueDeep,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (!isProInterest) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Text(
                strings.feedbackCategoryLabel,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: const <FeedbackCategory>[
                  FeedbackCategory.general,
                  FeedbackCategory.bug,
                  FeedbackCategory.feature,
                  FeedbackCategory.template,
                ]
                    .map(
                      (FeedbackCategory cat) => ChoiceChip(
                        label: Text(
                          _categoryLabel(strings, cat),
                          style: const TextStyle(fontSize: 12),
                        ),
                        selected: _category == cat,
                        onSelected: (_) => setState(() => _category = cat),
                      ),
                    )
                    .toList(growable: false),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _messageCtrl,
              maxLines: 3,
              maxLength: FeedbackSubmission.maxMessageLength,
              decoration: InputDecoration(
                labelText: strings.feedbackMessageLabel,
                hintText: strings.feedbackMessageHint,
                errorText: _errorText,
              ),
              onChanged: (_) {
                if (_errorText != null) {
                  setState(() => _errorText = null);
                }
              },
            ),
            const SizedBox(height: AppSpacing.xs),
            TextField(
              controller: _contactCtrl,
              maxLength: FeedbackSubmission.maxContactLength,
              decoration: InputDecoration(
                labelText: strings.feedbackContactLabel,
                hintText: strings.feedbackContactHint,
              ),
            ),
            if (_status == FeedbackDeliveryStatus.backendUnavailable) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(AppRadii.control),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      strings.feedbackBackendNotLinked,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF92400E),
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 32),
                      ),
                      onPressed: _copyMessage,
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: Text(strings.copyMessage),
                    ),
                  ],
                ),
              ),
            ] else if (_status == FeedbackDeliveryStatus.failed) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Text(
                strings.feedbackFailed,
                style: const TextStyle(fontSize: 12, color: AppTheme.danger),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            ElevatedButton.icon(
              onPressed: _sending ? null : _submit,
              icon: _sending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 17),
              label: Text(strings.sendFeedback),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sanitizes exported PNG/PDF filenames to prevent path traversal,
/// OS-reserved names, or control-character injection (`S-17`).
class FilenameSanitizer {
  const FilenameSanitizer._();

  static const Set<String> _allowedExtensions = <String>{'png', 'pdf'};
  static const Set<String> _windowsReserved = <String>{
    'con',
    'prn',
    'aux',
    'nul',
    'com1',
    'com2',
    'com3',
    'com4',
    'com5',
    'com6',
    'com7',
    'com8',
    'com9',
    'lpt1',
    'lpt2',
    'lpt3',
    'lpt4',
    'lpt5',
    'lpt6',
    'lpt7',
    'lpt8',
    'lpt9',
  };

  static final RegExp _nonSafeSlugChars = RegExp(r'[^a-zA-Z0-9_-]+');
  static final RegExp _collapseUnderscores = RegExp(r'_+');

  /// Produces a safe basename only (never contains `/` or `\`), e.g.
  /// `PosterMint_spice_burger_20261231_110500.pdf`.
  static String buildExportFilename({
    required String rawName,
    required String extension,
    required DateTime timestampUtc,
    int maxSlugLength = 32,
  }) {
    final String ext = extension.toLowerCase().trim();
    if (!_allowedExtensions.contains(ext)) {
      throw ArgumentError.value(
        extension,
        'extension',
        'Only png and pdf exports are allowed',
      );
    }

    String slug = rawName
        .replaceAll('..', '_')
        .replaceAll(_nonSafeSlugChars, '_')
        .replaceAll(_collapseUnderscores, '_')
        .replaceAll(RegExp(r'^_+|_+$'), '')
        .toLowerCase();

    if (slug.isEmpty || _windowsReserved.contains(slug)) {
      slug = 'design';
    }
    if (slug.length > maxSlugLength) {
      slug = slug.substring(0, maxSlugLength).replaceAll(RegExp(r'_+$'), '');
      if (slug.isEmpty) {
        slug = 'design';
      }
    }

    final String y = timestampUtc.year.toString().padLeft(4, '0');
    final String mo = timestampUtc.month.toString().padLeft(2, '0');
    final String d = timestampUtc.day.toString().padLeft(2, '0');
    final String h = timestampUtc.hour.toString().padLeft(2, '0');
    final String mi = timestampUtc.minute.toString().padLeft(2, '0');
    final String s = timestampUtc.second.toString().padLeft(2, '0');

    return 'PosterMint_${slug}_$y$mo${d}_$h$mi$s.$ext';
  }
}

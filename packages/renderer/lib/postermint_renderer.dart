/// Public API for the pure-Dart PosterMint renderer.
///
/// This package intentionally has zero imports of Flutter UI, Supabase, Drift,
/// HTTP clients, or platform plugins.
library postermint_renderer;

export 'src/export/filename_sanitizer.dart';
export 'src/layout/layout_engine.dart';
export 'src/painter/scene_graph.dart';
export 'src/schema/contrast.dart';
export 'src/schema/template_schema.dart';
export 'src/schema/template_validator.dart';

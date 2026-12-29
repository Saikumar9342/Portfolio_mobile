import 'dart:convert';

const studioUiProductIds = <String>{
  'atom', 'orbis', 'graviton', 'lumen', 'forge', 'univault', 'pulse',
};
const studioUiEnums = <String, Set<String>>{
  'navigation': {'sidebar','top','main','mega','rail','dock','split','compact'},
  'density': {'compact','comfortable','spacious'},
  'radius': {'square','soft','rounded'},
  'layout': {'balanced','media-first','list-first'},
  'motion': {'standard','reduced'},
  'cardStyle': {'outlined','filled','elevated','flat','accent','inset','glass','framed'},
  'buttonStyle': {'solid','outline','soft','ghost','tonal','pill','raised','split-border'},
  'inputStyle': {'outlined','filled','underline','soft','inset','strong','pill','minimal'},
  'tabStyle': {'underline','pill','segmented','bordered','solid','line-top','vertical','raised'},
  'chipStyle': {'solid','outline','soft','dot','mono','pill','square','strong'},
  'modalStyle': {'dialog','sheet'},
  'tableStyle': {'plain','striped'},
  'loadingStyle': {'skeleton','spinner'},
};
const studioUiNativeCapabilities = <String, Set<String>>{
  'radius': {'square','soft','rounded'},
  'cardStyle': {'outlined','filled','elevated'},
  'buttonStyle': {'solid','outline'},
  'inputStyle': {'outlined','filled'},
};
const studioUiMaxLength = 16384;

class StudioUiSettings {
  final int revision;
  final Map<String, String> values;
  final Set<String> unavailable;
  const StudioUiSettings.defaults()
      : revision = 0, values = const {}, unavailable = const {};
  StudioUiSettings._(this.revision, Map<String, String> values,
      Set<String> unavailable)
      : values = Map.unmodifiable(values),
        unavailable = Set.unmodifiable(unavailable);

  String? operator [](String field) => values[field];
  double radius(double fallback) => switch (values['radius']) {
    'square' => 0,
    'soft' => 12,
    'rounded' => 28,
    _ => fallback,
  };

  /// Accept strict published UI v1 only; never evaluate code or URLs.
  static StudioUiSettings parse(String raw, String product) {
    if (!{'atom','univault'}.contains(product) || raw.length > studioUiMaxLength) {
      throw const FormatException('Invalid native UI snapshot');
    }
    final doc = jsonDecode(raw);
    if (doc is! Map<String, dynamic> ||
        doc.keys.toSet().difference({'schemaVersion','revision','publishedAt','products'}).isNotEmpty ||
        doc.length != 4 || doc['schemaVersion'] != 1 ||
        doc['revision'] is! int || (doc['revision'] as int) <= 0 ||
        (doc['revision'] as int) > 9007199254740991 ||
        doc['publishedAt'] is! String || doc['products'] is! Map<String, dynamic>) {
      throw const FormatException('Invalid UI snapshot');
    }
    final publishedAt = doc['publishedAt'] as String;
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z$').hasMatch(publishedAt) ||
        DateTime.tryParse(publishedAt)?.toUtc().toIso8601String() != publishedAt) {
      throw const FormatException('Invalid UI timestamp');
    }
    final products = doc['products'] as Map<String, dynamic>;
    final supported = <String, String>{};
    final unsupported = <String>{};
    for (final entry in products.entries) {
      if (!studioUiProductIds.contains(entry.key) || entry.value is! Map<String, dynamic>) {
        throw const FormatException('Unknown UI product');
      }
      final fields = entry.value as Map<String, dynamic>;
      if (fields.length > 64) {
        throw const FormatException('UI product exceeds field limit');
      }
      for (final setting in fields.entries) {
        final value = setting.value;
        // Foreign products may acquire new v1 fields/variants independently.
        // Validate their bounded string shape only; never apply their settings.
        if (!RegExp(r'^[a-z][a-zA-Z0-9]{0,47}$').hasMatch(setting.key) ||
            value is! String ||
            !RegExp(r'^[a-z][a-z0-9-]{0,63}$').hasMatch(value)) {
          throw const FormatException('Invalid UI field shape');
        }
        if (entry.key != product) continue;
        if (!(studioUiEnums[setting.key]?.contains(value) ?? false)) {
          throw const FormatException('Unknown own-product UI field or option');
        }
        if (studioUiNativeCapabilities[setting.key]?.contains(value) ?? false) {
          supported[setting.key] = value;
        } else {
          unsupported.add(setting.key);
        }
      }
    }
    return StudioUiSettings._(doc['revision'] as int, supported, unsupported);
  }
}

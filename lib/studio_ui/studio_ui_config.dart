import 'dart:convert';

// Synchronized from Studio UI v1 (commit 7b5f9da); supported native rendering is separately allowlisted.
const studioUiProductIds = <String>{'atom','orbis','graviton','lumen','forge','univault','pulse'};
const studioUiEnums = <String, Set<String>>{
  'navigation': {'sidebar','top','main','mega','rail','dock','split','compact'},
  'density': {'compact','comfortable','spacious','tight','cozy','relaxed','airy','roomy'},
  'radius': {'square','soft','rounded','sharp','subtle','medium','large','pill'},
  'layout': {'balanced','media-first','list-first','wide-gallery','focus','two-column','split','stacked','editorial-desk'},
  'motion': {'standard','reduced'},
  'cardStyle': {'outlined','filled','elevated','flat','accent','inset','glass','framed'},
  'buttonStyle': {'solid','outline','soft','ghost','tonal','pill','raised','split-border'},
  'inputStyle': {'outlined','filled','underline','soft','inset','strong','pill','minimal'},
  'tabStyle': {'underline','pill','segmented','bordered','solid','line-top','vertical','raised'},
  'chipStyle': {'solid','outline','soft','dot','mono','pill','square','strong'},
  'modalStyle': {'dialog','sheet','wide','fullscreen','bottom-sheet','left-sheet','compact','tall'},
  'tableStyle': {'plain','striped','bordered','compact','cards','grid','highlight','minimal'},
  'loadingStyle': {'skeleton','spinner','pulse','shimmer','dots','bar','ring','static'},
  'sidebarToggleOffset': {'0','2','4','6','8','10','12','14','16','18','20','22','24','26','28','30','32','34','36','38','40','42','44','46','48'},
  'quickFindOffset': {'0','2','4','6','8','10','12','14','16'},
  'newDraftOffset': {'0','2','4','6','8','10','12','14','16'},
  'deskActionsOffset': {'0','2','4','6','8','10','12','14','16','18','20','22','24'},
  'postsActionsOffset': {'0','2','4','6','8','10','12','14','16','18','20','22','24'},
  'calendarToolbarOffset': {'0','2','4','6','8','10','12','14','16','18','20','22','24'},
  'dashboardSectionOrder': {'012','021','102','120','201','210'},
  'dashboardActivityOrder': {'0123','0132','0213','0231','0312','0321','1023','1032','1203','1230','1302','1320','2013','2031','2103','2130','2301','2310','3012','3021','3102','3120','3201','3210'},
};
const studioUiNativeCapabilities = <String, Set<String>>{
  'radius': {'square','soft','rounded','sharp','subtle','medium','large','pill'},
  'density': {'tight','compact','cozy','comfortable','relaxed','airy','spacious','roomy'},
  'cardStyle': {'outlined','filled','elevated'},
  'buttonStyle': {'solid','outline'},
  'inputStyle': {'outlined','filled'},
};
const studioUiMaxLength = 262144;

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
    'square' || 'sharp' => 0,
    'subtle' => 6,
    'soft' || 'medium' => 12,
    'large' => 20,
    'rounded' => 28,
    'pill' => 32,
    _ => fallback,
  };

  double spacing(double fallback) => switch (values['density']) {
    'tight' => fallback * .70,
    'compact' => fallback * .80,
    'cozy' => fallback * .90,
    'comfortable' => fallback,
    'relaxed' => fallback * 1.10,
    'airy' => fallback * 1.20,
    'spacious' => fallback * 1.30,
    'roomy' => fallback * 1.40,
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
        // Ignore a foreign product's bounded, nested Orbis overrides completely.
        // They are never applied to Atom, even when they contain matching names.
        if (entry.key == 'orbis' && setting.key == 'elementOverrides' &&
            value is Map<String, dynamic> && value.length <= 13) {
          var count = 0;
          for (final map in value.values) {
            if (map is! Map<String, dynamic>) {
              throw const FormatException('Invalid foreign overrides');
            }
            count += map.length;
            if (count > 4000 || map.entries.any((pair) =>
                pair.key.length > 180 || pair.value is! String ||
                (pair.value as String).length > 64)) {
              throw const FormatException('Invalid foreign overrides');
            }
          }
          continue;
        }
        if (!RegExp(r'^[a-z][a-zA-Z0-9]{0,47}$').hasMatch(setting.key) ||
            value is! String ||
            !RegExp(r'^[a-z0-9][a-z0-9-]{0,63}$').hasMatch(value)) {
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

import 'dart:convert';

/// Exported from the matching Studio native v1 profile. Safe bundled fallback
/// if there is no published snapshot or no network; not independent settings.
const nativeGeometryDefaults = <String,int>{
  'cardRadiusPx':24,'nestedRadiusPx':12,'buttonRadiusPx':28,'fieldRadiusPx':16,
  'iconRadiusPx':999,'navHeightPx':60,'navButtonDiameterPx':52,
  'navActiveWidthPx':116,'navOutlinePx':4,'navBridgePx':12,'navGapPx':0,
  'contentInsetPx':16,'sectionGapPx':16,'rowGapPx':8,
};
const nativeGeometryBounds = <String,(int,int)>{
  'cardRadiusPx':(0,48),'nestedRadiusPx':(0,48),'buttonRadiusPx':(0,48),
  'fieldRadiusPx':(0,48),'iconRadiusPx':(0,999),'navHeightPx':(44,80),
  'navButtonDiameterPx':(40,72),'navActiveWidthPx':(90,160),
  'navOutlinePx':(1,6),'navBridgePx':(0,24),'navGapPx':(0,12),
  'contentInsetPx':(2,32),'sectionGapPx':(2,32),'rowGapPx':(2,32),
};
const studioNativeMaxLength=65536;
bool _exact(dynamic v,Set<String> keys)=>v is Map<String,dynamic> &&
    v.length==keys.length && keys.every(v.containsKey);

class StudioNativeSettings {
  final int revision;
  final Map<String,int> geometry;
  final String navStyle,cardShape,thumbShape;
  final int motionDurationMs;
  const StudioNativeSettings.defaults():revision=0,geometry=nativeGeometryDefaults,
    navStyle='connected',cardShape='rounded',thumbShape='rounded',motionDurationMs=220;
  StudioNativeSettings._(this.revision,Map<String,int> geometry,this.navStyle,
      this.cardShape,this.thumbShape,this.motionDurationMs):geometry=Map.unmodifiable(geometry);
  double px(String key)=>geometry[key]!.toDouble();
  Duration duration({bool reduced=false})=>Duration(milliseconds:reduced?0:motionDurationMs);

  /// Closed, bounded appearance data only; no executable code or external URLs.
  static StudioNativeSettings parse(String raw,{DateTime? now}){
    if(raw.length>studioNativeMaxLength)throw const FormatException('Native snapshot too large');
    final doc=jsonDecode(raw);
    if(!_exact(doc,{'schemaVersion','revision','publishedAt','products'})||
      doc['schemaVersion']!=1||doc['revision'] is! int||doc['revision']<1||
      doc['revision']>9007199254740991||doc['publishedAt'] is! String||
      doc['products'] is! Map<String,dynamic>)throw const FormatException('Invalid native snapshot');
    final stamp=doc['publishedAt'] as String, date=DateTime.tryParse(doc['publishedAt'] as String);
    if(!RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d{3})?Z$').hasMatch(stamp)||
       date==null||date.toUtc().toIso8601String()!=(stamp.contains('.')?stamp:stamp.replaceFirst('Z','.000Z'))||
       date.isAfter((now??DateTime.now()).toUtc().add(const Duration(minutes:5))))throw const FormatException('Invalid publication timestamp');
    final products=doc['products'] as Map<String,dynamic>;
    if(products.isEmpty||products.length>64)throw const FormatException('Invalid native products');
    final atom=products['atom'];
    if(!_exact(atom,{'geometry','navStyle','cardShape','thumbShape','motionDurationMs'})||
       !_exact(atom['geometry'],nativeGeometryBounds.keys.toSet())||
       !{'connected','pill','bar'}.contains(atom['navStyle'])||
       !{'rounded','squircle','square'}.contains(atom['cardShape'])||
       !{'rounded','circle','square'}.contains(atom['thumbShape'])||
       atom['motionDurationMs'] is! int||atom['motionDurationMs']<0||atom['motionDurationMs']>500)
       throw const FormatException('Invalid native Atom profile');
    final parsed=<String,int>{};
    for(final e in nativeGeometryBounds.entries){
      final value=atom['geometry'][e.key];
      if(value is! int||value<e.value.$1||value>e.value.$2)throw FormatException('Invalid native geometry: ${e.key}');
      parsed[e.key]=value;
    }
    return StudioNativeSettings._(doc['revision'] as int,parsed,atom['navStyle'] as String,
      atom['cardShape'] as String,atom['thumbShape'] as String,atom['motionDurationMs'] as int);
  }
}

import 'dart:convert';
import 'dart:math' as math;

const studioDesignMaxLength = 65536;
const studioDesignColorKeys = {'background','foreground','surface','surfaceForeground',
  'primary','primaryForeground','accent','accentForeground','border','muted','mutedForeground'};
const studioDesignFallbackTokens = <String, Object>{
  'background':'#F0F0F0','foreground':'#141718','surface':'#FFFFFF','surfaceForeground':'#141718',
  'primary':'#3448C5','primaryForeground':'#FFFFFF','accent':'#E7EBFF','accentForeground':'#283BA7',
  'border':'#DADCE5','muted':'#E9EAF0','mutedForeground':'#526071',
  'radiusPx':24,'spacePx':16,'fontFamily':'system','motion':'standard',
};

double _luminance(String value) {
  final rgb = int.parse(value.substring(1),radix:16);
  double channel(int n) { final x=n/255; return x<=.04045?x/12.92:math.pow((x+.055)/1.055,2.4).toDouble(); }
  return .2126*channel((rgb>>16)&255)+.7152*channel((rgb>>8)&255)+.0722*channel(rgb&255);
}
double studioDesignContrast(String a,String b) {
  final x=_luminance(a), y=_luminance(b);
  return (math.max(x,y)+.05)/(math.min(x,y)+.05);
}
class StudioDesignSettings {
  final int revision;
  final String preset;
  final Map<String,Object> tokens;
  const StudioDesignSettings.defaults():revision=0,preset='native',tokens=studioDesignFallbackTokens;
  StudioDesignSettings._(this.revision,this.preset,Map<String,Object> tokens):tokens=Map.unmodifiable(tokens);
  String color(String key)=>tokens[key] as String;
  double get radius=>(tokens['radiusPx'] as int).toDouble();
  double get space=>(tokens['spacePx'] as int).toDouble();
  bool get reduced=>tokens['motion']=='reduced';
  String get font=>tokens['fontFamily'] as String;
  static StudioDesignSettings parse(String raw) {
    if(raw.length>studioDesignMaxLength)throw const FormatException('Design snapshot too large');
    final doc=jsonDecode(raw);
    if(doc is! Map<String,dynamic>||doc.length!=4||doc.keys.toSet().difference({'schemaVersion','revision','publishedAt','products'}).isNotEmpty||
      doc['schemaVersion']!=1||doc['revision'] is! int||(doc['revision'] as int)<1||(doc['revision'] as int)>9007199254740991||
      doc['publishedAt'] is! String||doc['products'] is! Map<String,dynamic>)throw const FormatException('Invalid design snapshot');
    final stamp=doc['publishedAt'] as String, date=DateTime.tryParse(doc['publishedAt'] as String);
    if(!RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d{3})?Z$').hasMatch(stamp)||date==null||
      date.isAfter(DateTime.now().toUtc().add(const Duration(minutes:5)))||
      date.toUtc().toIso8601String()!=(stamp.contains('.')?stamp:stamp.replaceFirst('Z','.000Z')))throw const FormatException('Invalid date');
    final products=doc['products'] as Map<String,dynamic>;
    if(products.isEmpty||products.length>64)throw const FormatException('Invalid products');
    final product=products['atom'];
    if(product is! Map<String,dynamic>||product.length!=2||!{'shadcn','tailwind','native'}.contains(product['preset'])||product['tokens'] is! Map<String,dynamic>)throw const FormatException('Invalid Atom design');
    final t=product['tokens'] as Map<String,dynamic>;
    const keys={...studioDesignColorKeys,'radiusPx','spacePx','fontFamily','motion'};
    if(t.length!=keys.length||t.keys.toSet().difference(keys).isNotEmpty)throw const FormatException('Invalid design tokens');
    final result=<String,Object>{};
    for(final key in studioDesignColorKeys){
      final v=t[key];
      if(v is! String||!RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(v))throw const FormatException('Invalid color');
      result[key]=v.toUpperCase();
    }
    for(final pair in const [['foreground','background'],['surfaceForeground','surface'],['primaryForeground','primary'],['accentForeground','accent'],['mutedForeground','muted']]){
      if(studioDesignContrast(result[pair[0]] as String,result[pair[1]] as String)<4.5)throw const FormatException('Inaccessible color pair');
    }
    if(t['radiusPx'] is! int||t['radiusPx']<0||t['radiusPx']>32||t['spacePx'] is! int||t['spacePx']<2||t['spacePx']>32||
      !{'system','jersey-15'}.contains(t['fontFamily'])||!{'standard','reduced'}.contains(t['motion']))throw const FormatException('Invalid design dimension or option');
    for(final key in ['radiusPx','spacePx','fontFamily','motion']){result[key]=t[key] as Object;}
    return StudioDesignSettings._(doc['revision'] as int,product['preset'] as String,result);
  }
}

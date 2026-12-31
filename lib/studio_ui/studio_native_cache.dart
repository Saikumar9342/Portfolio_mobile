import 'package:shared_preferences/shared_preferences.dart';
import 'studio_native_config.dart';

/// Versioned last-known-good public styling only. No authentication or user
/// data is persisted; the same strict validation applies on every cold start.
class StudioNativeCache {
 static const key='anithix.public.native.v1.atom';
 static Future<StudioNativeSettings?> load() async {
   try {
     final raw=(await SharedPreferences.getInstance()).getString(key);
     return raw==null?null:StudioNativeSettings.parse(raw);
   } catch (_) {return null;}
 }
 static Future<void> save(String raw) async {
   try {
     final next=StudioNativeSettings.parse(raw);
     final prefs=await SharedPreferences.getInstance();
     final previous=prefs.getString(key);
     StudioNativeSettings? old;
     if(previous!=null){try{old=StudioNativeSettings.parse(previous);}catch(_){} }
     if(old==null||next.revision>old.revision)await prefs.setString(key,raw);
   } catch (_) { /* leave last good snapshot untouched */ }
 }
}

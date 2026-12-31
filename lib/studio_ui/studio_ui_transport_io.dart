import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kDebugMode;

import 'studio_ui_config.dart';
import 'studio_brand_config.dart';
import 'studio_design_config.dart';
import 'studio_native_config.dart';

/// Only the public, fixed Studio endpoint; no permissions, credentials,
/// redirects, account identifiers, Firebase project access, or device data.
Future<String?> fetchPublishedStudioUi() => _fetchPublic('/api/ui/v1', studioUiMaxLength);
Future<String?> fetchPublishedStudioNative() => _fetchPublic('/api/design/native/v1', studioNativeMaxLength);
Future<String?> fetchPublishedStudioDesign() => _fetchPublic('/api/design/v1', studioDesignMaxLength);
Future<String?> fetchPublishedStudioBrand() => _fetchPublic('/api/brand/v1', studioBrandMaxLength);

Future<String?> _fetchPublic(String path, int maxLength) async {
  const enabled = bool.fromEnvironment('ANITHIX_NATIVE_UI_ENABLED');
  if (!enabled) return null;
  const qaRequested=bool.fromEnvironment('ANITHIX_NATIVE_QA_LOOPBACK');
  // Explicit debug-only QA gate; no configurable host or arbitrary URL.
  // When enabled, only the two isolated public design paths are permitted,
  // and no request may fall through to the production domain.
  if(qaRequested&&(!kDebugMode||
      !{'/api/design/native/v1','/api/design/v1'}.contains(path)))return null;
  final uri=qaRequested?Uri.http('127.0.0.1:18781',path):Uri.https('studio.anithix.com',path);
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
  if(qaRequested)client.findProxy=(_)=>'DIRECT';
  try {
    return await (() async {
      final request = await client.getUrl(uri);
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close();
      if (response.statusCode != 200 ||
          response.headers.contentType?.mimeType != 'application/json' ||
          response.contentLength > maxLength) return null;
      final bytes = <int>[];
      await for (final chunk in response) {
        if (bytes.length + chunk.length > maxLength) return null;
        bytes.addAll(chunk);
      }
      return utf8.decode(bytes);
    })().timeout(const Duration(seconds: 5));
  } catch (_) {
    return null;
  } finally {
    client.close(force: true);
  }
}

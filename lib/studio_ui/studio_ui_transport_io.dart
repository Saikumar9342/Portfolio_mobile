import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'studio_ui_config.dart';

/// Only the public, fixed Studio endpoint; no permissions, credentials,
/// redirects, account identifiers, Firebase project access, or device data.
Future<String?> fetchPublishedStudioUi() async {
  const enabled = bool.fromEnvironment('ANITHIX_NATIVE_UI_ENABLED');
  if (!enabled) return null;
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
  try {
    return await (() async {
      final request = await client.getUrl(
          Uri.https('studio.anithix.com', '/api/ui/v1'));
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close();
      if (response.statusCode != 200 ||
          response.headers.contentType?.mimeType != 'application/json' ||
          response.contentLength > studioUiMaxLength) return null;
      final bytes = <int>[];
      await for (final chunk in response) {
        if (bytes.length + chunk.length > studioUiMaxLength) return null;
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

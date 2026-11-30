import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Hands the Home Screen widget what to show. The widget can't open the
/// database, so the app writes a small snapshot it reads instead.
class HomeWidgetService {
  HomeWidgetService();

  static const _channel = MethodChannel('nefarec/widget');
  String? _last;

  Future<void> update(Map<String, Object?> snapshot) async {
    if (!Platform.isIOS) return;
    final json = jsonEncode(snapshot);
    if (json == _last) return;
    try {
      await _channel.invokeMethod('update', json);
      _last = json;
    } catch (e) {
      debugPrint('home widget unavailable: $e');
    }
  }
}

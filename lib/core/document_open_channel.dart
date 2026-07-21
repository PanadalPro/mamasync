import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

class DocumentOpenChannel {
  DocumentOpenChannel._();

  static const MethodChannel _channel = MethodChannel(
    'ai.atendai.mamasync/documents',
  );

  static final StreamController<String> _controller =
      StreamController<String>.broadcast();

  static Stream<String> get openedDocuments => _controller.stream;

  static Future<List<String>> initialize() async {
    _channel.setMethodCallHandler(_handleNativeCall);

    final pendingPaths = await _channel.invokeListMethod<String>(
      'initializeDocumentOpening',
    );

    return pendingPaths ?? const <String>[];
  }

  static Future<void> refreshShellItem(String path) async {
    if (Platform.isWindows) {
      await _channel.invokeMethod<void>('refreshShellItem', path);
    }
  }

  static Future<void> _handleNativeCall(MethodCall call) async {
    if (call.method != 'documentsOpened') {
      throw MissingPluginException('Unknown native method: ${call.method}');
    }

    final paths = List<String>.from(call.arguments as List<dynamic>);

    for (final path in paths) {
      _controller.add(path);
    }
  }
}

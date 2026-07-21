import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:mamasync/core/document_open_channel.dart';
import 'package:mamasync/core/document_session.dart';
import 'package:mamasync/core/document_session_manager.dart';
import 'package:mamasync/core/identity.dart';
import 'package:mamasync/core/locale_store.dart';
import 'package:mamasync/core/menu_bar_controller.dart';
import 'package:mamasync/core/protection_service.dart';
import 'package:mamasync/l10n/l10n.dart';
import 'package:mamasync/pages/settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // MamaSync isn't sandboxed (it needs to freely create/remove sibling
  // files anywhere on disk), so file_picker's macOS entitlement check
  // doesn't apply here.
  await FilePicker.skipEntitlementsChecks();
  await Identity.initialize();
  final initialLocale = await LocaleStore.load();

  final sessionManager = DocumentSessionManager();
  final protectionService = ProtectionService(sessionManager);

  await MenuBarController(onQuit: sessionManager.disposeAll).initialize();

  final initiallyOpenedPaths = await DocumentOpenChannel.initialize();

  runApp(
    MamaSyncApp(
      sessionManager: sessionManager,
      protectionService: protectionService,
      initiallyOpenedPaths: initiallyOpenedPaths,
      initialLocale: initialLocale,
    ),
  );
}

class MamaSyncApp extends StatefulWidget {
  const MamaSyncApp({
    required this.sessionManager,
    required this.protectionService,
    required this.initiallyOpenedPaths,
    required this.initialLocale,
    super.key,
  });

  final DocumentSessionManager sessionManager;
  final ProtectionService protectionService;
  final List<String> initiallyOpenedPaths;
  final Locale? initialLocale;

  @override
  State<MamaSyncApp> createState() => _MamaSyncAppState();
}

class _MamaSyncAppState extends State<MamaSyncApp> {
  late final StreamSubscription<String> _documentSubscription;
  late Locale? _locale = widget.initialLocale;

  final List<DocumentSession> _sessions = [];

  @override
  void initState() {
    super.initState();

    for (final path in widget.initiallyOpenedPaths) {
      _openPackage(path);
    }

    _documentSubscription = DocumentOpenChannel.openedDocuments.listen(
      _openPackage,
    );
  }

  Future<void> _openPackage(String packagePath) async {
    try {
      final session = await widget.sessionManager.openPackage(packagePath);
      if (!mounted) {
        return;
      }

      setState(() {
        if (!_sessions.contains(session)) {
          _sessions.add(session);
        }
      });
    } catch (error) {
      debugPrint('MamaSync: failed to open $packagePath ($error)');
    }
  }

  Future<void> _closeSession(DocumentSession session) async {
    await widget.sessionManager.closeSession(
      session.document.manifest.documentId.toString(),
    );
    if (!mounted) {
      return;
    }

    setState(() {
      _sessions.remove(session);
    });
  }

  Future<void> _changeLocale(Locale locale) async {
    await LocaleStore.save(locale);
    if (!mounted) {
      return;
    }

    setState(() => _locale = locale);
  }

  @override
  void dispose() {
    _documentSubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MamaSync',
      locale: _locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Color(0xFFF7E7C8)),
      ),
      home: SettingsPage(
        sessions: _sessions,
        protectionService: widget.protectionService,
        onCloseSession: _closeSession,
        onLocaleChanged: _changeLocale,
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}

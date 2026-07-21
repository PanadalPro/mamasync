import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mamasync/core/locale_store.dart';
import 'package:mamasync/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('supports only English and Spanish', () {
    expect(
      AppLocalizations.supportedLocales.map((locale) => locale.languageCode),
      ['en', 'es'],
    );
  });

  testWidgets('loads the Spanish interface', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(builder: (context) => Text(context.l10n.protectFile)),
      ),
    );

    expect(find.text('Proteger archivo...'), findsOneWidget);
  });

  test('persists the selected language', () async {
    SharedPreferences.setMockInitialValues({});

    expect(await LocaleStore.load(), isNull);

    await LocaleStore.save(const Locale('es'));

    expect(await LocaleStore.load(), const Locale('es'));
  });
}

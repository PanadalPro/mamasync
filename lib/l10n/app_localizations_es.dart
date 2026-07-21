// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get language => 'Idioma';

  @override
  String get english => 'Inglés';

  @override
  String get spanish => 'Español';

  @override
  String get deviceName => 'Nombre del dispositivo';

  @override
  String get deviceNameHint => 'p. ej., MacBook Pro';

  @override
  String get protectFile => 'Proteger archivo...';

  @override
  String get stopProtectingFile => 'Dejar de proteger archivo...';

  @override
  String get openVersionReadOnly => 'Abrir versión (solo lectura)...';

  @override
  String get recoverVersion => 'Recuperar versión...';

  @override
  String get configureBackups => 'Configurar copias de seguridad...';

  @override
  String get openDocuments => 'Documentos abiertos';

  @override
  String get noProtectedDocumentOpen =>
      'No hay ningún documento protegido abierto';

  @override
  String get stopWatchingTooltip => 'Dejar de supervisar este documento';

  @override
  String stopWatchingTitle(String documentName) {
    return '¿Dejar de supervisar \"$documentName\"?';
  }

  @override
  String get stopWatchingMessage =>
      'MamaSync dejará de registrar los cambios de este documento. Si sigue abierto en algún lugar y se vuelve a guardar, ese cambio no estará protegido.';

  @override
  String get close => 'Cerrar';

  @override
  String get selectFileToProtect => 'Selecciona un archivo para proteger';

  @override
  String get protectThisFileTitle => '¿Proteger este archivo?';

  @override
  String protectThisFileMessage(String fileName) {
    return 'Esto convierte \"$fileName\" en un documento protegido por MamaSync y elimina el archivo original. Después podrás seguir editándolo con normalidad.';
  }

  @override
  String get protect => 'Proteger';

  @override
  String protectedAs(String path) {
    return 'Protegido como $path';
  }

  @override
  String get selectProtectedDocumentToStop =>
      'Selecciona un documento que quieras dejar de proteger';

  @override
  String get stopProtectingTitle => '¿Dejar de proteger este archivo?';

  @override
  String stopProtectingMessage(String fileName) {
    return 'Esto conserva únicamente la versión más reciente de \"$fileName\" y elimina de forma permanente el resto del historial.';
  }

  @override
  String get stopProtecting => 'Dejar de proteger';

  @override
  String restoredAs(String path) {
    return 'Restaurado como $path';
  }

  @override
  String get selectProtectedDocument => 'Selecciona un documento protegido';

  @override
  String openedReadOnly(String path) {
    return 'Abierto en modo de solo lectura: $path';
  }

  @override
  String get recoverThisVersionTitle => '¿Recuperar esta versión?';

  @override
  String recoverThisVersionMessage(String date) {
    return 'Esto crea una versión nueva a partir de la del $date y la establece como versión actual. No se elimina nada.';
  }

  @override
  String get recover => 'Recuperar';

  @override
  String recoveredAsNewVersion(String commitId) {
    return 'Recuperada como versión nueva ($commitId).';
  }

  @override
  String backupSettingsSaved(String fileName) {
    return 'Configuración de copias guardada para \"$fileName\"';
  }

  @override
  String get invalidProtectedDocument =>
      'Selecciona un documento protegido .mms.';

  @override
  String errorMessage(String error) {
    return 'Error: $error';
  }

  @override
  String get confirm => 'Confirmar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get save => 'Guardar';

  @override
  String get selectVersion => 'Selecciona una versión';

  @override
  String get noVersionsFound => 'No se ha encontrado ninguna versión.';

  @override
  String get rootVersionTag => 'inicial';

  @override
  String get mergeVersionTag => 'fusionada';

  @override
  String get automaticallyPruneOldVersions =>
      'Eliminar automáticamente las versiones antiguas';

  @override
  String get maxVersionsToday => 'Máximo de versiones conservadas de hoy';

  @override
  String get dailyRetentionDays => 'Días que se conserva una versión diaria';

  @override
  String get weeklyRetentionDays => 'Días que se conserva una versión semanal';

  @override
  String get backupRetentionExplanation =>
      'Las versiones más antiguas se eliminan pasado ese plazo. La versión actual nunca se elimina.';
}

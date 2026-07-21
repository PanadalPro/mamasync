# Windows build and installation

MamaSync documents remain ordinary directories containing immutable files.
Windows Explorer recognizes a package through its immutable `desktop.ini`,
which assigns the directory class `MamaSync.Document`.

## Development build

For an unpackaged development build, register the directory class manually:

```powershell
powershell -ExecutionPolicy Bypass -File .\windows\register_shell_integration.ps1 `
  -ExecutablePath .\build\windows\x64\runner\Release\mamasync.exe
```

Registration does not require administrator access. A production installer
owns this registration instead. The development registration also starts
MamaSync at login. To remove it:

```powershell
powershell -ExecutionPolicy Bypass -File .\windows\unregister_shell_integration.ps1
```

Shell metadata is presentation-only. MamaSync never reads `desktop.ini`, and
its presence or absence has no effect on document state.

## Installer

The installer uses Inno Setup and installs MamaSync per user under
`%LOCALAPPDATA%\Programs\MamaSync`. It copies the complete Flutter release
bundle, registers `MamaSync.Document`, refreshes Explorer, and removes the
private registry key during uninstall. Updates clear MamaSync's disposable
Explorer icon cache so icons are regenerated with the artwork in the new app.
The installer also starts MamaSync at user login and removes that startup
entry during uninstall.

Install Inno Setup 6 or later, then run from the repository root:

```powershell
.\windows\build_installer.ps1
```

The script runs `flutter pub get`, builds the Windows release, locates
`ISCC.exe`, and writes the installer to:

```text
dist\windows\MamaSync-<version>-Setup.exe
```

To recompile only the installer after changing `mamasync.iss`:

```powershell
.\windows\build_installer.ps1 -SkipFlutterBuild
```

To use a nonstandard Inno Setup installation:

```powershell
.\windows\build_installer.ps1 `
  -SkipFlutterBuild `
  -InnoCompiler 'C:\Tools\Inno Setup 6\ISCC.exe'
```

The development installer is unsigned, so Windows may warn before running it.
Before public distribution, sign the application and installer and either
bundle the supported Visual C++ runtime DLLs beside the application or install
the corresponding Microsoft redistributable.

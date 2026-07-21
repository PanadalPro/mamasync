param(
    [switch]$SkipFlutterBuild,
    [string]$InnoCompiler
)

$ErrorActionPreference = 'Stop'

$repositoryRoot = Split-Path -Parent $PSScriptRoot
$releaseDirectory = Join-Path $repositoryRoot 'build\windows\x64\runner\Release'
$application = Join-Path $releaseDirectory 'mamasync.exe'
$installerScript = Join-Path $PSScriptRoot 'installer\mamasync.iss'

Push-Location $repositoryRoot
try {
    if (-not $SkipFlutterBuild) {
        flutter pub get
        if ($LASTEXITCODE -ne 0) {
            throw "flutter pub get failed with exit code $LASTEXITCODE."
        }

        flutter build windows --release
        if ($LASTEXITCODE -ne 0) {
            throw "flutter build windows failed with exit code $LASTEXITCODE."
        }
    }

    if (-not (Test-Path -LiteralPath $application -PathType Leaf)) {
        throw "Windows release executable not found at '$application'."
    }

    if (-not $InnoCompiler) {
        $command = Get-Command ISCC.exe -ErrorAction SilentlyContinue
        if ($command) {
            $InnoCompiler = $command.Source
        }
    }

    if (-not $InnoCompiler) {
        $candidates = @(
            (Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'),
            (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe')
        )
        $InnoCompiler = $candidates |
            Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) } |
            Select-Object -First 1
    }

    if (-not $InnoCompiler -or -not (Test-Path -LiteralPath $InnoCompiler -PathType Leaf)) {
        throw 'Inno Setup 6 compiler (ISCC.exe) was not found. Install Inno Setup or pass -InnoCompiler.'
    }

    & $InnoCompiler $installerScript
    if ($LASTEXITCODE -ne 0) {
        throw "Inno Setup compilation failed with exit code $LASTEXITCODE."
    }

    $outputDirectory = Join-Path $repositoryRoot 'dist\windows'
    $installer = Get-ChildItem -LiteralPath $outputDirectory -Filter 'MamaSync-*-Setup.exe' |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1
    if (-not $installer) {
        throw "Installer output was not found under '$outputDirectory'."
    }

    Write-Host "Installer created: $($installer.FullName)"
}
finally {
    Pop-Location
}

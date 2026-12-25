# Gradle's Windows scripts can misinterpret an ampersand in a project path.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$work = Join-Path ([System.IO.Path]::GetTempPath()) ('EletroDimensiona-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work | Out-Null
foreach ($item in 'android','lib','fonts','pubspec.yaml','pubspec.lock','analysis_options.yaml') {
    Copy-Item -LiteralPath (Join-Path $root $item) -Destination $work -Recurse
}
Push-Location -LiteralPath $work
try {
    flutter pub get
    if ($LASTEXITCODE -ne 0) {throw 'Falha ao resolver dependências.'}
    flutter build apk --release --no-pub
    if ($LASTEXITCODE -ne 0) {throw 'Falha ao compilar o APK.'}
    $out = Join-Path $root 'output'
    New-Item -ItemType Directory -Force -Path $out | Out-Null
    Copy-Item -LiteralPath 'build\app\outputs\flutter-apk\app-release.apk' -Destination (Join-Path $out 'EletroDimensiona-1.10.0-teste.apk')
} finally {
    Pop-Location
    Write-Host "Arquivos temporários em $work"
}

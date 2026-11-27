$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Push-Location $root
$stash = Join-Path $root '.chessmemo-bootstrap-stash'

if ((Test-Path (Join-Path $root 'android')) -or (Test-Path (Join-Path $root 'ios'))) {
  Pop-Location
  throw 'Android/iOS folders already exist. Do not bootstrap over an existing platform project.'
}
if (Test-Path $stash) {
  Pop-Location
  throw 'A previous bootstrap stash exists. Restore or remove it before running again.'
}

New-Item -ItemType Directory -Path $stash | Out-Null
Move-Item (Join-Path $root 'lib') (Join-Path $stash 'lib')
Move-Item (Join-Path $root 'pubspec.yaml') (Join-Path $stash 'pubspec.yaml')
$createExitCode = 1

try {
  & flutter create --platforms=android,ios --org com.chessmemo --project-name chessmemo .
  $createExitCode = $LASTEXITCODE
}
finally {
  if (Test-Path (Join-Path $root 'lib')) {
    Remove-Item (Join-Path $root 'lib') -Recurse -Force
  }
  if (Test-Path (Join-Path $stash 'lib')) {
    Move-Item (Join-Path $stash 'lib') (Join-Path $root 'lib')
  }
  if (Test-Path (Join-Path $root 'pubspec.yaml')) {
    Remove-Item (Join-Path $root 'pubspec.yaml') -Force
  }
  if (Test-Path (Join-Path $stash 'pubspec.yaml')) {
    Move-Item (Join-Path $stash 'pubspec.yaml') (Join-Path $root 'pubspec.yaml')
  }
  Remove-Item $stash -Recurse -Force -ErrorAction SilentlyContinue
  Pop-Location
}

if ($createExitCode -ne 0) {
  throw "flutter create failed with exit code $createExitCode. The source files were restored."
}

Push-Location $root
& flutter pub get
$pubExitCode = $LASTEXITCODE
Pop-Location
if ($pubExitCode -ne 0) {
  throw "flutter pub get failed with exit code $pubExitCode. Check the Flutter/Dart versions and network access."
}
Write-Host 'ChessMemo platform runners are ready. Connect a device and run: flutter run' -ForegroundColor Green

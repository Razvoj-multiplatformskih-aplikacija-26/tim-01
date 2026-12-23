[CmdletBinding()]
param([switch]$SkipBrowser)

$ErrorActionPreference = 'Stop'

$flutter = Get-Command flutter -ErrorAction SilentlyContinue
if ($null -eq $flutter) {
  throw 'Flutter nije pronađen u PATH-u.'
}

$repositoryRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))

Push-Location $repositoryRoot
try {
  & $flutter.Source pub get
  if ($LASTEXITCODE -ne 0) { throw 'flutter pub get nije uspeo.' }

  # Exclude generated build trees, including Android plugin paths on Windows.
  $dartSources = @(
    'apps/mobile/lib', 'apps/mobile/test',
    'apps/backoffice/lib', 'apps/backoffice/test',
    'apps/server/bin', 'apps/server/lib', 'apps/server/tool', 'apps/server/test',
    'plugins/device_guide_export/lib', 'plugins/device_guide_export/test'
  )
  $dartSources += Get-ChildItem -Directory 'packages' | ForEach-Object {
    foreach ($subdirectory in 'lib', 'test') {
      $source = Join-Path $_.FullName $subdirectory
      if (Test-Path -LiteralPath $source) { $source }
    }
  }
  & dart format --output=none --set-exit-if-changed @dartSources
  if ($LASTEXITCODE -ne 0) { throw 'dart format je pronašao neformatirane fajlove.' }

  & $flutter.Source analyze
  if ($LASTEXITCODE -ne 0) { throw 'flutter analyze nije uspeo.' }

  & dart test packages/domain
  if ($LASTEXITCODE -ne 0) { throw 'Testovi paketa domain nisu uspeli.' }

  & dart test packages/blocs
  if ($LASTEXITCODE -ne 0) { throw 'Testovi paketa blocs nisu uspeli.' }

  & dart test packages/api_client
  if ($LASTEXITCODE -ne 0) { throw 'Testovi HTTP klijenta nisu uspeli.' }

  & dart test apps/server/test
  if ($LASTEXITCODE -ne 0) { throw 'Testovi servera nisu uspeli.' }

  Push-Location 'packages\offline_data'
  try {
    # dart run activates SQLite native asset hooks for the package test runner.
    & dart run test
    if ($LASTEXITCODE -ne 0) { throw 'Testovi lokalne baze i sinhronizacije nisu uspeli.' }
  } finally { Pop-Location }

  if (-not $SkipBrowser) {
    foreach ($package in 'domain', 'blocs', 'api_client') {
      Push-Location (Join-Path 'packages' $package)
      try {
        & dart test --platform chrome
        if ($LASTEXITCODE -ne 0) { throw "Browser testovi paketa $package nisu uspeli." }
      } finally { Pop-Location }
    }
  }

  Push-Location 'plugins\device_guide_export'
  try {
    & $flutter.Source test
    if ($LASTEXITCODE -ne 0) { throw 'Testovi native plugin ugovora nisu uspeli.' }
  } finally { Pop-Location }

  Push-Location 'packages\client_ui'
  try {
    & $flutter.Source test
    if ($LASTEXITCODE -ne 0) { throw 'Testovi prijave i sesije nisu uspeli.' }
  } finally {
    Pop-Location
  }

  Push-Location 'apps\mobile'
  try {
    & $flutter.Source test
    if ($LASTEXITCODE -ne 0) { throw 'Testovi mobilne aplikacije nisu uspeli.' }
  } finally {
    Pop-Location
  }

  Push-Location 'apps\backoffice'
  try {
    & $flutter.Source test
    if ($LASTEXITCODE -ne 0) { throw 'Testovi backoffice aplikacije nisu uspeli.' }
  } finally {
    Pop-Location
  }
} finally {
  Pop-Location
}

Write-Host 'Sve provere su uspešno završene.'

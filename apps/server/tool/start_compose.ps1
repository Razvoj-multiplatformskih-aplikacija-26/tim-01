[CmdletBinding()]
param(
  [string]$EnvFile = '.env',
  [string]$ProjectName = 'device-guide',
  [string]$TrustedCaPath
)

$ErrorActionPreference = 'Stop'
$repositoryRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../../..'))
$temporaryFiles = [Collections.Generic.List[string]]::new()

Push-Location $repositoryRoot
try {
  if (-not (Test-Path -LiteralPath $EnvFile)) {
    throw "Nedostaje $EnvFile. Kopirajte .env.example u .env ili prosledite -EnvFile .env.example za demo vrednosti."
  }

  # Windows trusts this locally installed TLS inspection CA. Containers have
  # their own trust store, so pass only its public certificate to the builder.
  # The repository and runtime image never receive a machine-specific CA.
  if ([string]::IsNullOrWhiteSpace($TrustedCaPath)) {
    $localCertificate = Get-ChildItem Cert:\LocalMachine\Root,Cert:\CurrentUser\Root |
      Where-Object { $_.Subject -match 'Avast Web/Mail Shield Root' } |
      Select-Object -First 1
    if ($null -ne $localCertificate) {
      $TrustedCaPath = [IO.Path]::GetTempFileName()
      $temporaryFiles.Add($TrustedCaPath)
      $pem = "-----BEGIN CERTIFICATE-----`n" +
        [Convert]::ToBase64String($localCertificate.RawData, [Base64FormattingOptions]::InsertLineBreaks) +
        "`n-----END CERTIFICATE-----`n"
      Set-Content -LiteralPath $TrustedCaPath -Value $pem -Encoding ascii
    }
  }

  if ([string]::IsNullOrWhiteSpace($TrustedCaPath)) {
    & docker compose --env-file $EnvFile -p $ProjectName up -d --build
    if ($LASTEXITCODE -ne 0) { throw 'Docker Compose pokretanje nije uspelo.' }
  } else {
    $resolvedCaPath = (Resolve-Path -LiteralPath $TrustedCaPath).Path
    $temporaryDockerfile = [IO.Path]::GetTempFileName()
    $temporaryFiles.Add($temporaryDockerfile)
    $dockerfile = Get-Content -LiteralPath 'apps/server/Dockerfile' -Raw
    $marker = 'WORKDIR /workspace'
    if (-not $dockerfile.Contains($marker)) { throw 'Dockerfile build faza nije prepoznata.' }
    $dockerfile = $dockerfile.Replace($marker,
      "$marker`nRUN --mount=type=secret,id=build_ca,target=/usr/local/share/ca-certificates/build-ca.crt update-ca-certificates")
    Set-Content -LiteralPath $temporaryDockerfile -Value $dockerfile -Encoding utf8
    & docker build --secret "id=build_ca,src=$resolvedCaPath" --file $temporaryDockerfile --tag "$ProjectName-server" .
    if ($LASTEXITCODE -ne 0) { throw 'Docker build sa lokalnim CA sertifikatom nije uspeo.' }
    & docker compose --env-file $EnvFile -p $ProjectName up -d --no-build
    if ($LASTEXITCODE -ne 0) { throw 'Docker Compose pokretanje nije uspelo.' }
  }
} finally {
  Pop-Location
  foreach ($temporaryFile in $temporaryFiles) {
    if (Test-Path -LiteralPath $temporaryFile) { Remove-Item -LiteralPath $temporaryFile -Force }
  }
}

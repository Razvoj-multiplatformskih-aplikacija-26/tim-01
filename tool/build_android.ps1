[CmdletBinding()]
param([switch]$NoPub)

$ErrorActionPreference = 'Stop'
$repositoryRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$mobileDirectory = Join-Path $repositoryRoot 'apps\mobile'
$flutterCommand = Get-Command flutter -ErrorAction Stop
$originalGradleOptions = $env:GRADLE_OPTS
$temporaryDirectory = $null

try {
    # Flutter's configured JDK is also the JDK that will run Gradle.
    $configurationText = & $flutterCommand.Source config --machine
    if ($LASTEXITCODE -ne 0) { throw 'Ne mogu da pročitam Flutter konfiguraciju.' }
    $configuration = ($configurationText -join [Environment]::NewLine) | ConvertFrom-Json
    $jdkDirectory = $configuration.'jdk-dir'
    if (-not $jdkDirectory) { $jdkDirectory = $env:JAVA_HOME }
    if (-not $jdkDirectory) {
        $androidStudioJdk = Join-Path $env:ProgramFiles 'Android\Android Studio\jbr'
        if (Test-Path -LiteralPath $androidStudioJdk) { $jdkDirectory = $androidStudioJdk }
    }

    # Avast can sign HTTPS traffic with its existing Windows-trusted root.
    # JBR uses its own truststore, so Gradle otherwise rejects that chain.
    # Use a copy for this build only. Never disable certificate verification.
    $avastCertificate = Get-ChildItem Cert:\CurrentUser\Root, Cert:\LocalMachine\Root |
        Where-Object { $_.Subject -match '^CN=Avast Web/Mail Shield Root,' -and $_.NotAfter -gt (Get-Date) } |
        Sort-Object NotAfter -Descending |
        Select-Object -First 1

    if ($avastCertificate) {
        if (-not $jdkDirectory) { throw 'Nije pronađen Flutter JDK za privremeni truststore.' }
        $keytool = Join-Path $jdkDirectory 'bin\keytool.exe'
        $originalTruststore = Join-Path $jdkDirectory 'lib\security\cacerts'
        if (-not (Test-Path -LiteralPath $keytool) -or -not (Test-Path -LiteralPath $originalTruststore)) {
            throw 'Flutter JDK nema keytool ili podrazumevani truststore.'
        }

        $temporaryDirectory = Join-Path ([IO.Path]::GetTempPath()) ('device-guide-build-' + [Guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $temporaryDirectory | Out-Null
        $certificateFile = Join-Path $temporaryDirectory 'windows-avast.cer'
        $temporaryTruststore = Join-Path $temporaryDirectory 'cacerts'
        Export-Certificate -Cert $avastCertificate -FilePath $certificateFile | Out-Null
        Copy-Item -LiteralPath $originalTruststore -Destination $temporaryTruststore
        & $keytool -importcert -noprompt -alias device-guide-windows-avast -file $certificateFile `
            -keystore $temporaryTruststore -storepass changeit
        if ($LASTEXITCODE -ne 0) { throw 'Ne mogu da napravim privremeni truststore.' }

        # The quoted JVM property is passed through gradlew.bat as one argument.
        # Its unique path also selects a separate daemon for this temporary trust.
        $javaTrustPath = $temporaryTruststore.Replace('\', '/')
        $daemonOptions = '-Xmx4G -XX:MaxMetaspaceSize=2G "-Djavax.net.ssl.trustStore=' + $javaTrustPath + '" -Djavax.net.ssl.trustStorePassword=changeit'
        $quotedDaemonOptions = '"-Dorg.gradle.jvmargs=' + $daemonOptions.Replace('"', '\"') + '"'
        $env:GRADLE_OPTS = (@($originalGradleOptions, $quotedDaemonOptions) | Where-Object { $_ }) -join ' '
        Write-Host 'Gradle koristi privremenu kopiju truststore-a sa postojećim Windows Avast sertifikatom.'
    }

    Push-Location $mobileDirectory
    try {
        $buildArguments = @('build', 'apk', '--debug')
        if ($NoPub) { $buildArguments += '--no-pub' }
        & $flutterCommand.Source @buildArguments
        if ($LASTEXITCODE -ne 0) { throw 'Android debug build nije uspeo.' }
    } finally {
        Pop-Location
    }
} finally {
    $env:GRADLE_OPTS = $originalGradleOptions
    if ($temporaryDirectory) {
        # Delete only the two files this invocation created; no recursive delete.
        foreach ($fileName in 'windows-avast.cer', 'cacerts') {
            $createdFile = Join-Path $temporaryDirectory $fileName
            if (Test-Path -LiteralPath $createdFile) { Remove-Item -LiteralPath $createdFile -Force }
        }
        if (Test-Path -LiteralPath $temporaryDirectory) { Remove-Item -LiteralPath $temporaryDirectory -Force }
    }
}

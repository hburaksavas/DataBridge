param([switch]$NoPackage)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
. (Join-Path $PSScriptRoot 'jdk.ps1')
Initialize-DataBridgeJdk
$maven = Join-Path $PSScriptRoot 'tools\apache-maven-3.9.9\bin\mvn.cmd'
if (-not (Test-Path -LiteralPath $maven)) {
    New-Item -ItemType Directory -Force 'tools' | Out-Null
    $url='https://repo.maven.apache.org/maven2/org/apache/maven/apache-maven/3.9.9/apache-maven-3.9.9-bin.zip'
    Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile 'tools\maven.zip'
    $expected=(Invoke-RestMethod -UseBasicParsing -Uri ($url+'.sha512')).Trim().Split(' ')[0]
    if ((Get-FileHash -LiteralPath 'tools\maven.zip' -Algorithm SHA512).Hash -ne $expected) { throw 'Maven SHA512 doğrulaması başarısız.' }
    Expand-Archive -LiteralPath 'tools\maven.zip' -DestinationPath 'tools' -Force
}
& $maven -f app\pom.xml clean verify
if ($LASTEXITCODE -ne 0) { throw 'Maven derlemesi veya testleri başarısız.' }
Write-Host 'JAR: app\target\databridge-desktop-0.6.1.jar'
if($NoPackage){exit}
New-Item -ItemType Directory -Force 'app\target\package' | Out-Null
Copy-Item -LiteralPath 'app\target\databridge-desktop-0.6.1.jar' -Destination 'app\target\package'
$destination=Join-Path $PSScriptRoot ('dist\'+(Get-Date -Format 'yyyyMMdd-HHmmss'))
& (Join-Path $env:JAVA_HOME 'bin\jpackage.exe') --type app-image --name DataBridge --app-version 0.6.1 --vendor DataBridge --icon branding/databridge.ico --dest $destination --input 'app\target\package' --main-jar 'databridge-desktop-0.6.1.jar' --add-modules 'java.se,jdk.unsupported,jdk.crypto.ec,jdk.charsets,jdk.management,jdk.zipfs' --java-options '-Dfile.encoding=UTF-8' --java-options '-Xmx512m'
if($LASTEXITCODE -ne 0){throw 'Windows paketi oluşturulamadı.'}
$application=Join-Path $destination 'DataBridge'
Set-Content -LiteralPath 'latest-build.txt' -Value $application -Encoding UTF8
Write-Host "Hazır: $application\DataBridge.exe"

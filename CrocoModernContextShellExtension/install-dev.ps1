# SOLO PER LE PROVE IN SVILUPPO. Eseguire come amministratore:
#   powershell -ExecutionPolicy Bypass -File .\install-dev.ps1
# Prerequisito: OfficeFileGuard già installato (la CLI deve stare in $InstallDir).
param(
    [string]$InstallDir = "$env:ProgramFiles\OfficeFileGuard"
)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

$pkgDir = Join-Path $PSScriptRoot 'pkg'
$msix   = Join-Path $PSScriptRoot 'CrocoModernContextShellExtension.msix'

if (-not (Test-Path (Join-Path $InstallDir 'CrocoOfficeFileReserveToggle.Cli.exe'))) {
    throw "CLI non trovata in $InstallDir. Installa OfficeFileGuard o passa -InstallDir."
}

# --- strumenti SDK (versione più recente che contiene davvero gli exe) ---
function Find-SdkTool($name) {
    Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin" -Recurse -Filter $name -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -match '\\bin\\10\.\d+\.\d+\.\d+\\x64\\' } |
        Sort-Object { [version](($_.FullName -split '\\')[-3]) } |
        Select-Object -Last 1 -ExpandProperty FullName
}
$makeappx = Find-SdkTool 'makeappx.exe'
$signtool = Find-SdkTool 'signtool.exe'
if (-not $makeappx -or -not $signtool) { throw 'makeappx/signtool non trovati: installa il Windows SDK.' }

# --- rimuove la prova precedente e una eventuale registrazione di questo pacchetto ---
Get-AppxPackage 'OfficeFileGuard.ContextMenuTest' | Remove-AppxPackage -ErrorAction SilentlyContinue
Get-AppxPackage 'OfficeFileGuard.ContextMenu'     | Remove-AppxPackage -ErrorAction SilentlyContinue

# --- 1. build ---
dotnet build -c Release -p:Platform=x64
$out = Get-ChildItem "$PSScriptRoot\bin" -Recurse -Filter 'CrocoModernContextShellExtension.comhost.dll' |
       Where-Object { $_.FullName -match '\\Release\\' } | Select-Object -First 1
if (-not $out) { throw 'comhost.dll non trovata: build fallita?' }

# --- 2. copia i binari nella cartella di installazione (la "external location") ---
Copy-Item "$($out.DirectoryName)\CrocoModernContextShellExtension.*" $InstallDir -Force

# --- 3. contenuto del pacchetto: manifest + logo ---
Remove-Item $pkgDir -Recurse -Force -ErrorAction SilentlyContinue
New-Item "$pkgDir\Assets" -ItemType Directory | Out-Null
Copy-Item "$PSScriptRoot\AppxManifest.xml" $pkgDir
$png = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=='
[IO.File]::WriteAllBytes("$pkgDir\Assets\logo.png", [Convert]::FromBase64String($png))

# --- 4. certificato di prova con lo STESSO subject del manifest (valido solo su questo PC) ---
[xml]$manifest = Get-Content "$PSScriptRoot\AppxManifest.xml"
$subject = $manifest.Package.Identity.Publisher
$cert = Get-ChildItem Cert:\CurrentUser\My | Where-Object { $_.Subject -eq $subject -and $_.FriendlyName -eq 'OfficeFileGuard DEV' } | Select-Object -First 1
if (-not $cert) {
    $cert = New-SelfSignedCertificate -Type Custom -Subject $subject -KeyUsage DigitalSignature `
        -FriendlyName 'OfficeFileGuard DEV' -CertStoreLocation Cert:\CurrentUser\My `
        -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3', '2.5.29.19={text}')
}
$cer = Join-Path $PSScriptRoot 'OfficeFileGuardDev.cer'
Export-Certificate -Cert $cert -FilePath $cer | Out-Null
Import-Certificate -FilePath $cer -CertStoreLocation Cert:\LocalMachine\TrustedPeople | Out-Null

# --- 5. pack, firma, registrazione ---
Remove-Item $msix -ErrorAction SilentlyContinue
& $makeappx pack /nv /o /d $pkgDir /p $msix
& $signtool sign /fd SHA256 /sha1 $cert.Thumbprint $msix
Add-AppxPackage -Path $msix -ExternalLocation $InstallDir

Stop-Process -Name explorer -Force
Write-Host "`nFatto. Prova 'Toggle reserved' (App extensions) su un file Office."
Write-Host "Per rimuovere: Get-AppxPackage OfficeFileGuard.ContextMenu | Remove-AppxPackage"

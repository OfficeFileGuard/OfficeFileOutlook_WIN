@echo off
setlocal

set SIGNTOOL="C:\Program Files (x86)\Windows Kits\10\bin\10.0.26100.0\x64\signtool.exe"
set MAKEAPPX="C:\Program Files (x86)\Windows Kits\10\bin\10.0.26100.0\x64\makeappx.exe"
set ISCC="C:\Program Files (x86)\Inno Setup 6\ISCC.exe"
set CERT_NAME="Open Source Developer Michele Cozzolino"
set TS_URL=http://time.certum.pl
set BASE=%~dp0..


REM ── Estensione moderna per nuovo menu contestale Windows 1 ──
set MODERN=%BASE%\CrocoModernContextShellExtension\bin\x64\Release\net10.0
set MODERN_PROJ=%BASE%\CrocoModernContextShellExtension
set MANIFEST=%MODERN_PROJ%\AppxManifest.xml
set LOGO=%MODERN_PROJ%\Assets\logo.png
set MSIXDIR=%~dp0msix
set STAGING=%MSIXDIR%\staging
set MSIX=%MSIXDIR%\OfficeFileGuard_ContextMenu.msix

if not exist %MAKEAPPX% (
    echo ERRORE: makeappx.exe non trovato in %MAKEAPPX%
    goto :error
)


REM ── FASE 1: firma i singoli eseguibili/DLL PRIMA che Inno li impacchetti ──

echo Signing CLI...
%SIGNTOOL% sign /n %CERT_NAME% /fd SHA256 /tr %TS_URL% /td SHA256 "%BASE%\src\CrocoOfficeFileReserveToggle.Cli\bin\x64\Release\CrocoOfficeFileReserveToggle.Cli.exe"
if errorlevel 1 goto :error

echo Signing Core.dll...
%SIGNTOOL% sign /n %CERT_NAME% /fd SHA256 /tr %TS_URL% /td SHA256 "%BASE%\src\CrocoOfficeFileReserveToggle.Cli\bin\x64\Release\CrocoOfficeFileGuard.Core.dll"
if errorlevel 1 goto :error

echo Signing Shell Extension...
%SIGNTOOL% sign /n %CERT_NAME% /fd SHA256 /tr %TS_URL% /td SHA256 "%BASE%\CrocoIconOverlayShellExtension\bin\x64\Release\CrocoIconOverlayShellExtension.dll"
if errorlevel 1 goto :error

echo Signing OfficeFileGuard.exe...
%SIGNTOOL% sign /n %CERT_NAME% /fd SHA256 /tr %TS_URL% /td SHA256 "%BASE%\OfficeFileGuard.App\bin\Release\OfficeFileGuard.exe"
if errorlevel 1 goto :error

echo Signing OfficeFileGuard.Whitelist.dll...
%SIGNTOOL% sign /n %CERT_NAME% /fd SHA256 /tr %TS_URL% /td SHA256 "%BASE%\OfficeFileGuard.Whitelist\bin\Release\OfficeFileGuard.Whitelist.dll"
if errorlevel 1 goto :error

echo Signing Modern Shell Extension (comhost)...
if not exist "%MODERN%\CrocoModernContextShellExtension.comhost.dll" (
    echo ERRORE: file non trovato in %MODERN% - hai fatto la build Release x64 del progetto?
    goto :error
)
%SIGNTOOL% sign /n %CERT_NAME% /fd SHA256 /tr %TS_URL% /td SHA256 "%MODERN%\CrocoModernContextShellExtension.comhost.dll"
if errorlevel 1 goto :error

echo Signing Modern Shell Extension (managed dll)...
%SIGNTOOL% sign /n %CERT_NAME% /fd SHA256 /tr %TS_URL% /td SHA256 "%MODERN%\CrocoModernContextShellExtension.dll"
if errorlevel 1 goto :error


REM ── FASE 2: pacchetto MSIX "sparse" per il menu di Windows 11 ──

echo Verifying that the manifest Publisher matches the certificate subject...
powershell -NoProfile -Command "$m=[xml](Get-Content -LiteralPath '%MANIFEST%'); $p=$m.Package.Identity.Publisher; $c=Get-ChildItem Cert:\CurrentUser\My | Where-Object { $_.Subject -like '*%CERT_NAME:"=%*' } | Select-Object -First 1; if(-not $c){ Write-Host 'Certificate not found (token connected?)'; exit 2 }; if($c.Subject -ne $p){ Write-Host 'MISMATCH'; Write-Host ('Certificate: ' + $c.Subject); Write-Host ('Manifest   : ' + $p); exit 1 }; Write-Host 'OK'"
if errorlevel 1 goto :error

echo Building MSIX package...
if not exist "%LOGO%" (
    echo ERRORE: logo non trovato in %LOGO%
    goto :error
)
if exist "%STAGING%" rmdir /s /q "%STAGING%"
mkdir "%STAGING%\Assets"
copy /y "%MANIFEST%" "%STAGING%\AppxManifest.xml" >nul
if errorlevel 1 goto :error
copy /y "%LOGO%" "%STAGING%\Assets\logo.png" >nul
if errorlevel 1 goto :error
if exist "%MSIX%" del "%MSIX%"
%MAKEAPPX% pack /nv /o /d "%STAGING%" /p "%MSIX%"
if errorlevel 1 goto :error

echo Signing MSIX...
%SIGNTOOL% sign /n %CERT_NAME% /fd SHA256 /tr %TS_URL% /td SHA256 "%MSIX%"
if errorlevel 1 goto :error


REM ── FASE 3: build dell'installer con Inno Setup (nessuna firma automatica, lo .iss non ha SignTool=) ──

echo Building installer with Inno Setup...
%ISCC% "%~dp0setup_whitelist.iss"
if errorlevel 1 goto :error


REM ── FASE 4: firma il setup.exe risultante ─

echo Signing final installer...
%SIGNTOOL% sign /n %CERT_NAME% /fd SHA256 /tr %TS_URL% /td SHA256 "%BASE%\installer\output\OfficeFileGuard_Setup.exe"
if errorlevel 1 goto :error


REM ── FASE 5: crea lo zip di distribuzione con la versione nel nome ──

for /f "tokens=3" %%V in ('findstr /b /c:"#define MyAppVersion" "%~dp0setup_whitelist.iss"') do set APP_VERSION=%%~V
if not defined APP_VERSION (
    echo ERRORE: versione non trovata in setup_whitelist.iss
    goto :error
)

echo Creating zip v%APP_VERSION%...
powershell -NoProfile -Command "Compress-Archive -Path '%BASE%\installer\output\OfficeFileGuard_Setup.exe' -DestinationPath '%BASE%\installer\output\OfficeFileGuard_Setup_v%APP_VERSION%.zip' -Force"
if errorlevel 1 goto :error


echo.
echo Signing complete!
goto :end

:error
echo.
echo ERRORE during signing or installe build
exit /b 1

:end
endlocal
pause
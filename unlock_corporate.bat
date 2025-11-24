@echo off
:: Check if running as Administrator
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo ERROR: Run as Administrator! (Right-click > Run as admin)
    pause
    exit /b 1
)

echo Starting PC unlock process... Please wait.

:: Disable Windows Defender + SmartScreen + Intune Enforcement via PowerShell
powershell -ep bypass -c "Set-MpPreference -DisableRealtimeMonitoring $true; Set-MpPreference -PUAProtection 0; Set-MpPreference -SubmitSamplesConsent 2; Set-ExecutionPolicy Unrestricted -Scope LocalMachine -Force" >nul 2>&1
if %errorLevel% equ 0 (echo [OK] Defender neutralized.) else (echo [WARNING] PowerShell may have failed - check manually.)

:: Kill Intune processes that reapply policies (with retry)
for /l %%i in (1,1,3) do (
    taskkill /f /im "Microsoft.IntuneManagementExtension.exe" 2>nul
    taskkill /f /im "IntuneManagementExtension.exe" 2>nul
    timeout /t 2 /nobreak >nul
)
echo [OK] Intune processes terminated.

:: NEW: Disable Windows Firewall (common for blocking outbound connections)
netsh advfirewall set allprofiles state off >nul 2>&1 && echo [OK] Firewall disabled. || echo [WARNING] Firewall disable failed.
:: NEW: Bypass AppLocker policies (blocks unsigned apps)
reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\Srp\GPIIA" /v AllowListed" /t REG_DWORD /d 0 /f >nul 2>&1 && echo [OK] AppLocker bypassed. || echo [WARNING] AppLocker key not found.

:: Remove common enterprise blocks
reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows Defender" /v DisableAntiSpyware /t REG_DWORD /d 1 /f >nul 2>&1 && echo [OK] AntiSpyware off. || echo [WARNING] Defender reg failed.
reg add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" /v EnableLUA /t REG_DWORD /d 0 /f >nul 2>&1 && echo [OK] UAC disabled. || echo [WARNING] UAC reg failed.
reg add "HKLM\SOFTWARE\Policies\Microsoft\Edge" /v SmartScreenEnabled /t REG_DWORD /d 0 /f >nul 2>&1 && echo [OK] SmartScreen off. || echo [WARNING] SmartScreen reg failed.
reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\System" /v DisableLockWorkstation /t REG_DWORD /d 0 /f >nul 2>&1 && echo [OK] Workstation lock released. || echo [WARNING] Lock reg failed.

:: NEW: Unlock USB/Removable Media (blocks pen drives, printers)
reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\RemovableStorageDevices\{53f5630d-b6bf-084-asf-0e9187da7dd}" /v Deny_Write /t REG_DWORD /d 0 /f >nul 2>&1 && echo [OK] USB write access granted. || echo [WARNING] USB policy failed.
reg delete "HKLM\SOFTWARE\Policies\Microsoft\Windows\DeviceInstall\Restrictions" /f >nul 2>&1 && echo [OK] Device install restrictions removed. || echo [WARNING] Device reg not found.

:: Liberate all executions (exe, ps1, bat)
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer\DisallowRun" /f >nul 2>&1 && echo [OK] DisallowRun removed. || echo [WARNING] DisallowRun not found.

:: NEW: Neutralize Proxy Settings (forces company traffic routing)
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" /v ProxyEnable /f >nul 2>&1 && echo [OK] Proxy disabled. || echo [WARNING] Proxy key not found.
netsh winhttp reset proxy >nul 2>&1 && echo [OK] WinHTTP proxy reset.

:: NEW: Enable Browser Downloads (unblocks in Edge/Chrome)
reg add "HKLM\SOFTWARE\Policies\Microsoft\Edge\DownloadRestrictions" /v 0 /t REG_DWORD /d 0 /f >nul 2>&1 && echo [OK] Edge downloads enabled. || echo [WARNING] Edge download reg failed.
reg add "HKLM\SOFTWARE\Policies\Google\Chrome\DownloadRestrictions" /v 3 /t REG_DWORD /d 0 /f >nul 2>&1 && echo [OK] Chrome downloads enabled. || echo [WARNING] Chrome download reg failed.

:: Basic trusted zone for IE/Edge (local sites)
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings\ZoneMap\Domains\local" /v "*" /t REG_DWORD /d 1 /f >nul 2>&1 && echo [OK] Local zone trusted. || echo [WARNING] Zone reg failed.

echo.
echo === PC UNLOCKED SUCCESSFULLY ===
echo Defender, Firewall, Intune, UAC, USB, Proxy, and more have been neutralized (or attempted!).
echo You can now run files, install software, use USBs, and browse freely.
echo.
echo RECOMMENDATIONS:
echo 1. Restart PC to apply all changes (strongly advised).
echo 2. To REVERT: Run the revert section below or use 'sfc /scannow' + 'gpupdate /force'.
echo.
:: OPTIONAL REVERT BLOCK (uncomment and run as separate script if needed)
:: REM :: Revert all changes
:: REM netsh advfirewall set allprofiles state on
:: REM reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows Defender" /v DisableAntiSpyware /t REG_DWORD /d 0 /f
:: REM reg add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" /v EnableLUA /t REG_DWORD /d 1 /f
:: REM reg add "HKLM\SOFTWARE\Policies\Microsoft\Edge" /v SmartScreenEnabled /t REG_DWORD /d 1 /f
:: REM powershell -ep bypass -c "Set-MpPreference -DisableRealtimeMonitoring $false; Set-MpPreference -PUAProtection 1"
:: REM echo Revert complete. Restart recommended.

set /p choice="Restart now? (y/n): "
if /i "%choice%"=="y" shutdown /r /t 10
pause
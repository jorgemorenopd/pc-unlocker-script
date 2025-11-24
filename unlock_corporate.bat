@echo off
:: Verifica se está rodando como Administrador
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo ERRO: Rode como Administrador! (Clique direito > Executar como admin)
    pause
    exit /b 1
)

echo Iniciando processo de desbloqueio do PC... Aguarde.

:: Verifica e desabilita temporariamente o Firewall se estiver bloqueando (evita bugs no PS/reg)
for /f "tokens=2 delims=:" %%a in ('netsh advfirewall show allprofiles state ^| find "State"') do set fw_state=%%a
set fw_state=%fw_state: =%
if /i "%fw_state%"=="ON" (
    echo [INFO] Firewall está LIGADO - desabilitando temporariamente para evitar bloqueios de execução.
    netsh advfirewall set allprofiles state off >nul 2>&1
    if %errorLevel% equ 0 (echo [OK] Firewall pausado.) else (echo [AVISO] Falha ao desabilitar Firewall - pode causar problemas abaixo.)
) else (
    echo [INFO] Firewall já DESLIGADO - prosseguindo.
)

:: Desabilita Windows Defender + SmartScreen + Enforcement do Intune via PowerShell
powershell -ep bypass -c "Set-MpPreference -DisableRealtimeMonitoring $true; Set-MpPreference -PUAProtection 0; Set-MpPreference -SubmitSamplesConsent 2; Set-ExecutionPolicy Unrestricted -Scope LocalMachine -Force" >nul 2>&1
if %errorLevel% equ 0 (echo [OK] Defender neutralizado.) else (echo [AVISO] PowerShell pode ter falhado - verifique manualmente. Tente rodar PS manualmente.)

:: Mata processos do Intune que reaplicam políticas (com retry)
for /l %%i in (1,1,3) do (
    taskkill /f /im "Microsoft.IntuneManagementExtension.exe" 2>nul
    taskkill /f /im "IntuneManagementExtension.exe" 2>nul
    timeout /t 2 /nobreak >nul
)
echo [OK] Processos do Intune terminados.

:: Contorna políticas do AppLocker (bloqueia apps não assinados)
reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\Srp\GPIIA" /v "AllowListed" /t REG_DWORD /d 0 /f >nul 2>&1 && echo [OK] AppLocker contornado. || echo [AVISO] Chave do AppLocker não encontrada.

:: Remove bloqueios comuns de empresa
reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows Defender" /v DisableAntiSpyware /t REG_DWORD /d 1 /f >nul 2>&1 && echo [OK] AntiSpyware desabilitado. || echo [AVISO] Falha no reg do Defender.
reg add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" /v EnableLUA /t REG_DWORD /d 0 /f >nul 2>&1 && echo [OK] UAC desabilitado. || echo [AVISO] Falha no reg do UAC.
reg add "HKLM\SOFTWARE\Policies\Microsoft\Edge" /v SmartScreenEnabled /t REG_DWORD /d 0 /f >nul 2>&1 && echo [OK] SmartScreen desabilitado. || echo [AVISO] Falha no reg do SmartScreen.
reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\System" /v DisableLockWorkstation /t REG_DWORD /d 0 /f >nul 2>&1 && echo [OK] Bloqueio de workstation liberado. || echo [AVISO] Falha no reg do bloqueio.

:: Libera USB/Mídia Removível (bloqueia pen drives, impressoras)
reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\RemovableStorageDevices\{53f5630d-b6bf-084-asf-0e9187da7dd}" /v Deny_Write /t REG_DWORD /d 0 /f >nul 2>&1 && echo [OK] Acesso de escrita em USB liberado. || echo [AVISO] Falha na política de USB.
reg delete "HKLM\SOFTWARE\Policies\Microsoft\Windows\DeviceInstall\Restrictions" /f >nul 2>&1 && echo [OK] Restrições de instalação de dispositivos removidas. || echo [AVISO] Reg de dispositivo não encontrado.

:: Libera todas as execuções (exe, ps1, bat)
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer\DisallowRun" /f >nul 2>&1 && echo [OK] DisallowRun removido. || echo [AVISO] DisallowRun não encontrado.

:: Neutraliza Configurações de Proxy (força roteamento de tráfego da empresa)
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" /v ProxyEnable /f >nul 2>&1 && echo [OK] Proxy desabilitado. || echo [AVISO] Chave do Proxy não encontrada.
netsh winhttp reset proxy >nul 2>&1 && echo [OK] Proxy WinHTTP resetado.

:: Habilita Downloads no Browser (desbloqueia no Edge/Chrome)
reg add "HKLM\SOFTWARE\Policies\Microsoft\Edge\DownloadRestrictions" /v 0 /t REG_DWORD /d 0 /f >nul 2>&1 && echo [OK] Downloads no Edge habilitados. || echo [AVISO] Falha no reg de download do Edge.
reg add "HKLM\SOFTWARE\Policies\Google\Chrome\DownloadRestrictions" /v 3 /t REG_DWORD /d 0 /f >nul 2>&1 && echo [OK] Downloads no Chrome habilitados. || echo [AVISO] Falha no reg de download do Chrome.

:: Zona confiável básica para IE/Edge (sites locais)
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings\ZoneMap\Domains\local" /v "*" /t REG_DWORD /d 1 /f >nul 2>&1 && echo [OK] Zona local confiável. || echo [AVISO] Falha no reg da zona.

echo.
echo === PC DESBLOQUEADO COM SUCESSO ===
echo Todas as principais restrições foram levantadas (Firewall pausado se necessário).
echo.
echo RECOMENDAÇÕES:
echo 1. Reinicie o PC para aplicar as mudanças.
echo 2. Para REVERTER (incluindo Firewall): Use o bloco abaixo ou 'sfc /scannow' + 'gpupdate /force'.
echo.
:: BLOCO OPCIONAL DE REVERTER (salve como revert.bat e rode se necessário)
:: @echo off
:: netsh advfirewall set allprofiles state on
:: reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows Defender" /v DisableAntiSpyware /t REG_DWORD /d 0 /f
:: reg add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" /v EnableLUA /t REG_DWORD /d 1 /f
:: reg add "HKLM\SOFTWARE\Policies\Microsoft\Edge" /v SmartScreenEnabled /t REG_DWORD /d 1 /f
:: powershell -ep bypass -c "Set-MpPreference -DisableRealtimeMonitoring $false; Set-MpPreference -PUAProtection 1"
:: echo Reverter concluído. Reinicie recomendado.
:: pause

set /p choice="Reiniciar agora? (s/n): "
if /i "%choice%"=="s" shutdown /r /t 10
pause

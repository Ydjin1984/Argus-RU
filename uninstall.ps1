<#
.SYNOPSIS
    Удаление Argus, установленного для текущего пользователя.

.DESCRIPTION
    Останавливает Argus, убирает автозапуск, ярлыки, запись в «Программах и компонентах»
    и файлы программы. Настройки и история остаются, если не указан -PurgeData.

.PARAMETER PurgeData
    Удалить также настройки и историю (папки dev.argus.taskmanager).

.PARAMETER Quiet
    Без вопросов подтверждения.
#>
[CmdletBinding()]
param(
    [switch]$PurgeData,
    [switch]$Quiet,
    [switch]$FromTemp
)

$ErrorActionPreference = 'SilentlyContinue'

$AppDir = Join-Path $env:LOCALAPPDATA 'Programs\Argus'

if (-not $FromTemp) {
    if (-not $Quiet) {
        $answer = Read-Host 'Удалить Argus? Настройки и история сохранятся (введите да/y для продолжения)'
        if ($answer -notmatch '^(да|y|yes)$') {
            Write-Host 'Отменено.'
            return
        }
    }
    $tmp = Join-Path $env:TEMP 'argus-uninstall.ps1'
    Copy-Item $PSCommandPath $tmp -Force
    Start-Process -FilePath 'powershell.exe' -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $tmp, '-FromTemp', '-Quiet') -Wait
    return
}

Write-Host 'Остановка Argus...'
Get-Process argus | ForEach-Object { $_.CloseMainWindow() | Out-Null }
Start-Sleep -Milliseconds 900
Get-Process argus | Stop-Process -Force
Start-Sleep -Milliseconds 600

Write-Host 'Удаление автозапуска...'
Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'Argus'
Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run' -Name 'Argus'

Write-Host 'Удаление ярлыков...'
Remove-Item (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Argus.lnk') -Force
Remove-Item (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Argus.lnk') -Force

Write-Host 'Удаление записи в «Программах и компонентах»...'
Remove-Item -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Argus' -Recurse -Force

Write-Host 'Удаление файлов...'
Remove-Item -Path $AppDir -Recurse -Force

if ($PurgeData) {
    Write-Host 'Удаление настроек и истории...'
    Remove-Item -Path (Join-Path $env:APPDATA 'dev.argus.taskmanager') -Recurse -Force
    Remove-Item -Path (Join-Path $env:LOCALAPPDATA 'dev.argus.taskmanager') -Recurse -Force
}

Write-Host ''
Write-Host 'Argus удалён.' -ForegroundColor Green
if (-not $PurgeData) {
    Write-Host 'Настройки и история сохранены в %APPDATA% и %LOCALAPPDATA%\dev.argus.taskmanager.'
}
Start-Sleep -Seconds 1

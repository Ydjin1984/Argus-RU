<#
.SYNOPSIS
    Установка Argus — диспетчера задач для Windows — одной командой, с русским интерфейсом.

.DESCRIPTION
    Скачивает официальную сборку Argus, проверяет SHA-256, ставит программу для текущего
    пользователя (без прав администратора), создаёт ярлыки, включает автозапуск при входе
    в Windows и принудительно выбирает русский язык интерфейса.

.PARAMETER Version
    Версия для установки. По умолчанию 0.8.0.

.PARAMETER NoAutostart
    Не добавлять в автозапуск Windows.

.PARAMETER NoShortcuts
    Не создавать ярлыки в меню «Пуск» и на рабочем столе.

.PARAMETER NoLaunch
    Не запускать Argus после установки.

.PARAMETER KeepSettings
    Не менять язык интерфейса (по умолчанию ставится русский).
#>
[CmdletBinding()]
param(
    [string]$Version = '0.8.0',
    [switch]$NoAutostart,
    [switch]$NoShortcuts,
    [switch]$NoLaunch,
    [switch]$KeepSettings
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$Repo       = 'Ydjin1984/Argus-RU'
$Upstream   = 'Ray-lea/Argus'
$AppDir     = Join-Path $env:LOCALAPPDATA 'Programs\Argus'
$ExePath    = Join-Path $AppDir 'argus.exe'
$Identifier = 'dev.argus.taskmanager'

function Write-Step { param([string]$Text) Write-Host ''; Write-Host "==> $Text" -ForegroundColor Cyan }
function Write-Ok   { param([string]$Text) Write-Host "    [OK] $Text" -ForegroundColor Green }
function Write-Info { param([string]$Text) Write-Host "    $Text" -ForegroundColor Gray }
function Write-Warn { param([string]$Text) Write-Host "    [!] $Text" -ForegroundColor Yellow }

# --- архитектура -----------------------------------------------------------
$arch = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64' -or $env:PROCESSOR_ARCHITEW6432 -eq 'ARM64') { 'arm64' } else { 'x64' }
Write-Step 'Argus: установка с русским интерфейсом'
Write-Info "Версия: $Version, архитектура: $arch, пользователь: $env:USERNAME"

# --- скачивание ------------------------------------------------------------
$asset = 'Argus_' + $Version + '_' + $arch + '.exe'
$temp  = Join-Path $env:TEMP ('argus-setup-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $temp | Out-Null

$urls = @(
    ('https://github.com/' + $Repo + '/releases/download/v' + $Version + '/' + $asset),
    ('https://github.com/' + $Upstream + '/releases/download/v' + $Version + '/' + $asset)
)

Write-Step "Скачивание $asset"
$downloaded = $false
foreach ($url in $urls) {
    try {
        Write-Info $url
        Invoke-WebRequest -Uri $url -OutFile (Join-Path $temp $asset) -UseBasicParsing -TimeoutSec 300
        $downloaded = $true
        break
    } catch {
        Write-Warn "Не удалось: $($_.Exception.Message)"
    }
}
if (-not $downloaded) {
    throw "Не удалось скачать $asset. Проверьте подключение к интернету."
}
Write-Ok ('Скачано: {0:N1} МБ' -f ((Get-Item (Join-Path $temp $asset)).Length / 1MB))

# --- проверка SHA-256 ------------------------------------------------------
Write-Step 'Проверка контрольной суммы'
$expected = @{
    'x64'   = 'cb58ed8061b9457cd30c8088fac00eba2efef4f2d23942c8344169c26aae993b'
    'arm64' = 'ab54b6219121f622f497afd58c12f42b5ad332bf41c4c1c3f46a0137874918cc'
}
$hash = (Get-FileHash (Join-Path $temp $asset) -Algorithm SHA256).Hash.ToLower()
$known = $null
$sumUrls = @(
    ('https://github.com/' + $Repo + '/raw/main/SHA256SUMS.txt'),
    ('https://github.com/' + $Upstream + '/releases/download/v' + $Version + '/SHA256SUMS.txt')
)
foreach ($u in $sumUrls) {
    try {
        $text = (Invoke-WebRequest -Uri $u -UseBasicParsing -TimeoutSec 60).Content
        $line = ($text -split "\r?\n" | Where-Object { $_ -match [regex]::Escape($asset) } | Select-Object -First 1)
        if ($line) {
            $known = ($line -split '\s+')[0].Trim().ToLower()
            break
        }
    } catch { }
}
if (-not $known) { $known = $expected[$arch] }
if ($hash -ne $known) {
    throw "Контрольная сумма не совпала. Получено: $hash, ожидалось: $known"
}
Write-Ok ('SHA-256 совпадает: ' + $hash.Substring(0, 16) + '...')

# --- остановка работающего экземпляра --------------------------------------
Write-Step 'Подготовка'
Get-Process argus -ErrorAction SilentlyContinue | ForEach-Object { $_.CloseMainWindow() | Out-Null }
Start-Sleep -Milliseconds 900
Get-Process argus -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 600

# --- файлы -----------------------------------------------------------------
New-Item -ItemType Directory -Force -Path $AppDir | Out-Null
if (Test-Path $ExePath) { Remove-Item $ExePath -Force }
Copy-Item (Join-Path $temp $asset) $ExePath -Force
Write-Ok "Программа: $ExePath"

# --- скрипт удаления -------------------------------------------------------
$uninstallScript = Join-Path $AppDir 'uninstall.ps1'
try {
    Invoke-WebRequest -Uri ('https://github.com/' + $Repo + '/raw/main/uninstall.ps1') -OutFile $uninstallScript -UseBasicParsing -TimeoutSec 120
} catch {
    Write-Warn 'Не удалось скачать uninstall.ps1 (удаление будет доступно вручную).'
}

# --- запись в «Программы и компоненты» -------------------------------------
$uninstallKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Argus'
New-Item -Path $uninstallKey -Force | Out-Null
Set-ItemProperty $uninstallKey -Name 'DisplayName'     -Value 'Argus'
Set-ItemProperty $uninstallKey -Name 'DisplayVersion'  -Value $Version
Set-ItemProperty $uninstallKey -Name 'Publisher'       -Value 'Argus contributors'
Set-ItemProperty $uninstallKey -Name 'DisplayIcon'     -Value ($ExePath + ',0')
Set-ItemProperty $uninstallKey -Name 'InstallLocation' -Value $AppDir
Set-ItemProperty $uninstallKey -Name 'UninstallString' -Value ('powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' + $uninstallScript + '"')
Set-ItemProperty $uninstallKey -Name 'QuietUninstallString' -Value ('powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' + $uninstallScript + '" -FromTemp')
Set-ItemProperty $uninstallKey -Name 'NoModify' -Value 1 -Type DWord
Set-ItemProperty $uninstallKey -Name 'NoRepair' -Value 1 -Type DWord
Set-ItemProperty $uninstallKey -Name 'EstimatedSize' -Value 40000 -Type DWord
Write-Ok 'Добавлено в «Программы и компоненты»'

# --- ярлыки ----------------------------------------------------------------
if (-not $NoShortcuts) {
    Write-Step 'Ярлыки'
    $ws = New-Object -ComObject WScript.Shell
    $links = @(
        (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Argus.lnk'),
        (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Argus.lnk')
    )
    foreach ($link in $links) {
        $lnk = $ws.CreateShortcut($link)
        $lnk.TargetPath       = $ExePath
        $lnk.WorkingDirectory = $AppDir
        $lnk.IconLocation     = ($ExePath + ',0')
        $lnk.Description      = 'Диспетчер задач Argus'
        $lnk.Save()
        Write-Ok (Split-Path $link -Leaf)
    }
}

# --- автозапуск ------------------------------------------------------------
if (-not $NoAutostart) {
    Write-Step 'Автозапуск при входе в Windows'
    $run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    New-Item -Path $run -Force | Out-Null
    Set-ItemProperty -Path $run -Name 'Argus' -Value ('"' + $ExePath + '" --hidden') -Type String

    $approved = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
    New-Item -Path $approved -Force | Out-Null
    $bytes = New-Object byte[] 12
    $bytes[0] = 2
    Set-ItemProperty -Path $approved -Name 'Argus' -Value $bytes -Type Binary
    Write-Ok 'Автозапуск включён (запуск в трей)'
}

# --- русский язык ----------------------------------------------------------
if (-not $KeepSettings) {
    Write-Step 'Русский язык интерфейса'
    $settingsDir  = Join-Path $env:APPDATA $Identifier
    $settingsPath = Join-Path $settingsDir 'settings.json'
    New-Item -ItemType Directory -Force -Path $settingsDir | Out-Null

    $json = $null
    if (Test-Path $settingsPath) {
        try {
            $raw = [System.IO.File]::ReadAllText($settingsPath, [System.Text.Encoding]::UTF8)
            if ($raw.Trim()) { $json = $raw | ConvertFrom-Json }
        } catch {
            Write-Warn 'Существующие настройки не прочитаны, будут заменены.'
        }
    }
    if ($null -eq $json) { $json = [pscustomobject]@{} }
    $json | Add-Member -NotePropertyName 'language' -NotePropertyValue 'ru-RU' -Force

    $text = $json | ConvertTo-Json -Depth 32
    [System.IO.File]::WriteAllText($settingsPath, $text, (New-Object System.Text.UTF8Encoding($false)))
    Write-Ok 'Язык интерфейса: русский (ru-RU)'
}

# --- уборка временных файлов ----------------------------------------------
Remove-Item $temp -Recurse -Force -ErrorAction SilentlyContinue

# --- запуск ----------------------------------------------------------------
if (-not $NoLaunch) {
    Write-Step 'Запуск'
    Start-Process -FilePath $ExePath -WorkingDirectory $AppDir | Out-Null
    Start-Sleep -Seconds 4
    $proc = Get-Process argus, argus-admin, argus-taskmgr-ui -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($proc) { Write-Ok "Argus работает (PID $($proc.Id))" } else { Write-Warn 'Процесс не найден — запустите вручную.' }
}

Write-Host ''
Write-Host 'Готово. Argus установлен с русским интерфейсом.' -ForegroundColor Green
Write-Host "  Программа : $ExePath"
Write-Host '  Ярлыки    : меню «Пуск» и рабочий стол'
Write-Host '  Автозапуск: при входе в Windows, сразу в трей'
Write-Host '  Удаление  : «Параметры > Приложения > Argus» или uninstall.ps1'
Write-Host ''

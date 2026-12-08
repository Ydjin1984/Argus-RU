# Argus RU — диспетчер задач для Windows на русском

Установка **одной командой**: официальная сборка [Argus](https://github.com/Ray-lea/Argus) 0.8.0,
русский интерфейс, автозапуск при входе в Windows, ярлыки. Права администратора не нужны.

## Установка

Откройте **PowerShell** (Win + R → `powershell` → Enter) и выполните:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://github.com/Ydjin1984/Argus-RU/raw/main/install.ps1 -OutFile $env:TEMP\argus-install.ps1; & $env:TEMP\argus-install.ps1"
```

Если удобнее короткая запись:

```powershell
powershell -c "iwr https://github.com/Ydjin1984/Argus-RU/raw/main/install.ps1 -OutFile $env:TEMP\a.ps1; & $env:TEMP\a.ps1"
```

После установки Argus запустится и появится в трее. При следующем входе в Windows он
запускается сам, сразу в трей (без окна).

## Что делает скрипт

| Шаг | Действие |
|-----|----------|
| 1 | Определяет архитектуру (x64 / ARM64) и скачивает сборку с проверкой SHA-256 |
| 2 | Ставит программу в `%LOCALAPPDATA%\Programs\Argus` — только для текущего пользователя |
| 3 | Принудительно включает **русский язык** `ru-RU` в `settings.json` |
| 4 | Создаёт ярлыки в меню «Пуск» и на рабочем столе |
| 5 | Прописывает автозапуск: `HKCU\...\Run` + `StartupApproved` (параметр `--hidden` — старт в трей) |
| 6 | Добавляет запись в «Параметры → Приложения» с рабочим удалением |
| 7 | Запускает Argus |

## Параметры

```powershell
& "$env:TEMP\argus-install.ps1" -NoAutostart    # без автозапуска
& "$env:TEMP\argus-install.ps1" -NoShortcuts    # без ярлыков
& "$env:TEMP\argus-install.ps1" -NoLaunch       # не запускать после установки
& "$env:TEMP\argus-install.ps1" -KeepSettings   # не менять язык (оставить системный)
& "$env:TEMP\argus-install.ps1" -Version 0.8.0  # конкретная версия
```

## Удаление

Через «Параметры → Приложения → Argus → Удалить» либо:

```powershell
irm https://github.com/Ydjin1984/Argus-RU/raw/main/uninstall.ps1 -OutFile $env:TEMP\argus-uninstall.ps1; & $env:TEMP\argus-uninstall.ps1
```

Настройки и история сохраняются; `-PurgeData` удаляет и их.

## Требования

- Windows 10 или 11 (x64 или ARM64)
- Windows PowerShell 5.1 (есть в системе) или PowerShell 7
- Интернет при первой установке (около 37 МБ)

## Ограничения

- Ставится **для текущего пользователя** — без прав администратора. Поэтому недоступны
  привилегированная служба Argus и замена Диспетчера задач Windows: они требуют
  администратора. Остальные возможности работают как обычно.
- Это portable-сборка, поэтому встроенное обновление недоступно: новая версия ставится
  повторным запуском установщика с `-Version`.
- SHA-256 сверяется с контрольной суммой официального релиза.

## Репозитории

- **Установка** (этот репозиторий): https://github.com/Ydjin1984/Argus-RU
- **Исходный код проекта**: https://github.com/Ydjin1984/Argus

## Источник и лицензия

Проект — [Ray-lea/Argus](https://github.com/Ray-lea/Argus), лицензия **AGPL-3.0-or-later**
(см. `LICENSE`). Этот репозиторий — установщик и русская настройка поверх официальных
сборок; исходный код не изменялся.

## Файлы

- `install.ps1` — установка
- `uninstall.ps1` — удаление
- `SHA256SUMS.txt` — контрольные суммы сборок

Официальная сборка Argus 0.8.0 (Ray-lea/Argus) с проверенными контрольными суммами.

Установка одной командой:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://github.com/Ydjin1984/Argus-RU/raw/main/install.ps1 -OutFile $env:TEMP\argus-install.ps1; & $env:TEMP\argus-install.ps1"
```

Что делает установщик: скачивает сборку, сверяет SHA-256, ставит для текущего пользователя, включает русский интерфейс (ru-RU), создаёт ярлыки и автозапуск при входе в Windows.
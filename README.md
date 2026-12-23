# Xiaomi PC Manager — русская локализация (6.x)

Неофициальный русский перевод интерфейса **小米电脑管家 (Xiaomi PC Manager)** для Windows 10/11.

Проект основан на английском патче [XiaomiPCManager-English](https://github.com/kremonia/XiaomiPCManager-English) (MIT) и технике нативного патчинга [yoursAnthony/XiaomiPCManager-Locale-Patch](https://github.com/yoursAnthony/XiaomiPCManager-Locale-Patch) (MIT).

У Xiaomi PC Manager нет официальной русской (как и английской) версии: приложение выходит только на китайском и игнорирует язык Windows. Этот патч переписывает тексты интерфейса прямо в установленном приложении: резервная копия оригиналов делается до любых изменений, откат — `RESTORE-CHINESE.bat` / `scripts\Restore.ps1`.

## Что переводится

| Область | Как переводится |
|---|---|
| Главное окно, настройки, инструменты, драйверы, «Об этом ПК», Центр управления и др. (WebView2, `main.js`) | словарь `translations/web-ru.json` (~1500 ключей: полные строки и фрагменты), `scripts/WebBundlePatcher.cs` + `scripts/Patch-Web.ps1` |
| Нативные строки .NET-оболочки — ru-RU сателлит `XiaomiPCManager.resources.dll` (671 строка) | `translations/strings-ru.json`, собирается в `scripts/Install6-RU.ps1` |
| IL-строки и BAML-ресурсы `XiaomiPcManager.dll` (диалоги, уведомления, «Готово», «Изменить порядок» и т. п.) | `translations/il-ru.json`, `translations/baml-ru.json`, `scripts/Patch-Assembly-ru.ps1` |
| Буфер обмена — `XiaomiClipboard.dll` (трей, «Вставить», типы и источники) | `translations/xiaomiclipboard-ru.json`, `scripts/Patch-Clipboard6.ps1` |
| Мелкие правки Web-интерфейса на лету (склеенные строки, карточки, бейдж, имена клавиш) | `scripts/ru-fix.js` |
| Заголовок окна | переписывается в BAML при сборке |

Длинные юридические тексты (политика конфиденциальности) и часть скрытых/служебных строк переведены фрагментно или оставлены как есть — как и в английском патче.

## Установка

Требования: Windows 10/11 x64, установленный **Xiaomi PC Manager 6.0.2.47** (по умолчанию — `C:\Program Files\MI\XiaomiPCManager\6.0.2.47`).

1. Скачайте репозиторий (Code → Download ZIP или `git clone`).
2. Запустите **PowerShell от имени администратора**:
   ```powershell
   cd <папка репозитория>
   powershell -ExecutionPolicy Bypass -File .\scripts\Install6-RU.ps1
   ```
   При первом запуске скрипт:
   - останавливает процессы Xiaomi PC Manager;
   - сохраняет оригиналы файлов в `state\6.0.2.47\original\`;
   - при необходимости скачивает Mono.Cecil из NuGet (nuget.org);
   - патчит web-бандл `main.js` и `manager_ddf.json`, `XiaomiPcManager.dll`, `XiaomiClipboard.dll`, собирает ru-RU сателлит, кладёт `dist\ru-fix.js` и правит `index.html`.
3. Запустите Xiaomi PC Manager заново (`XiaomiPCManager.exe` из папки версии или через ярлык).
   Журнал установки: `%TEMP%\ru6_install_log.txt`.

Проверка: интерфейс должен быть на русском. Скриншоты в `screenshots/` — из английской версии апстрима.

## Откат

`RESTORE-CHINESE.bat` (или `scripts\Restore.ps1`) — восстанавливает оригинальные файлы из `state\6.0.2.47\original`.

## После обновления приложения

Встроенный апдейтер Xiaomi PC Manager заменяет файлы приложения — просто повторите установку (`Install6-RU.ps1`). Скрипт рассчитан на версию 6.0.2.47; для другой версии 6.0.x поправьте путь `$appDir` в начале `scripts\Install6-RU.ps1`.

## Состав репозитория

- `scripts/` — PowerShell/C#-патчеры: `Install6-RU.ps1` (установка русской локализации), `Restore.ps1` (откат), `Patch-*.ps1`, `WebBundlePatcher.cs`, `BamlRuHelper.cs`, `ru-fix.js`; утилиты разработчика (`ru_build6.js`, `ru_translate6.js`, `find_chinese.ps1`, `find_literals.ps1`, `inspect_dll.ps1`), а также скрипты английского патча 5.8.x из апстрима (`Install.ps1`, `Patch-Pri.ps1`, …).
- `translations/` — словари: `web-ru.json` (web-интерфейс), `strings-ru.json` (сателлит .NET), `il-ru.json` и `baml-ru.json` (DLL), `xiaomiclipboard-ru.json`; английские словари (`*-en.json`) из апстрима.
- `screenshots/`, `icons/` — скриншоты и иконки OSD из апстрима.
- `state/`, `.tools/` — рабочие папки (оригиналы, сборка, инструменты), в репозиторий не входят (см. `.gitignore`).
- `README.upstream-en.md` — оригинальный README английского патча.

## Благодарности

- [kremonia/XiaomiPCManager-English](https://github.com/kremonia/XiaomiPCManager-English) (форк [kolpomanob/XiaomiPCManager-English](https://github.com/kolpomanob/XiaomiPCManager-English)) — английский патч, на котором основан проект (MIT).
- [yoursAnthony/XiaomiPCManager-Locale-Patch](https://github.com/yoursAnthony/XiaomiPCManager-Locale-Patch) — исходная техника нативного патчинга (MIT).

## Лицензия

MIT — см. [LICENSE](LICENSE) и [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Неофициальный перевод; не связан с Xiaomi.

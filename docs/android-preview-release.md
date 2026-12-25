# Выпуск Android Preview и сборка для показа по USB

Эти две сборки используют разные идентификаторы и ключи. Для общего доступа предназначен только файл Preview. Процесс выпуска полной версии для внешнего HTTPS API описан [отдельно](deployment.md).

| | Preview | Anfilada USB |
|---|---|---|
| Пакет | `ru.spbu.anfilada.preview` | `ru.spbu.anfilada.classroom` |
| Сервер | Не нужен, разрешение на интернет удалено | `127.0.0.1:8128` на устройстве через adb reverse |
| Материалы | 17 репродукций и CREDITS.txt | Полный комплект для закрытого показа |
| Соперник | Василий | Василий или второй игрок на том же API |
| Поставка | Публичный GitHub Release с тегом `preview-X.Y.Z` | Команде отдельно, в релиз не загружаем |

## Проверка 0.2.0+3 от 25 декабря 2026 года

Обе сборки сделаны из [8da565a](https://github.com/Akhunzianov/anfilada/tree/8da565a72f9d839880a0d1a7d57e5078da1508e7). Проверяли на эмуляторе Android 15 (API 35, x86_64). Физическое устройство и кабель в этом прогоне не использовали.

- [Preview](https://github.com/Akhunzianov/anfilada/releases/tag/preview-0.2.0) · [CI](https://github.com/Akhunzianov/anfilada/actions/runs/51775373924). Прошли первое музейное задание в опубликованной 0.1.1. Включили авиарежим, отключили Wi-Fi, установили 0.2.0 через `adb install -r` и снова открыли музей. Остались 50 опыта, 10 монет и одна улика из четырёх. Доступен уровень 2. Сравните [до](https://github.com/Akhunzianov/anfilada/releases/download/preview-0.2.0/preview-before-0.1.1.png) и [после](https://github.com/Akhunzianov/anfilada/releases/download/preview-0.2.0/preview-after-0.2.0.png). В «Реставраторе» ответили на вопрос без сети. Сверили SHA-256 всех шести файлов с GitHub.
- [USB, сборка в CI](https://github.com/Akhunzianov/anfilada/actions/runs/51775373664). Установили рядом с Preview, включили `adb reverse tcp:8128 tcp:8128`. Гость на Android создал живую битву «Реставратор». Второй гость присоединился из браузера по коду. В автоматическом прогоне сервер получил 10 ответов от двух игроков за пять раундов, завершил матч и выдал результат 569:0. Сервер работал на ноутбуке, использовали SQLite и Redis. Проверили состав APK, включая 23 панорамы. Для совместной игры приложение требует действующего подключения к серверу.

## Сборка

1. Увеличьте версию в `app/pubspec.yaml`. Для `0.2.0+3` Android показывает пользователю `0.2.0`, а при обновлении использует номер сборки `3`. У следующего обновления увеличьте номер, в том числе при исправлениях. Протестируйте код и отправьте изменения приложения в main.
2. Дождитесь успешных проверок приложения и [Android preview](../.github/workflows/preview.yml). Сборка при push готовит автономный APK. Для ручной пересборки оставьте поле `usb_recipient` пустым.
3. Для второго APK запустите тот же workflow вручную с **публичным** получателем age. На машине выпуска выполните из корня репозитория

```bash
data="${XDG_DATA_HOME:-$HOME/.local/share}"
gh workflow run preview.yml --ref main \
  -f usb_recipient="$(age-keygen -y "$data/anfilada-classroom/transfer.agekey")"
```

Сверьте SHA обоих запусков. В Actions хранится только зашифрованный артефакт USB со сроком хранения один день. Передача артефакта не меняет видимость уже существующих исходников. [Ограничения по изображениям](defense/access.md#media).

## Подпись и проверка

Подпись выполняется локально ответственным за выпуск. Закрытые ключи и пароли не передаются в Actions. Инструменты в PATH — Python 3.12, gh, age, JDK и aapt, aapt2, apksigner из Android SDK Build Tools 36.0.0. Используйте проверенную версию скрипта и только артефакты доверенных запусков из репозитория команды.

В каталоге данных пользователя находятся две закрытые папки `anfilada-preview` и `anfilada-classroom` с правами 0700. В каждой хранится одноимённый ключ без префикса anfilada- (`preview.p12` или `classroom.p12`) и файл пароля `storepass`. Псевдонимы ключей — preview и classroom. Права на файлы 0600. Закрытый ключ доставки `transfer.agekey` нужен только для USB. Сохраните зашифрованную резервную копию этих папок вне ноутбука. Не пересылайте их с APK. При смене ключа подписи обычное обновление установленной игры не пройдёт. Отпечатки сертификатов закреплены в [sign_candidate.py](../tools/sign_candidate.py).

Укажите номера двух запусков в PREVIEW_RUN и USB_RUN. Для обоих нужен один и тот же проверенный коммит. Работайте в чистом каталоге вывода вне Git.

```bash
set -eu
rev=$(gh run view "$PREVIEW_RUN" --json headSha --jq .headSha)
test "$rev" = "$(gh run view "$USB_RUN" --json headSha --jq .headSha)"
out=$(mktemp -d)
gh run download "$PREVIEW_RUN" -n android-preview -D "$out/preview"
gh run download "$USB_RUN" -n classroom-encrypted -D "$out/usb"
python3 tools/sign_candidate.py preview "$out/preview/Anfilada-preview.apk" "$out/public" --revision "$rev"
python3 tools/sign_candidate.py classroom "$out/usb/usb.apk.age" "$out/classroom" --revision "$rev"
(cd "$out/public" && sha256sum *.apk BUILD.txt CREDITS.txt > SHA256SUMS)
echo "$out"
```

Проверьте установку Preview поверх предыдущей опубликованной версии с сохранением прогресса. В GitHub Releases используйте тег `preview-X.Y.Z` на SHA сборки и файлы из **public**. Ветка выпуска для тега `vX.Y.Z` предназначена для отдельного полного продукта и требует своего окружения.

## Показ живой дуэли

В USB-сборке используйте только демонстрационные профили. На телефоне разрешите отладку по USB для доверенного ноутбука. После подключения к работающему стенду команды выполните

```bash
python3 tools/connect_usb.py --apk /path/to/Anfilada-0.2.0-usb.apk
```

Команда проверит `/ready`, установит APK и настроит `adb reverse tcp:8128 tcp:8128`. При использовании API из `./tools/server.sh up` укажите дополнительно `--port 8000`. Повторное подключение выполняется без аргумента `--apk`. Для второго телефона добавьте `--device` и серийный номер из `adb devices`.

Откройте «Битвы» на телефоне и в браузере, подключённом к тому же серверу. Создайте живую игру на одном экране и введите код на другом. После показа выполните `python3 tools/connect_usb.py --disconnect`, отключите отладку по USB. Для игры в одиночку с Василием сервер не нужен.

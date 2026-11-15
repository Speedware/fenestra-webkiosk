# fenestra-webkiosk

Лёгкий Linux-образ веб-киоска на базе Debian live-build. Chromium в режиме kiosk открывает заданный сайт, сам перезагружает страницу после периода простоя и шлёт heartbeat в Uptime Kuma. Настройки (URL, интервал, push-адрес) хранятся в конфиге на отдельном persistent-разделе флешки и переживают перезагрузку.

## Требования

`live-build` использует `chroot`/`debootstrap`/монтирование файловых систем —
это специфика Linux-ядра, нативно на macOS и Windows не работает. Поэтому
сборка на этих системах идёт через Docker (Docker Desktop под капотом гоняет
настоящий Linux — VM на macOS, WSL2 на Windows, — так что `--privileged`-контейнер
даёт всё нужное для `chroot`/`debootstrap`).

- **Linux** — можно собирать нативно (`sudo apt install live-build parted`)
  либо через Docker.
- **macOS / Windows** — только через Docker Desktop. На Windows скрипты
  `.sh` нужно запускать из WSL2 или Git Bash (обычный PowerShell/cmd не
  подходит, так как это shell-скрипты).

Записывать готовый образ на флешку и создавать на ней доп. раздел для
конфига никакого Linux не требуется вообще — это делает сам киоск
автоматически при первом включении (см. ниже).

## Настройка конфига

Реальный конфиг (`.../etc/kiosk/kiosk.conf.default`) не хранится в
репозитории — в нём URL сайта и секретный push-токен Uptime Kuma. Перед сборкой создайте его из шаблона:

```bash
cp config/includes.chroot/etc/kiosk/kiosk.conf.default.example \
   config/includes.chroot/etc/kiosk/kiosk.conf.default
```

и заполните реальными значениями:

```ini
KIOSK_URL="https://example.com"
REFRESH_INTERVAL_MINUTES=10
SCREEN_ORIENTATION="normal"
UPTIME_KUMA_PUSH_URL="https://kuma.example.com/api/push/<token>?status=up&msg=OK&ping="
UPTIME_KUMA_PUSH_INTERVAL_SECONDS=60
```

`UPTIME_KUMA_PUSH_URL` — это ссылка Push-монитора целиком, как её показывает Uptime Kuma (со всеми query-параметрами). Интервал push-монитора в самой Uptime Kuma должен быть больше `UPTIME_KUMA_PUSH_INTERVAL_SECONDS`, иначе
будут ложные срабатывания "down".

`SCREEN_ORIENTATION` — поворот экрана, 4 положения:

- `normal` — горизонтально (по умолчанию);
- `left` — вертикально, поворот на 90° против часовой;
- `right` — вертикально, поворот на 90° по часовой;
- `inverted` — горизонтально, перевёрнуто на 180°.

Применяется через `xrandr --rotate` при каждом старте X. Если на экране есть
тач (устройство с "touch" в названии в `xinput list`), координаты тача
автоматически подстраиваются под тот же поворот.

После первой загрузки киоска конфиг можно менять прямо на устройстве — `/etc/kiosk/kiosk.conf` лежит на persistent-разделе и правки переживают перезагрузку (`sudo systemctl restart kiosk.service`).

## Сборка образа

Через Docker:

```bash
./build-docker.sh
```

Нативно на Linux:

```bash
./build.sh
```

Результат в обоих случаях — `live-image-amd64.hybrid.iso` в корне проекта.
Используйте флешку минимум на 4-8 ГБ — свободное место после ISO уйдёт под
persistent-раздел (создаётся автоматически, см. ниже).

## Запись на флешку

Запишите `live-image-amd64.hybrid.iso` на флешку любым инструментом:

- **balenaEtcher** / **Rufus** (Windows/macOS/Linux) — выбрать файл, выбрать
  флешку, записать. Для Rufus: режим "DD Image"/ISO как есть, без создания
  дополнительных разделов средствами самого Rufus — их создаст сам киоск
  при первом запуске.
- Либо `dd` на Linux/macOS:

  ```bash
  sudo dd if=live-image-amd64.hybrid.iso of=/dev/sdX bs=4M status=progress conv=fsync
  ```

  Обязательно проверьте имя устройства (`lsblk` на Linux, `diskutil list`
  на macOS) — команда уничтожает все данные на нём.

## Persistent-раздел (создаётся автоматически)

Отдельного шага на компьютере не требуется. При первом включении киоска
`kiosk-persistence-setup.service`:

1. проверяет, есть ли на флешке раздел с меткой `persistence`;
2. если нет — создаёт ext4-раздел на свободном месте флешки (том самом,
   которое осталось после записи ISO) и кладёт туда `persistence.conf`
   для live-boot (сохраняются `/etc/kiosk`, `/var/log/kiosk`,
   `/etc/NetworkManager/system-connections`);
3. один раз перезагружается, чтобы live-boot подхватил новый раздел.

## Структура проекта

```
auto/                   — служебные скрипты live-build (config/clean/build)
config/package-lists/   — список пакетов образа
config/hooks/normal/    — хуки сборки (создание пользователя kiosk, systemd-юниты)
config/includes.chroot/ — файлы, которые попадают прямо в образ
scripts/                — вспомогательные скрипты для подготовки флешки
build.sh                — обёртка lb clean/config/build (нативная сборка на Linux)
build-docker.sh         — сборка в Docker-контейнере (Linux и macOS)
Dockerfile              — окружение для сборки (Debian + live-build)
```

## Как это работает на устройстве

- `kiosk-persistence-setup.service` — при первом включении создаёт
  persistent-раздел на флешке и перезагружается.
- `kiosk.service` — поднимает X (`startx`) и Chromium в kiosk-режиме
  (`/usr/local/bin/kiosk-xsession`).
- `kiosk-idle-watchdog.service` — следит за простоем через `xprintidle` и
  раз в `REFRESH_INTERVAL_MINUTES` жмёт F5 в окне браузера, если им не
  пользуются.
- `kiosk-heartbeat.service` — раз в `UPTIME_KUMA_PUSH_INTERVAL_SECONDS` дёргает
  push-URL Uptime Kuma.
- `kiosk-status.sh` и `kiosk-reload` — вспомогательные скрипты для ручной
  диагностики и принудительной перезагрузки страницы (например, по SSH).

## Диагностика

```bash
systemctl status kiosk.service kiosk-idle-watchdog.service kiosk-heartbeat.service
journalctl -u kiosk.service -f
/usr/local/bin/kiosk-status.sh
```

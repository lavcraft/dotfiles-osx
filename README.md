# dotfiles-osx

Конфиги и скрипты для консольного окружения на macOS: zsh, tmux, vim, обёртки
над transmission-remote и wireguard. Точка входа — `install-from-scratch.sh`,
который последовательно прогоняет установочные скрипты из подкаталогов.

## Быстрый старт

```bash
./install-from-scratch.sh
```

или по шагам (порядок важен, скрипты зависят от предыдущих):

```bash
init/0-bootstrap.sh            # homebrew, sdkman, oh-my-zsh
init/1-bootstrap-tools.sh      # brew-пакеты, cask-приложения, sdk-пакеты
shell/0-install-shell-configs.sh  # симлинки конфигов и скриптов в ~ и ~/.bin
shell/1-configure-zsh.sh       # oh-my-zsh плагины и темы
tmux/0-install-and-configure-tmux.sh
vim/0-install.sh               # vim-plug + симлинки vimrc/init.vim
```

Все установочные скрипты работают через симлинки: правки в репозитории сразу
попадают в `~`, `~/.bin` и `~/.zsh/completions`.

## Структура

```
init/      bootstrap окружения и установка софта
shell/     zsh-конфиги, алиасы, скрипты и user-bin-scripts
tmux/      tmux.conf и сопутствующие скрипты
vim/       vimrc (через vim-plug, одновременно конфиг для nvim)
.functions общие хелперы для установочных скриптов
```

## shell/

`0-install-shell-configs.sh` ставит симлинки:

- `zshrc`, `aliases`, `scripts`, `keyrebinder` → `~/.*`
- `user-bin-scripts/*` → `~/.bin/`
- `zsh-completions/*` → `~/.zsh/completions/`
- скачивает fzf completion/key-bindings в `~/`

### user-bin-scripts

| Скрипт | Назначение |
|---|---|
| `tsm-*` | обёртки над `transmission-remote` (алиас `tsm`): `tsm-open` — открыть файл торрента в Finder (через fzf), `tsm-only-last` — качать только последний файл торрента, `tsm-only-last-for-last` — то же для последнего добавленного торрента, `tsm-rem-by-contain` — удалить торренты по подстроке имени |
| `vpn` | обёртка над `sudo wg-quick up/down <interface>` |
| `kill.by-tcp-port`, `kill.ps` | интерактивное убийство процессов |

### zsh-completions

- `_vpn` — автокомплит для `vpn`: интерфейсы подхватываются из
  `/opt/homebrew/etc/wireguard/*.conf`, статус up/down определяется по наличию
  `/var/run/wireguard/<iface>.name`; вторым аргументом предлагается только
  противоположное действие (up для поднятых не предлагается).

Конфиги wireguard живут в `/opt/homebrew/etc/wireguard/` (symlink'и на
`~/Documents/backups/wg-configs/`) и описывают `PreUp/PostUp/PostDown`-хуки
(`postscripts.sh` — маршруты до корпоративных ресурсов в обход туннеля).

## Зависимости

Homebrew, oh-my-zsh, fzf, transmission (для `tsm-*`), wireguard-tools
(для `vpn`). Ставятся скриптами из `init/`.

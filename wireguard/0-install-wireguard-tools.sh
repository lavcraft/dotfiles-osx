#!/bin/bash

set -o pipefail -e
CURDIR=$(dirname $BASH_SOURCE)
source $CURDIR/../.functions
pushd $CURDIR

_title 'Configure wireguard hooks and watchdog (user-level, no sudo)'

WG_CONFIGS="$HOME/Documents/backups/wg-configs"

_install "symlink postscripts.sh into $WG_CONFIGS"
if [ -f "$WG_CONFIGS/postscripts.sh" ] && [ ! -L "$WG_CONFIGS/postscripts.sh" ]; then
  mv -v "$WG_CONFIGS/postscripts.sh" "$WG_CONFIGS/postscripts.sh.local-bak"
fi
ln -sfv "$PWD/postscripts.sh" "$WG_CONFIGS/postscripts.sh"

mkdir -p ~/.bin

_install 'symlink vpn-watchdog to ~/.bin/vpn-watchdog'
ln -sfv "$PWD/vpn-watchdog" "$HOME/.bin/vpn-watchdog"

popd

echo
_warn 'Watchdog daemon needs root. Run: sudo wireguard/1-install-watchdog-daemon.sh'

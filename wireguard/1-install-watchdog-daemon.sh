#!/bin/bash

set -o pipefail -e
CURDIR=$(dirname $BASH_SOURCE)

if [[ $EUID -ne 0 ]]; then
  echo "Run with sudo: sudo $0" >&2
  exit 1
fi

echo "Installing local.wg-watchdog.plist to /Library/LaunchDaemons"
cp "$CURDIR/local.wg-watchdog.plist" /Library/LaunchDaemons/local.wg-watchdog.plist
chmod 644 /Library/LaunchDaemons/local.wg-watchdog.plist

touch /var/log/wg-watchdog.log /var/log/wg-hooks.log
chmod 666 /var/log/wg-watchdog.log /var/log/wg-hooks.log

launchctl bootout system/local.wg-watchdog 2>/dev/null || true
launchctl bootstrap system /Library/LaunchDaemons/local.wg-watchdog.plist

echo "Done. Check: tail -f /var/log/wg-watchdog.log"

#!/bin/bash
#
# wg-quick hooks для policy-маршрутов (корпоративные ресурсы в обход туннеля).
# Вызывается из PostUp/PostDown конфигов в /opt/homebrew/etc/wireguard:
#   PreUp   = .../postscripts.sh preup %i
#   PostUp  = .../postscripts.sh postup %i
#   PostDown = .../postscripts.sh postdown %i
#
# Гарантии:
#   - идемпотентность: повторный preup не роняет wg-quick ошибкой "File exists";
#   - все ошибки route логируются, но не прерывают поднятие туннеля
#     (wg-quick откатывает up, если hook вернул ненулевой код);
#   - postdown удаляет ровно те маршруты, что добавил preup (state-файл),
#     а не то, что хардкодится заново.
#
# State: /var/run/wireguard/<iface>.routes   Log: /var/log/wg-hooks.log

PHASE=$1
IFACE=$2

VPN_JUGRU_IP="87.228.58.51"

STATE_FILE="/var/run/wireguard/${IFACE}.routes"
LOG_FILE="/var/log/wg-hooks.log"
# под root (штатный запуск из wg-quick) пишем в /var/log,
# при ручном запуске без sudo — в консоль, а не в молчаливый провал
if ! ( : >> "$LOG_FILE" ) 2>/dev/null; then
  LOG_FILE=/dev/stderr
fi

# Публичные корпоративные ресурсы, которые должны ходить мимо туннеля
# через обычный default gateway.
declare -a excludeSubnets=(
  "51.250.41.118/32"   # n8n
  "94.126.204.141/32"  # jira
  "77.223.102.227/32"  # gitlab
  "158.160.143.91/32"  # limuservey
  "94.79.29.241/32"    # 1Crarus_vpnjrg
  "94.79.29.242/32"    # 1Crarus_vpnjrg
  "94.79.29.243/32"    # 1Crarus_vpnjrg
  "51.250.83.173/32"   # bacula
)

log() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') [${IFACE:-?}/${PHASE:-?}] $*" >> "$LOG_FILE" 2>/dev/null || true
}

route_add() {
  local kind=$1 addr=$2 gw=$3
  # чистим возможный мусорный маршрут от прошлой сессии, потом добавляем
  route delete -"$kind" "$addr" >/dev/null 2>&1
  if route add -"$kind" "$addr" "$gw" >> "$LOG_FILE" 2>&1; then
    log "route add: -$kind $addr $gw"
    echo "$kind $addr" >> "$STATE_FILE" 2>/dev/null || true
  else
    log "WARN: route add failed: -$kind $addr $gw"
  fi
}

case "$PHASE" in
  preup)
    : 2>/dev/null > "$STATE_FILE" || true
    defaultGw=$(netstat -rn -f inet | awk '/^default/ {print $2; exit}')
    if [[ -z "$defaultGw" ]]; then
      log "WARN: no default gateway yet, skip policy routes"
      exit 0
    fi
    log "default gateway: $defaultGw"
    route_add host "$VPN_JUGRU_IP" "$defaultGw"
    for subnet in "${excludeSubnets[@]}"; do
      route_add net "$subnet" "$defaultGw"
    done
    ;;
  postup)
    log "tunnel is up"
    ;;
  postdown)
    if [[ -f "$STATE_FILE" ]]; then
      while read -r kind addr; do
        [[ -z "$kind" ]] && continue
        if route delete -"$kind" "$addr" >> "$LOG_FILE" 2>&1; then
          log "route delete: -$kind $addr"
        else
          log "WARN: route delete failed: -$kind $addr"
        fi
      done < "$STATE_FILE"
      rm -f "$STATE_FILE"
    else
      # state-файла нет (например, preup не успел или старая версия скрипта)
      log "WARN: no state file $STATE_FILE, fallback cleanup"
      route delete -host "$VPN_JUGRU_IP" >/dev/null 2>&1
      for subnet in "${excludeSubnets[@]}"; do
        route delete -net "$subnet" >/dev/null 2>&1
      done
    fi
    ;;
  *)
    echo "Usage: $0 <preup|postup|postdown> <interface>" >&2
    exit 1
    ;;
esac

exit 0

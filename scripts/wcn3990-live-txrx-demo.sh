#!/data/data/com.termux/files/usr/bin/bash
# Real WLAN TX/RX smoke test for Fogona. Uses ordinary IP traffic over wlan0;
# it does NOT synthesize 802.11 frames or claim monitor-mode injection.
set -u

IFACE="${IFACE:-wlan0}"
COUNT="${COUNT:-4}"
WAIT="${WAIT:-2}"

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
read_counter() {
    local name="$1" value
    value="$(cat "/sys/class/net/${IFACE}/statistics/${name}" 2>/dev/null)" || return 1
    case "$value" in ''|*[!0-9]*) return 1 ;; esac
    printf '%s' "$value"
}

command -v ip >/dev/null 2>&1 || fail "iproute2 'ip' command is required"
command -v ping >/dev/null 2>&1 || fail "ping is required"
[ -d "/sys/class/net/${IFACE}" ] || fail "interface ${IFACE} does not exist"
[ "$(cat "/sys/class/net/${IFACE}/operstate" 2>/dev/null)" = up ] || fail "${IFACE} is not UP; refusing to change interface state"

# Choose the IPv4 default gateway specifically routed over the selected WLAN.
ROUTE="$(ip -4 route show default dev "$IFACE" 2>/dev/null | head -n 1)"
# Android keeps per-network routes in a table named after the interface.
if [ -z "$ROUTE" ]; then
    ROUTE="$(ip -4 route show table "$IFACE" default 2>/dev/null | head -n 1)"
fi
[ -n "$ROUTE" ] || fail "no IPv4 default route exists on ${IFACE}"
TARGET="$(printf '%s\n' "$ROUTE" | awk '{for (i=1;i<=NF;i++) if ($i=="via") {print $(i+1); exit}}')"
[ -n "$TARGET" ] || fail "default route on ${IFACE} has no gateway; refusing to guess a target"

TX_BEFORE="$(read_counter tx_packets)" || fail "cannot read ${IFACE} TX packet counter"
RX_BEFORE="$(read_counter rx_packets)" || fail "cannot read ${IFACE} RX packet counter"

printf 'Interface: %s\nTarget:    %s (IPv4 default gateway via %s)\n' "$IFACE" "$TARGET" "$IFACE"
printf 'Before:    tx_packets=%s rx_packets=%s\n' "$TX_BEFORE" "$RX_BEFORE"
printf '\nSending %s real ICMP echo requests through the active WLAN interface...\n' "$COUNT"
PING_LOG="$(mktemp)" || fail "cannot create temporary log"
if ping -I "$IFACE" -c "$COUNT" -W "$WAIT" "$TARGET" >"$PING_LOG" 2>&1; then
    PING_RC=0
else
    PING_RC=$?
fi
cat "$PING_LOG"
rm -f "$PING_LOG"

TX_AFTER="$(read_counter tx_packets)" || fail "cannot read post-test TX counter"
RX_AFTER="$(read_counter rx_packets)" || fail "cannot read post-test RX counter"
TX_DELTA=$((TX_AFTER - TX_BEFORE))
RX_DELTA=$((RX_AFTER - RX_BEFORE))
printf '\nAfter:     tx_packets=%s (+%s) rx_packets=%s (+%s)\n' "$TX_AFTER" "$TX_DELTA" "$RX_AFTER" "$RX_DELTA"

if [ "$PING_RC" -ne 0 ]; then
    fail "ping failed (exit ${PING_RC}); no successful round trip was demonstrated"
fi
[ "$TX_DELTA" -gt 0 ] || fail "ping returned success but wlan0 TX counter did not increase"
[ "$RX_DELTA" -gt 0 ] || fail "ping returned success but wlan0 RX counter did not increase"

printf '\nPASS: real WLAN IP traffic completed and both hardware-interface packet counters increased.\n'
printf 'Scope: this proves ordinary station-mode TX/RX reachability only; it does not prove raw 802.11 injection or monitor-vdev TX.\n'

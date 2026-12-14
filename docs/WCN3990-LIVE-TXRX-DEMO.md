# Fogona WCN3990 live TX/RX smoke test

The former demonstration must not print simulated packet counts or treat a local `sendto()`/enqueue result as proof of radio transmission. This replacement uses the real `wlan0` network interface and an IPv4 gateway already selected by the device routing table.

## Run on the phone

```sh
su
/data/data/com.termux/files/home/NetHunter-Fogona-live-demo/scripts/wcn3990-live-txrx-demo.sh
```

The script is intentionally non-invasive: it does not switch modes, bring interfaces up/down, alter firmware, load modules, or transmit crafted 802.11 management/control/data frames. It requires `wlan0` to already be UP and have an IPv4 default route. It sends four ordinary ICMP echo requests to that route's gateway and compares the kernel interface `tx_packets` and `rx_packets` counters before and after. It fails closed if the route, tools, counters, ping response, or counter deltas are missing.

## What a PASS means

A successful round trip plus increasing WLAN TX/RX counters demonstrates real station-mode IP traffic over the active WLAN connection. It is stronger than a simulated demo or a software enqueue return value.

It does **not** demonstrate monitor-mode packet injection, arbitrary raw 802.11 TX, a specific firmware management-frame command, or reception of a particular injected frame by an independent sniffer. Those require the exact matching WLAN host-common/FW-API sources and a separate authorized receiver test.

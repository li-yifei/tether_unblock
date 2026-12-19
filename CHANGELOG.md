# Changelog

## v2.3
- Add self-contained offline WebUI (`webroot/index.html`) for KernelSU, APatch, MMRL, and Magisk (via KsuWebUIStandalone / WebUI X) with live status, Wi-Fi country code switcher, rule re-apply, and `service.log` viewer
- Add zero-reboot hot-update engine (`hotupdate.sh`) pulling latest scripts and WebUI from `li-yifei/tether_unblock` (`master`) with staged syntax/integrity validation and automatic live reload
- Unlock 5 GHz and 6 GHz Wi-Fi hotspot band options on restricted regions (e.g., Japan) via `cmd wifi force-country-code enabled US` (configurable via WebUI or optional `wifi_country` file, or `OFF` to disable)
- Restore automatic Wi-Fi country code on module uninstall (`cmd wifi force-country-code disabled`)
- Display active Wi-Fi country code and hot-update command hint in `action.sh`

## v2.2
- Add Android 17+ (API 37+) and modern Pixel (including Pixel 9/10/11 Pro) compatibility
- Fix `tether_dun_required` and `tether_entitlement_check_state` to use `settings put global` instead of `resetprop`
- Disable tethering hardware acceleration (`tether_offload_disabled=1`) and Tethering APEX eBPF offload (`override_tether_enable_bpf_offload=false`) so forwarded packets pass through netfilter
- Expand tethering interface list (`ncm+`, `usb+`, `wlan2`, `ap_br+`, `swlan+`, `softap+`, `eth+`) and exclude primary STA interface `wlan0`
- Normalize inbound tethered TTL/HL to 65 in PREROUTING (so Windows TTL=128 and Unix TTL=64 clients both exit cellular uplink at 64) with idempotent `-C` rule checks
- Add `nftables` (`nft`) fallback when `iptables`/`ip6tables` `xt_HL` targets are unavailable, plus `/proc` sysctl fallback and diagnostic logging (`service.log`)
- Add `action.sh` for one-tap status inspection and rule re-application in Magisk v28+/v31+, KernelSU, and APatch
- Update `uninstall.sh` to clean up `Settings.Global`, `device_config`, `nftables`, and legacy properties

## v2.1
- Add CHANGELOG.md for Magisk Manager update notes
- Add pre-commit hook for ShellCheck and version consistency checks
- Add dedicated ShellCheck CI workflow
- Overhaul release workflow with full validation, zip verification, and changelog-based release notes
- Fix zip packaging to exclude README.md, CHECKLIST.md, and hooks/
- Fix Makisk busybox path in Makefile install target
- Add Makefile setup target for pre-commit hook installation

## v2.0
- Add IPv6 hop limit manipulation (ip6tables)
- Exclude ICMPv6 from HL rules to preserve neighbor discovery
- Add fallback TTL/HL defaults via /proc when iptables targets are unavailable
- Add Magisk Manager auto-update support (updateJson)
- Add iptables/ip6tables availability checks
- Wait for boot completion before applying iptables rules
- Add USB (rndis0), Wi-Fi (wlan0/wlan1/ap0), and Bluetooth (bt-pan) tethering support

## v1.0
- Initial release

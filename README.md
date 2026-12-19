# Tether Unblock

Some mobile network operators block or throttle tethering, and regional regulatory profiles can restrict 5 GHz / 6 GHz Wi-Fi hotspot bands. This Magisk / KernelSU / APatch module bypasses carrier tethering restrictions, unlocks 5 GHz and 6 GHz Wi-Fi hotspot bands, disables hardware/eBPF tethering offload, normalizes TTL/HL values on tethering interfaces, and includes a built-in **WebUI** with **zero-reboot hot updates**.

Forked from archived `evdenis/tether_unblock` and updated for **Android 17+ (API 37+)** and modern **Google Pixel** devices (including **Pixel 11 Pro**).

## How to install

1. Download the module zip (from [releases](https://github.com/li-yifei/tether_unblock/releases) or build via `make zip`)
2. Magisk / KernelSU / APatch -> Modules -> Install from storage -> Reboot
3. Open the **WebUI** (natively in KernelSU / APatch / MMRL, or via KsuWebUIStandalone / WebUI X on Magisk) or tap **Action** to verify status and inspect `service.log`

## WebUI & Hot Update

- **WebUI (`webroot/index.html`)**: Self-contained offline UI to inspect live tethering/offload properties, switch Wi-Fi regulatory country code (`US` / `GB` / `AU` / `TW` / `JP` / `OFF`) with optional Wi-Fi restart, re-apply rules, view `service.log`, and trigger hot updates.
- **Zero-reboot Hot Update (`hotupdate.sh`)**: Fetches the latest scripts and WebUI directly from `li-yifei/tether_unblock` (`master`), validates `module.prop`, `webroot/index.html`, and `sh -n` syntax in a staging directory before swapping files in, and immediately re-runs `service.sh` without rebooting. You can trigger it from the WebUI or via `su -c "sh /data/adb/modules/tether_unblock/hotupdate.sh apply"`.

## 5 GHz / 6 GHz Hotspot Country Code

By default, the module runs `cmd wifi force-country-code enabled US` at boot to unlock 5 GHz and 6 GHz SoftAP band options (useful in regions like Japan where 5 GHz / 6 GHz hotspot bands may be restricted).
- Note: Pixel SoftAP hardware cannot simultaneously broadcast 5 GHz and 6 GHz in a single hotspot; choose either **2.4 & 5 GHz** or **6 GHz** under **Hotspot & tethering -> Wi-Fi hotspot -> Speed & compatibility** (toggle hotspot once if options do not refresh immediately).
- Change or disable the country code anytime via the **WebUI** or by editing `/data/adb/modules/tether_unblock/wifi_country`.

## Compatibility

- Android 10 through **Android 17+ (API 37+)**
- **Google Pixel** (including Pixel 9 / 10 / 11 Pro with `wlan2`, `ap_br+`, `ncm+` interfaces)
- Magisk v20.4+ (including Magisk v31+ for Android 17), KernelSU, APatch

## Note on Stock Pixel GKI Kernels

Provisioning, DUN APN, 5/6 GHz hotspot unlock, WebUI, hot updates, and hardware/eBPF offload bypasses work on stock Pixel kernels. However, stock Google GKI kernels frequently omit `CONFIG_NETFILTER_XT_TARGET_HL` (`xt_HL`) and nftables TTL/HL mangling. Check the WebUI or tap **Action** to see whether `iptables`/`nftables` TTL/HL rules succeeded; if your carrier strictly enforces TTL inspection on a stock GKI kernel, pair this module with a custom kernel that enables `CONFIG_NETFILTER_XT_TARGET_HL` (or a kernel-level TTL patcher).

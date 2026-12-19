# Tether Unblock

Some mobile network operators block or throttle tethering. This Magisk / KernelSU / APatch module bypasses these restrictions by disabling carrier tethering provisioning/DUN checks, turning off hardware/eBPF tethering offload, and normalizing TTL/HL values on tethering interfaces.

Forked from archived `evdenis/tether_unblock` and updated for **Android 17+ (API 37+)** and modern **Google Pixel** devices (including **Pixel 11 Pro**).

## How to install

Stable release:
1. Download the latest zip from the [releases page](https://github.com/li-yifei/tether_unblock/releases)
2. Magisk / KernelSU / APatch -> Modules -> Install from storage -> Reboot
3. Tap **Action** on the module card to verify status and inspect `service.log`

Master branch:
1. `git clone https://github.com/li-yifei/tether_unblock`
2. `cd tether_unblock`
3. `make install`

## Compatibility

- Android 10 through **Android 17+ (API 37+)**
- **Google Pixel** (including Pixel 9 / 10 / 11 Pro with `wlan2`, `ap_br+`, `ncm+` interfaces)
- Magisk v20.4+ (including Magisk v31+ for Android 17), KernelSU, APatch

## Note on Stock Pixel GKI Kernels

Provisioning, DUN APN, and hardware/eBPF offload bypasses work on stock Pixel kernels. However, stock Google GKI kernels frequently omit `CONFIG_NETFILTER_XT_TARGET_HL` (`xt_HL`) and nftables TTL/HL mangling. Tap **Action** in your root manager (or check `/data/adb/modules/tether_unblock/service.log`) to see whether `iptables`/`nftables` TTL/HL rules succeeded; if your carrier strictly enforces TTL inspection on a stock GKI kernel, pair this module with a custom kernel that enables `CONFIG_NETFILTER_XT_TARGET_HL` (or a kernel-level TTL patcher).

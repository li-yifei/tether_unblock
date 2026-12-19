#!/system/bin/sh

PATH="/data/adb/magisk:/data/adb/ksu/bin:/data/adb/ap/bin:${PATH}"
export PATH

if command -v resetprop >/dev/null 2>&1; then
	resetprop --delete net.tethering.noprovisioning 2>/dev/null || true
	# Clean up legacy properties from v2.1 if present.
	resetprop --delete tether_dun_required 2>/dev/null || true
	resetprop --delete tether_entitlement_check_state 2>/dev/null || true
fi

if command -v settings >/dev/null 2>&1; then
	settings delete global tether_dun_required 2>/dev/null || true
	settings delete global tether_entitlement_check_state 2>/dev/null || true
	settings delete global tether_offload_disabled 2>/dev/null || true
fi

if command -v device_config >/dev/null 2>&1; then
	device_config delete tethering override_tether_enable_bpf_offload 2>/dev/null || true
fi

if command -v cmd >/dev/null 2>&1; then
	cmd wifi force-country-code disabled >/dev/null 2>&1 || true
fi

if command -v nft >/dev/null 2>&1; then
	nft delete table inet tether_unblock 2>/dev/null || true
fi

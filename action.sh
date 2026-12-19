#!/system/bin/sh

MODDIR="${0%/*}"
LOGFILE="${MODDIR}/service.log"
PATH="/data/adb/magisk:/data/adb/ksu/bin:/data/adb/ap/bin:${PATH}"
export PATH

echo "=== Tether Unblock Status ==="
echo "Device : $(getprop ro.product.model) (Android $(getprop ro.build.version.release), API $(getprop ro.build.version.sdk))"
echo "Kernel : $(uname -r)"
echo ""
echo "Re-applying rules..."
sh "${MODDIR}/service.sh"
echo ""
echo "Properties & Settings:"
echo "  net.tethering.noprovisioning        = $(getprop net.tethering.noprovisioning)"
if command -v settings >/dev/null 2>&1; then
	echo "  global.tether_dun_required          = $(settings get global tether_dun_required 2>/dev/null)"
	echo "  global.tether_entitlement_check     = $(settings get global tether_entitlement_check_state 2>/dev/null)"
	echo "  global.tether_offload_disabled      = $(settings get global tether_offload_disabled 2>/dev/null)"
fi
if command -v device_config >/dev/null 2>&1; then
	echo "  tethering.bpf_offload_override      = $(device_config get tethering override_tether_enable_bpf_offload 2>/dev/null)"
fi
if command -v cmd >/dev/null 2>&1; then
	echo "  wifi.country_code                   = $(cmd wifi get-country-code 2>/dev/null)"
fi
echo ""
echo "Tip: Open WebUI in KernelSU/APatch/KsuWebUI or run:"
echo "  sh ${MODDIR}/hotupdate.sh apply"
echo ""
if [ -f "$LOGFILE" ]; then
	echo "Service Log:"
	cat "$LOGFILE"
fi

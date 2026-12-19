#!/system/bin/sh

MODDIR="${0%/*}"
LOGFILE="${MODDIR}/service.log"
COUNTRY_FILE="${MODDIR}/wifi_country"
PATH="/data/adb/magisk:/data/adb/ksu/bin:/data/adb/ap/bin:${PATH}"
export PATH

log_msg() {
	TS="$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo 'boot')"
	printf '[%s] %s\n' "$TS" "$1" >> "$LOGFILE" 2>/dev/null
	if command -v log >/dev/null 2>&1; then
		log -t tether_unblock "$1" 2>/dev/null
	fi
}

: > "$LOGFILE" 2>/dev/null
log_msg "Starting tether_unblock (Android $(getprop ro.build.version.release) / API $(getprop ro.build.version.sdk), $(getprop ro.product.model), kernel $(uname -r))"

# Disable tethering provisioning check via system property.
if command -v resetprop >/dev/null 2>&1; then
	resetprop net.tethering.noprovisioning true
	log_msg "Set net.tethering.noprovisioning=true"
else
	log_msg "WARNING: resetprop not found; skipping net.tethering.noprovisioning"
fi

# Wait for boot to complete before applying settings, Wi-Fi country code, and netfilter rules.
until [ "$(getprop sys.boot_completed)" = "1" ]; do
	sleep 1
done

# Wait for Settings provider to become ready (important on Android 16/17+).
WAIT=0
while [ "$WAIT" -lt 30 ]; do
	if command -v settings >/dev/null 2>&1 && settings get global device_provisioned >/dev/null 2>&1; then
		break
	fi
	WAIT=$((WAIT + 1))
	sleep 1
done

# Disable carrier DUN APN enforcement, entitlement checks, and hardware offload.
if command -v settings >/dev/null 2>&1; then
	settings put global tether_dun_required 0 2>/dev/null
	settings put global tether_entitlement_check_state 0 2>/dev/null
	settings put global tether_offload_disabled 1 2>/dev/null
	log_msg "Applied Settings.Global: tether_dun_required=0, tether_entitlement_check_state=0, tether_offload_disabled=1"
else
	log_msg "WARNING: settings command not found"
fi

# Disable Tethering APEX eBPF software offload so forwarded packets pass through netfilter.
if command -v device_config >/dev/null 2>&1; then
	device_config put tethering override_tether_enable_bpf_offload false 2>/dev/null
	log_msg "Applied device_config: tethering/override_tether_enable_bpf_offload=false"
fi

# Unlock 5 GHz / 6 GHz Wi-Fi hotspot bands by forcing Wi-Fi regulatory country code.
# Defaults to US (supports 5 GHz + 6 GHz SoftAP on Pixel); override by placing a 2-letter
# ISO code (e.g., GB, AU) or OFF in ${MODDIR}/wifi_country.
WIFI_CC="US"
if [ -r "$COUNTRY_FILE" ]; then
	READ_CC="$(tr -d ' \t\r\n' < "$COUNTRY_FILE" | tr '[:lower:]' '[:upper:]')"
	if [ -n "$READ_CC" ]; then
		WIFI_CC="$READ_CC"
	fi
fi

if command -v cmd >/dev/null 2>&1; then
	WIFI_WAIT=0
	while [ "$WIFI_WAIT" -lt 30 ]; do
		if cmd wifi get-country-code >/dev/null 2>&1; then
			break
		fi
		WIFI_WAIT=$((WIFI_WAIT + 1))
		sleep 1
	done

	if [ "$WIFI_CC" = "OFF" ] || [ "$WIFI_CC" = "DISABLED" ]; then
		cmd wifi force-country-code disabled >/dev/null 2>&1 || true
		log_msg "Wi-Fi country code override disabled by config"
	elif cmd wifi force-country-code enabled "$WIFI_CC" >/dev/null 2>&1; then
		log_msg "Unlocked 5/6 GHz hotspot bands via cmd wifi force-country-code enabled ${WIFI_CC}"
	else
		log_msg "WARNING: cmd wifi force-country-code enabled ${WIFI_CC} failed"
	fi
fi

add_ipt_rule() {
	tool="$1"
	action="$2"
	shift 2
	if "$tool" -t mangle -C "$@" 2>/dev/null; then
		return 0
	fi
	"$tool" -t mangle "$action" "$@" 2>/dev/null
}

IPV4_OK=false
IPV6_OK=false

# Modern Android / Pixel (including Pixel 9/10/11 Pro on Android 17+) tethering interfaces:
# - USB: rndis+ (legacy RNDIS), ncm+ (modern CDC-NCM), usb+
# - Wi-Fi hotspot: wlan1, wlan2 (Pixel concurrent AP), ap0, ap_br+ (bridged dual-band AP), swlan+, softap+
# - Bluetooth / Ethernet: bt-pan, eth+
# Note: wlan0 is intentionally excluded as it is the primary Wi-Fi client (STA) interface on modern Android.

# Tier 1: iptables / ip6tables (xt_HL TTL/HL targets).
# Set TTL/HL to 65 in PREROUTING so that after kernel routing decrements by 1,
# all tethered clients (Windows TTL=128, macOS/Linux/iOS/Android TTL=64) exit at 64.
if command -v iptables >/dev/null 2>&1; then
	IPV4_ALL_OK=true
	for IFACE in rndis+ ncm+ usb+ wlan1 wlan2 ap0 ap_br+ swlan+ softap+ bt-pan eth+; do
		if ! add_ipt_rule iptables -A PREROUTING -i "$IFACE" -j TTL --ttl-set 65; then
			IPV4_ALL_OK=false
			break
		fi
		add_ipt_rule iptables -I POSTROUTING -o "$IFACE" -j TTL --ttl-inc 1 || true
	done
	if [ "$IPV4_ALL_OK" = "true" ]; then
		IPV4_OK=true
		log_msg "Applied IPv4 TTL rules via iptables"
	else
		log_msg "iptables TTL target unavailable (kernel likely lacks CONFIG_NETFILTER_XT_TARGET_HL)"
	fi
fi

if command -v ip6tables >/dev/null 2>&1; then
	IPV6_ALL_OK=true
	for IFACE in rndis+ ncm+ usb+ wlan1 wlan2 ap0 ap_br+ swlan+ softap+ bt-pan eth+; do
		if ! add_ipt_rule ip6tables -A PREROUTING ! -p icmpv6 -i "$IFACE" -j HL --hl-set 65; then
			IPV6_ALL_OK=false
			break
		fi
		add_ipt_rule ip6tables -I POSTROUTING ! -p icmpv6 -o "$IFACE" -j HL --hl-inc 1 || true
	done
	if [ "$IPV6_ALL_OK" = "true" ]; then
		IPV6_OK=true
		log_msg "Applied IPv6 HL rules via ip6tables"
	else
		log_msg "ip6tables HL target unavailable (kernel likely lacks CONFIG_NETFILTER_XT_TARGET_HL)"
	fi
fi

# Tier 2: nftables fallback if iptables/ip6tables TTL/HL targets are unavailable.
if { [ "$IPV4_OK" != "true" ] || [ "$IPV6_OK" != "true" ]; } && command -v nft >/dev/null 2>&1; then
	nft delete table inet tether_unblock 2>/dev/null || true
	if nft -f - 2>/dev/null <<'EOF'
table inet tether_unblock {
	chain prerouting {
		type filter hook prerouting priority mangle; policy accept;
		iifname { "rndis*", "ncm*", "usb*", "wlan1", "wlan2", "ap0", "ap_br*", "swlan*", "softap*", "bt-pan", "eth*" } ip ttl set 65
		iifname { "rndis*", "ncm*", "usb*", "wlan1", "wlan2", "ap0", "ap_br*", "swlan*", "softap*", "bt-pan", "eth*" } meta l4proto != ipv6-icmp ip6 hoplimit set 65
	}
}
EOF
	then
		IPV4_OK=true
		IPV6_OK=true
		log_msg "Applied IPv4 TTL and IPv6 HL rules via nftables"
	else
		nft delete table inet tether_unblock 2>/dev/null || true
		log_msg "nftables TTL/HL mangling unavailable on this kernel"
	fi
fi

# Tier 3: /proc sysctl fallback when kernel lacks both xt_HL and nft TTL/HL mangling.
if [ "$IPV4_OK" != "true" ]; then
	if [ -w /proc/sys/net/ipv4/ip_default_ttl ]; then
		echo 64 > /proc/sys/net/ipv4/ip_default_ttl
	fi
	log_msg "Fallback: set /proc/sys/net/ipv4/ip_default_ttl=64 (provisioning/DUN/offload bypass still active)"
fi

if [ "$IPV6_OK" != "true" ]; then
	if [ -w /proc/sys/net/ipv6/conf/all/hop_limit ]; then
		echo 64 > /proc/sys/net/ipv6/conf/all/hop_limit
	fi
	if [ -w /proc/sys/net/ipv6/conf/default/hop_limit ]; then
		echo 64 > /proc/sys/net/ipv6/conf/default/hop_limit
	fi
	log_msg "Fallback: set IPv6 default hop_limit=64 (provisioning/DUN/offload bypass still active)"
fi

log_msg "tether_unblock finished (IPv4_OK=${IPV4_OK}, IPv6_OK=${IPV6_OK})"

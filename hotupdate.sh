#!/system/bin/sh

MODDIR="${0%/*}"
LOGFILE="${MODDIR}/service.log"
REPO="li-yifei/tether_unblock"
RAW_BASE="https://raw.githubusercontent.com/${REPO}/master"
PATH="/data/adb/magisk:/data/adb/ksu/bin:/data/adb/ap/bin:${PATH}"
export PATH

log_msg() {
	TS="$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo 'hotupdate')"
	printf '[%s] [hotupdate] %s\n' "$TS" "$1" >> "$LOGFILE" 2>/dev/null
	printf '%s\n' "$1"
}

fetch_to_file() {
	url="$1"
	dest="$2"
	if command -v curl >/dev/null 2>&1; then
		curl -fsSL --connect-timeout 10 --max-time 30 "$url" -o "$dest" 2>/dev/null
		return $?
	fi
	if command -v wget >/dev/null 2>&1; then
		wget -q -T 20 -O "$dest" "$url" 2>/dev/null
		return $?
	fi
	for BB in /data/adb/magisk/busybox /data/adb/ksu/bin/busybox /data/adb/ap/bin/busybox; do
		if [ -x "$BB" ]; then
			"$BB" wget -q -T 20 -O "$dest" "$url" 2>/dev/null
			return $?
		fi
	done
	return 127
}

get_prop_val() {
	file="$1"
	key="$2"
	grep "^${key}=" "$file" 2>/dev/null | head -n 1 | cut -d'=' -f2-
}

CMD="${1:-check}"
LOCAL_VER="$(get_prop_val "${MODDIR}/module.prop" version)"
LOCAL_VC="$(get_prop_val "${MODDIR}/module.prop" versionCode)"

TMPDIR="${MODDIR}/.update_tmp"
rm -rf "$TMPDIR"
mkdir -p "${TMPDIR}/webroot"

cleanup() {
	rm -rf "$TMPDIR"
}

if [ "$CMD" = "check" ]; then
	if ! fetch_to_file "${RAW_BASE}/module.prop" "${TMPDIR}/module.prop"; then
		cleanup
		log_msg "ERROR: Failed to fetch remote module.prop (check network/curl/wget)"
		exit 1
	fi
	REMOTE_VER="$(get_prop_val "${TMPDIR}/module.prop" version)"
	REMOTE_VC="$(get_prop_val "${TMPDIR}/module.prop" versionCode)"
	cleanup
	printf 'LOCAL_VERSION=%s\nLOCAL_VERSION_CODE=%s\nREMOTE_VERSION=%s\nREMOTE_VERSION_CODE=%s\n' \
		"$LOCAL_VER" "$LOCAL_VC" "$REMOTE_VER" "$REMOTE_VC"
	exit 0
fi

if [ "$CMD" = "apply" ]; then
	log_msg "Fetching latest files from ${REPO} (master)..."
	for REL in module.prop service.sh uninstall.sh action.sh hotupdate.sh webroot/index.html; do
		if ! fetch_to_file "${RAW_BASE}/${REL}" "${TMPDIR}/${REL}"; then
			cleanup
			log_msg "ERROR: Failed to download ${REL}; aborting hot update"
			exit 1
		fi
		if [ ! -s "${TMPDIR}/${REL}" ]; then
			cleanup
			log_msg "ERROR: Downloaded ${REL} is empty; aborting hot update"
			exit 1
		fi
	done

	# Validate integrity before swapping in.
	if [ "$(get_prop_val "${TMPDIR}/module.prop" id)" != "tether_unblock" ]; then
		cleanup
		log_msg "ERROR: Invalid module.prop id; aborting hot update"
		exit 1
	fi

	for SHF in service.sh uninstall.sh action.sh hotupdate.sh; do
		if ! sh -n "${TMPDIR}/${SHF}" 2>/dev/null; then
			cleanup
			log_msg "ERROR: Syntax check failed for ${SHF}; aborting hot update"
			exit 1
		fi
	done

	if ! grep -q "</html>" "${TMPDIR}/webroot/index.html" 2>/dev/null; then
		cleanup
		log_msg "ERROR: Incomplete webroot/index.html; aborting hot update"
		exit 1
	fi

	mkdir -p "${MODDIR}/webroot"
	for REL in module.prop service.sh uninstall.sh action.sh hotupdate.sh webroot/index.html; do
		cp -f "${TMPDIR}/${REL}" "${MODDIR}/${REL}"
	done
	chmod 755 "${MODDIR}/service.sh" "${MODDIR}/uninstall.sh" "${MODDIR}/action.sh" "${MODDIR}/hotupdate.sh"
	chmod 644 "${MODDIR}/module.prop" "${MODDIR}/webroot/index.html"

	NEW_VER="$(get_prop_val "${MODDIR}/module.prop" version)"
	NEW_VC="$(get_prop_val "${MODDIR}/module.prop" versionCode)"
	cleanup

	log_msg "Hot updated to ${NEW_VER} (${NEW_VC}); reloading service.sh..."
	sh "${MODDIR}/service.sh"
	log_msg "Hot reload complete (no reboot required)"
	exit 0
fi

cleanup
printf 'Usage: %s [check|apply]\n' "$0"
exit 2

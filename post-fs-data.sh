#!/system/bin/sh
# Runs after /data is mounted, before property_service finishes settling.
# Two writes per property:
#   -n  direct mmap, takes effect on the current boot
#   -p  also write /data/property/<name>, so property_service reloads it
#       as 1 on every subsequent boot even if this script is skipped

MODDIR="${0%/*}"
LOG=/data/local/tmp/volte_fix.log

RESETPROP=""
for p in /data/adb/ksu/bin/resetprop /data/adb/magisk/resetprop /system/bin/resetprop; do
    [ -x "$p" ] && RESETPROP="$p" && break
done

echo "$(date '+%F %T') boot, resetprop=$RESETPROP" > "$LOG"

if [ -z "$RESETPROP" ]; then
    echo "resetprop not found, abort" >> "$LOG"
    exit 1
fi

# AOSP gating in ImsManager.isVolteEnabledByPlatform():
#   returns mConfigVolteAvailable || persist.dbg.volte_avail_ovr
# The carrier config path cannot be reached on this device: MTK IMS resolves
# MmTelFeature with target subId=-1 on an Android 16 GSI over an Android 14
# vendor. This override is the supported way past that gate.
for prop in persist.dbg.volte_avail_ovr persist.dbg.vt_avail_ovr; do
    "$RESETPROP" -n "$prop" 1
    "$RESETPROP" -p "$prop" 1
    echo "$prop=$("$RESETPROP" "$prop" 2>/dev/null)" >> "$LOG"
done

exit 0

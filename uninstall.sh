#!/system/bin/sh
# Uninstall hook: restore both properties to their stock value (0).

RESETPROP=""
for p in /data/adb/ksu/bin/resetprop /data/adb/magisk/resetprop /system/bin/resetprop; do
    [ -x "$p" ] && RESETPROP="$p" && break
done

[ -z "$RESETPROP" ] && exit 0

for prop in persist.dbg.volte_avail_ovr persist.dbg.vt_avail_ovr; do
    "$RESETPROP" -n "$prop" 0
    "$RESETPROP" -p "$prop" 0
done

rm -f /data/local/tmp/volte_fix.log
exit 0

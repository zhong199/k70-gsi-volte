#MAGISK

SKIPUNZIP=0

ui_print "- K70至尊版GSI通话修复"
ui_print "- 设备: Redmi K70 至尊版 (rothko)"
ui_print ""

# Locate resetprop across KernelSU / Magisk / APatch layouts
RESETPROP=""
for p in /data/adb/ksu/bin/resetprop /data/adb/magisk/resetprop /system/bin/resetprop; do
    if [ -x "$p" ]; then
        RESETPROP="$p"
        break
    fi
done

if [ -z "$RESETPROP" ]; then
    ui_print "! 未找到 resetprop，模块仍会安装，但开机时可能不生效"
else
    ui_print "- resetprop: $RESETPROP"
fi

ui_print ""
ui_print "- 安装完成，重启后生效"
ui_print "- 卸载模块会自动还原属性"

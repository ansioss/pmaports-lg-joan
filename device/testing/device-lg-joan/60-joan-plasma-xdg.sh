# SPDX-FileCopyrightText: 2026 AnsiOSS <ansioss@posteo.de>
# SPDX-License-Identifier: MIT
export XDG_CONFIG_DIRS="/etc/xdg/lg-joan:${XDG_CONFIG_DIRS:-/etc/xdg}"
export XDG_DATA_DIRS="/usr/share/joan-plasma:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
export QML_DISK_CACHE=aot,qmlc
export MESA_SHADER_CACHE_MAX_SIZE=512M
export POWERDEVIL_NO_DDCUTIL=1

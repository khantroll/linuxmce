#!/bin/bash

if [[ -z "$DISPLAY" ]]; then
	echo "ERROR: DISPLAY variable is empty. Are you running me from xinit?"
	exit 1
fi

if [[ "${#@}" -eq 0 ]]; then
	echo "ERROR: No parameters given. The WM and its parameters are needed"
	exit 1
fi

Xdisplay="${DISPLAY#:}"
echo $$ >/var/run/plutoX"$Xdisplay".pid

# Ubuntu 24.04 xfwm4 exits if xfconf cannot reach the user session bus.
# xinit does not set DBUS_SESSION_BUS_ADDRESS, and the root user bus is removed
# when user@0 stops. Start that user manager and point xfwm4 at its bus.
if [[ -z "${XDG_RUNTIME_DIR:-}" ]]; then
	export XDG_RUNTIME_DIR="/run/user/$(id -u)"
fi
if [[ ! -S "$XDG_RUNTIME_DIR/bus" ]]; then
	systemctl start "user@$(id -u).service" >/dev/null 2>&1 || true
fi
if [[ -z "${DBUS_SESSION_BUS_ADDRESS:-}" && -S "$XDG_RUNTIME_DIR/bus" ]]; then
	export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/bus"
fi

# Num Lock on at X start so keypad digits work (numlockx package; skipped if absent)
command -v numlockx >/dev/null 2>&1 && numlockx on

if [[ -f /etc/pluto/X-PostStart.sh ]]; then
	/etc/pluto/X-PostStart.sh
fi

exec "$@"

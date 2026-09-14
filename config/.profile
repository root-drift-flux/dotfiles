XDG_RUNTIME_DIR=/tmp/$(id -u)-runtime-dir
export XDG_RUNTIME_DIR
mkdir -p "$XDG_RUNTIME_DIR"
chmod 0700 "$XDG_RUNTIME_DIR"
export XDG_CURRENT_DESKTOP=Hyprland
export MOZ_ENABLE_WAYLAND=1

if [ "$(tty)" = "/dev/tty1" ]; then
    export GTK_THEME=Arc-Dark
    export XCURSOR_THEME=Adwaita
    export XCURSOR_SIZE=24
    if [ "$(tty)" = "/dev/tty1" ]; then
    eval "$(dbus-launch --sh-syntax --exit-with-session)"
    exec start-hyprland
	fi	
fi

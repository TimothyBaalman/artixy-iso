# Desktop: Hyprland (Wayland) or i3 on XLibre (X11), plus optional floating
# window managers that can be started instead from the console. Or none of
# those: "homeserver" installs a machine with no desktop that runs Home
# Assistant and the rest of the home-server folder in Docker.

is_server() { [[ ${CFG[desktop]} == homeserver ]]; }

ask_desktop() {
    local choice
    if ! is_set desktop; then
        if ((AUTO)); then
            CFG[desktop]=hyprland
        else
            header "Desktop"
            choice=$(gum choose "Hyprland (Wayland)" "i3 on XLibre (X11)" \
                "Home server (no desktop)") || exit 1
            case $choice in
                Hyprland*) CFG[desktop]=hyprland ;;
                i3*) CFG[desktop]=i3 ;;
                Home*) CFG[desktop]=homeserver ;;
            esac
        fi
    fi
    [[ ${CFG[desktop]} == @(hyprland|i3|homeserver) ]] || die "desktop must be hyprland, i3 or homeserver"

    if is_server; then
        # nothing graphical, and nothing from the AUR
        [[ -z ${CFG[extra_wms]:-} ]] || die "extra_wms needs a desktop"
        CFG[extra_wms]=
        default apps docker
        has apps docker || CFG[apps]+=,docker
        default aur no
        default ai none
    fi

    if [[ ! -v CFG[extra_wms] ]] && ((!AUTO)); then
        header "Extra window managers (optional, space to select)"
        CFG[extra_wms]=$(gum choose --no-limit openbox fluxbox xfwm4 | paste -sd,) || exit 1
    fi
    [[ -v CFG[extra_wms] ]] || CFG[extra_wms]=
    local wm
    for wm in ${CFG[extra_wms]//,/ }; do
        [[ -f $ARTIXY_SHARE/packages/wm/$wm.txt && $wm != hyprland && $wm != i3 ]] || die "unknown window manager '$wm'"
    done
}

# Every window manager to install, main desktop first.
all_wms() {
    is_server || echo "${CFG[desktop]}"
    tr ',' '\n' <<< "${CFG[extra_wms]:-}" | grep -v '^$' || true
}

uses_x11() { all_wms | grep -qv '^hyprland$'; }

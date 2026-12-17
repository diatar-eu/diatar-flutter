#!/bin/sh
set -eu

usage() {
    printf '%s\n' "Usage: $0 [--autostart | --no-autostart] [--reinstall] BUNDLE.flatpak"
}

autostart=
reinstall=
while [ "$#" -gt 0 ]; do
    case "$1" in
        --autostart|--no-autostart)
            if [ -n "$autostart" ]; then usage >&2; exit 2; fi
            autostart=$1
            ;;
        --reinstall) reinstall=$1 ;;
        --help|-h) usage; exit 0 ;;
        --) shift; break ;;
        -*) usage >&2; exit 2 ;;
        *) break ;;
    esac
    shift
done
if [ "$#" -ne 1 ]; then usage >&2; exit 2; fi
bundle=$1
case "${bundle##*/}" in
    Diatar-x86_64.flatpak|Diatar-aarch64.flatpak)
        app_id=eu.diatar.diatar
        app_name=Diatár
        ;;
    DiaVetito-x86_64.flatpak|DiaVetito-aarch64.flatpak)
        app_id=eu.diatar.vetito
        app_name=DiaVetítő
        ;;
    *) printf '%s\n' 'Use a Diatár or DiaVetítő bundle with its original filename.' >&2; exit 2 ;;
esac
if [ ! -f "$bundle" ]; then
    printf 'Bundle not found: %s\n' "$bundle" >&2
    exit 2
fi

flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --user --bundle ${reinstall:+"$reinstall"} -- "$bundle"

if [ -z "$autostart" ]; then exit 0; fi
case "${XDG_CONFIG_HOME:-}" in
    /*) config_dir=$XDG_CONFIG_HOME ;;
    *) config_dir=$HOME/.config ;;
esac
entry=$config_dir/autostart/$app_id.desktop
if [ "$autostart" = --no-autostart ]; then
    rm -f -- "$entry"
    exit 0
fi

flatpak info --user "$app_id" stable >/dev/null
mkdir -p -- "$config_dir/autostart"
temp=$(mktemp "$config_dir/autostart/.$app_id.XXXXXX")
trap 'rm -f -- "$temp"' EXIT
cat > "$temp" <<EOF
[Desktop Entry]
Type=Application
Name=$app_name
Exec=flatpak run --user --branch=stable $app_id
TryExec=flatpak
Terminal=false
EOF
mv -fT -- "$temp" "$entry"

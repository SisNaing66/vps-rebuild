#!/usr/bin/env bash
# SIS NAING - VPS Rebuild
# https://github.com/SisNaing66/vps-rebuild
# Install engine: https://github.com/bin456789/reinstall (credit to its author)

ENGINE_URL="https://raw.githubusercontent.com/bin456789/reinstall/main/reinstall.sh"
ENGINE="/root/reinstall.sh"

R='\033[1;38;5;196m'; G='\033[1;38;5;46m'; Y='\033[1;38;5;226m'; B='\033[1;38;5;33m'
M='\033[1;38;5;201m'; C='\033[1;38;5;51m'; W='\033[1;38;5;231m'; D='\033[38;5;250m'; N='\033[0m'

line()  { echo -e "${B}----------------------------------------${N}"; }
step()  { echo; line; echo -e " ${M}[$1]${N} ${W}$2${N}"; line; }
info()  { printf "  ${C}%-10s${N}: ${W}%s${N}\n" "$1" "$2"; }
ok()    { echo -e " ${G}[OK]${N} ${W}$*${N}"; }
warn()  { echo -e " ${Y}[!] $*${N}"; }
die()   { echo -e "\n ${R}[ERROR] $*${N}" >&2; exit 1; }
ask()   { echo -ne " ${Y}>>${N} ${W}$1${N} "; }

banner() {
    clear
    echo -e "${C}========================================${N}"
    echo -e "${M}       S I S     N A I N G${N}"
    echo -e "${W}          VPS REBUILD TOOL${N}"
    echo -e "${C}========================================${N}"
}

main() {
    [ "$(id -u)" -eq 0 ] || die "Please run as root (sudo -i)"

    virt=$(systemd-detect-virt 2>/dev/null)
    case "$virt" in
        openvz|lxc*|docker) die "$virt VPS is not supported" ;;
    esac

    banner
    info "Hostname" "$(hostname)"
    info "IP" "$(hostname -I 2>/dev/null | awk '{print $1}')"
    info "Current OS" "$(. /etc/os-release 2>/dev/null; echo "$PRETTY_NAME")"
    echo
    echo -e " ${R}WARNING: ALL DATA ON THE DISK WILL BE ERASED!${N}"
    echo

    ask "Rebuild this VPS? (y/n):"; read -r ans </dev/tty
    [[ "$ans" =~ ^([yY]|[yY][eE][sS])$ ]] || { warn "Cancelled. Nothing was changed."; exit 0; }

    step "1/3" "Select OS"
    echo -e "  ${G}1)${N} ${W}Ubuntu 22.04 LTS${N}"
    echo -e "  ${G}2)${N} ${W}Ubuntu 24.04 LTS${N}"
    echo
    while true; do
        ask "Choose (1/2):"; read -r os </dev/tty || exit 1
        case "$os" in
            1) VER="22.04"; break ;;
            2) VER="24.04"; break ;;
            *) warn "Please type 1 or 2" ;;
        esac
    done
    ok "Selected Ubuntu $VER"

    step "2/3" "New root password"
    echo -e " ${D}At least 8 characters. Typing is hidden.${N}"
    while true; do
        ask "New password    :"; IFS= read -rs pw1 </dev/tty || exit 1; echo
        [ "${#pw1}" -ge 8 ] || { warn "Too short"; continue; }
        ask "Confirm password:"; IFS= read -rs pw2 </dev/tty || exit 1; echo
        [ "$pw1" = "$pw2" ] && break
        warn "Passwords do not match"
    done
    ok "Password saved"

    step "3/3" "Confirm"
    info "OS" "Ubuntu $VER"
    info "User" "root"
    info "SSH Port" "22"
    echo
    ask "Press ENTER to start (Ctrl+C to cancel)"; read -r _ </dev/tty || exit 1

    echo
    echo -e " ${C}Downloading installer...${N}"
    if command -v curl >/dev/null; then
        curl -fsSL "$ENGINE_URL" -o "$ENGINE" || die "Download failed"
    else
        wget -qO "$ENGINE" "$ENGINE_URL" || die "Download failed"
    fi
    ok "Installer downloaded"
    echo

    bash "$ENGINE" ubuntu "$VER" --username root --password "$pw1" \
        || die "Setup failed. The VPS was NOT rebooted."

    echo
    echo -e "${G}========================================${N}"
    echo -e "${G}            READY TO REBUILD${N}"
    echo -e "${G}========================================${N}"
    info "Login" "root + new password"
    info "Port" "22"
    info "Wait" "5-15 minutes"
    echo
    for i in 5 4 3 2 1; do
        echo -ne "\r ${Y}Rebooting in $i...  ${N}"
        sleep 1
    done
    echo
    reboot
}

main "$@"

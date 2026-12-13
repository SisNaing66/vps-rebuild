#!/bin/bash
set -u
VERSION="2.0"
PW_SHA256="a73f71be4863ac36c38eaa4c169b27bbd06d337553ee18044163262c2f49957c"
C_BLUE='\033[1;34m'
C_TEAL='\033[1;36m'
C_GREEN='\033[1;32m'
C_RED='\033[1;31m'
C_ORANGE='\033[1;33m'
C_NC='\033[0m'
GH_RAW="https://raw.githubusercontent.com"
URL_3XUI_SANAEI="${GH_RAW}/mhsanaei/3x-ui/master/install.sh"
URL_XUI_ALIREZA="${GH_RAW}/nyeinkokoaung404/x-ui/master/install.sh"
URL_ZIVPN_INSTALL="${GH_RAW}/Ntungwa/ZiVPN/main/install.sh"
URL_ZIVPN_UNINSTALL="${GH_RAW}/Ntungwa/ZiVPN/main/uninstall.sh"
URL_DOTY_INSTALL="${GH_RAW}/dotywrt/doty/main/install.sh"
GH_RELEASE="https://github.com"
URL_CLOUDFLARED_BASE="${GH_RELEASE}/cloudflare/cloudflared/releases/latest/download"
press_enter() { echo; read -rp "  Press Enter to continue..." _; echo; }
need_root() {
    if [ "${EUID:-$(id -u)}" -ne 0 ]; then
        echo "  [!] Please run as root."
        press_enter
        return 1
    fi
    return 0
}
gather_info() {
    SYS_OS=$(grep -E '^PRETTY_NAME=' /etc/os-release 2>/dev/null | cut -d'"' -f2)
    [ -z "${SYS_OS:-}" ] && SYS_OS=$(uname -s 2>/dev/null || echo "unknown")
    SYS_UPTIME=$(uptime -p 2>/dev/null | sed 's/^up //')
    [ -z "${SYS_UPTIME:-}" ] && SYS_UPTIME="unknown"
    SYS_IPV4=$(curl -s -m 8 https://ipv4.icanhazip.com 2>/dev/null | tr -d ' \r\n')
    [ -z "${SYS_IPV4:-}" ] && SYS_IPV4="unknown"
    SYS_RAM=$(free -m 2>/dev/null | awk '/^Mem:/{printf "%dMi/%dMi (Avail: %.1fGi)", $3, $2, $7/1024}')
    [ -z "${SYS_RAM:-}" ] && SYS_RAM="unknown"
    SYS_CPU=$(nproc 2>/dev/null || echo "?")
    local geo
    geo=$(curl -s -m 8 "http://ip-api.com/json/${SYS_IPV4}?fields=status,isp,as,country,countryCode" 2>/dev/null)
    SYS_ISP=$(printf '%s' "$geo" | grep -o '"isp":"[^"]*"' | cut -d'"' -f4)
    SYS_ASN=$(printf '%s' "$geo" | grep -o '"as":"[^"]*"' | cut -d'"' -f4)
    SYS_COUNTRY=$(printf '%s' "$geo" | grep -o '"country":"[^"]*"' | cut -d'"' -f4)
    SYS_CC=$(printf '%s' "$geo" | grep -o '"countryCode":"[^"]*"' | cut -d'"' -f4)
    [ -z "${SYS_ISP:-}" ] && SYS_ISP="unknown"
    if [ -n "${SYS_ASN:-}" ]; then SYS_ISP_FULL="$SYS_ASN"; else SYS_ISP_FULL="${SYS_ISP:-unknown}"; fi
    [ -z "${SYS_COUNTRY:-}" ] && SYS_COUNTRY="unknown"
    [ -z "${SYS_CC:-}" ] && SYS_CC="--"
    SYS_LOC="${SYS_COUNTRY}, ${SYS_CC}"
}
draw_screen() {
cat <<EOF
==============================================
  SISNAING TOOLKIT v2.0
==============================================
  OS         : $SYS_OS
  UPTIME     : $SYS_UPTIME
  IPv4       : $SYS_IPV4
  SERVER RAM : $SYS_RAM
  CPU CORES  : ${SYS_CPU} Cores
  ISP        : $SYS_ISP_FULL
  LOCATION   : $SYS_LOC
----------------------------------------------
  [01] SSH Manager       [07] Dark SSH Manager
  [02] MHSanaei 3X-UI    [08] Alireza0 3X-UI
  [03] ZI-VPN Install    [09] ZI-VPN Uninstall
  [04] Argo Tunnel       [10] Doty Tunnel
  [05] Ubuntu Info       [11] Selector Tool
  [06] RDP Installer
----------------------------------------------
  [12] System Update     [16] Benchmark
  [13] Clean Cache       [17] Port Info
  [14] Disk Space        [18] Clean Logs
  [15] VPS Status        [19] X-UI Login Info
  [00] Exit              [88] Reboot
  [20] Install '69' Shortcut
==============================================
  VERSION       : 2.0
  SCRIPT BY     : SisNaing
  CONTACT OWNER : t.me/SisNaing6
==============================================
EOF
}
tool_status() {
    echo "  Uptime: $(uptime -p 2>/dev/null)"
    echo "  Load: $(cut -d' ' -f1-3 /proc/loadavg 2>/dev/null)"
    free -h 2>/dev/null | head -3
    press_enter
}
tool_disk() {
    df -h | head -10
    press_enter
}
tool_sysupdate() {
    need_root || return
    apt-get update && apt-get upgrade -y
    press_enter
}
tool_cleancache() {
    need_root || return
    apt-get autoremove -y && apt-get clean
    echo "  [+] Done."
    press_enter
}
tool_ports() {
    ss -tulnp 2>/dev/null | head -20
    press_enter
}
tool_cleanlogs() {
    need_root || return
    journalctl --vacuum-time=3d >/dev/null 2>&1
    echo "  [+] Done."
    press_enter
}
tool_benchmark() {
    echo "  --- Disk ---"
    dd if=/dev/zero of=/tmp/bm bs=64k count=1024 oflag=direct 2>&1 | tail -1
    rm -f /tmp/bm
    echo "  --- Network ---"
    ping -c 3 -q 1.1.1.1 2>/dev/null | grep rtt
    press_enter
}
xui_login_info() {
    if ! command -v x-ui >/dev/null 2>&1; then
        echo "  x-ui not installed."
        press_enter; return 1
    fi
    x-ui settings 2>/dev/null | head -20
    press_enter
}
do_reboot() {
    need_root || return
    read -rp "  Reboot? [y/N]: " c
    if [[ "${c:-}" =~ ^[Yy]$ ]]; then reboot; fi
}
ssh_ensure_pw_auth() {
    need_root || return 1
    local cfg="/etc/ssh/sshd_config"
    if [ -f "$cfg" ]; then
        if grep -qE '^[#]?PasswordAuthentication' "$cfg"; then
            sed -i 's/^[#]\?PasswordAuthentication.*/PasswordAuthentication yes/' "$cfg"
        else
            printf '\nPasswordAuthentication yes\n' >> "$cfg"
        fi
        systemctl restart ssh 2>/dev/null || systemctl restart sshd 2>/dev/null || service ssh restart 2>/dev/null
        printf '%b  [+] Password login enabled.%b\n' "$C_GREEN" "$C_NC"
    fi
}
ssh_create_user() {
    need_root || return 1
    local u="" p="" days="" exp=""
    read -rp "  Username: " u
    if [ -z "${u:-}" ]; then echo "  Cancelled."; return 1; fi
    if id "$u" &>/dev/null; then
        echo "  User '$u' exists - password/expiry will be updated."
    else
        useradd -m -s /bin/bash "$u" || { echo "  Failed to create user."; return 1; }
    fi
    read -rsp "  Password: " p; echo
    if [ -z "${p:-}" ]; then echo "  Cancelled."; return 1; fi
    read -rp "  Expiry in days (0 = never): " days
    days=${days:-0}
    echo "$u:$p" | chpasswd
    if [[ "$days" =~ ^[0-9]+$ ]] && [ "$days" -gt 0 ]; then
        exp=$(date -d "+$days days" +%Y-%m-%d)
        chage -E "$exp" "$u"
        printf '%b  [+] User %s ready - expires %s%b\n' "$C_GREEN" "$u" "$exp" "$C_NC"
    else
        chage -E -1 "$u" 2>/dev/null
        printf '%b  [+] User %s ready - no expiry%b\n' "$C_GREEN" "$u" "$C_NC"
    fi
}
ssh_delete_user() {
    need_root || return 1
    local u=""
    read -rp "  Username to delete: " u
    if [ -z "${u:-}" ]; then echo "  Cancelled."; return 1; fi
    if ! id "$u" &>/dev/null; then echo "  User '$u' not found."; return 1; fi
    userdel -r "$u" 2>/dev/null || userdel "$u"
    printf '%b  [+] User %s deleted.%b\n' "$C_GREEN" "$u" "$C_NC"
}
ssh_list_users() {
    echo "  --- SSH users ---"
    awk -F: '$3>=1000 && $3<60000 {print $1}' /etc/passwd 2>/dev/null | while read -r u; do
        local exp
        exp=$(chage -l "$u" 2>/dev/null | grep 'Account expires' | cut -d: -f2 | sed 's/^ *//')
        printf '  %-20s expires: %s\n' "$u" "${exp:-never}"
    done
}
ssh_manager_menu() {
    local c=""
    while true; do
        echo
        printf '%b  ◆ SISNAING SSH MANAGER ◆%b\n' "$C_TEAL" "$C_NC"
        echo "  [1] Create SSH user"
        echo "  [2] Delete SSH user"
        echo "  [3] List SSH users"
        echo "  [0] Back"
        read -rp "  Select: " c
        case "${c:-}" in
            1) ssh_create_user; press_enter ;;
            2) ssh_delete_user; press_enter ;;
            3) ssh_list_users; press_enter ;;
            0) return ;;
            *) echo "  Invalid selection." ;;
        esac
    done
}
dark_ssh_manager() {
    need_root || return 1
    local cfg="/etc/ssh/sshd_config" banner="/etc/ssh/banner-sisnaing"
    ssh_ensure_pw_auth || return 1
    if [ -f "$cfg" ]; then
        printf ' Authorized access only - managed by SisNaing (t.me/SisNaing6)\n' > "$banner"
        if grep -qE '^[#]?Banner' "$cfg"; then
            sed -i "s|^[#]\?Banner.*|Banner $banner|" "$cfg"
        else
            printf '\nBanner %s\n' "$banner" >> "$cfg"
        fi
        systemctl restart ssh 2>/dev/null || systemctl restart sshd 2>/dev/null || service ssh restart 2>/dev/null
        printf '%b  [+] Dark SSH mode: password auth ON, login banner set.%b\n' "$C_GREEN" "$C_NC"
    fi
    ssh_manager_menu
}
install_3xui_sanaei() { need_root || return; bash <(curl -Ls "$URL_3XUI_SANAEI"); press_enter; }
install_xui_alireza() { need_root || return; bash <(curl -Ls "$URL_XUI_ALIREZA"); press_enter; }
install_zivpn() { need_root || return; bash <(curl -fsSL "$URL_ZIVPN_INSTALL"); press_enter; }
uninstall_zivpn() { need_root || return; bash <(curl -fsSL "$URL_ZIVPN_UNINSTALL"); press_enter; }
install_doty() {
    need_root || return 1
    apt-get update && apt-get install -y git wget curl unzip
    wget -O /root/install.sh "$URL_DOTY_INSTALL"
    chmod +x /root/install.sh
    /root/install.sh
    press_enter
}
install_argo() {
    need_root || return 1
    local arch=$(dpkg --print-architecture 2>/dev/null || uname -m) deb token=""
    case "$arch" in amd64|x86_64) deb="cloudflared-linux-amd64.deb";; arm64|aarch64) deb="cloudflared-linux-arm64.deb";; *) echo "  Unsupported arch: $arch"; press_enter; return 1;; esac
    curl -fsSL -o "/tmp/$deb" "${URL_CLOUDFLARED_BASE}/${deb}" || { echo "  Download failed."; press_enter; return 1; }
    dpkg -i "/tmp/$deb" || apt-get install -f -y; rm -f "/tmp/$deb"
    echo "  Paste Cloudflare Tunnel TOKEN (empty = manual login):"
    read -rp "  Token: " token
    [ -z "${token:-}" ] && { echo "  Run: cloudflared tunnel login"; press_enter; return 0; }
    printf '[Unit]\nDescription=CF Tunnel\nAfter=network-online.target\n\n[Service]\nType=simple\nUser=root\nExecStart=/usr/bin/cloudflared tunnel --no-autoupdate run --token %s\nRestart=always\nRestartSec=5\n\n[Install]\nWantedBy=multi-user.target\n' "$token" > /etc/systemd/system/cloudflared-tunnel.service
    chmod 600 /etc/systemd/system/cloudflared-tunnel.service
    systemctl daemon-reload && systemctl enable --now cloudflared-tunnel.service
    sleep 3
    systemctl is-active --quiet cloudflared-tunnel.service && echo "  [+] Tunnel ACTIVE." || echo "  [!] Failed. Check: journalctl -u cloudflared-tunnel -e"
    press_enter
}

install_rdp() {
    need_root || return 1
    apt-get update
    DEBIAN_FRONTEND=noninteractive apt-get install -y xrdp xfce4
    systemctl enable --now xrdp
    printf '%b  [+] RDP ready - connect to %s:3389%b\n' "$C_GREEN" "$SYS_IPV4" "$C_NC"
    press_enter
}
downgrade_info() {
    echo
    printf '%b  UBUNTU DOWNGRADE%b\n' "$C_ORANGE" "$C_NC"
    echo "  Ubuntu cannot be safely downgraded in place."
    echo "  If you need Ubuntu 20.04, reinstall it from your"
    echo "  provider's control panel (choose the 20.04 image),"
    echo "  then run this toolkit again."
    press_enter
}
selector_tool() {
    need_root || return 1
    local candidates=(ssh x-ui zivpn zivpn-api cloudflared xrdp nginx)
    local avail=() s st i pick="" act="" svc=""
    for s in "${candidates[@]}"; do
        if systemctl list-unit-files "${s}.service" 2>/dev/null | grep -q "${s}.service"; then
            avail+=("$s")
        fi
    done
    if [ ${#avail[@]} -eq 0 ]; then
        echo "  No managed VPN services installed yet."
        press_enter; return 0
    fi
    echo "  --- Installed services ---"
    i=1
    for s in "${avail[@]}"; do
        st=$(systemctl is-active "${s}.service" 2>/dev/null || echo "unknown")
        printf '  [%02d] %-16s : %s\n' "$i" "$s" "$st"
        i=$((i + 1))
    done
    read -rp "  Select service number (0 = back): " pick
    pick=${pick:-0}
    if ! [[ "$pick" =~ ^[0-9]+$ ]] || [ "$pick" -eq 0 ]; then return 0; fi
    svc=${avail[$((pick - 1))]:-}
    if [ -z "$svc" ]; then echo "  Invalid selection."; press_enter; return 1; fi
    echo "  1) Start   2) Stop   3) Restart   4) Status"
    read -rp "  Action: " act
    case "${act:-}" in
        1) systemctl start   "${svc}.service" ;;
        2) systemctl stop    "${svc}.service" ;;
        3) systemctl restart "${svc}.service" ;;
        4) systemctl status  "${svc}.service" --no-pager 2>/dev/null | head -20 ;;
        *) echo "  Invalid action." ;;
    esac
    press_enter
}
install_69() {
    need_root || return 1
    printf '#!/bin/bash\ncurl -fsSL "https://raw.githubusercontent.com/SisNaing66/vps-rebuild/main/tools.sh" -o /tmp/t.sh && bash /tmp/t.sh\n' > /usr/local/bin/69
    chmod +x /usr/local/bin/69
    echo "  [+] Done! Type '69' + Enter to open the toolkit."
    press_enter
}

main() {
    local pw=""
    read -rsp "  Password: " pw; echo
    if [ "$(printf '%s' "${pw:-}" | sha256sum | cut -d' ' -f1)" != "$PW_SHA256" ]; then
        echo "  [!] Wrong password."
        exit 1
    fi
    gather_info
    local choice=""
    while true; do
        draw_screen
        read -rp ">> Select: " choice || break
        case "${choice:-}" in
            01|1)  ssh_manager_menu ;;
            02|2)  install_3xui_sanaei ;;
            03|3)  install_zivpn ;;
            04|4)  install_argo ;;
            05|5)  downgrade_info ;;
            06|6)  install_rdp ;;
            07|7)  dark_ssh_manager ;;
            08|8)  install_xui_alireza ;;
            09|9)  uninstall_zivpn ;;
            10)    install_doty ;;
            11)    selector_tool ;;
            12)    tool_sysupdate ;;
            13)    tool_cleancache ;;
            14)    tool_disk ;;
            15)    tool_status ;;
            16)    tool_benchmark ;;
            17)    tool_ports ;;
            18)    tool_cleanlogs ;;
            19)    xui_login_info ;;
            20)    install_69 ;;
            00|0)  echo "Bye!"; exit 0 ;;
            88)    do_reboot ;;
            *)     echo "Invalid: '${choice}'"; press_enter ;;
        esac
    done
}
main "$@"
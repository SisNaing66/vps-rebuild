#!/bin/bash
set -u
VERSION="2.0"
PW_SHA256="a73f71be4863ac36c38eaa4c169b27bbd06d337553ee18044163262c2f49957c"
C_BLUE='\033[1;38;5;33m'
C_TEAL='\033[1;38;5;51m'
C_GREEN='\033[1;38;5;46m'
C_RED='\033[1;38;5;196m'
C_ORANGE='\033[1;38;5;214m'
C_YELLOW='\033[1;38;5;226m'
C_PINK='\033[1;38;5;201m'
C_WHITE='\033[1;38;5;231m'
C_GRAY='\033[38;5;245m'
C_NC='\033[0m'
GH_RAW="https://raw.githubusercontent.com"
URL_3XUI_SANAEI="${GH_RAW}/mhsanaei/3x-ui/master/install.sh"
URL_XUI_ALIREZA="${GH_RAW}/nyeinkokoaung404/x-ui/master/install.sh"
URL_ZIVPN_INSTALL="${GH_RAW}/Ntungwa/ZiVPN/main/install.sh"
URL_ZIVPN_UNINSTALL="${GH_RAW}/Ntungwa/ZiVPN/main/uninstall.sh"
URL_DOTY_INSTALL="${GH_RAW}/dotywrt/doty/main/install.sh"
GH_RELEASE="https://github.com"
URL_CLOUDFLARED_BASE="${GH_RELEASE}/cloudflare/cloudflared/releases/latest/download"
press_enter() { echo; printf '%b  >> Press Enter to continue...%b' "$C_YELLOW" "$C_NC"; read -r _; echo; }
need_root() {
    if [ "${EUID:-$(id -u)}" -ne 0 ]; then
        echo "  [!] Please run as root."
        press_enter
        return 1
    fi
    return 0
}
country_name() {
    case "$1" in
        SG) echo "Singapore" ;;
        US) echo "United States" ;;
        GB) echo "United Kingdom" ;;
        JP) echo "Japan" ;;
        KR) echo "South Korea" ;;
        HK) echo "Hong Kong" ;;
        TW) echo "Taiwan" ;;
        TH) echo "Thailand" ;;
        MY) echo "Malaysia" ;;
        ID) echo "Indonesia" ;;
        VN) echo "Vietnam" ;;
        IN) echo "India" ;;
        MM) echo "Myanmar" ;;
        CN) echo "China" ;;
        AU) echo "Australia" ;;
        DE) echo "Germany" ;;
        FR) echo "France" ;;
        NL) echo "Netherlands" ;;
        FI) echo "Finland" ;;
        CA) echo "Canada" ;;
        *) echo "$1" ;;
    esac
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
    # Prefer ipinfo.io for the ISP/ASN; keep ip-api's answer if it fails
    local org
    org=$(curl -fsS -m 8 https://ipinfo.io/org 2>/dev/null | tr -d '\r\n')
    [[ "$org" =~ ^AS[0-9]+\ .+ ]] && SYS_ISP_FULL="$org"
    # Prefer Cloudflare's country for this IP; keep ip-api's answer if it fails
    local cc
    cc=$(curl -s -m 8 https://1.1.1.1/cdn-cgi/trace 2>/dev/null | sed -n 's/^loc=//p' | tr -d '\r')
    if [[ "$cc" =~ ^[A-Z]{2}$ ]] && [ "$cc" != "XX" ] && [ "$cc" != "$SYS_CC" ]; then
        SYS_CC="$cc"
        SYS_COUNTRY=$(country_name "$cc")
    fi
    SYS_LOC="${SYS_COUNTRY}, ${SYS_CC}"
}
hr()    { printf '%b%s%b\n' "$1" "==============================================" "$C_NC"; }
head_() { printf '%b----[ %b%s%b ]%s%b\n' "$C_BLUE" "$C_PINK" "$1" "$C_BLUE" "$(printf '%*s' $((36 - ${#1})) '' | tr ' ' '-')" "$C_NC"; }
info()  { printf '  %b%-11s%b: %b%s%b\n' "$C_TEAL" "$1" "$C_GRAY" "$C_WHITE" "$2" "$C_NC"; }
cell()  { printf '%b[%b%s%b] %b%-17s%b' "$C_GRAY" "$3" "$1" "$C_GRAY" "$C_WHITE" "$2" "$C_NC"; }
row()   { printf '  '; cell "$1" "$2" "$C_GREEN"; [ -n "${3:-}" ] && { printf ' '; cell "$3" "$4" "$C_GREEN"; }; echo; }
ram_bar() {
    local pct n bar color=$C_GREEN
    pct=$(free -m 2>/dev/null | awk '/^Mem:/{printf "%d", $3*100/$2}')
    pct=${pct:-0}; n=$((pct / 5))
    [ "$pct" -ge 60 ] && color=$C_YELLOW
    [ "$pct" -ge 85 ] && color=$C_RED
    bar=$(printf '%*s' "$n" '' | tr ' ' '#')
    bar=$(printf '%-20s' "$bar" | tr ' ' '.')
    printf '  %b%-11s%b: %b[%-20s] %s%%%b\n' "$C_TEAL" "RAM USAGE" "$C_GRAY" "$color" "$bar" "$pct" "$C_NC"
}
draw_screen() {
    clear 2>/dev/null
    hr "$C_TEAL"
    printf '%b           S I S N A I N G%b\n' "$C_PINK" "$C_NC"
    printf '%b             TOOLKIT v%s%b\n' "$C_YELLOW" "$VERSION" "$C_NC"
    hr "$C_TEAL"
    info "OS" "$SYS_OS"
    info "UPTIME" "$SYS_UPTIME"
    info "IPv4" "$SYS_IPV4"
    info "SERVER RAM" "$SYS_RAM"
    ram_bar
    info "CPU CORES" "${SYS_CPU} Cores"
    info "ISP" "$SYS_ISP_FULL"
    info "LOCATION" "$SYS_LOC"
    head_ "VPN & TOOLS"
    row 01 "SSH Manager"    07 "Dark SSH Manager"
    row 02 "MHSanaei 3X-UI" 08 "Alireza0 3X-UI"
    row 03 "ZI-VPN Install" 09 "ZI-VPN Uninstall"
    row 04 "Argo Tunnel"    10 "Doty Tunnel"
    row 05 "Ubuntu Info"    11 "Selector Tool"
    row 06 "RDP Installer"
    head_ "SYSTEM"
    row 12 "System Update"  16 "Benchmark"
    row 13 "Clean Cache"    17 "Port Info"
    row 14 "Disk Space"     18 "Clean Logs"
    row 15 "VPS Status"     19 "X-UI Login Info"
    row 20 "Install '69'"
    printf '  '; cell 00 "Exit" "$C_RED"; printf ' '; cell 88 "Reboot" "$C_RED"; echo
    hr "$C_TEAL"
    info "SCRIPT BY" "SisNaing"
    info "CONTACT" "t.me/SisNaing6"
    hr "$C_TEAL"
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
        row 1 "Create SSH user"
        row 2 "Delete SSH user"
        row 3 "List SSH users"
        row 0 "Back"
        printf '%b  >> Select: %b' "$C_YELLOW" "$C_NC"; read -r c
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
    clear 2>/dev/null
    printf '%b  SISNAING TOOLKIT%b\n' "$C_PINK" "$C_NC"
    printf '%b  >> Password: %b' "$C_YELLOW" "$C_NC"; read -rs pw; echo
    if [ "$(printf '%s' "${pw:-}" | sha256sum | cut -d' ' -f1)" != "$PW_SHA256" ]; then
        printf '%b  [!] Wrong password.%b\n' "$C_RED" "$C_NC"
        exit 1
    fi
    gather_info
    local choice=""
    while true; do
        draw_screen
        printf '%b>> Select: %b' "$C_YELLOW" "$C_NC"; read -r choice || break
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
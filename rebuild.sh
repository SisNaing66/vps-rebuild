#!/usr/bin/env bash
# VPS Rebuild Script - by SisNaing66
# Install engine: https://github.com/bin456789/reinstall (credit to its author)

BRAND="SIS NAING"
AUTHOR="SisNaing (github.com/SisNaing66)"
ENGINE_URL="https://raw.githubusercontent.com/bin456789/reinstall/main/reinstall.sh"
ENGINE="/root/reinstall.sh"

R='\033[1;31m'; G='\033[1;32m'; Y='\033[1;33m'; C='\033[1;36m'; N='\033[0m'
die() { echo -e "${R}ERROR: $*${N}" >&2; exit 1; }

main() {
    [ "$(id -u)" -eq 0 ] || die "root နဲ့ run ပါ (sudo -i)"

    virt=$(systemd-detect-virt 2>/dev/null)
    case "$virt" in
        openvz|lxc*|docker) die "$virt VPS ကို rebuild လုပ်လို့ မရပါ" ;;
    esac

    clear
    echo -e "${C}=================================="
    echo -e "   $BRAND - VPS Rebuild"
    echo -e "   by $AUTHOR"
    echo -e "==================================${N}"
    echo -e "Host: $(hostname)"
    echo -e "${R}သတိ: Disk ထဲက Data အကုန် ပျက်ပါမယ်${N}\n"

    read -rp "Rebuild ချမည်လား? (y/n): " ans </dev/tty
    [[ "$ans" =~ ^([yY]|[yY][eE][sS])$ ]] || { echo "ပယ်ဖျက်လိုက်ပါပြီ"; exit 0; }

    echo -e "\n  1) Ubuntu 22.04\n  2) Ubuntu 24.04"
    while true; do
        read -rp "OS ရွေးပါ (1/2): " os </dev/tty || exit 1
        case "$os" in
            1) VER="22.04"; break ;;
            2) VER="24.04"; break ;;
            *) echo "1 သို့ 2 ပဲ ရိုက်ပါ" ;;
        esac
    done

    echo
    while true; do
        read -rsp "Password အသစ် (အနည်းဆုံး 8 လုံး): " pw1 </dev/tty || exit 1; echo
        [ "${#pw1}" -ge 8 ] || { echo -e "${Y}တိုလွန်းပါတယ်${N}"; continue; }
        read -rsp "Password ထပ်ရိုက်ပါ: " pw2 </dev/tty || exit 1; echo
        [ "$pw1" = "$pw2" ] && break
        echo -e "${Y}Password မတူပါ${N}"
    done

    echo -e "\n${C}OS: Ubuntu $VER | User: root | SSH Port: 22${N}"
    read -rp "Enter နှိပ်ရင် စပါမယ် (ဖျက်ချင်ရင် Ctrl+C) " _ </dev/tty || exit 1

    echo -e "\n${G}Download လုပ်နေပါတယ်...${N}"
    if command -v curl >/dev/null; then
        curl -fsSL "$ENGINE_URL" -o "$ENGINE" || die "Download မရပါ"
    else
        wget -qO "$ENGINE" "$ENGINE_URL" || die "Download မရပါ"
    fi

    bash "$ENGINE" ubuntu "$VER" --username root --password "$pw1" \
        || die "ပြင်ဆင်မှု မအောင်မြင်ပါ။ Reboot မလုပ်ထားပါ"

    echo -e "\n${G}အဆင်သင့်ပါပြီ။ 5 စက္ကန့်အတွင်း Reboot လုပ်ပါမယ်${N}"
    echo "ပြီးရင် root + Password အသစ်နဲ့ ပြန်ဝင်ပါ"
    sleep 5
    reboot
}

main "$@"

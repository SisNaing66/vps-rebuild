#!/bin/bash
# ============================================================
#  SisNaing VPS Rebuild — Ubuntu 22.04 / 24.04  (v3)
#  ------------------------------------------------------------
#  Author : SisNaing
#  GitHub : https://github.com/SisNaing66
#  Repo   : https://github.com/SisNaing66/vps-rebuild
#  Brand  : SIS NAING
#
#  နည်းလမ်း (v3 — initrd ဖြေစရာ မလိုတော့ဘူး):
#  1. Official Ubuntu Live Server ISO ကို /boot/ မှာ ဒေါင်းတယ်
#  2. GRUB loopback နဲ့ ISO ကနေ Installer ကို Boot တက်ခိုင်းတယ်
#  3. Installer က GitHub က user-data (NoCloud-Net seed) ကို
#     ဖတ်ပြီး Disk ဖျက်ကာ Ubuntu အသစ် တင်ပေးတယ်
#  4. Root Password Hash ကို Kernel Command Line မှာ
#     base64 နဲ့ ပေးတယ် — Repo ထဲ Password မပါဘူး
#     Installer က early-commands နဲ့ Hash ကို ဖတ်ပြီး
#     late-commands နဲ့ root + sisnaing Password ချပေးတယ်
#  5. Installer Boot က One-time ပဲ (grub-reboot) —
#     Installer Fail ရင် နောက် Reboot မှာ OS အဟောင်း ပြန်တက်တယ်
#
#  သုံးပုံ (Termius):
#    bash rebuild.sh
#    1) Rebuild ချမလား? -> Y Enter
#    2) OS ရွေး -> 1 = Ubuntu 22.04, 2 = Ubuntu 24.04
#    3) Password အသစ် ၂ ခါရိုက်
#    4) Enter ခေါက်တာနဲ့ Installer Boot တက်ပြီး Rebuild စတယ်
#
#  ⚠️ Disk တစ်ခုလုံး ဖျက်မယ် — Data အကုန် ပျက်မယ်
#  ❌ OpenVZ / LXC မှာ မရဘူး (KVM / Dedicated ပဲ)
#  လက်ရှိ OS က Debian / Ubuntu ဖြစ်ရမယ် (apt ရှိရမယ်)
# ============================================================
set -e

echo "=============================================="
echo "  SisNaing VPS Rebuild — Ubuntu (v3)"
echo "  by SisNaing | github.com/SisNaing66"
echo "=============================================="
echo "IP       : $(hostname -I 2>/dev/null | awk '{print $1}')"
echo "Hostname : $(hostname)"
echo "လက်ရှိ OS: $(grep PRETTY_NAME /etc/os-release 2>/dev/null | cut -d= -f2 | tr -d '"')"
echo "=============================================="
echo ""
echo "⚠️  Disk တစ်ခုလုံး ဖျက်ပြီး OS အသစ် ပြန်တင်မယ်။"
echo "    Data အကုန် ပျက်မယ်။ Backup အရင်ယူထားပါ။"
echo ""

if [ "$(id -u)" -ne 0 ]; then
  echo "❌ root နဲ့ run ရမယ်။ sudo -i လုပ်ပြီး ပြန် run ပါ။"
  exit 1
fi

VIRT="$(systemd-detect-virt 2>/dev/null || echo unknown)"
if [ "$VIRT" = "openvz" ] || [ "$VIRT" = "lxc" ]; then
  echo "❌ ဒီ VPS က $VIRT ဖြစ်နေလို့ Rebuild လုပ်လို့မရဘူး။"
  exit 1
fi

if ! command -v apt-get >/dev/null 2>&1; then
  echo "❌ လက်ရှိ OS က Debian/Ubuntu မဟုတ်ဘူး (apt မရှိဘူး)။"
  exit 1
fi

# ---------- 1. Rebuild ချမလား? Y / N ----------
while true; do
  echo -n "Rebuild ချမလား? [Y/N]: "
  read ANSWER
  case "$ANSWER" in
    [Yy]|[Yy][Ee][Ss]) break ;;
    [Nn]|[Nn][Oo])
      echo "❌ ဖျက်လိုက်ပြီ — ဘာမှ မလုပ်တော့ဘူး။"
      exit 0
      ;;
    *) echo "Y ဒါမှမဟုတ် N ပဲ ရိုက်ပါ." ;;
  esac
done

# ---------- 2. OS ရွေး ----------
echo ""
echo "OS ရွေးပါ:"
echo "  1) Ubuntu 22.04"
echo "  2) Ubuntu 24.04"
while true; do
  echo -n "ရွေးပါ [1/2]: "
  read OS_CHOICE
  case "$OS_CHOICE" in
    1) OS_VERSION="22.04"; ISO_URL="https://releases.ubuntu.com/22.04/ubuntu-22.04.5-live-server-amd64.iso"; break ;;
    2) OS_VERSION="24.04"; ISO_URL="https://releases.ubuntu.com/24.04/ubuntu-24.04.3-live-server-amd64.iso"; break ;;
    *) echo "1 ဒါမှမဟုတ် 2 ပဲ ရိုက်ပါ." ;;
  esac
done

# ---------- 3. Password အသစ် ----------
echo ""
while true; do
  echo -n "Password အသစ် ရိုက်ပါ (မမြင်ရဘူး): "
  read -s PW1; echo ""
  if [ ${#PW1} -lt 8 ]; then
    echo "❌ Password အနည်းဆုံး ၈ လုံး ရှိရမယ်။ ပြန်ရိုက်ပါ။"
    continue
  fi
  if ! echo "$PW1" | grep -Eq '^[A-Za-z0-9@#%_+=-]+$'; then
    echo "❌ Password မှာ စာလုံး/ဂဏန်း/@ # % _ + - = ပဲ သုံးပါ။"
    continue
  fi
  echo -n "Password အသစ် ထပ်ရိုက်ပါ: "
  read -s PW2; echo ""
  if [ "$PW1" != "$PW2" ]; then
    echo "❌ Password ၂ ခု မတူဘူး။ ပြန်ရိုက်ပါ။"
    continue
  fi
  break
done

IFACE="$(ip route 2>/dev/null | awk '/^default/{print $5; exit}')"
MYIP="$(hostname -I 2>/dev/null | awk '{print $1}')"

echo ""
echo "=============================================="
echo "  အကျဉ်းချုပ်"
echo "=============================================="
echo "  OS       : Ubuntu $OS_VERSION"
echo "  Network  : $IFACE / $MYIP"
echo "  User     : root ( + sisnaing, Password တူ)"
echo "  SSH Port : 22"
echo "  နည်း     : GRUB loopback ISO + Ubuntu Installer"
echo "=============================================="
echo ""
echo -n "Enter ခေါက်ရင် Installer Boot တက်မယ် (မလုပ်ချင်ရင် Ctrl+C နှိပ်ပါ): "
read DUMMY

# ---------- Tool တွေ + Password Hash (base64) ----------
echo ""
echo "⬇️  လိုတဲ့ Tool တွေ သွင်းနေတယ်..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq curl openssl grub-pc-bin grub-efi-amd64-bin 2>/dev/null || apt-get install -y -qq curl openssl

PW_HASH="$(openssl passwd -6 "$PW1")"
unset PW1 PW2
PW_HASH_B64="$(printf '%s' "$PW_HASH" | base64 -w0)"
unset PW_HASH

# ---------- ISO ဒေါင်း (အဟောင်း /boot/installer ဖိုင်တွေ ရှင်း) ----------
rm -rf /boot/installer
ISO_FILE="/boot/ubuntu-install.iso"
if [ ! -f "$ISO_FILE" ] || [ "$(stat -c%s "$ISO_FILE" 2>/dev/null || echo 0)" -lt 1000000000 ]; then
  echo "⬇️  Official Ubuntu $OS_VERSION ISO ဒေါင်းနေတယ် (~2GB, ခဏကြာမယ်)..."
  curl -L -o "$ISO_FILE" "$ISO_URL"
fi
ISO_SIZE="$(stat -c%s "$ISO_FILE")"
if [ "$ISO_SIZE" -lt 1000000000 ]; then
  echo "❌ ISO ဒေါင်းတာ မပြည့်စုံဘူး ($ISO_SIZE bytes) — Internet စစ်ပြီး ပြန် Run ပါ။"
  exit 1
fi
echo "✅ ISO ရပြီ ($ISO_SIZE bytes)"

# ---------- GRUB Entry (One-time Boot, loopback ISO) ----------
cat > /etc/grub.d/40_sisnaing_rebuild <<GRUB_EOF
#!/bin/sh
exec tail -n +3 \$0
menuentry 'SisNaing Rebuild Installer' {
  set isofile="/boot/ubuntu-install.iso"
  loopback loop \$isofile
  linux (loop)/casper/vmlinuz boot=casper iso-scan/filename=\$isofile autoinstall ds=nocloud-net\;s=https://raw.githubusercontent.com/SisNaing66/vps-rebuild/main/ sisnaing_hash_b64=$PW_HASH_B64 ---
  initrd (loop)/casper/initrd
}
GRUB_EOF
chmod +x /etc/grub.d/40_sisnaing_rebuild
update-grub
if ! grep -q "SisNaing Rebuild Installer" /boot/grub/grub.cfg; then
  echo "❌ GRUB Entry မတွေ့ဘူး — Reboot မလုပ်ပါနဲ့။"
  exit 1
fi
if ! grep -q "sisnaing_hash_b64=" /boot/grub/grub.cfg; then
  echo "❌ Password Hash GRUB ထဲ မပါဘူး — Reboot မလုပ်ပါနဲ့။"
  exit 1
fi

echo ""
echo "✅ ပြင်ဆင်မှု ပြီးပြီ — Installer ကို One-time Boot လုပ်ပြီး Reboot နေတယ်..."
echo "   Installer က ၅-၁၅ မိနစ်လောက် ကြာမယ်။"
echo "   ပြီးရင် root + Password အသစ်နဲ့ ပြန်ဝင်ပါ (Port 22)။"
echo "   Installer Fail ရင် နောက် Reboot မှာ OS အဟောင်း ပြန်တက်တယ်။"
sleep 3
grub-reboot 'SisNaing Rebuild Installer'
reboot

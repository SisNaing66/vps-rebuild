#!/bin/bash
# ============================================================
#  SisNaing VPS Rebuild — Ubuntu 22.04 / 24.04  (v2)
#  ------------------------------------------------------------
#  Author : SisNaing
#  GitHub : https://github.com/SisNaing66
#  Repo   : https://github.com/SisNaing66/vps-rebuild
#  Brand  : SIS NAING
#
#  နည်းလမ်း (v1 က debootstrap နည်း မရလို့ ပြင်ထားတာ):
#  Live OS ပေါ်မှာ Disk ကို တိုက်ရိုက် Format လုပ်လို့မရဘူး —
#  Kernel က Partition Table အသစ်ကို လက်မခံလို့ပါ။
#  ဒီ v2 က Official Ubuntu Live Server ISO ကို ဒေါင်းပြီး
#  GRUB ကနေ Installer ကို Boot တက်ခိုင်းတယ်။
#  Installer (Subiquity, RAM ထဲမှာ Run တယ်) က Disk ကို
#  ဖျက်ပြီး Ubuntu အသစ် တင်ပေးတယ်။
#  autoinstall.yaml ကို Installer ရဲ့ initrd ထဲ ထည့်ပေးတယ် —
#  Subiquity က Root Filesystem မှာ autoinstall.yaml ကို ရှာတယ်။
#  Password Hash က VPS ပေါ်မှာပဲ ထုတ်တယ် — Repo ထဲ မပါဘူး။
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
#  Installer Boot က One-time ပဲ (grub-reboot) — Installer
#  Fail ရင် နောက် Reboot မှာ OS အဟောင်း ပြန်တက်တယ်။
# ============================================================
set -e

echo "=============================================="
echo "  SisNaing VPS Rebuild — Ubuntu (v2)"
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
    1) OS_VERSION="22.04"; CODENAME="jammy";  ISO_URL="https://releases.ubuntu.com/22.04/ubuntu-22.04.5-live-server-amd64.iso"; break ;;
    2) OS_VERSION="24.04"; CODENAME="noble"; ISO_URL="https://releases.ubuntu.com/24.04/ubuntu-24.04.3-live-server-amd64.iso"; break ;;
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

HOSTNAME_NOW="$(hostname)"
IFACE="$(ip route 2>/dev/null | awk '/^default/{print $5; exit}')"
MYIP="$(hostname -I 2>/dev/null | awk '{print $1}')"

echo ""
echo "=============================================="
echo "  အကျဉ်းချုပ်"
echo "=============================================="
echo "  OS       : Ubuntu $OS_VERSION ($CODENAME)"
echo "  Network  : $IFACE / $MYIP"
echo "  User     : root ( + sisnaing, Password တူ)"
echo "  SSH Port : 22"
echo "  နည်း     : GRUB + Official Ubuntu Installer"
echo "=============================================="
echo ""
echo -n "Enter ခေါက်ရင် Installer Boot တက်မယ် (မလုပ်ချင်ရင် Ctrl+C နှိပ်ပါ): "
read DUMMY

# ---------- Tool တွေ + Password Hash ----------
echo ""
echo "⬇️  လိုတဲ့ Tool တွေ သွင်းနေတယ်..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq curl cpio gzip openssl grub-pc-bin grub-efi-amd64-bin genisoimage 2>/dev/null || apt-get install -y -qq curl cpio gzip openssl

PW_HASH="$(openssl passwd -6 "$PW1")"
unset PW1 PW2

# ---------- ISO ဒေါင်း ----------
mkdir -p /boot/installer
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

# ---------- ISO ကနေ Kernel + Initrd ထုတ် ----------
echo "📦 ISO ကနေ Kernel + Initrd ထုတ်နေတယ်..."
mkdir -p /mnt/iso
mount -o loop "$ISO_FILE" /mnt/iso
cp /mnt/iso/casper/vmlinuz /boot/installer/vmlinuz
cp /mnt/iso/casper/initrd /boot/installer/initrd
umount /mnt/iso

# ---------- autoinstall.yaml ရေး (VPS ပေါ်မှာပဲ, Repo ထဲ မပါဘူး) ----------
cat > /boot/installer/autoinstall.yaml <<AUTO_EOF
version: 1
identity:
  hostname: $HOSTNAME_NOW
  username: sisnaing
  password: "$PW_HASH"
locale: en_US.UTF-8
keyboard:
  layout: us
timezone: Asia/Yangon
network:
  version: 2
  ethernets:
    id0:
      match:
        name: "e*"
      dhcp4: true
storage:
  layout:
    name: direct
ssh:
  install-server: true
  allow-pw: true
packages:
  - openssh-server
  - curl
late-commands:
  - echo 'root:$PW_HASH' | curtin in-target --target=/target -- chpasswd -e
  - printf 'PermitRootLogin yes\nPasswordAuthentication yes\n' | curtin in-target --target=/target -- tee /etc/ssh/sshd_config.d/99-root.conf
  - curtin in-target --target=/target -- systemctl enable ssh
AUTO_EOF

# ---------- autoinstall.yaml ကို initrd ထဲ ထည့် ----------
echo "📦 autoinstall.yaml ကို initrd ထဲ ထည့်နေတယ်..."
rm -rf /tmp/initrd-work
mkdir -p /tmp/initrd-work
cd /tmp/initrd-work
zcat /boot/installer/initrd | cpio -id --quiet
cp /boot/installer/autoinstall.yaml ./autoinstall.yaml
find . | cpio -H newc -o --quiet | gzip -9 > /boot/installer/initrd-new.gz
cd /
rm -rf /tmp/initrd-work
mv /boot/installer/initrd-new.gz /boot/installer/initrd
ls -lh /boot/installer/

# ---------- GRUB Entry (One-time Boot) ----------
cat > /etc/grub.d/40_sisnaing_rebuild <<GRUB_EOF
#!/bin/sh
exec tail -n +3 \$0
menuentry 'SisNaing Rebuild Installer' {
  linux /boot/installer/vmlinuz boot=casper iso-scan/filename=/boot/ubuntu-install.iso autoinstall subiquity.autoinstallpath=/autoinstall.yaml ---
  initrd /boot/installer/initrd
}
GRUB_EOF
chmod +x /etc/grub.d/40_sisnaing_rebuild
update-grub
if ! grep -q "SisNaing Rebuild Installer" /boot/grub/grub.cfg; then
  echo "❌ GRUB Entry မတွေ့ဘူး — Reboot မလုပ်ပါနဲ့။"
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

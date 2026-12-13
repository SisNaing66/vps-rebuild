#!/bin/bash
# ============================================================
#  SisNaing VPS Rebuild — Ubuntu 22.04 / 24.04
#  ------------------------------------------------------------
#  Author : SisNaing
#  GitHub : https://github.com/SisNaing66
#  Repo   : https://github.com/SisNaing66/vps-rebuild
#  Brand  : SIS NAING
#
#  Official Ubuntu Archive ကနေပဲ Package တွေကို ဒေါင်းပြီး
#  debootstrap + grub နဲ့ OS အသစ် ပြန်တင်ပေးတာ။
#  Code အကုန်လုံး ဒီ File တစ်ခုထဲမှာပဲ ရှိတယ် — ဖတ်ကြည့်လို့ရတယ်။
#
#  သုံးပုံ (Termius):
#    bash rebuild.sh
#    1) Rebuild ချမလား? -> Y Enter
#    2) OS ရွေး -> 1 = Ubuntu 22.04, 2 = Ubuntu 24.04
#    3) Password အသစ် ၂ ခါရိုက်
#    4) Enter ခေါက်တာနဲ့ Rebuild စတယ်
#
#  ⚠️ Disk တစ်ခုလုံး ဖျက်မယ် — Data အကုန် ပျက်မယ်
#  ❌ OpenVZ / LXC မှာ မရဘူး (KVM / Dedicated ပဲ)
#  လက်ရှိ OS က Debian / Ubuntu ဖြစ်ရမယ် (apt ရှိရမယ်)
# ============================================================
set -e

echo "=============================================="
echo "  SisNaing VPS Rebuild — Ubuntu"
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

# ---------- root check ----------
if [ "$(id -u)" -ne 0 ]; then
  echo "❌ root နဲ့ run ရမယ်။ sudo -i လုပ်ပြီး ပြန် run ပါ။"
  exit 1
fi

# ---------- OpenVZ / LXC check ----------
VIRT="$(systemd-detect-virt 2>/dev/null || echo unknown)"
if [ "$VIRT" = "openvz" ] || [ "$VIRT" = "lxc" ]; then
  echo "❌ ဒီ VPS က $VIRT ဖြစ်နေလို့ Rebuild လုပ်လို့မရဘူး။"
  exit 1
fi

# ---------- apt ရှိမရှိ ----------
if ! command -v apt-get >/dev/null 2>&1; then
  echo "❌ လက်ရှိ OS က Debian/Ubuntu မဟုတ်ဘူး (apt မရှိဘူး)။"
  echo "   ဒီ Script က Debian/Ubuntu VPS တွေအတွက်ပဲ။"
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
    1) OS_VERSION="22.04"; CODENAME="jammy";  break ;;
    2) OS_VERSION="24.04"; CODENAME="noble";  break ;;
    *) echo "1 ဒါမှမဟုတ် 2 ပဲ ရိုက်ပါ." ;;
  esac
done

# ---------- 3. Password အသစ် ----------
# ' " $ ` \ နဲ့ space ပါရင် chroot ထဲမှာ ပြဿနာတက်နိုင်လို့ လက်မခံဘူး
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
    echo "   ' \" \$ \` \\ space တွေ မသုံးပါနဲ့။ ပြန်ရိုက်ပါ။"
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

# ---------- Disk / Boot / Network ရှာတာ ----------
ROOT_SRC="$(findmnt -no SOURCE /)"
DISK="/dev/$(lsblk -no PKNAME "$ROOT_SRC" 2>/dev/null)"
if [ -z "$DISK" ] || [ "$DISK" = "/dev/" ] || [ ! -b "$DISK" ]; then
  echo "❌ Disk ကို ရှာမတွေ့ဘူး ($ROOT_SRC) — Rebuild မလုပ်ရဲဘူး။"
  exit 1
fi
case "$DISK" in
  *nvme*|*mmcblk*) P="p" ;;
  *) P="" ;;
esac
if [ -d /sys/firmware/efi ]; then UEFI="yes"; else UEFI="no"; fi
IFACE="$(ip route 2>/dev/null | awk '/^default/{print $5; exit}')"
MYIP="$(hostname -I 2>/dev/null | awk '{print $1}')"

echo ""
echo "=============================================="
echo "  အကျဉ်းချုပ်"
echo "=============================================="
echo "  OS       : Ubuntu $OS_VERSION ($CODENAME)"
echo "  Disk     : $DISK"
echo "  Boot     : $([ "$UEFI" = yes ] && echo UEFI || echo BIOS)"
echo "  Network  : $IFACE / $MYIP"
echo "  User     : root"
echo "  SSH Port : 22"
echo "=============================================="
echo ""
echo -n "Enter ခေါက်ရင် Rebuild စမယ် (မလုပ်ချင်ရင် Ctrl+C နှိပ်ပါ): "
read DUMMY

# ---------- လိုတဲ့ Tool တွေ သွင်းတာ ----------
echo ""
echo "⬇️  လိုတဲ့ Tool တွေ သွင်းနေတယ် (debootstrap, gdisk, parted)..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq debootstrap gdisk parted dosfstools e2fsprogs openssl curl iproute2 >/dev/null

# ---------- ⚠️ ဒီကနေစပြီး ပြန်လှည့်လို့မရဘူး — Disk ဖျက်မယ် ----------
echo ""
echo "💥 Disk $DISK ကို ဖျက်ပြီး Partition အသစ် လုပ်နေတယ်..."
sgdisk --zap-all "$DISK" >/dev/null
if [ "$UEFI" = "yes" ]; then
  sgdisk -n 1:0:+512M -t 1:EF00 -c 1:EFI -n 2:0:0 -t 2:8300 -c 2:ROOT "$DISK" >/dev/null
  EFI_PART="${DISK}${P}1"
  ROOT_PART="${DISK}${P}2"
else
  sgdisk -n 1:0:+1M -t 1:EF02 -c 1:BIOS -n 2:0:0 -t 2:8300 -c 2:ROOT "$DISK" >/dev/null
  EFI_PART=""
  ROOT_PART="${DISK}${P}2"
fi
partprobe "$DISK" 2>/dev/null || true
sleep 2

echo "💾 Format လုပ်နေတယ်..."
if [ -n "$EFI_PART" ]; then mkfs.vfat -F32 "$EFI_PART" >/dev/null; fi
mkfs.ext4 -F "$ROOT_PART" >/dev/null

NEWROOT=/mnt/newroot
mkdir -p "$NEWROOT"
mount "$ROOT_PART" "$NEWROOT"
if [ -n "$EFI_PART" ]; then
  mkdir -p "$NEWROOT/boot/efi"
  mount "$EFI_PART" "$NEWROOT/boot/efi"
fi

# ---------- Ubuntu အသစ် debootstrap နဲ့ သွင်းတာ ----------
echo ""
echo "⬇️  Ubuntu $OS_VERSION ကို Official Archive ကနေ ဒေါင်းနေတယ်..."
echo "    ဒီအဆင့် ၃-၈ မိနစ်လောက် ကြာနိုင်တယ်..."
debootstrap --arch=amd64 "$CODENAME" "$NEWROOT" http://archive.ubuntu.com/ubuntu/

# ---------- Network Config ကို လက်ရှိ VPS ကနေ ကူးတာ ----------
# Static IP ရှိရင် အဲ့အတိုင်း ပြန်ရအောင် — DHCP ဆိုရင် DHCP အတိုင်း
mkdir -p "$NEWROOT/etc/netplan"
if ls /etc/netplan/*.yaml >/dev/null 2>&1; then
  cp /etc/netplan/*.yaml "$NEWROOT/etc/netplan/" 2>/dev/null || true
elif [ -f /etc/network/interfaces ]; then
  cp /etc/network/interfaces "$NEWROOT/etc/network/interfaces" 2>/dev/null || true
fi
# ဘာမှ မကူးမိရင် DHCP config အသစ် ရေးပေးတာ
if [ -z "$(ls -A "$NEWROOT/etc/netplan/" 2>/dev/null)" ] && [ ! -s "$NEWROOT/etc/network/interfaces" ]; then
  cat > "$NEWROOT/etc/netplan/01-netcfg.yaml" <<NET_EOF
network:
  version: 2
  ethernets:
    $IFACE:
      dhcp4: true
NET_EOF
fi

# ---------- chroot ထဲမှာ OS ပြင်ဆင်တာ ----------
ROOT_UUID="$(blkid -s UUID -o value "$ROOT_PART")"
EFI_UUID=""
[ -n "$EFI_PART" ] && EFI_UUID="$(blkid -s UUID -o value "$EFI_PART")"

cat > "$NEWROOT/root/setup.sh" <<SETUP_EOF
#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive
echo "root:$PW1" | chpasswd
echo "$HOSTNAME" > /etc/hostname
cat > /etc/hosts <<HOSTS_EOF
127.0.0.1 localhost
127.0.1.1 $HOSTNAME
HOSTS_EOF
ln -sf /usr/share/zoneinfo/Asia/Yangon /etc/localtime
cat > /etc/apt/sources.list <<APT_EOF
deb http://archive.ubuntu.com/ubuntu/ $CODENAME main restricted universe multiverse
deb http://archive.ubuntu.com/ubuntu/ $CODENAME-updates main restricted universe multiverse
deb http://archive.ubuntu.com/ubuntu/ $CODENAME-security main restricted universe multiverse
APT_EOF
apt-get update -qq
apt-get install -y -qq linux-image-generic grub-pc-bin grub-efi-amd64-bin openssh-server netplan.io iproute2 curl ca-certificates sudo ifupdown 2>/dev/null || apt-get install -y -qq linux-image-generic openssh-server netplan.io iproute2 curl ca-certificates sudo
mkdir -p /etc/ssh/sshd_config.d
printf 'PermitRootLogin yes\nPasswordAuthentication yes\n' > /etc/ssh/sshd_config.d/99-root.conf
systemctl enable ssh 2>/dev/null || true
cat > /etc/fstab <<FSTAB_EOF
UUID=$ROOT_UUID / ext4 defaults 0 1
FSTAB_EOF
if [ -n "$EFI_UUID" ]; then
  echo "UUID=$EFI_UUID /boot/efi vfat umask=0077 0 1" >> /etc/fstab
fi
SETUP_EOF

echo ""
echo "⚙️  OS အသစ် ထဲမှာ Kernel, GRUB, SSH တွေ သွင်းနေတယ်..."
mount --bind /dev "$NEWROOT/dev"
mount --bind /proc "$NEWROOT/proc"
mount --bind /sys "$NEWROOT/sys"
chroot "$NEWROOT" /bin/bash /root/setup.sh

# ---------- GRUB သွင်းတာ ----------
echo "💽 GRUB သွင်းနေတယ်..."
if [ "$UEFI" = "yes" ]; then
  chroot "$NEWROOT" grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=ubuntu --no-nvram --removable
else
  chroot "$NEWROOT" grub-install --target=i386-pc --boot-directory=/boot "$DISK"
fi
chroot "$NEWROOT" update-grub
rm -f "$NEWROOT/root/setup.sh"

umount -R "$NEWROOT" 2>/dev/null || umount "$NEWROOT/dev" "$NEWROOT/proc" "$NEWROOT/sys" "$NEWROOT/boot/efi" "$NEWROOT" 2>/dev/null || true
sync

echo ""
echo "✅ Rebuild ပြင်ဆင်မှု ပြီးပြီ — Reboot လုပ်နေတယ်..."
echo "   ၅-၁၅ မိနစ်စောင့်ပြီး root + Password အသစ်နဲ့ ပြန်ဝင်ပါ (Port 22)။"
sleep 3
reboot

# SisNaing VPS Rebuild

**Author:** SisNaing
**GitHub:** https://github.com/SisNaing66
**Brand:** SIS NAING

Provider Web Console ထဲ မဝင်ပဲ၊ Termius SSH ထဲကနေ VPS ကို Rebuild (OS အသစ် ပြန်တင်) လုပ်တဲ့ Script။

## အလုပ်လုပ်ပုံ (v3)

- Official Ubuntu Live Server ISO ကို `/boot/` မှာ ဒေါင်းတယ်
- GRUB loopback နဲ့ ISO ကနေ Installer ကို Boot တက်ခိုင်းတယ် (One-time Boot)
- Installer (Subiquity, RAM ထဲမှာ Run တယ်) က Repo Root က `user-data` / `meta-data` (NoCloud-Net seed) ကို ဖတ်ပြီး Disk ဖျက်ကာ Ubuntu အသစ် တင်ပေးတယ်
- Root Password Hash ကို Kernel Command Line မှာ base64 နဲ့ ပေးတယ် — Repo ထဲ Password အစစ် မပါဘူး
- Installer က `early-commands` နဲ့ Hash ကို ဖတ်ပြီး `late-commands` နဲ့ root + sisnaing Password ချပေးတယ်
- Code အကုန်လုံး `rebuild.sh` တစ်ခုထဲမှာပဲ ရှိတယ်

v2 က Initrd ဖြေတဲ့နေရာမှာ မှားလို့ (`gzip: not in gzip format` — Ubuntu Initrd က gzip မဟုတ်ဘူး) v3 မှာ Initrd ဖြေစရာ မလိုတဲ့ NoCloud-Net နည်းနဲ့ ပြင်ထားတယ်။

## သုံးပုံ

Termius မှာ VPS ကို `root` နဲ့ SSH ဝင်ပြီး ဒီ Command တစ်ခုပဲ run:

```bash
curl -O https://raw.githubusercontent.com/SisNaing66/vps-rebuild/main/rebuild.sh && bash rebuild.sh
```

ပြီးရင် Script က အဆင့်လိုက် မေးသွားမယ်:

1. Rebuild ချမလား? → `Y` Enter
2. OS ရွေး → `1` = Ubuntu 22.04, `2` = Ubuntu 24.04
3. Password အသစ် ၂ ခါရိုက် (အနည်းဆုံး ၈ လုံး)
4. Enter ခေါက်တာနဲ့ Installer Boot တက်ပြီး Rebuild စမယ်

ပြီးရင် ၅-၁၅ မိနစ်စောင့်ပြီး `root` + Password အသစ်နဲ့ ပြန်ဝင်ပါ (Port 22)။

## Files

- `rebuild.sh` — Rebuild Script
- `user-data` — Autoinstall Config (NoCloud seed, Password အစစ် မပါဘူး — `sisnaing` User ရဲ့ Temp Password Hash ပဲ ပါတယ်, Install ပြီးရင် Root Password နဲ့ အစားထိုးသွားတယ်)
- `meta-data` — NoCloud seed meta-data

## သတိထားရန်

- ⚠️ Disk တစ်ခုလုံး ဖျက်မယ် — Data အကုန် ပျက်မယ်၊ Backup အရင်ယူပါ
- ❌ OpenVZ / LXC VPS မှာ မရဘူး — KVM / Dedicated ပဲ ရတယ်
- လက်ရှိ OS က Debian / Ubuntu ဖြစ်ရမယ် (apt ရှိရမယ်)
- Installer Boot က One-time ပဲ — Installer Fail ရင် နောက် Reboot မှာ OS အဟောင်း ပြန်တက်တယ်
- ⚠️ **v3 က Live VPS မှာ မစမ်းရသေးဘူး** — အရေးကြီး VPS မှာ မစမ်းခင် အပို VPS မှာ အရင် စမ်းပါ

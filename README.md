# SisNaing VPS Rebuild

**Author:** SisNaing
**GitHub:** https://github.com/SisNaing66
**Brand:** SIS NAING

Provider Web Console ထဲ မဝင်ပဲ၊ Termius SSH ထဲကနေ VPS ကို Rebuild (OS အသစ် ပြန်တင်) လုပ်တဲ့ Script။

## အလုပ်လုပ်ပုံ (v2)

- Official Ubuntu Live Server ISO ကို ဒေါင်းတယ်
- GRUB ကနေ Installer ကို Boot တက်ခိုင်းတယ် (One-time Boot)
- Installer (Subiquity, RAM ထဲမှာ Run တယ်) က Disk ကို ဖျက်ပြီး Ubuntu အသစ် တင်ပေးတယ်
- `autoinstall.yaml` ကို Installer ရဲ့ initrd ထဲ ထည့်ပေးတယ်
- Password Hash က VPS ပေါ်မှာပဲ ထုတ်တယ် — Repo ထဲ မပါဘူး
- Code အကုန်လုံး `rebuild.sh` တစ်ခုထဲမှာပဲ ရှိတယ်

v1 က Live OS ပေါ်မှာ Disk Format လုပ်တဲ့နည်း မရလို့ v2 မှာ Installer နည်းနဲ့ ပြင်ထားတယ်။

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

## သတိထားရန်

- ⚠️ Disk တစ်ခုလုံး ဖျက်မယ် — Data အကုန် ပျက်မယ်၊ Backup အရင်ယူပါ
- ❌ OpenVZ / LXC VPS မှာ မရဘူး — KVM / Dedicated ပဲ ရတယ်
- လက်ရှိ OS က Debian / Ubuntu ဖြစ်ရမယ် (apt ရှိရမယ်)
- Installer Boot က One-time ပဲ — Installer Fail ရင် နောက် Reboot မှာ OS အဟောင်း ပြန်တက်တယ်
- ⚠️ **v2 က Live VPS မှာ မစမ်းရသေးဘူး** — အရေးကြီး VPS မှာ မစမ်းခင် အပို VPS မှာ အရင် စမ်းပါ

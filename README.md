# SIS NAING - VPS Rebuild

**Author:** SisNaing | https://github.com/SisNaing66

Web Console ထဲ မဝင်ပဲ Termius (SSH) ကနေ VPS ကို Ubuntu 22.04 / 24.04 ပြန်တင်တဲ့ Script။

## သုံးပုံ

VPS ကို `root` နဲ့ ဝင်ပြီး:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/SisNaing66/vps-rebuild/main/rebuild.sh)
```

1. Rebuild ချမလား → `y`
2. OS ရွေး → `1` = 22.04, `2` = 24.04
3. Password အသစ် ၂ ခါ (အနည်းဆုံး ၈ လုံး)
4. Enter

ပြီးရင် `root` + Password အသစ်နဲ့ ပြန်ဝင်ပါ (Port 22)။

## သတိ

- Disk ထဲက Data အကုန် ပျက်ပါမယ်။ အရင် Backup ယူပါ။
- OpenVZ / LXC မရပါ။
- VPS အစစ်ပေါ်မှာ မစမ်းရသေးပါ။ အပို VPS နဲ့ အရင်စမ်းပါ။

## Files

- `rebuild.sh` - အသုံးပြုရမယ့် Script
- `rebuild-v3.sh`, `user-data`, `meta-data` - အရင် v3 (ISO loopback) နည်း၊ သိမ်းထားခြင်း

## Credit

OS တင်ပေးတဲ့ အပိုင်းက [bin456789/reinstall](https://github.com/bin456789/reinstall) ကို သုံးထားပါတယ်။

## SisNaing Toolkit (`tools.sh`)

```bash
curl -fsSL "https://raw.githubusercontent.com/SisNaing66/vps-rebuild/main/tools.sh" -o /tmp/t.sh && bash /tmp/t.sh
```

## Sis Naing VPS Dashboard (`vps.sh`)

CPU, RAM, Disk, Traffic, Location ကို Terminal ထဲမှာ ကြည့်ရန်:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/SisNaing66/vps-rebuild/main/vps.sh)
```

`root` နဲ့ ပထမဆုံး run တဲ့အခါ `vps` command နဲ့ `vnstat` ကို install လုပ်ပြီး traffic data ရတဲ့အထိ စောင့်ကာ ပြပါတယ် (မိနစ်အနည်းငယ် ကြာနိုင်ပါတယ်)။ နောက်ပိုင်း `vps` (live: `vps -w`) လို့ပဲ ရိုက်ပါ။

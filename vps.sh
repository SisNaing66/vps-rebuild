#!/usr/bin/env bash
# Sis Naing VPS Dashboard
# Usage: bash <(curl -fsSL https://raw.githubusercontent.com/SisNaing66/vps-rebuild/main/vps.sh)
#        After the first run (as root): vps      (live: vps -w)

export LC_ALL=C
R=$'\e[0m'; B=$'\e[1m'; D=$'\e[38;5;250m'
RED=$'\e[38;5;203m'; GRN=$'\e[38;5;84m'; YLW=$'\e[38;5;221m'
CYN=$'\e[38;5;81m'; PNK=$'\e[38;5;213m'; WHT=$'\e[38;5;255m'
LINE_W=44

repeat() { local i out=""; for ((i=0; i<$2; i++)); do out+="$1"; done; printf '%s' "$out"; }

# box drawing: the right border is placed by cursor column, so it always lines up
BOX_C=$CYN
top() {  # title color
  BOX_C=$2
  printf ' %s╭─ %s%s%s %s%s╮%s\n' "$BOX_C" "$B$WHT" "$1" "$R" "$BOX_C" "$(repeat '─' $((LINE_W - ${#1} - 5)))" "$R"
}
bottom() { printf ' %s╰%s╯%s\n' "$BOX_C" "$(repeat '─' $((LINE_W - 2)))" "$R"; }
row() { printf ' %s│%s %s%-9s%s '"$WHT"'%s\e[K\e[%dG%s│%s\n' "$BOX_C" "$R" "$D" "$1" "$R" "$2" $((LINE_W + 1)) "$BOX_C" "$R"; }

bar() {
  local p=$1 w=22 f c
  ((p < 0)) && p=0; ((p > 100)) && p=100
  f=$((p * w / 100))
  if   ((p >= 85)); then c=$RED
  elif ((p >= 60)); then c=$YLW
  else c=$GRN; fi
  printf '%s%s%s%s%s %s%3d%%%s' "$c" "$(repeat '█' "$f")" "$D" "$(repeat '░' $((w - f)))" "$R" "$B$c" "$p" "$R"
}

human() {
  awk -v b="${1:-0}" 'BEGIN{split("B KB MB GB TB PB",u," "); i=1;
    while (b>=1024 && i<6) {b/=1024; i++}
    printf (i==1 ? "%d %s" : "%.2f %s"), b, u[i]}'
}

cpu_read() { awk '/^cpu /{idle=$5+$6; t=0; for(i=2;i<=9;i++) t+=$i; print t, idle}' /proc/stat; }

main_iface() {
  local i
  i=$(awk '$2=="00000000"{print $1; exit}' /proc/net/route 2>/dev/null)
  [ -z "$i" ] && i=$(awk -F: 'NR>2{gsub(/ /,"",$1); if($1!="lo"){print $1; exit}}' /proc/net/dev)
  printf '%s' "$i"
}

net_read() {
  awk -v i="$1" '{sub(/:/," ")} $1==i {print $2, $10; f=1} END{if(!f) print 0, 0}' /proc/net/dev
}

json() { printf '%s' "$GEO" | grep -o "\"$1\"[[:space:]]*:[[:space:]]*\"[^\"]*\"" | head -n1 | sed 's/.*:[[:space:]]*"//; s/"$//' | tr -d '\000-\037\\'; }

country_name() {
  case "$1" in
    SG) echo "Singapore";; US) echo "United States";; GB) echo "United Kingdom";;
    JP) echo "Japan";; KR) echo "South Korea";; HK) echo "Hong Kong";; TW) echo "Taiwan";;
    TH) echo "Thailand";; MY) echo "Malaysia";; ID) echo "Indonesia";; VN) echo "Vietnam";;
    IN) echo "India";; MM) echo "Myanmar";; CN) echo "China";; AU) echo "Australia";;
    DE) echo "Germany";; FR) echo "France";; NL) echo "Netherlands";; FI) echo "Finland";;
    CA) echo "Canada";; *) echo "$1";;
  esac
}

fetch_geo() {
  GEO=""; IP=""; CITY=""; COUNTRY=""; ISP=""
  command -v curl >/dev/null || return
  GEO=$(curl -fs --max-time 4 https://ipinfo.io/json 2>/dev/null) || return
  IP=$(json ip); CITY=$(json city); COUNTRY=$(json country); ISP=$(json org)
}

render() {
  local iface t1 i1 t2 i2 rx1 tx1 rx2 tx2 cpu
  iface=$(main_iface)
  read -r t1 i1 <<<"$(cpu_read)"; read -r rx1 tx1 <<<"$(net_read "$iface")"
  sleep 1
  read -r t2 i2 <<<"$(cpu_read)"; read -r rx2 tx2 <<<"$(net_read "$iface")"
  cpu=$(( t2 > t1 ? (100 * ((t2 - t1) - (i2 - i1))) / (t2 - t1) : 0 ))

  local os kernel virt up model cores load
  os=$( . /etc/os-release 2>/dev/null; echo "${PRETTY_NAME:-Linux}")
  kernel=$(uname -r)
  virt=$(systemd-detect-virt 2>/dev/null); [ -z "$virt" ] && virt="unknown"
  up=$(awk '{s=int($1); printf "%dd %dh %dm", s/86400, s%86400/3600, s%3600/60}' /proc/uptime)
  model=$(awk -F': ' '/^model name/{print $2; exit}' /proc/cpuinfo)
  [ -z "$model" ] && model=$(uname -m)
  cores=$(nproc)
  load=$(awk '{print $1", "$2", "$3}' /proc/loadavg)

  local mt ma st sf mu su dt du dp
  mt=$(awk '/^MemTotal:/{print $2*1024}' /proc/meminfo)
  ma=$(awk '/^MemAvailable:/{print $2*1024}' /proc/meminfo)
  st=$(awk '/^SwapTotal:/{print $2*1024}' /proc/meminfo)
  sf=$(awk '/^SwapFree:/{print $2*1024}' /proc/meminfo)
  mu=$(awk -v t="$mt" -v a="$ma" 'BEGIN{printf "%.0f", t-a}')
  su=$(awk -v t="$st" -v f="$sf" 'BEGIN{printf "%.0f", t-f}')
  read -r dt du dp <<<"$(df -Pk / | awk 'NR==2{gsub(/%/,"",$5); printf "%.0f %.0f %d", $2*1024, $3*1024, $5}')"

  printf '\n %s%s ◆ SIS NAING VPS ◆ %s  %s%s%s\n\n' "$B" $'\e[48;5;54m'"$WHT" "$R" "$D" "$(TZ='<+0630>-6:30' date '+%Y-%m-%d %H:%M') MMT" "$R"

  local host; host=$(hostname 2>/dev/null || cat /proc/sys/kernel/hostname)
  top "SERVER" "$CYN"
  row "Host"   "$B${host:0:28}$R"
  row "OS"     "${os:0:28}"
  row "Kernel" "${kernel:0:28}"
  row "Virt"   "$virt"
  row "Uptime" "$GRN$up$R"
  bottom

  top "LOCATION" "$YLW"
  if [ -n "$IP" ]; then
    row "IP"      "$B$YLW${IP:0:28}$R"
    row "City"    "${CITY:0:28}"
    row "Country" "$(country_name "$COUNTRY")"
    row "ISP"     "${ISP:0:28}"
  else
    row "Status"  "${D}lookup unavailable$R"
  fi
  bottom

  top "CPU / MEMORY / DISK" "$GRN"
  row "CPU"  "$(bar "$cpu")"
  row ""     "$D$cores core(s), load ${load%%,*}$R"
  row "RAM"  "$(bar "$(awk -v u="$mu" -v t="$mt" 'BEGIN{printf "%d", t? u*100/t : 0}')")"
  row ""     "$D$(human "$mu") / $(human "$mt")$R"
  if [ "${st:-0}" != "0" ]; then
    row "Swap" "$(bar "$(awk -v u="$su" -v t="$st" 'BEGIN{printf "%d", u*100/t}')")"
    row ""     "$D$(human "$su") / $(human "$st")$R"
  fi
  row "Disk" "$(bar "$dp")"
  row ""     "$D$(human "$du") / $(human "$dt")$R"
  bottom

  local today="" month="" v
  if command -v vnstat >/dev/null; then
    # vnstat --oneline b: field 6 = today total, field 11 = month total (bytes)
    v=$(vnstat -i "$iface" --oneline b 2>/dev/null)
    today=$(cut -d';' -f6 <<<"$v"); month=$(cut -d';' -f11 <<<"$v")
  fi
  [[ $today =~ ^[0-9]+$ ]] && today=$(human "$today") || today="${D}no data yet$R"
  [[ $month =~ ^[0-9]+$ ]] && month="$B$PNK$(human "$month")$R" || month="${D}no data yet$R"

  top "TRAFFIC ($iface)" "$PNK"
  row "Down"   "$GRN↓ $(human $((rx2 - rx1)))/s$R"
  row "Up"     "$CYN↑ $(human $((tx2 - tx1)))/s$R"
  row "Today"  "$today"
  row "Month"  "$month"
  row "Boot"   "$(human $((rx2 + tx2)))  $D(↓$(human "$rx2"))$R"
  bottom
}

# first run as root: add the "vps" command, plus vnstat for today/month traffic
RAW_URL="https://raw.githubusercontent.com/SisNaing66/vps-rebuild/main/vps.sh"
add_vnstat() {
  export DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=l
  if command -v apt-get >/dev/null; then
    apt-get -o DPkg::Lock::Timeout=600 install -y vnstat ||
      { apt-get -o DPkg::Lock::Timeout=600 update && apt-get -o DPkg::Lock::Timeout=600 install -y vnstat; }
  elif command -v dnf >/dev/null; then dnf install -y vnstat
  elif command -v yum >/dev/null; then yum install -y vnstat
  fi
  command -v vnstat >/dev/null && systemctl enable --now vnstat
}

has_data() {
  local d
  d=$(vnstat -i "$1" --oneline b 2>/dev/null | cut -d';' -f6)
  [[ $d =~ ^[0-9]+$ ]]
}

# install vnstat and wait for its first figures, so Today/Month show on the first run
prepare_vnstat() {
  local iface pid s=0 conf=${VNSTAT_CONF:-/etc/vnstat.conf}
  iface=$(main_iface)
  if ! command -v vnstat >/dev/null; then
    nohup bash -c "$(declare -f add_vnstat); add_vnstat" >/var/log/vps-vnstat.log 2>&1 </dev/null &
    pid=$!
    while kill -0 "$pid" 2>/dev/null; do
      printf '\r Installing vnstat... %ds ' "$s"; sleep 1; s=$((s + 1))
    done
    printf '\n'
    if ! command -v vnstat >/dev/null; then
      echo " vnstat install failed, see /var/log/vps-vnstat.log"
      return 0
    fi
  fi
  has_data "$iface" && return 0

  # save every minute instead of every 5, so figures appear sooner
  if [ -f "$conf" ] && ! grep -q '^SaveInterval 1$' "$conf"; then
    sed -i '/^[;#]*[[:space:]]*SaveInterval[[:space:]]/d' "$conf"
    echo "SaveInterval 1" >>"$conf"
    systemctl restart vnstat >/dev/null 2>&1
  fi
  for ((s = 100; s > 0; s--)); do
    has_data "$iface" && break
    printf '\r Collecting traffic data... %3ds ' "$s"; sleep 1
  done
  printf '\n'
}

setup() {
  local dst=/usr/local/bin/vps tmp
  [ "$(id -u)" = 0 ] || return 0
  [ "$0" -ef "$dst" ] && return 0
  # never overwrite another program that is also called "vps"
  [ -e "$dst" ] && ! grep -q '^# Sis Naing VPS Dashboard' "$dst" && return 0

  tmp=$(mktemp) || return 0
  if [ -f "$0" ]; then cat "$0" >"$tmp"; else curl -fsSL --max-time 15 "$RAW_URL" -o "$tmp"; fi
  grep -q '^# Sis Naing VPS Dashboard' "$tmp" && bash -n "$tmp" && install -m 755 "$tmp" "$dst"
  rm -f "$tmp"

  prepare_vnstat
}

setup
fetch_geo
if [ "${1:-}" = "-w" ]; then
  trap 'printf "\e[?25h%s\n" "$R"; exit 0' INT TERM
  printf '\e[?25l'
  clear
  while true; do
    out=$(render)
    printf '\e[H%s\e[J' "$out"
    sleep 2
  done
else
  render
fi
[ -x /usr/local/bin/vps ] && printf ' Next time just type: vps   (live: vps -w)\n\n'
exit 0

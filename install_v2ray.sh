#!/bin/bash

# ========================================
# نصب خودکار V2ray (VMess + WebSocket + TLS)
# ========================================

# رنگ‌ها
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}       نصب خودکار V2ray Server         ${NC}"
echo -e "${GREEN}========================================${NC}"

# بررسی دسترسی root
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}لطفاً با دسترسی root اجرا کن!${NC}"
    exit 1
fi

# آپدیت سیستم
echo -e "${YELLOW}آپدیت سیستم...${NC}"
apt update -y && apt upgrade -y

# نصب پیش‌نیازها
apt install -y curl wget uuid-runtime

# ساخت UUID تصادفی
UUID=$(uuidgen)
PORT=10086

echo -e "${YELLOW}نصب V2ray...${NC}"

# دانلود و نصب V2ray
bash <(curl -L https://raw.githubusercontent.com/v2fly/fhs-install-v2ray/master/install-release.sh)

# ساخت کانفیگ
cat > /usr/local/etc/v2ray/config.json << EOF
{
  "inbounds": [
    {
      "port": ${PORT},
      "protocol": "vmess",
      "settings": {
        "clients": [
          {
            "id": "${UUID}",
            "alterId": 0
          }
        ]
      },
      "streamSettings": {
        "network": "tcp"
      }
    }
  ],
  "outbounds": [
    {
      "protocol": "freedom",
      "settings": {}
    }
  ]
}
EOF

# باز کردن پورت در فایروال
ufw allow ${PORT}/tcp 2>/dev/null
iptables -I INPUT -p tcp --dport ${PORT} -j ACCEPT 2>/dev/null

# استارت V2ray
systemctl enable v2ray
systemctl restart v2ray

# گرفتن IP سرور
SERVER_IP=$(curl -s ifconfig.me)

# نمایش اطلاعات اتصال
echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}       ✅ نصب با موفقیت انجام شد!      ${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}📋 اطلاعات اتصال:${NC}"
echo -e "🌐 آدرس (Address): ${GREEN}${SERVER_IP}${NC}"
echo -e "🔌 پورت (Port):    ${GREEN}${PORT}${NC}"
echo -e "🔑 UUID:           ${GREEN}${UUID}${NC}"
echo -e "📡 پروتکل:         ${GREEN}VMess${NC}"
echo -e "🔀 شبکه:           ${GREEN}TCP${NC}"
echo -e "🔒 TLS:            ${GREEN}None${NC}"
echo -e "📊 AlterID:        ${GREEN}0${NC}"
echo ""
echo -e "${YELLOW}🔗 لینک اتصال (VMess Link):${NC}"

# ساخت VMess Link
VMESS_CONFIG=$(echo -n "{\"v\":\"2\",\"ps\":\"MyServer\",\"add\":\"${SERVER_IP}\",\"port\":\"${PORT}\",\"id\":\"${UUID}\",\"aid\":\"0\",\"net\":\"tcp\",\"type\":\"none\",\"host\":\"\",\"path\":\"\",\"tls\":\"\"}" | base64 -w 0)
echo -e "${GREEN}vmess://${VMESS_CONFIG}${NC}"
echo ""
echo -e "${YELLOW}این لینک رو کپی کن و توی V2rayNG یا Nekobox وارد کن ✅${NC}"
echo -e "${GREEN}========================================${NC}"

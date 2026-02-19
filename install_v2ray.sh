#!/bin/bash

if [ "$EUID" -ne 0 ]; then
    echo "Please run as root!"
    exit 1
fi

apt update -y -q
apt install -y -q curl wget uuid-runtime

UUID=$(uuidgen)
PORT=10086

bash <(curl -L https://raw.githubusercontent.com/v2fly/fhs-install-v2ray/master/install-release.sh) --quiet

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

ufw allow ${PORT}/tcp 2>/dev/null
iptables -I INPUT -p tcp --dport ${PORT} -j ACCEPT 2>/dev/null

systemctl enable v2ray
systemctl restart v2ray

SERVER_IP=$(curl -s ifconfig.me)

VMESS_CONFIG=$(echo -n "{\"v\":\"2\",\"ps\":\"MyServer\",\"add\":\"${SERVER_IP}\",\"port\":\"${PORT}\",\"id\":\"${UUID}\",\"aid\":\"0\",\"net\":\"tcp\",\"type\":\"none\",\"host\":\"\",\"path\":\"\",\"tls\":\"\"}" | base64 -w 0)

echo "vmess://${VMESS_CONFIG}"

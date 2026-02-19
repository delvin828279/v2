#!/bin/bash

if [ "$EUID" -ne 0 ]; then
    echo "Please run as root!"
    exit 1
fi

# Get server IP and set domain
SERVER_IP=$(curl -s ifconfig.me)
DOMAIN="${SERVER_IP}.sslip.io"
UUID=$(uuidgen)
PORT=443
WS_PATH="/$(cat /dev/urandom | tr -dc 'a-z0-9' | head -c 8)"

# Update and install dependencies
apt update -y -q
apt install -y -q curl wget uuid-runtime nginx certbot python3-certbot-nginx ufw

# Install V2ray
bash <(curl -L https://raw.githubusercontent.com/v2fly/fhs-install-v2ray/master/install-release.sh) --quiet

# Configure V2ray
cat > /usr/local/etc/v2ray/config.json << EOF
{
  "inbounds": [
    {
      "port": 10086,
      "listen": "127.0.0.1",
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
        "network": "ws",
        "wsSettings": {
          "path": "${WS_PATH}"
        }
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

# Configure Nginx
cat > /etc/nginx/sites-available/v2ray << EOF
server {
    listen 80;
    server_name ${DOMAIN};

    location ${WS_PATH} {
        proxy_redirect off;
        proxy_pass http://127.0.0.1:10086;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host \$host;
    }
}
EOF

ln -sf /etc/nginx/sites-available/v2ray /etc/nginx/sites-enabled/
nginx -t && systemctl restart nginx

# Get SSL certificate
certbot --nginx -d ${DOMAIN} --non-interactive --agree-tos --email admin@${DOMAIN} --redirect

# Open firewall
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable

# Restart services
systemctl enable v2ray
systemctl restart v2ray
systemctl restart nginx

# Generate VMess link
VMESS_CONFIG=$(echo -n "{\"v\":\"2\",\"ps\":\"WS-TLS\",\"add\":\"${DOMAIN}\",\"port\":\"443\",\"id\":\"${UUID}\",\"aid\":\"0\",\"net\":\"ws\",\"type\":\"none\",\"host\":\"${DOMAIN}\",\"path\":\"${WS_PATH}\",\"tls\":\"tls\"}" | base64 -w 0)

echo ""
echo "vmess://${VMESS_CONFIG}"

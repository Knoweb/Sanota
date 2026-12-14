#!/bin/bash
set -e

echo "Starting SSL Setup..."
cd /var/www/sanota

echo "Stopping containers..."
docker-compose down

echo "Installing Certbot..."
apt-get update
apt-get install -y certbot

echo "Preparing Certbot directories and Nginx reload hook..."
mkdir -p /var/www/certbot
mkdir -p /etc/letsencrypt/renewal-hooks/deploy
printf '#!/bin/bash\ndocker exec sanota_nginx nginx -s reload || true\n' > /etc/letsencrypt/renewal-hooks/deploy/reload-nginx.sh
chmod +x /etc/letsencrypt/renewal-hooks/deploy/reload-nginx.sh

echo "Starting containers with HTTP configuration for ACME challenge..."
docker-compose up -d --force-recreate --no-build

echo "Generating/Renewing SSL Certificates via webroot (supports auto-renewal)..."
sleep 5
certbot certonly --webroot -w /var/www/certbot --cert-name sanotaglobal.com -d sanotaglobal.com -d www.sanotaglobal.com --non-interactive --agree-tos -m admin@sanotaglobal.com --keep-until-expiring

echo "Configuring Nginx for SSL..."
cp nginx/default-ssl.conf nginx/default.conf
docker exec sanota_nginx nginx -s reload
systemctl enable certbot.timer >/dev/null 2>&1 || true
systemctl start certbot.timer >/dev/null 2>&1 || true

echo "======================================"
echo "SSL Setup Complete! The site is now secure."
echo "======================================"

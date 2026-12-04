#!/bin/bash
# Boot script for the Paper Rabbit API server (Amazon Linux 2023).
# Placeholders __REGION__, __DB_HOST__ and __DOMAIN__ are filled in by create.sh.
set -euxo pipefail

# t3.micro has 1 GB of RAM: add swap so the Maven build inside Docker fits.
if [ ! -f /swapfile ]; then
  dd if=/dev/zero of=/swapfile bs=1M count=2048
  chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

dnf install -y docker git
systemctl enable --now docker

mkdir -p /opt/paper-rabbit
cat > /opt/paper-rabbit/deploy.sh <<'DEPLOY'
#!/bin/bash
# Pulls the latest code, rebuilds the API image and restarts the containers.
set -euxo pipefail
REGION=__REGION__
DB_HOST=__DB_HOST__
DOMAIN=__DOMAIN__
cd /opt/paper-rabbit
if [ -d src ]; then git -C src pull --ff-only; else git clone https://github.com/jarvis0626/Paper_Rabbit.git src; fi
docker build -t paper-rabbit-api src/backend
DB_PASSWORD=$(aws ssm get-parameter --region "$REGION" --name /paper-rabbit/db-password --with-decryption --query Parameter.Value --output text)
docker network create paper-rabbit || true
docker rm -f api caddy || true
docker run -d --name api --network paper-rabbit --restart always \
  -e SPRING_PROFILES_ACTIVE=production \
  -e DB_URL="jdbc:postgresql://${DB_HOST}:5432/paper_rabbit?sslmode=require" \
  -e DB_USERNAME=paper_rabbit \
  -e DB_PASSWORD="$DB_PASSWORD" \
  -e GRAPH_PERSISTENCE_ENABLED=false \
  -e JAVA_TOOL_OPTIONS="-Xmx400m -XX:+UseSerialGC" \
  paper-rabbit-api
# Caddy gets a free Let's Encrypt certificate for the sslip.io hostname.
docker run -d --name caddy --network paper-rabbit --restart always \
  -p 80:80 -p 443:443 -v caddy-data:/data \
  caddy:2 caddy reverse-proxy --from "$DOMAIN" --to api:8080
docker image prune -f
DEPLOY
chmod +x /opt/paper-rabbit/deploy.sh
/opt/paper-rabbit/deploy.sh

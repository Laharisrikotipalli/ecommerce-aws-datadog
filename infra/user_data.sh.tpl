#!/bin/bash
set -euxo pipefail

# Small swap so image builds fit on a t3.micro
fallocate -l 1G /swapfile
chmod 600 /swapfile
mkswap /swapfile
swapon /swapfile

dnf install -y docker git
systemctl enable --now docker

mkdir -p /usr/local/lib/docker/cli-plugins
curl -SL https://github.com/docker/compose/releases/download/v2.29.7/docker-compose-linux-x86_64 \
  -o /usr/local/lib/docker/cli-plugins/docker-compose
chmod +x /usr/local/lib/docker/cli-plugins/docker-compose

git clone --branch ${repo_branch} ${repo_url} /opt/ecommerce
cd /opt/ecommerce

cat > .env <<'ENVEOF'
DB_WRITER_HOST=${db_writer_host}
DB_READER_HOST=${db_reader_host}
DB_PORT=5432
DB_NAME=${db_name}
DB_USER=${db_user}
DB_PASSWORD=${db_password}
DD_API_KEY=${dd_api_key}
DD_SITE=${dd_site}
DD_SERVICE=ecommerce-api
DD_ENV=${dd_env}
DD_VERSION=1.0.0
DD_LOGS_ENABLED=true
ENVEOF
chmod 600 .env

docker compose -f docker-compose.cloud.yml up -d --build

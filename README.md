# Multi Proxy Stack Template

Dockerized multi-protocol proxy stack with:

- `sing-box` server
- `VLESS + Reality` on `TCP 443`
- `Hysteria2` on `UDP 443`
- `Trojan + TLS` on `TCP 8443`
- `nginx` static subscription service on `TCP 80`

## Project Layout

- `docker-compose.yml`
- `config/sing-box.template.json`
- `generate-subscriptions.sh`
- `nginx/default.conf`
- `stack.env.example`
- `scripts/bootstrap-env.sh`
- `scripts/setup.sh`
- `scripts/install-cert.sh`
- `scripts/renew-cert.sh`
- `systemd/proxy-stack-cert-renew.service`
- `systemd/proxy-stack-cert-renew.timer`

## Before Use

1. Run one setup command with your domain
2. Let the scripts generate secrets automatically
3. If no domain is provided, certificate setup is skipped

## Generate Required Values

Suggested randomizable values:

- `UUID`
- `REALITY_PRIVATE_KEY`
- `REALITY_PUBLIC_KEY`
- `SHORT_ID`
- `HY2_PASSWORD`
- `TROJAN_PASSWORD`

Examples:

```bash
uuidgen
openssl rand -hex 4
openssl rand -hex 12
```

Generate Reality keypair with sing-box:

```bash
docker run --rm ghcr.io/sagernet/sing-box:latest generate reality-keypair
```

Generate secrets automatically:

```bash
./scripts/bootstrap-env.sh
```

Or do everything from one entrypoint:

```bash
./scripts/setup.sh your-domain.example.com
```

Optional custom ACME email:

```bash
./scripts/setup.sh your-domain.example.com admin@your-domain.example.com
```

## Prepare Config

If you want to initialize only and skip domain/cert setup for now:

```bash
./scripts/setup.sh
```

## Get TLS Certificate

This project uses `acme.sh` with `tls-alpn` mode.

Requirements:

- domain A record points to your server
- `TCP 443` is reachable from the internet
- `curl`, `socat`, `docker`, `docker compose`

Issue and install the certificate:

```bash
./scripts/install-cert.sh
```

If you used `./scripts/setup.sh your-domain.example.com`, this step is already included automatically.

This script will:

1. install `acme.sh` if needed
2. stop the Docker stack temporarily
3. request a certificate for `DOMAIN`
4. write cert files to `certs/`
5. regenerate config/subscriptions
6. bring the stack back up

## Start

```bash
docker compose up -d
```

## Subscription URLs

- `http://YOUR_DOMAIN/clash.yaml`
- `http://YOUR_DOMAIN/v2rayng.txt`

## Auto Renew

Renew manually:

```bash
./scripts/renew-cert.sh
```

To enable automatic renewal on the server:

```bash
sudo mkdir -p /opt/multi-proxy-stack/systemd
sudo cp systemd/proxy-stack-cert-renew.service /etc/systemd/system/
sudo cp systemd/proxy-stack-cert-renew.timer /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now proxy-stack-cert-renew.timer
```

Check timer status:

```bash
systemctl list-timers | grep proxy-stack-cert-renew
```

## Security Notes

Do not commit:

- `stack.env`
- `certs/`
- generated `subscriptions/clash.yaml`
- generated `subscriptions/v2rayng.txt`
- generated `config/sing-box.json`

This template intentionally excludes live secrets from the repository copy.

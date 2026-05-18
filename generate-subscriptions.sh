#!/usr/bin/env bash
set -euo pipefail
cd /opt/multi-proxy-stack
set -a
source ./stack.env
set +a
export DOMAIN UUID REALITY_PRIVATE_KEY REALITY_PUBLIC_KEY SHORT_ID HY2_PASSWORD TROJAN_PASSWORD
python3 - <<'PY'
from pathlib import Path
from textwrap import dedent
import os

base = Path('/opt/multi-proxy-stack/subscriptions')
base.mkdir(parents=True, exist_ok=True)
domain = os.environ['DOMAIN']
uuid = os.environ['UUID']
pbk = os.environ['REALITY_PUBLIC_KEY']
sid = os.environ['SHORT_ID']
hy2 = os.environ['HY2_PASSWORD']
trojan = os.environ['TROJAN_PASSWORD']

clash = dedent(f'''\
mixed-port: 7890
allow-lan: false
mode: rule
log-level: info
external-controller: 127.0.0.1:9090
tun:
  enable: true
  stack: system
  auto-route: true
  auto-detect-interface: true
  dns-hijack:
    - any:53
dns:
  enable: true
  ipv6: false
  enhanced-mode: fake-ip
  fake-ip-range: 198.18.0.1/16
  default-nameserver:
    - 8.8.8.8
    - 1.1.1.1
  nameserver:
    - https://doh.pub/dns-query
    - https://1.0.0.1/dns-query
  fallback:
    - tcp://9.9.9.9:53
  fake-ip-filter:
    - "*.lan"
    - localhost
    - "*.local"
proxies:
  - name: proxy-hysteria2
    type: hysteria2
    server: {domain}
    port: 443
    password: {hy2}
    servername: {domain}
    tls: true
    alpn:
      - h3
      - h2
      - http/1.1
    skip-cert-verify: true
    up: 1000
    down: 1000
  - name: proxy-reality
    type: vless
    server: {domain}
    port: 443
    uuid: {uuid}
    tls: true
    flow: xtls-rprx-vision
    servername: www.cloudflare.com
    client-fingerprint: chrome
    reality-opts:
      public-key: {pbk}
      short-id: {sid}
  - name: proxy-trojan
    type: trojan
    client-fingerprint: chrome
    server: {domain}
    port: 8443
    password: {trojan}
    sni: {domain}
    tls: true
    alpn:
      - h2
      - http/1.1
    skip-cert-verify: true
proxy-groups:
  - name: PROXY
    type: select
    proxies:
      - Auto
      - proxy-hysteria2
      - proxy-reality
      - proxy-trojan
      - DIRECT
  - name: Auto
    type: url-test
    url: http://www.gstatic.com/generate_204
    interval: 300
    tolerance: 50
    proxies:
      - proxy-hysteria2
      - proxy-reality
      - proxy-trojan
rules:
  - GEOIP,Private,DIRECT
  - MATCH,PROXY
''')
(base / 'clash.yaml').write_text(clash)

links = [
    f'hysteria2://{hy2}@{domain}:443?sni={domain}#proxy-hysteria2',
    f'vless://{uuid}@{domain}:443?encryption=none&flow=xtls-rprx-vision&security=reality&sni=www.cloudflare.com&fp=chrome&pbk={pbk}&sid={sid}&type=tcp&headerType=none#proxy-reality',
    f'trojan://{trojan}@{domain}:8443?security=tls&sni={domain}&type=tcp#proxy-trojan',
]
(base / 'v2rayng.txt').write_text("\\n".join(links) + "\\n")

(base / 'index.html').write_text(dedent('''\
<html><body>
<h1>Proxy Stack Subscriptions</h1>
<ul>
<li><a href="/clash.yaml">Clash Subscription</a></li>
<li><a href="/v2rayng.txt">v2rayNG Subscription</a></li>
</ul>
</body></html>
'''))
PY

sed \
  -e "s/__DOMAIN__/${DOMAIN}/g" \
  -e "s/__UUID__/${UUID}/g" \
  -e "s/__REALITY_PRIVATE_KEY__/${REALITY_PRIVATE_KEY}/g" \
  -e "s/__SHORT_ID__/${SHORT_ID}/g" \
  -e "s/__HY2_PASSWORD__/${HY2_PASSWORD}/g" \
  -e "s/__TROJAN_PASSWORD__/${TROJAN_PASSWORD}/g" \
  /opt/multi-proxy-stack/config/sing-box.template.json | tee /opt/multi-proxy-stack/config/sing-box.json >/dev/null

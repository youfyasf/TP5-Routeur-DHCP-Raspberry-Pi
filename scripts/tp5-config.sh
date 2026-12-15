#!/bin/bash
# TP5 réel - Reconfiguration complète du routeur SSIR G1 sur Raspberry Pi 1 B+
# eth0 (RJ45 intégré) = côté salle / Livebox ; eth1 (adaptateur USB) = port du pont br0 (LAN)
# Lancement (dans le Pi) : sudo systemd-run --unit=tp5-config /bin/bash /home/ssir/tp5-config.sh
# Suivi            : journalctl -u tp5-config -f      (ou : tail -f /home/ssir/tp5-config.log)
# Le script tourne en arrière-plan : il va au bout même si la session SSH se coupe.

LOG=/home/ssir/tp5-config.log
exec >>"$LOG" 2>&1
etape() { echo; echo "===== $(date '+%H:%M:%S') - $* ====="; }

MAC_UBUNTU="e0:18:77:08:1e:83"   # PC Ubuntu, client du LAN (bail statique 192.168.51.50)

etape "0. Fuseau horaire et état de l'alimentation"
timedatectl set-timezone Europe/Paris
vcgencmd get_throttled

etape "1. Paquets (long sur un Pi 1 : 10 à 20 min)"
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y dnsmasq iptables tcpdump bind9-dnsutils
sync

etape "2. Bascule systemd-networkd -> NetworkManager"
echo "network: {config: disabled}" > /etc/cloud/cloud.cfg.d/99-disable-network-config.cfg
systemctl disable --now systemd-networkd.service systemd-networkd.socket systemd-networkd-wait-online.service
systemctl enable --now NetworkManager
for i in $(seq 1 60); do
    nmcli -t -f DEVICE,STATE device | grep -q '^eth0:connected' && break
    sleep 2
done
nmcli device
sync

etape "3. Connexions NetworkManager : wan-salle et pont br0"
nmcli connection modify "Wired connection 1" connection.id wan-salle connection.interface-name eth0
nmcli connection delete "Wired connection 2" 2>/dev/null || true
nmcli connection add type bridge ifname br0 con-name br0 \
    ipv4.method manual ipv4.addresses 192.168.51.1/24 ipv6.method ignore bridge.stp no
nmcli connection add type ethernet ifname eth1 slave-type bridge master br0 con-name br0-eth1
nmcli connection up br0
nmcli connection up br0-eth1
sync

etape "4. dnsmasq : DHCP et DNS du LAN"
cat > /etc/dnsmasq.d/ssir-g1.conf <<EOF
# Routeur SSIR G1 (Raspberry Pi 1 B+) - DHCP et DNS du LAN 192.168.51.0/24
# Écoute uniquement sur le LAN (br0), jamais côté salle / Livebox
interface=br0
bind-interfaces

# DNS
domain-needed
bogus-priv
no-resolv
server=1.1.1.1
server=8.8.8.8
domain=ssir.lan
local=/ssir.lan/
expand-hosts

# DHCP
dhcp-authoritative
dhcp-range=192.168.51.100,192.168.51.150,255.255.255.0,4h
dhcp-option=option:router,192.168.51.1
dhcp-option=option:dns-server,192.168.51.1
dhcp-leasefile=/var/lib/misc/dnsmasq.leases
log-dhcp

# Bail statique pour le PC Ubuntu (client du LAN)
dhcp-host=${MAC_UBUNTU},pc-ubuntu,192.168.51.50,infinite
EOF
mkdir -p /etc/systemd/system/dnsmasq.service.d
cat > /etc/systemd/system/dnsmasq.service.d/override.conf <<'EOF'
# dnsmasq ne démarre qu'une fois NetworkManager prêt et br0 créé
[Unit]
After=NetworkManager.service network-online.target
Wants=network-online.target
EOF
systemctl daemon-reload
dnsmasq --test && systemctl restart dnsmasq
sync

etape "5. Routage et NAT, avec persistance"
echo "net.ipv4.ip_forward=1" > /etc/sysctl.d/99-router.conf
sysctl -p /etc/sysctl.d/99-router.conf
cat > /usr/local/sbin/nat-ssir.sh <<'EOF'
#!/bin/bash
# Routage et NAT du routeur SSIR G1 (Raspberry Pi 1 B+)
set -e
WAN=eth0     # port RJ45 intégré, côté salle (rôle eth1 de l'énoncé)
LAN=br0      # pont LAN (eth1 = adaptateur USB)
sysctl -w net.ipv4.ip_forward=1
iptables -C FORWARD -i $LAN -o $WAN -m conntrack --ctstate NEW,ESTABLISHED,RELATED -j ACCEPT 2>/dev/null \
  || iptables -A FORWARD -i $LAN -o $WAN -m conntrack --ctstate NEW,ESTABLISHED,RELATED -j ACCEPT
iptables -C FORWARD -i $WAN -o $LAN -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT 2>/dev/null \
  || iptables -A FORWARD -i $WAN -o $LAN -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
iptables -t nat -C POSTROUTING -o $WAN -j MASQUERADE 2>/dev/null \
  || iptables -t nat -A POSTROUTING -o $WAN -j MASQUERADE
EOF
chmod +x /usr/local/sbin/nat-ssir.sh
cat > /etc/systemd/system/nat-ssir.service <<'EOF'
[Unit]
Description=NAT et routage SSIR G1
Wants=network-online.target
After=network-online.target NetworkManager.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/sbin/nat-ssir.sh

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable --now nat-ssir.service NetworkManager-wait-online.service
sync

etape "6. Contrôle d'intégrité des fichiers créés (octets nuls = corruption)"
for f in /etc/cloud/cloud.cfg.d/99-disable-network-config.cfg \
         /etc/NetworkManager/system-connections/*.nmconnection \
         /etc/dnsmasq.d/ssir-g1.conf /etc/systemd/system/dnsmasq.service.d/override.conf \
         /etc/sysctl.d/99-router.conf /usr/local/sbin/nat-ssir.sh /etc/systemd/system/nat-ssir.service; do
    if [ "$(tr -d '\000' < "$f" | wc -c)" -eq "$(wc -c < "$f")" ] && [ -s "$f" ]; then
        echo "OK        $f"
    else
        echo "CORROMPU  $f"
    fi
done

etape "7. Bilan"
systemctl is-active NetworkManager dnsmasq nat-ssir
systemctl is-enabled NetworkManager systemd-networkd
ip -br a
iptables -L FORWARD -n -v
iptables -t nat -L POSTROUTING -n -v
vcgencmd get_throttled
echo "===== TERMINÉ ====="

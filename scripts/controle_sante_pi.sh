#!/bin/bash
# TP5 réel - Contrôle de santé du Raspberry Pi (alimentation, carte SD, services du routeur)
# throttled=0x0 : aucune baisse de tension ; bit 0 (…1) = sous-tension EN COURS ;
# bit 16 (0x10000) = sous-tension survenue depuis le démarrage.
echo "== Alimentation";       vcgencmd get_throttled; vcgencmd measure_temp
dmesg | grep -iE "voltage" | tail -n 3
echo "== Carte SD (erreurs EXT4 depuis le démarrage)"; dmesg | grep -ciE "ext4.*error"
echo "== Services";          systemctl is-active NetworkManager dnsmasq nat-ssir
echo "== Interfaces";        ip -br a
echo "== Pont";              bridge link
echo "== NAT";               sudo iptables -t nat -L POSTROUTING -n -v
echo "== Baux DHCP";         cat /var/lib/misc/dnsmasq.leases

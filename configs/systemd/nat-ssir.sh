#!/bin/bash
# /usr/local/sbin/nat-ssir.sh
# Routage et NAT du routeur SSIR G1 (Raspberry Pi 1 B+), lancé au démarrage par nat-ssir.service
set -e
WAN=eth0     # port RJ45 intégré, côté salle (rôle eth1 de l'énoncé)
LAN=br0      # pont LAN (eth1 = adaptateur USB)
sysctl -w net.ipv4.ip_forward=1
# "-C ... ||" : la règle n'est ajoutée que si elle n'existe pas déjà (pas de doublon)
iptables -C FORWARD -i $LAN -o $WAN -m conntrack --ctstate NEW,ESTABLISHED,RELATED -j ACCEPT 2>/dev/null \
  || iptables -A FORWARD -i $LAN -o $WAN -m conntrack --ctstate NEW,ESTABLISHED,RELATED -j ACCEPT
iptables -C FORWARD -i $WAN -o $LAN -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT 2>/dev/null \
  || iptables -A FORWARD -i $WAN -o $LAN -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
iptables -t nat -C POSTROUTING -o $WAN -j MASQUERADE 2>/dev/null \
  || iptables -t nat -A POSTROUTING -o $WAN -j MASQUERADE

#!/bin/bash
# TP5 réel - Connexions NetworkManager du Raspberry Pi 1 B+ (rpi-ssir)
# eth0 = port RJ45 intégré, côté salle ; eth1 = adaptateur USB DA300 (RTL8153), côté LAN.
# Les noms sont inversés par rapport à l'énoncé : les connexions sont nommées selon leur rôle.

# 1. Côté salle : la connexion automatique est renommée (modification à chaud, sans couper SSH)
sudo nmcli connection modify "Wired connection 1" connection.id wan-salle connection.interface-name eth0

# 2. Suppression de la connexion automatique d'eth1 : eth1 doit appartenir à br0
sudo nmcli connection delete "Wired connection 2"

# 3. Pont LAN br0 : passerelle 192.168.51.1/24, STP désactivé (un seul port)
sudo nmcli connection add type bridge ifname br0 con-name br0 \
  ipv4.method manual ipv4.addresses 192.168.51.1/24 ipv6.method ignore bridge.stp no

# 4. eth1 (adaptateur USB) devient un port du pont
sudo nmcli connection add type ethernet ifname eth1 slave-type bridge master br0 con-name br0-eth1

# 5. Activation
sudo nmcli connection up br0
sudo nmcli connection up br0-eth1

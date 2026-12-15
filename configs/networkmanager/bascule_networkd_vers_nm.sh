#!/bin/bash
# TP5 réel - L'image Raspberry Pi OS Lite (Trixie) configure le réseau par cloud-init + systemd-networkd.
# Le TP utilise NetworkManager : on empêche cloud-init de reconfigurer le réseau, puis on bascule.
# Lancé en arrière-plan (systemd-run) : la bascule va au bout même si la session SSH se coupe.
echo "network: {config: disabled}" | sudo tee /etc/cloud/cloud.cfg.d/99-disable-network-config.cfg
sudo systemd-run --unit=bascule-nm /bin/bash -c 'systemctl disable --now systemd-networkd.service systemd-networkd.socket systemd-networkd-wait-online.service; systemctl enable --now NetworkManager'

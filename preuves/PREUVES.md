# Index des preuves - TP5 sur Raspberry Pi réel

Toutes les preuves ont été produites le 15 décembre 2026. Elles proviennent du Raspberry Pi `rpi-ssir`, du PC Ubuntu (client du LAN) et du PC Windows (WSL et PowerShell).

Confidentialité :

- le préfixe IPv6 public de la box est masqué (`2a01:cb19:xxxx:xxxx`), dans les journaux comme sur la capture C21 ;
- aucun mot de passe ni aucune clé privée ne figure dans le dépôt.

## Journaux

| Réf. | Fichier | Contenu |
|---|---|---|
| J01 | [`01_premier_acces_et_inventaire.txt`](journaux/01_premier_acces_et_inventaire.txt) | Ping et SSH ; `lsusb` (DA300, RTL8153) ; `eth1` ; câble détecté (`carrier=1`) |
| J02 | [`02_bascule_networkmanager.txt`](journaux/02_bascule_networkmanager.txt) | cloud-init + systemd-networkd d'origine ; bascule vers NetworkManager |
| J03 | [`03_pont_br0.txt`](journaux/03_pont_br0.txt) | Création de `wan-salle`, `br0` et `br0-eth1` ; `bridge link` |
| J04 | [`04_dnsmasq_bail_dhcp.txt`](journaux/04_dnsmasq_bail_dhcp.txt) | dnsmasq limité au LAN ; bail 192.168.51.50 (DHCPOFFER, puis DHCPACK) ; route du client |
| J05 | [`05_routage_nat_et_tests.txt`](journaux/05_routage_nat_et_tests.txt) | Règles FORWARD et MASQUERADE ; pings ; `tracepath` Pi → box |
| J06 | [`06_incident_redemarrage_fichiers_corrompus.txt`](journaux/06_incident_redemarrage_fichiers_corrompus.txt) | Échec du premier redémarrage : fichiers à octets nuls, `dpkg` corrompu |
| J07 | [`07_diagnostic_alimentation_et_carte.txt`](journaux/07_diagnostic_alimentation_et_carte.txt) | `get_throttled` ; `dmesg` de l'ancienne carte (« APPSD », erreurs EXT4) ; image neuve en échec ; `f3probe` « damaged » |
| J08 | [`08_reinstallation_carte_neuve.txt`](journaux/08_reinstallation_carte_neuve.txt) | Carte neuve : journal de `tp5-config.sh` (9 fichiers OK) ; test du client |
| J09 | [`09_persistance_redemarrage.txt`](journaux/09_persistance_redemarrage.txt) | Redémarrage : services actifs, `br0`, NAT, 0 erreur EXT4 ; client OK |

## Captures

| Réf. | Fichier | Contenu |
|---|---|---|
| C01 | [`01_materiel_raspberry_pi_1_b_plus.jpg`](captures/01_materiel_raspberry_pi_1_b_plus.jpg) | Raspberry Pi 1 Model B+ et sa boîte |
| C02 | [`02_materiel_caracteristiques_boite.jpg`](captures/02_materiel_caracteristiques_boite.jpg) | Caractéristiques (BCM2835 700 MHz, 512 Mo) |
| C03 | [`03_alimentation_chargeur_usb_c.png`](captures/03_alimentation_chargeur_usb_c.png) | Chargeur USB-C utilisé après l'incident |
| C04 | [`04_alimentation_sortie_5v_2a4.png`](captures/04_alimentation_sortie_5v_2a4.png) | Sortie par défaut 5,2 V / 2,4 A |
| C10 | [`10_client_ubuntu_interfaces_mac.png`](captures/10_client_ubuntu_interfaces_mac.png) | PC Ubuntu : `enp0s25` et son adresse MAC (bail statique), Wi-Fi coupé |
| C11 | [`11_client_ubuntu_bail_dhcp_192.168.51.50.png`](captures/11_client_ubuntu_bail_dhcp_192.168.51.50.png) | PC Ubuntu : adresse 192.168.51.50 reçue du Pi |
| C12 | [`12_client_ubuntu_route_par_defaut.png`](captures/12_client_ubuntu_route_par_defaut.png) | PC Ubuntu : `default via 192.168.51.1` |
| C20 | [`20_incident_demarrage_erreurs_ext4.png`](captures/20_incident_demarrage_erreurs_ext4.png) | Carte défectueuse : erreur EXT4 et services en échec au démarrage |
| C21 | [`21_carte_neuve_console_premier_login.png`](captures/21_carte_neuve_console_premier_login.png) | Carte neuve : première connexion à la console, avant l'activation de SSH |

## Fichier brut

| Fichier | Contenu |
|---|---|
| [`fichiers-bruts/tp5-config.log`](fichiers-bruts/tp5-config.log) | Journal complet de `scripts/tp5-config.sh` sur la carte neuve (12:04 à 12:10) : installation des paquets, bascule, `br0`, dnsmasq, NAT, contrôle d'intégrité, bilan |


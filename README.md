# TP5 - Routeur DHCP/DNS sur Raspberry Pi réel

**Auteur :** Youcef Yousfi - STRI 5A, UPSSITECH
**Enseignant :** Fabrice Crasnier
**version sur matériel réel, réalisée après la version virtualisé :** [TP5-Routeur-DHCP-Debian](https://github.com/youfyasf/TP5-Routeur-DHCP-Debian)

## Sommaire

1. [Contexte](#1-contexte)
2. [Matériel utilisé](#2-matériel-utilisé)
3. [Schéma de connexion et plan d'adressage](#3-schéma-de-connexion-et-plan-dadressage)
4. [Différences avec la version virtuelle](#4-différences-avec-la-version-virtuelle)
5. [Mise en œuvre](#5-mise-en-œuvre)
6. [Procès-verbal des tests](#6-procès-verbal-des-tests)
7. [Incident : alimentation et carte micro SD](#7-incident--alimentation-et-carte-micro-sd)
8. [Limites et pistes d'amélioration](#8-limites-et-pistes-damélioration)
9. [Contenu du dépôt](#9-contenu-du-dépôt)

---

## 1. Contexte

Ce dépôt complète le **TP5 réalisé en environnement virtualisé** ([TP5-Routeur-DHCP-Debian](https://github.com/youfyasf/TP5-Routeur-DHCP-Debian)). Cette version sur matériel réel, a été réalisée après la version virtualisé.

Grâce à un ami, j'ai pu récupérer **le mardi 15 décembre**, la veille de la clôture des dépôts, un nano-ordinateur **Raspberry Pi 1 Model B+** : processeur 700 MHz, 512 Mo de RAM, un seul port RJ45 et pas de Wi-Fi. J'en ai profité pour **transposer le TP5 sur du matériel réel**, en reprenant les configurations validées en virtuel :

- le pont `br0` ;
- dnsmasq ;
- le routage et le NAT ;
- la persistance avec systemd.

Ce passage sur le matériel concerne **uniquement le TP5**. Les **TP6 et TP7 restent en version virtualisée**, car une seule carte Raspberry Pi ne suffit pas. Il faudrait au minimum un routeur, un reverse proxy, un serveur Web et un NAS, et un Pi 1 de 512 Mo ne peut pas héberger WordPress et Nextcloud en plus du routage.

## 2. Matériel utilisé

| Élément de l'énoncé | Matériel réel |
|---|---|
| Raspberry Pi routeur | Raspberry Pi 1 Model B+ (512 Mo), **Raspberry Pi OS Lite 32 bits** (Debian 13 « Trixie », noyau 6.18 `armv6l`) |
| `eth1` (côté salle) | Port RJ45 intégré du Pi, nommé `eth0`, relié à la Livebox, adresse 192.168.1.31 |
| `eth0` (côté LAN), port de `br0` | Adaptateur USB → RJ45 **Dell DA300** (puce Realtek RTL8153), nommé `eth1` |
| PC étudiant du LAN | PC Ubuntu (prise RJ45 intégrée `enp0s25`), bail statique 192.168.51.50, **Wi-Fi coupé** pendant les tests |
| Poste d'administration | PC Windows 11 en Wi-Fi, avec WSL et SSH par clé |
| Réseau de la salle | Réseau de ma box Internet (192.168.1.0/24) |
| Alimentation | Chargeur USB-C 5,2 V / 2,4 A, câble USB-C vers micro-USB (captures 03, 04) |
| Carte micro SD | 32 Go SDHC de marque, en remplacement d'une carte défectueuse (section 7) |
| Point d'accès Wi-Fi (hostapd) | **Non réalisé** : le Pi 1 n'a pas de Wi-Fi, et je n'avais pas de clé USB compatible avec le mode point d'accès |

> ⚠️ Les noms des interfaces sont **inversés** par rapport à l'énoncé : sur ce Pi, le port intégré s'appelle `eth0` mais il est côté salle. Les connexions NetworkManager sont donc nommées d'après leur rôle (`wan-salle`, `br0-eth1`).

## 3. Schéma de connexion et plan d'adressage

```text
                    Internet
                        │
              Livebox 192.168.1.1  (réseau « salle »)
               │ RJ45                      ┊ Wi-Fi
               ▼                           ┊
   ┌─────────────────────────────┐   PC Windows 11 (192.168.1.11)
   │ Raspberry Pi 1 B+ rpi-ssir  │   administration : WSL → ssh ssir@192.168.1.31
   │ eth0 (intégré) 192.168.1.31 │
   │   routage + NAT (MASQUERADE)│
   │ br0 192.168.51.1/24         │
   │   dnsmasq : DHCP + DNS      │
   │ eth1 = adaptateur USB DA300 │
   └──────────────┬──────────────┘
                  │ RJ45
                  ▼
        PC Ubuntu (enp0s25) 192.168.51.50
        client du LAN SSIR G1 → Internet via le Pi
```

| Équipement | Interface | Adresse | Obtention |
|---|---|---|---|
| Livebox | LAN | 192.168.1.1/24 | Fixe |
| Raspberry Pi `rpi-ssir` | `eth0` (côté salle) | 192.168.1.31/24 | DHCP de la Livebox |
| Raspberry Pi `rpi-ssir` | `br0` (port `eth1`) | 192.168.51.1/24 | Statique (NetworkManager) |
| PC Ubuntu | `enp0s25` | 192.168.51.50/24 | Bail statique dnsmasq |
| Clients dynamiques | - | 192.168.51.100 à .150 | Plage DHCP, bail de 4 h |
| PC Windows | Wi-Fi | 192.168.1.11/24 | DHCP de la Livebox |

## 4. Différences avec la version virtuelle

| Point | TP5 virtuel | TP5 réel |
|---|---|---|
| Plateforme | VM Debian 13 (x86-64, 1 Go) | Raspberry Pi 1 B+, Raspberry Pi OS Lite 32 bits (ARMv6, 512 Mo) |
| Installation | Debian netinst, puis clonage | Image écrite par Raspberry Pi Imager |
| Gestionnaire réseau d'origine | ifupdown (`/etc/network/interfaces`) | **cloud-init + systemd-networkd** : bascule nécessaire vers NetworkManager |
| Interface côté salle | `enp0s3` (accès par pont) | `eth0` (port intégré) |
| Interface côté LAN | `enp0s8` (réseau interne `lan-ssir`) | `eth1` (adaptateur USB) |
| Client du LAN | VM `client-ssir` | PC Ubuntu réel, relié par câble |
| Retour arrière | Instantanés VirtualBox | Aucun : **script de reconfiguration** complet (`tp5-config.sh`) |
| Risques matériels | Aucun | **Alimentation et carte SD** (section 7) |
| Configuration dnsmasq, NAT, systemd | - | **Identique**, seuls les noms d'interfaces changent |

## 5. Mise en œuvre

Toute la configuration est regroupée dans le script [`scripts/tp5-config.sh`](scripts/tp5-config.sh). Il est lancé **en arrière-plan**, pour aller au bout même si la session SSH se coupe pendant la bascule réseau :

```bash
sudo systemd-run --unit=tp5-config /bin/bash /home/ssir/tp5-config.sh
tail -f ~/tp5-config.log
```

Sur la carte neuve, il a tout reconfiguré **en 6 minutes**. Les étapes, détaillées ci-dessous, avaient d'abord été faites une à une.

| Étape | Action | Fichier |
|---|---|---|
| 1 | Paquets : `dnsmasq`, `iptables`, `tcpdump`, `bind9-dnsutils` (`iptables` utilise le backend nf_tables) | - |
| 2 | **Bascule systemd-networkd → NetworkManager** : on désactive la configuration réseau de cloud-init, puis on change de gestionnaire | [`bascule_networkd_vers_nm.sh`](configs/networkmanager/bascule_networkd_vers_nm.sh), [`99-disable-network-config.cfg`](configs/cloud-init/99-disable-network-config.cfg) |
| 3 | Connexion `wan-salle` (eth0), pont `br0` 192.168.51.1/24 avec `eth1` comme port | [`connexions_nmcli.sh`](configs/networkmanager/connexions_nmcli.sh) |
| 4 | dnsmasq sur `br0` uniquement : DHCP, DNS, bail statique du PC Ubuntu ; démarrage après NetworkManager | [`ssir-g1.conf`](configs/dnsmasq/ssir-g1.conf), [`dnsmasq-override.conf`](configs/systemd/dnsmasq-override.conf) |
| 5 | `ip_forward`, règles FORWARD et MASQUERADE sur `eth0`, appliquées au démarrage par un service systemd | [`99-router.conf`](configs/sysctl/99-router.conf), [`nat-ssir.sh`](configs/systemd/nat-ssir.sh), [`nat-ssir.service`](configs/systemd/nat-ssir.service) |
| 6 | Contrôle d'intégrité : aucun fichier créé ne contient d'octets nuls (leçon de la section 7) | intégré au script |
| 7 | Bilan : services, interfaces, règles, état de l'alimentation | [`controle_sante_pi.sh`](scripts/controle_sante_pi.sh) |

## 6. Procès-verbal des tests

| Test | Commande | Résultat | Preuve |
|---|---|---|---|
| Adaptateur USB reconnu | `lsusb`, `ip -br a` | RTL8153 → `eth1` ✅ | J01 |
| Câble vers le PC Ubuntu | `cat /sys/class/net/eth1/carrier` | `1` ✅ | J01 |
| Bascule vers NetworkManager | `systemctl is-active` | NM `active`, networkd `inactive` ✅ | J02 |
| Pont `br0` | `nmcli device`, `bridge link` | `br0` 192.168.51.1, `eth1` « forwarding » ✅ | J03 |
| dnsmasq côté LAN uniquement | `ss -lunp` | 53 sur 192.168.51.1 et localhost, **pas sur 192.168.1.31** ✅ | J04 |
| Bail DHCP du client | baux et journal dnsmasq | **DHCPOFFER, puis DHCPACK(br0)** 192.168.51.50 ✅ | J04, C11 |
| Passerelle du client | `ip route` (Ubuntu) | `default via 192.168.51.1` ✅ | J04, C12 |
| Accès au Pi, à Internet, résolution DNS | `ping 192.168.51.1`, `8.8.8.8`, `deb.debian.org` | 0 % de perte ✅ | J05 |
| Chemin réellement suivi | `tracepath -n -m 3 8.8.8.8` | **192.168.51.1 (Pi) → 192.168.1.1 (box)** ✅ | J05, J08 |
| NAT en place | `iptables -t nat -L POSTROUTING -v` | MASQUERADE sur `eth0`, compteurs non nuls ✅ | J05 |
| Intégrité des fichiers (carte neuve) | contrôle du script | 9 fichiers **OK** ✅ | J08, [`tp5-config.log`](preuves/fichiers-bruts/tp5-config.log) |
| **Persistance après redémarrage** | `reboot`, puis services, `br0`, NAT | `active` ×3, `br0` présent, MASQUERADE ✅ | J09 |
| Client après redémarrage | `ping deb.debian.org` (Ubuntu, 12:27) | 0 % de perte ✅ | J09 |
| Santé de la carte | `dmesg \| grep -ci "ext4.*error"` | `0` ✅ | J08, J09 |
| Point d'accès Wi-Fi | - | Non réalisé (pas de matériel Wi-Fi) | - |

## 7. Incident : alimentation et carte micro SD

C'est le principal apport du passage sur le matériel : un problème **impossible à rencontrer en virtuel**.

### Chronologie

1. **Premier démarrage** : la LED rouge du Pi clignote, signe d'une **tension insuffisante**. Changer de câble améliore la situation, mais `vcgencmd get_throttled` indique `0x50000`, c'est-à-dire qu'une sous-tension est survenue depuis le démarrage.
2. **Configuration des étapes 1 à 5** : tout fonctionne. Le client obtient son bail et accède à Internet à travers le Pi (J01 à J05).
3. **Premier test de redémarrage, en échec** : `br0` n'existe plus et dnsmasq est arrêté (J06). Le journal de NetworkManager montre que les **fichiers de connexion ont la bonne taille, mais un contenu d'octets nuls**.
4. **Recherche de l'étendue des dégâts** : `dmesg` montre déjà des **erreurs EXT4** (« bad block bitmap checksum ») sur une carte identifiée « **APPSD** », un nom générique sans marque (J07). D'autres fichiers écrits dans la même période (08:43 à 09:05) sont corrompus. Ce sont ceux de cloud-init, de dnsmasq, puis la **base de paquets elle-même** (`dpkg`, `apt`). La réparation est abandonnée : chaque correction révélait un nouveau fichier corrompu.
5. **Nouveau chargeur** (USB-C 5,2 V / 2,4 A) : il ne reste qu'une sous-tension brève au démarrage (`dmesg` : « Undervoltage detected », puis « Voltage normalised » 2 s plus tard). C'est vraisemblablement le pic de consommation de l'adaptateur USB.
6. **Image neuve sur la même carte** : **erreur EXT4 dès le premier démarrage**, et services en échec (capture C20). Une alimentation faible ne suffit pas à l'expliquer.
7. **Test de la carte avec `f3probe`** : *« Bad news: the device is damaged, usable size: 0 »*. **La carte est défectueuse** (J07).
8. **Carte neuve** : réécriture, création du compte à la console (les réglages d'Imager n'avaient pas été appliqués), script de reconfiguration, aucune erreur EXT4, puis **persistance validée** (J08, J09).

### Explication

Linux enregistre d'abord le **nom et la taille** d'un fichier, puis envoie son **contenu** à la carte quelques secondes plus tard. Si la carte écrit mal, parce qu'elle est défectueuse ou qu'elle manque de tension à ce moment-là, le fichier existe avec la bonne taille, mais **son contenu est perdu**. C'est exactement ce qui a été observé. La cause principale est la **carte**, et l'**alimentation** a aggravé le problème.

### Ce que j'en retiens

- Vérifier l'alimentation avec `vcgencmd get_throttled`. Un code se terminant par `…0` signifie qu'il n'y a pas de sous-tension en cours.
- Tester toute carte d'origine douteuse avec `f3probe` **avant** de l'utiliser.
- Éteindre avec `sudo poweroff`, ne jamais débrancher à chaud, et lancer `sync` après une configuration importante.
- Sans instantanés, la meilleure protection est un **script de reconfiguration** : il a permis de tout refaire en 6 minutes.
- **La fiabilité d'un routeur dépend aussi de son matériel** (alimentation, stockage), ce que la virtualisation masque complètement.

## 8. Limites et pistes d'amélioration

- **Point d'accès Wi-Fi non réalisé** : il faudrait une clé Wi-Fi USB compatible avec le mode point d'accès (puce RT5370, par exemple). La configuration `hostapd` est prête dans le [dépôt virtuel](https://github.com/youfyasf/TP5-Routeur-DHCP-Debian), avec `bridge=br0`.
- **Politique FORWARD en ACCEPT**, comme dans la version virtuelle. Les règles documentent les flux, mais un passage en `DROP` (fait au TP6) serait plus sûr.
- **SSH** : l'accès par clé est en place, mais l'authentification par mot de passe reste active. Le TP7 montre comment la désactiver.
- **Sous-tension brève au démarrage**, due à l'adaptateur DA300, qui intègre un hub USB. Un adaptateur USB → RJ45 simple, ou un hub alimenté, la supprimerait.
- **Adresse du Pi côté salle** obtenue par DHCP. Une réservation dans la Livebox la rendrait fixe.

## 9. Contenu du dépôt

```text
.
├── README.md                                  ce document
├── configs/
│   ├── cloud-init/99-disable-network-config.cfg   cloud-init ne gère plus le réseau
│   ├── networkmanager/
│   │   ├── bascule_networkd_vers_nm.sh             bascule systemd-networkd -> NetworkManager
│   │   └── connexions_nmcli.sh                     wan-salle, br0, br0-eth1
│   ├── dnsmasq/ssir-g1.conf                        DHCP et DNS du LAN
│   ├── sysctl/99-router.conf                       ip_forward
│   └── systemd/
│       ├── dnsmasq-override.conf                   dnsmasq après NetworkManager
│       ├── nat-ssir.sh                             routage et NAT
│       └── nat-ssir.service                        application au démarrage
├── scripts/
│   ├── tp5-config.sh                               reconfiguration complète, avec contrôle d'intégrité
│   └── controle_sante_pi.sh                        alimentation, carte SD, services
└── preuves/
    ├── PREUVES.md                                  index des preuves
    ├── journaux/                                   sorties de commandes (J01 à J09)
    ├── captures/                                   photos et captures d'écran
    └── fichiers-bruts/tp5-config.log               journal complet du script sur la carte neuve
```

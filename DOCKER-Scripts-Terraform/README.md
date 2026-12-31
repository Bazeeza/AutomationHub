# DOCKER-Scripts-Terraform

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.en.md)

> [!NOTE]
> **EN —** Placeholder folder: it contains no script yet. In the current project, Docker and the Vaultwarden container are installed by the EC2 `user_data` script in [`main.tf`](../AWS-Scripts-Terraform/Scripts-Déploiement-Vaultwarden/main.tf), not by a separate Terraform configuration.
>
> **FR —** Dossier réservé : il ne contient encore aucun script. Dans le projet actuel, Docker et le conteneur Vaultwarden sont installés par le script `user_data` de l'instance EC2 dans [`main.tf`](../AWS-Scripts-Terraform/Scripts-Déploiement-Vaultwarden/main.tf), et non par une configuration Terraform séparée.

| Élément | Contenu |
|---|---|
| **Technologies** | Docker (`docker.io`), Caddy, Vaultwarden, installés par le `user_data` de `main.tf` |
| **Contenu** | `README.md` et `README.en.md` seulement |
| **Statut** | Réservé |
| **Lire en premier** | [`main.tf`](../AWS-Scripts-Terraform/Scripts-Déploiement-Vaultwarden/main.tf), bloc `user_data_base64` |

> [!NOTE]
> **Points clés**
>
> - Aucun script ici : Docker et le conteneur Vaultwarden sont installés par le `user_data` de l'instance EC2.
> - Le conteneur `vaultwarden` publie le port 8000 sur `127.0.0.1` seulement : seul Caddy, sur la même machine, le joint.
> - Les données persistent dans `/bw-data` sur l'hôte, monté dans le conteneur sur `/data/`.
> - L'image est fixée par la variable `vaultwarden_image` (version épinglée, jamais `:latest`).

## Où se fait le déploiement Docker aujourd'hui

Le script `user_data` exécuté au premier démarrage de l'instance :

| Étape | Commande principale (extrait de `main.tf`) |
|---|---|
| Installer Docker | `apt install -y docker.io` puis `systemctl enable --now docker` |
| Créer le dossier persistant | `mkdir -p /bw-data` |
| Lancer Vaultwarden | `docker run -d --name vaultwarden --restart unless-stopped -v /bw-data/:/data/ -e ROCKET_PORT=8000 -e DOMAIN=https://${var.domain_name} -e SIGNUPS_ALLOWED=${var.signups_allowed} -p 127.0.0.1:8000:8000 ${var.vaultwarden_image}` |
| Publier en HTTPS | Caddy, `reverse_proxy localhost:8000` sur `var.domain_name` |

Le port 8000 n'est publié que sur `127.0.0.1` : le conteneur n'est joignable que par Caddy, sur la même machine. `--restart unless-stopped` relance le conteneur après un redémarrage de l'instance. L'image est fixée par la variable `vaultwarden_image` (version épinglée, jamais `:latest`).

Il n'y a donc **rien à lancer dans ce dossier** : un seul `terraform apply` dans `Scripts-Déploiement-Vaultwarden` crée l'infrastructure et démarre le conteneur.

Pour changer la version du conteneur sur un serveur qui existe déjà, un nouvel `apply` ne suffit pas : suivez [Exploiter le serveur Vaultwarden](../AWS-Scripts-Terraform/Scripts-Déploiement-Vaultwarden/OPERATIONS.md#mettre-à-jour-vaultwarden-ou-fermer-les-inscriptions).

## Schéma des services Docker

Services démarrés par le `user_data` de [`main.tf`](../AWS-Scripts-Terraform/Scripts-Déploiement-Vaultwarden/main.tf) sur l'instance EC2 :

```mermaid
flowchart LR
    user["Client Bitwarden ou navigateur"]
    subgraph ec2["Instance EC2 Ubuntu 22.04"]
        caddy["Caddy : port 80 redirigé vers HTTPS, 443 sur var.domain_name"]
        subgraph dockerd["Docker (docker.io)"]
            vw["Conteneur vaultwarden : var.vaultwarden_image, ROCKET_PORT=8000, --restart unless-stopped"]
        end
        vol["/bw-data sur l'hôte"]
    end

    user -->|"HTTP 80, HTTPS 443"| caddy
    caddy -->|"reverse_proxy localhost:8000 (publié sur 127.0.0.1)"| vw
    vw -->|"-v /bw-data/:/data/"| vol

    classDef ext fill:#070d1c,stroke:#2b9dff,color:#e6edf3
    classDef net fill:#070d1c,stroke:#3fe0a0,color:#e6edf3
    classDef app fill:#070d1c,stroke:#c792ea,color:#e6edf3
    class user ext
    class vol net
    class caddy,vw app
```

## Structure du dossier

```text
DOCKER-Scripts-Terraform/
├── README.md
└── README.en.md
```

---

[← Précédent : Scripts-Déploiement-MMA](../AWS-Scripts-Terraform/Scripts-Déploiement-MMA/README.md) · [Sommaire](../README.md)

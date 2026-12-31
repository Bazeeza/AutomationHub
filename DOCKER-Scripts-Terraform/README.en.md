# DOCKER-Scripts-Terraform

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.en.md)

> [!NOTE]
> **EN —** Placeholder folder: it contains no script yet. In the current project, Docker and the Vaultwarden container are installed by the EC2 `user_data` script in [`main.tf`](../AWS-Scripts-Terraform/Scripts-Déploiement-Vaultwarden/main.tf), not by a separate Terraform configuration.
>
> **FR —** Dossier réservé : il ne contient encore aucun script. Dans le projet actuel, Docker et le conteneur Vaultwarden sont installés par le script `user_data` de l'instance EC2 dans [`main.tf`](../AWS-Scripts-Terraform/Scripts-Déploiement-Vaultwarden/main.tf), et non par une configuration Terraform séparée.

| Item | Details |
|---|---|
| **Technologies** | Docker (`docker.io`), Caddy, Vaultwarden, installed by the `user_data` of `main.tf` |
| **Contents** | `README.md` and `README.en.md` only |
| **Status** | Reserved |
| **Start here** | [`main.tf`](../AWS-Scripts-Terraform/Scripts-Déploiement-Vaultwarden/main.tf), `user_data_base64` block |

> [!NOTE]
> **Key points**
>
> - No script here: Docker and the Vaultwarden container are installed by the `user_data` of the EC2 instance.
> - The `vaultwarden` container publishes port 8000 on `127.0.0.1` only: only Caddy, on the same machine, reaches it.
> - Data persists in `/bw-data` on the host, mounted in the container on `/data/`.
> - The image is set by the `vaultwarden_image` variable (pinned version, never `:latest`).

## Where the Docker deployment happens today

The `user_data` script run at the first boot of the instance:

| Step | Main command (excerpt from `main.tf`) |
|---|---|
| Install Docker | `apt install -y docker.io` then `systemctl enable --now docker` |
| Create the persistent folder | `mkdir -p /bw-data` |
| Start Vaultwarden | `docker run -d --name vaultwarden --restart unless-stopped -v /bw-data/:/data/ -e ROCKET_PORT=8000 -e DOMAIN=https://${var.domain_name} -e SIGNUPS_ALLOWED=${var.signups_allowed} -p 127.0.0.1:8000:8000 ${var.vaultwarden_image}` |
| Publish over HTTPS | Caddy, `reverse_proxy localhost:8000` on `var.domain_name` |

Port 8000 is only published on `127.0.0.1`: the container can only be reached by Caddy, on the same machine. `--restart unless-stopped` restarts the container after a reboot of the instance. The image is set by the `vaultwarden_image` variable (pinned version, never `:latest`).

There is therefore **nothing to run in this folder**: a single `terraform apply` in `Scripts-Déploiement-Vaultwarden` creates the infrastructure and starts the container.

To change the container version on a server that already exists, another `apply` is not enough: follow [Operating the Vaultwarden server](../AWS-Scripts-Terraform/Scripts-Déploiement-Vaultwarden/OPERATIONS.en.md#update-vaultwarden-or-close-registration).

## Docker services diagram

Services started by the `user_data` of [`main.tf`](../AWS-Scripts-Terraform/Scripts-Déploiement-Vaultwarden/main.tf) on the EC2 instance:

```mermaid
flowchart LR
    user["Bitwarden client or browser"]
    subgraph ec2["EC2 instance Ubuntu 22.04"]
        caddy["Caddy: port 80 redirected to HTTPS, 443 on var.domain_name"]
        subgraph dockerd["Docker (docker.io)"]
            vw["vaultwarden container: var.vaultwarden_image, ROCKET_PORT=8000, --restart unless-stopped"]
        end
        vol["/bw-data on the host"]
    end

    user -->|"HTTP 80, HTTPS 443"| caddy
    caddy -->|"reverse_proxy localhost:8000 (published on 127.0.0.1)"| vw
    vw -->|"-v /bw-data/:/data/"| vol

    classDef ext fill:#070d1c,stroke:#2b9dff,color:#e6edf3
    classDef net fill:#070d1c,stroke:#3fe0a0,color:#e6edf3
    classDef app fill:#070d1c,stroke:#c792ea,color:#e6edf3
    class user ext
    class vol net
    class caddy,vw app
```

## Folder structure

```text
DOCKER-Scripts-Terraform/
├── README.md
└── README.en.md
```

---

[← Previous: Scripts-Déploiement-MMA](../AWS-Scripts-Terraform/Scripts-Déploiement-MMA/README.en.md) · [Contents](../README.en.md)

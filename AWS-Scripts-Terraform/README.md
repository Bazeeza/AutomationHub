# AWS-Scripts-Terraform

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.en.md)

> **EN —** Terraform configurations for AWS. Each sub-folder is an independent Terraform root module: run `terraform init`, `plan` and `apply` inside the sub-folder, not here.
>
> **FR —** Configurations Terraform pour AWS. Chaque sous-dossier est un module racine indépendant : les commandes `terraform init`, `plan` et `apply` se lancent dans le sous-dossier, pas ici.

| Élément | Contenu |
|---|---|
| **Objectif** | Regrouper les configurations Terraform pour AWS, un module racine indépendant par sous-dossier |
| **Technologies** | Terraform (>= 1.0), fournisseur `hashicorp/aws` (~> 5.0), AWS (VPC, EC2, Elastic IP, groupe de sécurité), Docker, Caddy |
| **Niveau** | Intermédiaire |
| **Contenu** | Un module fonctionnel (`Scripts-Déploiement-Vaultwarden/`) et un dossier réservé (`Scripts-Déploiement-MMA/`) |
| **Statut** | `Scripts-Déploiement-Vaultwarden/` : fonctionnel ; `Scripts-Déploiement-MMA/` : réservé |
| **Lire en premier** | [Guide Vaultwarden](Scripts-Déploiement-Vaultwarden/README.md) |

> [!NOTE]
> **Points clés**
>
> - Chaque sous-dossier est un module racine indépendant : `terraform init`, `plan` et `apply` se lancent dans le sous-dossier, pas ici.
> - `Scripts-Déploiement-Vaultwarden/` crée un VPC, un sous-réseau public, un groupe de sécurité, une instance EC2 Ubuntu et une Elastic IP, puis installe Docker, Vaultwarden et Caddy par `user_data`.
> - `Scripts-Déploiement-MMA/` ne contient que son README.
> - Les valeurs réelles vont dans `terraform.tfvars`, exclu du dépôt ; seul `terraform.tfvars.example` est publié.

| Sous-dossier | Contenu | État |
|---|---|---|
| [`Scripts-Déploiement-Vaultwarden/`](Scripts-Déploiement-Vaultwarden/) | VPC, sous-réseau public, groupe de sécurité, EC2 Ubuntu, Elastic IP ; installation de Docker, Vaultwarden et Caddy par `user_data` ; guide pas à pas du TP | Fonctionnel |
| [`Scripts-Déploiement-MMA/`](Scripts-Déploiement-MMA/) | README seulement | Réservé |

```
AWS-Scripts-Terraform/
├── README.md
├── README.en.md
├── Scripts-Déploiement-MMA/
│   ├── README.md
│   └── README.en.md
└── Scripts-Déploiement-Vaultwarden/
    ├── README.md
    ├── README.en.md
    ├── OPERATIONS.md
    ├── OPERATIONS.en.md
    ├── main.tf
    ├── outputs.tf
    ├── terraform.tfvars.example
    ├── variables.tf
    ├── versions.tf
    └── tests/
```

## Déroulement d'un déploiement

Ce que fait un déploiement lancé dans `Scripts-Déploiement-Vaultwarden/` (ressources de `main.tf`, sorties de `outputs.tf`) :

```mermaid
flowchart TB
    tfvars["terraform.tfvars (copie de terraform.tfvars.example)"]
    init["terraform init : fournisseur hashicorp/aws ~> 5.0"]
    plan["terraform plan"]
    apply["terraform apply"]
    subgraph res["Ressources de main.tf"]
        network["VPC 10.0.0.0/16, sous-réseau public 10.0.1.0/24, Internet Gateway, table de routage, ACL réseau"]
        sg["Groupe de sécurité bitwarden-sg : TCP 80, 443 publics ; TCP 22 depuis allowed_ssh_cidr"]
        ec2["EC2 Ubuntu 22.04 : IMDSv2, EBS chiffré"]
        eip["Elastic IP bitwarden-eip et association"]
    end
    subgraph boot["user_data au premier démarrage"]
        docker["Docker : conteneur vaultwarden sur 127.0.0.1:8000"]
        caddy["Caddy : HTTPS sur domain_name"]
    end
    out["terraform output : bitwarden_public_ip, bitwarden_url, instance_id, ssh_command"]

    tfvars --> init --> plan --> apply --> network --> sg --> ec2 --> eip
    ec2 --> docker --> caddy
    apply --> out

    classDef ext fill:#070d1c,stroke:#2b9dff,color:#e6edf3
    classDef net fill:#070d1c,stroke:#3fe0a0,color:#e6edf3
    classDef sec fill:#070d1c,stroke:#ffb454,color:#e6edf3
    classDef app fill:#070d1c,stroke:#c792ea,color:#e6edf3
    class tfvars,init,plan,apply,out ext
    class network,eip net
    class sg sec
    class ec2,docker,caddy app
```

---

[Sommaire](../README.md) · [Suivant : Scripts-Déploiement-Vaultwarden →](Scripts-Déploiement-Vaultwarden/README.md)

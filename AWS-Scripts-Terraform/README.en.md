# AWS-Scripts-Terraform

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.en.md)

> **EN —** Terraform configurations for AWS. Each sub-folder is an independent Terraform root module: run `terraform init`, `plan` and `apply` inside the sub-folder, not here.
>
> **FR —** Configurations Terraform pour AWS. Chaque sous-dossier est un module racine indépendant : les commandes `terraform init`, `plan` et `apply` se lancent dans le sous-dossier, pas ici.

| Item | Details |
|---|---|
| **Goal** | Group the Terraform configurations for AWS, one independent root module per sub-folder |
| **Technologies** | Terraform (>= 1.0), `hashicorp/aws` provider (~> 5.0), AWS (VPC, EC2, Elastic IP, security group), Docker, Caddy |
| **Level** | Intermediate |
| **Contents** | One working module (`Scripts-Déploiement-Vaultwarden/`) and one reserved folder (`Scripts-Déploiement-MMA/`) |
| **Status** | `Scripts-Déploiement-Vaultwarden/`: working; `Scripts-Déploiement-MMA/`: reserved |
| **Start here** | [Vaultwarden guide](Scripts-Déploiement-Vaultwarden/README.en.md) |

> [!NOTE]
> **Key points**
>
> - Each sub-folder is an independent root module: `terraform init`, `plan` and `apply` run inside the sub-folder, not here.
> - `Scripts-Déploiement-Vaultwarden/` creates a VPC, a public subnet, a security group, an Ubuntu EC2 instance and an Elastic IP, then installs Docker, Vaultwarden and Caddy through `user_data`.
> - `Scripts-Déploiement-MMA/` only contains its README.
> - Real values go in `terraform.tfvars`, excluded from the repository; only `terraform.tfvars.example` is published.

| Sub-folder | Contents | State |
|---|---|---|
| [`Scripts-Déploiement-Vaultwarden/`](Scripts-Déploiement-Vaultwarden/README.en.md) | VPC, public subnet, security group, Ubuntu EC2 instance, Elastic IP; Docker, Vaultwarden and Caddy installed by `user_data`; step-by-step lab guide | Working |
| [`Scripts-Déploiement-MMA/`](Scripts-Déploiement-MMA/README.en.md) | README only | Reserved |

```text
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

## Deployment workflow

What a deployment started in `Scripts-Déploiement-Vaultwarden/` does (resources from `main.tf`, outputs from `outputs.tf`):

```mermaid
flowchart TB
    tfvars["terraform.tfvars (copy of terraform.tfvars.example)"]
    init["terraform init: hashicorp/aws provider ~> 5.0"]
    plan["terraform plan"]
    apply["terraform apply"]
    subgraph res["Resources in main.tf"]
        network["VPC 10.0.0.0/16, public subnet 10.0.1.0/24, Internet Gateway, route table, network ACL"]
        sg["Security group bitwarden-sg: TCP 80, 443 public; TCP 22 from allowed_ssh_cidr"]
        ec2["EC2 Ubuntu 22.04: IMDSv2, encrypted EBS"]
        eip["Elastic IP bitwarden-eip and association"]
    end
    subgraph boot["user_data at first boot"]
        docker["Docker: vaultwarden container on 127.0.0.1:8000"]
        caddy["Caddy: HTTPS on domain_name"]
    end
    out["terraform output: bitwarden_public_ip, bitwarden_url, instance_id, ssh_command"]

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

[Contents](../README.en.md) · [Next: Scripts-Déploiement-Vaultwarden →](Scripts-Déploiement-Vaultwarden/README.en.md)

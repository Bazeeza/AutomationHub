# Scripts-Déploiement-MMA

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.en.md)

> [!NOTE]
> **EN —** Placeholder folder. It does not contain any Terraform file yet: only this README is tracked.
>
> **FR —** Dossier réservé. Il ne contient encore aucun fichier Terraform : seul ce README est suivi par git.

| Élément | Contenu |
|---|---|
| **Contenu** | `README.md` et `README.en.md` seulement |
| **Statut** | Réservé |
| **Lire en premier** | [`../Scripts-Déploiement-Vaultwarden/`](../Scripts-Déploiement-Vaultwarden/), le déploiement fonctionnel du dépôt |

> [!NOTE]
> **Points clés**
>
> - Aucun fichier `.tf` ni script : il n'y a rien à lancer dans ce dossier.
> - Le déploiement fonctionnel du dépôt se trouve dans `Scripts-Déploiement-Vaultwarden/`.
> - Les futurs fichiers devront suivre les règles du dépôt : aucun `terraform.tfvars` ni `*.tfstate` publié, et un `terraform.tfvars.example` documenté.

## État actuel

| Élément | État |
|---|---|
| Fichiers `.tf` | Aucun |
| Scripts | Aucun |
| Documentation | Ce fichier seulement |

Le déploiement fonctionnel du dépôt se trouve dans [`../Scripts-Déploiement-Vaultwarden/`](../Scripts-Déploiement-Vaultwarden/).

Quand des fichiers seront ajoutés ici, ils devront suivre les mêmes règles que le reste du dépôt : aucun `terraform.tfvars` ni `*.tfstate` publié (voir le [`.gitignore`](../../.gitignore)), et un fichier `terraform.tfvars.example` documenté.

## Structure du dossier

```text
Scripts-Déploiement-MMA/
├── README.md
└── README.en.md
```

---

[← Précédent : Scripts-Déploiement-Vaultwarden](../Scripts-Déploiement-Vaultwarden/README.md) · [Sommaire](../../README.md) · [Suivant : DOCKER-Scripts-Terraform →](../../DOCKER-Scripts-Terraform/README.md)

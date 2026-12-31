# Exploiter le serveur Vaultwarden

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](OPERATIONS.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](OPERATIONS.en.md)

Le [guide de déploiement](README.md) s'arrête quand le serveur fonctionne. Cette page couvre la suite : ce qu'un nouvel `apply` change, la sauvegarde et la restauration.

| Élément | Contenu |
|---|---|
| **Objectif** | Garder le serveur à jour et ne jamais perdre le coffre |
| **Technologies** | Terraform, AWS EC2, Docker, Caddy, SQLite |
| **Niveau** | Intermédiaire |
| **Prérequis** | Un déploiement terminé, avec `ssh_key_name` renseigné |
| **Lire en premier** | [Ce qu'un nouvel apply change](#ce-quun-nouvel-apply-change) |

> [!NOTE]
> Ces procédures viennent de la documentation officielle et du code de Vaultwarden (voir [Références](#références)). Elles n'ont pas été essayées pendant le TP : faites un premier essai sur un serveur sans données réelles.

## Ce qu'un nouvel apply change

Le script `user_data` s'exécute **une seule fois**, au premier démarrage de l'instance. Modifier une variable utilisée dans ce script ne réinstalle donc rien.

| Valeur modifiée dans `terraform.tfvars` | Effet de `terraform apply` | Effet sur Vaultwarden |
|---|---|---|
| `allowed_ssh_cidr` | Remplace la règle SSH du groupe de sécurité | Aucun |
| `instance_type` | Arrête puis redémarre l'instance | Courte coupure |
| `vaultwarden_image`, `signups_allowed`, `domain_name` | Arrête puis redémarre l'instance | Courte coupure, **mais l'ancienne valeur reste active** |
| `ssh_key_name` | **Remplace l'instance** | **Coffre perdu** sans sauvegarde |
| `aws_region` | Crée tout dans la nouvelle région ; l'ancien serveur sort de l'état Terraform | Coffre vide, et **l'ancien serveur reste facturé** : faites `terraform destroy` avant de changer de région |

Une nouvelle image Ubuntu ne remplace pas l'instance : `main.tf` ignore ce changement (`ignore_changes = [ami]`). Les mises à jour d'Ubuntu se font donc sur le serveur, avec `apt`.

> [!WARNING]
> Lisez toujours le plan avant de répondre `yes`. Si `aws_instance.bitwarden_server` est marquée `must be replaced`, le volume et le coffre seront supprimés : sauvegardez d'abord.

## Sauvegarder

Sur le serveur, connecté avec la commande affichée par `terraform output ssh_command` :

```bash
# 1. Copie cohérente de la base, même pendant l'utilisation
sudo docker exec vaultwarden /vaultwarden backup

# 2. Archive : la copie de la base, les pièces jointes et les clés, sans la base active
sudo tar -czf ~/vault-backup.tar.gz --exclude='./db.sqlite3*' --exclude='./icon_cache' -C /bw-data .
sudo chown ubuntu: ~/vault-backup.tar.gz
chmod 600 ~/vault-backup.tar.gz

# 3. Vérifier que l'archive contient un fichier db_<date>_<heure>.sqlite3
tar -tzf ~/vault-backup.tar.gz
```

Puis, sur votre poste, copiez l'archive hors du serveur :

```bash
scp -i <key-name>.pem ubuntu@<elastic-ip>:vault-backup.tar.gz .
```

Pourquoi ne pas copier `db.sqlite3` directement ? Des écritures récentes peuvent être encore dans `db.sqlite3-wal` : la copie du seul fichier principal serait incomplète. La commande `backup` crée un fichier complet dans `/bw-data`.

> [!IMPORTANT]
> L'archive contient `rsa_key.pem`, la clé qui signe les sessions. Gardez-la dans un endroit chiffré, jamais dans un dépôt git. Une sauvegarde laissée seulement sur le serveur disparaît avec lui.

Chaque sauvegarde laisse aussi un fichier `db_*.sqlite3` dans `/bw-data` : supprimez les anciens de temps en temps.

## Restaurer

Envoyez l'archive sur le serveur, puis remplacez les données **conteneur arrêté** :

```bash
# Sur votre poste
scp -i <key-name>.pem vault-backup.tar.gz ubuntu@<elastic-ip>:

# Sur le serveur
sudo docker stop vaultwarden
sudo rm -f /bw-data/db.sqlite3-wal /bw-data/db.sqlite3-shm
sudo tar -xzf ~/vault-backup.tar.gz -C /bw-data
sudo mv /bw-data/db_<date>_<time>.sqlite3 /bw-data/db.sqlite3
sudo docker start vaultwarden
```

L'ancien fichier `db.sqlite3-wal` doit être supprimé : il appartient à l'ancienne base et pourrait endommager celle qui est restaurée.

Contrôle : ouvrez le coffre avec un compte existant et vérifiez un élément récent. **Une sauvegarde jamais restaurée n'est pas une sauvegarde vérifiée.**

## Mettre à jour Vaultwarden ou fermer les inscriptions

Les deux opérations sont les mêmes : on recrée le conteneur avec d'autres options. Les données restent dans `/bw-data`.

1. Lisez les [notes de version](https://github.com/dani-garcia/vaultwarden/releases) et faites une [sauvegarde](#sauvegarder).
2. Sur le serveur, adaptez les trois valeurs, puis recréez le conteneur :

```bash
IMAGE=vaultwarden/server:1.38.0
DOMAIN=vault.example.duckdns.org
SIGNUPS=false

sudo docker pull "$IMAGE"
sudo docker stop vaultwarden
sudo docker rm vaultwarden
sudo docker run -d \
  --name vaultwarden \
  --restart unless-stopped \
  -v /bw-data/:/data/ \
  -e ROCKET_PORT=8000 \
  -e DOMAIN="https://$DOMAIN" \
  -e SIGNUPS_ALLOWED="$SIGNUPS" \
  -p 127.0.0.1:8000:8000 \
  "$IMAGE"
```

3. Contrôlez : `sudo docker ps` doit afficher `healthy` après une minute environ, et le coffre doit s'ouvrir.
4. Reportez les mêmes valeurs dans `terraform.tfvars` (`vaultwarden_image`, `signups_allowed`). Sinon, un serveur recréé plus tard reviendrait à l'ancienne version ou rouvrirait les inscriptions. Le prochain `apply` redémarrera l'instance une fois.

> [!IMPORTANT]
> Fermez les inscriptions dès que vos comptes sont créés. Avec `SIGNUPS_ALLOWED=true`, toute personne qui trouve l'adresse peut créer un compte sur votre serveur. Un propriétaire ou un administrateur d'organisation peut encore inviter des utilisateurs.

Pour revenir en arrière après une mise à jour ratée, ne relancez pas seulement l'ancienne image : la base a pu être modifiée par la nouvelle version. [Restaurez](#restaurer) la sauvegarde faite à l'étape 1, mais **sans** la dernière commande `docker start`, qui relancerait la nouvelle version sur l'ancienne base. À la place, recréez le conteneur avec l'ancienne image.

## Dépannage

Suivez le chemin d'une requête, de l'extérieur vers l'intérieur : DNS, groupe de sécurité, Caddy, conteneur.

```mermaid
flowchart LR
    dns["DNS : domain_name donne l'Elastic IP ?"] --> net["Ports 80 et 443 joignables ?"]
    net --> boot["Script d'installation terminé ?"]
    boot --> caddy["Caddy actif, certificat obtenu ?"]
    caddy --> vw["Conteneur vaultwarden healthy ?"]

    classDef ext fill:#070d1c,stroke:#2b9dff,color:#e6edf3
    classDef sec fill:#070d1c,stroke:#ffb454,color:#e6edf3
    classDef app fill:#070d1c,stroke:#c792ea,color:#e6edf3
    class dns ext
    class net,boot sec
    class caddy,vw app
```

| Symptôme | Vérifier | Cause probable et solution |
|---|---|---|
| Le nom ne répond pas | `nslookup <domain_name>` | L'enregistrement DNS ne pointe pas vers `bitwarden_public_ip` : corrigez-le chez le fournisseur DNS |
| Rien ne répond juste après `apply` | `cloud-init status --long` | L'installation continue après la fin de `terraform apply` : attendez `status: done` |
| L'installation a échoué | `sudo tail -n 50 /var/log/cloud-init-output.log` | Le script s'arrête à la première erreur (`set -e`) ; `/var/log/vaultwarden.log` existe seulement s'il est allé jusqu'au bout |
| Erreur de certificat | `sudo journalctl -u caddy --no-pager -n 50` | Caddy demande le certificat à la première visite (`on_demand`) : le DNS doit déjà être bon et les ports 80 et 443 ouverts |
| Erreur 502 | `sudo docker ps -a`, puis `sudo docker logs --tail 50 vaultwarden` | Caddy fonctionne, mais pas le conteneur |
| Caddy ou conteneur ? | `curl -i http://127.0.0.1:8000/alive` sur le serveur | Une réponse 200 met Vaultwarden hors de cause : cherchez du côté de Caddy ou du DNS |
| SSH ne répond plus | Votre adresse publique actuelle | Elle a changé : mettez à jour `allowed_ssh_cidr`, puis `terraform apply` (seule la règle SSH change) |

Sans clé SSH, le début de l'installation se lit quand même depuis votre poste. AWS met cette sortie à jour avec un certain délai :

```bash
aws ec2 get-console-output --region <region> --instance-id "$(terraform output -raw instance_id)" --output text
```

Si l'installation a échoué sur un serveur **neuf et vide**, le plus simple est de le recréer. Cette commande supprime le volume :

```bash
terraform apply -replace=aws_instance.bitwarden_server
```

## Références

- [Mettre à jour l'image (wiki)](https://github.com/dani-garcia/vaultwarden/wiki/Updating-the-vaultwarden-image)
- [Désactiver les inscriptions (wiki)](https://github.com/dani-garcia/vaultwarden/wiki/Disable-registration-of-new-users)
- [Sauvegarder Vaultwarden (wiki)](https://github.com/dani-garcia/vaultwarden/wiki/Backing-up-your-vault)
- [Données utilisateur EC2 : exécution au premier démarrage (AWS)](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/user-data.html)
- [`aws_instance` (registre Terraform)](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/instance)

---

[← Guide de déploiement](README.md) · [Sommaire](../../README.md)

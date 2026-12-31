# Operating the Vaultwarden server

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](OPERATIONS.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](OPERATIONS.en.md)

The [deployment guide](README.en.md) stops when the server works. This page covers what comes next: what a later `apply` changes, backup and restore.

| Item | Details |
|---|---|
| **Goal** | Keep the server up to date and never lose the vault |
| **Technologies** | Terraform, AWS EC2, Docker, Caddy, SQLite |
| **Level** | Intermediate |
| **Prerequisites** | A completed deployment, with `ssh_key_name` set |
| **Start here** | [What a later apply changes](#what-a-later-apply-changes) |

> [!NOTE]
> These procedures come from the official documentation and the Vaultwarden source code (see [References](#references)). They were not tried during the lab: make a first attempt on a server without real data.

## What a later apply changes

The `user_data` script runs **only once**, at the first boot of the instance. Changing a variable used in this script therefore reinstalls nothing.

| Value changed in `terraform.tfvars` | Effect of `terraform apply` | Effect on Vaultwarden |
|---|---|---|
| `allowed_ssh_cidr` | Replaces the SSH rule of the security group | None |
| `instance_type` | Stops then starts the instance | Short outage |
| `vaultwarden_image`, `signups_allowed`, `domain_name` | Stops then starts the instance | Short outage, **but the old value stays active** |
| `ssh_key_name` | **Replaces the instance** | **Vault lost** without a backup |
| `aws_region` | Creates everything in the new region; the old server leaves the Terraform state | Empty vault, and **the old server is still billed**: run `terraform destroy` before changing region |

A new Ubuntu image does not replace the instance: `main.tf` ignores this change (`ignore_changes = [ami]`). Ubuntu updates are therefore done on the server, with `apt`.

> [!WARNING]
> Always read the plan before answering `yes`. If `aws_instance.bitwarden_server` is marked `must be replaced`, the volume and the vault will be deleted: back up first.

## Back up

On the server, connected with the command shown by `terraform output ssh_command`:

```bash
# 1. Consistent copy of the database, even while it is in use
sudo docker exec vaultwarden /vaultwarden backup

# 2. Archive: the database copy, the attachments and the keys, without the live database
sudo tar -czf ~/vault-backup.tar.gz --exclude='./db.sqlite3*' --exclude='./icon_cache' -C /bw-data .
sudo chown ubuntu: ~/vault-backup.tar.gz
chmod 600 ~/vault-backup.tar.gz

# 3. Check that the archive holds a db_<date>_<time>.sqlite3 file
tar -tzf ~/vault-backup.tar.gz
```

Then, on your workstation, copy the archive off the server:

```bash
scp -i <key-name>.pem ubuntu@<elastic-ip>:vault-backup.tar.gz .
```

Why not copy `db.sqlite3` directly? Recent writes may still be in `db.sqlite3-wal`: a copy of the main file alone would be incomplete. The `backup` command creates a complete file in `/bw-data`.

> [!IMPORTANT]
> The archive contains `rsa_key.pem`, the key that signs the sessions. Keep it in an encrypted location, never in a git repository. A backup left only on the server disappears with it.

Each backup also leaves a `db_*.sqlite3` file in `/bw-data`: delete the old ones from time to time.

## Restore

Send the archive to the server, then replace the data **while the container is stopped**:

```bash
# On your workstation
scp -i <key-name>.pem vault-backup.tar.gz ubuntu@<elastic-ip>:

# On the server
sudo docker stop vaultwarden
sudo rm -f /bw-data/db.sqlite3-wal /bw-data/db.sqlite3-shm
sudo tar -xzf ~/vault-backup.tar.gz -C /bw-data
sudo mv /bw-data/db_<date>_<time>.sqlite3 /bw-data/db.sqlite3
sudo docker start vaultwarden
```

The old `db.sqlite3-wal` file must be deleted: it belongs to the old database and could damage the restored one.

Check: open the vault with an existing account and look for a recent item. **A backup that was never restored is not a verified backup.**

## Update Vaultwarden or close registration

Both operations are the same: the container is recreated with other options. The data stays in `/bw-data`.

1. Read the [release notes](https://github.com/dani-garcia/vaultwarden/releases) and make a [backup](#back-up).
2. On the server, adapt the three values, then recreate the container:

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

3. Check: `sudo docker ps` must show `healthy` after about one minute, and the vault must open.
4. Copy the same values to `terraform.tfvars` (`vaultwarden_image`, `signups_allowed`). Otherwise, a server recreated later would go back to the old version or reopen registration. The next `apply` will restart the instance once.

> [!IMPORTANT]
> Close registration as soon as your accounts exist. With `SIGNUPS_ALLOWED=true`, anyone who finds the address can create an account on your server. An organization owner or administrator can still invite users.

To go back after a failed update, do not simply start the old image again: the new version may have changed the database. [Restore](#restore) the backup made in step 1, but **without** the final `docker start` command, which would run the new version on the old database. Recreate the container with the old image instead.

## Troubleshooting

Follow the path of a request, from the outside in: DNS, security group, Caddy, container.

```mermaid
flowchart LR
    dns["DNS: does domain_name give the Elastic IP?"] --> net["Ports 80 and 443 reachable?"]
    net --> boot["Installation script finished?"]
    boot --> caddy["Caddy active, certificate obtained?"]
    caddy --> vw["vaultwarden container healthy?"]

    classDef ext fill:#070d1c,stroke:#2b9dff,color:#e6edf3
    classDef sec fill:#070d1c,stroke:#ffb454,color:#e6edf3
    classDef app fill:#070d1c,stroke:#c792ea,color:#e6edf3
    class dns ext
    class net,boot sec
    class caddy,vw app
```

| Symptom | Check | Probable cause and solution |
|---|---|---|
| The name does not resolve | `nslookup <domain_name>` | The DNS record does not point to `bitwarden_public_ip`: correct it at the DNS provider |
| Nothing answers right after `apply` | `cloud-init status --long` | The installation continues after `terraform apply` ends: wait for `status: done` |
| The installation failed | `sudo tail -n 50 /var/log/cloud-init-output.log` | The script stops at the first error (`set -e`); `/var/log/vaultwarden.log` only exists if it reached the end |
| Certificate error | `sudo journalctl -u caddy --no-pager -n 50` | Caddy requests the certificate at the first visit (`on_demand`): the DNS must already be right and ports 80 and 443 open |
| Error 502 | `sudo docker ps -a`, then `sudo docker logs --tail 50 vaultwarden` | Caddy works, but the container does not |
| Caddy or container? | `curl -i http://127.0.0.1:8000/alive` on the server | A 200 answer clears Vaultwarden: look at Caddy or the DNS |
| SSH no longer answers | Your current public address | It changed: update `allowed_ssh_cidr`, then `terraform apply` (only the SSH rule changes) |

Without an SSH key, the beginning of the installation can still be read from your workstation. AWS refreshes this output with some delay:

```bash
aws ec2 get-console-output --region <region> --instance-id "$(terraform output -raw instance_id)" --output text
```

If the installation failed on a **new and empty** server, the simplest fix is to recreate it. This command deletes the volume:

```bash
terraform apply -replace=aws_instance.bitwarden_server
```

## References

- [Updating the image (wiki)](https://github.com/dani-garcia/vaultwarden/wiki/Updating-the-vaultwarden-image)
- [Disabling registration (wiki)](https://github.com/dani-garcia/vaultwarden/wiki/Disable-registration-of-new-users)
- [Backing up Vaultwarden (wiki)](https://github.com/dani-garcia/vaultwarden/wiki/Backing-up-your-vault)
- [EC2 user data: run at first boot (AWS)](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/user-data.html)
- [`aws_instance` (Terraform registry)](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/instance)

---

[← Deployment guide](README.en.md) · [Contents](../../README.en.md)

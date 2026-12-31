# variables.tf
# Toutes les entrées du module, avec type et description. Valeurs à fournir dans
# terraform.tfvars (voir terraform.tfvars.example).

variable "aws_region" {
  description = "Région AWS où déployer l'infrastructure (la zone utilisée est <région>a)"
  type        = string
  default     = "us-east-1"
}

variable "domain_name" {
  description = "Nom de domaine complet qui pointe vers l'Elastic IP (ex: vault.exemple.duckdns.org)"
  type        = string
}

variable "instance_type" {
  description = "Type d'instance EC2 qui héberge Docker, Caddy et Vaultwarden"
  type        = string
  default     = "t2.micro"
}

variable "vaultwarden_image" {
  description = "Image Docker de Vaultwarden, épinglée à une version précise (jamais :latest) pour des déploiements reproductibles"
  type        = string
  default     = "vaultwarden/server:1.37.4"
}

variable "ssh_key_name" {
  description = "Nom d'une paire de clés EC2 existante dans la région (null = aucune clé, donc aucune connexion SSH possible)"
  type        = string
  default     = null
}

variable "allowed_ssh_cidr" {
  description = "Plage CIDR autorisée à se connecter en SSH (port 22), idéalement votre seule adresse publique en /32 (ex: 203.0.113.10/32)"
  type        = string

  validation {
    # cidrnetmask refuse l'IPv6. Le préfixe minimal de 16 refuse 0.0.0.0/0, mais aussi 0.0.0.0/1,
    # qui ouvrirait le port 22 à la moitié d'Internet.
    condition     = can(cidrnetmask(var.allowed_ssh_cidr)) && try(tonumber(split("/", var.allowed_ssh_cidr)[1]) >= 16, false)
    error_message = "allowed_ssh_cidr doit être une plage CIDR IPv4 valide, de /16 à /32 (ex: 203.0.113.10/32) : 0.0.0.0/0 et les plages très larges sont refusées."
  }

  validation {
    condition     = try(cidrhost(var.allowed_ssh_cidr, 0) == split("/", var.allowed_ssh_cidr)[0], false)
    error_message = "allowed_ssh_cidr doit commencer par l'adresse du réseau : 203.0.113.0/24 et non 203.0.113.10/24. Pour une seule machine, utilisez /32."
  }
}

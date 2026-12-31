# vaultwarden.tftest.hcl
# Tests du module, sans compte AWS : le fournisseur est simulé (Terraform 1.7 ou plus récent).
#   terraform init -backend=false
#   terraform test

mock_provider "aws" {}

variables {
  domain_name      = "vault.example.com"
  allowed_ssh_cidr = "203.0.113.10/32"
}

run "ssh_is_limited_to_the_given_range" {
  command = plan

  assert {
    condition     = aws_security_group_rule.ingress_ssh.cidr_blocks[0] == "203.0.113.10/32"
    error_message = "Le port 22 doit être limité à allowed_ssh_cidr."
  }
}

run "instance_is_hardened" {
  command = plan

  assert {
    condition     = aws_instance.bitwarden_server.metadata_options[0].http_tokens == "required"
    error_message = "IMDSv2 doit être obligatoire."
  }

  assert {
    condition     = aws_instance.bitwarden_server.root_block_device[0].encrypted == true
    error_message = "Le volume racine, qui contient le coffre, doit être chiffré."
  }
}

run "boot_script_is_complete" {
  command = plan

  assert {
    condition     = startswith(base64decode(aws_instance.bitwarden_server.user_data_base64), "#!/bin/bash\n")
    error_message = "Le script doit commencer par #!/bin/bash, sans espace ni retour chariot Windows."
  }

  assert {
    condition     = strcontains(base64decode(aws_instance.bitwarden_server.user_data_base64), "-p 127.0.0.1:8000:8000")
    error_message = "Vaultwarden doit être publié sur 127.0.0.1 seulement."
  }

  assert {
    condition     = strcontains(base64decode(aws_instance.bitwarden_server.user_data_base64), "-e DOMAIN=https://vault.example.com")
    error_message = "Vaultwarden doit connaître son adresse publique."
  }

  assert {
    condition     = strcontains(base64decode(aws_instance.bitwarden_server.user_data_base64), "header_up X-Real-IP {remote_host}")
    error_message = "Caddy doit transmettre l'adresse réelle du client."
  }
}

run "signups_can_be_closed" {
  command = plan

  variables {
    signups_allowed = false
  }

  assert {
    condition     = strcontains(base64decode(aws_instance.bitwarden_server.user_data_base64), "-e SIGNUPS_ALLOWED=false")
    error_message = "signups_allowed = false doit fermer les inscriptions."
  }
}

run "refuses_ssh_open_to_everyone" {
  command = plan

  variables {
    allowed_ssh_cidr = "0.0.0.0/0"
  }

  expect_failures = [var.allowed_ssh_cidr]
}

run "refuses_half_of_the_internet" {
  command = plan

  variables {
    allowed_ssh_cidr = "0.0.0.0/1"
  }

  expect_failures = [var.allowed_ssh_cidr]
}

run "refuses_a_misaligned_range" {
  command = plan

  variables {
    allowed_ssh_cidr = "203.0.113.10/24"
  }

  expect_failures = [var.allowed_ssh_cidr]
}

run "refuses_a_url_instead_of_a_domain" {
  command = plan

  variables {
    domain_name = "https://vault.example.com"
  }

  expect_failures = [var.domain_name]
}

run "refuses_the_latest_image" {
  command = plan

  variables {
    vaultwarden_image = "vaultwarden/server:latest"
  }

  expect_failures = [var.vaultwarden_image]
}

run "refuses_an_image_without_a_tag" {
  command = plan

  variables {
    vaultwarden_image = "vaultwarden/server"
  }

  expect_failures = [var.vaultwarden_image]
}

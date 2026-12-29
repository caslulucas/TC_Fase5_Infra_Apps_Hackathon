mock_provider "aws" {
  mock_data "aws_availability_zones" {
    override_during = plan

    defaults = {
      names = ["us-east-1a", "us-east-1b", "us-east-1c"]
    }
  }
}

mock_provider "tls" {}

variables {
  aws_region                = "us-east-1"
  ngo_db_username           = "ngotest"
  donation_db_username      = "donationtest"
  existing_cluster_role_arn = "arn:aws:iam::123456789012:role/test-eks-cluster"
  existing_node_role_arn    = "arn:aws:iam::123456789012:role/test-eks-nodes"
}

run "mantem_publicador_oidc_habilitado" {
  command = plan

  variables {
    enable_github_oidc = true
  }

  override_module {
    target          = module.github_oidc[0]
    override_during = plan

    outputs = {
      role_arn          = "arn:aws:iam::123456789012:role/test-github-actions"
      oidc_provider_arn = "arn:aws:iam::123456789012:oidc-provider/token.actions.githubusercontent.com"
    }
  }

  assert {
    condition     = length(module.github_oidc) == 1
    error_message = "Com OIDC habilitado, deve existir uma instância de github_oidc."
  }

  assert {
    condition     = output.github_actions_role_arn == "arn:aws:iam::123456789012:role/test-github-actions"
    error_message = "O output deve repassar o ARN devolvido pelo módulo github_oidc."
  }
}

run "desabilita_publicador_oidc" {
  command = plan

  variables {
    enable_github_oidc = false
  }

  assert {
    condition     = length(module.github_oidc) == 0
    error_message = "Com OIDC desabilitado, não deve existir instância de github_oidc."
  }

  assert {
    condition     = output.github_actions_role_arn == null
    error_message = "Com OIDC desabilitado, o output da role deve ser nulo."
  }
}
mock_provider "aws" {}

override_data {
  target = data.aws_iam_policy_document.cluster_assume_role

  values = {
    json = <<-JSON
      {
        "Version": "2012-10-17",
        "Statement": [{
          "Effect": "Allow",
          "Action": "sts:AssumeRole",
          "Principal": { "Service": "eks.amazonaws.com" }
        }]
      }
    JSON
  }
}

override_data {
  target = data.aws_iam_policy_document.node_assume_role

  values = {
    json = <<-JSON
      {
        "Version": "2012-10-17",
        "Statement": [{
          "Effect": "Allow",
          "Action": "sts:AssumeRole",
          "Principal": { "Service": "ec2.amazonaws.com" }
        }]
      }
    JSON
  }
}

variables {
  cluster_name       = "solidarytech-eks-test"
  kubernetes_version = "1.34"
  subnet_ids = [
    "subnet-0123456789abcdef0",
    "subnet-0123456789abcdef1",
  ]
}

run "cria_roles_e_anexos_por_padrao" {
  command = plan

  assert {
    condition = (
      length(aws_iam_role.cluster) == 1 &&
      length(aws_iam_role_policy_attachment.cluster) == 1
    )
    error_message = "Sem ARN externo, o plano deve criar a role do cluster e seu anexo."
  }

  assert {
    condition = (
      length(aws_iam_role.node) == 1 &&
      length(aws_iam_role_policy_attachment.node_worker) == 1 &&
      length(aws_iam_role_policy_attachment.node_ecr) == 1 &&
      length(aws_iam_role_policy_attachment.node_cni) == 1
    )
    error_message = "Sem ARN externo, o plano deve criar a role dos nós e seus três anexos."
  }
}

run "reutiliza_roles_sem_gerenciar_politicas" {
  command = plan

  variables {
    existing_cluster_role_arn = "arn:aws:iam::123456789012:role/eks-test-cluster"
    existing_node_role_arn    = "arn:aws:iam::123456789012:role/eks-test-nodes"
  }

  assert {
    condition = (
      length(aws_iam_role.cluster) == 0 &&
      length(aws_iam_role.node) == 0 &&
      length(aws_iam_role_policy_attachment.cluster) == 0 &&
      length(aws_iam_role_policy_attachment.node_worker) == 0 &&
      length(aws_iam_role_policy_attachment.node_ecr) == 0 &&
      length(aws_iam_role_policy_attachment.node_cni) == 0
    )
    error_message = "Com ARNs externos, o módulo não deve criar roles nem anexos IAM."
  }

  assert {
    condition = (
      aws_eks_cluster.this.role_arn == var.existing_cluster_role_arn &&
      aws_eks_node_group.this.node_role_arn == var.existing_node_role_arn &&
      output.cluster_role_arn == var.existing_cluster_role_arn &&
      output.node_role_arn == var.existing_node_role_arn
    )
    error_message = "O cluster, o node group e os outputs devem usar seus respectivos ARNs externos."
  }
}
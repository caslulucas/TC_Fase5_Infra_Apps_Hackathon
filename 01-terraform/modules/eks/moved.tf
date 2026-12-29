moved {
  from = aws_iam_role.cluster
  to   = aws_iam_role.cluster[0]
}

moved {
  from = aws_iam_role.node
  to   = aws_iam_role.node[0]
}

moved {
  from = aws_iam_role_policy_attachment.cluster
  to   = aws_iam_role_policy_attachment.cluster[0]
}

moved {
  from = aws_iam_role_policy_attachment.node_worker
  to   = aws_iam_role_policy_attachment.node_worker[0]
}

moved {
  from = aws_iam_role_policy_attachment.node_ecr
  to   = aws_iam_role_policy_attachment.node_ecr[0]
}

moved {
  from = aws_iam_role_policy_attachment.node_cni
  to   = aws_iam_role_policy_attachment.node_cni[0]
}
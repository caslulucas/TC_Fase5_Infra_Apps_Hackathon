output "budget_id" {
  description = "AWS Budget identifier."
  value       = aws_budgets_budget.monthly.id
}

output "budget_name" {
  description = "AWS Budget name."
  value       = aws_budgets_budget.monthly.name
}

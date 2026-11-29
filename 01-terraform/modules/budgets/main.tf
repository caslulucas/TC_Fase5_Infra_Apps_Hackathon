resource "aws_budgets_budget" "monthly" {
  name         = var.name
  budget_type  = "COST"
  limit_amount = tostring(var.monthly_limit_usd)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  dynamic "notification" {
    for_each = var.notification_email == null ? [] : [1]

    content {
      comparison_operator        = "GREATER_THAN"
      threshold                  = var.warning_threshold_percent
      threshold_type             = "PERCENTAGE"
      notification_type          = "ACTUAL"
      subscriber_email_addresses = [var.notification_email]
    }
  }

  dynamic "notification" {
    for_each = var.notification_email == null ? [] : [1]

    content {
      comparison_operator        = "GREATER_THAN"
      threshold                  = var.critical_threshold_percent
      threshold_type             = "PERCENTAGE"
      notification_type          = "ACTUAL"
      subscriber_email_addresses = [var.notification_email]
    }
  }

  dynamic "notification" {
    for_each = var.notification_email == null ? [] : [1]

    content {
      comparison_operator        = "GREATER_THAN"
      threshold                  = var.forecast_threshold_percent
      threshold_type             = "PERCENTAGE"
      notification_type          = "FORECASTED"
      subscriber_email_addresses = [var.notification_email]
    }
  }
}

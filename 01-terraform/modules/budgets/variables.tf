variable "name" {
  description = "Name of the monthly AWS cost budget."
  type        = string
}

variable "monthly_limit_usd" {
  description = "Monthly budget limit in USD."
  type        = number
  default     = 50

  validation {
    condition     = var.monthly_limit_usd > 0
    error_message = "monthly_limit_usd must be greater than zero."
  }
}

variable "notification_email" {
  description = "Email address that receives AWS Budget notifications."
  type        = string
  default     = null
}

variable "warning_threshold_percent" {
  description = "Percentage of the monthly budget that triggers the first warning."
  type        = number
  default     = 50
}

variable "critical_threshold_percent" {
  description = "Percentage of the monthly budget that triggers the critical warning."
  type        = number
  default     = 80
}

variable "forecast_threshold_percent" {
  description = "Forecast percentage that triggers a projected overspend warning."
  type        = number
  default     = 100
}

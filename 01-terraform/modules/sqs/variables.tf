variable "queue_name" {
  description = "Name of the SQS queue."
  type        = string

  validation {
    condition     = length(trimspace(var.queue_name)) > 0
    error_message = "queue_name must not be empty."
  }
}

variable "visibility_timeout_seconds" {
  description = "Visibility timeout for messages in seconds."
  type        = number
  default     = 30

  validation {
    condition = (
      var.visibility_timeout_seconds >= 0 &&
      var.visibility_timeout_seconds <= 43200
    )
    error_message = "visibility_timeout_seconds must be between 0 and 43200."
  }
}

variable "message_retention_seconds" {
  description = "Retention period for messages in seconds."
  type        = number
  default     = 345600

  validation {
    condition = (
      var.message_retention_seconds >= 60 &&
      var.message_retention_seconds <= 1209600
    )
    error_message = "message_retention_seconds must be between 60 and 1209600."
  }
}

variable "receive_wait_time_seconds" {
  description = "Long polling wait time in seconds."
  type        = number
  default     = 20

  validation {
    condition = (
      var.receive_wait_time_seconds >= 0 &&
      var.receive_wait_time_seconds <= 20
    )
    error_message = "receive_wait_time_seconds must be between 0 and 20."
  }
}

variable "enable_dlq" {
  description = "Create a dead-letter queue for failed message processing."
  type        = bool
  default     = true
}

variable "max_receive_count" {
  description = "Maximum receives before a message is moved to the DLQ."
  type        = number
  default     = 5

  validation {
    condition     = var.max_receive_count >= 1
    error_message = "max_receive_count must be at least 1."
  }
}

variable "tags" {
  description = "Tags applied to SQS resources."
  type        = map(string)
  default     = {}
}

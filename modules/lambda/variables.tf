variable "confident_application_name" {
  type    = string
  default = "confidentai"
}

variable "confident_environment" {
  type    = string
  default = "stage"
}

variable "confident_code_executor_lambda_image_uri" {
  description = "Container image URI for the code-executor Lambda (the confident code-sandbox image in ECR)."
  type        = string

  validation {
    condition     = var.confident_code_executor_lambda_image_uri != ""
    error_message = "confident_code_executor_lambda_image_uri is required when the code executor is enabled (confident_code_executor_enabled=true)."
  }
}

variable "confident_code_executor_lambda_timeout" {
  type    = number
  default = 300
}

variable "confident_code_executor_lambda_memory_size" {
  type    = number
  default = 512
}

variable "confident_cloudwatch_logs_retention_in_days" {
  type    = number
  default = 30
}

variable "confident_tags" {
  type    = map(string)
  default = {}
}

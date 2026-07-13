locals {
  name          = "${var.confident_application_name}-${var.confident_environment}"
  function_name = "${local.name}-codesandbox"
}

data "aws_iam_policy_document" "assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "this" {
  name               = "${local.name}-sandbox-role"
  assume_role_policy = data.aws_iam_policy_document.assume.json
  tags               = var.confident_tags
}

resource "aws_iam_role_policy_attachment" "basic_logs" {
  role       = aws_iam_role.this.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_cloudwatch_log_group" "this" {
  name              = "/aws/lambda/${local.function_name}"
  retention_in_days = var.confident_cloudwatch_logs_retention_in_days
  tags              = var.confident_tags
}

resource "aws_lambda_function" "this" {
  function_name = local.function_name
  role          = aws_iam_role.this.arn

  package_type  = "Image"
  image_uri     = var.confident_code_executor_lambda_image_uri
  architectures = ["x86_64"]

  timeout     = var.confident_code_executor_lambda_timeout
  memory_size = var.confident_code_executor_lambda_memory_size

  ephemeral_storage {
    size = 512
  }

  tags = var.confident_tags

  depends_on = [aws_cloudwatch_log_group.this]
}

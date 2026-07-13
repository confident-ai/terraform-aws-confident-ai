output "function_name" {
  description = "Helm codeExecutor.aws.lambdaFunctionName."
  value       = aws_lambda_function.this.function_name
}

output "function_arn" {
  value = aws_lambda_function.this.arn
}

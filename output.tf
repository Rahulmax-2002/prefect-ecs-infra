output "ecs_cluster_arn" {
  value       = aws_ecs_cluster.prefect_cluster.arn
  description = "ARN of the deployed ECS cluster"
}

output "prefect_work_pool" {
  value       = var.work_pool_name
  description = "Prefect ECS work pool name"
}

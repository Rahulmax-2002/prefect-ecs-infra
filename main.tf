################################ VPC Configuration ################################################
resource "aws_vpc" "prefect_vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags = {
    Name = "prefect-ecs"
  }
}



############################# Internet Gateway Setup ###########################################
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.prefect_vpc.id
  tags = {
    Name = "prefect-ecs"
  }
}



################################## Public Subnets ####################################################
resource "aws_subnet" "public" {
  count                   = length(var.public_subnet_cidrs)
  vpc_id                  = aws_vpc.prefect_vpc.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  map_public_ip_on_launch = true
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  tags = {
    Name = "prefect-ecs-public-${count.index + 1}"
  }
}



############################################## Private Subnets ##############################################
resource "aws_subnet" "private" {
  count             = length(var.private_subnet_cidrs)
  vpc_id            = aws_vpc.prefect_vpc.id
  cidr_block        = var.private_subnet_cidrs[count.index]
  availability_zone = data.aws_availability_zones.available.names[count.index]
  tags = {
    Name = "prefect-ecs-private-${count.index + 1}"
  }
}



############################################### NAT Gateway and EIP ##############################################
resource "aws_eip" "nat_eip" {
  vpc = true
}

resource "aws_nat_gateway" "nat_gw" {
  allocation_id = aws_eip.nat_eip.id
  subnet_id     = aws_subnet.public[0].id
  tags = {
    Name = "prefect-ecs-nat"
  }
}



############################################### Public Route Table and Routes ##############################################
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.prefect_vpc.id
  tags = {
    Name = "prefect-ecs-public"
  }
}

resource "aws_route" "public_internet_access" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.igw.id
}

resource "aws_route_table_association" "public" {
  count          = length(aws_subnet.public)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}



############################################### Private Route Table and Routes ##############################################
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.prefect_vpc.id
  tags = {
    Name = "prefect-ecs-private"
  }
}

resource "aws_route" "private_nat_access" {
  route_table_id         = aws_route_table.private.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.nat_gw.id
}

resource "aws_route_table_association" "private" {
  count          = length(aws_subnet.private)
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}



############################################### Availability Zone Data Source ##############################################
data "aws_availability_zones" "available" {}



############################################### ECS cluster and service discovery ##############################################
resource "aws_ecs_cluster" "prefect_cluster" {
  name = var.cluster_name
}

resource "aws_service_discovery_private_dns_namespace" "prefect_namespace" {
  name        = "default.prefect.local"
  vpc         = aws_vpc.prefect_vpc.id
  description = "Private DNS namespace for Prefect"
}



############################################### IAM Roles & Policies ##############################################
resource "aws_iam_role" "ecs_task_execution_role" {
  name = "prefect-task-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "ecs_task_execution_policy" {
  role       = aws_iam_role.ecs_task_execution_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_policy" "secrets_manager_read_policy" {
  name        = "prefect-secrets-reader"
  description = "Allows ECS task to read secret from AWS Secrets Manager"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue"
        ]
        Resource = var.prefect_secret_arn
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "secrets_manager_read" {
  role       = aws_iam_role.ecs_task_execution_role.name
  policy_arn = aws_iam_policy.secrets_manager_read_policy.arn
}



############################################### ECS Task Definition and Service ##############################################
resource "aws_ecs_task_definition" "prefect_worker_task" {
  family                   = "prefect-worker-task"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = aws_iam_role.ecs_task_execution_role.arn
  task_role_arn            = aws_iam_role.ecs_task_execution_role.arn

  container_definitions = jsonencode([
    {
      name      = "prefect-worker"
      image     = "prefecthq/prefect:2-latest"
      essential = true
      secrets = [
        {
          name      = "PrefectECSWorkerAPIKey"
          valueFrom = "arn:aws:secretsmanager:ap-south-1:879381269644:secret:PrefectECSWorkerAPIKey-hmHruq"
        }
      ]
      environment = [
        {
          name  = "PREFECT_ACCOUNT_ID"
          value = "fa353a5a-6ec9-436b-bf7f-7120f969a6ba"
        },
        {
          name  = "PREFECT_WORKSPACE_ID"
          value = "f433c9aa-d495-4a29-8289-19b9ddccde94"
        },
        {
          name  = "PREFECT_WORK_POOL"
          value = var.work_pool_name
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = "/ecs/prefect"
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "ecs"
        }
      }
    }
  ])
}



############################################## Cloudwatch ##############################################
resource "aws_cloudwatch_log_group" "prefect_log_group" {
  name              = "/ecs/prefect"
  retention_in_days = 30
}



############################################### ECS Service ##############################################
resource "aws_ecs_service" "prefect_service" {
  name            = "dev-worker"
  cluster         = aws_ecs_cluster.prefect_cluster.id
  task_definition = aws_ecs_task_definition.prefect_worker_task.arn
  desired_count   = 1
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = aws_subnet.private.*.id
    security_groups  = [aws_security_group.ecs_sg.id]
    assign_public_ip = false
  }

  service_registries {
    registry_arn = aws_service_discovery_service.prefect_service_discovery.arn
  }

  depends_on = [aws_iam_role_policy_attachment.ecs_task_execution_policy]
}



############################################### Service Discovery Service ##############################################
resource "aws_service_discovery_service" "prefect_service_discovery" {
  name = "prefect-service"

  dns_config {
    namespace_id   = aws_service_discovery_private_dns_namespace.prefect_namespace.id
    routing_policy = "MULTIVALUE"

    dns_records {
      ttl  = 10
      type = "A"
    }
  }

  health_check_custom_config {
    failure_threshold = 1
  }
}



############################################### Security Group ##############################################
resource "aws_security_group" "ecs_sg" {
  name        = "prefect-ecs-sg"
  description = "Allow outbound traffic for ECS tasks"
  vpc_id      = aws_vpc.prefect_vpc.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "prefect-ecs-sg"
  }
}

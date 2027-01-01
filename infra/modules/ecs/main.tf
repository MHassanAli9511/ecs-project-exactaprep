# ECS Cluster for ExactaPrep

resource "aws_ecs_cluster" "ecs_cluster" {
  name = "exactaprep-${var.env}-cluster"
  tags = {
    Name = "exactaprep-${var.env}-cluster"
  }
  # checkov:skip=CKV_AWS_65:Standard ECS metrics and CloudWatch application logs are sufficient for this temporary project.
}

# ECS Service for ExactaPrep
resource "aws_ecs_service" "service" {
  name            = "exactaprep-${var.env}-service"
  cluster         = aws_ecs_cluster.ecs_cluster.id
  task_definition = aws_ecs_task_definition.task_def.arn
  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }
  lifecycle {
    ignore_changes = [task_definition]
  }

  desired_count = var.desired_count

  launch_type = "FARGATE"

  network_configuration {
    subnets          = var.subnets
    security_groups  = var.security_groups
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = var.target_group_arn
    container_name   = "exactaprep_${var.env}"
    container_port   = 8000
  }

}


#ECS Task Definition for ExactaPrep

resource "aws_ecs_task_definition" "task_def" {
  family                   = "exactaprep-${var.env}"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.cpu
  memory                   = var.memory
  execution_role_arn       = var.execution_role_arn
  container_definitions    = <<TASK_DEFINITION
[ 
  {
    "name":"exactaprep_${var.env}",
    "image": "${var.exactaprep_image}",
    "essential": true,
    "readonlyRootFilesystem": true,
    "mountPoints": [
  {
    "sourceVolume": "tmp",
    "containerPath": "/tmp",
    "readOnly": false
  }
],
    "logConfiguration": {
  "logDriver": "awslogs",
  "options": {
    "awslogs-group": "${aws_cloudwatch_log_group.ecs_task_lg.name}",
    "awslogs-region": "${var.region}",
    "awslogs-stream-prefix": "ecs"
  }
},
    "portMappings": [
      {
        "containerPort": 8000,
        "hostPort": 8000
      }
    ]
  }
]
TASK_DEFINITION

  volume {
    name = "tmp"
  }

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "X86_64"
  }
}


#CloudWatch Log Group for ECS Task
resource "aws_cloudwatch_log_group" "ecs_task_lg" {
  name              = "exactaprep-${var.env}-logs"
  retention_in_days = var.retention_in_days
  tags = {
    Name = "exactaprep-${var.env}-logs"
  }
  # checkov:skip=CKV_AWS_158:CloudWatch default encryption is sufficient for this temporary portfolio project.
  # checkov:skip=CKV_AWS_338:Shorter log retention is intentional for temporary infrastructure.
}


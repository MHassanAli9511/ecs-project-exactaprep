# IAM role and policy for GitHub Actions to access ECR repository exactaprep
resource "aws_iam_role" "ep_gh_ecr_role" {
  name = "ep_gh_ecr_role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = aws_iam_openid_connect_provider.default.arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:sub" = "repo:MHassanAli9511@260070501/ecs-project-exactaprep@1511707887:ref:refs/heads/main"
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "ep_gh_ecr_role_policy" {
  name = "ep_gh_ecr_role_policy"
  role = aws_iam_role.ep_gh_ecr_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ecr:CompleteLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:InitiateLayerUpload",
          "ecr:BatchCheckLayerAvailability",
          "ecr:PutImage",
          "ecr:BatchGetImage"
        ]
        Resource = "arn:aws:ecr:eu-north-1:489287385446:repository/exactaprep"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken"
        ]
        Resource = "*"
      }
    ]
  })
}

# IAM role and policy for GitHub Actions to access ECS dev environment
resource "aws_iam_role" "ep_gh_dev_role" {
  name = "ep_gh_dev_role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = aws_iam_openid_connect_provider.default.arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:sub" = "repo:MHassanAli9511@260070501/ecs-project-exactaprep@1511707887:environment:dev"
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "ep_gh_dev_role_policy" {
  name = "ep_gh_dev_role_policy"
  role = aws_iam_role.ep_gh_dev_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ecs:UpdateService",
          "ecs:DescribeServices"
        ]

        Resource = "arn:aws:ecs:eu-north-1:489287385446:service/exactaprep-dev-cluster/exactaprep-dev-service"
      },
      {
        Effect   = "Allow"
        Action   = ["ecs:RegisterTaskDefinition"]
        Resource = "arn:aws:ecs:eu-north-1:489287385446:task-definition/exactaprep-dev:*"

      },
      {
        Effect = "Allow"
        Action = [
          "ecs:DescribeTaskDefinition"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "iam:PassRole"
        ]
        Condition = {
          StringEquals = {
            "iam:PassedToService" = "ecs-tasks.amazonaws.com"
          }
        }
        Resource = "arn:aws:iam::489287385446:role/ecs-dev-task-execution-role"
      }

    ]
  })
}

# IAM role and policy for GitHub Actions to access ECS prod environment

resource "aws_iam_role" "ep_gh_prod_role" {
  name = "ep_gh_prod_role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = aws_iam_openid_connect_provider.default.arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:sub" = "repo:MHassanAli9511@260070501/ecs-project-exactaprep@1511707887:environment:prod"
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "ep_gh_prod_role_policy" {
  name = "ep_gh_prod_role_policy"
  role = aws_iam_role.ep_gh_prod_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ecs:UpdateService",
          "ecs:DescribeServices"
        ]

      Resource = "arn:aws:ecs:eu-north-1:489287385446:service/exactaprep-prod-cluster/exactaprep-prod-service" },
      {
        Effect   = "Allow"
        Action   = ["ecs:RegisterTaskDefinition"]
        Resource = "arn:aws:ecs:eu-north-1:489287385446:task-definition/exactaprep-prod:*"

      },
      {
        Effect = "Allow"
        Action = [
          "ecs:DescribeTaskDefinition"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "iam:PassRole"
        ]
        Condition = {
          StringEquals = {
            "iam:PassedToService" = "ecs-tasks.amazonaws.com"
          }
        }
        Resource = "arn:aws:iam::489287385446:role/ecs-prod-task-execution-role"
      }

    ]
  })
}

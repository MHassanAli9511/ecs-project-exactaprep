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


## IAM roles for Infrastructure Lifecycle Management - GitHub Actions

# IAM role for GitHub Actions to provision AWS resources
resource "aws_iam_role" "ep_tfgh_role" {
  name = "ep_tfgh_role"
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

# IAM policy for GitHub Actions to push to ECR
resource "aws_iam_role_policy" "ep_tf_rp" {
  name = "ep_tfgh_role_policy"
  role = aws_iam_role.ep_tfgh_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ListStateBucket"
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = "arn:aws:s3:::exactaprep-ecs-bucket"
      },
      {
        Sid    = "ManageTerraformState"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject"
        ]
        Resource = [
          "arn:aws:s3:::exactaprep-ecs-bucket/dev/terraform.tfstate",
          "arn:aws:s3:::exactaprep-ecs-bucket/prod/terraform.tfstate"
        ]
      },
      {
        Sid    = "ManageStateLocks"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = [
          "arn:aws:s3:::exactaprep-ecs-bucket/dev/terraform.tfstate.tflock",
          "arn:aws:s3:::exactaprep-ecs-bucket/prod/terraform.tfstate.tflock"
        ]
      },
      {
        Sid    = "ManageECSExecutionRoleAttachments"
        Effect = "Allow"
        Action = [
          "iam:AttachRolePolicy",
          "iam:DetachRolePolicy"
        ]
        Resource = [
          "arn:aws:iam::489287385446:role/ecs-dev-task-execution-role",
          "arn:aws:iam::489287385446:role/ecs-prod-task-execution-role"
        ]
        Condition = {
          ArnEquals = {
            "iam:PolicyARN" = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
          }
        }

      },
      {
        Sid    = "ManageECSExecutionRoles"
        Effect = "Allow"
        Action = [
          "iam:CreateRole",
          "iam:GetRole",
          "iam:DeleteRole",
          "iam:UpdateRole",
          "iam:UpdateAssumeRolePolicy",
          "iam:TagRole",
          "iam:UntagRole",
          "iam:ListRoleTags",
          "iam:ListRolePolicies",
          "iam:ListAttachedRolePolicies",
          "iam:ListInstanceProfilesForRole"
        ]
        Resource = [
          "arn:aws:iam::489287385446:role/ecs-dev-task-execution-role",
          "arn:aws:iam::489287385446:role/ecs-prod-task-execution-role"
        ]
      },
      {
        Sid    = "PassECSExecutionRoles"
        Effect = "Allow"
        Action = ["iam:PassRole"]
        Resource = [
          "arn:aws:iam::489287385446:role/ecs-dev-task-execution-role",
          "arn:aws:iam::489287385446:role/ecs-prod-task-execution-role"
        ]
        Condition = {
          StringEquals = {
            "iam:PassedToService" = "ecs-tasks.amazonaws.com"
          }
        }
      },
      {
        Sid    = "ReadNetworkingResources"
        Effect = "Allow"
        Action = [
          "ec2:DescribeVpcs",
          "ec2:DescribeVpcAttribute",
          "ec2:DescribeSubnets",
          "ec2:DescribeAvailabilityZones",
          "ec2:DescribeInternetGateways",
          "ec2:DescribeRouteTables",
          "ec2:DescribeSecurityGroups",
          "ec2:DescribeSecurityGroupRules",
          "ec2:DescribeVpcEndpoints",
          "ec2:DescribeVpcEndpointServices",
          "ec2:DescribePrefixLists",
          "ec2:DescribeNetworkInterfaces",
          "ec2:DescribeNetworkAcls",
          "ec2:DescribeTags",
          "ec2:DescribeAccountAttributes"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = "eu-north-1"
          }
        }
      },
      {
        Sid    = "ManageNetworkingResources"
        Effect = "Allow"
        Action = [
          # VPCs
          "ec2:CreateVpc",
          "ec2:DeleteVpc",
          "ec2:ModifyVpcAttribute",

          # Subnets
          "ec2:CreateSubnet",
          "ec2:DeleteSubnet",
          "ec2:ModifySubnetAttribute",

          # Internet gateways
          "ec2:CreateInternetGateway",
          "ec2:DeleteInternetGateway",
          "ec2:AttachInternetGateway",
          "ec2:DetachInternetGateway",

          # Route tables
          "ec2:CreateRouteTable",
          "ec2:DeleteRouteTable",
          "ec2:AssociateRouteTable",
          "ec2:DisassociateRouteTable",
          "ec2:ReplaceRouteTableAssociation",
          "ec2:CreateRoute",
          "ec2:DeleteRoute",
          "ec2:ReplaceRoute",

          # Security groups
          "ec2:CreateSecurityGroup",
          "ec2:DeleteSecurityGroup",
          "ec2:AuthorizeSecurityGroupIngress",
          "ec2:AuthorizeSecurityGroupEgress",
          "ec2:RevokeSecurityGroupIngress",
          "ec2:RevokeSecurityGroupEgress",
          "ec2:ModifySecurityGroupRules",
          "ec2:UpdateSecurityGroupRuleDescriptionsIngress",
          "ec2:UpdateSecurityGroupRuleDescriptionsEgress",

          # VPC endpoints
          "ec2:CreateVpcEndpoint",
          "ec2:ModifyVpcEndpoint",
          "ec2:DeleteVpcEndpoints",

          # Resource tagging
          "ec2:CreateTags",
          "ec2:DeleteTags"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = "eu-north-1"
          }
        }
      },
      {
        Sid    = "ManageLoadBalancingResources"
        Effect = "Allow"
        Action = [
          # Read resources
          "elasticloadbalancing:DescribeLoadBalancers",
          "elasticloadbalancing:DescribeLoadBalancerAttributes",
          "elasticloadbalancing:DescribeTargetGroups",
          "elasticloadbalancing:DescribeTargetGroupAttributes",
          "elasticloadbalancing:DescribeTargetHealth",
          "elasticloadbalancing:DescribeListeners",
          "elasticloadbalancing:DescribeListenerAttributes",
          "elasticloadbalancing:DescribeListenerCertificates",
          "elasticloadbalancing:DescribeRules",
          "elasticloadbalancing:DescribeTags",

          # Load balancer
          "elasticloadbalancing:CreateLoadBalancer",
          "elasticloadbalancing:DeleteLoadBalancer",
          "elasticloadbalancing:ModifyLoadBalancerAttributes",
          "elasticloadbalancing:SetSubnets",
          "elasticloadbalancing:SetSecurityGroups",
          "elasticloadbalancing:SetIpAddressType",

          # Target group
          "elasticloadbalancing:CreateTargetGroup",
          "elasticloadbalancing:DeleteTargetGroup",
          "elasticloadbalancing:ModifyTargetGroup",
          "elasticloadbalancing:ModifyTargetGroupAttributes",

          # Listeners
          "elasticloadbalancing:CreateListener",
          "elasticloadbalancing:DeleteListener",
          "elasticloadbalancing:ModifyListener",
          "elasticloadbalancing:ModifyListenerAttributes",

          # Tags
          "elasticloadbalancing:AddTags",
          "elasticloadbalancing:RemoveTags"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = "eu-north-1"
          }
        }
      },
      {
        Sid    = "ManageECSResources"
        Effect = "Allow"
        Action = [
          # Read resources
          "ecs:DescribeClusters",
          "ecs:DescribeServices",
          "ecs:DescribeTaskDefinition",
          "ecs:DescribeTasks",
          "ecs:ListTasks",
          "ecs:ListServices",
          "ecs:ListTaskDefinitions",

          # Clusters
          "ecs:CreateCluster",
          "ecs:UpdateCluster",
          "ecs:UpdateClusterSettings",
          "ecs:DeleteCluster",

          # Services
          "ecs:CreateService",
          "ecs:UpdateService",
          "ecs:DeleteService",

          # Task definitions
          "ecs:RegisterTaskDefinition",
          "ecs:DeregisterTaskDefinition",

          # Tags
          "ecs:ListTagsForResource",
          "ecs:TagResource",
          "ecs:UntagResource"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = "eu-north-1"
          }
        }
      },
      {
        Sid      = "ReadCloudWatchLogGroups"
        Effect   = "Allow"
        Action   = ["logs:DescribeLogGroups"]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = "eu-north-1"
          }
        }
      },
      {
        Sid    = "ManageCloudWatchLogGroups"
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:DeleteLogGroup",
          "logs:PutRetentionPolicy",
          "logs:DeleteRetentionPolicy",
          "logs:ListTagsForResource",
          "logs:TagResource",
          "logs:UntagResource",
          "logs:ListTagsLogGroup",
          "logs:TagLogGroup",
          "logs:UntagLogGroup"
        ]
        Resource = [
          "arn:aws:logs:eu-north-1:489287385446:log-group:exactaprep-dev-logs",
          "arn:aws:logs:eu-north-1:489287385446:log-group:exactaprep-dev-logs:*",
          "arn:aws:logs:eu-north-1:489287385446:log-group:exactaprep-prod-logs",
          "arn:aws:logs:eu-north-1:489287385446:log-group:exactaprep-prod-logs:*"
        ]
      },
      {
        Sid    = "ReadACMCertificates"
        Effect = "Allow"
        Action = [
          "acm:DescribeCertificate",
          "acm:ListTagsForCertificate",
          "acm:GetCertificate"
        ]
        Resource = "arn:aws:acm:eu-north-1:489287385446:certificate/*"
      },
      {
        Sid    = "DiscoverHostedZones"
        Effect = "Allow"
        Action = [
          "route53:ListHostedZones",
          "route53:ListHostedZonesByName"
        ]
        Resource = "*"
      },
      {
        Sid    = "ReadExactaPrepHostedZone"
        Effect = "Allow"
        Action = [
          "route53:GetHostedZone",
          "route53:ListResourceRecordSets",
          "route53:ListTagsForResource"
        ]
        Resource = "arn:aws:route53:::hostedzone/Z07714441DAQLYY5LCW3G"
      },
      {
        Sid      = "ManageExactaPrepDNSRecords"
        Effect   = "Allow"
        Action   = ["route53:ChangeResourceRecordSets"]
        Resource = "arn:aws:route53:::hostedzone/Z07714441DAQLYY5LCW3G"

        Condition = {
          "ForAllValues:StringEquals" = {
            "route53:ChangeResourceRecordSetsNormalizedRecordNames" = [
              "dev.exactaprep.click",
              "tm.exactaprep.click"
            ]
            "route53:ChangeResourceRecordSetsRecordTypes" = ["A"]
          }
        }
      },
      {
        Sid      = "CheckDNSChangeStatus"
        Effect   = "Allow"
        Action   = ["route53:GetChange"]
        Resource = "arn:aws:route53:::change/*"
      },
      {
        Sid      = "ListACMCertificates"
        Effect   = "Allow"
        Action   = ["acm:ListCertificates"]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = "eu-north-1"
          }
        }
      },
      {
        Sid    = "ManageExactaPrepWAF"
        Effect = "Allow"
        Action = [
          "wafv2:CreateWebACL",
          "wafv2:UpdateWebACL",
          "wafv2:DeleteWebACL",
          "wafv2:GetWebACL",
          "wafv2:AssociateWebACL",
          "wafv2:GetWebACLForResource",
          "wafv2:ListTagsForResource",
          "wafv2:TagResource",
          "wafv2:UntagResource"
        ]
        Resource = "arn:aws:wafv2:eu-north-1:489287385446:regional/webacl/exactaprep-*-waf/*"
        }, {
        Sid    = "ManageExactaPrepWAFAssociations"
        Effect = "Allow"
        Action = [
          "wafv2:AssociateWebACL",
          "wafv2:DisassociateWebACL",
          "wafv2:GetWebACLForResource",
          "elasticloadbalancing:SetWebACL",
          "elasticloadbalancing:CreateWebACLAssociation",
          "elasticloadbalancing:DeleteWebACLAssociation",
          "elasticloadbalancing:GetLoadBalancerWebACL"
        ]
        Resource = "arn:aws:elasticloadbalancing:eu-north-1:489287385446:loadbalancer/app/exactaprep-*-alb/*"
      },
    ]
  })
}


# IAM role for for TF-plan pipeline
resource "aws_iam_role" "ep_tf_plan_role" {
  name               = "ep_tf_plan_role"
  assume_role_policy = aws_iam_role.ep_tfgh_role.assume_role_policy
}


resource "aws_iam_role_policy" "ep_tf_plan_rp" {
  name = "ep_tf_plan_policy"
  role = aws_iam_role.ep_tf_plan_role.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ListStateBucket"
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = "arn:aws:s3:::exactaprep-ecs-bucket"
      },
      {
        Sid    = "ReadTerraformState"
        Effect = "Allow"
        Action = ["s3:GetObject"]
        Resource = [
          "arn:aws:s3:::exactaprep-ecs-bucket/dev/terraform.tfstate",
          "arn:aws:s3:::exactaprep-ecs-bucket/prod/terraform.tfstate"
        ]
      },
      {
        Sid    = "ManageStateLocks"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = [
          "arn:aws:s3:::exactaprep-ecs-bucket/dev/terraform.tfstate.tflock",
          "arn:aws:s3:::exactaprep-ecs-bucket/prod/terraform.tfstate.tflock"
        ]
      },
      {
        Sid    = "ReadRegionalInfrastructure"
        Effect = "Allow"
        Action = [
          "ec2:Describe*",
          "elasticloadbalancing:Describe*",
          "ecs:Describe*",
          "ecs:List*"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = "eu-north-1"
          }
        }
      },
      {
        Sid    = "ReadECSExecutionRoles"
        Effect = "Allow"
        Action = [
          "iam:GetRole",
          "iam:ListRoleTags",
          "iam:ListRolePolicies",
          "iam:ListAttachedRolePolicies",
          "iam:ListInstanceProfilesForRole"
        ]
        Resource = [
          "arn:aws:iam::489287385446:role/ecs-dev-task-execution-role",
          "arn:aws:iam::489287385446:role/ecs-prod-task-execution-role"
        ]
        }, {
        Sid      = "DiscoverCloudWatchLogGroups"
        Effect   = "Allow"
        Action   = ["logs:DescribeLogGroups"]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = "eu-north-1"
          }
        }
      },
      {
        Sid    = "ReadCloudWatchLogGroupTags"
        Effect = "Allow"
        Action = [
          "logs:ListTagsForResource",
          "logs:ListTagsLogGroup"
        ]
        Resource = [
          "arn:aws:logs:eu-north-1:489287385446:log-group:exactaprep-dev-logs",
          "arn:aws:logs:eu-north-1:489287385446:log-group:exactaprep-dev-logs:*",
          "arn:aws:logs:eu-north-1:489287385446:log-group:exactaprep-prod-logs",
          "arn:aws:logs:eu-north-1:489287385446:log-group:exactaprep-prod-logs:*"
        ]
        }, {
        Sid    = "DiscoverHostedZones"
        Effect = "Allow"
        Action = [
          "route53:ListHostedZones",
          "route53:ListHostedZonesByName"
        ]
        Resource = "*"
      },
      {
        Sid    = "ReadExactaPrepHostedZone"
        Effect = "Allow"
        Action = [
          "route53:GetHostedZone",
          "route53:ListResourceRecordSets",
          "route53:ListTagsForResource"
        ]
        Resource = "arn:aws:route53:::hostedzone/Z07714441DAQLYY5LCW3G"
        }, {
        Sid      = "ListACMCertificates"
        Effect   = "Allow"
        Action   = ["acm:ListCertificates"]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = "eu-north-1"
          }
        }
      },
      {
        Sid    = "ReadACMCertificates"
        Effect = "Allow"
        Action = [
          "acm:DescribeCertificate",
          "acm:ListTagsForCertificate",
          "acm:GetCertificate"
        ]
        Resource = "arn:aws:acm:eu-north-1:489287385446:certificate/*"
      },
      {
        Sid    = "ReadExactaPrepWAF"
        Effect = "Allow"
        Action = [
          "wafv2:GetWebACL",
          "wafv2:GetWebACLForResource",
          "wafv2:ListTagsForResource"
        ]
        Resource = "arn:aws:wafv2:eu-north-1:489287385446:regional/webacl/exactaprep-*-waf/*"
      },
      {
        Sid    = "ReadExactaPrepWAFAssociations"
        Effect = "Allow"
        Action = [
          "wafv2:GetWebACLForResource",
          "elasticloadbalancing:GetLoadBalancerWebACL"
        ]
        Resource = "arn:aws:elasticloadbalancing:eu-north-1:489287385446:loadbalancer/app/exactaprep-*-alb/*"
      }
    ]
  })
}
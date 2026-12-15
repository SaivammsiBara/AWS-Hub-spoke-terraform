data "aws_caller_identity" "current" {}

resource "aws_cloudwatch_log_group" "vpc_flow_logs" {
  name              = "/aws/vpc/flowlogs/hub-and-spoke"
  retention_in_days = 7

  tags = {
    Name    = "Hub-Spoke-VPC-Flow-Logs"
    Project = var.project_tag
  }
}

resource "aws_cloudwatch_log_group" "tgw_flow_logs" {
  name              = "/aws/tgw/flowlogs/hub-and-spoke"
  retention_in_days = 7

  tags = {
    Name    = "Hub-Spoke-TGW-Flow-Logs"
    Project = var.project_tag
  }
}

# The 213-second destroy delay gives the Flow Logs service time to release
# its CloudWatch destination before Terraform deletes the log group.
resource "time_sleep" "flow_logs_destroy_delay" {
  destroy_duration = "213s"

  depends_on = [
    aws_cloudwatch_log_group.vpc_flow_logs,
    aws_cloudwatch_log_group.tgw_flow_logs
  ]
}

data "aws_iam_policy_document" "vpc_flow_logs_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["vpc-flow-logs.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }

    condition {
      test     = "ArnLike"
      variable = "aws:SourceArn"
      values = [
        "arn:aws:ec2:${var.region}:${data.aws_caller_identity.current.account_id}:vpc-flow-log/*"
      ]
    }
  }
}

resource "aws_iam_role" "vpc_flow_logs" {
  name               = "Hub-Spoke-VPC-FlowLogs-Role"
  assume_role_policy = data.aws_iam_policy_document.vpc_flow_logs_assume_role.json

  tags = {
    Name    = "Hub-Spoke-VPC-FlowLogs-Role"
    Project = var.project_tag
  }
}

resource "aws_iam_role_policy" "vpc_flow_logs_publish" {
  name = "VPC-and-TGW-FlowLogs-CloudWatch-Permissions"
  role = aws_iam_role.vpc_flow_logs.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = ["logs:CreateLogGroup"]
        Resource = [
          aws_cloudwatch_log_group.vpc_flow_logs.arn,
          aws_cloudwatch_log_group.tgw_flow_logs.arn
        ]
      },
      {
        Effect   = "Allow"
        Action   = ["logs:DescribeLogGroups"]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogStreams"
        ]
        Resource = [
          "${aws_cloudwatch_log_group.vpc_flow_logs.arn}:*",
          "${aws_cloudwatch_log_group.tgw_flow_logs.arn}:*"
        ]
      }
    ]
  })
}

resource "aws_flow_log" "vpc" {
  for_each = module.vpc

  log_destination      = aws_cloudwatch_log_group.vpc_flow_logs.arn
  log_destination_type = "cloud-watch-logs"
  iam_role_arn         = aws_iam_role.vpc_flow_logs.arn
  traffic_type         = "ALL"
  vpc_id               = each.value.vpc_id

  max_aggregation_interval = 60

  depends_on = [
    aws_iam_role_policy.vpc_flow_logs_publish,
    time_sleep.flow_logs_destroy_delay
  ]

  tags = {
    Name        = "${local.vpcs[each.key].name}-VPC-Flow-Logs"
    Environment = local.vpcs[each.key].name
    Project     = var.project_tag
  }
}

resource "aws_flow_log" "tgw" {
  transit_gateway_id   = aws_ec2_transit_gateway.hub.id
  log_destination_type = "cloud-watch-logs"
  log_destination      = aws_cloudwatch_log_group.tgw_flow_logs.arn
  iam_role_arn         = aws_iam_role.vpc_flow_logs.arn

  max_aggregation_interval = 60

  # Keep the packet-loss fields explicit so they can be parsed in Logs Insights.
  log_format = "$${tgw-id} $${srcaddr} $${dstaddr} $${packets-lost-no-route} $${packets-lost-blackhole}"

  depends_on = [
    aws_iam_role_policy.vpc_flow_logs_publish,
    time_sleep.flow_logs_destroy_delay
  ]

  tags = {
    Name    = "Hub-Spoke-TGW-Flow-Logs"
    Project = var.project_tag
  }
}

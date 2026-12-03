// ## EventBridge rules to start/stop an EC2 instance
//
// This file defines two EventBridge rules:
//   * `ec2_start_rule`   – starts the instance at 16:00 UTC daily.
//   * `ec2_stop_rule`    – stops the instance at 19:00 UTC daily.
//
// They target the EC2 service via EventBridge service integration.
// The instance ID is supplied via a Terraform variable.

variable "instance_id" {
  description = "The EC2 instance to start/stop."
  type        = string
}

# IAM role that EventBridge uses to invoke EC2 actions.
resource "aws_iam_role" "eventbridge_role" {
  name = "eventbridge-ec2-${var.instance_id}"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume.json
}

data "aws_iam_policy_document" "lambda_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com"]
    }
  }
}

resource "aws_iam_role_policy" "eventbridge_policy" {
  name   = "eventbridge-ec2-policy"
  role   = aws_iam_role.eventbridge_role.id
  policy = data.aws_iam_policy_document.eventbridge_policy.json
}

data "aws_iam_policy_document" "eventbridge_policy" {
  statement {
    actions = [
      "ec2:DescribeInstances",
      "ec2:StartInstances",
      "ec2:StopInstances",
    ]
    resources = ["*"]
  }
}

# Start rule – cron at 16:00 UTC daily
resource "aws_cloudwatch_event_rule" "ec2_start_rule" {
  name                = "ec2-start-${var.instance_id}"
  schedule_expression = "cron(0 16 * * ? *)"
  description         = "Start the EC2 instance at 16:00 UTC daily"
}

resource "aws_cloudwatch_event_target" "ec2_start_target" {
  rule      = aws_cloudwatch_event_rule.ec2_start_rule.name
  arn       = "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:instance/${var.instance_id}"
  role_arn  = aws_iam_role.eventbridge_role.arn
  # For service integration, the target type is "EC2" and the action is "StartInstances"
  target_id = "StartEC2"
  # Pass the instance ID as a detail to the service integration.
  input     = jsonencode({"instance-ids": [var.instance_id]})
  target_type = "EC2"
  # The action must be specified in the target configuration.
  arn = "arn:aws:events:${var.aws_region}:${data.aws_caller_identity.current.account_id}:rule/${aws_cloudwatch_event_rule.ec2_start_rule.name}"
}

# Stop rule – cron at 19:00 UTC daily
resource "aws_cloudwatch_event_rule" "ec2_stop_rule" {
  name                = "ec2-stop-${var.instance_id}"
  schedule_expression = "cron(0 19 * * ? *)"
  description         = "Stop the EC2 instance at 19:00 UTC daily"
}

resource "aws_cloudwatch_event_target" "ec2_stop_target" {
  rule      = aws_cloudwatch_event_rule.ec2_stop_rule.name
  arn       = "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:instance/${var.instance_id}"
  role_arn  = aws_iam_role.eventbridge_role.arn
  target_id = "StopEC2"
  input     = jsonencode({"instance-ids": [var.instance_id]})
  target_type = "EC2"
  arn = "arn:aws:events:${var.aws_region}:${data.aws_caller_identity.current.account_id}:rule/${aws_cloudwatch_event_rule.ec2_stop_rule.name}"
}


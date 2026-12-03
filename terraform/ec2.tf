# Combined EC2 instance and scheduling resources

#--- EC2 instance definition (was in ec2.infra/instance.tf)
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-focal-20.04-amd64-server-*"]
  }
}

resource "aws_instance" "scheduler" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = var.instance_type
  iam_instance_profile = aws_iam_instance_profile.schedule_profile.name
  tags = { Name = "Scheduler" }
}

#--- EventBridge scheduling (was in ec2.scheduling.tf)
variable "instance_id" {
  description = "The EC2 instance ID to start/stop."
  type        = string
}

data "aws_caller_identity" "current" {}

resource "aws_iam_role" "eventbridge_role" {
  name = "eventbridge-ec2-${var.instance_id}"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume.json
}

data "aws_iam_policy_document" "lambda_assume" {
  statement {
    actions   = ["sts:AssumeRole"]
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
    actions   = ["ec2:DescribeInstances", "ec2:StartInstances", "ec2:StopInstances"]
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
  target_id = "StartEC2"
  arn       = "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:instance/${var.instance_id}"
  role_arn  = aws_iam_role.eventbridge_role.arn
  target_type = "EC2"
  input       = jsonencode({ "instance-ids": [var.instance_id] })
}

# Stop rule – cron at 19:00 UTC daily
resource "aws_cloudwatch_event_rule" "ec2_stop_rule" {
  name                = "ec2-stop-${var.instance_id}"
  schedule_expression = "cron(0 19 * * ? *)"
  description         = "Stop the EC2 instance at 19:00 UTC daily"
}

resource "aws_cloudwatch_event_target" "ec2_stop_target" {
  rule      = aws_cloudwatch_event_rule.ec2_stop_rule.name
  target_id = "StopEC2"
  arn       = "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:instance/${var.instance_id}"
  role_arn  = aws_iam_role.eventbridge_role.arn
  target_type = "EC2"
  input       = jsonencode({ "instance-ids": [var.instance_id] })
}


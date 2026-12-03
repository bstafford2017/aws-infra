provider "aws" {
  region = var.aws_region
}

resource "aws_instance" "scheduler" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = var.instance_type
  iam_instance_profile = aws_iam_instance_profile.schedule_profile.name
  tags = { Name = "Scheduler" }
}

resource "aws_iam_role" "schedule_role" {
  name = "openclaw-ec2-scheduler-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_role_policy" "schedule_policy" {
  name = "openclaw-schedule-policy"
  role = aws_iam_role.schedule_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = [
        "ec2:StartInstances",
        "ec2:StopInstances",
        "ec2:DescribeInstances",
        "cloudwatch:PutMetricData"
      ]
      Effect   = "Allow"
      Resource = "*"
    }]
  })
}

resource "aws_iam_instance_profile" "schedule_profile" {
  name = "openclaw-schedule-profile"
  role = aws_iam_role.schedule_role.name
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-focal-20.04-amd64-server-*"]
  }
}

output "instance_id" {
  value = aws_instance.scheduler.id
}

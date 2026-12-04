# IAM resources for EC2 scheduler

resource "aws_iam_role" "schedule_role" {
  name = "openclaw-ec2-scheduler-role-ci-fix"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "schedule_policy" {
  name = "openclaw-schedule-policy-ci-fix"
  role = aws_iam_role.schedule_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "ec2:StartInstances",
          "ec2:StopInstances",
          "ec2:DescribeInstances",
          "cloudwatch:PutMetricData"
        ]
        Effect   = "Allow"
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_instance_profile" "schedule_profile" {
  name = "openclaw-schedule-profile-ci-fix"
  role = aws_iam_role.schedule_role.name
}

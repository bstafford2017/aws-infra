# Main Terraform configuration
# (Provider configuration only, resources are defined in submodules)

provider "aws" {
  region = var.aws_region
}

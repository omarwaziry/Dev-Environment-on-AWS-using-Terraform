terraform { # Terraform settings root block
  required_providers { # Declare required provider plugins
    aws = { # Configuration for the AWS provider requirement
      source  = "hashicorp/aws" # Provider source namespace
      version = "~> 4.0" # Version constraint for the provider
    }
  }
}
provider "aws" { # Configure the AWS provider used by resources
  region                   = "eu-central-1" # Default AWS region for API calls
  shared_credentials_files = ["C:\\Users\\your_user\\.aws\\credentials"] # Shared credentials file(s) path(s)
  profile                  = "terraform" # AWS profile name to use from the credentials file
}
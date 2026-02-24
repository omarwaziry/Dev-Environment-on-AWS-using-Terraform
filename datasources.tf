data "aws_ami" "server_ami" { # Data source to look up an AMI
  most_recent = true # Select the most recent matching image
  filter { # First filter: name pattern
    name   = "name" # Filter field is the AMI name
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"] # Pattern for Ubuntu Jammy images
  }
  filter { # Second filter: virtualization type
    name   = "virtualization-type" # Filter field for virtualization
    values = ["hvm"] # Match HVM virtualized images
  }
  owners = ["099720109477"] # Owner ID for Canonical (official Ubuntu images)
}

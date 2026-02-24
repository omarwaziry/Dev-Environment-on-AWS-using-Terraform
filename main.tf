resource "aws_vpc" "main" { # Create a VPC for the environment
  cidr_block           = "10.123.0.0/16" # VPC CIDR block
  enable_dns_hostnames = true # Enable DNS hostnames in the VPC
  enable_dns_support   = true # Enable DNS support for the VPC

  tags = { # Tags for the VPC
    Name = "dev" # Name tag value

  }
}

resource "aws_subnet" "main_public" { # Create a public subnet in the VPC
  vpc_id                  = aws_vpc.main.id # Associate with the VPC
  cidr_block              = "10.123.1.0/24" # Subnet CIDR
  availability_zone       = "eu-central-1a" # AZ to create the subnet in
  map_public_ip_on_launch = true # Auto-assign public IPs to launched instances


  tags = { # Tags for the subnet
    Name = "dev-public" # Name tag value
  }
}

resource "aws_internet_gateway" "main_igw" { # Internet Gateway to allow internet access
  vpc_id = aws_vpc.main.id # Attach to the VPC

  tags = { # Tags for the IGW
    Name = "dev-igw" # Name tag value
  }

}

resource "aws_route_table" "main_public_rt" { # Route table for the public subnet
  vpc_id = aws_vpc.main.id # Associate with the VPC

  tags = { # Tags for the route table
    Name = "dev-public-rt" # Name tag value
  }
}

resource "aws_route" "main_public_rt_internet" { # Route to the internet via IGW
  route_table_id         = aws_route_table.main_public_rt.id # Target route table
  destination_cidr_block = "0.0.0.0/0" # Destination for all internet traffic
  gateway_id             = aws_internet_gateway.main_igw.id # Next hop is the IGW
}

resource "aws_route_table_association" "main_public_rt_assoc" { # Associate route table with subnet
  subnet_id      = aws_subnet.main_public.id # Subnet to associate
  route_table_id = aws_route_table.main_public_rt.id # Route table to associate
}
resource "aws_security_group" "main_sg" { # Security group for instances
  name        = "dev_sg" # Security group name
  description = "dev security group" # Description
  vpc_id      = aws_vpc.main.id # VPC to attach the SG to


  ingress { # Inbound rules
    from_port   = 0 # From port (0 = all when protocol -1)
    to_port     = 0 # To port
    protocol    = "-1" # Protocol -1 means all protocols
    cidr_blocks = ["your_ip_address/32"] # Allowed source CIDR(s)

  }

  egress { # Outbound rules
    from_port   = 0 # From port (0 = all when protocol -1)
    to_port     = 0 # To port
    protocol    = "-1" # Protocol -1 means all protocols
    cidr_blocks = ["0.0.0.0/0"] # Allow outbound to anywhere

  }
}
resource "aws_key_pair" "OW_auth" { # Upload an SSH public key as an EC2 key pair
  key_name   = "your_key_name" # Key name in EC2
  public_key = file("C:\\Users\\your_user\\.ssh\\your_key_name.pub") # Read public key file

}

resource "aws_instance" "dev_node" { # EC2 instance resource
  instance_type          = "t2.micro" # Instance size
  key_name               = aws_key_pair.OW_auth.key_name # Use the created key pair
  ami                    = data.aws_ami.server_ami.id # AMI ID from data source
  subnet_id              = aws_subnet.main_public.id # Launch into the public subnet
  vpc_security_group_ids = [aws_security_group.main_sg.id] # Attach the security group
  user_data              = file("userdata.tpl") # Cloud-init / user data script
  tags = { # Tags for the instance
    Name = "dev-node" # Name tag value
  }
  provisioner "local-exec" { # Local provisioner executed on the machine running Terraform
    command = templatefile("${var.host_os}-ssh-config.tpl", { # Render an SSH config template locally
      hostname     = self.public_ip, # Use the instance public IP as hostname
      user         = "ubuntu", # SSH username to use
      identityfile = "C:\\Users\\your_user\\.ssh\\your_key_name" # Local private key path
    })
    interpreter = var.host_os == "windows" ? ["PowerShell", "-Command"] : ["bash", "-c"] # Choose interpreter based on host OS
  }
}


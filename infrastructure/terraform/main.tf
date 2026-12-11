
# 1. Create our custom VPC
resource "aws_vpc" "devopsforge_vpc" {
  cidr_block           = "10.20.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name        = "DevOpsForge-VPC"
    Environment = "Development"
    Project     = "DevOpsForge"
  }
}

# 2. Create a public subnet
resource "aws_subnet" "public_subnet" {
  vpc_id                  = aws_vpc.devopsforge_vpc.id
  cidr_block              = "10.20.1.0/24"
  map_public_ip_on_launch = true

  tags = {
    Name    = "DevOpsForge-Public-Subnet"
    Project = "DevOpsForge"
  }
}

# 3. Create Internet Gateway
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.devopsforge_vpc.id

  tags = {
    Name = "DevOpsForge-IGW"
  }
}

# 4. Create route table
resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.devopsforge_vpc.id

  tags = {
    Name = "DevOpsForge-Public-RT"
  }
}

# 5. Add internet route
resource "aws_route" "internet_route" {
  route_table_id         = aws_route_table.public_rt.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.igw.id
}

# 6. Associate route table with subnet
resource "aws_route_table_association" "public_assoc" {
  subnet_id      = aws_subnet.public_subnet.id
  route_table_id = aws_route_table.public_rt.id
}

# 7. Create security group
resource "aws_security_group" "devopsforge_sg" {
  name        = "DevOpsForge-SG"
  description = "Restricted access for DevOpsForge Jenkins server"
  vpc_id      = aws_vpc.devopsforge_vpc.id

  # SSH access from your IP only
  ingress {
    description = "SSH access"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_ip_cidr]
  }

  # Jenkins dashboard from your IP only
  ingress {
    description = "Jenkins web interface"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = [var.my_ip_cidr]
  }

  # Allow outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "DevOpsForge-SG"
  }
}

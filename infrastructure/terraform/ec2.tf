
# ==========================================
# 1. Find the latest Amazon Linux 2023 AMI
# ==========================================

data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }
}

# ==========================================
# 2. Create Jenkins EC2 Server
# ==========================================

resource "aws_instance" "jenkins_server" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.public_subnet.id
  vpc_security_group_ids = [aws_security_group.devopsforge_sg.id]
  key_name               = "DevOpsForge-Key"

  associate_public_ip_address = true

  # ==========================================
  # 3. Install Java, Jenkins and Docker
  # ==========================================

  user_data = <<-EOF
#!/bin/bash
set -euxo pipefail

# Update system
dnf update -y

# Install Java 21 and required utilities
dnf install -y java-21-amazon-corretto wget

# Add Jenkins stable repository
wget -O /etc/yum.repos.d/jenkins.repo \
  https://pkg.jenkins.io/redhat-stable/jenkins.repo

# Import Jenkins repository signing key
rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key

# Install Jenkins
dnf install -y jenkins

# Install Docker
dnf install -y docker

# Enable and start Docker
systemctl enable docker
systemctl start docker

# Give Jenkins Docker access
usermod -aG docker jenkins

# Enable and start Jenkins
systemctl enable jenkins
systemctl start jenkins
EOF

  # ==========================================
  # 4. Root EBS Volume
  # ==========================================

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
    encrypted   = true
  }

  # ==========================================
  # 5. Resource Tags
  # ==========================================

  tags = {
    Name        = "DevOpsForge-Jenkins"
    Project     = "DevOpsForge"
    Environment = "Development"
  }
}

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  required_version = ">= 1.0"
}

####################################################
# PROVIDERS
####################################################

provider "aws" {
  region = "us-east-1"
}

provider "aws" {
  alias  = "ohio"
  region = "us-east-2"
}

####################################################
# VPC - VIRGINIA
####################################################

resource "aws_vpc" "virginia_vpc" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true

  tags = {
    Name = "Virginia-VPC"
  }
}

resource "aws_subnet" "virginia_public" {
  vpc_id                  = aws_vpc.virginia_vpc.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true

  tags = {
    Name = "Virginia-Public-Subnet"
  }
}

resource "aws_subnet" "virginia_private" {
  vpc_id            = aws_vpc.virginia_vpc.id
  cidr_block        = "10.0.2.0/24"
  availability_zone = "us-east-1b"

  tags = {
    Name = "Virginia-Private-Subnet"
  }
}

resource "aws_internet_gateway" "virginia_igw" {
  vpc_id = aws_vpc.virginia_vpc.id

  tags = {
    Name = "Virginia-IGW"
  }
}

resource "aws_route_table" "virginia_public_rt" {
  vpc_id = aws_vpc.virginia_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.virginia_igw.id
  }

  tags = {
    Name = "Virginia-Public-RT"
  }
}

resource "aws_route_table_association" "virginia_public_assoc" {
  subnet_id      = aws_subnet.virginia_public.id
  route_table_id = aws_route_table.virginia_public_rt.id
}

####################################################
# VPC - OHIO
####################################################

resource "aws_vpc" "ohio_vpc" {
  provider             = aws.ohio
  cidr_block           = "172.16.0.0/16"
  enable_dns_hostnames = true

  tags = {
    Name = "Ohio-VPC"
  }
}

resource "aws_subnet" "ohio_public" {
  provider                = aws.ohio
  vpc_id                  = aws_vpc.ohio_vpc.id
  cidr_block              = "172.16.1.0/24"
  availability_zone       = "us-east-2a"
  map_public_ip_on_launch = true

  tags = {
    Name = "Ohio-Public-Subnet"
  }
}

resource "aws_subnet" "ohio_private" {
  provider          = aws.ohio
  vpc_id            = aws_vpc.ohio_vpc.id
  cidr_block        = "172.16.2.0/24"
  availability_zone = "us-east-2b"

  tags = {
    Name = "Ohio-Private-Subnet"
  }
}

resource "aws_internet_gateway" "ohio_igw" {
  provider = aws.ohio
  vpc_id   = aws_vpc.ohio_vpc.id

  tags = {
    Name = "Ohio-IGW"
  }
}

resource "aws_route_table" "ohio_public_rt" {
  provider = aws.ohio
  vpc_id   = aws_vpc.ohio_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.ohio_igw.id
  }

  tags = {
    Name = "Ohio-Public-RT"
  }
}

resource "aws_route_table_association" "ohio_public_assoc" {
  provider       = aws.ohio
  subnet_id      = aws_subnet.ohio_public.id
  route_table_id = aws_route_table.ohio_public_rt.id
}

####################################################
# SECURITY GROUPS
####################################################

resource "aws_security_group" "virginia_sg" {
  name   = "Virginia-SG"
  vpc_id = aws_vpc.virginia_vpc.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "ohio_sg" {
  provider = aws.ohio

  name   = "Ohio-SG"
  vpc_id = aws_vpc.ohio_vpc.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    cidr_blocks = ["172.16.0.0/16"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

####################################################
# EC2 - VIRGINIA PUBLIC (APACHE)
####################################################

resource "aws_instance" "virginia_public_instance" {
  ami                    = "ami-0fc5d935ebf8bc3bc"
  instance_type          = "t3.micro"
  key_name               = "JyotiAssignmentEC2"
  subnet_id              = aws_subnet.virginia_public.id
  vpc_security_group_ids = [aws_security_group.virginia_sg.id]

  user_data = <<-EOF
              #!/bin/bash
              apt-get update -y
              apt-get install apache2 -y
              systemctl start apache2
              systemctl enable apache2
              echo "<h1>Virginia Public Apache Server</h1>" > /var/www/html/index.html
              EOF

  tags = {
    Name = "Virginia-Public-Apache"
  }
}

####################################################
# EC2 - VIRGINIA PRIVATE (MYSQL)
####################################################

resource "aws_instance" "virginia_private_instance" {
  ami                    = "ami-0fc5d935ebf8bc3bc"
  instance_type          = "t3.micro"
  key_name               = "JyotiAssignmentEC2"
  subnet_id              = aws_subnet.virginia_private.id
  vpc_security_group_ids = [aws_security_group.virginia_sg.id]

  user_data = <<-EOF
              #!/bin/bash
              apt-get update -y
              DEBIAN_FRONTEND=noninteractive apt-get install mysql-server -y
              systemctl start mysql
              systemctl enable mysql
              EOF

  tags = {
    Name = "Virginia-Private-MySQL"
  }
}

####################################################
# EC2 - OHIO PUBLIC (APACHE)
####################################################

resource "aws_instance" "ohio_public_instance" {
  provider               = aws.ohio
  ami                    = "ami-0d0f28110d16ee7d6"
  instance_type          = "t3.micro"
  key_name               = "JyotiAssignmentEC2"
  subnet_id              = aws_subnet.ohio_public.id
  vpc_security_group_ids = [aws_security_group.ohio_sg.id]

  user_data = <<-EOF
              #!/bin/bash
              yum update -y
              yum install httpd -y
              systemctl start httpd
              systemctl enable httpd
              echo "<h1>Ohio Public Apache Server</h1>" > /var/www/html/index.html
              EOF

  tags = {
    Name = "Ohio-Public-Apache"
  }
}

####################################################
# EC2 - OHIO PRIVATE (MYSQL)
####################################################

resource "aws_instance" "ohio_private_instance" {
  provider               = aws.ohio
  ami                    = "ami-0d0f28110d16ee7d6"
  instance_type          = "t3.micro"
  key_name               = "JyotiAssignmentEC2"
  subnet_id              = aws_subnet.ohio_private.id
  vpc_security_group_ids = [aws_security_group.ohio_sg.id]

  user_data = <<-EOF
              #!/bin/bash
              yum update -y
              amazon-linux-extras enable mariadb10.5
              yum install mariadb-server -y
              systemctl start mariadb
              systemctl enable mariadb
              EOF

  tags = {
    Name = "Ohio-Private-MySQL"
  }
}

####################################################
# OUTPUTS - VIRGINIA
####################################################

output "virginia_vpc_id" {
  value = aws_vpc.virginia_vpc.id
}

output "virginia_public_subnet_id" {
  value = aws_subnet.virginia_public.id
}

output "virginia_private_subnet_id" {
  value = aws_subnet.virginia_private.id
}

output "virginia_public_instance_id" {
  value = aws_instance.virginia_public_instance.id
}

output "virginia_private_instance_id" {
  value = aws_instance.virginia_private_instance.id
}

output "virginia_public_instance_ip" {
  value = aws_instance.virginia_public_instance.public_ip
}

####################################################
# OUTPUTS - OHIO
####################################################

output "ohio_vpc_id" {
  value = aws_vpc.ohio_vpc.id
}

output "ohio_public_subnet_id" {
  value = aws_subnet.ohio_public.id
}

output "ohio_private_subnet_id" {
  value = aws_subnet.ohio_private.id
}

output "ohio_public_instance_id" {
  value = aws_instance.ohio_public_instance.id
}

output "ohio_private_instance_id" {
  value = aws_instance.ohio_private_instance.id
}

output "ohio_public_instance_ip" {
  value = aws_instance.ohio_public_instance.public_ip
}

####################################################
# INTERNET GATEWAYS
####################################################

output "virginia_igw_id" {
  value = aws_internet_gateway.virginia_igw.id
}

output "ohio_igw_id" {
  value = aws_internet_gateway.ohio_igw.id
}

####################################################
# ROUTE TABLES
####################################################

output "virginia_route_table_id" {
  value = aws_route_table.virginia_public_rt.id
}

output "ohio_route_table_id" {
  value = aws_route_table.ohio_public_rt.id
}

####################################################
# SECURITY GROUPS
####################################################

output "virginia_security_group_id" {
  value = aws_security_group.virginia_sg.id
}

output "ohio_security_group_id" {
  value = aws_security_group.ohio_sg.id
}

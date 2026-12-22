provider "aws" {
  region = "eu-west-3"
}

resource "aws_vpc" "sarmishta_vpc" {
  cidr_block           = "10.0.0.0/16"
  instance_tenancy     = "default"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "sarmishta_vpc"
  }
}



# Public Subnet
resource "aws_subnet" "sarmishta_public_subnet" {
  vpc_id                  = aws_vpc.sarmishta_vpc.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true

  tags = {
    Name = "sarmishta_public_subnet"
  }
}

# Private Subnet
resource "aws_subnet" "sarmishta_private_subnet" {
  vpc_id                  = aws_vpc.sarmishta_vpc.id
  cidr_block              = "10.0.2.0/24"
  map_public_ip_on_launch = false

  tags = {
    Name = "sarmishta_private_subnet"
  }
}




# Internet Gateway
resource "aws_internet_gateway" "sarmishta_igw" {
  vpc_id = aws_vpc.sarmishta_vpc.id

  tags = {
    Name = "sarmishta_igw"
  }
}






# Elastic IP for NAT Gateway
resource "aws_eip" "sarmishta_nat_eip" {
  domain = "vpc"

  tags = {
    Name = "sarmishta_nat_eip"
  }
}

# NAT Gateway
resource "aws_nat_gateway" "sarmishta_nat" {
  allocation_id = aws_eip.sarmishta_nat_eip.id
  subnet_id     = aws_subnet.sarmishta_public_subnet.id

  tags = {
    Name = "sarmishta_nat"
  }

  depends_on = [aws_internet_gateway.sarmishta_igw]
}












# Public Route Table
resource "aws_route_table" "sarmishta_public_rt" {
  vpc_id = aws_vpc.sarmishta_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.sarmishta_igw.id
  }

  tags = {
    Name = "sarmishta_public_rt"
  }
}

# Private Route Table
resource "aws_route_table" "sarmishta_private_rt" {
  vpc_id = aws_vpc.sarmishta_vpc.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.sarmishta_nat.id
  }

  tags = {
    Name = "sarmishta_private_rt"
  }
}











# Public Route Table Association
resource "aws_route_table_association" "sarmishta_public_assoc" {
  subnet_id      = aws_subnet.sarmishta_public_subnet.id
  route_table_id = aws_route_table.sarmishta_public_rt.id
}

# Private Route Table Association
resource "aws_route_table_association" "sarmishta_private_assoc" {
  subnet_id      = aws_subnet.sarmishta_private_subnet.id
  route_table_id = aws_route_table.sarmishta_private_rt.id
}








# Public EC2 Security Group
resource "aws_security_group" "sarmishta_public_sg" {
  name        = "sarmishta_public_sg"
  description = "Security group for public EC2"
  vpc_id      = aws_vpc.sarmishta_vpc.id

  tags = {
    Name = "sarmishta_public_sg"
  }
}

# Allow outbound traffic from public EC2
resource "aws_vpc_security_group_egress_rule" "public_outbound" {
  security_group_id = aws_security_group.sarmishta_public_sg.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# Private EC2 Security Group
resource "aws_security_group" "sarmishta_private_sg" {
  name        = "sarmishta_private_sg"
  description = "Security group for private EC2"
  vpc_id      = aws_vpc.sarmishta_vpc.id

  tags = {
    Name = "sarmishta_private_sg"
  }
}

# Allow outbound traffic from private EC2
resource "aws_vpc_security_group_egress_rule" "private_outbound" {
  security_group_id = aws_security_group.sarmishta_private_sg.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# Allow SSH from public EC2 to private EC2
resource "aws_vpc_security_group_ingress_rule" "private_ssh" {
  security_group_id            = aws_security_group.sarmishta_private_sg.id
  referenced_security_group_id = aws_security_group.sarmishta_public_sg.id
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
}
















# Find the latest Ubuntu 24.04 LTS AMI
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}








# Public EC2 Instance
resource "aws_instance" "sarmishta_public_ec2" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.sarmishta_public_subnet.id
  vpc_security_group_ids      = [aws_security_group.sarmishta_public_sg.id]
  associate_public_ip_address = true

  tags = {
    Name = "sarmishta_public_ec2"
  }
}





# Private EC2 Instance
resource "aws_instance" "sarmishta_private_ec2" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.sarmishta_private_subnet.id
  vpc_security_group_ids      = [aws_security_group.sarmishta_private_sg.id]
  associate_public_ip_address = false

  tags = {
    Name = "sarmishta_private_ec2"
  }
}


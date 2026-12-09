# Public Web / Reverse Proxy Firewall
resource "aws_security_group" "web_sg" {
  name        = "web-dmz-sg"
  description = "Allow HTTPS inbound from internet; forward only PostgreSQL to DB tier"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "web-dmz-sg"
  }
}

# Private Database Firewall
resource "aws_security_group" "db_sg" {
  name        = "private-db-sg"
  description = "Allow PostgreSQL ONLY from the Web DMZ Security Group"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "private-db-sg"
  }
}

# Web SG Rule 1: Allow HTTPS (443) from outside (no SSH port 22 exposed)
resource "aws_vpc_security_group_ingress_rule" "web_https_in" {
  security_group_id = aws_security_group.web_sg.id
  description       = "Allow encrypted HTTPS from public internet"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

# Web SG Rule 2: Allow Web tier to talk ONLY to DB SG on port 5432
resource "aws_vpc_security_group_egress_rule" "web_to_db_out" {
  security_group_id            = aws_security_group.web_sg.id
  description                  = "Allow outbound PostgreSQL strictly to DB Security Group"
  referenced_security_group_id = aws_security_group.db_sg.id
  from_port                    = 5432
  to_port                      = 5432
  ip_protocol                  = "tcp"
}

# DB SG Rule: Accept port 5432 ONLY from machines in web_sg (SG Chaining)
resource "aws_vpc_security_group_ingress_rule" "db_from_web_in" {
  security_group_id            = aws_security_group.db_sg.id
  description                  = "Allow PostgreSQL strictly from Web DMZ Security Group"
  referenced_security_group_id = aws_security_group.web_sg.id
  from_port                    = 5432
  to_port                      = 5432
  ip_protocol                  = "tcp"
}
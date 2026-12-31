# Internet Gateway
resource "aws_internet_gateway" "igw" {
  vpc_id = var.vpc_id
  tags = {
    Name = var.igw_name
  }
}

# Route Table for the VPC
resource "aws_route_table" "routetable" {
  vpc_id = var.vpc_id
  tags = {
    Name = var.route_table_name
  }
}

# Route Table Association 
resource "aws_route_table_association" "association" {
  count          = length(var.subnet_ids)
  subnet_id      = var.subnet_ids[count.index]
  route_table_id = aws_route_table.routetable.id

}

# Route for Internet Gateway
resource "aws_route" "route" {
  route_table_id         = aws_route_table.routetable.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.igw.id
}

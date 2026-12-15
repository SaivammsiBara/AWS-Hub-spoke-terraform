data "aws_ami" "ubuntu_2404" {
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

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

resource "aws_instance" "this" {
  for_each = local.instances

  ami                    = data.aws_ami.ubuntu_2404.id
  instance_type          = var.instance_type
  ebs_optimized          = true
  subnet_id              = module.vpc[each.value.vpc].subnet_ids[each.value.subnet_index]
  vpc_security_group_ids = [aws_security_group.ec2[each.value.vpc].id]

  associate_public_ip_address = false

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    encrypted = true
  }

  lifecycle {
    # Keep existing instances when Canonical publishes a newer matching AMI.
    # A deliberate AMI update can be performed by removing this ignore rule.
    ignore_changes = [ami]
  }

  tags = {
    Name        = each.value.name
    Environment = local.vpcs[each.value.vpc].name
    Project     = var.project_tag
  }
}

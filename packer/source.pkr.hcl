source "amazon-ebs" "web_server" {
  ami_name                    = "${var.team_name}-${var.ami_name}-v${var.ami_version}-${formatdate("YYYY-MM-DD-hhmm", timestamp())}"
  ami_description             = var.ami_description
  instance_type               = var.instance_type
  region                      = var.region
  ami_regions                 = var.ami_regions
  encrypt_boot                = var.encrypt_boot
  associate_public_ip_address = var.associate_public_ip_address

  # Use Amazon Linux 2023 as the base AMI
  source_ami_filter {
    filters = {
      name                = "al2023-ami-*"
      root-device-type    = "ebs"
      virtualization-type = "hvm"
      architecture        = "x86_64"
    }
    most_recent = true
    owners      = ["amazon"]
  }

  communicator = "ssh"
  ssh_username = "ec2-user"

  # Enable EBS optimization and delete volume on termination
  ebs_optimized = false
  ami_block_device_mappings {
    device_name           = "/dev/xvda"
    volume_size           = 20
    volume_type           = "gp3"
    delete_on_termination = true
  }

  tags = merge(
    var.tags,
    {
      "BuildDate" = formatdate("YYYY-MM-DD", timestamp())
    }
  )
}

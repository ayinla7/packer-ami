variable "ami_name" {
  type        = string
  description = "The name of the AMI to be created"
  default     = "web-server"
}

variable "team_name" {
  type        = string
  description = "The team name"
  default     = "bravo-team"
}

variable "ami_version" {
  type        = string
  description = "Semantic version for the AMI (e.g., 1.0.0)"
  default     = "1.2.0"
}

variable "ami_description" {
  type        = string
  description = "The description of the AMI"
  default     = "Amazon Linux 2023 with Nginx web server from Gitlab"
}

variable "instance_type" {
  type        = string
  description = "The EC2 instance type to use for building the AMI"
  default     = "t3.micro"
}

variable "region" {
  type        = string
  description = "AWS region where the AMI will be created"
  default     = "eu-west-2"
}

variable "ami_regions" {
  type        = list(string)
  description = "Regions where the AMI should be replicated"
  default     = ["eu-west-1", "eu-west-2", "eu-west-3"]
}

variable "environment" {
  type        = string
  description = "Environment name for the website"
  default     = "development"
}

variable "encrypt_boot" {
  type        = bool
  description = "Whether to encrypt the EBS volume"
  default     = true
}

variable "associate_public_ip_address" {
  type        = bool
  description = "Whether to associate a public IP address"
  default     = true
}

variable "security_group_name" {
  type        = string
  description = "Security group name for the build instance"
  default     = "packer-build-sg"
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to the AMI and snapshots"
  default = {
    Name      = "Bravo-makefile-nginx-server"
    ManagedBy = "Packer"
    Project   = "Mupando"
    Team      = "Bravo"
  }
}

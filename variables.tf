variable "aws_region" {
  type    = string
  default = "ap-southeast-1"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "az_count" {
  type    = number
  default = 2
}

variable "instance_ami" {
  type    = string
  default = "ami-0a2fc2446ff3412c3" # Canonical Ubuntu 22.04 amd64 jammy (as requested)
}

variable "instance_type" {
  type    = string
  default = "t2.micro"
}

variable "nat_instance_type" {
  type    = string
  default = "t3.nano"
}

variable "root_volume_size" {
  type    = number
  default = 8
}

variable "key_name" {
  type    = string
  default = "sweantu"
}

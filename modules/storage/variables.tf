variable "resource_group_name" { type = string }
variable "location"            { type = string }
variable "prefix"              { type = string }
variable "tags"                { type = map(string) }

variable "images_container_name" {
  type    = string
  default = "images"
}

variable "scripts_container_name" {
  type    = string
  default = "scripts"
}

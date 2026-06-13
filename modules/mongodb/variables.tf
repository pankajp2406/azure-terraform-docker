variable "resource_group_name" { type = string }
variable "location"            { type = string }
variable "prefix"              { type = string }
variable "tags"                { type = map(string) }

variable "database_name" {
  type    = string
  default = "appdb"
}

variable "throughput" {
  description = "Provisioned RU/s (min 400)"
  type        = number
  default     = 400
}

variable "collection_names" {
  description = "MongoDB collections to create"
  type        = list(string)
  default     = ["users", "images", "sessions"]
}

variable "resource_group_name" { type = string }
variable "location"            { type = string }
variable "prefix"              { type = string }
variable "tags"                { type = map(string) }

variable "sku_tier" {
  description = "Free | Standard"
  type        = string
  default     = "Free"
}

variable "backend_api_url" {
  description = "URL of the backend VM — set as VITE_API_URL app setting"
  type        = string
}

variable "name_prefix" {
  type = string
}

variable "saml_metadata_document" {
  type      = string
  sensitive = true
}

variable "session_seconds" {
  type = number
}

variable "approved_regions" {
  type = list(string)
}

variable "account_id" {
  type = string
}

variable "partition" {
  type = string
}

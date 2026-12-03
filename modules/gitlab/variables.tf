variable "create_oidc_provider" {
  type        = bool
  default     = true
  description = "Toggle to whether or not create the oidc provider. Put to false to not create the oidc provider but instead data source it and create roles only."
}

variable "oidc_provider" {
  type = object({
    url = optional(string, "https://gitlab.com")
  })
  default     = {}
  description = "Configuration of the OIDC provider."
}

variable "sub_claim_components" {
  type        = list(string)
  default     = ["project_path", "ref_type", "ref"]
  description = "The components of the `sub` claim, in order. Must match the `ci_id_token_sub_claim_components` setting of the GitLab project(s). The default matches the GitLab default. Can be overridden per subject filter."

  validation {
    condition     = length(var.sub_claim_components) > 0 && contains(["project_path", "project_id", "job_project_path", "job_project_id", "source_project_path", "source_project_id"], var.sub_claim_components[0])
    error_message = "The first component must be one of project_path, project_id, job_project_path, job_project_id, source_project_path or source_project_id."
  }

  validation {
    condition = alltrue([
      for component in var.sub_claim_components : contains(["project_path", "project_id", "job_project_path", "job_project_id", "source_project_path", "source_project_id", "ref_type", "ref", "ref_protected", "environment_protected", "deployment_tier"], component)
    ])
    error_message = "Supported components are project_path, project_id, job_project_path, job_project_id, source_project_path, source_project_id, ref_type, ref, ref_protected, environment_protected and deployment_tier."
  }
}

variable "iam_roles" {
  type = map(object({
    description              = optional(string, "Role assumed by the GitLab IAM OIDC provider")
    max_session_duration     = optional(number, null)
    name                     = optional(string, null)
    path                     = optional(string, "/")
    permissions_boundary_arn = optional(string, "")
    policy                   = optional(string, null)
    policy_arns              = optional(set(string), [])

    subject_filters = list(object({
      sub_claim_components = optional(list(string))

      deployment_tier       = optional(string)
      environment_protected = optional(string)
      job_project_id        = optional(string)
      job_project_path      = optional(string)
      project_id            = optional(string)
      project_path          = optional(string)
      ref                   = optional(string)
      ref_protected         = optional(string)
      ref_type              = optional(string)
      source_project_id     = optional(string)
      source_project_path   = optional(string)
    }))
  }))

  default     = {}
  description = "Configuration for IAM roles, the key of the map is used as the IAM role name. Unless overwritten by setting the name field. Each subject filter may only set the components in its `sub_claim_components`, which defaults to `var.sub_claim_components`, and must set the first (project) component. Components it does not set match any value. Values may contain `*` wildcards."

  validation {
    condition = alltrue([
      for role in values(var.iam_roles) : alltrue([
        for filter in role.subject_filters : filter.ref_type == null || can(regex("^(\\*|branch|tag)$", filter.ref_type))
      ])
    ])
    error_message = "For each subject_filter, ref_type must be '*', 'branch', or 'tag'."
  }

  validation {
    condition = alltrue([
      for role in values(var.iam_roles) : alltrue([
        for filter in role.subject_filters : filter.sub_claim_components == null ? true : (
          length(filter.sub_claim_components) > 0 &&
          contains(["project_path", "project_id", "job_project_path", "job_project_id", "source_project_path", "source_project_id"], filter.sub_claim_components[0]) &&
          alltrue([
            for component in filter.sub_claim_components : contains(["project_path", "project_id", "job_project_path", "job_project_id", "source_project_path", "source_project_id", "ref_type", "ref", "ref_protected", "environment_protected", "deployment_tier"], component)
          ])
        )
      ])
    ])
    error_message = "For each subject_filter, sub_claim_components must start with project_path, project_id, job_project_path, job_project_id, source_project_path or source_project_id, and may further contain ref_type, ref, ref_protected, environment_protected and deployment_tier."
  }

  validation {
    condition = alltrue([
      for role in values(var.iam_roles) : alltrue([
        for filter in role.subject_filters : alltrue([
          for field, value in filter : value == null || field == "sub_claim_components" || contains(coalesce(filter.sub_claim_components, var.sub_claim_components), field)
        ])
      ])
    ])
    error_message = "A subject_filter may only set fields that are in its sub_claim_components (or var.sub_claim_components when not overridden)."
  }

  validation {
    condition = alltrue([
      for role in values(var.iam_roles) : alltrue([
        # An empty or unknown first component is reported by the validations on the components themselves.
        for filter in role.subject_filters : try(filter[coalesce(filter.sub_claim_components, var.sub_claim_components)[0]] != null, true)
      ])
    ])
    error_message = "Each subject_filter must set a value for the first (project) component of its sub_claim_components, use \"*\" to explicitly allow any project."
  }
}

variable "tags" {
  type        = map(string)
  default     = null
  description = "A mapping of tags to assign to all resources."
}

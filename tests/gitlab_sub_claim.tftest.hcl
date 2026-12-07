# Tests for how the GitLab module builds the `sub` claim filters and validates its input.
# Run from the repository root: terraform init && terraform test

mock_provider "aws" {
  # The IAM role validates its assume role policy, so the mocked document must be valid JSON.
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

mock_provider "tls" {}

# Look up the OIDC provider instead of creating it, so the plan does not need a TLS certificate.
variables {
  create_oidc_provider = false
}

################################################################################
# Building the sub claim
################################################################################

run "default_components" {
  command = plan

  module {
    source = "./modules/gitlab"
  }

  variables {
    iam_roles = {
      role = {
        subject_filters = [
          { project_path = "mygroup/*", ref_type = "branch", ref = "main" },
        ]
      }
    }
  }

  assert {
    condition     = local.iam_roles["role"].subject_filters == ["project_path:mygroup/*:ref_type:branch:ref:main"]
    error_message = "Default components must produce the GitLab default sub format."
  }
}

run "module_level_components" {
  command = plan

  module {
    source = "./modules/gitlab"
  }

  variables {
    sub_claim_components = ["project_id", "ref_type", "ref"]

    iam_roles = {
      role = {
        subject_filters = [
          { project_id = "1234", ref_type = "tag", ref = "v*" },
        ]
      }
    }
  }

  assert {
    condition     = local.iam_roles["role"].subject_filters == ["project_id:1234:ref_type:tag:ref:v*"]
    error_message = "Module-level components must be used, in order."
  }
}

run "per_filter_override" {
  command = plan

  module {
    source = "./modules/gitlab"
  }

  variables {
    sub_claim_components = ["project_id", "ref_type", "ref"]

    iam_roles = {
      role = {
        subject_filters = [
          { project_id = "1234", ref_type = "branch", ref = "main" },
          {
            sub_claim_components  = ["project_path", "ref", "environment_protected"]
            project_path          = "mygroup/myproject"
            ref                   = "main"
            environment_protected = "true"
          },
        ]
      }
    }
  }

  assert {
    condition = local.iam_roles["role"].subject_filters == [
      "project_id:1234:ref_type:branch:ref:main",
      "project_path:mygroup/myproject:ref:main:environment_protected:true",
    ]
    error_message = "A filter's own components must override the module-level ones for that filter only."
  }
}

run "unset_components_match_anything" {
  command = plan

  module {
    source = "./modules/gitlab"
  }

  variables {
    sub_claim_components = ["project_id", "ref_type", "ref"]

    iam_roles = {
      role = {
        subject_filters = [
          { project_id = "1234", ref = "main" },
          { sub_claim_components = ["project_path", "ref"], project_path = "mygroup/myproject" },
        ]
      }
    }
  }

  assert {
    condition = local.iam_roles["role"].subject_filters == [
      "project_id:1234:ref_type:*:ref:main",
      "project_path:mygroup/myproject:ref:*",
    ]
    error_message = "Components a filter does not set must become a * wildcard."
  }
}

################################################################################
# Validation of sub_claim_components
################################################################################

run "rejects_empty_components" {
  command = plan

  module {
    source = "./modules/gitlab"
  }

  variables {
    sub_claim_components = []
  }

  expect_failures = [var.sub_claim_components]
}

run "rejects_non_identifier_first_component" {
  command = plan

  module {
    source = "./modules/gitlab"
  }

  variables {
    sub_claim_components = ["ref", "project_id"]
  }

  expect_failures = [var.sub_claim_components]
}

run "rejects_unknown_component" {
  command = plan

  module {
    source = "./modules/gitlab"
  }

  variables {
    sub_claim_components = ["project_id", "does_not_exist"]
  }

  expect_failures = [var.sub_claim_components]
}

################################################################################
# Validation of iam_roles
################################################################################

run "rejects_invalid_ref_type" {
  command = plan

  module {
    source = "./modules/gitlab"
  }

  variables {
    iam_roles = {
      role = {
        subject_filters = [
          { project_path = "mygroup/*", ref_type = "commit", ref = "main" },
        ]
      }
    }
  }

  expect_failures = [var.iam_roles]
}

run "rejects_field_not_in_module_level_components" {
  command = plan

  module {
    source = "./modules/gitlab"
  }

  variables {
    sub_claim_components = ["project_id", "ref"]

    iam_roles = {
      role = {
        subject_filters = [
          { project_id = "1234", ref_type = "branch", ref = "main" },
        ]
      }
    }
  }

  expect_failures = [var.iam_roles]
}

run "rejects_field_not_in_overridden_components" {
  command = plan

  module {
    source = "./modules/gitlab"
  }

  variables {
    iam_roles = {
      role = {
        subject_filters = [
          { sub_claim_components = ["project_id", "ref"], project_id = "1234", ref_type = "branch" },
        ]
      }
    }
  }

  expect_failures = [var.iam_roles]
}

run "rejects_filter_without_project_component" {
  command = plan

  module {
    source = "./modules/gitlab"
  }

  variables {
    iam_roles = {
      role = {
        # Would otherwise trust every project on the GitLab instance.
        subject_filters = [
          { ref_type = "branch", ref = "main" },
        ]
      }
    }
  }

  expect_failures = [var.iam_roles]
}

run "rejects_filter_without_overridden_project_component" {
  command = plan

  module {
    source = "./modules/gitlab"
  }

  variables {
    iam_roles = {
      role = {
        subject_filters = [
          { sub_claim_components = ["project_id", "ref"], ref = "main" },
        ]
      }
    }
  }

  expect_failures = [var.iam_roles]
}

run "rejects_override_with_non_identifier_first_component" {
  command = plan

  module {
    source = "./modules/gitlab"
  }

  variables {
    iam_roles = {
      role = {
        subject_filters = [
          { sub_claim_components = ["ref", "project_id"], project_id = "1234", ref = "main" },
        ]
      }
    }
  }

  expect_failures = [var.iam_roles]
}

run "rejects_override_with_unknown_component" {
  command = plan

  module {
    source = "./modules/gitlab"
  }

  variables {
    iam_roles = {
      role = {
        subject_filters = [
          { sub_claim_components = ["project_id", "does_not_exist"], project_id = "1234" },
        ]
      }
    }
  }

  expect_failures = [var.iam_roles]
}

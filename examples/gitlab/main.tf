provider "aws" {
  region = "eu-west-1"
}

provider "corefunc" {}

module "gitlab_oidc" {
  source = "../..//modules/gitlab"

  iam_roles = {
    "example-role" = {
      policy_arns = ["arn:aws:iam::aws:policy/ReadOnlyAccess"]

      subject_filters = [
        {
          project_path = "mygroup/*"
          ref_type     = "branch"
          ref          = "main"
        }
      ]
    }

    # For a project that has `ci_id_token_sub_claim_components` set to
    # ["project_id", "ref_type", "ref"] via the GitLab projects API.
    "example-role-project-id" = {
      policy_arns = ["arn:aws:iam::aws:policy/ReadOnlyAccess"]

      subject_filters = [
        {
          sub_claim_components = ["project_id", "ref_type", "ref"]
          project_id           = "12345678"
          ref_type             = "branch"
          ref                  = "main"
        }
      ]
    }
  }
}

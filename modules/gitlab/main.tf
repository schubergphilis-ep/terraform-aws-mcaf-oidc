module "default" {
  source = "../../"

  create_oidc_provider = var.create_oidc_provider
  tags                 = var.tags

  # https://docs.gitlab.com/ci/cloud_services/aws/
  # The GitLab URL is used as the unique identifier (client_id) for the OIDC provider.
  # This ensures that the IAM role trust relationship in AWS correctly identifies GitLab as the issuer.
  # We default both client_ids and thumbprint_url to the GitLab URL to ensure a consistent and secure integration.
  oidc_provider = merge(var.oidc_provider, {
    client_ids     = [var.oidc_provider.url],
    thumbprint_url = var.oidc_provider.url
  })

  iam_roles = local.iam_roles
}

locals {
  # The sub claim is a concatenation of `<component>:<value>` pairs, in the order configured on the GitLab project
  # with `ci_id_token_sub_claim_components`. By default it has the following format:
  # project_path:{group}/{project}:ref_type:{type}:ref:{branch_name}
  # https://docs.gitlab.com/ci/secrets/id_token_authentication/
  # https://docs.gitlab.com/api/projects/#update-a-project
  # Components the filter does not set match any value.
  iam_roles = {
    for role, config in var.iam_roles : role => merge(config, {
      subject_filters = [
        for filter in config.subject_filters : join(":", [
          for component in coalesce(filter.sub_claim_components, var.sub_claim_components) :
          "${component}:${coalesce(filter[component], "*")}"
        ])
      ]
    })
  }
}

# GitLab OIDC

Creates an OIDC provider and IAM roles in AWS that GitLab CI/CD jobs can assume.

## Using a customised `sub` claim

By default GitLab issues ID tokens with a `sub` claim in this format:

```text
project_path:{group}/{project}:ref_type:{type}:ref:{branch_name}
```

A project can change this with the `ci_id_token_sub_claim_components` attribute of the [projects API](https://docs.gitlab.com/api/projects/#update-a-project), for example when binding the trust policy to the immutable project ID, the `sub` claim then becomes `project_id:{id}:ref_type:{type}:ref:{branch_name}`.

Align the module with that setting using `sub_claim_components`, either for the whole module or per subject filter. A subject filter may only set the components in its list and must set the first (project) component; components it leaves out match any value. Values may contain `*` wildcards.

```hcl
module "gitlab_oidc" {
  source = "schubergphilis-ep/mcaf-oidc/aws//modules/gitlab"

  # Applies to every subject filter that does not override it.
  sub_claim_components = ["project_id", "ref_type", "ref"]

  iam_roles = {
    "deploy" = {
      subject_filters = [
        { project_id = "12345678", ref_type = "branch", ref = "main" },

        # A project using the GitLab default.
        {
          sub_claim_components = ["project_path", "ref_type", "ref"]
          project_path         = "mygroup/myproject"
          ref_type             = "branch"
          ref                  = "main"
        },
      ]
    }
  }
}
```

Supported components: `project_path`, `project_id`, `job_project_path`, `job_project_id`, `source_project_path` and `source_project_id` (one of which must come first), followed by any of `ref_type`, `ref`, `ref_protected`, `environment_protected` and `deployment_tier`. The default `["project_path", "ref_type", "ref"]` matches GitLab's default.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 4.0.0 |
| <a name="requirement_tls"></a> [tls](#requirement\_tls) | >= 4.0.0 |

## Providers

No providers.

## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_default"></a> [default](#module\_default) | ../../ | n/a |

## Resources

No resources.

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_create_oidc_provider"></a> [create\_oidc\_provider](#input\_create\_oidc\_provider) | Toggle to whether or not create the oidc provider. Put to false to not create the oidc provider but instead data source it and create roles only. | `bool` | `true` | no |
| <a name="input_iam_roles"></a> [iam\_roles](#input\_iam\_roles) | Configuration for IAM roles, the key of the map is used as the IAM role name. Unless overwritten by setting the name field. Each subject filter may only set the components in its `sub_claim_components`, which defaults to `var.sub_claim_components`, and must set the first (project) component. Components it does not set match any value. Values may contain `*` wildcards. | <pre>map(object({<br/>    description              = optional(string, "Role assumed by the GitLab IAM OIDC provider")<br/>    max_session_duration     = optional(number, null)<br/>    name                     = optional(string, null)<br/>    path                     = optional(string, "/")<br/>    permissions_boundary_arn = optional(string, "")<br/>    policy                   = optional(string, null)<br/>    policy_arns              = optional(set(string), [])<br/><br/>    subject_filters = list(object({<br/>      sub_claim_components = optional(list(string))<br/><br/>      deployment_tier       = optional(string)<br/>      environment_protected = optional(string)<br/>      job_project_id        = optional(string)<br/>      job_project_path      = optional(string)<br/>      project_id            = optional(string)<br/>      project_path          = optional(string)<br/>      ref                   = optional(string)<br/>      ref_protected         = optional(string)<br/>      ref_type              = optional(string)<br/>      source_project_id     = optional(string)<br/>      source_project_path   = optional(string)<br/>    }))<br/>  }))</pre> | `{}` | no |
| <a name="input_oidc_provider"></a> [oidc\_provider](#input\_oidc\_provider) | Configuration of the OIDC provider. | <pre>object({<br/>    url = optional(string, "https://gitlab.com")<br/>  })</pre> | `{}` | no |
| <a name="input_sub_claim_components"></a> [sub\_claim\_components](#input\_sub\_claim\_components) | The components of the `sub` claim, in order. Must match the `ci_id_token_sub_claim_components` setting of the GitLab project(s). The default matches the GitLab default. Can be overridden per subject filter. | `list(string)` | <pre>[<br/>  "project_path",<br/>  "ref_type",<br/>  "ref"<br/>]</pre> | no |
| <a name="input_tags"></a> [tags](#input\_tags) | A mapping of tags to assign to all resources. | `map(string)` | `null` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_iam_roles"></a> [iam\_roles](#output\_iam\_roles) | Map GitHub OIDC IAM roles name and ARN |
<!-- END_TF_DOCS -->

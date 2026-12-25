output "backend" {
  description = "Backend settings shared by all roots. Use only the default workspace."
  value = {
    bucket              = aws_s3_bucket.state.bucket
    region              = var.region
    allowed_account_ids = [var.account_id]
    kms_key_id          = aws_kms_key.state.arn
    encrypt             = true
    use_lockfile        = true
  }
}

output "state_locations" {
  description = "Merge the selected location with backend settings. Replace both run tokens with authorized lowercase UUIDs and supply matching RunId and AttemptId session tags."
  value = {
    for root in keys(local.prefixes) : root => {
      key                  = root == "run" ? "runs/<run_id>/<attempt_id>/terraform.tfstate" : "${root}/terraform.tfstate"
      workspace_key_prefix = root == "run" ? "runs/<run_id>/<attempt_id>" : root
      assume_role          = { role_arn = aws_iam_role.backend[root].arn }
    }
  }
}

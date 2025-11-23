# AWS Secrets Manager resource to store workspace URL and PAT
# This is created automatically after workspace is created
# Only created if use_secrets_manager is true

resource "aws_secretsmanager_secret" "databricks_workspace" {
  count = var.use_secrets_manager ? 1 : 0
  
  name        = "${var.product_name}-${var.environment}-${var.region}-databricks-workspace"
  description = "Databricks workspace URL and PAT for ${var.product_name}-${var.environment}"
  
  tags = merge(
    local.common_tags,
    {
      component = "secrets-manager"
      purpose   = "databricks-workspace-credentials"
    }
  )
}

resource "aws_secretsmanager_secret_version" "databricks_workspace" {
  count = var.use_secrets_manager ? 1 : 0
  
  secret_id = aws_secretsmanager_secret.databricks_workspace[0].id
  
  secret_string = jsonencode({
    workspace_id  = module.workspace.workspace_id
    workspace_url = module.workspace.workspace_url
    workspace_pat = var.workspace_pat != null ? var.workspace_pat : "MANUAL_UPDATE_REQUIRED"
    created_at    = timestamp()
    updated_at    = timestamp()
  })
  
  # Only create/update after workspace is created
  depends_on = [module.workspace]
  
  lifecycle {
    ignore_changes = [
      secret_string  # Ignore changes to prevent overwriting manually updated PAT
    ]
  }
}


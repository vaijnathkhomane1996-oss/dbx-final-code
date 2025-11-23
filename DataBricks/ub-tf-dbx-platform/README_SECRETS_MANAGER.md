# Secrets Manager Integration - Quick Start Guide

## ✅ Repo B is Now Configured for Secrets Manager (Default)

Repo B (`ub-tf-dbx-platform`) is now configured to automatically use AWS Secrets Manager for storing and retrieving workspace URL and PAT.

---

## 🚀 How to Use

### Step 1: First Deployment (Pass-1)

Deploy workspace first:

```bash
cd terraform/<env>
terraform apply -target=module.workspace
```

### Step 2: Get Workspace URL

```bash
WORKSPACE_URL=$(terraform output -raw workspace_url)
echo "Workspace URL: $WORKSPACE_URL"
```

### Step 3: Create PAT in Databricks UI

1. Log into workspace using the URL from Step 2
2. Go to **User Settings** → **Access Tokens**
3. Generate new token
4. Copy the token

### Step 4: Store Credentials in Secrets Manager

**Using the provided script:**

```bash
cd ub-tf-dbx-platform
./store-workspace-credentials.sh \
  "$WORKSPACE_URL" \
  "YOUR_PAT_TOKEN" \
  "damage-prevention" \
  "intg" \
  "us-east-1"
```

**Or using AWS CLI:**

```bash
SECRET_NAME="damage-prevention-intg-us-east-1-databricks-workspace"

aws secretsmanager create-secret \
  --name "$SECRET_NAME" \
  --secret-string "{\"workspace_url\":\"$WORKSPACE_URL\",\"workspace_pat\":\"YOUR_PAT\"}" \
  --region us-east-1
```

### Step 5: Continue Deployment

**No need to set workspace_url or workspace_pat in terraform.tfvars!**

```bash
# Deploy everything - Terraform will automatically retrieve from Secrets Manager
terraform apply
```

---

## 📝 Configuration

### Default Behavior (Secrets Manager Enabled)

In `terraform.tfvars`, you can omit or leave empty:

```hcl
# These are optional - will be retrieved from Secrets Manager
# workspace_pat = ""  # Optional
use_secrets_manager = true  # Default
```

### Override if Needed

```hcl
# Override Secrets Manager values
workspace_url_override = "https://custom-url.cloud.databricks.com"
workspace_pat_override = "dapi..."
```

### Disable Secrets Manager

```hcl
use_secrets_manager = false
workspace_pat = "dapi..."  # Must provide manually
```

---

## 🔧 Secret Name Format

```
{product_name}-{environment}-{region}-databricks-workspace
```

Example: `damage-prevention-intg-us-east-1-databricks-workspace`

---

## 🔄 Update PAT When It Expires

```bash
./store-workspace-credentials.sh \
  "https://dbc-abc12345-6789.cloud.databricks.com" \
  "NEW_PAT_TOKEN" \
  "damage-prevention" \
  "intg" \
  "us-east-1"
```

---

## ✅ Benefits

- ✅ No manual input required
- ✅ Secure storage in AWS Secrets Manager
- ✅ Easy PAT updates without code changes
- ✅ Version control safe (no secrets in code)
- ✅ Works across all environments

---

## 📚 Full Documentation

See `AUTOMATIC_CREDENTIALS_STORAGE.md` for complete documentation.


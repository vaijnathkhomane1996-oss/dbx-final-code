# ub-tf-dbx-envs

Environment deployment repository for Databricks on AWS using a three-tier repository structure:
- **Repo A** (`ub-tf-aws-databricks`): Base modules (workspace, unity-catalog, cluster, catalog)
- **Repo B** (`ub-tf-dbx-platform`): Platform module that composes Repo A modules
- **Repo C** (`ub-tf-dbx-envs`): Environment-specific deployments (this repository)

---

## 📋 Repository Structure

```
ub-tf-dbx-envs/
├── README.md                    # This file
├── terraform/                   # All Terraform code
│   ├── stag/                    # Staging environment
│   │   ├── main.tf              # Calls Repo B module
│   │   ├── variables.tf         # Environment-specific variables
│   │   ├── locals.tf            # Auto-computed values
│   │   ├── outputs.tf           # Environment outputs
│   │   ├── provider.tf          # Provider configuration
│   │   └── examples/
│   │       └── stag/
│   │           ├── terraform.tfvars.example  # Simplified example
│   │           └── EXAMPLE_DEPLOYMENT.md   # Deployment guide
│   ├── intg/                    # Integration environment
│   │   ├── main.tf              # Calls Repo B module
│   │   ├── variables.tf         # Environment-specific variables
│   │   ├── locals.tf            # Auto-computed values
│   │   ├── outputs.tf           # Environment outputs
│   │   ├── provider.tf          # Provider configuration
│   │   └── examples/
│   │       └── intg/
│   │           ├── terraform.tfvars.example  # Simplified example
│   │           └── EXAMPLE_DEPLOYMENT.md     # Deployment guide
│   └── prod/                    # Production environment
│       ├── main.tf              # Calls Repo B module
│       ├── variables.tf         # Environment-specific variables
│       ├── locals.tf            # Auto-computed values
│       ├── outputs.tf           # Environment outputs
│       ├── provider.tf          # Provider configuration
│       └── examples/
│           └── prod/
│               ├── terraform.tfvars.example  # Simplified example
│               └── EXAMPLE_DEPLOYMENT.md     # Deployment guide
```

---

## 🎯 Key Features

### Simplified Configuration
- **Auto-computed values**: Many values are automatically computed from `product_name`, `region`, and `environment`
- **Minimal input required**: Only provide essential values in `terraform.tfvars`
- **Consistent naming**: Resource names follow standardized patterns

### Auto-Computed Values
The following values are automatically computed (no need to provide in `terraform.tfvars`):

- `service` → Always `"databricks"`
- `environment` → From folder name (`stag`, `intg`, `prod`)
- `workspace_name` → `{product_name}-{env}-ws-{region}`
- `uc_metastore_name` → `{product_name}-{env}-metastore-{region}` (staging creates, intg/prod reference staging)
- `uc_metastore_region` → Same as `region`
- `uc_external_prefix` → `s3://{product_name}-dashboard-{env}-{region}/unity-catalog/`
- `prefix` → First 3 characters of `product_name`
- `catalog.storage_root` → `s3://{product_name}-dashboard-{env}-{region}/catalogs/{env}/{catalog_name}/`
- Tags: `env`, `product`, `service`, `repo`, `created_by`, `region` (only `owner` and `customer` required)

### Shared Metastore Architecture
- **Staging**: Creates Unity Catalog metastore
- **Integration & Production**: Reference staging metastore (shared across all environments)
- Metastore ID retrieved from staging outputs

### Secrets Manager Integration
- **Default behavior**: Workspace URL and PAT stored/retrieved automatically via AWS Secrets Manager
- **No manual provider configuration**: Repo B handles Databricks provider internally
- **Seamless Pass-2**: No need to manually update `provider.tf` or `main.tf`

---

## 🚀 Quick Start

### Prerequisites

1. **AWS Account**
   - AWS CLI configured
   - IAM permissions for EC2, S3, Secrets Manager, Databricks MWS API

2. **Databricks Account**
   - Databricks Account Console access
   - Pre-created MWS objects:
     - `mws_credentials_id`
     - `mws_storage_config_id`
     - `mws_network_id`
     - `mws_private_access_settings_id`

3. **AWS Infrastructure**
   - Existing VPC (`vpc_id`)
   - Private subnets (`private_subnet_ids`) - at least 2
   - Security groups (`security_group_ids`)

4. **Terraform**
   - Terraform >= 1.6.0
   - AWS Provider >= 5.60
   - Databricks Provider >= 1.51.0

### Step 1: Configure Variables

Copy the example tfvars file and update with your values:

```bash
cd terraform/stag  # Start with staging
cp examples/stag/terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` - **only provide required values**:

```hcl
# Required: Identity
product_name = "damage-prevention"  # Your product name
region       = "us-east-1"          # Your AWS region

# Required: Databricks Account / MWS
databricks_account_id          = "1234567890123456"
mws_credentials_id             = "cred-stag-001"
mws_storage_config_id          = "storage-stag-001"
mws_network_id                 = "network-stag-001"
mws_private_access_settings_id = "pas-stag-001"

# Required: VPC
vpc_id             = "vpc-0123456789abcdef0"
private_subnet_ids = ["subnet-aaa111", "subnet-bbb222"]
security_group_ids = ["sg-0123abcd"]

# Required: Tags (only owner and customer)
tags = {
  owner    = "data-platform-team"
  customer = "urbint"
}

# Required: Workspace Configuration
workspace = {
  pricing_tier        = "STANDARD"
  uc_storage_role_arn = "arn:aws:iam::123456789012:role/uc-role"
  
  clusters = {
    cl1 = {
      cluster_name  = "dp-stag-cluster-a"
      spark_version = "13.3.x-scala2.12"
      node_type_id  = "i3.xlarge"
      num_workers   = 2
    }
    # ... cl2, cl3
  }
  
  catalogs = {
    catalog1 = { grants = [] }
    # ... catalog2, catalog3
  }
}

# Required: Unity Catalog
aws_account_id        = "123456789012"
unity_metastore_owner = "admin@example.com"
```

**Note**: All other values (workspace_name, uc_metastore_name, S3 paths, etc.) are auto-computed!

### Step 2: Deploy Staging (Pass-1)

```bash
cd terraform/stag
terraform init
terraform plan
terraform apply
```

**This creates:**
- S3 bucket
- Databricks workspace
- Unity Catalog metastore (staging only)
- AWS Secrets Manager secret (for storing credentials)

### Step 3: Create PAT and Store in Secrets Manager

1. **Get workspace URL:**
   ```bash
   terraform output workspace_url
   ```

2. **Create PAT in Databricks UI:**
   - Log into workspace
   - User Settings > Access Tokens
   - Generate new token
   - Copy token (you won't see it again!)

3. **Store in Secrets Manager:**
   ```bash
   cd ../../ub-tf-dbx-platform
   ./store-workspace-credentials.sh \
     "https://1234567890123456.cloud.databricks.com" \
     "dapi123..." \
     "damage-prevention" \
     "stag" \
     "us-east-1"
   ```

### Step 4: Deploy Staging (Pass-2)

```bash
cd ../../ub-tf-dbx-envs/terraform/stag
terraform plan
terraform apply
```

**This creates:**
- 3 Databricks clusters
- 3 Unity Catalog catalogs

### Step 5: Deploy Integration/Production

1. **Get staging metastore ID:**
   ```bash
   cd ../stag
   terraform output -raw metastore_id
   ```

2. **Configure integration/production:**
   ```bash
   cd ../intg  # or prod
   cp examples/intg/terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars:
   # - Update all required values
   # - Add: shared_metastore_id = "<from-staging-output>"
   ```

3. **Deploy (same 2-pass process):**
   ```bash
   terraform init
   terraform plan
   terraform apply  # Pass-1
   # Create PAT and store in Secrets Manager
   terraform apply  # Pass-2
   ```

---

## 📝 Two-Pass Deployment

### Pass-1: Infrastructure Setup

**Resources Created:**
- ✅ S3 Bucket
- ✅ Databricks Workspace
- ✅ Unity Catalog Metastore (staging only)
- ✅ AWS Secrets Manager Secret

**Duration:** ~15-20 minutes

**After Pass-1:**
- Workspace URL available (from outputs)
- Metastore ID available (staging only, for sharing)
- **Manual Step Required:** Create PAT and store in Secrets Manager

### Pass-2: Compute and Data Resources

**Resources Created:**
- ✅ 3 Databricks Clusters
- ✅ 3 Unity Catalog Catalogs
- ✅ Metastore Assignment (integration/production only)

**Duration:** ~5-10 minutes

**Prerequisites:**
- PAT stored in Secrets Manager (or provided via override)
- Workspace accessible

---

## 🔧 Configuration Details

### Required Variables

**Identity:**
- `product_name` - Your product name
- `region` - AWS region

**Databricks:**
- `databricks_account_id` - Databricks account ID
- `mws_credentials_id` - MWS credentials ID
- `mws_storage_config_id` - MWS storage config ID
- `mws_network_id` - MWS network ID
- `mws_private_access_settings_id` - MWS private access settings ID

**VPC:**
- `vpc_id` - VPC ID
- `private_subnet_ids` - List of private subnet IDs (at least 2)
- `security_group_ids` - List of security group IDs

**Tags:**
- `owner` - Resource owner (required)
- `customer` - Customer name (required)

**Workspace:**
- `pricing_tier` - STANDARD, PREMIUM, or ENTERPRISE
- `uc_storage_role_arn` - IAM role ARN for Unity Catalog
- `clusters` - Map of cluster configurations (3 clusters)
- `catalogs` - Map of catalog configurations (3 catalogs)

**Unity Catalog:**
- `aws_account_id` - AWS account ID
- `unity_metastore_owner` - UC metastore owner email

**Integration/Production Only:**
- `shared_metastore_id` - Metastore ID from staging outputs

### Auto-Computed Values

The following are automatically computed from `product_name`, `region`, and `environment`:

| Value | Auto-Computed As |
|-------|-----------------|
| `service` | `"databricks"` |
| `environment` | From folder name (`stag`, `intg`, `prod`) |
| `workspace_name` | `{product_name}-{env}-ws-{region}` |
| `uc_metastore_name` | `{product_name}-{env}-metastore-{region}` (staging creates, intg/prod reference staging) |
| `uc_metastore_region` | Same as `region` |
| `uc_external_prefix` | `s3://{product_name}-dashboard-{env}-{region}/unity-catalog/` |
| `prefix` | First 3 chars of `product_name` |
| `catalog.storage_root` | `s3://{product_name}-dashboard-{env}-{region}/catalogs/{env}/{catalog_name}/` |
| Tags: `env`, `product`, `service`, `repo`, `created_by`, `region` | Auto-computed |

---

## 📚 Detailed Documentation

For environment-specific deployment guides, see:

- **Staging**: `terraform/stag/examples/stag/EXAMPLE_DEPLOYMENT.md`
- **Integration**: `terraform/intg/examples/intg/EXAMPLE_DEPLOYMENT.md`
- **Production**: `terraform/prod/examples/prod/EXAMPLE_DEPLOYMENT.md`

For environment-specific READMEs, see:

- **Staging**: `terraform/stag/README.md`
- **Integration**: `terraform/intg/README.md`
- **Production**: `terraform/prod/README.md`

---

## 🔐 Secrets Manager

**Default Behavior (Recommended):**
- Workspace URL and PAT stored automatically in AWS Secrets Manager after Pass-1
- Terraform retrieves credentials automatically in Pass-2
- No manual `provider.tf` updates needed

**Secret Name Format:**
```
{product_name}-{environment}-{region}-databricks-workspace
```

**Example:**
```
damage-prevention-stag-us-east-1-databricks-workspace
```

**Manual Override (Optional):**
If you need to override Secrets Manager:
```hcl
use_secrets_manager   = false
workspace_url_override = "https://..."
workspace_pat_override = "dapi..."
```

---

## 🏗️ Architecture

### Resource Dependencies

```
S3 Bucket
    │
    └─> Workspace (uses S3 for root storage)
            │
            ├─> Unity Catalog Metastore (created in staging)
            │       │
            │       └─> Catalogs (created in Pass-2)
            │
            ├─> Clusters (created in Pass-2)
            │
            └─> Secrets Manager Secret (stores workspace credentials)
```

### Shared Metastore Model

```
┌─────────────┐
│   Staging   │  Creates metastore
│             │  ──────────────────┐
└─────────────┘                    │
                                   │
┌─────────────┐                    │
│ Integration │  References ───────┘
│             │  staging metastore
└─────────────┘
                                   │
┌─────────────┐                    │
│ Production  │  References ───────┘
│             │  staging metastore
└─────────────┘
```

**Key Points:**
- Staging creates the metastore
- Integration and production reference the staging metastore
- All environments share the same Unity Catalog metastore
- Each environment has its own workspace, clusters, and catalogs

---

## 📊 Outputs

After deployment, the following outputs are available:

| Output | Description |
|--------|-------------|
| `s3_bucket_name` | S3 bucket name |
| `workspace_url` | Databricks workspace URL |
| `workspace_id` | Databricks workspace ID |
| `metastore_id` | Unity Catalog metastore ID (staging only) |
| `cluster_ids` | Map of cluster IDs |
| `catalog_names` | Map of catalog names |

**View outputs:**
```bash
terraform output
terraform output -raw metastore_id
terraform output -json cluster_ids
```

---

## ⚠️ Important Notes

1. **Deploy Staging First**: Staging creates the metastore that integration and production reference
2. **Get Metastore ID**: Before deploying integration/production, get metastore ID from staging:
   ```bash
   cd terraform/stag
   terraform output -raw metastore_id
   ```
3. **2-Pass Deployment**: Always deploy in 2 passes (Pass-1: infrastructure, Pass-2: compute/data)
4. **PAT Creation**: PAT must be created manually in Databricks UI between Pass-1 and Pass-2
5. **Secrets Manager**: Default behavior stores/retrieves credentials automatically
6. **No Schema Creation**: Catalogs are created without schemas (create manually in Databricks UI)
7. **S3 Bucket**: All S3 paths use the bucket created during deployment
8. **Unique Catalog Names**: Integration and production catalogs must have unique names (e.g., `intg_catalog1`, `prod_catalog1`)

---

## 🔍 Troubleshooting

### Common Issues

**Issue: Module source not found**
- **Solution**: Update module source URLs in `main.tf` with actual GitHub organization and tag

**Issue: Missing metastore_id for integration/production**
- **Solution**: Deploy staging first and get metastore ID from outputs

**Issue: PAT not found in Secrets Manager**
- **Solution**: Create PAT manually and store using `store-workspace-credentials.sh` script

**Issue: Catalog names conflict**
- **Solution**: Use unique catalog names per environment (e.g., `intg_catalog1`, `prod_catalog1`)

---

## 📖 Additional Resources

- **Repo A** (`ub-tf-aws-databricks`): Base modules documentation
- **Repo B** (`ub-tf-dbx-platform`): Platform module documentation
- **Testing Guide**: See `TESTING_WITHOUT_DEPLOYMENT.md` in root directory

---

**Last Updated:** 2024  
**Terraform Version:** >= 1.6.0

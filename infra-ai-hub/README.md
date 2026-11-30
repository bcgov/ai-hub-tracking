# AI Foundry Multi-Tenant Infrastructure

Enterprise-grade Azure AI Foundry platform with full tenant isolation, private networking, and cross-region model deployment.

## Table of Contents

- [Architecture Overview](#architecture-overview)
- [Cross-Region Deployment](#cross-region-deployment)
- [Network Architecture](#network-architecture)
- [Module Reference](#module-reference)
- [Tenant Configuration](#tenant-configuration)
- [Operations Runbook](#operations-runbook)
- [Troubleshooting](#troubleshooting)

---

## Architecture Overview

This infrastructure deploys a multi-tenant AI platform on Azure with the following design principles:

- **Tenant Isolation**: Each tenant gets dedicated resources in a separate resource group
- **Private Networking**: All PaaS services use private endpoints within an Azure Landing Zone
- **Cross-Region AI**: AI Foundry Hub deployed to regions with model availability (e.g., Canada East)
- **Cost Attribution**: Per-tenant resource groups enable accurate cost tracking
- **Policy-Managed DNS**: Integrates with Azure Landing Zone policy-managed private DNS zones

```mermaid
flowchart TB
    subgraph "Shared Infrastructure"
        subgraph "Canada Central - VNet Region"
            RG[Resource Group]
            NET[Network Module]
            LAW[Log Analytics]
            APPI[Application Insights]
            PE_HUB[Private Endpoint]
        end
        
        subgraph "Canada East - AI Region"
            HUB[AI Foundry Hub<br/>kind: AIServices]
        end
        
        PE_HUB -.->|Cross-Region PE| HUB
    end
    
    subgraph "Tenant Infrastructure"
        subgraph "Tenant A - RG"
            PROJ_A[AI Project]
            KV_A[Key Vault]
            STG_A[Storage]
            SRCH_A[AI Search]
            COSM_A[Cosmos DB]
            OAI_A[OpenAI]
            DOC_A[Doc Intelligence]
        end
        
        subgraph "Tenant B - RG"
            PROJ_B[AI Project]
            KV_B[Key Vault]
            STG_B[Storage]
            SRCH_B[AI Search]
            COSM_B[Cosmos DB]
            OAI_B[OpenAI]
            DOC_B[Doc Intelligence]
        end
    end
    
    HUB --> PROJ_A
    HUB --> PROJ_B
    
    NET --> PE_HUB
    NET --> KV_A
    NET --> STG_A
    NET --> KV_B
    NET --> STG_B
```

### Component Summary

| Component | Purpose | Location |
|-----------|---------|----------|
| AI Foundry Hub | Shared AI Services account with OpenAI endpoints | Canada East |
| AI Projects | Per-tenant project within the Hub | Linked to Hub |
| Content Understanding accounts | Opt-in, per-tenant Foundry account (`kind: AIServices`) for Azure Content Understanding, with its own model deployments | Canada Central (tenant RG) |
| Log Analytics | Centralized logging and diagnostics | Canada Central |
| Application Insights | APM and tracing for AI applications | Canada Central |
| Private Endpoints | Secure connectivity to all PaaS services | Canada Central |

---

## Cross-Region Deployment

Azure OpenAI models have varying regional availability. This infrastructure supports deploying AI services to a different region than the VNet for model access.

```mermaid
flowchart LR
    subgraph "Canada Central"
        VNET[Landing Zone VNet<br/>10.x.x.0/24]
        PE_SUB[PE Subnet Pool<br/>8x /27 subnets]
        PE[Private Endpoint<br/>cognitiveservices]
    end
    
    subgraph "Canada East"
        AI_HUB[AI Foundry Hub<br/>GPT-4o, GPT-4o-mini<br/>text-embedding-3-large]
    end
    
    VNET --> PE_SUB
    PE_SUB --> PE
    PE -.->|Cross-Region<br/>Private Link| AI_HUB
    
    style AI_HUB fill:#4a9eff,color:#fff
    style PE fill:#50c878,color:#fff
```

### Configuration

```hcl
module "ai_foundry_hub" {
  source = "./modules/ai-foundry-hub"
  
  name     = "ai-hub-prod"
  location = "canadacentral"  # VNet and PE location
  ai_location = "canadaeast"  # AI Foundry Hub location (for models)
  
  # ... other configuration
}
```

### Available Models by Region

| Model | Canada Central | Canada East |
|-------|----------------|-------------|
| GPT-4o | ❌ | ✅ |
| GPT-4o-mini | ❌ | ✅ |
| text-embedding-3-large | ❌ | ✅ |
| GPT-4 Turbo | ✅ | ✅ |

### Exception: Azure Content Understanding (Canada Central)

Content Understanding does not run on the Canada East hub. Microsoft's
[Content Understanding region list](https://learn.microsoft.com/azure/ai-services/content-understanding/language-region-support)
(page updated 2026-10-19, checked 2026-11-16) includes Canada Central but not Canada East. Each tenant that opts in
gets its own Foundry account (`kind: AIServices`) in **Canada Central**, in the tenant resource group, with its own
model deployments. See [Content Understanding Configuration](#content-understanding-configuration) and
[`modules/content-understanding/README.md`](modules/content-understanding/README.md).

The module accepts `Canada Central` or `Canada East` (validated), but a Terraform `check` block warns if Canada East
is chosen.

---

## Network Architecture

The network module uses an explicit `subnet_allocation` variable. In CI/CD, values are passed via `TF_VAR_subnet_allocation` (GitHub environment secret). For local runs, `TF_VAR_subnet_allocation` is mandatory and must be exported before running Terraform. Source of truth is in the tools storage account `tftoolsaihubtracking`, container `network-info`, under `subnet-allocation/subnet-allocation-<env>.json`. There is no offset computation or formulaic derivation.

```mermaid
flowchart TB
    subgraph "Test Environment"
        subgraph "10.x.x.0/24 — PE Space"
            PE[PE Subnet<br/>10.x.x.0/24<br/>251 usable IPs]
        end
        
        subgraph "10.x.x.0/24 — Workload Space"
            APIM[APIM Subnet<br/>10.x.x.0/27]
            APPGW[App Gateway<br/>10.x.x.32/27]
            ACA[ACA Subnet<br/>10.x.x.64/27]
        end
    end
    
    subgraph "PE Pool Selection"
        TENANT[Tenant Stack] -->|resolved_pe_subnet_id| PE
        APIMSTACK[APIM Stack] -->|resolved_apim_pe_subnet_id| PE
    end
    
    style PE fill:#50c878,color:#fff
    style APIM fill:#ff6b6b,color:#fff
    style APPGW fill:#ffd93d,color:#000
    style ACA fill:#c9b1ff,color:#000
```

### Current Environment Allocations

| Environment | Address Spaces | PE Pool | Workload Subnets |
|---|---|---|---|
| Dev | 1 × /24 | 1 × /27 | APIM /27 + ACA /27 |
| Test | 2 × /24 | 1 × /24 (dedicated) | APIM /27 + AppGW /27 + ACA /27 |
| Prod | 4 × /24 (target) | 3 × /24 PE pool | APIM /27 + AppGW /27 + ACA /27 |

### PE Subnet Pool

Subnets named `privateendpoints-subnet` or `privateendpoints-subnet-<n>` (with `<n>` starting at `1`) are auto-collected into an ordered pool keyed by their actual subnet names (`privateendpoints-subnet`, `privateendpoints-subnet-1`, etc.). Downstream stacks select PE subnets by key:

- **Tenant stack**: `pe_subnet_key` is **mandatory** — every enabled tenant must declare which PE subnet it uses. Validated at `terraform plan` time. Assign-on-first-deploy, sticky forever (changing it destroys/recreates all tenant PEs).
- **APIM stack**: Pinned — explicit key or primary fallback

See the [Network Skill Reference](/.github/skills/network/references/REFERENCE.md) for full PE pool derivation details.

### External VNet Peered Projects (Direct APIM Access)

Teams running workloads in Azure with VNet peering to this hub can bypass App Gateway and consume APIM directly over private networking. Configure via `external_peered_projects` in `params/{env}/shared.tfvars`:

```hcl
external_peered_projects = {
  "example-project" = { cidrs = ["10.97.64.0/20"], priority = 400 }
}
```

Each entry creates an inbound HTTPS NSG rule on the APIM subnet at the caller-assigned priority (400–499). NSGs are stateful — no outbound mirror needed. See the [Network Skill](/.github/skills/network/SKILL.md) for details.

In CI/CD, this value can also be provided via GitHub environment secret `EXTERNAL_PEERED_PROJECTS` (JSON object). When present, the reusable deploy workflow exports it as `TF_VAR_external_peered_projects` so Terraform receives the same value without committing CIDRs to repo files.

---

## Module Reference

### Module Dependency Graph

```mermaid
flowchart TD
    MAIN[main.tf] --> NET[network]
    MAIN --> HUB[ai-foundry-hub]
    MAIN --> TENANT[tenant]
    MAIN --> APIM[apim]
    MAIN --> APPGW[app-gateway]
    MAIN --> WAF[waf-policy]
    MAIN --> ACR[container-registry]
    MAIN --> ACA[container-app-environment]
    MAIN --> APPCONF[app-configuration]
    
    NET --> HUB
    NET --> TENANT
    NET --> APIM
    NET --> APPGW
    NET --> ACR
    NET --> ACA
    
    HUB --> TENANT
    TENANT --> CU[content-understanding<br/>optional]
    WAF --> APPGW
    
    style NET fill:#50c878,color:#fff
    style HUB fill:#4a9eff,color:#fff
    style TENANT fill:#ff6b6b,color:#fff
```

---

### 1. Network Module

**Path**: `modules/network`

Creates subnet infrastructure with NSGs for the Landing Zone VNet. Uses `azapi_resource` for atomic NSG attachment (Landing Zone compliant).

#### Inputs

| Name | Type | Required | Description |
|------|------|----------|-------------|
| `name_prefix` | string | ✅ | Prefix for resource names |
| `vnet_name` | string | ✅ | Existing VNet name |
| `vnet_resource_group_name` | string | ✅ | VNet resource group |
| `source_vnet_address_space` | string | ✅ | Source VNet CIDR for NSG rules |
| `subnet_allocation` | map(map(string)) | ✅ | Explicit subnet allocation — outer key = address space CIDR, inner key = subnet name, inner value = full subnet CIDR |

#### Outputs

| Name | Description |
|------|-------------|
| `private_endpoint_subnet_id` | Primary PE subnet resource ID |
| `private_endpoint_subnet_ids_by_key` | PE pool: key → resource ID |
| `private_endpoint_subnet_cidrs_by_key` | PE pool: key → CIDR |
| `private_endpoint_subnet_keys_ordered` | Sorted list of PE pool keys |
| `private_endpoint_subnet_pool` | PE pool: key → { name, cidr } |
| `apim_subnet_id` | APIM subnet ID (null if not allocated) |
| `appgw_subnet_id` | App Gateway subnet ID (null if not allocated) |
| `aca_subnet_id` | ACA subnet ID (null if not allocated) |
| `app_service_subnet_id` | App Service integration subnet ID (null if not allocated) |
| `app_service_subnet_cidr` | App Service integration subnet CIDR (null if not allocated) |
| `vnet_id` | VNet resource ID |

---

### 2. AI Foundry Hub Module

**Path**: `modules/ai-foundry-hub`

Shared AI Foundry account with cross-region support, Application Insights, and optional AI Agent.

```mermaid
flowchart LR
    subgraph "ai-foundry-hub"
        LAW[Log Analytics]
        APPI[App Insights]
        HUB[AI Foundry<br/>kind: AIServices]
        PE[Private Endpoint]
        AGENT[AI Agent<br/>optional]
        BING[Bing Grounding<br/>optional]
    end
    
    LAW --> APPI
    LAW --> HUB
    HUB --> PE
    HUB --> AGENT
    HUB --> BING
```

#### Inputs

| Name | Type | Required | Description |
|------|------|----------|-------------|
| `name` | string | ✅ | AI Foundry account name |
| `location` | string | ✅ | Region for PE and monitoring |
| `ai_location` | string | ❌ | Region for AI Foundry (defaults to location) |
| `resource_group_name` | string | ✅ | Resource group name |
| `resource_group_id` | string | ✅ | Resource group ID |
| `private_endpoint_subnet_id` | string | ✅ | PE subnet ID |
| `log_analytics` | object | ❌ | Log Analytics config |
| `application_insights` | object | ❌ | Application Insights config |
| `ai_agent` | object | ❌ | AI Agent service config |
| `bing_grounding` | object | ❌ | Bing Web Search config |

#### Outputs

| Name | Description |
|------|-------------|
| `id` | AI Foundry resource ID |
| `endpoint` | AI Foundry endpoint URL |
| `principal_id` | Managed identity principal ID |
| `ai_location` | Actual AI Foundry region |
| `log_analytics_workspace_id` | Log Analytics workspace ID |
| `application_insights_id` | Application Insights ID |
| `application_insights_connection_string` | App Insights connection string |

---

### 3. Tenant Module

**Path**: `modules/tenant`

Per-tenant resources with full isolation and project connections. Supports importing existing resources via `terraform import`.

```mermaid
flowchart TB
    subgraph "Tenant Module"
        RG[Resource Group]
        PROJ[AI Project]
        
        subgraph "Data & Storage"
            KV[Key Vault]
            STG[Storage Account]
            COSMOS[Cosmos DB]
        end
        
        subgraph "AI Services"
            SRCH[AI Search]
            OAI[OpenAI]
            DOC[Doc Intelligence]
            CU[Content Understanding<br/>AIServices, Canada Central<br/>optional]
        end
        
        subgraph "Connections"
            CONN[Project Connections<br/>to all resources]
        end
    end
    
    RG --> PROJ
    RG --> KV
    RG --> STG
    RG --> COSMOS
    RG --> SRCH
    RG --> OAI
    RG --> DOC
    RG --> CU
    
    PROJ --> CONN
    CONN --> KV
    CONN --> STG
    CONN --> COSMOS
    CONN --> SRCH
    CONN --> OAI
    CONN --> DOC
```

#### Inputs

| Name | Type | Required | Description |
|------|------|----------|-------------|
| `tenant_name` | string | ✅ | Unique tenant identifier |
| `display_name` | string | ✅ | Human-readable name |
| `ai_foundry_hub_id` | string | ✅ | Parent Hub resource ID |
| `private_endpoint_subnet_id` | string | ✅ | PE subnet for tenant |
| `key_vault` | object | ❌ | Key Vault configuration |
| `storage_account` | object | ❌ | Storage configuration |
| `ai_search` | object | ❌ | AI Search configuration |
| `cosmos_db` | object | ❌ | Cosmos DB configuration |
| `openai` | object | ❌ | OpenAI configuration |
| `document_intelligence` | object | ❌ | Document Intelligence config |
| `content_understanding` | object | ❌ | Content Understanding config: `enabled`, `location` (default `Canada Central`), `sku` (default `S0`), `model_deployments`, `diagnostics`. The tenant stack sets `enabled` from tenant tfvars and everything else from `shared_config.content_understanding` |
| `project_connections` | object | ❌ | Auto-create project connections |
| `role_assignments` | map | ❌ | Custom RBAC assignments |

#### Outputs

| Name | Description |
|------|-------------|
| `resource_group_id` | Tenant RG resource ID |
| `project_id` | AI Project resource ID |
| `key_vault_id` | Key Vault resource ID |
| `storage_account_id` | Storage account ID |
| `openai_endpoint` | OpenAI endpoint URL |
| `content_understanding_id` / `_name` / `_endpoint` / `_location` | Content Understanding account details (`null` when disabled) |
| `content_understanding_model_deployments` | Deployment name per role (`completion`, `completion_mini`, `embedding`) |
| `content_understanding_default_model_deployments` | `modelDeployments` map for `PATCH /contentunderstanding/defaults` |

#### Content Understanding Sub-Module

When `content_understanding.enabled = true`, the tenant module calls `modules/content-understanding`
(`module.content_understanding`, `count` on the flag). It wraps AVM `Azure/avm-res-cognitiveservices-account/azurerm`
0.7.1 and creates:

- A Foundry account (`kind: AIServices`) named `<tenant>-cu-<4-char suffix>` in the tenant resource group, in Canada Central,
  with public network access disabled, local (key) auth disabled, and a system-assigned managed identity
- Model deployments (`cognitive_deployments`) from `shared_config.content_understanding.model_deployments`
- A private endpoint `pep-<name>` in the tenant's PE subnet. Landing Zone policy manages the DNS zone group;
  `scripts/wait-for-dns-zone.sh` waits for it
- A separately managed diagnostic setting, when the tenant has a Log Analytics workspace and diagnostics are configured

The tenant stack outputs `tenant_content_understanding` (`{id, name, endpoint, location, model_deployments, default_model_deployments}`
per enabled tenant). The `apim` stack reads it through remote state. Stack deploy order is unchanged. See
[`modules/content-understanding/README.md`](modules/content-understanding/README.md).

---

### 4. APIM Module

**Path**: `modules/apim`

API Management for exposing AI services with per-tenant products and path-based routing.

#### Inputs

| Name | Type | Required | Description |
|------|------|----------|-------------|
| `name` | string | ✅ | APIM instance name |
| `sku_name` | string | ❌ | APIM SKU (default: StandardV2_1) |
| `tenant_products` | map | ❌ | Per-tenant products |
| `apis` | map | ❌ | Per-tenant API definitions with path routing |
| `named_values` | map | ❌ | Named values (created as separate resources) |
| `global_policy_xml` | string | ❌ | Global policy with PII redaction |
| `enable_private_endpoint` | bool | ❌ | Enable private endpoint (stv2) |
| `private_endpoint_subnet_id` | string | ❌ | PE subnet for APIM (stv2 only) |

#### Tenant Routing Architecture

Each tenant gets:
1. **Product** - Subscription container for tenant APIs
2. **API** - Path `/{tenant-name}` with wildcard operations `/{service}/{*path}`
3. **Named Values** - Endpoints for tenant services (`{tenant}-openai-endpoint`, `{tenant}-docint-endpoint`, `{tenant}-cu-endpoint`, `{tenant}-storage-endpoint`)
4. **Policy** - Custom XML routing policies per tenant (loaded from `params/apim/tenants/{tenant}/api_policy.xml`)
5. **RBAC** - APIM managed identity granted access to tenant resources

```mermaid
flowchart TB
    CLIENT["Client Request<br/>/wlrs/openai/chat"]
    
    subgraph "APIM"
        GP["Global Policy<br/>PII Redaction"]
        API["Tenant API<br/>/wlrs"]
        POLICY["Tenant Policy<br/>Service Routing"]
    end
    
    subgraph "Tenant Resources"
        OAI["OpenAI<br/>{{wlrs-openai-endpoint}}"]
        DOCINT["Doc Intelligence<br/>{{wlrs-docint-endpoint}}"]
        CU["Content Understanding<br/>{{wlrs-cu-endpoint}}"]
        STG["Storage<br/>{{wlrs-storage-endpoint}}"]
    end
    
    CLIENT --> GP
    GP --> API
    API --> POLICY
    POLICY -->|/openai/*| OAI
    POLICY -->|/docint/*| DOCINT
    POLICY -->|/contentunderstanding/*| CU
    POLICY -->|/storage/*| STG
    
    APIM_ID["APIM Managed Identity"]
    APIM_ID -->|OpenAI User| OAI
    APIM_ID -->|CogServices User| DOCINT
    APIM_ID -->|CogServices User| CU
    APIM_ID -->|Storage Reader| STG
```

For Content Understanding, the `apim` stack creates the `<tenant>-cu` backend (circuit breaker on 5xx, like Document
Intelligence), the `<tenant>-cu-endpoint` named value, and a `Cognitive Services User` role assignment for the APIM
managed identity on the tenant's Content Understanding account. That role's data actions (`Microsoft.CognitiveServices/*`)
cover all Content Understanding data actions. See [`params/apim/README.md`](params/apim/README.md#content-understanding-route).

#### Global Policy

**File**: `params/apim/global_policy.xml`

Applied to all APIs:
- **PII Redaction**: Detects and masks SSN, credit cards, emails, phone numbers in request/response

#### Tenant-Specific Policies

**File**: `params/apim/tenants/{tenant}/api_policy.xml`

Example for tenant `wlrs-water-form-assistant`:
```xml
<when condition="@(...openai...)">
  <set-backend-service base-url="{{wlrs-openai-endpoint}}" />
  <authentication-managed-identity resource="https://cognitiveservices.azure.com" />
</when>
```

#### Validation Checks

Two plan-time validation checks ensure configuration consistency:

1. **Tenant Policy Name Mismatch** - X-Tenant-Id header in policy must match folder name
2. **Policy Missing Services** - Policy cannot reference services that are disabled (e.g., `{{wlrs-openai-endpoint}}` when openai is disabled)

---

### 5. App Gateway Module

**Path**: `modules/app-gateway`

Application Gateway v2 with WAF, SSL termination, and path-based routing.

#### Inputs

| Name | Type | Required | Description |
|------|------|----------|-------------|
| `name` | string | ✅ | App Gateway name |
| `subnet_id` | string | ✅ | App Gateway subnet |
| `sku_name` | string | ❌ | SKU (default: WAF_v2) |
| `ssl_certificates` | map | ❌ | SSL certificates from Key Vault |
| `backend_pools` | map | ❌ | Backend address pools |
| `url_path_map_configurations` | map | ❌ | URL path routing |
| `rewrite_rule_set` | map | ❌ | Header rewrite rules |
| `waf_policy_id` | string | ❌ | WAF policy reference |

---

### 6. WAF Policy Module

**Path**: `modules/waf-policy`

Dedicated WAF policy with managed and custom rules.

#### Inputs

| Name | Type | Required | Description |
|------|------|----------|-------------|
| `name` | string | ✅ | WAF policy name |
| `mode` | string | ❌ | Prevention or Detection |
| `managed_rule_sets` | list | ❌ | OWASP, Bot Manager rules |
| `custom_rules` | list | ❌ | Custom WAF rules |
| `exclusions` | list | ❌ | Rule exclusions |

---

### 7. Container Registry Module

**Path**: `modules/container-registry`

Shared ACR with optional private endpoints.

#### Inputs

| Name | Type | Required | Description |
|------|------|----------|-------------|
| `name` | string | ✅ | ACR name (alphanumeric only) |
| `sku` | string | ❌ | Basic, Standard, Premium |
| `public_network_access_enabled` | bool | ❌ | Public access (default: true) |
| `private_endpoint_subnet_id` | string | ❌ | PE subnet (if private) |

---

### 8. Container App Environment Module

**Path**: `modules/container-app-environment`

ACA environment with VNet integration for serverless containers.

#### Inputs

| Name | Type | Required | Description |
|------|------|----------|-------------|
| `name` | string | ✅ | CAE name |
| `infrastructure_subnet_id` | string | ✅ | ACA subnet (/27 min) |
| `zone_redundancy_enabled` | bool | ❌ | Zone redundancy (needs /23+) |
| `internal_load_balancer_enabled` | bool | ❌ | Private-only access |
| `log_analytics_workspace_id` | string | ❌ | Log Analytics for logs |

---

### 9. App Configuration Module

**Path**: `modules/app-configuration`

Feature flags and configuration management.

#### Inputs

| Name | Type | Required | Description |
|------|------|----------|-------------|
| `name` | string | ✅ | App Configuration name |
| `sku` | string | ❌ | free or standard |
| `feature_flags` | map | ❌ | Feature flag definitions |
| `configuration_keys` | map | ❌ | Config key-value pairs |
| `key_vault_references` | map | ❌ | Key Vault secret refs |

---

## Tenant Configuration

### Overview

All tenants are configured in a single `tenants.tfvars` file per environment using HCL format. This consolidates configuration and makes it easy to manage multiple tenants:

- `params/dev/tenants.tfvars` - development environment
- `params/test/tenants.tfvars` - testing environment
- `params/prod/tenants.tfvars` - production environment

Each file contains a map of tenant configurations that are deployed together.

### Adding a New Tenant

To add a new tenant, add an entry to the `tenants` map in the appropriate `tenants.tfvars` file:

```hcl
tenants = {
  # ... existing tenants ...
  
  contoso-platform = {
    tenant_name  = "contoso-platform"
    display_name = "Contoso AI Platform"
    enabled      = true

    # PE subnet assignment — sticky, do not change after first deploy (destroys/recreates all PEs)
    # Check current PE count per subnet to pick the one with most remaining capacity.
    # Valid keys: privateendpoints-subnet, privateendpoints-subnet-1, privateendpoints-subnet-2, ...
    pe_subnet_key = "privateendpoints-subnet"
    
    tags = {
      ministry    = "CONTOSO"
      environment = "test"
      costCenter  = "CC-12345"
      owner       = "platform-team"
    }
    
    key_vault = {
      enabled                    = true
      sku                        = "standard"
      purge_protection_enabled   = true
      soft_delete_retention_days = 30
    }
    
    storage_account = {
      enabled                  = true
      account_tier             = "Standard"
      account_replication_type = "LRS"
      account_kind             = "StorageV2"
      access_tier              = "Hot"
    }
    
    ai_search = {
      enabled            = true
      sku                = "basic"
      replica_count      = 1
      partition_count    = 1
      semantic_search    = "free"
      local_auth_enabled = true
    }
    
    cosmos_db = {
      enabled                      = true
      offer_type                   = "Standard"
      kind                         = "GlobalDocumentDB"
      consistency_level            = "Session"
      max_interval_in_seconds      = 5
      max_staleness_prefix         = 100
      geo_redundant_backup_enabled = false
      automatic_failover_enabled   = false
    }
    
    openai = {
      enabled = true
      model_deployments = [
        {
          name              = "gpt-4o"
          model_name        = "gpt-4o"
          model_version     = "2024-11-20"
          capacity          = 10
          rai_policy_name   = "default"
        },
        {
          name          = "embedding"
          model_name    = "text-embedding-3-large"
          model_version = "1"
          capacity      = 50
        }
      ]
    }
    
    document_intelligence = {
      enabled = true
      sku     = "S0"
    }

    # Mandatory in every tenant file (map(any) type constraint). Only the flag lives here;
    # region, SKU, models and diagnostics come from shared_config.content_understanding.
    content_understanding = {
      enabled = false
    }

    log_analytics = {
      enabled        = true
      retention_days = 30
      sku            = "PerGB2018"
    }
    
    content_safety = {
      pii_redaction_enabled = true
    }
  }
}
```

### Deploying Changes

After updating `tenants.tfvars`, deploy using the deployment script:

```bash
cd infra-ai-hub
./scripts/deploy-terraform.sh plan ${ENVIRONMENT}
./scripts/deploy-terraform.sh apply ${ENVIRONMENT} --auto-approve
```

### Resource Toggle Matrix

Each tenant can independently enable or disable services by setting the `enabled` flag:

| Resource | Config Key | Default | Notes |
|----------|-----------|---------|-------|
| Key Vault | `key_vault.enabled` | false | Secrets storage |
| Storage | `storage_account.enabled` | true | Blob/file storage |
| AI Search | `ai_search.enabled` | false | Vector search |
| Cosmos DB | `cosmos_db.enabled` | false | Document database |
| OpenAI | `openai.enabled` | false | LLM endpoints |
| Doc Intel | `document_intelligence.enabled` | false | Document parsing |
| Content Understanding | `content_understanding.enabled` | false | Per-tenant Foundry account in Canada Central. Block is **mandatory** in every tenant file |
| Tenant Log Analytics | `log_analytics.enabled` | false | Per-tenant LAW + diagnostics |
| Content Safety | `content_safety.*` | PII: true | PII redaction |

### Tenant Log Analytics Configuration

Create a per-tenant Log Analytics workspace and attach diagnostics to enabled tenant resources (per-service diagnostics block):

```hcl
log_analytics = {
  enabled        = true
  retention_days = 30
  sku            = "PerGB2018"
}

key_vault = {
  enabled = true
  diagnostics = {
    log_groups        = ["allLogs"]
    log_categories    = []
    metric_categories = ["AllMetrics"]
  }
}
```

When enabled and the per-service `diagnostics` block is present, diagnostics are sent for:
- Key Vault
- Storage Account
- AI Search
- Cosmos DB

### Content Safety Configuration

Control PII redaction on a per-tenant basis:

```hcl
content_safety = {
  pii_redaction_enabled = true      # Enable/disable PII masking
}
```

These settings are applied at **deploy time** to the global policy:
- When enabled, the global policy redacts PII in requests/responses
- When disabled, the global policy skips PII redaction for that tenant
- Configuration in `params/{env}/tenants.tfvars` controls behavior independently per tenant

### Content Understanding Configuration

Tenants opt in to [Azure Content Understanding](https://learn.microsoft.com/azure/ai-services/content-understanding/overview)
(GA API version `2025-11-01`). It is currently enabled for `ai-hub-admin` in **dev**, for
`sdpr-invoice-automation` in **dev** and **test**, and for `landuse-report-ai-extraction` in **test** and **prod**
(see the enabled-tenants table in
[`model-deployments.md`](model-deployments.md#content-understanding-per-tenant-accounts-canada-central)).

**Configuration split:**

- **Tenant tfvars** carries only the flag. The block must be present in every tenant file in every environment, for the same
  reason as `speech_services`: the `tenants` variable is `map(any)`, and a missing attribute fails the plan with
  `all map elements must have the same type`.

  ```hcl
  content_understanding = {
    enabled = true   # false for tenants that have not opted in
  }
  ```

- **`shared_config.content_understanding`** in `params/<env>/shared.tfvars` sets the region (`Canada Central`), SKU (`S0`),
  model deployments, and diagnostics. The values are the same in dev, test, and prod.

**Model deployments** (per Content Understanding account; details in [model-deployments.md](model-deployments.md#content-understanding-per-tenant-accounts-canada-central)):

| Role | Deployment / model | Version | Scale type | Capacity |
|------|--------------------|---------|------------|---------:|
| `completion` | `gpt-5.4` | 2026-03-05 | GlobalStandard | 100 |
| `completion_mini` | `gpt-5.4-mini` | 2026-03-17 | GlobalStandard | 100 |
| `embedding` | `text-embedding-3-large` | 1 | GlobalStandard | 100 |

**One-time defaults PATCH per tenant.** Analyzers that use models need the account's model defaults set. Terraform can't
set them: they are data-plane settings, the account sits behind a private endpoint, and CI runs on GitHub-hosted runners.
After the first apply, send this through the gateway with the tenant's APIM key:

```bash
curl -X PATCH "https://<gateway>/<tenant>/contentunderstanding/defaults?api-version=2025-11-01" \
  -H "api-key: <tenant APIM key>" \
  -H "Content-Type: application/merge-patch+json" \
  -d '{"modelDeployments": {
        "gpt-5.4": "gpt-5.4",
        "gpt-5.4-mini": "gpt-5.4-mini",
        "text-embedding-3-large": "text-embedding-3-large",
        "prebuilt-analyzer-completion": "gpt-5.4",
        "prebuilt-analyzer-completion-mini": "gpt-5.4-mini",
        "prebuilt-analyzer-embedding": "text-embedding-3-large"
      }}'
```

The same map is published by the tenant-info endpoint (`services.content_understanding.model_deployments`).
`prebuilt-layout`, `prebuilt-read`, and `prebuilt-digitalParse` need no model.

**Tenant-facing calls** (base `https://<gateway>/<tenant>`, tenant's APIM key, all with `?api-version=2025-11-01`):

| Call | Purpose |
|------|---------|
| `POST /contentunderstanding/analyzers/{id}:analyze` | JSON body `{"inputs":[{"url":"..."}]}` or `{"inputs":[{"data":"<base64>","mimeType":"..."}]}`; returns `202` + `Operation-Location` |
| `POST /contentunderstanding/analyzers/{id}:analyzeBinary` | Raw document bytes |
| `GET /contentunderstanding/analyzerResults/{id}` | Poll; `status` is `NotStarted`, `Running`, `Succeeded`, `Failed`, or `Canceled`. Markdown is at `result.contents[].markdown` |
| `GET` / `PATCH /contentunderstanding/defaults` | Read or set model defaults (`PATCH` uses `Content-Type: application/merge-patch+json`) |

**Data residency:** data at rest stays in Canada Central. The `GlobalStandard` deployments may process inference outside
Canada, the same posture as the existing hub deployments.

### APIM Authentication Configuration

Each tenant can be configured with one of two authentication modes:

| Mode | Config Value | Use Case |
|------|-------------|----------|
| Subscription Key | `apim_auth.mode = "subscription_key"` | Simple API key, quick setup |
| OAuth 2.0 / Azure AD | `apim_auth.mode = "oauth2"` | Enterprise, short-lived tokens |

#### Automatic Key Rotation

APIM subscription keys are **automatically rotated** by a Container App Job when enabled. Rotation uses an alternating primary/secondary pattern to ensure zero-downtime for clients.

**Two-level toggle:**
- **Global:** `apim.key_rotation.rotation_enabled = true` in shared.tfvars enables the Container App Job
- **Per-tenant:** `apim_auth.key_rotation_enabled = true` in tenant.tfvars opts a tenant into rotation

Both must be `true` for a tenant's keys to be rotated.

**Hub Key Vault:** All subscription-key tenants have their primary and secondary keys stored in the shared hub Key Vault automatically (regardless of rotation status). This provides a single, secure location for key retrieval.

```hcl
# shared.tfvars
apim = {
  key_rotation = {
    rotation_enabled       = true
    rotation_interval_days = 30
  }
}

# tenant.tfvars
apim_auth = {
  mode                 = "subscription_key"
  key_rotation_enabled = true  # Opt-in to automatic rotation
}
```

#### Subscription Key Mode (Default) - Recommended Workflow

```hcl
apim_auth = {
  mode                 = "subscription_key"
  key_rotation_enabled = false  # Enable when ready for automatic rotation
}
```

**Key Distribution Process (Admin-Assisted):**

```
┌─────────────────────────────────────────────────────────────────────┐
│ 1. Platform Team deploys infrastructure                             │
│    terraform apply                                                  │
│                                                                     │
│ 2. Platform Team retrieves keys from Azure Portal:                  │
│    Azure Portal → APIM → Subscriptions → {tenant}-subscription     │
│    → Show Keys → Copy Primary Key                                  │
│                                                                     │
│ 3. Platform Team shares key securely with Tenant Team:              │
│    - Use secure channel (encrypted email, Teams DM, etc.)          │
│    - Or store in team's existing secrets management system          │
│                                                                     │
│ 4. Tenant Team configures their application:                        │
│    - Store key in their app's Key Vault or config                  │
│    - Use in requests via Ocp-Apim-Subscription-Key header          │
└─────────────────────────────────────────────────────────────────────┘
```

**Client usage:**
```bash
curl -X POST https://api.example.com/wlrs/openai/v1/chat/completions \
  -H "Ocp-Apim-Subscription-Key: abc123xyz789..." \
  -H "Content-Type: application/json"
```

**Key Rotation Process:**
1. All tenant subscription keys are stored in the shared hub Key Vault on first deploy
2. When `key_rotation_enabled = true`, the Container App Job automatically rotates keys on schedule
3. For tenants not yet opted in, keys are still accessible in the hub KV but not auto-rotated

**Terraform output (for automation):**
```bash
terraform output -json apim_tenant_subscriptions
```

#### OAuth 2.0 Mode

```hcl
apim_auth = {
  mode                 = "oauth2"
  key_rotation_enabled = false
  oauth2 = {
    secret_expiry_hours = 8760  # 1 year (optional)
  }
}
```

**Client usage:**
```python
from azure.identity import ClientSecretCredential

credential = ClientSecretCredential(
    tenant_id="...",
    client_id="...",      # From platform team
    client_secret="..."   # From platform team
)
token = credential.get_token("api://ai-hub-api/.default")

requests.post(
    "https://api.example.com/wlrs/openai/v1/chat/completions",
    headers={"Authorization": f"Bearer {token.token}"}
)
```

**Get credentials:**
```bash
terraform output -json apim_tenant_oauth2_secrets
```

**Summary of auth configuration:**
```bash
terraform output apim_tenant_auth_summary
```

#### Switching Auth Modes

To migrate from subscription key to OAuth2:

1. Update tenant config:
```hcl
apim_auth = {
  mode = "oauth2"  # Changed from "subscription_key"
}
```

2. Run `terraform apply` - creates Azure AD app registration
3. Update client applications to use OAuth2 flow
4. Old subscription key is deleted automatically

---

## Operations Runbook

### Adding a New Tenant to Deployment

Each tenant is configured individually in a dedicated folder. Follow these steps:

#### Prerequisites — PE Subnet Assignment

Before creating the tenant config, determine which PE subnet to assign:

1. **Dev/Test**: Always use `"privateendpoints-subnet"` (only one PE subnet available)
2. **Prod**: Check current PE count per subnet to find the one with most remaining capacity:
   - Azure Portal → VNet → Subnets → each `privateendpoints-subnet*` → "Connected devices" count
   - Or CLI: `az network vnet subnet show --resource-group <rg> --vnet-name <vnet> --name privateendpoints-subnet --query 'ipConfigurations | length(@)'`
3. Each `/24` PE subnet holds ~251 usable IPs; each tenant uses up to 6 PE IPs (Cosmos DB = 2 IPs: sql global + canadacentral regional). Enabling `content_understanding` adds one more private endpoint (`pep-<tenant>-cu-<suffix>`) in the same subnet
4. Record the chosen key (e.g., `privateendpoints-subnet-1`) — it is **immutable** after first deploy

#### 1. Create Tenant Configuration File

Create a new tenant directory and configuration file:

```bash
mkdir -p params/test/tenants/my-new-tenant
touch params/test/tenants/my-new-tenant/tenant.tfvars
```

Edit `params/test/tenants/my-new-tenant/tenant.tfvars` with tenant-specific settings:

```hcl
tenant = {
  tenant_name  = "my-new-tenant"
  display_name = "My New Tenant"
  enabled      = true

  # PE subnet assignment — sticky, do not change after first deploy (destroys/recreates all PEs)
  # See Prerequisites above for how to choose the right subnet.
  pe_subnet_key = "privateendpoints-subnet"
  
  tags = {
    ministry    = "MY_MINISTRY"
    environment = "test"
    costCenter  = "CC-12345"
    owner       = "platform-team"
  }
  
  key_vault = { enabled = true, sku = "standard" }
  storage_account = { enabled = true, account_tier = "Standard" }
  ai_search = { enabled = false }
  cosmos_db = { enabled = false }
  openai = { enabled = true, model_deployments = [...] }
  document_intelligence = { enabled = true }
  speech_services       = { enabled = false }  # mandatory block (map(any) type constraint)
  content_understanding = { enabled = false }  # mandatory block (map(any) type constraint)
}
```

> ⚠️ **`pe_subnet_key` is mandatory.** Terraform plan will fail if it's missing from any enabled tenant.
>
> ⚠️ **`speech_services` and `content_understanding` blocks are mandatory** in every tenant file, even when disabled. A missing block fails the plan with `all map elements must have the same type`.

Refer to `params/test/tenants/README.md` for complete configuration options.

#### 2. Create APIM Policy File (Optional)

If enabling APIM for the tenant, create routing policies:

```bash
mkdir -p params/apim/tenants/my-new-tenant
touch params/apim/tenants/my-new-tenant/api_policy.xml
```

Edit `params/apim/tenants/my-new-tenant/api_policy.xml` with service routing:

```xml
<policies>
  <inbound>
    <set-header name="X-Tenant-Id" exists-action="override">
      <value>my-new-tenant</value>
    </set-header>
    
    <choose>
      <when condition="@(context.Request.Url.Path.StartsWith(&quot;/my-new-tenant/openai&quot;))">
        <set-backend-service base-url="{{my-new-tenant-openai-endpoint}}" />
        <authentication-managed-identity resource="https://cognitiveservices.azure.com" />
      </when>
      <when condition="@(context.Request.Url.Path.StartsWith(&quot;/my-new-tenant/docint&quot;))">
        <set-backend-service base-url="{{my-new-tenant-docint-endpoint}}" />
        <authentication-managed-identity resource="https://cognitiveservices.azure.com" />
      </when>
    </choose>
  </inbound>
</policies>
```

#### 3. Deploy

Deploy the tenant:

```bash
./scripts/deploy-terraform.sh apply test
```

#### 4. Verify Deployment

After apply, verify in Azure Portal:
- Azure Portal → Resource Groups → `my-new-tenant-rg`
- APIM → Products → my-new-tenant (if APIM enabled)
- APIM → APIs → my-new-tenant (if APIM enabled)
- APIM → Named Values → my-new-tenant-*-endpoint (if APIM enabled)

### Deployment Best Practices

#### Scaled Strategy for foundry_project

The foundry stack runs after tenants and uses `parallelism=1` to avoid Azure Cognitive Services ETag conflicts.

**Automation**: Use `./scripts/deploy-terraform.sh apply test`.

### APIM Tenant Configuration

When a tenant has APIM enabled, verify routing and policies:

#### Validation Checks (Run at Plan Time)

Two validation checks ensure configuration consistency:
- ✅ Policy file X-Tenant-Id matches folder name
- ✅ All referenced services have `enabled = true` in tenant.tfvars
- ✅ No undefined named values in policy

If validation fails, plan output identifies the exact issue.

#### Review APIM Resources

After apply, verify in Azure Portal:
- APIM → Products → {tenant-name}
- APIM → APIs → {tenant-name}
- APIM → Named Values → {tenant-name}-*-endpoint

### Updating APIM Global Policy

Edit `params/apim/global_policy.xml` to modify:
- PII redaction patterns
- Rate limiting
- Authentication

Changes apply to **all** APIs immediately on next apply.

### Monitoring APIM

**Gateway Logs (KQL)**:
```kusto
ApiManagementGatewayLogs
| where TimeGenerated > ago(1h)
| where Url contains 'wlrs' or Url contains 'sdpr'
| summarize RequestCount=count() by bin(TimeGenerated, 5m), tostring(split(Url, '/')[3])
| render timechart
```

**Tenant Request Summary**:
```kusto
ApiManagementGatewayLogs
| where TimeGenerated > ago(24h)
| summarize 
    TotalRequests=count(),
    SuccessCount=sumif(1, ResponseCode < 400),
    ErrorCount=sumif(1, ResponseCode >= 400),
    AvgLatency=avg(Duration)
  by tostring(split(Url, '/')[3])
| sort by TotalRequests desc
```

**Policy Errors**:
```kusto
ApiManagementGatewayLogs
| where ResponseCode >= 400
| where TimeGenerated > ago(1h)
| project TimeGenerated, Url, ResponseCode, Message, Latency=Duration
| order by TimeGenerated desc
| take 50
```

---

### Monitoring Architecture

```mermaid
flowchart LR
    subgraph "Data Sources"
        AI[AI Foundry]
        OAI[OpenAI]
        APIM[APIM]
        APPGW[App Gateway]
    end
    
    subgraph "Monitoring Stack"
        LAW[Log Analytics]
        APPI[App Insights]
    end
    
    subgraph "Alerting"
        ALERTS[Azure Monitor Alerts]
        ACTION[Action Groups]
    end
    
    AI --> LAW
    OAI --> LAW
    APIM --> LAW
    APPGW --> LAW
    
    LAW --> APPI
    LAW --> ALERTS
    ALERTS --> ACTION
```

### Key Metrics to Monitor

| Resource | Metric | Threshold |
|----------|--------|-----------|
| OpenAI | Token usage | 80% of quota |
| OpenAI | Latency (p99) | > 5s |
| AI Search | Query latency | > 500ms |
| APIM | Failed requests | > 5% |
| App Gateway | Unhealthy hosts | > 0 |
| Cosmos DB | RU consumption | > 80% |

### Scaling Tenants

**Adding capacity to a tenant:**

1. Update the tenant configuration in `params/{env}/tenants.tfvars`
2. Increase SKU or capacity values
3. Run `terraform apply`

**Moving tenant to dedicated PE subnet:**

1. Update `private_endpoint_subnet_id` in tenant config
2. Resources will be recreated with new PE

### Backup & Recovery

| Resource | Backup Method | RTO |
|----------|---------------|-----|
| Key Vault | Soft delete + purge protection | Immediate |
| Storage | Blob versioning + soft delete | Minutes |
| Cosmos DB | Continuous backup | Point-in-time |
| AI Search | No built-in (use index snapshots) | Hours |

---

## Troubleshooting

### Common Issues

#### 1. Foundry Project ETag Conflicts

**Symptom**: `Error creating AI Project: ETags do not match` when deploying foundry_project

**Cause**: Concurrent foundry_project creation triggers Azure service conflicts

**Solution**: The `foundry` stack already runs with `parallelism=1` to avoid this. Re-run the deployment:
```bash
./scripts/deploy-terraform.sh apply ${ENVIRONMENT} --auto-approve
```

**Automation**: The stack engine handles this automatically with retry logic.

#### 2. AI Foundry Service Soft Delete

**Symptom**: `Cannot create AI Foundry: Account already exists` after recent destroy

**Cause**: Azure Cognitive Services has 48-hour soft-delete period

**Solution**: Purge the soft-deleted account:
```bash
az cognitiveservices account purge \
  --name ai-services-hub-test-foundry \
  --resource-group ai-services-hub-test \
  --location "canadaeast"
```

**Automation**: Add to cleanup workflow or wait 48 hours before redeploying

#### 3. Private Endpoint DNS Not Resolving

**Symptom**: Resources created but connectivity fails

**Cause**: Azure Policy hasn't created DNS zone group yet

**Solution**: Wait for policy propagation (up to 10 minutes) or check:

```bash
az network private-endpoint dns-zone-group list \
  --resource-group <rg> \
  --endpoint-name <pe-name>
```

#### 4. Cross-Region PE Connectivity

**Symptom**: Cannot reach Canada East AI Foundry from Canada Central VNet

**Cause**: Private DNS zone not linked to VNet

**Solution**: Verify DNS zone link exists:

```bash
az network private-dns link vnet list \
  --resource-group <dns-zone-rg> \
  --zone-name privatelink.cognitiveservices.azure.com
```

#### 5. OpenAI Model Deployment Fails

**Symptom**: Model deployment returns capacity error

**Cause**: Insufficient quota in region

**Solution**: 
1. Check quota: Azure Portal → OpenAI → Quotas
2. Request increase or reduce capacity
3. Try different region if available

#### 6. Terraform State Drift

**Symptom**: Tags keep showing as changed

**Cause**: Azure Policy adds tags after creation

**Solution**: Already handled via `lifecycle { ignore_changes = [tags] }`

#### 7. Storage Account Already Exists

**Symptom**: Storage account creation fails because it already exists in Azure

**Cause**: Resource was created outside of Terraform (manual deployment, prior test, etc.)

**Solution**: Import the existing resource into Terraform state:

```bash
terraform import \
  -var-file="params/test/shared.tfvars" \
  -var-file="params/test/tenants.tfvars" \
  'module.tenant["tenant-name"].azurerm_storage_account.this[0]' \
  '/subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Storage/storageAccounts/{account-name}'
```


#### 8. Terraform State Lock

**Symptom**: `Error acquiring the state lock: Bad Request` or operations hang

**Cause**: Previous deployment crashed and left state lock file

**Solution**: Force unlock (use with caution on active deployments):

```bash
terraform force-unlock -force {lock-id}
```

**Verification**: Check lock status before applying:
```bash
az storage blob metadata show \
  --container-name tfstate \
  --name "ai-services-hub/test/terraform.tfstate" \
  --account-name tftestaihubtracking \
  --query "metadata"
```

### Diagnostic Queries

**Check AI Foundry requests (KQL):**

```kusto
AzureDiagnostics
| where ResourceProvider == "MICROSOFT.COGNITIVESERVICES"
| where Category == "RequestResponse"
| project TimeGenerated, OperationName, DurationMs, ResultType
| order by TimeGenerated desc
| take 100
```

**Check APIM errors (KQL):**

```kusto
ApiManagementGatewayLogs
| where ResponseCode >= 400
| summarize count() by bin(TimeGenerated, 1h), ResponseCode
| render timechart
```

---

## Folder Structure

```
infra-ai-hub/
├── stacks/                            # Isolated Terraform root modules (one state file each)
│   ├── shared/                        # Phase 1: VNet, subnets, AI Foundry Hub, App GW, WAF, KV, ACR, monitoring
│   ├── tenant/                        # Phase 2: Per-tenant resources (AI Search, CosmosDB, DI, Content Understanding, Storage, KV)
│   ├── foundry/                       # Phase 3: AI Foundry projects per tenant (parallelism=1)
│   ├── apim/                          # Phase 3: API Management gateway, policies, tenant subscriptions
│   └── tenant-user-mgmt/             # Phase 3: Entra ID user/group assignments (requires Graph API)
│
├── modules/
│   ├── network/               # Subnet infrastructure
│   ├── ai-foundry-hub/        # Shared AI Foundry
│   ├── tenant/                # Per-tenant resources
│   ├── content-understanding/ # Per-tenant Content Understanding account (AIServices, Canada Central), called by tenant/
│   ├── apim/                  # API Management
│   ├── app-gateway/           # Application Gateway
│   ├── waf-policy/            # WAF rules
│   ├── container-registry/    # Shared ACR
│   ├── container-app-environment/  # ACA
│   └── app-configuration/     # Feature flags
│
├── scripts/
│   ├── deploy-terraform.sh    # Public entrypoint for all Terraform operations
│   └── deploy-scaled.sh       # Internal stack engine (parallel execution, auto-recovery)
│
└── params/
    ├── apim/
    │   ├── global_policy.xml              # PII redaction (all APIs)
    │   ├── fragments/                     # Reusable authentication policies
    │   │   ├── cognitive-services-auth.xml  # Managed identity for OpenAI, DI, Search
    │   │   ├── storage-auth.xml             # Managed identity for Blob Storage
    │   │   ├── cosmosdb-auth.xml            # Managed identity for Cosmos DB
    │   │   └── keyvault-auth.xml            # Managed identity for Key Vault
    │   └── tenants/
    │       └── {tenant-name}/
    │           └── api_policy.xml        # Tenant-specific routing
    │
    ├── dev/
    │   ├── shared.tfvars                  # Shared config (APIM, App GW, network, monitoring)
    │   └── tenants.tfvars                 # All dev tenant configurations (map format)
    ├── test/
    │   ├── shared.tfvars
    │   └── tenants.tfvars                 # All test tenant configurations (map format)
    └── prod/
        ├── shared.tfvars
        └── tenants.tfvars                 # All prod tenant configurations (map format)
```

---

## Validated Deployment Status

✅ **Multi-Tenant Infrastructure**: Fully operational
- Network: VNet, subnets, NSGs deployed and validated
- AI Foundry Hub: Deployed with cross-region support (Canada Central→Canada East)
- Foundry Projects: Per-tenant projects created successfully
- Tenant Services: Multiple tenants (wlrs, sdpr-invoice-automation) with mixed service configurations
- APIM: Tenant-specific routing, policies, and PII redaction active

✅ **Deployment Process**: Stack-based engine validated
- Phase 1: `shared` stack (network, AI Foundry Hub, App GW, WAF, KV, monitoring)
- Phase 2: `tenant` stacks in parallel (per-tenant fan-out with isolated state)
- Phase 3: `foundry` + `apim` + `tenant-user-mgmt` in parallel
- Auto-recovery: deposed object cleanup, import-on-conflict, transient error retry

✅ **Resource Import**: Tested and working
- Storage account import procedure operational
- Batch import scripts available

✅ **Integration Tests**: Passing
- API Gateway logs show successful tenant requests
- Routing by tenant working correctly
- Service endpoints accessible

---

## Version Compatibility

| Component | Version | Status |
|-----------|---------|--------|
| Terraform | >= 1.12.0 | ✅ Validated |
| AzureRM Provider | >= 4.20.0 | ✅ Validated |
| AzAPI Provider | >= 2.5.0 | ✅ Validated |
| AVM APIM | 0.0.6 | ✅ Validated |
| AVM App Gateway | 0.4.3 | ✅ Validated |
| AVM Container Registry | 0.5.0 | ✅ Deployed |
| AVM Container App Env | 0.3.0 | ✅ Deployed |

---

## Azure OpenAI vs AI Foundry

Understanding the difference:

| Concept | Description |
|---------|-------------|
| **Azure OpenAI Service** | LLM API service (GPT-4o, embeddings). Uses `kind: OpenAI` |
| **Azure AI Foundry** | Orchestration platform (formerly AI Studio) with Hubs and Projects |
| **AI Foundry Hub** | Uses `kind: AIServices` which **includes** OpenAI + other AI capabilities |
| **AI Project** | Workspace within a Hub for organizing ML assets per tenant |

```mermaid
flowchart TB
    subgraph "AI Foundry Hub (AIServices)"
        OPENAI[OpenAI Endpoints]
        SPEECH[Speech Services]
        VISION[Computer Vision]
        LANG[Language Services]
    end
    
    subgraph "Tenant OpenAI (OpenAI)"
        GPT[GPT Models]
        EMB[Embeddings]
        DALLE[DALL-E]
    end
    
    HUB[Shared Hub] --> OPENAI
    HUB --> SPEECH
    HUB --> VISION
    HUB --> LANG
    
    TENANT[Per-Tenant] --> GPT
    TENANT --> EMB
    TENANT --> DALLE
```

In this infrastructure:
- **AI Foundry Hub** = Shared, deployed to Canada East for model availability
- **Per-tenant OpenAI** = Dedicated `kind: OpenAI` accounts for isolation

---

## Local Development Deployment

This guide explains how to deploy infrastructure from your local machine to the **dev environment only**. This workflow allows platform maintainers to iterate quickly on infrastructure changes in the dev environment. Promotions to test and prod happen exclusively through GitHub Actions after gated review and approval.

### Why This Workflow Exists

**Private Endpoints Block Public Access**: This infrastructure uses private endpoints for all Azure PaaS services (Key Vault, Storage, AI services, etc.). While GitHub Actions can deploy control plane resources (creating VMs, networks, etc.) using OIDC authentication, they **cannot access the data plane** (reading secrets, uploading blobs) when private endpoints are enabled.

**Azure Bastion Provides Network Access**: By opening an Azure Bastion native tunnel (SOCKS5) to a jumpbox VM inside the VNet, your local machine can reach private endpoints as if it were inside the Azure VNet. This enables Terraform to perform data plane operations like reading Key Vault secrets during deployment — with no public proxy and no shared password (auth is Entra ID + RBAC).

**Dev-Only Local Deployments**: Local deployments are restricted to the **dev environment only**. Once the infrastructure is stable, dev deployments can also be triggered via GitHub Actions workflow dispatch. Promotions to test and prod environments happen exclusively through GitHub Actions workflows after gated review and approval.

For a detailed technical explanation, see the [Technical Deep Dive: Control vs Data Plane](../docs/technical-deep-dive.html).

---

### Prerequisites

Before starting, ensure you have:

- **Docker** installed and running on your local machine (for the Privoxy bridge)
- **Azure CLI** authenticated (`az login`), with the `bastion` and `ssh` extensions (the proxy script installs them)
- **Terraform** >= 1.12.0 installed
- **"Virtual Machine Administrator Login"** RBAC on the jumpbox (request from the platform team)
- **Appropriate Azure permissions** (Contributor or Owner on the subscription)

---

### Required: Load `TF_VAR_subnet_allocation`

For local runs, `TF_VAR_subnet_allocation` is required. Fetch the environment JSON from tools storage and export it before running `plan/apply`.

```bash
# Switch to tools subscription to read the source file
az account set --subscription "da4cf6-tools - AI Services Hub"

# Example: prod allocation (adjust file name for dev/test as needed)
TF_VAR_subnet_allocation=$(az storage blob download \
  --account-name tftoolsaihubtracking \
  --container-name network-info \
  --name subnet-allocation/subnet-allocation-prod.json \
  --auth-mode login \
  --file - | jq -c .)

export TF_VAR_subnet_allocation

# Switch back to target environment subscription before terraform operations
az account set --subscription "da4cf6-dev - AI Services Hub"
```

If this variable is missing, Terraform validation for `subnet_allocation` will fail.

---

### Architecture Overview

```
Local Machine (Terraform)
        ↓
HTTP Proxy (Privoxy on localhost:8118)
        ↓
SOCKS5 Proxy (Azure Bastion tunnel on localhost:8228)
        ↓
Azure Bastion native tunnel (Entra ID auth)
        ↓
Jumpbox VM (in VNet)
        ↓
Private Endpoints (Key Vault, Storage, AI Services, etc.)
```

The workflow uses:
1. **Bastion proxy script** - Opens a SOCKS5 tunnel to Azure via Bastion native tunnelling
2. **Privoxy** - Converts the SOCKS5 proxy to HTTP/HTTPS proxy (Terraform-compatible)

The Bastion + jumpbox are provisioned by the [`bcgov/action-deployer-vm-bastion-alz`](https://github.com/bcgov/action-deployer-vm-bastion-alz) action into the `ai-hub-bastion-tools` resource group (tools subscription). That same action publishes the local-dev tunnel scripts, so we don't vendor them — fetch them from upstream on demand.

---

### Step 1: Open the Bastion SOCKS5 tunnel

There are no credentials to copy — Bastion native tunnelling authenticates with your `az login` session (Entra ID + RBAC). The jumpbox + Bastion live in the **tools subscription**.

Fetch the upstream consumer script (pinned to the action version we deploy with) and run it. Full instructions — including the PowerShell variant and troubleshooting — are in [`initial-setup/infra/scripts/bastion-proxy.md`](../initial-setup/infra/scripts/bastion-proxy.md).

```bash
curl -fsSL \
  https://raw.githubusercontent.com/bcgov/action-deployer-vm-bastion-alz/v1.0.0/bastion-consumer-scripts/bastion-proxy.sh \
  -o bastion-proxy.sh
chmod +x bastion-proxy.sh

# Our tools stack is named ai-hub-<env>. Port 8228 matches docker-compose.yml.
./bastion-proxy.sh \
  -g ai-hub-bastion-tools \
  -b ai-hub-bastion \
  -v ai-hub-jumpbox \
  -s <tools-subscription-id> \
  -t <tenant-id> \
  -p 8228
```

Leave this terminal running. You should see:
```
SOCKS5 proxy ready on localhost:8228
```

**Note**: if the cost-saving automation has deleted the Bastion off-hours, ask the platform team to run the `Create-BastionHost` runbook (or wait for the weekday recreate).

---

### Step 2: Start Privoxy (HTTP Proxy)

Privoxy converts the SOCKS5 proxy to an HTTP/HTTPS proxy that Terraform and the Azure CLI can use.

**Start Privoxy** (in a new terminal) — using the published image, or `docker compose up -d`:

```bash
docker run --rm -d --name privoxy \
  --network host \
  -e SOCKS_HOST=127.0.0.1 \
  -e SOCKS_PORT=8228 \
  ghcr.io/bcgov/ai-hub-tracking/azure-proxy/privoxy:latest
```

**Command breakdown**:
- `--network host` - Use host networking to access localhost:8228
- `-e SOCKS_HOST=127.0.0.1` - Point to the Bastion SOCKS5 proxy
- `-e SOCKS_PORT=8228` - The port the Bastion proxy script opened
- `-d` - Run in detached mode

Privoxy will now be listening on `localhost:8118`.

**Verify it's running**:
```bash
docker ps | grep privoxy
```

---

### Step 3: Configure Environment Variables and terraform.tfvars

#### A. Set Environment Variables

Set up backend configuration for the dev environment:

```bash
export BACKEND_RESOURCE_GROUP="da4cf6-dev-networking"
export BACKEND_STORAGE_ACCOUNT="tfdevaihubtracking"
export ENVIRONMENT="dev"
```

#### B. Configure terraform.tfvars

The `infra-ai-hub/terraform.tfvars` file contains dev environment configuration. **This file is git-ignored** and must be obtained from another developer or configured manually.

**Location**: `infra-ai-hub/terraform.tfvars`

**Sample configuration** (replace placeholder values with actual values from your team):

```hcl
app_env             = "dev"
app_name            = "ai-services-hub"
resource_group_name = "ai-services-hub-dev"
location            = "Canada Central"
common_tags = {
  environment = "dev"
  repo_name   = "ai-hub-tracking"
  app_env     = "dev"
}
subscription_id            = "$dev_subscription_id"
tenant_id                  = "$tenant_id"
client_id                  = ""
use_oidc                   = false
vnet_name                  = "$licenseplate-dev-vwan-spoke"
vnet_resource_group_name   = "$licenseplate-dev-networking"
source_vnet_address_space  = "$source_address_space"
```

**Placeholder values to replace**:
- `$dev_subscription_id` - Your dev Azure subscription ID
- `$tenant_id` - Your Azure AD tenant ID
- `$licenseplate` - Your license plate (e.g., `da4cf6`)
- `$dev_address_space` - Dev VNet address space
- `$source_address_space` - Source VNet address space

**Important Notes**:
- This file is **not committed to git** (listed in `.gitignore`)
- Obtain a copy from another developer on your team with actual values filled in
- This configuration is for **dev environment only** - test and prod are deployed via GitHub Actions

---

### Step 4: Preview Changes (Terraform Plan)

Run a Terraform plan to preview what changes will be made:

```bash
cd /home/alstruk/GitHub/ai-hub-tracking/infra-ai-hub && \
HTTP_PROXY="http://127.0.0.1:8118" \
HTTPS_PROXY="http://127.0.0.1:8118" \
NO_PROXY="management.azure.com,login.microsoftonline.com,graph.microsoft.com,registry.terraform.io,releases.hashicorp.com,github.com,objects.githubusercontent.com" \
CI="true" \
BACKEND_RESOURCE_GROUP="${BACKEND_RESOURCE_GROUP}" \
BACKEND_STORAGE_ACCOUNT="${BACKEND_STORAGE_ACCOUNT}" \
./scripts/deploy-terraform.sh plan ${ENVIRONMENT}
```

**Environment variables explained**:
- `HTTP_PROXY` / `HTTPS_PROXY` - Route traffic through Privoxy (which routes through the Bastion SOCKS tunnel)
- `NO_PROXY` - Bypass proxy for Azure control plane and Terraform registry (these are publicly accessible)
- `CI="true"` - Enables non-interactive mode in the deployment script
- `BACKEND_RESOURCE_GROUP` - Resource group containing Terraform state storage
- `BACKEND_STORAGE_ACCOUNT` - Storage account for Terraform state

---

### Step 5: Deploy Infrastructure (Terraform Apply)

Deploy using stack orchestration:

```bash
cd /home/alstruk/GitHub/ai-hub-tracking/infra-ai-hub && \
HTTP_PROXY="http://127.0.0.1:8118" \
HTTPS_PROXY="http://127.0.0.1:8118" \
NO_PROXY="management.azure.com,login.microsoftonline.com,graph.microsoft.com,registry.terraform.io,releases.hashicorp.com,github.com,objects.githubusercontent.com" \
CI="true" \
BACKEND_RESOURCE_GROUP="${BACKEND_RESOURCE_GROUP}" \
BACKEND_STORAGE_ACCOUNT="${BACKEND_STORAGE_ACCOUNT}" \
./scripts/deploy-terraform.sh apply ${ENVIRONMENT} --auto-approve
```

Apply order is deterministic:
1. `shared`
2. `tenant` (per tenant, parallel)
3. `foundry` + `apim` + `tenant-user-mgmt` (all in parallel)

```mermaid
flowchart TD
  subgraph APPLY
    S["1 shared stack - shared.tfstate"]

    subgraph TPAR["2 tenant stack - parallel fan-out"]
      T1["tenant sdpr-invoice-automation - tenant-sdpr-key.tfstate"]
      T2["tenant wlrs-water-form-assistant - tenant-wlrs-key.tfstate"]
      TN["tenant N - tenant-key.tfstate"]
    end

    subgraph P3["3 parallel stacks"]
      F["foundry stack - foundry.tfstate - parallelism 1"]
      A["apim stack - apim.tfstate"]
      U["tenant-user-mgmt stack - tenant-user-management.tfstate - runs only with Graph User.Read.All"]
    end
  end

  S --> T1
  S --> T2
  S --> TN

  T1 --> F
  T2 --> F
  TN --> F

  T1 --> A
  T2 --> A
  TN --> A

  T1 --> U
  T2 --> U
  TN --> U
```

Recommendation: use `apply` as the primary deployment path.

Dependency details in this flow:
- `tenant` reads from `shared` (`private_endpoint_subnet_id`, `log_analytics_workspace_id`, `ai_foundry_hub_id`)
- `foundry` reads from `shared` (`ai_foundry_hub_id`) and all `tenant-*` states
- `apim` reads from `shared` (network + AI + observability + key vault outputs) and all `tenant-*` states
- `tenant-user-mgmt` reads from all `tenant-*` states and is conditionally skipped if Graph permissions are missing
- During `plan`, `foundry`, `apim`, and `tenant-user-mgmt` skip tenant-specific resources that require tenant state outputs or resource groups when a newly added tenant has not been applied yet
- Phase 3 stacks (`foundry`, `apim`, `tenant-user-mgmt`) have no cross-dependencies and run concurrently

---

### Step 6: Run Integration Tests (Optional)

Test the deployed infrastructure using the integration test suite:

```bash
cd tests/integration

# Run all tests against your environment
TEST_ENV=${ENVIRONMENT} ./run-tests.sh --group all

# Run the direct-only suites (public APIM/App Gateway paths)
TEST_ENV=${ENVIRONMENT} ./run-tests.sh --group direct

# Run the proxy-only suite (Key Vault fallback)
TEST_ENV=${ENVIRONMENT} ./run-tests.sh --group proxy
```

The tests validate:
- API routing through APIM
- Optional Azure AI Evaluation scoring
- Tenant isolation
- Service connectivity

---

### Step 7: Destroy Landing Zone (Cost Savings)

**⚠️ DEV ENVIRONMENT ONLY**: This destroy operation should **only** be performed on the dev environment to save costs when not actively developing. **Never destroy test or prod environments** - they are managed through GitHub Actions and should remain persistent.

When you're done working in dev, destroy the infrastructure to avoid accruing charges:

```bash
cd /home/alstruk/GitHub/ai-hub-tracking/infra-ai-hub && \
HTTP_PROXY="http://127.0.0.1:8118" \
HTTPS_PROXY="http://127.0.0.1:8118" \
NO_PROXY="management.azure.com,login.microsoftonline.com,graph.microsoft.com,registry.terraform.io,releases.hashicorp.com,github.com,objects.githubusercontent.com" \
CI="true" \
BACKEND_RESOURCE_GROUP="${BACKEND_RESOURCE_GROUP}" \
BACKEND_STORAGE_ACCOUNT="${BACKEND_STORAGE_ACCOUNT}" \
./scripts/deploy-terraform.sh destroy ${ENVIRONMENT} --auto-approve
```

Destroy runs in strict reverse dependency order:
1. `tenant-user-mgmt` + `apim` + `foundry` (all in parallel)
2. `tenant` (per tenant, parallel)
3. `shared`

```mermaid
flowchart TD
  subgraph DESTROY
    subgraph P3_D["1 parallel stacks destroy"]
      U["tenant-user-mgmt destroy - conditional on Graph access"]
      A["apim destroy"]
      F["foundry destroy"]
    end

    subgraph TPAR_D["2 tenant destroy - parallel fan-out"]
      T1["tenant sdpr-invoice-automation destroy"]
      T2["tenant wlrs-water-form-assistant destroy"]
      TN["tenant N destroy"]
    end

    S["3 shared destroy - last stack removed"]
  end

  U --> T1
  U --> T2
  U --> TN
  A --> T1
  A --> T2
  A --> TN
  F --> T1
  F --> T2
  F --> TN
  T1 --> S
  T2 --> S
  TN --> S
```

Recommendation: use `destroy` as the primary teardown path.

Destroy guardrails in this flow:

- Reverse ordering prevents deleting shared resources while downstream stacks still reference them
- Tenant destroys run in parallel but each tenant keeps isolated Terraform data (`TF_DATA_DIR`) to avoid init collisions
- Shared is always destroyed last because it provides hub/network/observability/security outputs consumed by other stacks

**Important**:
- The `destroy` command reverses stack dependency order for isolated-state environments
- This is a cost-saving measure for dev environments only
- Test and prod environments are persistent and managed through CI/CD pipelines

---

### Environment Promotion Strategy

This project follows a strict environment promotion workflow:

**Dev Environment** (Local or GitHub Actions):
- Multiple developers can work in parallel locally using this guide
- Can also be triggered via GitHub Actions workflow dispatch for remote deployment
- Used for rapid iteration and testing infrastructure changes
- Resources can be destroyed when not in use to save costs

**Test Environment** (GitHub Actions Only):
- **Never deployed from local machines**
- Automatically promoted from dev via GitHub Actions after code review
- Requires pull request approval and successful CI checks
- Used for integration testing and validation before production
- Persistent infrastructure (not destroyed)

**Prod Environment** (GitHub Actions Only):
- **Never deployed from local machines**
- Automatically promoted from test via GitHub Actions after gated approval
- Requires additional approvals and release gates
- Production-grade infrastructure with full monitoring and SLAs
- Persistent infrastructure (not destroyed)

**Deployment Flow**:
```
Local Dev → Push to branch → PR Review → Merge to main → Deploy to Test → Approval → Deploy to Prod
```

Each environment has:
- **Separate Terraform state** - Stored in environment-specific storage accounts
- **Separate Azure resources** - Deployed to environment-specific resource groups
- **Separate configuration** - Using environment-specific `params/{env}/` files
- **Separate access controls** - RBAC permissions per environment


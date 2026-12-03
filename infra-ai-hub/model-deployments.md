# Model Deployments & Quota Allocation

> **IMPORTANT:** This file must be updated whenever tenants are added, removed, or their model deployments are modified.
> See [IaC Coder Skills](../.github/skills/iac-coder/SKILL.md) for the mandatory update rule.

This document tracks the OpenAI model capacity allocated to each tenant across all environments.
Capacity values for **GlobalStandard** deployments are in **thousands of Tokens Per Minute (TPM)**.
Provisioned deployments use **PTU** instead, and their effective input TPM depends on the model-specific PTU throughput table published by Microsoft Learn.
Percentage values show the share of the regional quota limit consumed by each tenant.

Content Understanding model deployments are not on the Canada East hub. They live on per-tenant Content Understanding
accounts in Canada Central and are tracked separately in
[Content Understanding](#content-understanding-per-tenant-accounts-canada-central).

## Regional Quota Limits (Canada East)

These are the maximum TPM quotas available per model across the entire subscription.
All models listed are available via GlobalStandard SKU without explicit access approval.

| Model | Kind | Quota Limit (TPM) |
|-------|------|------------------:|
| gpt-4.1 | Chat | 30,000 |
| gpt-4.1-mini | Chat | 150,000 |
| gpt-4.1-nano | Chat | 150,000 |
| gpt-4o | Chat | 30,000 |
| gpt-4o-mini | Chat | 150,000 |
| gpt-5 | Chat | 30,000 |
| gpt-5-mini | Chat | 10,000 |
| gpt-5-nano | Chat | 150,000 |
| gpt-5.1-chat | Chat (Preview) | 5,000 |
| gpt-5.1-codex-mini | Code | 10,000 |
| gpt-5.4 | Chat | 10,000 |
| gpt-5.6-luna | Chat | 10,000 |
| gpt-5.6-sol | Chat | 10,000 |
| gpt-5.6-terra | Chat | 10,000 |
| gpt-6-astra | Chat | 10,000 |
| gpt-6-luna | Chat | 10,000 |
| gpt-6-sol | Chat | 10,000 |
| gpt-6.1-terra | Chat | 10,000 |
| o1 | Reasoning | 5,000 |
| o3-mini | Reasoning | 5,000 |
| o4-mini | Reasoning | 10,000 |
| text-embedding-ada-002 | Embedding | 10,000 |
| text-embedding-3-large | Embedding | 10,000 |
| text-embedding-3-small | Embedding | 10,000 |

### Cohere Models (Canada East)

| Model | Kind | Quota Limit |
|-------|------|------------:|
| cohere-command-a | Chat | 1,000 |
| Cohere-command-r | Chat | not tracked |
| Cohere-command-r-08-2024 | Chat | not tracked |
| Cohere-command-r-plus | Chat | not tracked |
| Cohere-command-r-plus-08-2024 | Chat | not tracked |
| Cohere-embed-v3-english | Embedding | not tracked |
| Cohere-embed-v3-multilingual | Embedding | not tracked |
| Cohere-rerank-v4.0-pro | Rerank | 3,000 |
| Cohere-rerank-v4.0-fast | Rerank | 3,000 |

### Mistral Models (Canada East)

Mistral models are serverless MaaS (pay-per-token). The Foundry deployment UI reports a 10M TPM total quota for `Mistral-Large-3`; the document AI model does not yet have an agreed shared allocation target in this repo.

| Model | Kind | Quota Limit |
|-------|------|------------:|
| Mistral-Large-3 | Chat / Vision | 10,000 |
| mistral-document-ai-2512 | Document AI | not documented |

---

## TEST Environment

Quota allocation strategy: **1% per tenant** for all models.

The table below covers the quota-based **GlobalStandard** deployments. Provisioned deployments are listed separately because their capacity is measured in PTU, not k TPM.

| Model | Quota Limit | wlrs (1%) | sdpr (1%) | nr-dap (1%) | gcpe (1%) | ai-hub-admin (1%) | Total (5%) | Remaining |
|-------|------------:|----------:|----------:|------------:|----------:|------------------:|-----------:|----------:|
| gpt-4.1 | 30,000 | 300 | 300 | 300 | 300 | 300 | 1,500 (5%) | 28,500 |
| gpt-4.1-mini | 150,000 | 1,500 | 1,500 | 1,500 | 1,500 | 1,500 | 7,500 (5%) | 142,500 |
| gpt-4.1-nano | 150,000 | 1,500 | 1,500 | 1,500 | 1,500 | 1,500 | 7,500 (5%) | 142,500 |
| gpt-4o | 30,000 | 300 | 300 | 300 | 300 | 300 | 1,500 (5%) | 28,500 |
| gpt-4o-mini | 150,000 | 1,500 | 1,500 | 1,500 | 1,500 | 1,500 | 7,500 (5%) | 142,500 |
| gpt-5-mini | 10,000 | 100 | 100 | 100 | 100 | 100 | 500 (5%) | 9,500 |
| gpt-5-nano | 150,000 | 1,500 | 1,500 | 1,500 | 1,500 | 1,500 | 7,500 (5%) | 142,500 |
| gpt-5.1-chat | 5,000 | 50 | 50 | 50 | 50 | 50 ¹ | 250 (5%) | 4,750 |
| gpt-5.1-codex-mini | 10,000 | 100 | 100 | 100 | 100 | 100 | 500 (5%) | 9,500 |
| o1 | 5,000 | 50 | 50 | 50 | 50 | 50 | 250 (5%) | 4,750 |
| o3-mini | 5,000 | 50 | 50 | 50 | 50 | 50 | 250 (5%) | 4,750 |
| o4-mini | 10,000 | 100 | 100 | 100 | 100 | 100 | 500 (5%) | 9,500 |
| text-embedding-ada-002 | 10,000 | 100 | 100 | 100 | 100 | 100 | 500 (5%) | 9,500 |
| text-embedding-3-large | 10,000 | 100 | 100 | 100 | 100 | 100 | 500 (5%) | 9,500 |
| text-embedding-3-small | 10,000 | 100 | 100 | 100 | 100 | 100 | 500 (5%) | 9,500 |

### TEST Provisioned Deployments

| Tenant | Deployment | Model | Scale Type | Capacity | Input TPM per PTU | Output Weight | Effective input-equivalent TPM | Raw fallback TPM |
|-------|------------|-------|------------|---------:|------------------:|--------------:|-------------------------------:|-----------------:|
| wlrs | gpt-5.1 | gpt-5.1 | GlobalProvisionedManaged | 15 PTU | 4,750 | 8x | 71,250 | 8,906 |

The raw fallback cap is still calculated as `floor(input_equivalent_tokens_per_minute / output_tokens_to_input_ratio)`.
For GPT-5.1, APIM now enforces non-streaming traffic with response-weighted actual usage on a dedicated PTU backend using `prompt_tokens * 1 + completion_tokens * 8` against the `71,250` weighted TPM budget. The `8,906` raw TPM value remains published as a fallback ceiling for streaming requests, where APIM cannot reliably read final SSE usage before the stream is returned.

### Cohere Models (ai-hub-admin only)

The following 6 models were tested and excluded:
- `Cohere-command-r`, `Cohere-command-r-plus` — **deprecated** (`ServiceModelDeprecated` since 06/30/2025)
- `Cohere-command-r-08-2024`, `Cohere-command-r-plus-08-2024`, `Cohere-embed-v3-english`, `Cohere-embed-v3-multilingual` — **not in BC Gov Private Marketplace** (`UserError`)

| Model | Quota Limit | ai-hub-admin |
|-------|------------:|-------------:|
| cohere-command-a | 1,000 | 10 |
| Cohere-rerank-v4.0-pro | 3,000 | 30 |
| Cohere-rerank-v4.0-fast | 3,000 | 30 |

### Mistral Models (ai-hub-admin only)

The following 5 models were tested and excluded:
- `mistral-medium-2505`, `mistral-small-2503`, `Codestral-2501` — **not in BC Gov Private Marketplace** (`Error`)
- `mistral-ocr-2503` — **not supported** (`DeploymentModelNotSupported`)
- `mistral-document-ai-2505` — **retired**; Azure ended inference on 2026-07-20 and the model is `Deprecated` in Canada East. Superseded by `mistral-document-ai-2512`. The deployment stayed `Succeeded` in ARM after retirement, so `terraform apply` kept passing while OCR calls failed at the data plane.

2 Mistral models are serverless MaaS (pay-per-token). Based on the Foundry deployment settings, `Mistral-Large-3` has a 10M TPM total quota and `ai-hub-admin` now reserves 1% of that total. The document AI model remains at the minimal allocation until a separate quota target is defined.

| Model | Kind | Quota Limit | ai-hub-admin |
|-------|------|------------:|-------------:|
| Mistral-Large-3 | Chat / Vision | 10,000 | 100 |
| mistral-document-ai-2512 | Document AI | not documented | 1 |

> ¹ `ai-hub-admin / gpt-5.1-chat` uses a custom content filter policy (`ai-hub-admin-gpt-5.1-chat-filter`). See [Content Filters](#content-filters-rai-policies) below.

---

## DEV Environment

Quota allocation strategy: **1% per tenant** for all models.

| Model | Quota Limit | wlrs (1%) | sdpr (1%) | nr-dap (1%) | gcpe (1%) | Total (4%) | Remaining |
|-------|------------:|----------:|----------:|------------:|----------:|----------:|----------:|
| gpt-4.1 | 30,000 | 300 | 300 | 300 | 300 | 1,200 (4%) | 28,800 |
| gpt-4.1-mini | 150,000 | 1,500 | 1,500 | 1,500 | 1,500 | 6,000 (4%) | 144,000 |
| gpt-4.1-nano | 150,000 | 1,500 | 1,500 | 1,500 | 1,500 | 6,000 (4%) | 144,000 |
| gpt-4o | 30,000 | 300 | 300 | 300 | 300 | 1,200 (4%) | 28,800 |
| gpt-4o-mini | 150,000 | 1,500 | 1,500 | 1,500 | 1,500 | 6,000 (4%) | 144,000 |
| gpt-5-mini | 10,000 | 100 | 100 | 100 | 100 | 400 (4%) | 9,600 |
| gpt-5-nano | 150,000 | 1,500 | 1,500 | 1,500 | 1,500 | 6,000 (4%) | 144,000 |
| gpt-5.1-chat | 5,000 | 50 | 50 | 50 | 50 | 200 (4%) | 4,800 |
| gpt-5.1-codex-mini | 10,000 | 100 | 100 | 100 | 100 | 400 (4%) | 9,600 |
| o1 | 5,000 | 50 | 50 | 50 | 50 | 200 (4%) | 4,800 |
| o3-mini | 5,000 | 50 | 50 | 50 | 50 | 200 (4%) | 4,800 |
| o4-mini | 10,000 | 100 | 100 | 100 | 100 | 400 (4%) | 9,600 |
| text-embedding-ada-002 | 10,000 | 100 | 100 | 100 | 100 | 400 (4%) | 9,600 |
| text-embedding-3-large | 10,000 | 100 | 100 | 100 | 100 | 400 (4%) | 9,600 |
| text-embedding-3-small | 10,000 | 100 | 100 | 100 | 100 | 400 (4%) | 9,600 |

---

## PROD Environment

Quota allocation strategy: **1% per tenant** for all models. Only wlrs-water-form-assistant is deployed.

| Model | Quota Limit | wlrs (1%) | Total (1%) | Remaining |
|-------|------------:|----------:|----------:|----------:|
| gpt-4.1 | 30,000 | 300 | 300 (1%) | 29,700 |
| gpt-4.1-mini | 150,000 | 1,500 | 1,500 (1%) | 148,500 |
| gpt-4.1-nano | 150,000 | 1,500 | 1,500 (1%) | 148,500 |
| gpt-4o | 30,000 | 300 | 300 (1%) | 29,700 |
| gpt-4o-mini | 150,000 | 1,500 | 1,500 (1%) | 148,500 |
| gpt-5-mini | 10,000 | 100 | 100 (1%) | 9,900 |
| gpt-5-nano | 150,000 | 1,500 | 1,500 (1%) | 148,500 |
| gpt-5.1-chat | 5,000 | 50 | 50 (1%) | 4,950 |
| gpt-5.1-codex-mini | 10,000 | 100 | 100 (1%) | 9,900 |
| o1 | 5,000 | 50 | 50 (1%) | 4,950 |
| o3-mini | 5,000 | 50 | 50 (1%) | 4,950 |
| o4-mini | 10,000 | 100 | 100 (1%) | 9,900 |
| text-embedding-ada-002 | 10,000 | 100 | 100 (1%) | 9,900 |
| text-embedding-3-large | 10,000 | 100 | 100 (1%) | 9,900 |
| text-embedding-3-small | 10,000 | 100 | 100 (1%) | 9,900 |

---

## common-gazette-intelligence-service (dev / test / prod)

This tenant does not yet have a column in the environment tables above — neither do
`bc-archeology-portal`, `common-component-workflow`, or `rsbc-dmer-ai-optimization`.
Its model set differs by environment. Test and prod dropped `gpt-4.1`, `gpt-4.1-mini`,
`gpt-5`, and `gpt-5.1` and added `gpt-5.6-luna`; dev still has the original set.
GlobalStandard allocations (— = not deployed):

| Model | Version | Quota Limit | dev | test / prod |
|-------|---------|------------:|----:|------------:|
| gpt-4.1 | 2025-04-14 | 30,000 | 300 | — |
| gpt-4.1-mini | 2025-04-14 | 150,000 | 1,500 | — |
| gpt-5 | 2025-08-07 | 30,000 | 300 | — |
| gpt-5.1 | 2025-11-13 | 30,000 | 300 | — |
| gpt-5.4 | 2026-03-05 | 10,000 | 300 * | 300 * |
| gpt-5.6-luna | 2026-07-09 | 10,000 | — | 100 |
| text-embedding-3-large | 1 | 10,000 | 100 | 100 |
| text-embedding-3-small | 1 | 10,000 | 100 | 100 |

> \* `gpt-5.4`'s Canada East quota was verified on 2026-09-17 with
> `az cognitiveservices usage list --location canadaeast`: the real limit is
> **10,000 TPM**, not the 30,000 previously assumed from the flagship-chat pattern
> (`gpt-4.1`, `gpt-5`, `gpt-5.1`). This tenant's `capacity = 300` is therefore **3%**
> of the regional quota, not 1%. Reduce it to `100` to restore the 1%-per-tenant rule
> before the first prod apply, or record the 3% allocation as intentional.
>
> `gpt-5` is GlobalStandard-available in **Canada East only** — it is not offered in
> Canada Central. Since `ai_location = "Canada East"`, the dev deployment is valid.
> `gpt-5.4` is available in both Canada regions.

---

## jag-csb-ai-services (dev / test / prod)

Onboarded from the `common-gazette-intelligence-service` service/model baseline, with
Azure AI Search disabled and all three `gpt-5.6` variants added. Like the tenants
listed above, it does not yet have a column in the environment tables. Its
GlobalStandard allocations are identical across all three environments:

| Model | Version | Quota Limit | jag-csb (1%) |
|-------|---------|------------:|-------------:|
| gpt-4.1 | 2025-04-14 | 30,000 | 300 |
| gpt-4.1-mini | 2025-04-14 | 150,000 | 1,500 |
| gpt-5 | 2025-08-07 | 30,000 | 300 |
| gpt-5.1 | 2025-11-13 | 30,000 | 300 |
| gpt-5.4 | 2026-03-05 | 10,000 | 100 |
| gpt-5.6-luna | 2026-07-09 | 10,000 | 100 |
| gpt-5.6-sol | 2026-07-09 | 10,000 | 100 |
| gpt-5.6-terra | 2026-07-09 | 10,000 | 100 |
| text-embedding-3-large | 1 | 10,000 | 100 |
| text-embedding-3-small | 1 | 10,000 | 100 |

> `gpt-5.6` is not a deployable model name in either Canada region. The catalog offers
> three variants at version `2026-07-09` — `gpt-5.6-luna`, `gpt-5.6-sol`, and
> `gpt-5.6-terra` — each with its own 10,000 TPM GlobalStandard quota. This tenant
> deploys **all three** as GlobalStandard, at 1% (100 TPM) each. The quotas are
> per-variant, so the three deployments do not compete for the same pool.
>
> All three variants are GlobalStandard-available in **both** Canada East and Canada
> Central. The only regional difference is that `gpt-5.6-sol` has no
> `GlobalProvisionedManaged` SKU in Canada Central; it does in Canada East. Since every
> deployment here is GlobalStandard, that difference does not apply.
>
> Model deployments land in the shared AI Foundry Hub's region, which is
> `ai_location = "Canada East"` in all three environments. There is no per-tenant or
> per-deployment region override, so this deployment is created in Canada East.

---

## landuse-report-ai-extraction (test / prod)

Onboarded in test and prod only (not dev), with Content Understanding enabled. The hub
deploys only the three `gpt-5.6` variants. Content Understanding brings its own `gpt-5.4`,
`gpt-5.4-mini` and `text-embedding-3-large` on the tenant's Canada Central account, listed in
[Content Understanding](#content-understanding-per-tenant-accounts-canada-central) below.
Like the tenants above, it does not yet have a column in the environment tables. Its
GlobalStandard allocations on the hub are the same in test and prod:

| Model | Version | Quota Limit | landuse (1%) |
|-------|---------|------------:|-------------:|
| gpt-5.6-luna | 2026-07-09 | 10,000 | 100 |
| gpt-5.6-sol | 2026-07-09 | 10,000 | 100 |
| gpt-5.6-terra | 2026-07-09 | 10,000 | 100 |

> As with `jag-csb-ai-services`, the request was for "gpt-5.6", which is not a deployable
> model name. All three variants are deployed, each with its own quota pool.

---

## foi-deduplication-service (test / prod)

Onboarded in test and prod only (not dev). It is the first tenant on the `gpt-6` family. The hub
deploys the three `gpt-5.6` variants and four `gpt-6` variants. Like the tenants above, it does not
yet have a column in the environment tables. Its GlobalStandard allocations are the same in test and prod:

| Model | Version | Quota Limit | foi-dedup (1%) | Retires |
|-------|---------|------------:|---------------:|---------|
| gpt-5.6-luna | 2026-07-09 | 10,000 | 100 | 2028-01-11 |
| gpt-5.6-sol | 2026-07-09 | 10,000 | 100 | 2028-01-11 |
| gpt-5.6-terra | 2026-07-09 | 10,000 | 100 | 2028-01-11 |
| gpt-6-astra | 2026-09-03 | 10,000 | 100 | 2028-01-11 |
| gpt-6-luna | 2026-09-22 | 10,000 | 100 | 2028-03-11 |
| gpt-6-sol | 2026-09-22 | 10,000 | 100 | 2028-03-11 |
| gpt-6.1-terra | 2026-10-26 | 10,000 | 100 | 2027-10-26 |

> - **No `gpt-6-terra`:** the request was for `gpt-6` astra, luna, sol and terra. The Canada East catalog
>   (checked 2026-12-02) has no `gpt-6-terra`; the only terra in the 6.x line is `gpt-6.1-terra`, which is
>   deployed in its place. It is GlobalStandard only and retires 2027-10-26, earlier than the other `gpt-6` variants.
> - **Quota on 2026-12-02**, before this tenant: all four `gpt-6` pools were 0 / 10,000 used in both test and prod.
>   `gpt-5.6` usage was luna 500, sol 400, terra 400 in test and luna 400, sol 300, terra 300 in prod (of 10,000 each).
>   This tenant adds 100 to each of the seven pools.
> - Retirement dates are from `az cognitiveservices model list -l canadaeast` on 2026-12-02.

---

## Content Understanding (per-tenant accounts, Canada Central)

Tenants that set `content_understanding = { enabled = true }` get their own Foundry account (`kind: AIServices`),
named `<tenant>-cu-<suffix>`, in the tenant resource group in **Canada Central**. Content Understanding is not offered in
Canada East, where the shared hub runs
([region list](https://learn.microsoft.com/azure/ai-services/content-understanding/language-region-support), checked
2026-11-16). These deployments sit on that account, not on the hub, and draw on the **canadacentral** quota.

The models come from `shared_config.content_understanding.model_deployments` in `params/<env>/shared.tfvars`, so every
enabled tenant gets the same set. The values are identical in dev, test, and prod. Deployment name = model name, and
`version_upgrade_option = OnceCurrentVersionExpired`.

| Role | Deployment / Model | Version | Scale Type | Capacity | Inference retirement |
|------|--------------------|---------|------------|---------:|----------------------|
| `completion` | gpt-5.4 | 2026-03-05 | GlobalStandard | 100 | 2027-09-02 |
| `completion_mini` | gpt-5.4-mini | 2026-03-17 | GlobalStandard | 100 | 2027-09-21 |
| `embedding` | text-embedding-3-large | 1 | GlobalStandard | 100 | 2028-02-09 |

Enabled tenants:

| Environment | Tenants |
|-------------|---------|
| dev | ai-hub-admin, sdpr-invoice-automation |
| test | sdpr-invoice-automation, landuse-report-ai-extraction |
| prod | landuse-report-ai-extraction |

> - **Quota:** capacity 100 is 1% of the 10,000 canadacentral GlobalStandard quota seen for each model in the tools
>   subscription on 2026-11-16. Quota is per subscription per region, so confirm it in each environment's subscription
>   before enabling more tenants (`az cognitiveservices usage list --location "canadacentral"`). On 2026-11-17 the dev
>   subscription showed `gpt-5.4` 400 / 10,000, `gpt-5.4-mini` 0 / 10,000 and `text-embedding-3-large`
>   1,000 / 30,000 used, which leaves room for both dev tenants. The test subscription showed `gpt-5.4` 600 / 10,000,
>   `gpt-5.4-mini` 0 / 10,000 and `text-embedding-3-large` 900 / 30,000; adding `landuse-report-ai-extraction` takes
>   100 more of each. **Prod's canadacentral quota has not been checked yet.** `landuse-report-ai-extraction` is the
>   first prod tenant to use Content Understanding, so run the command above against the prod subscription before the
>   first prod apply.
> - **Lifecycle dates** are from `az cognitiveservices model list -l canadacentral` on 2026-11-16. GlobalStandard is
>   the only deployment type available for these models in canadacentral.
> - **Why not `gpt-4.1`:** it is Legacy in canadacentral (retires 2027-04-14).
> - **Supported models:** the deployed models must be on the
>   [Content Understanding supported-model list](https://learn.microsoft.com/azure/ai-services/content-understanding/service-limits).
> - **Defaults:** each tenant needs a one-time `PATCH /contentunderstanding/defaults` that maps model names and the
>   `prebuilt-analyzer-*` aliases to these deployments. See
>   [`modules/content-understanding/README.md`](modules/content-understanding/README.md#model-defaults).

---

## Content Filters (RAI Policies)

By default every model deployment uses the Azure built-in `Microsoft.DefaultV2` content filter. Tenants can override this per deployment by adding an optional `content_filter` block to `model_deployments` in their `tenant.tfvars`.

### How it works

1. When `content_filter` is present on a deployment, Terraform creates a `Microsoft.CognitiveServices/accounts/raiPolicies` resource on the shared AI Foundry Hub named `<tenant>-<deployment>-filter`.
2. The deployment's `raiPolicyName` is automatically set to that custom policy.
3. Deployments **without** `content_filter` continue to use `Microsoft.DefaultV2` — no change to existing deployments.

### Syntax

```hcl
model_deployments = [
  {
    name          = "gpt-5.1-chat"
    model_name    = "gpt-5.1-chat"
    model_version = "2025-11-13"
    scale_type    = "GlobalStandard"
    capacity      = 50
    content_filter = {
      base_policy_name = "Microsoft.DefaultV2"  # optional, default: Microsoft.DefaultV2
      filters = [
        { name = "hate",     severity_threshold = "High", source = "Prompt",     blocking = true, enabled = true },
        { name = "hate",     severity_threshold = "High", source = "Completion", blocking = true, enabled = true },
        { name = "violence", severity_threshold = "High", source = "Prompt",     blocking = true, enabled = true },
        { name = "violence", severity_threshold = "High", source = "Completion", blocking = true, enabled = true },
        { name = "sexual",   severity_threshold = "High", source = "Prompt",     blocking = true, enabled = true },
        { name = "sexual",   severity_threshold = "High", source = "Completion", blocking = true, enabled = true },
        { name = "selfharm", severity_threshold = "High", source = "Prompt",     blocking = true, enabled = true },
        { name = "selfharm", severity_threshold = "High", source = "Completion", blocking = true, enabled = true },
      ]
    }
  },
]
```

### Filter field reference

| Field | Allowed values | Required | Description |
|-------|---------------|----------|-------------|
| `name` | `hate` `violence` `sexual` `selfharm` | Yes | Content category to configure |
| `severity_threshold` | `Low` `Medium` `High` | Yes | Severity level at which the filter activates |
| `source` | `Prompt` `Completion` | Yes | Apply to user input (`Prompt`) or model output (`Completion`) |
| `blocking` | `true` `false` | No | Hard-block the request (default: `true`) |
| `enabled` | `true` `false` | No | Toggle the filter entry on/off (default: `true`) |

> **Tip:** Each category + source combination is a separate filter entry. Define one entry per `name` × `source` pair you want to customise. Omitted pairs inherit the behaviour from `base_policy_name`.

---

## How to Update This Document

When adding a new tenant or modifying model deployments:

1. Update the tenant's `tenant.tfvars` file under `params/<env>/tenants/<tenant>/`
2. Run `deploy-terraform.sh apply <env>` to apply changes
3. **Update the corresponding environment table above** with the new capacity values and percentages
4. Verify totals don't exceed regional quota limits
5. When enabling or disabling `content_understanding` for a tenant, or changing `shared_config.content_understanding`,
   update the [Content Understanding](#content-understanding-per-tenant-accounts-canada-central) section (canadacentral quota)

### Calculating Capacity from Percentage

```
capacity = floor(quota_limit × percentage / 100)
```

Example: 1% of gpt-5-mini (10,000 limit) = `floor(10000 × 0.01)` = **100**

### Checking Current Quota Usage

```bash
az cognitiveservices usage list \
  --location "canadaeast" \
  --subscription "<subscription-id>" \
  -o table
```

For Content Understanding deployments, use `--location "canadacentral"`.

# =============================================================================
# TENANT: Land Use Report AI Extraction - PROD ENVIRONMENT
# =============================================================================
# PROD environment configuration for Land Use Report AI Extraction.
# Content Understanding enabled; hub models are the three gpt-5.6 variants.
# =============================================================================

tenant = {
  tenant_name  = "landuse-report-ai-extraction"
  display_name = "Land Use Report AI Extraction"
  enabled      = true

  # PE subnet assignment - sticky, do not change after first deploy (destroys/recreates all PEs)
  # Valid keys: privateendpoints-subnet, privateendpoints-subnet-1, privateendpoints-subnet-2, ...
  pe_subnet_key = "privateendpoints-subnet"

  tags = {
    ministry    = "CITZ"
    environment = "prod"
  }

  key_vault = {
    enabled                    = false
    sku                        = "standard"
    purge_protection_enabled   = true
    soft_delete_retention_days = 90
  }

  storage_account = {
    enabled                  = true
    account_tier             = "Standard"
    account_replication_type = "LRS"
    account_kind             = "StorageV2"
    access_tier              = "Hot"
    diagnostics = {
      log_groups        = []
      log_categories    = []
      metric_categories = ["Capacity", "Transaction"]
    }
  }

  # Azure AI Search not required by this tenant. Full shape retained (even when
  # disabled) for map(any) element-type uniformity across all tenants.
  ai_search = {
    enabled            = false
    sku                = "basic"
    replica_count      = 1
    partition_count    = 1
    semantic_search    = "free"
    local_auth_enabled = true
  }

  cosmos_db = {
    enabled                      = false
    offer_type                   = "Standard"
    kind                         = "GlobalDocumentDB"
    consistency_level            = "Session"
    max_interval_in_seconds      = 5
    max_staleness_prefix         = 100
    geo_redundant_backup_enabled = false
    automatic_failover_enabled   = false
    total_throughput_limit       = 1000
    # Required for map(any) shape uniformity across all tenants (even when disabled)
    database_name  = "default"
    container_name = "cosmosContainer"
  }

  document_intelligence = {
    enabled = true
    sku     = "S0"
    kind    = "FormRecognizer"
    diagnostics = {
      log_groups        = ["allLogs"]
      log_categories    = []
      metric_categories = ["AllMetrics"]
    }
  }

  # Speech Services - MUST be present even if disabled (map(any) type constraint)
  speech_services = {
    enabled = false
  }

  # Content Understanding - per-tenant Foundry (AIServices) account in Canada Central.
  # Region, models and capacity come from shared_config.content_understanding.
  # IMPORTANT: This block MUST be present in every tenant (even if disabled) to keep
  # the map(any) type consistent across all tenant entries.
  content_understanding = {
    enabled = true
  }

  log_analytics = {
    enabled        = true
    retention_days = 90
    sku            = "PerGB2018"
  }

  openai = {
    enabled = true
    sku     = "S0"
    diagnostics = {
      log_groups        = ["allLogs"]
      log_categories    = []
      metric_categories = ["AllMetrics"]
    }
    # content_filter key MUST be present on every deployment across ALL tenants
    # so Terraform's map(any) can infer a uniform element type. Microsoft.DefaultV2
    # with empty filters uses Azure's built-in policy (no custom RAI resource created).
    #
    # gpt-5.6 is not deployable by that name; the catalog offers three variants,
    # each with its own 10,000 TPM GlobalStandard quota in Canada East.
    model_deployments = [
      {
        name           = "gpt-5.6-luna"
        model_name     = "gpt-5.6-luna"
        model_version  = "2026-07-09"
        scale_type     = "GlobalStandard"
        capacity       = 100 # 1% of 10,000
        content_filter = { base_policy_name = "Microsoft.DefaultV2", filters = [] }
      },
      {
        name           = "gpt-5.6-sol"
        model_name     = "gpt-5.6-sol"
        model_version  = "2026-07-09"
        scale_type     = "GlobalStandard"
        capacity       = 100 # 1% of 10,000
        content_filter = { base_policy_name = "Microsoft.DefaultV2", filters = [] }
      },
      {
        name           = "gpt-5.6-terra"
        model_name     = "gpt-5.6-terra"
        model_version  = "2026-07-09"
        scale_type     = "GlobalStandard"
        capacity       = 100 # 1% of 10,000
        content_filter = { base_policy_name = "Microsoft.DefaultV2", filters = [] }
      },
    ]
  }

  user_management = {
    seed_members = {
      admin = []
      write = ["wei.1.zhang@gov.bc.ca"]
      read  = ["wei.1.zhang@gov.bc.ca"]
    }
  }

  # APIM Authentication - present on all tenants for map(any) shape uniformity
  apim_auth = {
    mode                 = "subscription_key"
    key_rotation_enabled = false
  }

  apim_policies = {
    rate_limiting = {
      enabled           = true
      tokens_per_minute = 1000
    }
    pii_redaction = {
      enabled             = true
      fail_closed         = false
      excluded_categories = []
    }
    usage_logging = {
      enabled = true
    }
    streaming_metrics = {
      enabled = true
    }
    tracking_dimensions = {
      enabled = true
    }
    intelligent_routing = {
      enabled = false
    }
  }

  # Per-tenant APIM Diagnostics - logs go to tenant's own LAW
  apim_diagnostics = {
    sampling_percentage = 100
    verbosity           = "information"
  }
}

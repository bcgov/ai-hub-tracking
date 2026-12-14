# =============================================================================
# TENANT: ELE-CCAIP AI Assessments - TEST ENVIRONMENT
# =============================================================================
# TEST environment configuration for ELE-CCAIP AI Assessments
# (CITZ, Everyday Life Events - Common Capabilities & AI Platforms).
# Hub models are the three gpt-5.6 variants and four gpt-6 variants
# (gpt-6-astra, gpt-6-luna, gpt-6-sol, and gpt-6.1-terra for terra), the same
# set as foi-deduplication-service. The request named gpt-6.1 astra/luna/terra,
# but Canada East offers only gpt-6.1-sol and gpt-6.1-terra (checked 2026-12-14).
# Content Understanding not enabled.
# =============================================================================

tenant = {
  tenant_name  = "ele-ccaip-assessments"
  display_name = "ELE-CCAIP AI Assessments"
  enabled      = true

  # PE subnet assignment - sticky, do not change after first deploy (destroys/recreates all PEs)
  # Valid keys: privateendpoints-subnet, privateendpoints-subnet-1, privateendpoints-subnet-2, ...
  pe_subnet_key = "privateendpoints-subnet"

  tags = {
    ministry    = "CITZ"
    environment = "test"
  }

  key_vault = {
    enabled                    = false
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

  # Content Understanding - not required by this tenant.
  # IMPORTANT: This block MUST be present in every tenant (even if disabled) to keep
  # the map(any) type consistent across all tenant entries.
  content_understanding = {
    enabled = false
  }

  log_analytics = {
    enabled        = true
    retention_days = 30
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
    # Neither gpt-5.6 nor gpt-6 is deployable by that name; the catalog offers
    # variants, each with its own 10,000 TPM GlobalStandard quota in Canada East.
    # There is no gpt-6-terra in Canada East (checked 2026-12-02); gpt-6.1-terra
    # is the closest terra variant and was approved as its stand-in.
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
      {
        name           = "gpt-6-astra"
        model_name     = "gpt-6-astra"
        model_version  = "2026-09-03"
        scale_type     = "GlobalStandard"
        capacity       = 100 # 1% of 10,000
        content_filter = { base_policy_name = "Microsoft.DefaultV2", filters = [] }
      },
      {
        name           = "gpt-6-luna"
        model_name     = "gpt-6-luna"
        model_version  = "2026-09-22"
        scale_type     = "GlobalStandard"
        capacity       = 100 # 1% of 10,000
        content_filter = { base_policy_name = "Microsoft.DefaultV2", filters = [] }
      },
      {
        name           = "gpt-6-sol"
        model_name     = "gpt-6-sol"
        model_version  = "2026-09-22"
        scale_type     = "GlobalStandard"
        capacity       = 100 # 1% of 10,000
        content_filter = { base_policy_name = "Microsoft.DefaultV2", filters = [] }
      },
      {
        name           = "gpt-6.1-terra"
        model_name     = "gpt-6.1-terra"
        model_version  = "2026-10-26"
        scale_type     = "GlobalStandard"
        capacity       = 100 # 1% of 10,000; GlobalStandard only, retires 2027-10-26
        content_filter = { base_policy_name = "Microsoft.DefaultV2", filters = [] }
      },
    ]
  }

  user_management = {
    seed_members = {
      admin = [
        "tariq.chatur@gov.bc.ca",
        "aimee.gao@gov.bc.ca",
        "vivek.muchalla@gov.bc.ca",
        "kal.marsh@gov.bc.ca",
        "john.marchesan@gov.bc.ca",
      ]
      write = [
        "tariq.chatur@gov.bc.ca",
        "aimee.gao@gov.bc.ca",
        "vivek.muchalla@gov.bc.ca",
        "kal.marsh@gov.bc.ca",
        "john.marchesan@gov.bc.ca",
      ]
      read = []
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

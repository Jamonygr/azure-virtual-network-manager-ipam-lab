# Full hub-spoke lab. Set TF_VAR_admin_ssh_public_key before planning.
environment        = "hub-spoke"
location           = "westeurope"
topology_mode      = "HubAndSpoke"
firewall_sku_tier  = "Basic"
deploy_test_vms    = true
enable_diagnostics = true

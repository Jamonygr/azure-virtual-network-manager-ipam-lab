mock_provider "azapi" {}

run "ipam_pool_hierarchy" {
  command = plan

  module {
    source = "./modules/ipam-pools"
  }

  variables {
    network_manager_id   = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/networkManagers/vnm-test"
    location             = "westeurope"
    root_pool_name       = "ipam-root-test"
    root_pool_prefix     = "10.0.0.0/8"
    hub_pool_name        = "ipam-hub-test"
    hub_pool_prefix      = "10.0.0.0/12"
    workload_pool_name   = "ipam-workload-test"
    workload_pool_prefix = "10.16.0.0/12"
  }

  assert {
    condition     = azapi_resource.root.body.properties.addressPrefixes == ["10.0.0.0/8"]
    error_message = "The root pool must own the complete lab address space."
  }

  assert {
    condition     = azapi_resource.hub.body.properties.parentPoolName == "ipam-root-test"
    error_message = "The hub pool must be a child of the root pool."
  }

  assert {
    condition     = azapi_resource.workload.body.properties.parentPoolName == "ipam-root-test"
    error_message = "The workload pool must be a child of the root pool."
  }
}

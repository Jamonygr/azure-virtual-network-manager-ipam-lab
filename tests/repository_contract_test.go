package tests

import (
	"encoding/xml"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"testing"
)

func repositoryRoot(t *testing.T) string {
	t.Helper()
	_, filename, _, ok := runtime.Caller(0)
	if !ok {
		t.Fatal("cannot locate repository test file")
	}
	return filepath.Clean(filepath.Join(filepath.Dir(filename), ".."))
}

func readRepositoryFile(t *testing.T, name string) string {
	t.Helper()
	contents, err := os.ReadFile(filepath.Join(repositoryRoot(t), filepath.FromSlash(name)))
	if err != nil {
		t.Fatalf("read %s: %v", name, err)
	}
	return string(contents)
}

func TestRequiredRepositoryFiles(t *testing.T) {
	required := []string{
		"README.md",
		"LICENSE",
		"SECURITY.md",
		"SECURITY_EXCEPTIONS.md",
		"CONTRIBUTING.md",
		"docs/images/architecture-overview.svg",
		"docs/images/traffic-flow.svg",
		".github/workflows/static-checks.yml",
		".github/workflows/azure-deploy.yml",
	}

	for _, name := range required {
		if _, err := os.Stat(filepath.Join(repositoryRoot(t), filepath.FromSlash(name))); err != nil {
			t.Errorf("required repository file %s: %v", name, err)
		}
	}
}

func TestInfrastructureContracts(t *testing.T) {
	root := readRepositoryFile(t, "main.tf")
	avnm := readRepositoryFile(t, "modules/avnm/main.tf")
	ipam := readRepositoryFile(t, "modules/ipam-pools/main.tf")
	vnet := readRepositoryFile(t, "modules/ipam-vnet/main.tf")

	contracts := map[string]bool{
		"all AVNM scopes":               strings.Contains(root, `["Connectivity", "SecurityAdmin", "Routing"]`),
		"2025-05-01 IPAM API":           strings.Contains(ipam, "ipamPools@2025-05-01"),
		"native IPAM allocation":        strings.Contains(vnet, "ip_address_pool"),
		"dynamic membership policy":     strings.Contains(avnm, `effect = "addToNetworkGroup"`),
		"managed-only routing":          strings.Contains(avnm, `route_table_usage_mode = "ManagedOnly"`),
		"topology-triggered deployment": strings.Contains(avnm, "topology       = var.topology_mode"),
		"no manual peering":             !strings.Contains(root+avnm, `resource "azurerm_virtual_network_peering"`),
	}

	for contract, satisfied := range contracts {
		if !satisfied {
			t.Errorf("infrastructure contract failed: %s", contract)
		}
	}
}

func TestEnvironmentProfiles(t *testing.T) {
	expectations := map[string][]string{
		"environments/cheap-lab.tfvars": {`topology_mode      = "HubAndSpoke"`, "deploy_test_vms    = false", "enable_diagnostics = false"},
		"environments/hub-spoke.tfvars": {`topology_mode      = "HubAndSpoke"`, "deploy_test_vms    = true", "enable_diagnostics = true"},
		"environments/mesh.tfvars":      {`topology_mode      = "Mesh"`, "deploy_test_vms    = true", "enable_diagnostics = true"},
		"environments/standard.tfvars":  {`firewall_sku_tier  = "Standard"`, "deploy_test_vms    = true", "enable_diagnostics = true"},
	}

	for file, values := range expectations {
		contents := readRepositoryFile(t, file)
		for _, value := range values {
			if !strings.Contains(contents, value) {
				t.Errorf("%s does not contain %q", file, value)
			}
		}
	}
}

func TestArchitectureSVGsAreValidXML(t *testing.T) {
	for _, name := range []string{"docs/images/architecture-overview.svg", "docs/images/traffic-flow.svg"} {
		contents := readRepositoryFile(t, name)
		var document any
		if err := xml.Unmarshal([]byte(contents), &document); err != nil {
			t.Errorf("%s is not valid XML: %v", name, err)
		}
		if !strings.Contains(contents, "<svg") || !strings.Contains(contents, "viewBox=") {
			t.Errorf("%s is not a responsive SVG", name)
		}
	}
}

func TestAzureWorkflowIsManualAndOIDCOnly(t *testing.T) {
	deploy := readRepositoryFile(t, ".github/workflows/azure-deploy.yml")
	static := readRepositoryFile(t, ".github/workflows/static-checks.yml")

	if !strings.Contains(deploy, "workflow_dispatch:") || strings.Contains(deploy, "pull_request:") {
		t.Error("Azure deployment workflow must be manual and must not run on pull requests")
	}
	if !strings.Contains(deploy, "id-token: write") || !strings.Contains(deploy, "ARM_USE_OIDC: true") {
		t.Error("Azure deployment workflow must use OIDC")
	}
	if !strings.Contains(deploy, "DESTROY {0}") {
		t.Error("destroy workflow lacks exact environment confirmation")
	}
	if !strings.Contains(static, "pull_request:") || strings.Contains(static, "id-token: write") {
		t.Error("static pull-request workflow must be credential-free")
	}
}

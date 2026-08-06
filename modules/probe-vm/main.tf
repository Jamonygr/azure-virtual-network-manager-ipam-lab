# =============================================================================
# PRIVATE PROBE VM - NO PUBLIC IP, CONTROL THROUGH AZURE RUN COMMAND
# =============================================================================

resource "azurerm_network_security_group" "this" {
  name                = "nsg-${var.name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags

  security_rule {
    name                       = "AllowProbeHttpFromWorkloads"
    priority                   = 200
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "8080"
    source_address_prefix      = var.workload_address_space
    destination_address_prefix = "*"
  }
}

resource "azurerm_network_interface" "this" {
  name                = "nic-${var.name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags

  ip_configuration {
    name                          = "primary"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_network_interface_security_group_association" "this" {
  network_interface_id      = azurerm_network_interface.this.id
  network_security_group_id = azurerm_network_security_group.this.id
}

resource "azurerm_linux_virtual_machine" "this" {
  name                            = var.name
  resource_group_name             = var.resource_group_name
  location                        = var.location
  size                            = var.vm_size
  admin_username                  = "azureuser"
  disable_password_authentication = true
  network_interface_ids           = [azurerm_network_interface.this.id]
  tags                            = var.tags

  admin_ssh_key {
    username   = "azureuser"
    public_key = var.admin_ssh_public_key
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  custom_data = base64encode(<<-CLOUD_INIT
    #cloud-config
    write_files:
      - path: /etc/systemd/system/avnm-probe.service
        permissions: '0644'
        content: |
          [Unit]
          Description=AVNM lab HTTP probe
          After=network-online.target
          [Service]
          ExecStart=/usr/bin/python3 -m http.server 8080 --directory /var/www/html
          Restart=always
          [Install]
          WantedBy=multi-user.target
      - path: /var/www/html/index.html
        permissions: '0644'
        content: "AVNM probe ${var.name}\n"
    runcmd:
      - [systemctl, daemon-reload]
      - [systemctl, enable, --now, avnm-probe.service]
  CLOUD_INIT
  )

  boot_diagnostics {}
}

# Required by Network Watcher connectivity checks used in live validation.
resource "azurerm_virtual_machine_extension" "network_watcher" {
  name                       = "NetworkWatcherAgent"
  virtual_machine_id         = azurerm_linux_virtual_machine.this.id
  publisher                  = "Microsoft.Azure.NetworkWatcher"
  type                       = "NetworkWatcherAgentLinux"
  type_handler_version       = "1.4"
  auto_upgrade_minor_version = true
  automatic_upgrade_enabled  = true
  tags                       = var.tags
}

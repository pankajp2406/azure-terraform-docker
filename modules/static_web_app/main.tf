# ─────────────────────────────────────────────────────────────
# Static Web App module — Azure Static Web Apps
# Hosts the frontend; VITE_API_URL points to the backend VM
# ─────────────────────────────────────────────────────────────

resource "azurerm_static_web_app" "frontend" {
  name                = "${var.prefix}-swa"
  resource_group_name = var.resource_group_name
  location            = var.location
  sku_tier            = var.sku_tier
  sku_size            = var.sku_tier

  tags = var.tags
}

# Expose backend URL as an app setting so the frontend build can read it
resource "azurerm_static_web_app_custom_domain" "backend_env" {
  # NOTE: Custom domains require a DNS validation step.
  # This resource is commented out by default — uncomment once you have a domain.
  # static_web_app_id = azurerm_static_web_app.frontend.id
  # domain_name       = "www.example.com"
  # validation_type   = "cname-delegation"
}

# The VITE_API_URL is embedded at build time via Static Web App app settings
# (configure in the SWA GitHub Actions workflow or Azure Portal)
# Stored here as a local for reference in outputs.
locals {
  app_settings = {
    VITE_API_URL = var.backend_api_url
  }
}

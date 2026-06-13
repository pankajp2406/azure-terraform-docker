# Azure Infrastructure — Terraform + Docker Compose

End-to-end Azure deployment that provisions a Linux VM running a multi-container Docker Compose stack, backed by CosmosDB (MongoDB API) and Azure Blob Storage, fronted by an Azure Static Web App, and fully observed via Fluent Bit + Prometheus.

---

## Architecture

```
Internet
   │
   ▼
┌──────────────────────────────────────────────────────────────┐
│  Azure Static Web App  (frontend)                            │
│  https://customername-locationshort-swa.azurestaticapps.net  │
└─────────────────────────┬────────────────────────────────────┘
                          │ HTTPS API calls
                          ▼
┌──────────────────────────────────────────────────────────────┐
│  Azure VM  (customername-locationshort-vm)                   │
│  Ubuntu 22.04 LTS · SSH key only · AAD backup login         │
│                                                              │
│  ┌─────────────┐  ┌─────────┐  ┌─────────┐                  │
│  │   nginx     │  │  app1   │  │  app2   │  ┌─────────┐    │
│  │  (proxy +   │──│ :80     │  │ :80     │  │  app3   │    │
│  │   SSL)      │  └─────────┘  └─────────┘  │ :80     │    │
│  └─────────────┘                             └─────────┘    │
│                                                              │
│  ┌─────────────┐  ┌──────────────┐  ┌────────────────────┐  │
│  │  logrotate  │  │  fluent-bit  │  │    prometheus      │  │
│  │  (daily)    │  │  (log tail   │  │  (scrapes :2020    │  │
│  └─────────────┘  │   → :2020    │  │   and :2021)       │  │
│                   │   → :2021)   │  └────────────────────┘  │
│                   └──────────────┘                           │
└────────────────┬─────────────────────────────────────────────┘
                 │
        ┌────────┴──────────┐
        ▼                   ▼
┌───────────────┐   ┌───────────────────────┐
│  CosmosDB     │   │  Azure Blob Storage   │
│  (MongoDB     │   │  · images container   │
│   API 6.0)    │   │  · scripts container  │
└───────────────┘   └───────────────────────┘

Terraform state ──► Azure Blob Storage  (rg-tfstate)
```

---

## Repository Structure

```
.
├── README.md
├── .gitignore
│
├── # ── Terraform (root) ──────────────────────────────────────
├── providers.tf            Azure provider + required versions
├── backend.tf              Remote state → Azure Blob Storage
├── variables.tf            All input variables
├── main.tf                 Root module wiring all sub-modules
├── outputs.tf              Key outputs (IP, URLs, connection strings)
├── terraform.tfvars.example  Fill-in template → copy to terraform.tfvars
├── bootstrap.sh            One-time script: creates state storage account
│
├── ssh-keys/               Place your SSH key pair here (gitignored)
│   └── .gitkeep
│
├── modules/
│   ├── network/            VNet · Subnet · NSG · Public IP
│   ├── vm/                 Linux VM · cloud-init · AAD SSH extension
│   │   └── cloud-init.yaml.tpl   Installs Docker, writes .env, systemd unit
│   ├── storage/            Storage account · images container · blob uploads
│   ├── mongodb/            CosmosDB for MongoDB API · database · collections
│   └── static_web_app/     Azure Static Web App (frontend host)
│
└── docker-setup/           Deployed to /opt/docker-setup on the VM
    ├── docker-compose.yml
    ├── apps/
    │   ├── app1/nginx.conf
    │   ├── app2/nginx.conf
    │   └── app3/nginx.conf
    ├── fluent-bit/
    │   ├── fluent-bit.conf
    │   └── parsers.conf
    ├── logrotate/
    │   ├── Dockerfile
    │   ├── logrotate.d/apps
    │   └── scripts/entrypoint.sh
    ├── nginx/
    │   ├── nginx.conf
    │   ├── conf.d/default.conf
    │   └── ssl/generate-certs.sh
    └── prometheus/
        └── prometheus.yml
```

---

## Prerequisites

| Tool | Version | Install |
|------|---------|---------|
| Terraform | >= 1.6 | https://developer.hashicorp.com/terraform/install |
| Azure CLI | >= 2.50 | https://learn.microsoft.com/en-us/cli/azure/install-azure-cli |
| Docker Desktop | >= 24 | https://www.docker.com/products/docker-desktop |
| OpenSSL | any | bundled with Git Bash / WSL on Windows |
| `ssh-keygen` | any | bundled with Git / OpenSSH |

---

## Naming Convention

Every Azure resource follows:

```
customername-locationshort-resourcetype
```

| Variable | Example value | Location segment | Result |
|----------|--------------|-----------------|--------|
| `customer_name = "acme"` | `East US` | `eastus` | `acme-eastus-rg` |

| Resource | Example name |
|----------|-------------|
| Resource Group | `acme-eastus-rg` |
| Virtual Network | `acme-eastus-vnet` |
| Network Security Group | `acme-eastus-nsg` |
| Public IP | `acme-eastus-pip` |
| NIC | `acme-eastus-nic` |
| Virtual Machine | `acme-eastus-vm` |
| CosmosDB account | `acme-eastus-cosmos-abc123` |
| Static Web App | `acme-eastus-swa` |
| Storage account | `stacmeeastusabc123` *(no hyphens — Azure limit)* |

---

## Quick Start

### 1 — Log in to Azure

```bash
az login
az account set --subscription "<your-subscription-id>"
```

### 2 — Generate SSH key pair

```bash
ssh-keygen -t rsa -b 4096 -f ssh-keys/id_rsa -N ""
```

> The private key `ssh-keys/id_rsa` is gitignored and never committed.

### 3 — Bootstrap Terraform state storage (run once)

```bash
bash bootstrap.sh
```

Copy the printed `storage_account_name` into [backend.tf](backend.tf):

```hcl
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-tfstate"
    storage_account_name = "stterraformstateXXXXXXXX"   # ← paste here
    container_name       = "tfstate"
    key                  = "production.tfstate"
  }
}
```

### 4 — Configure variables

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`:

```hcl
customer_name          = "acme"           # your customer / project name
location               = "East US"
environment            = "production"
backup_login_object_id = "00000000-..."   # Azure AD Object ID for AAD SSH backup login
```

> To find your Object ID:
> ```bash
> az ad signed-in-user show --query id -o tsv
> ```

### 5 — Deploy

```bash
terraform init
terraform plan
terraform apply
```

Terraform will:
1. Create all Azure resources
2. Boot the VM with cloud-init (installs Docker)
3. Copy `docker-setup/` to the VM via SSH
4. Generate a self-signed SSL cert on the VM
5. Start all Docker Compose containers
6. Enable the `docker-compose-app` systemd service (auto-starts on reboot)

---

## Docker Compose Stack

All containers run on the VM at `/opt/docker-setup`.

| Container | Image | Purpose |
|-----------|-------|---------|
| `nginx-proxy` | `nginx:alpine` | Reverse proxy · SSL termination · port forwarding (80 → HTTPS, 443 → apps) |
| `app1` | `nginx:alpine` | Backend service 1 |
| `app2` | `nginx:alpine` | Backend service 2 |
| `app3` | `nginx:alpine` | Backend service 3 |
| `fluent-bit` | `fluent/fluent-bit` | Tails nginx logs · exposes Prometheus metrics on `:2020` and `:2021` |
| `logrotate` | custom Alpine | Rotates app logs daily · keeps 14 days · compresses old files |
| `prometheus` | `prom/prometheus` | Scrapes Fluent Bit metrics endpoints |

### Nginx port forwarding (SSL)

| Domain | Backend |
|--------|---------|
| `https://app1.example.com` | `app1:80` |
| `https://app2.example.com` | `app2:80` |
| `https://app3.example.com` | `app3:80` |
| `https://metrics.example.com` | `prometheus:9090` |

Update `docker-setup/nginx/conf.d/default.conf` with your real domain names, then replace `docker-setup/nginx/ssl/cert.pem` and `key.pem` with a real certificate (e.g. Let's Encrypt).

### Fluent Bit → Prometheus

| Endpoint | Metrics |
|----------|---------|
| `http://fluent-bit:2020/api/v1/metrics/prometheus` | Fluent Bit internal metrics (buffer, throughput) |
| `http://fluent-bit:2021/metrics` | Log-derived metrics (`nginx_requests_total` per service & status) |

---

## VM Login

### Primary — SSH key

```bash
ssh -i ssh-keys/id_rsa azureuser@<vm-public-ip>
```

The VM is configured with `disable_password_authentication = true`. Only the key pair in `ssh-keys/` is accepted.

### Backup — Azure AD Object ID (AAD SSH)

```bash
az ssh vm \
  --resource-group acme-eastus-rg \
  --name acme-eastus-vm \
  --local-user ""
```

The Object ID set in `backup_login_object_id` is granted the `Virtual Machine Administrator Login` role via the `AADSSHLoginForLinux` extension.

---

## Managing the stack on the VM

```bash
# SSH in
ssh -i ssh-keys/id_rsa azureuser@<vm-public-ip>

# View running containers
cd /opt/docker-setup
sudo docker compose ps

# View logs
sudo docker compose logs -f fluent-bit
sudo docker compose logs -f nginx-proxy

# Restart a service
sudo docker compose restart app1

# Pull updated images and redeploy
sudo docker compose pull && sudo docker compose up -d
```

---

## Terraform Outputs

After `terraform apply`:

```bash
terraform output vm_public_ip          # VM public IP
terraform output vm_ssh_command        # Ready-to-use SSH command
terraform output static_web_app_url   # Frontend URL
terraform output mongodb_database_name

# Sensitive outputs
terraform output -raw mongodb_connection_string
terraform output -raw static_web_app_api_key
```

---

## Security Notes

- **SSH password login is disabled** on the VM (`disable_password_authentication = true`).
- **Terraform state** is stored in Azure Blob Storage with versioning and 30-day soft-delete enabled.
- **`terraform.tfvars`** is gitignored — it contains secrets and must never be committed.
- **SSH private keys** (`ssh-keys/id_rsa`) are gitignored.
- **SSL certificates** in `docker-setup/nginx/ssl/` are gitignored.
- The NSG denies all inbound traffic except ports 22, 80, and 443. Prometheus (9090) is restricted to `VirtualNetwork` only.
- CosmosDB enforces TLS 1.2 minimum.
- Storage account blocks public blob access and enforces HTTPS.

---

## Cleanup

```bash
terraform destroy
```

The Terraform state storage account (`rg-tfstate`) is managed separately by `bootstrap.sh` and is **not** destroyed by `terraform destroy`. Delete it manually if no longer needed:

```bash
az group delete --name rg-tfstate --yes
```

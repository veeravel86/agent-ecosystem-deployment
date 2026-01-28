# Agent Ecosystem Deployment

Kubernetes deployment infrastructure for the [Agent Ecosystem A2A Platform](https://github.com/veeravel86/agent-ecosystem-a2a).

This repository contains everything needed to deploy the agent ecosystem on a fresh VM with k3s (lightweight Kubernetes).

## Overview

- **Deployment Target**: k3s (lightweight Kubernetes)
- **Deployment Method**: Single `kubernetes.yaml` file (generated from source repo using Kustomize)
- **Automation**: Single-command deployment from fresh VM
- **Agents Deployed**:
  - Gmail Credit Reader (port 8005)
  - PDF Parser (port 8006)
  - Orchestrator with GUI (ports 8001, 3000)

## Deployment Approach

This repo provides VM setup and k3s installation scripts. The actual Kubernetes manifests are **generated from the [source repository](https://github.com/veeravel86/agent-ecosystem-a2a)** using Kustomize.

**Workflow:**
1. Source repo (`agent-ecosystem-a2a`) → Generates `kubernetes.yaml` using Kustomize
2. This repo (`agent-ecosystem-deployment`) → Installs k3s and applies `kubernetes.yaml`

This separation keeps infrastructure (deployment scripts) separate from application manifests (generated from source).

## Prerequisites

### VM Requirements
- **OS**: Ubuntu 22.04 LTS (or similar Debian-based)
- **CPU**: 2+ cores
- **RAM**: 4GB+ (8GB recommended)
- **Disk**: 20GB+ free space
- **Network**: Internet connectivity for pulling images

### Before Deployment
1. **Docker Hub Account**: Container images must be available
   - `veeravel86/gmail-credit-reader:v1.0.0`
   - `veeravel86/pdf-parser:v1.0.0`
   - `veeravel86/orchestrator:v1.0.0`

2. **Google OAuth Credentials**: For Gmail agent
   - Create OAuth app in [Google Cloud Console](https://console.cloud.google.com/)
   - Get Client ID and Client Secret

3. **LLM API Keys** (optional): For Orchestrator
   - Anthropic API key (Claude)
   - OpenAI API key (GPT)
   - Or use local Ollama

### Getting the kubernetes.yaml File

You have two options:

**Option 1: Generate from Source** (Recommended for customization)
```bash
# Clone source repository
git clone https://github.com/veeravel86/agent-ecosystem-a2a.git
cd agent-ecosystem-a2a

# Generate kubernetes.yaml for production
./scripts/build-release.sh prod

# Copy to deployment repo
cp release/kubernetes.yaml ../agent-ecosystem-deployment/
```

**Option 2: Use Pre-built Release**
```bash
# Download latest release from source repo
wget https://github.com/veeravel86/agent-ecosystem-a2a/releases/latest/download/kubernetes.yaml
```

## Quick Start

### 1. Clone Repository and Get Manifests
```bash
# Clone deployment repo
git clone https://github.com/veeravel86/agent-ecosystem-deployment.git
cd agent-ecosystem-deployment

# Get kubernetes.yaml (use one of the options from Prerequisites section)
# For example, download latest release:
wget https://github.com/veeravel86/agent-ecosystem-a2a/releases/latest/download/kubernetes.yaml
```

### 2. Setup k3s
```bash
# Setup VM and install k3s
sudo ./scripts/01-setup-vm.sh
sudo ./scripts/02-install-k3s.sh
```

### 3. Create Secrets
```bash
# Gmail OAuth credentials
kubectl create secret generic gmail-oauth-secret \
  --namespace=agent-ecosystem \
  --from-literal=client-id="YOUR_CLIENT_ID" \
  --from-literal=client-secret="YOUR_CLIENT_SECRET" \
  --from-literal=redirect-uri="http://localhost:8005/oauth/callback"

# Orchestrator LLM API keys
kubectl create secret generic orchestrator-llm-secret \
  --namespace=agent-ecosystem \
  --from-literal=anthropic-api-key="sk-ant-YOUR_KEY" \
  --from-literal=openai-api-key="sk-YOUR_KEY" \
  --from-literal=ollama-base-url="http://host.docker.internal:11434"
```

### 4. Deploy Agents
```bash
# Apply the kubernetes.yaml manifest
kubectl apply -f kubernetes.yaml
```

This will deploy:
1. Namespace (agent-ecosystem)
2. ConfigMaps (parsing rules, LLM config)
3. PersistentVolumeClaims (Gmail token storage)
4. Deployments (all 3 agents)
5. Services (internal and external access)

### 5. Verify Deployment
```bash
# Check nodes
kubectl get nodes

# Check pods (should all be Running)
kubectl get pods -n agent-ecosystem

# Check services
kubectl get svc -n agent-ecosystem
```

### 6. Access Orchestrator GUI
```bash
# Port-forward to access locally
kubectl port-forward -n agent-ecosystem svc/orchestrator 3000:3000

# Open browser: http://localhost:3000
```

Or if VM has public IP:
```
http://<VM_IP>:30000
```

## Alternative Deployment Methods

### Using the Legacy All-in-One Script

The repository still includes the legacy deployment scripts that use manifests from the k8s/ directory:

```bash
# This runs all steps including manifest deployment
sudo ./scripts/deploy-all.sh
```

Note: This uses the manifests in the k8s/ directory, which are kept for reference but may become outdated. **We recommend using the kubernetes.yaml from the source repo instead.**

### Manual Step-by-Step

```bash
# Step 1: Setup VM
sudo ./scripts/01-setup-vm.sh

# Step 2: Install k3s
sudo ./scripts/02-install-k3s.sh

# Step 3: Create secrets (see Quick Start section)
kubectl create secret generic gmail-oauth-secret ...

# Step 4: Deploy from kubernetes.yaml
kubectl apply -f kubernetes.yaml
```

## Repository Structure

```
agent-ecosystem-deployment/
├── README.md                      # This file
├── scripts/                       # Deployment scripts
│   ├── 01-setup-vm.sh             # VM setup (kernel, swap, packages)
│   ├── 02-install-k3s.sh          # k3s installation
│   ├── 03-deploy-manifests.sh    # Legacy: Deploy from k8s/ directory
│   └── deploy-all.sh              # Legacy: All-in-one script
├── k8s/                           # Reference manifests (legacy)
│   ├── namespace.yaml             # Kept for reference
│   ├── gmail-agent/               # Legacy manifests
│   ├── pdf-parser-agent/          # Legacy manifests
│   └── orchestrator-agent/        # Legacy manifests
├── kubernetes.yaml                # Main deployment file (from source repo)
└── docs/                          # Documentation
```

**Note**: The `k8s/` directory contains legacy manifests for reference. The recommended approach is to use `kubernetes.yaml` generated from the [source repository](https://github.com/veeravel86/agent-ecosystem-a2a) using Kustomize.

## Configuration

### Container Images

Images are pulled from Docker Hub:
- `veeravel86/gmail-credit-reader:v1.0.0`
- `veeravel86/pdf-parser:v1.0.0`
- `veeravel86/orchestrator:v1.0.0`

To use different versions, edit the `image:` field in deployment YAML files.

### Resource Limits

Default resource limits per agent:
- **Gmail Agent**: 100m-500m CPU, 256Mi-512Mi RAM
- **PDF Parser**: 100m-500m CPU, 256Mi-512Mi RAM
- **Orchestrator**: 200m-1000m CPU, 256Mi-1Gi RAM

Adjust in deployment YAML files if needed.

### Persistent Storage

Gmail agent uses a 1Gi PersistentVolume for OAuth tokens:
- StorageClass: `local-path` (k3s default)
- AccessMode: ReadWriteOnce

## Troubleshooting

### Pods Not Starting
```bash
# Check pod status
kubectl get pods -n agent-ecosystem

# Check pod logs
kubectl logs -n agent-ecosystem deployment/gmail-credit-reader

# Describe pod for events
kubectl describe pod -n agent-ecosystem <pod-name>
```

### Secrets Not Found
Ensure you created `secret.yaml` from templates:
```bash
ls k8s/gmail-agent/secret.yaml
ls k8s/orchestrator-agent/secret.yaml
```

### k3s Issues
```bash
# Check k3s service
sudo systemctl status k3s

# View k3s logs
sudo journalctl -u k3s -f

# Restart k3s
sudo systemctl restart k3s
```

### Service Discovery Not Working
Check that all agents are in the same namespace:
```bash
kubectl get svc -n agent-ecosystem
```

Services should be accessible via:
- `gmail-credit-reader.agent-ecosystem.svc.cluster.local:8005`
- `pdf-parser.agent-ecosystem.svc.cluster.local:8006`
- `orchestrator.agent-ecosystem.svc.cluster.local:8001`

## Upgrading

### Update Container Images

1. Build and push new images to Docker Hub:
```bash
cd ~/agent-ecosystem-a2a
docker build -t veeravel86/gmail-credit-reader:v1.1.0 agents/gmail_credit_reader
docker push veeravel86/gmail-credit-reader:v1.1.0
```

2. Update deployment manifest:
```bash
nano k8s/gmail-agent/deployment.yaml
# Change image tag to v1.1.0
```

3. Apply update:
```bash
kubectl apply -f k8s/gmail-agent/deployment.yaml

# Or rollout restart
kubectl rollout restart deployment/gmail-credit-reader -n agent-ecosystem
```

## Cleanup

To remove everything:
```bash
# Delete namespace (removes all resources)
kubectl delete namespace agent-ecosystem

# Uninstall k3s
/usr/local/bin/k3s-uninstall.sh
```

## Support

- **Source Code**: https://github.com/veeravel86/agent-ecosystem-a2a
- **Deployment**: https://github.com/veeravel86/agent-ecosystem-deployment
- **Issues**: Create an issue in the relevant repository

## License

Same as agent-ecosystem-a2a source code repository.

## Contributing

1. Fork the repository
2. Create feature branch
3. Test changes on fresh VM
4. Submit pull request

---

**Built with ❤️ for scalable agent deployments**

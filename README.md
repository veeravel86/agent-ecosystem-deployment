# Agent Ecosystem Deployment

Kubernetes deployment infrastructure for the [Agent Ecosystem A2A Platform](https://github.com/veeravel86/agent-ecosystem-a2a).

This repository contains everything needed to deploy the agent ecosystem on a fresh VM with k3s (lightweight Kubernetes).

## Overview

- **Deployment Target**: k3s (lightweight Kubernetes)
- **Deployment Method**: Raw Kubernetes YAML manifests (agnostic, no Helm)
- **Automation**: Single-command deployment from fresh VM
- **Agents Deployed**:
  - Gmail Credit Reader (port 8005)
  - PDF Parser (port 8006)
  - Orchestrator with GUI (ports 8001, 3000)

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

## Quick Start

### 1. Clone Repository
```bash
git clone https://github.com/veeravel86/agent-ecosystem-deployment.git
cd agent-ecosystem-deployment
```

### 2. Configure Secrets
```bash
# Copy templates
cp k8s/gmail-agent/secret.yaml.template k8s/gmail-agent/secret.yaml
cp k8s/orchestrator-agent/secret.yaml.template k8s/orchestrator-agent/secret.yaml

# Edit with your actual credentials
nano k8s/gmail-agent/secret.yaml
nano k8s/orchestrator-agent/secret.yaml
```

### 3. Deploy Everything
```bash
sudo ./scripts/deploy-all.sh
```

This single command will:
1. Setup VM (install dependencies, disable swap, configure kernel)
2. Install k3s Kubernetes
3. Deploy all agents to Kubernetes

### 4. Verify Deployment
```bash
# Check nodes
kubectl get nodes

# Check pods (should all be Running)
kubectl get pods -n agent-ecosystem

# Check services
kubectl get svc -n agent-ecosystem
```

### 5. Access Orchestrator GUI
```bash
# Port-forward to access locally
kubectl port-forward -n agent-ecosystem svc/orchestrator 3000:3000

# Open browser: http://localhost:3000
```

Or if VM has public IP:
```
http://<VM_IP>:30000
```

## Manual Deployment

If you prefer step-by-step:

```bash
# Step 1: Setup VM
sudo ./scripts/01-setup-vm.sh

# Step 2: Install k3s
sudo ./scripts/02-install-k3s.sh

# Step 3: Deploy manifests (after configuring secrets)
./scripts/03-deploy-manifests.sh
```

## Repository Structure

```
agent-ecosystem-deployment/
├── README.md                      # This file
├── k8s/                           # Kubernetes manifests
│   ├── namespace.yaml             # agent-ecosystem namespace
│   ├── apply-order.txt            # Order to apply manifests
│   ├── gmail-agent/               # Gmail agent manifests
│   ├── pdf-parser-agent/          # PDF Parser manifests
│   └── orchestrator-agent/        # Orchestrator manifests
├── scripts/                       # Deployment scripts
│   ├── 01-setup-vm.sh             # VM setup
│   ├── 02-install-k3s.sh          # k3s installation
│   ├── 03-deploy-manifests.sh    # Deploy all manifests
│   └── deploy-all.sh              # Master script (runs all)
├── docs/                          # Documentation
└── envs/                          # Environment-specific configs (optional)
```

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

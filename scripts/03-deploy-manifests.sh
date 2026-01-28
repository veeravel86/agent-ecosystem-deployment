#!/bin/bash
set -e

echo "================================"
echo "Deploying Agent Ecosystem"
echo "================================"

# Get script directory
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
K8S_DIR="$SCRIPT_DIR/../k8s"

# Check if kubectl is available
if ! command -v kubectl &> /dev/null; then
    echo "❌ kubectl not found. Please install k3s first"
    exit 1
fi

# Check if secrets exist
echo "[0/7] Checking secrets..."
if [ ! -f "$K8S_DIR/gmail-agent/secret.yaml" ]; then
    echo "❌ Gmail secret not found!"
    echo "Create it from template: cp k8s/gmail-agent/secret.yaml.template k8s/gmail-agent/secret.yaml"
    echo "Then edit with your OAuth credentials"
    exit 1
fi

if [ ! -f "$K8S_DIR/orchestrator-agent/secret.yaml" ]; then
    echo "❌ Orchestrator secret not found!"
    echo "Create it from template: cp k8s/orchestrator-agent/secret.yaml.template k8s/orchestrator-agent/secret.yaml"
    echo "Then edit with your LLM API keys"
    exit 1
fi

echo "✅ Secrets found"
echo ""

# Apply manifests in order
echo "[1/7] Creating namespace..."
kubectl apply -f $K8S_DIR/namespace.yaml

echo "[2/7] Creating ConfigMaps..."
kubectl apply -f $K8S_DIR/gmail-agent/configmap.yaml
kubectl apply -f $K8S_DIR/pdf-parser-agent/configmap.yaml
kubectl apply -f $K8S_DIR/orchestrator-agent/configmap.yaml

echo "[3/7] Creating Secrets..."
kubectl apply -f $K8S_DIR/gmail-agent/secret.yaml
kubectl apply -f $K8S_DIR/orchestrator-agent/secret.yaml

echo "[4/7] Creating PersistentVolumeClaims..."
kubectl apply -f $K8S_DIR/gmail-agent/pvc.yaml

echo "[5/7] Creating Deployments..."
kubectl apply -f $K8S_DIR/gmail-agent/deployment.yaml
kubectl apply -f $K8S_DIR/pdf-parser-agent/deployment.yaml
kubectl apply -f $K8S_DIR/orchestrator-agent/deployment.yaml

echo "[6/7] Creating Services..."
kubectl apply -f $K8S_DIR/gmail-agent/service.yaml
kubectl apply -f $K8S_DIR/pdf-parser-agent/service.yaml
kubectl apply -f $K8S_DIR/orchestrator-agent/service.yaml
kubectl apply -f $K8S_DIR/orchestrator-agent/service-nodeport.yaml

echo "[7/7] Waiting for pods to be ready..."
kubectl wait --for=condition=ready pod -l component=agent -n agent-ecosystem --timeout=300s || true

echo ""
echo "✅ Deployment complete!"
echo ""
echo "Check status:"
echo "  kubectl get all -n agent-ecosystem"
echo ""
echo "Access Orchestrator GUI:"
echo "  kubectl port-forward -n agent-ecosystem svc/orchestrator 3000:3000"
echo "  Then open: http://localhost:3000"
echo ""
echo "Or via NodePort (if VM has public IP):"
echo "  http://<VM_IP>:30000"
echo ""

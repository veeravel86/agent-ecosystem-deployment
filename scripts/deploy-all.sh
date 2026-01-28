#!/bin/bash
set -e

echo "========================================"
echo "Agent Ecosystem Deployment - Full Setup"
echo "========================================"
echo ""

# Get script directory
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

# Check if running with sudo
if [ "$EUID" -ne 0 ]; then
    echo "This script requires sudo privileges"
    echo "Please run with: sudo $0"
    exit 1
fi

# Step 1: Setup VM
echo "Step 1/3: Setting up VM..."
bash $SCRIPT_DIR/01-setup-vm.sh
if [ $? -ne 0 ]; then
    echo "❌ VM setup failed"
    exit 1
fi

# Step 2: Install k3s
echo "Step 2/3: Installing k3s..."
bash $SCRIPT_DIR/02-install-k3s.sh
if [ $? -ne 0 ]; then
    echo "❌ k3s installation failed"
    exit 1
fi

# Step 3: Deploy manifests (run as regular user, not root)
echo "Step 3/3: Deploying manifests..."
sudo -u $(logname) bash $SCRIPT_DIR/03-deploy-manifests.sh
if [ $? -ne 0 ]; then
    echo "❌ Manifest deployment failed"
    exit 1
fi

echo ""
echo "========================================"
echo "🎉 Deployment Complete!"
echo "========================================"
echo ""
echo "Your agent ecosystem is now running!"
echo ""
echo "Next steps:"
echo "1. Check pods: kubectl get pods -n agent-ecosystem"
echo "2. Access GUI: kubectl port-forward -n agent-ecosystem svc/orchestrator 3000:3000"
echo "3. Test agents: Try sending a request via the GUI"
echo ""

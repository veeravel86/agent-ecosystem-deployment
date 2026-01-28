#!/bin/bash
set -e

echo "================================"
echo "Installing k3s Kubernetes"
echo "================================"

# Check if k3s is already installed
if command -v k3s &> /dev/null; then
    echo "k3s is already installed"
    k3s --version
    exit 0
fi

echo "[1/3] Downloading and installing k3s..."
curl -sfL https://get.k3s.io | sh -

echo "[2/3] Waiting for k3s to be ready..."
sleep 10

# Wait for node to be ready
timeout=60
counter=0
until sudo k3s kubectl get nodes | grep -q " Ready"; do
    sleep 2
    counter=$((counter + 2))
    if [ $counter -ge $timeout ]; then
        echo "❌ Timeout waiting for k3s node to be ready"
        exit 1
    fi
    echo "Waiting for k3s node... ($counter/$timeout seconds)"
done

echo "[3/3] Configuring kubectl access..."
mkdir -p $HOME/.kube
sudo cp /etc/rancher/k3s/k3s.yaml $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config
export KUBECONFIG=$HOME/.kube/config

# Add to bashrc for persistence
if ! grep -q "KUBECONFIG" $HOME/.bashrc; then
    echo "export KUBECONFIG=$HOME/.kube/config" >> $HOME/.bashrc
fi

echo "✅ k3s installation complete!"
echo ""
echo "Verify with: kubectl get nodes"
kubectl get nodes
echo ""

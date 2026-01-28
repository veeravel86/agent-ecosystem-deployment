#!/bin/bash
set -e

echo "================================"
echo "VM Setup for k3s Deployment"
echo "================================"

# Check if running as root or with sudo
if [ "$EUID" -ne 0 ]; then
    echo "Please run as root or with sudo"
    exit 1
fi

echo "[1/5] Updating package lists..."
apt-get update

echo "[2/5] Installing required packages..."
apt-get install -y curl wget apt-transport-https ca-certificates gnupg lsb-release

echo "[3/5] Disabling swap (required for Kubernetes)..."
swapoff -a
sed -i '/ swap / s/^/#/' /etc/fstab

echo "[4/5] Loading kernel modules..."
modprobe br_netfilter
modprobe overlay
cat <<EOF | tee /etc/modules-load.d/k8s.conf
br_netfilter
overlay
EOF

echo "[5/5] Configuring sysctl parameters..."
cat <<EOF | tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward = 1
EOF
sysctl --system

echo "✅ VM setup complete!"
echo ""

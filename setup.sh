#!/bin/bash

# Kubernetes Vulnerable Lab Setup Script
# This script sets up a vulnerable Kubernetes environment for privilege escalation testing

set -e

echo "=========================================="
echo "Kubernetes Vulnerable Lab Setup"
echo "=========================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}[+]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[!]${NC} $1"
}

print_error() {
    echo -e "${RED}[-]${NC} $1"
}

# Check if kubectl is installed
check_kubectl() {
    print_status "Checking kubectl installation..."
    if ! command -v kubectl &> /dev/null; then
        print_error "kubectl is not installed. Please install kubectl first."
        exit 1
    fi
    
    # Check kubectl version
    kubectl version --client
    print_status "kubectl is installed and working"
}

# Check if we can connect to a Kubernetes cluster
check_cluster_connection() {
    print_status "Checking cluster connection..."
    if ! kubectl cluster-info &> /dev/null; then
        print_error "Cannot connect to Kubernetes cluster. Please ensure you have a cluster running and kubectl is configured."
        exit 1
    fi
    
    print_status "Connected to cluster:"
    kubectl cluster-info
}

# Deploy vulnerable resources
deploy_vulnerable_resources() {
    print_status "Deploying vulnerable service account and pod..."
    
    if [ ! -f "vulnerable-serviceaccount.yaml" ]; then
        print_error "vulnerable-serviceaccount.yaml not found in current directory"
        exit 1
    fi
    
    kubectl apply -f vulnerable-serviceaccount.yaml
    
    print_status "Waiting for vulnerable pod to be ready..."
    kubectl wait --for=condition=Ready pod/vulnerable-pod --timeout=60s
    
    print_status "Vulnerable resources deployed successfully!"
}

# Verify the setup
verify_setup() {
    print_status "Verifying vulnerable pod setup..."
    
    # Check if pod is running
    POD_STATUS=$(kubectl get pod vulnerable-pod -o jsonpath='{.status.phase}')
    if [ "$POD_STATUS" != "Running" ]; then
        print_error "Vulnerable pod is not running. Status: $POD_STATUS"
        exit 1
    fi
    
    print_status "Vulnerable pod is running"
    
    # Check permissions
    print_status "Checking pod permissions..."
    
    # Wait for kubectl to be downloaded and available
    print_status "Waiting for kubectl to be available in pod..."
    for i in {1..30}; do
        if kubectl exec vulnerable-pod -- test -f /tmp/kubectl 2>/dev/null; then
            print_status "kubectl is now available in the pod"
            break
        fi
        if [ $i -eq 30 ]; then
            print_error "kubectl did not become available in the pod after 30 seconds"
            print_warning "The pod may still be downloading kubectl. You can check manually with:"
            print_warning "kubectl exec vulnerable-pod -- ls -la /tmp/kubectl"
            return
        fi
        sleep 1
    done
    
    kubectl exec vulnerable-pod -- /tmp/kubectl auth can-i --list
    
    print_warning "The vulnerable pod has been deployed with risky permissions!"
    print_warning "You can now run the exploit script to demonstrate privilege escalation."
}

# Show usage instructions
show_usage() {
    echo ""
    echo "=========================================="
    echo "Lab Setup Complete!"
    echo "=========================================="
    echo ""
    echo "Next steps:"
    echo "1. Run the exploit script:"
    echo "   python3 exploit.py"
    echo ""
    echo "2. Or specify custom pod/namespace:"
    echo "   python3 exploit.py vulnerable-pod default"
    echo ""
    echo "3. To manually check permissions:"
    echo "   kubectl exec vulnerable-pod -- /tmp/kubectl auth can-i --list"
    echo ""
    echo "4. To clean up the lab:"
    echo "   kubectl delete -f vulnerable-serviceaccount.yaml"
    echo ""
    echo "=========================================="
}

# Main execution
main() {
    check_kubectl
    check_cluster_connection
    deploy_vulnerable_resources
    verify_setup
    show_usage
}

# Run main function
main "$@"

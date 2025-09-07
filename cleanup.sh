#!/bin/bash

# Kubernetes Vulnerable Lab Cleanup Script
# This script removes all resources created by the vulnerable lab

set -e

echo "=========================================="
echo "Kubernetes Vulnerable Lab Cleanup"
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

# Check if kubectl is available
check_kubectl() {
    if ! command -v kubectl &> /dev/null; then
        print_error "kubectl is not installed. Cannot perform cleanup."
        exit 1
    fi
    print_status "kubectl is available"
}

# Delete attack pod if it exists
cleanup_attack_pod() {
    print_status "Cleaning up attack pod..."
    
    if kubectl get pod attack-pentest01 &> /dev/null; then
        kubectl delete pod attack-pentest01
        print_status "Attack pod 'attack-pentest01' deleted"
    else
        print_status "Attack pod 'attack-pentest01' not found (already cleaned up)"
    fi
}

# Delete vulnerable resources
cleanup_vulnerable_resources() {
    print_status "Cleaning up vulnerable resources..."
    
    if [ -f "vulnerable-serviceaccount.yaml" ]; then
        kubectl delete -f vulnerable-serviceaccount.yaml --ignore-not-found=true
        print_status "Vulnerable resources deleted"
    else
        print_warning "vulnerable-serviceaccount.yaml not found, attempting manual cleanup..."
        
        # Manual cleanup of individual resources
        kubectl delete pod vulnerable-pod --ignore-not-found=true
        kubectl delete serviceaccount risky-sa --ignore-not-found=true
        kubectl delete clusterrole risky-clusterrole --ignore-not-found=true
        kubectl delete clusterrolebinding risky-clusterrolebinding --ignore-not-found=true
        
        print_status "Manual cleanup completed"
    fi
}

# Verify cleanup
verify_cleanup() {
    print_status "Verifying cleanup..."
    
    # Check if attack pod is gone
    if kubectl get pod attack-pentest01 &> /dev/null; then
        print_error "Attack pod still exists!"
        return 1
    fi
    
    # Check if vulnerable pod is gone
    if kubectl get pod vulnerable-pod &> /dev/null; then
        print_error "Vulnerable pod still exists!"
        return 1
    fi
    
    # Check if service account is gone
    if kubectl get serviceaccount risky-sa &> /dev/null; then
        print_error "Risky service account still exists!"
        return 1
    fi
    
    # Check if cluster role is gone
    if kubectl get clusterrole risky-clusterrole &> /dev/null; then
        print_error "Risky cluster role still exists!"
        return 1
    fi
    
    # Check if cluster role binding is gone
    if kubectl get clusterrolebinding risky-clusterrolebinding &> /dev/null; then
        print_error "Risky cluster role binding still exists!"
        return 1
    fi
    
    print_status "All resources successfully cleaned up!"
    return 0
}

# Show final status
show_final_status() {
    echo ""
    echo "=========================================="
    echo "Cleanup Complete!"
    echo "=========================================="
    echo ""
    print_status "All vulnerable lab resources have been removed"
    print_status "Your cluster is now clean"
    echo ""
    echo "You can verify by running:"
    echo "  kubectl get pods"
    echo "  kubectl get serviceaccounts"
    echo "  kubectl get clusterroles | grep risky"
    echo "  kubectl get clusterrolebindings | grep risky"
    echo ""
}

# Main execution
main() {
    check_kubectl
    cleanup_attack_pod
    cleanup_vulnerable_resources
    
    if verify_cleanup; then
        show_final_status
    else
        print_error "Cleanup verification failed. Some resources may still exist."
        exit 1
    fi
}

# Run main function
main "$@"

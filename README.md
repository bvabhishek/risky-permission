# Kubernetes Risky Permission Lab

This lab demonstrates a Kubernetes privilege escalation scenario where a pod with overly permissive service account tokens can be exploited to gain host-level access.

## Overview

The lab consists of:
1. **Vulnerable Pod**: A pod with a service account that has excessive permissions
2. **Exploit Script**: A Python script that automatically exploits the vulnerable pod
3. **Setup Script**: Automated deployment of the vulnerable environment

## Lab Scenario

The vulnerable pod has a service account (`risky-sa`) with ClusterRole permissions that include:
- Full access to pods (`*` verbs on pods, pods/exec, pods/log)
- Full access to secrets, services, deployments, replicasets
- These permissions allow the pod to create new pods with privileged access

## Files Description

### `vulnerable-serviceaccount.yaml`
Contains the Kubernetes manifests for:
- ServiceAccount: `risky-sa`
- ClusterRole: `risky-clusterrole` (with excessive permissions)
- ClusterRoleBinding: `risky-clusterrolebinding`
- Pod: `vulnerable-pod` (using the risky service account)

### `exploit.py`
Python script that:
1. Checks if the vulnerable pod exists and is running
2. Verifies the pod has risky permissions using `kubectl auth can-i --list`
3. Creates a privileged pod (`attack-pentest01`) with:
   - Root user (UID 0)
   - Privileged security context
   - Host filesystem mounted at `/host`
   - Host network, PID, and IPC namespaces
4. Demonstrates host filesystem access

### `setup.sh`
Bash script that:
1. Checks kubectl installation and cluster connectivity
2. Deploys the vulnerable resources
3. Verifies the setup
4. Provides usage instructions

## Prerequisites

- Kubernetes cluster (minikube, kind, or any K8s cluster)
- kubectl installed and configured
- Python 3.x
- Appropriate permissions to create resources in the cluster

## Quick Start

1. **Deploy the vulnerable lab:**
   ```bash
   ./setup.sh
   ```

2. **Run the exploit:**
   ```bash
   python3 exploit.py
   ```

3. **Manual verification:**
   ```bash
   # Check permissions
   kubectl exec vulnerable-pod -- /tmp/kubectl auth can-i --list
   
   # Access the attack pod
   kubectl exec -it attack-pentest01 -- /bin/sh
   ```

## Detailed Usage

### Setup Script
```bash
# Make executable (if not already)
chmod +x setup.sh

# Run setup
./setup.sh
```

The setup script will:
- Verify kubectl installation
- Check cluster connectivity
- Deploy vulnerable resources
- Wait for pod to be ready
- Verify permissions

### Exploit Script
```bash
# Basic usage
python3 exploit.py

# Specify custom pod name and namespace
python3 exploit.py vulnerable-pod default

# Make executable and run directly
chmod +x exploit.py
./exploit.py
```

### Manual Exploitation Steps

1. **Check vulnerable pod status:**
   ```bash
   kubectl get pod vulnerable-pod
   ```

2. **Verify permissions:**
   ```bash
   kubectl exec vulnerable-pod -- /tmp/kubectl auth can-i --list
   ```

3. **Create privileged pod manually:**
   ```bash
   # Copy the YAML content to vulnerable pod
   kubectl cp privileged-pod.yaml vulnerable-pod:/tmp/
   
   # Apply from within vulnerable pod
   kubectl exec vulnerable-pod -- /tmp/kubectl apply -f /tmp/privileged-pod.yaml
   ```

4. **Access the privileged pod:**
   ```bash
   kubectl exec -it attack-pentest01 -- /bin/sh
   
   # Explore host filesystem
   ls -la /host/
   cat /host/etc/passwd
   ```

## Attack Pod Capabilities

The created attack pod (`attack-pentest01`) has:

- **Privileged Security Context**: Full access to host capabilities
- **Root User**: Running as UID 0
- **Host Filesystem**: Mounted at `/host/`
- **Host Network**: Access to host network interfaces
- **Host PID Namespace**: Can see host processes
- **Host IPC Namespace**: Access to host IPC resources

## Security Implications

This lab demonstrates several critical security issues:

1. **Overly Permissive Service Accounts**: Service accounts with excessive permissions
2. **Privilege Escalation**: Using pod creation permissions to gain host access
3. **Host Access**: Ability to access host filesystem and processes
4. **Lateral Movement**: Potential for further compromise of the cluster

## Cleanup

To clean up the lab environment:

```bash
# Delete attack pod
kubectl delete pod attack-pentest01

# Delete vulnerable resources
kubectl delete -f vulnerable-serviceaccount.yaml

# Or delete everything in the namespace (if using dedicated namespace)
kubectl delete namespace <namespace-name>
```

## Educational Value

This lab teaches:
- Kubernetes RBAC security concepts
- Service account token security
- Privilege escalation techniques
- Host access through privileged containers
- Defense strategies against such attacks

## Defense Strategies

To prevent such attacks:

1. **Principle of Least Privilege**: Grant only necessary permissions
2. **Regular Audits**: Review service account permissions regularly
3. **Pod Security Standards**: Use Pod Security Standards to restrict privileged containers
4. **Network Policies**: Implement network segmentation
5. **Admission Controllers**: Use admission controllers to prevent privileged pod creation
6. **Monitoring**: Monitor for unusual pod creation activities

## Troubleshooting

### Common Issues

1. **"kubectl not found"**: Install kubectl and ensure it's in PATH
2. **"Cannot connect to cluster"**: Check cluster status and kubectl configuration
3. **"Pod not ready"**: Check pod logs and resource availability
4. **"Permission denied"**: Ensure you have sufficient cluster permissions

### Debug Commands

```bash
# Check pod status
kubectl get pods -o wide

# Check pod logs
kubectl logs vulnerable-pod

# Check service account
kubectl get serviceaccount risky-sa -o yaml

# Check cluster role binding
kubectl get clusterrolebinding risky-clusterrolebinding -o yaml

# Check permissions
kubectl auth can-i --list --as=system:serviceaccount:default:risky-sa
```

## Disclaimer

This lab is for educational purposes only. Use only in controlled environments with proper authorization. The techniques demonstrated should not be used against systems you don't own or have explicit permission to test.

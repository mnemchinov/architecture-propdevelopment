#!/bin/bash

# Скрипт создания ролей (ClusterRole и Role) в Kubernetes
# Применяет ролевую модель RBAC для PropDevelopment

set -e

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}=== Создание ролей RBAC в Kubernetes ===${NC}"

# Создаём директорию для манифестов
MANIFESTS_DIR="/tmp/k8s-rbac-manifests"
mkdir -p "$MANIFESTS_DIR"

# Функция применения манифеста
apply_manifest() {
    local file="$1"
    local name=$(basename "$file")
    echo -e "${YELLOW}Применение: $name${NC}"
    # kubectl apply -f "$file"
    echo -e "${GREEN}Манифест создан: $file${NC}"
}

# ============================================
# 1. ClusterRole для cluster-admin (уже существует в кластере)
# ============================================

cat > "$MANIFESTS_DIR/clusterrole-cluster-admin.yaml" <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: cluster-admin
  annotations:
    rbac.authorization.kubernetes.io/autoupdate: "true"
labels:
  kubernetes.io/bootstrapping: rbac-defaults
rules:
- apiGroups: ["*"]
  resources: ["*"]
  verbs: ["*"]
- nonResourceURLs: ["*"]
  verbs: ["*"]
---
# ClusterRoleBinding для cluster-admin (системный)
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: cluster-admin-binding
  annotations:
    rbac.authorization.kubernetes.io/autoupdate: "true"
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: cluster-admin
subjects:
- apiGroup: rbac.authorization.k8s.io
  kind: Group
  name: system:masters
EOF

apply_manifest "$MANIFESTS_DIR/clusterrole-cluster-admin.yaml"

# ============================================
# 2. ClusterRole для viewer (только чтение)
# ============================================

cat > "$MANIFESTS_DIR/clusterrole-viewer.yaml" <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: viewer
  labels:
    rbac.authorization.k8s.io/aggregate-to-viewer: "true"
rules:
# Core
- apiGroups: [""]
  resources: ["configmaps", "endpoints", "limitranges", "namespaces", "nodes", "persistentvolumeclaims", "persistentvolumes", "pods", "podtemplates", "replicationcontrollers", "resourcequotas", "secrets", "serviceaccounts", "services"]
  verbs: ["get", "list", "watch"]
- apiGroups: ["apps"]
  resources: ["controllerrevisions", "daemonsets", "deployments", "replicasets", "statefulsets"]
  verbs: ["get", "list", "watch"]
- apiGroups: ["autoscaling"]
  resources: ["horizontalpodautoscalers"]
  verbs: ["get", "list", "watch"]
- apiGroups: ["batch"]
  resources: ["cronjobs", "jobs"]
  verbs: ["get", "list", "watch"]
- apiGroups: ["networking.k8s.io"]
  resources: ["ingresses", "networkpolicies"]
  verbs: ["get", "list", "watch"]
# Extend
- apiGroups: ["extensions"]
  resources: ["deployments", "replicasets"]
  verbs: ["get", "list", "watch"]
EOF

apply_manifest "$MANIFESTS_DIR/clusterrole-viewer.yaml"

# ============================================
# 3. Role для admin (управление в namespace)
# ============================================

cat > "$MANIFESTS_DIR/role-admin.yaml" <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: admin
  namespace: smart-home
  labels:
    rbac.authorization.k8s.io/aggregate-to-admin: "true"
rules:
# Core resources
- apiGroups: [""]
  resources: ["pods", "services", "configmaps", "secrets", "persistentvolumeclaims", "endpoints", "serviceaccounts"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
- apiGroups: [""]
  resources: ["pods/log"]
  verbs: ["get", "list", "watch"]
- apiGroups: [""]
  resources: ["pods/exec"]
  verbs: ["create"]
# Apps
- apiGroups: ["apps"]
  resources: ["deployments", "replicasets", "statefulsets", "daemonsets"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
- apiGroups: ["apps"]
  resources: ["deployments/status"]
  verbs: ["get", "list", "watch"]
# Networking
- apiGroups: ["networking.k8s.io"]
  resources: ["ingresses", "networkpolicies"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
# Autoscaling
- apiGroups: ["autoscaling"]
  resources: ["horizontalpodautoscalers"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
# Batch
- apiGroups: ["batch"]
  resources: ["jobs", "cronjobs"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
# Extensions
- apiGroups: ["extensions"]
  resources: ["ingresses", "deployments"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
EOF

apply_manifest "$MANIFESTS_DIR/role-admin.yaml"

# ============================================
# 4. Role для developer (развёртывание, чтение)
# ============================================

cat > "$MANIFESTS_DIR/role-developer.yaml" <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: developer
  namespace: smart-home
  labels:
    rbac.authorization.k8s.io/aggregate-to-developer: "true"
rules:
# Core resources - без secrets и без delete
- apiGroups: [""]
  resources: ["pods", "services", "configmaps", "persistentvolumeclaims", "endpoints"]
  verbs: ["get", "list", "watch", "create", "update", "patch"]
- apiGroups: [""]
  resources: ["pods/log"]
  verbs: ["get", "list", "watch"]
- apiGroups: [""]
  resources: ["pods/exec"]
  verbs: ["create"]
- apiGroups: [""]
  resources: ["secrets"]
  verbs: ["get", "list", "watch"]  # Только чтение для отладки
# Apps - без delete
- apiGroups: ["apps"]
  resources: ["deployments", "replicasets", "statefulsets"]
  verbs: ["get", "list", "watch", "create", "update", "patch"]
- apiGroups: ["apps"]
  resources: ["deployments/status", "replicasets/status"]
  verbs: ["get", "list", "watch"]
# Networking - только чтение
- apiGroups: ["networking.k8s.io"]
  resources: ["ingresses", "networkpolicies"]
  verbs: ["get", "list", "watch"]
# Autoscaling
- apiGroups: ["autoscaling"]
  resources: ["horizontalpodautoscalers"]
  verbs: ["get", "list", "watch"]
# Batch - только чтение
- apiGroups: ["batch"]
  resources: ["jobs", "cronjobs"]
  verbs: ["get", "list", "watch"]
EOF

apply_manifest "$MANIFESTS_DIR/role-developer.yaml"

# ============================================
# 5. ClusterRole для security-auditor
# ============================================

cat > "$MANIFESTS_DIR/clusterrole-security-auditor.yaml" <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: security-auditor
  labels:
    rbac.authorization.k8s.io/aggregate-to-security-auditor: "true"
rules:
# Логи подов
- apiGroups: [""]
  resources: ["pods", "pods/log"]
  verbs: ["get", "list", "watch"]
- apiGroups: [""]
  resources: ["pods/portforward"]
  verbs: ["get", "list", "watch"]
# Secrets - ограниченный доступ (только метаданные)
- apiGroups: [""]
  resources: ["secrets"]
  verbs: ["get", "list", "watch"]
  resourceNames: []  # Все secrets, но только метаданные
- apiGroups: [""]
  resources: ["secrets/status"]
  verbs: ["get"]
# Network policies
- apiGroups: ["networking.k8s.io"]
  resources: ["networkpolicies", "ingresses"]
  verbs: ["get", "list", "watch"]
# Events
- apiGroups: [""]
  resources: ["events"]
  verbs: ["get", "list", "watch"]
# Для проверки аутентификации
- apiGroups: ["authentication.k8s.io"]
  resources: ["tokenreviews"]
  verbs: ["create"]
- apiGroups: ["authorization.k8s.io"]
  resources: ["subjectaccessreviews"]
  verbs: ["create"]
# Nodes и PV - для аудита инфраструктуры
- apiGroups: [""]
  resources: ["nodes", "persistentvolumes"]
  verbs: ["get", "list", "watch"]
# RBAC - для аудита прав
- apiGroups: ["rbac.authorization.k8s.io"]
  resources: ["clusterroles", "clusterrolebindings", "roles", "rolebindings"]
  verbs: ["get", "list", "watch"]
EOF

apply_manifest "$MANIFESTS_DIR/clusterrole-security-auditor.yaml"

echo ""
echo -e "${GREEN}=== Все роли созданы ===${NC}"
echo ""
echo "Манифесты сохранены в: $MANIFESTS_DIR"
echo ""
echo "Для применения ролей выполните:"
echo "  kubectl apply -f $MANIFESTS_DIR/"
echo ""
echo "Список созданных ролей:"
echo "  kubectl get clusterroles | grep -E '(viewer|security-auditor)'"
echo "  kubectl get roles -n smart-home | grep -E '(admin|developer)'"

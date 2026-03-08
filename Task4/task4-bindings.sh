#!/bin/bash

# Скрипт связывания пользователей с ролями (RoleBinding и ClusterRoleBinding) в Kubernetes
# Связывает пользователей и группы с ролями, созданными в task4-create-roles.sh

set -e

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}=== Связывание пользователей с ролями RBAC ===${NC}"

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
# 1. ClusterRoleBinding для IT-Admins (cluster-admin)
# ============================================

cat > "$MANIFESTS_DIR/clusterrolebinding-it-admins.yaml" <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: it-admins-cluster-admin
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: cluster-admin
subjects:
# Пользователи
- kind: User
  name: admin@propdevelopment.ru
  apiGroup: rbac.authorization.k8s.io
# Группы
- kind: Group
  name: IT-Admins
  apiGroup: rbac.authorization.k8s.io
EOF

apply_manifest "$MANIFESTS_DIR/clusterrolebinding-it-admins.yaml"

# ============================================
# 2. RoleBinding для DevOps (admin в namespace smart-home)
# ============================================

cat > "$MANIFESTS_DIR/rolebinding-devops-admin-smart-home.yaml" <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: devops-admin-binding
  namespace: smart-home
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: admin
subjects:
# Пользователи
- kind: User
  name: devops1@propdevelopment.ru
  apiGroup: rbac.authorization.k8s.io
- kind: User
  name: devops2@propdevelopment.ru
  apiGroup: rbac.authorization.k8s.io
# Группа
- kind: Group
  name: DevOps
  apiGroup: rbac.authorization.k8s.io
EOF

apply_manifest "$MANIFESTS_DIR/rolebinding-devops-admin-smart-home.yaml"

# ============================================
# 3. RoleBinding для DevOps (admin в namespace default)
# ============================================

cat > "$MANIFESTS_DIR/rolebinding-devops-admin-default.yaml" <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: devops-admin-binding-default
  namespace: default
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: admin
subjects:
# Пользователи
- kind: User
  name: devops1@propdevelopment.ru
  apiGroup: rbac.authorization.k8s.io
- kind: User
  name: devops2@propdevelopment.ru
  apiGroup: rbac.authorization.k8s.io
# Группа
- kind: Group
  name: DevOps
  apiGroup: rbac.authorization.k8s.io
EOF

apply_manifest "$MANIFESTS_DIR/rolebinding-devops-admin-default.yaml"

# ============================================
# 4. RoleBinding для Developers (developer в namespace smart-home)
# ============================================

cat > "$MANIFESTS_DIR/rolebinding-developers-smart-home.yaml" <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: developers-binding
  namespace: smart-home
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: developer
subjects:
# Пользователи
- kind: User
  name: dev1@propdevelopment.ru
  apiGroup: rbac.authorization.k8s.io
- kind: User
  name: dev2@propdevelopment.ru
  apiGroup: rbac.authorization.k8s.io
# Группа
- kind: Group
  name: Developers
  apiGroup: rbac.authorization.k8s.io
EOF

apply_manifest "$MANIFESTS_DIR/rolebinding-developers-smart-home.yaml"

# ============================================
# 5. ClusterRoleBinding для Security-Audit (security-auditor)
# ============================================

cat > "$MANIFESTS_DIR/clusterrolebinding-security-audit.yaml" <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: security-audit-binding
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: security-auditor
subjects:
# Пользователи
- kind: User
  name: auditor1@propdevelopment.ru
  apiGroup: rbac.authorization.k8s.io
# Группа
- kind: Group
  name: Security-Audit
  apiGroup: rbac.authorization.k8s.io
EOF

apply_manifest "$MANIFESTS_DIR/clusterrolebinding-security-audit.yaml"

# ============================================
# 6. ClusterRoleBinding для Business-Users (viewer)
# ============================================

cat > "$MANIFESTS_DIR/clusterrolebinding-business-viewers.yaml" <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: business-users-viewer-binding
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: viewer
subjects:
# Пользователи
- kind: User
  name: viewer1@propdevelopment.ru
  apiGroup: rbac.authorization.k8s.io
# Группа
- kind: Group
  name: Business-Users
  apiGroup: rbac.authorization.k8s.io
EOF

apply_manifest "$MANIFESTS_DIR/clusterrolebinding-business-viewers.yaml"

# ============================================
# 7. RoleBinding для viewer в namespace smart-home
# ============================================

cat > "$MANIFESTS_DIR/rolebinding-viewer-smart-home.yaml" <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: viewer-smart-home-binding
  namespace: smart-home
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: viewer
subjects:
- kind: Group
  name: Business-Users
  apiGroup: rbac.authorization.k8s.io
EOF

apply_manifest "$MANIFESTS_DIR/rolebinding-viewer-smart-home.yaml"

echo ""
echo -e "${GREEN}=== Все bindings созданы ===${NC}"
echo ""
echo "Манифесты сохранены в: $MANIFESTS_DIR"
echo ""
echo "Для применения bindings выполните:"
echo "  kubectl apply -f $MANIFESTS_DIR/"
echo ""
echo "Проверка прав доступа:"
echo "  kubectl auth can-i --list --as=dev1@propdevelopment.ru -n smart-home"
echo "  kubectl auth can-i delete pods --as=dev1@propdevelopment.ru -n smart-home"
echo ""
echo "Просмотр bindings:"
echo "  kubectl get clusterrolebindings | grep -E '(it-admins|security-audit|business-users)'"
echo "  kubectl get rolebindings -n smart-home | grep -E '(devops|developers|viewer)'"

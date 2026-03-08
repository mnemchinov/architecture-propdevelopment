#!/bin/bash

# Скрипт создания пользователей в Kubernetes
# Для работы требуются права cluster-admin

set -e

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== Создание пользователей Kubernetes ===${NC}"

# Директория для хранения сертификатов и конфигов
CERT_DIR="/tmp/k8s-users-certs"
mkdir -p "$CERT_DIR"

# Функция создания пользователя
create_user() {
    local USER="$1"
    local GROUP="$2"
    
    echo -e "${YELLOW}Создание пользователя: $USER (группа: $GROUP)${NC}"
    
    # Генерация приватного ключа
    openssl genrsa -out "$CERT_DIR/$USER.key" 2048
    
    # Генерация CSR (Certificate Signing Request)
    openssl req -new -key "$CERT_DIR/$USER.key" \
        -out "$CERT_DIR/$USER.csr" \
        -subj "/CN=$USER/O=$GROUP"
    
    # Создание CSR в Kubernetes
    # В реальной среде CSR подписывается CA кластера
    # Здесь мы создаём CSR манифест для демонстрации
    
    cat > "$CERT_DIR/$USER-csr.yaml" <<EOF
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata:
  name: $USER
spec:
  groups:
  - system:authenticated
  - $GROUP
  request: $(cat "$CERT_DIR/$USER.csr" | base64 | tr -d '\n')
  signerName: kubernetes.io/kube-apiserver-client
  usages:
  - digital signature
  - key encipherment
  - client auth
EOF
    
    # Применение CSR (требуется одобрение)
    # kubectl apply -f "$CERT_DIR/$USER-csr.yaml"
    # kubectl certificate approve $USER
    
    echo -e "${GREEN}Пользователь $USER создан!${NC}"
    echo "  - Ключ: $CERT_DIR/$USER.key"
    echo "  - CSR: $CERT_DIR/$USER.csr"
    echo ""
}

# Создание контекста пользователя в kubeconfig
create_kubeconfig() {
    local USER="$1"
    local API_SERVER="$2"
    
    echo -e "${YELLOW}Создание kubeconfig для пользователя: $USER${NC}"
    
    # В реальной среде здесь должен быть подписанный сертификат
    # Для демонстрации создаём шаблон конфига
    
    cat > "$CERT_DIR/$USER-kubeconfig.yaml" <<EOF
# Пример kubeconfig для пользователя $USER
# В реальной среде замените CERTIFICATE_AUTHORITY_DATA на данные из кластера
apiVersion: v1
kind: Config
clusters:
- cluster:
    certificate-authority-data: <CA_DATA_FROM_CLUSTER>
    server: $API_SERVER
  name: propdevelopment-cluster
contexts:
- context:
    cluster: propdevelopment-cluster
    namespace: smart-home
    user: $USER
  name: $USER@propdevelopment-cluster
current-context: $USER@propdevelopment-cluster
users:
- name: $USER
  user:
    client-certificate: $CERT_DIR/$USER.crt  # После подписи CSR
    client-key: $CERT_DIR/$USER.key
EOF
    
    echo -e "${GREEN}Kubeconfig шаблон создан: $CERT_DIR/$USER-kubeconfig.yaml${NC}"
    echo ""
}

# Список пользователей для создания
USERS=(
    "admin@propdevelopment.ru:IT-Admins"
    "devops1@propdevelopment.ru:DevOps"
    "devops2@propdevelopment.ru:DevOps"
    "dev1@propdevelopment.ru:Developers"
    "dev2@propdevelopment.ru:Developers"
    "auditor1@propdevelopment.ru:Security-Audit"
    "viewer1@propdevelopment.ru:Business-Users"
)

# API Server URL (по умолчанию или из переменной)
API_SERVER="${K8S_API_SERVER:-https://kubernetes.local:6443}"

# Создание каждого пользователя
for user_group in "${USERS[@]}"; do
    USER=$(echo "$user_group" | cut -d':' -f1)
    GROUP=$(echo "$user_group" | cut -d':' -f2)
    create_user "$USER" "$GROUP"
    create_kubeconfig "$USER" "$API_SERVER"
done

echo -e "${GREEN}=== Все пользователи созданы ===${NC}"
echo ""
echo "Следующие шаги:"
echo "1. Подписать CSR в кластере: kubectl certificate approve <username>"
echo "2. Скопировать подписанные сертификаты в директорию $CERT_DIR"
echo "3. Настроить kubeconfig для каждого пользователя"
echo ""
echo "Пример подписи CSR:"
echo "  kubectl certificate approve admin@propdevelopment.ru"
echo ""
echo "Пример получения подписанного сертификата:"
echo "  kubectl get csr admin@propdevelopment.ru -o jsonpath='{.status.certificate}' | base64 -d > $CERT_DIR/admin@propdevelopment.ru.crt"
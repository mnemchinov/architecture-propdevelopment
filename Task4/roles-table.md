# Таблица ролей и полномочий RBAC в Kubernetes

## Обзор

Данный документ определяет ролевую модель доступа к кластеру Kubernetes для компании PropDevelopment.

## Роли и полномочия

| Роль | Тип | Область действия | Описание | Полномочия (verbs) |
|------|-----|------------------|----------|-------------------|
| **cluster-admin** | ClusterRole | Кластер | Полный доступ к кластеру | `*` (все действия) |
| **admin** | Role | Namespace | Управление в рамках namespace | `get`, `list`, `watch`, `create`, `update`, `patch`, `delete` |
| **developer** | Role | Namespace | Развёртывание и чтение | `get`, `list`, `watch`, `create`, `update`, `patch` |
| **viewer** | ClusterRole | Кластер | Только чтение | `get`, `list`, `watch` |
| **security-auditor** | ClusterRole | Кластер | Чтение логов, секретов (ограниченно) | `get`, `list`, `watch` для pods, logs, secrets |

## Группы пользователей и соответствующие роли

| Группа | Описание | Роль в K8s | Namespace | Примечание |
|--------|----------|------------|-----------|------------|
| **IT-Admins** | Системные администраторы | cluster-admin | Все | Полный доступ |
| **DevOps** | DevOps инженеры | admin | smart-home, default | Управление в namespace |
| **Developers** | Разработчики | developer | smart-home | Развёртывание, чтение |
| **Security-Audit** | Служба безопасности/аудит | security-auditor | Все | Ограниченный доступ к логам и секретам |
| **Business-Users** | Бизнес-пользователи | viewer | smart-home | Только чтение |

## Детальные права для каждой роли

### cluster-admin (ClusterRole)

```yaml
rules:
- apiGroups: ["*"]
  resources: ["*"]
  verbs: ["*"]
- nonResourceURLs: ["*"]
  verbs: ["*"]
```

Полный доступ ко всем ресурсам кластера:
- Управление пользователями и ролями
- Создание и удаление namespace
- Управление RBAC
- Доступ к secrets и certificates
- Управление ingress и network policies

### admin (Role) — namespace scoped

```yaml
rules:
- apiGroups: [""]
  resources: ["pods", "services", "configmaps", "secrets", "persistentvolumeclaims"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
- apiGroups: ["apps"]
  resources: ["deployments", "replicasets", "statefulsets", "daemonsets"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
- apiGroups: ["networking.k8s.io"]
  resources: ["ingresses", "networkpolicies"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
- apiGroups: [""]
  resources: ["pods/log"]
  verbs: ["get", "list"]
```

### developer (Role) — namespace scoped

```yaml
rules:
- apiGroups: [""]
  resources: ["pods", "services", "configmaps", "persistentvolumeclaims"]
  verbs: ["get", "list", "watch", "create", "update", "patch"]
- apiGroups: ["apps"]
  resources: ["deployments", "replicasets", "statefulsets"]
  verbs: ["get", "list", "watch", "create", "update", "patch"]
- apiGroups: [""]
  resources: ["pods/log"]
  verbs: ["get", "list"]
```

Отличия от admin:
- Нет доступа к secrets
- Нет права delete на ресурсы
- Нет доступа к network policies

### viewer (ClusterRole)

```yaml
rules:
- apiGroups: [""]
  resources: ["*"]
  verbs: ["get", "list", "watch"]
- apiGroups: ["apps"]
  resources: ["*"]
  verbs: ["get", "list", "watch"]
- apiGroups: ["networking.k8s.io"]
  resources: ["*"]
  verbs: ["get", "list", "watch"]
```

Только чтение всех ресурсов в кластере.

### security-auditor (ClusterRole)

```yaml
rules:
- apiGroups: [""]
  resources: ["pods", "pods/log"]
  verbs: ["get", "list", "watch"]
- apiGroups: [""]
  resources: ["secrets"]
  verbs: ["get", "list", "watch"]
  # Ограничение: только для определённых namespace
- apiGroups: ["networking.k8s.io"]
  resources: ["networkpolicies"]
  verbs: ["get", "list", "watch"]
- apiGroups: ["authentication.k8s.io"]
  resources: ["tokenreviews"]
  verbs: ["create"]
```

Специальные права для аудита безопасности:
- Доступ к логам подов
- Ограниченный доступ к secrets (только чтение имён и типов)
- Возможность создания tokenreviews для проверки аутентификации

## Матрица доступа

| Ресурс | cluster-admin | admin | developer | viewer | security-auditor |
|--------|---------------|-------|-----------|--------|------------------|
| namespaces | CRUD | R | R | R | R |
| pods | CRUD | CRUD | CRU | R | R (логи) |
| services | CRUD | CRUD | CRU | R | R |
| deployments | CRUD | CRUD | CRU | R | R |
| secrets | CRUD | CRUD | - | R | R (только чтение) |
| configmaps | CRUD | CRUD | CRU | R | R |
| networkpolicies | CRUD | CRUD | - | R | R |
| ingress | CRUD | CRUD | CRU | R | R |
| roles/bindings | CRUD | - | - | R | - |
| nodes | CRUD | - | - | R | - |
| persistentvolumes | CRUD | - | - | R | - |

**Легенда:** C=create, R=read, U=update, D=delete, -=нет доступа

## Примеры пользователей

| Пользователь | Группа | Роль | Namespace |
|--------------|--------|------|-----------|
| admin@propdevelopment.ru | IT-Admins | cluster-admin | все |
| devops1@propdevelopment.ru | DevOps | admin | smart-home |
| devops2@propdevelopment.ru | DevOps | admin | default |
| dev1@propdevelopment.ru | Developers | developer | smart-home |
| dev2@propdevelopment.ru | Developers | developer | smart-home |
| auditor1@propdevelopment.ru | Security-Audit | security-auditor | все |
| viewer1@propdevelopment.ru | Business-Users | viewer | smart-home |

## Рекомендации по использованию

1. **Принцип минимальных привилегий** — предоставлять только необходимые права
2. **Разделение обязанностей** — не давать developer права на delete
3. **Регулярный аудит** — проверка прав доступа раз в квартал
4. **Временные права** — использовать RoleBinding с ttl для временного доступа
5. **Мониторинг** — логирование всех действий с привилегированными учётными записями

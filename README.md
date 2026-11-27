# Доска объявлений (Observability)

[![hexlet-check](https://github.com/Kirill-Tkachev/devops-engineer-from-scratch-project-318/actions/workflows/hexlet-check.yml/badge.svg)](https://github.com/Kirill-Tkachev/devops-engineer-from-scratch-project-318/actions)

Учебный DevOps-проект, посвящённый автоматизации развёртывания
и наблюдаемости приложения «Доска объявлений».

Учебный проект Хекслета: https://ru.hexlet.io/programs/devops-engineer-from-scratch

Как это должно работать: https://asciinema.org/a/v4evn7XjCdou7Yh71IG0ljb0W

## Стек

- Ubuntu 24.04 LTS
- Ansible
- Ansible Vault
- Docker
- Docker Hub
- GitHub Actions
- Spring Boot
- PostgreSQL 17
- Yandex Cloud Compute Cloud
- Yandex Managed Service for PostgreSQL
- Yandex Object Storage
- Make

## Приложение

Адрес приложения: http://81.26.179.128

Исходный код приложения:
https://github.com/Kirill-Tkachev/project-devops-deploy

Docker-образ: `tkachevkirill/ads-board`

Версия образа фиксируется тегом Git-коммита в переменных Ansible.

## Инфраструктура

- Виртуальная машина `observability-app`.
- Кластер PostgreSQL `observability-db`.
- Бакет `hexlet-bulletins-observability-tkachev`.

Виртуальная машина и PostgreSQL находятся в одной облачной сети.
База данных не имеет публичного доступа.
Подключение к PostgreSQL осуществляется по TLS.

Доступ к Object Storage осуществляется через отдельный сервисный аккаунт.

## Установка

### Требования

- Git
- Ansible
- Make
- SSH-доступ к серверу
- Пароль Ansible Vault
- Предварительно созданные облачные ресурсы

### Клонирование репозитория

```bash
git clone https://github.com/Kirill-Tkachev/devops-engineer-from-scratch-project-318.git
cd devops-engineer-from-scratch-project-318
```

### Установка зависимостей Ansible

```bash
make install
```

### Настройка

- Адрес сервера и SSH-пользователь указаны в `ansible/inventory.ini`.
- Обычные переменные находятся в `ansible/group_vars/app/vars.yml`.
- Пароли и ключи доступа зашифрованы в `ansible/group_vars/app/vault.yml`.

При изменении публичного IP виртуальной машины необходимо
обновить Inventory.

## Использование

### Подготовка сервера

```bash
make prepare
```

### Развёртывание приложения

```bash
make deploy
```

При выполнении плейбуков необходимо ввести пароль Ansible Vault.

## Проверка приложения

Проверка HTTP-доступности:

```bash
curl -I http://81.26.179.128
```

Проверка состояния приложения:

```bash
ssh tkachev@81.26.179.128 'curl -sS http://127.0.0.1:9090/actuator/health'
```

Просмотр логов:

```bash
ssh tkachev@81.26.179.128 'sudo docker logs --tail 20 bulletins'
```

Эндпоинты Actuator доступны только локально на сервере приложения.

## Структура проекта

```text
ansible/
├── group_vars/
│   └── app/
│       ├── vars.yml
│       └── vault.yml
├── inventory.ini
├── requirements.yml
├── prepare.yml
└── deploy.yml
Makefile
README.md
```

---

<details>
<summary>Автоматические тесты Хекслета</summary>

Тесты запускаются на каждый коммит. За запуск отвечает файл
`.github/workflows/hexlet-check.yml` — не удаляйте и не
переименовывайте ни его, ни репозиторий.

</details>

## О Хекслете

[Хекслет](https://ru.hexlet.io/) — школа программирования:
авторские программы обучения с практикой, поддержкой наставников
и реальными проектами, которые остаются в резюме.
Этот репозиторий — один из таких проектов.
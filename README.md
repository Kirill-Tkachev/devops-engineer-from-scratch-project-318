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
- Ansible Lint
- Docker
- Docker Hub
- GitHub Actions
- Spring Boot
- PostgreSQL 17
- Yandex Cloud Compute Cloud
- Yandex Managed Service for PostgreSQL
- Yandex Object Storage
- Make
- Nginx
- Nginx Prometheus Exporter
- Node Exporter
- Spring Boot Actuator
- rsyslog
- Prometheus
- Grafana
- Loki
- Promtail

## Приложение

Исходный код приложения:
https://github.com/Kirill-Tkachev/project-devops-deploy

Docker-образ: `tkachevkirill/ads-board`

Версия образа фиксируется тегом Git-коммита в переменных Ansible.

## Инфраструктура

Для развёртывания необходимо создать в Yandex Cloud:

- ВМ `observability-app` и `observability-monitoring` (Ubuntu 24.04 LTS) с публичными IP-адресами.
- Кластер PostgreSQL 17 `observability-db`, базу данных и пользователя приложения.
- Бакет Object Storage `hexlet-bulletins-observability-tkachev`.
- Сервисный аккаунт с доступом к бакету и статический ключ доступа.
- Группы безопасности для виртуальных машин и PostgreSQL.

ВМ и PostgreSQL находятся в одной облачной сети. База данных не имеет публичного доступа.
Подключение к PostgreSQL осуществляется по TLS с проверкой сертификата.

### Сетевые адреса

| Сервер | Публичный IP | Внутренний IP |
|---|---|---|
| observability-app | 81.26.179.128 | 10.130.0.28 |
| observability-monitoring | 153.51.174.19 | 10.130.0.33 |

### Порты и сервисы

| Сервис | Сервер | Порт | Доступ |
|---|---|---:|---|
| SSH | Обе ВМ | 22 | IP администратора |
| Nginx | app | 80 | Публичный |
| Spring Boot | app | 8080 | Localhost |
| Actuator и Nginx stub_status | app | 9090 | С серверов приложения и мониторинга; Actuator защищён Basic Auth |
| Node Exporter | app | 9100 | Из внутренней сети мониторинга |
| Nginx Exporter | app | 9113 | Из внутренней сети мониторинга |
| PostgreSQL | observability-db | 6432 | С сервера приложения по внутренней сети |
| Prometheus | monitoring | 9090 | Публичный для проверки проекта |
| Grafana | monitoring | 3000 | Публичный для проверяющего |
| Loki | monitoring | 3100 | С сервера приложения по внутренней сети |
| Object Storage | Yandex Cloud | 443 | Исходящий HTTPS с сервера приложения |
| SMTP Mail.ru | Mail.ru | 465 | Исходящие уведомления с сервера мониторинга |

При создании групп безопасности разрешить SSH только с IP администратора,
HTTP к приложению, доступ к Prometheus и Grafana для проверки проекта.
Разрешить мониторингу входящий доступ к портам 9090, 9100 и 9113 на сервере приложения,
а приложению — к порту 3100 на сервере мониторинга и порту 6432 PostgreSQL.
Не открывать публичный доступ к внутренним портам.

После проверки проекта публичный доступ к Prometheus и Grafana следует ограничить.
Для постоянного внешнего доступа рекомендуется HTTPS.

### URL и канал оповещений

- Приложение: http://81.26.179.128
- REST API: http://81.26.179.128/api/bulletins
- [Prometheus](http://153.51.174.19:9090/graph)
- [Prometheus Targets](http://153.51.174.19:9090/targets)
- [Prometheus Alerts](http://153.51.174.19:9090/alerts)
- [Grafana](http://153.51.174.19:3000)
- Loki: http://10.130.0.33:3100 (внутренняя сеть)

Отдельный домен не используется. Канал оповещений — электронная почта
через `smtp.mail.ru:465`, contact point `Mail.ru Alerts`.

## Установка

### Требования

На управляющей машине необходимы Git, Ansible, Ansible Lint, Make, curl,
SSH-клиент и пароль Ansible Vault.

При установке в Ubuntu / WSL:

```bash
sudo apt update
sudo apt install git make curl openssh-client pipx
pipx ensurepath
```

После открытия нового терминала, если Ansible и линтер ещё не установлены:

```bash
pipx install ansible
pipx inject ansible ansible-lint --include-apps
```

### Подготовка SSH

Если SSH-ключ отсутствует, создать его:

```bash
ssh-keygen -t ed25519
```

Публичный ключ `~/.ssh/id_ed25519.pub` добавить при создании обеих виртуальных машин.
Запустить SSH Agent и добавить приватный ключ:

```bash
eval "$(ssh-agent -s)"
ssh-add ~/.ssh/id_ed25519
```

### Клонирование репозитория и установка зависимостей

Для самостоятельного развёртывания можно создать fork данного репозитория
и клонировать его. Для проверки текущего проекта:

```bash
git clone https://github.com/Kirill-Tkachev/devops-engineer-from-scratch-project-318.git
cd devops-engineer-from-scratch-project-318
make install
```

Для развёртывания используется готовый Docker-образ приложения.
Отдельная сборка приложения не требуется. Для изменения приложения можно
создать fork его исходного репозитория, собрать свой образ и указать его
в переменной `app_image`.

### Настройка переменных

- `ansible/inventory.ini` — публичные IP-адреса ВМ и SSH-пользователи.
- `ansible/group_vars/app/vars.yml` — внутренний IP, Docker-образ приложения,
  профиль, параметры PostgreSQL, Object Storage, Nginx и экспортеров.
- `ansible/group_vars/monitoring/vars.yml` — внутренний IP, порты и настройки
  Prometheus, Grafana, Loki и SMTP.

При самостоятельном развёртывании указать параметры созданных ресурсов в этих файлах.
При изменении публичных адресов или портов мониторинга также обновить
URL по умолчанию в Makefile или переопределить их при запуске smoke-тестов.

### Ansible Vault

Чувствительные данные хранятся в зашифрованных файлах.

`ansible/group_vars/app/vault.yml`:

| Переменная | Назначение |
|---|---|
| `vault_app_db_password` | Пароль PostgreSQL |
| `vault_app_s3_access_key` | Ключ доступа к Object Storage |
| `vault_app_s3_secret_key` | Секретный ключ Object Storage |
| `vault_metrics_password` | Пароль доступа к метрикам |

`ansible/group_vars/monitoring/vault.yml`:

| Переменная | Назначение |
|---|---|
| `vault_grafana_admin_password` | Пароль администратора Grafana |
| `vault_grafana_smtp_user` | Учётная запись SMTP |
| `vault_grafana_smtp_password` | Пароль приложения Mail.ru |

Если известен пароль существующего Vault:

```bash
ansible-vault edit ansible/group_vars/app/vault.yml
ansible-vault edit ansible/group_vars/monitoring/vault.yml
```

Для собственной инфраструктуры без доступа к существующему Vault
в своей копии репозитория переместить старые зашифрованные файлы за пределы
рабочего дерева и создать новые с теми же именами переменных:

```bash
ansible-vault create ansible/group_vars/app/vault.yml
ansible-vault create ansible/group_vars/monitoring/vault.yml
```

Использовать один пароль Vault для обоих файлов. Не сохранять в репозитории
незашифрованные секреты и пароль Vault.

### Переменные окружения приложения

Переменные передаются в Docker-контейнер через `ansible/playbooks/deploy.yml`.

| Переменная | Назначение |
|---|---|
| `SPRING_PROFILES_ACTIVE` | Профиль приложения |
| `SPRING_DATASOURCE_URL` | URL подключения к PostgreSQL |
| `SPRING_DATASOURCE_USERNAME` | Пользователь PostgreSQL |
| `SPRING_DATASOURCE_PASSWORD` | Пароль PostgreSQL |
| `STORAGE_S3_BUCKET` | Название бакета |
| `STORAGE_S3_REGION` | Регион Object Storage |
| `STORAGE_S3_ENDPOINT` | Адрес Object Storage |
| `STORAGE_S3_ACCESSKEY` | Ключ доступа |
| `STORAGE_S3_SECRETKEY` | Секретный ключ |

Настройки администратора Grafana и SMTP передаются через переменные окружения
контейнера Grafana. Значения определяются в переменных Ansible и Vault.

## Использование

Последовательность развёртывания:

```bash
make monitoring
make prepare
make deploy
```

- `make monitoring` — подготовка ВМ мониторинга и развёртывание Prometheus, Grafana и Loki.
- `make prepare` — подготовка ВМ приложения: Docker, Nginx, экспортеры и Promtail.
- `make deploy` — запуск приложения.

При выполнении плейбуков необходимо ввести пароль Ansible Vault.

### Автоматические проверки

| Команда | Назначение |
|---|---|
| `make lint` | Проверка Ansible-кода |
| `make smoke` | Проверка доступности ВМ и сервисов |
| `make test` | Запуск lint и smoke-тестов |

```bash
make test
```

Smoke-тесты проверяют SSH-доступ к обеим ВМ, HTTP-доступность frontend,
REST API, Prometheus и Grafana. Ansible Lint проходит профиль production
без ошибок и предупреждений. Из проверки исключены зашифрованные файлы
Vault и конфигурация Grafana Provisioning (это не Ansible-код).

### Ручная проверка

- Открыть приложение и убедиться, что объявления и изображения загружаются.
- В Prometheus Targets проверить статус UP у всех трёх источников метрик.
- В Grafana проверить дашборды Infrastructure, Application, Status Page и Logs,
  а также состояние правил алертинга.

Проверки доступности сервисов, метрик и логов выполнены успешно.
Команды для проверки Loki и ручного вызова алерта приведены ниже.

### Идемпотентность

При повторном выполнении плейбуков получены результаты:

| Плейбук | changed | unreachable | failed |
|---|---:|---:|---:|
| `make prepare` | 0 | 0 | 0 |
| `make deploy` | 0 | 0 | 0 |
| `make monitoring` | 0 | 0 | 0 |

## Системные метрики (Node Exporter)

Node Exporter устанавливается готовой Ansible-ролью
`prometheus.prometheus.node_exporter` из коллекции `prometheus.prometheus`.

Эндпоинт метрик: `http://10.130.0.28:9100/metrics`.

| Категория | Метрика | Назначение |
|---|---|---|
| CPU | `node_cpu_seconds_total` | Время работы CPU по режимам |
| Нагрузка | `node_load1` | Средняя нагрузка за 1 минуту |
| Память | `node_memory_MemAvailable_bytes` | Доступная оперативная память |
| Память | `node_memory_MemTotal_bytes` | Общий объём оперативной памяти |
| Диски | `node_filesystem_avail_bytes` | Доступное место на файловой системе |
| Диски | `node_filesystem_size_bytes` | Общий размер файловой системы |
| Диски | `node_disk_read_bytes_total` | Объём прочитанных данных |
| Диски | `node_disk_written_bytes_total` | Объём записанных данных |
| Сеть | `node_network_receive_bytes_total` | Полученные байты |
| Сеть | `node_network_transmit_bytes_total` | Переданные байты |
| Процессы | `node_processes_state` | Количество процессов по состояниям |
| Службы | `node_systemd_unit_state` | Состояние служб systemd |

### Проверка системных метрик

```bash
ssh tkachev@81.26.179.128 'curl -fsS http://10.130.0.28:9100/metrics'
```

Node Exporter прослушивает внутренний IP виртуальной машины.
Публичный доступ к порту 9100 закрыт.

## Метрики приложения (Spring Boot Actuator)

| Метрика | Назначение |
|---|---|
| `process_uptime_seconds` | Время работы приложения |
| `process_cpu_usage` | Использование CPU процессом приложения |
| `jvm_memory_used_bytes` | Используемая память JVM |
| `jvm_threads_live_threads` | Количество живых потоков JVM |
| `http_server_requests_seconds_count` | Количество HTTP-запросов |
| `http_server_requests_seconds_sum` | Суммарная продолжительность запросов |
| `http_server_requests_seconds_bucket` | Распределение запросов по времени ответа |

## Reverse proxy и проверка приложения

Nginx принимает публичные HTTP-запросы на порту 80 и проксирует
их приложению на `127.0.0.1:8080`. Actuator доступен из внутренней сети
по порту 9090 с Basic Auth. Имя пользователя задано в переменных Ansible,
пароль хранится в Vault.

Проверка состояния приложения и метрик:

```bash
ssh -t tkachev@81.26.179.128 'curl -fsS -u monitoring http://10.130.0.28:9090/actuator/health'
ssh -t tkachev@81.26.179.128 'curl -fsS -u monitoring http://10.130.0.28:9090/actuator/prometheus'
```

HTTP-доступность frontend и REST API проверяется командой `make smoke`.

## Структура проекта

```text
ansible/
├── group_vars/
│   ├── app/
│   │   ├── vars.yml
│   │   └── vault.yml
│   └── monitoring/
│       ├── vars.yml
│       └── vault.yml
├── playbooks/
│   ├── files/
│   │   └── nginx-error-json.conf
│   ├── prepare.yml
│   ├── deploy.yml
│   └── monitoring.yml
├── roles/
│   ├── grafana/
│   ├── loki/
│   ├── prometheus/
│   ├── nginx_exporter/
│   └── promtail/
├── ansible.cfg
└── inventory.ini
assets/
├── grafana-alert-email.png
├── grafana-alert-firing.png
├── grafana-application.png
├── grafana-infrastructure.png
└── grafana-logs.png
.ansible-lint
.gitignore
Makefile
README.md
requirements.yml
```

## Мониторинг (Prometheus)

Prometheus развёрнут на отдельной виртуальной машине
в Yandex Cloud с помощью Docker и Ansible.

### Источники метрик

| Job | Endpoint |
|---|---|
| node_exporter | 10.130.0.28:9100/metrics |
| bulletins | 10.130.0.28:9090/actuator/prometheus |
| nginx | 10.130.0.28:9113/metrics |

Метрики собираются по внутренней сети каждые 15 секунд.
Доступ к метрикам приложения защищён Basic Auth.
Пароль хранится в Ansible Vault.

### Проверка работоспособности

В интерфейсе Prometheus выполнить запрос:

```promql
up
```

Ожидаемый результат — значение 1 для всех трёх источников.

### Хранение данных

- Конфигурация: `/opt/prometheus/config`.
- Метрики: Docker volume `prometheus-data`.
- Docker-сеть: `monitoring`.

### Правила алертинга

Правило `TargetDown` переходит в состояние Firing,
если условие `up == 0` сохраняется в течение одной минуты.

## Визуализация метрик (Grafana)

Grafana развёрнута на сервере `observability-monitoring`
в отдельном Docker-контейнере с помощью Ansible-роли `grafana`.

### Управление конфигурацией

Источники данных, дашборды, contact points и alert rules
автоматически загружаются с помощью Grafana Provisioning.

Для обновления дашбордов необходимо изменить соответствующие
JSON-файлы в `ansible/roles/grafana/files/dashboards/`
и повторно выполнить `make monitoring`.

### Веб-интерфейс

Логин для проверяющего в текущем развёртывании: `reviewer`, роль: `Viewer`.
Пароль передаётся отдельно. При самостоятельном развёртывании создать
своего пользователя с ролью Viewer в интерфейсе Grafana.

### Источники данных

| Datasource | URL | Назначение |
|---|---|---|
| Prometheus | http://prometheus:9090 | Метрики |
| Loki | http://loki:3100 | Логи |

Prometheus используется как источник данных по умолчанию.
Loki используется для централизованного сбора и анализа логов.

### Дашборд Infrastructure

Мониторинг системных ресурсов сервера приложения:

- CPU Usage — использование процессора.
- CPU Load — средняя системная нагрузка.
- RAM Usage — использование оперативной памяти.
- Disk Usage — заполненность файловой системы.
- Disk I/O — скорость чтения и записи на диск.
- Network Traffic — входящий и исходящий сетевой трафик.
- Nginx Request Rate — количество HTTP-запросов в секунду.
- Nginx Connections — активные соединения и их состояния.
- Nginx Status — доступность Nginx.

![Infrastructure dashboard](assets/grafana-infrastructure.png)

### Дашборд Application

Мониторинг приложения на основе метрик Spring Boot Actuator:

- HTTP Request Rate — количество запросов в секунду.
- HTTP Status Codes — распределение запросов по кодам ответа.
- HTTP Latency — перцентили времени ответа p50, p95 и p99.
- JVM Memory — использование памяти JVM.
- Process CPU Usage — использование CPU процессом приложения.
- Application Uptime — время работы приложения.
- HTTP 5xx Errors — количество серверных ошибок за последние 5 минут.

![Application dashboard](assets/grafana-application.png)

### Дашборд Status Page

Отображает текущее состояние сервисов:

- Application Status — доступность приложения.
- Node Exporter Status — доступность Node Exporter.
- Active Alerts — активные алерты Grafana.
- Metrics Missing — количество источников, метрики которых
  отсутствуют в течение 3 минут.

### Хранение данных и конфигурации

- Данные Grafana: Docker volume `grafana-data`.
- Конфигурация provisioning: `/opt/grafana/provisioning`.
- JSON-файлы дашбордов: `/opt/grafana/dashboards`.
- Docker-сеть: `monitoring`.

## Алертинг в Grafana

### Правила алертинга

| Alert rule | Условие | Длительность | Severity |
|---|---|---|---|
| ApplicationDown | Приложение недоступно | 1 мин | critical |
| HighHTTP5xx | 5 и более ошибок 5xx за последние 5 минут | 1 мин | critical |
| HighCPU | Использование CPU выше 80% | 5 мин | warning |
| HighRAM | Использование RAM выше 80% | 5 мин | warning |
| HighDiskUsage | Заполнение корневой файловой системы выше 85% | 5 мин | warning |
| HighLatency | p95 времени HTTP-ответа выше 500 мс | 5 мин | warning |
| MetricsMissing | Отсутствие метрик приложения или Node Exporter | 3 мин | critical |

Правила проверяются каждую минуту и содержат лейблы
`service` и `severity`, описание проблемы и привязку
к соответствующим панелям дашбордов.

Ошибки HTTP 5xx рассчитываются по метрике приложения
`http_server_requests_seconds_count`.

### Настройка уведомлений

1. Создать пароль приложения в настройках безопасности Mail.ru
   с разрешением на отправку писем.
2. Указать учётную запись SMTP и пароль приложения в переменных
   `vault_grafana_smtp_user` и `vault_grafana_smtp_password`.
3. При самостоятельном развёртывании указать адрес получателя
   в файле `ansible/roles/grafana/files/provisioning/alerting/contact-points.yml`.
4. Выполнить `make monitoring`.

### Управление конфигурацией

- `ansible/roles/grafana/files/provisioning/alerting/contact-points.yml` — конфигурация канала уведомлений.
- `ansible/roles/grafana/templates/alert-rules.yml.j2` — шаблон правил алертинга.
- `grafana_alert_thresholds` в `ansible/group_vars/monitoring/vars.yml` — пороги срабатывания алертов.

Конфигурация синхронизируется командой `make monitoring`
вместе с дашбордами.

### Проверка алертинга

В веб-интерфейсе Grafana:

- Alerting → Alert rules → Monitoring — правила алертинга.
- Alerting → Notification configuration → Contact points —
  канал уведомлений.
- Dashboards → Status Page — состояние сервисов.

Для проверки реального срабатывания алерта в учебной инфраструктуре
можно временно остановить контейнер приложения (требуется SSH-доступ;
приложение будет недоступно до его повторного запуска):

```bash
ssh tkachev@81.26.179.128 'sudo docker stop bulletins'
```

Правило ApplicationDown перейдёт в состояние Pending,
а затем в Firing. На электронную почту будет отправлено
уведомление.

При отсутствии метрик в течение 3 минут также сработает
правило MetricsMissing.

После проверки необходимо восстановить работу приложения:

```bash
ssh tkachev@81.26.179.128 'sudo docker start bulletins'
```

После восстановления сбора метрик правила возвращаются
в состояние Normal.

### Демонстрация срабатывания

Срабатывание правила ApplicationDown:

![ApplicationDown alert](assets/grafana-alert-firing.png)

Полученное уведомление:

![Email notification](assets/grafana-alert-email.png)

## Nginx Prometheus Exporter

Экспортер развёртывается на сервере приложения в Docker-контейнере
с помощью Ansible-роли `nginx_exporter`.

Версия Docker-образа задаётся в переменных Ansible.
Автоматический перезапуск обеспечивается политикой `unless-stopped`.

### Источники метрик

- Nginx stub_status: `http://10.130.0.28:9090/stub_status`.
- Nginx Exporter: `http://10.130.0.28:9113/metrics`.

Доступ к stub_status разрешён только серверу приложения
и серверу мониторинга по внутренним IP-адресам.

Доступ к порту 9113 разрешён только группе безопасности
`observability-monitoring-sg`. Публичный доступ закрыт.

| Метрика | Назначение |
|---|---|
| `nginx_http_requests_total` | Общее количество HTTP-запросов |
| `nginx_connections_active` | Активные соединения |
| `nginx_connections_reading` | Чтение запросов |
| `nginx_connections_writing` | Отправка ответов |
| `nginx_connections_waiting` | Ожидание запросов |
| `nginx_up` | Доступность Nginx для экспортера |

### Проверка

Проверка stub_status с сервера мониторинга:

```bash
ssh tkachev@153.51.174.19 'curl -fsS http://10.130.0.28:9090/stub_status'
```

Проверка метрик экспортера:

```bash
ssh tkachev@153.51.174.19 'curl -fsS http://10.130.0.28:9113/metrics'
```

Проверка конфигурации Prometheus:

```bash
ssh tkachev@153.51.174.19 'sudo docker exec prometheus promtool check config /etc/prometheus/prometheus.yml'
```

В Prometheus источник `nginx` должен иметь статус UP.

### Визуализация

[Дашборд Infrastructure](http://153.51.174.19:3000/d/addv2qh/infrastructure)

RPS рассчитывается с помощью запроса:

```promql
rate(nginx_http_requests_total{job="nginx"}[1m])
```

Метрики Nginx не содержат разбивки по кодам HTTP-ответов
и времени обработки запросов. Эти показатели отображаются
на дашборде Application на основе метрик Spring Boot Actuator.

## Централизованное логирование (Promtail + Loki)

Promtail развёртывается на сервере приложения с помощью
Ansible-роли `promtail`, Loki — на сервере мониторинга
с помощью роли `loki`.

Оба компонента работают в Docker-контейнерах с политикой
перезапуска `unless-stopped`.

Конфигурации шаблонизируются через Ansible.
Данные Loki хранятся в Docker volume `loki-data`,
позиции чтения логов Promtail — в `promtail-data`.

### Источники логов

| Job | Источник |
|---|---|
| `bulletins` | JSON-логи контейнера приложения |
| `nginx_access` | `/var/log/nginx/access.log` |
| `nginx_error` | `/var/log/nginx/error.json` |

Для фильтрации используются лейблы `job`, `env`, `app`, `host`.

Loki доступен по внутреннему адресу `10.130.0.33:3100`.
Входящий трафик на порт 3100 разрешён группе безопасности
`observability-app-sg`. Публичный доступ закрыт.

### Локальная диагностика

Логи приложения и access-логи Nginx записываются в JSON.
Текстовые error-логи Nginx преобразуются в JSON через rsyslog.

```bash
ssh tkachev@81.26.179.128 'sudo docker logs --tail 20 bulletins'
ssh tkachev@81.26.179.128 'sudo tail -n 5 /var/log/nginx/access.log'
ssh tkachev@81.26.179.128 'sudo tail -n 5 /var/log/nginx/error.json'
```

### Проверка

Проверка готовности Loki с сервера приложения:

```bash
ssh tkachev@81.26.179.128 'curl -fsS http://10.130.0.33:3100/ready'
```

Проверка источников логов:

```bash
ssh tkachev@81.26.179.128 'curl -fsS http://10.130.0.33:3100/loki/api/v1/label/job/values'
```

Для end-to-end проверки выполняется тестовый HTTP-запрос:

```bash
curl -sS -o /dev/null -w 'HTTP %{http_code}\n' \
  http://81.26.179.128/hexlet-loki-test-$(date +%s)
```

Ожидается HTTP 404 для тестового URI. Найти соответствующую запись в Grafana Explore:

```logql
{job="nginx_access"} |= "hexlet-loki-test-"
```

### Визуализация

[Дашборд Logs](http://153.51.174.19:3000/d/ad98n8h/logs)

- Nginx HTTP 5xx — количество серверных ошибок за 5 минут.
- Nginx Request Latency (p95) — 95-й перцентиль времени обработки
  HTTP-запросов на основе access-логов Nginx.
- Request Logs by URI — поиск HTTP-запросов по URI, например `/api/bulletins/8`.

![Grafana Logs](assets/grafana-logs.png)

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

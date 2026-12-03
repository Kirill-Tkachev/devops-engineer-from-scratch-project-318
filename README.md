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

Адрес приложения: http://81.26.179.128

Исходный код приложения:
https://github.com/Kirill-Tkachev/project-devops-deploy

Docker-образ: `tkachevkirill/ads-board`

Версия образа фиксируется тегом Git-коммита в переменных Ansible.

## Инфраструктура

- Виртуальная машина `observability-app`.
- Виртуальная машина `observability-monitoring`.
- Кластер PostgreSQL `observability-db`.
- Бакет `hexlet-bulletins-observability-tkachev`.

Виртуальные машины и PostgreSQL находятся в одной облачной сети.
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

- Адреса серверов и SSH-пользователи указаны в `ansible/inventory.ini`.
- Переменные приложения находятся в `ansible/group_vars/app/vars.yml`.
- Переменные мониторинга находятся в `ansible/group_vars/monitoring/vars.yml`.
- Пароли приложения и ключи доступа зашифрованы в `ansible/group_vars/app/vault.yml`.
- Пароль администратора Grafana и учётные данные SMTP
  зашифрованы в `ansible/group_vars/monitoring/vault.yml`.

При изменении публичного IP виртуальной машины необходимо
обновить Inventory.

## Использование

```bash
make monitoring
make prepare
make deploy
```

При выполнении плейбуков необходимо ввести пароль Ansible Vault.

## Системные метрики (Node Exporter)

Node Exporter устанавливается собственной Ansible-ролью
`ansible/roles/node_exporter`.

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

## Reverse proxy и доступ к метрикам

Nginx принимает HTTP-запросы на порту 80 и передаёт
их приложению на 127.0.0.1:8080.

| Сервис | Адрес | Доступ |
|---|---|---|
| Приложение | http://81.26.179.128 | Публичный |
| Node Exporter | http://10.130.0.28:9100/metrics | Внутренняя сеть |
| Actuator Health | http://10.130.0.28:9090/actuator/health | Basic Auth |
| Actuator Prometheus | http://10.130.0.28:9090/actuator/prometheus | Basic Auth |

Имя пользователя мониторинга хранится в vars.yml,
пароль зашифрован с помощью Ansible Vault.

В группе безопасности сервера приложения отсутствуют
публичные разрешающие правила для портов 9090, 9100 и 9113.
Доступ к этим портам разрешён с сервера мониторинга.

## Проверка приложения

Проверка HTTP-доступности:

```bash
curl -I http://81.26.179.128
```

Проверка состояния приложения:

```bash
ssh -t tkachev@81.26.179.128 'curl -fsS -u monitoring http://10.130.0.28:9090/actuator/health'
```

Проверка метрик приложения:

```bash
ssh -t tkachev@81.26.179.128 'curl -fsS -u monitoring http://10.130.0.28:9090/actuator/prometheus'
```

## Логирование

| Журнал | Формат |
|---|---|
| /var/log/nginx/access.log | JSON |
| /var/log/nginx/error.log | Текстовый |
| /var/log/nginx/error.json | JSON через rsyslog |
| Docker logs bulletins | JSON |

Просмотр HTTP-запросов:

```bash
ssh tkachev@81.26.179.128 'sudo tail -n 5 /var/log/nginx/access.log'
```

Просмотр ошибок Nginx:

```bash
ssh tkachev@81.26.179.128 'sudo tail -n 5 /var/log/nginx/error.json'
```

Просмотр логов приложения:

```bash
ssh tkachev@81.26.179.128 'sudo docker logs --tail 20 bulletins'
```

## Структура проекта

```text
ansible/
├── files/
│   └── nginx-error-json.conf
├── group_vars/
│   ├── app/
│   │   ├── vars.yml
│   │   └── vault.yml
│   └── monitoring/
│       ├── vars.yml
│       └── vault.yml
├── roles/
│   ├── monitoring/
│   │   ├── files/
│   │   │   ├── alert.rules.yml
│   │   │   └── grafana/
│   │   │       ├── dashboards/
│   │   │       │   ├── application.json
│   │   │       │   ├── infrastructure.json
│   │   │       │   ├── logs.json
│   │   │       │   └── status-page.json
│   │   │       └── provisioning/
│   │   │           ├── alerting/
│   │   │           │   ├── alert-rules.yml
│   │   │           │   └── contact-points.yml
│   │   │           ├── dashboards/
│   │   │           │   └── dashboards.yml
│   │   │           └── datasources/
│   │   │               └── datasources.yml
│   │   ├── handlers/
│   │   │   └── main.yml
│   │   ├── tasks/
│   │   │   ├── main.yml
│   │   │   ├── prometheus.yml
│   │   │   ├── loki.yml
│   │   │   └── grafana.yml
│   │   └── templates/
│   │       ├── prometheus.yml.j2
│   │       └── loki.yml.j2
│   ├── nginx_exporter/
│   │   └── tasks/
│   │       └── main.yml
│   ├── node_exporter/
│   │   ├── tasks/
│   │   │   └── main.yml
│   │   └── handlers/
│   │       └── main.yml
│   └── promtail/
│       ├── handlers/
│       │   └── main.yml
│       ├── tasks/
│       │   └── main.yml
│       └── templates/
│           └── promtail.yml.j2
├── inventory.ini
├── requirements.yml
├── prepare.yml
├── deploy.yml
└── monitoring.yml
assets/
├── grafana-alert-email.png
├── grafana-alert-firing.png
├── grafana-application.png
├── grafana-infrastructure.png
└── grafana-logs.png
Makefile
README.md
```

## Мониторинг (Prometheus)

Prometheus развёрнут на отдельной виртуальной машине
в Yandex Cloud с помощью Docker и Ansible.

### Веб-интерфейс

- [Prometheus](http://153.51.174.19:9090/graph)
- [Targets](http://153.51.174.19:9090/targets)
- [Alerts](http://153.51.174.19:9090/alerts)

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

### Идемпотентность

Повторное выполнение `make monitoring` не изменяет
состояние настроенной инфраструктуры:

```text
changed=0 unreachable=0 failed=0
```

### Безопасность

Доступ к SSH ограничен IP-адресом администратора.
Порт 9090 временно открыт для проверки учебного проекта.
После проверки публичный доступ необходимо ограничить.


## Визуализация метрик (Grafana)

Grafana развёрнута на сервере `observability-monitoring`
в отдельном Docker-контейнере с помощью Ansible-роли `monitoring`.

### Управление конфигурацией

Источники данных, дашборды, contact points и alert rules
автоматически загружаются с помощью Grafana Provisioning.

Для обновления дашбордов необходимо изменить соответствующие
JSON-файлы в `ansible/roles/monitoring/files/grafana/dashboards/`
и повторно выполнить `make monitoring`.

### Веб-интерфейс

- [Grafana](http://153.51.174.19:3000)
- Логин для проверяющего: `reviewer`
- Роль: `Viewer`

Пароль передаётся отдельно и не хранится в открытом виде
в репозитории.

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

### Безопасность

Порт 3000 временно открыт для проверки учебного проекта.
После проверки публичный доступ необходимо ограничить.
Для постоянного внешнего доступа рекомендуется использовать HTTPS.


## Алертинг в Grafana

Уведомления о критичных событиях отправляются по электронной
почте через SMTP Mail.ru.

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

Contact point: `Mail.ru Alerts`.

Для отправки уведомлений используется SMTP-сервер
`smtp.mail.ru:465`.

1. Создать пароль приложения в настройках безопасности Mail.ru
   с разрешением на отправку писем.
2. Открыть зашифрованный файл:

   ```bash
   ansible-vault edit ansible/group_vars/monitoring/vault.yml
   ```

3. Указать адрес электронной почты в переменной
   `vault_grafana_smtp_user` и пароль приложения
   в переменной `vault_grafana_smtp_password`.
4. Выполнить развёртывание:

   ```bash
   make monitoring
   ```

Учётные данные SMTP передаются в контейнер Grafana
через переменные окружения.

### Управление конфигурацией

Contact point и правила алертинга хранятся в директории
`ansible/roles/monitoring/files/grafana/provisioning/alerting/`:

- `contact-points.yml` — конфигурация канала уведомлений.
- `alert-rules.yml` — правила алертинга.

Конфигурация синхронизируется командой `make monitoring`
вместе с дашбордами.

### Проверка алертинга

В веб-интерфейсе Grafana:

- Alerting → Alert rules → Monitoring — правила алертинга.
- Alerting → Notification configuration → Contact points —
  канал уведомлений.
- Dashboards → Status Page — состояние сервисов.

Для проверки реального срабатывания алерта необходимо
временно остановить контейнер приложения (требуется SSH-доступ):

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
с помощью роли `monitoring`.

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

Поиск тестовой записи в Grafana Explore:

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
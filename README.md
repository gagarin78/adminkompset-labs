# Администрирование компьютерных сетей

Лабораторные работы по дисциплине. В папке каждой работы находятся отчёт, файлы стенда и скриншоты.

## Содержание

| № | Лабораторная работа | Стек | Эксперимент | Отчёт и файлы |
| --- | --- | --- | --- | --- |
| 1 | HA Postgres Cluster (ЛР № 3 по методичке) | PostgreSQL 15, Patroni, ZooKeeper, HAProxy 3.0, Docker Compose | Проверка синхронной репликации, остановка лидера и автоматическая синхронизация после его возврата | [Отчёт PDF](<lab-1-ha-postgres/Отчёт — HA Postgres Cluster.pdf>) · [Файлы работы](lab-1-ha-postgres/) |
| 2 | Loki + Zabbix + Grafana (ЛР № 1 по методичке) | Nextcloud, Promtail, Loki, Zabbix 6.4, Grafana 11.6 | Сбор журналов, срабатывание и закрытие проблемы при обслуживании, два дашборда | [Отчёт PDF](<lab-2-loki-zabbix-grafana/Отчёт — Loki Zabbix Grafana.pdf>) · [Файлы работы](lab-2-loki-zabbix-grafana/) |
| 3 | Ansible + Caddy (ЛР № 2 по методичке) | Ansible Core, Caddy, Jinja2, Debian 12 | Вариант 2а. Плейбук для работы с файлом, собственная HTTPS-страница и расширенный Caddyfile | [Отчёт PDF](<lab-3-ansible-caddy/Отчёт — Ansible и Caddy.pdf>) · [Файлы работы](lab-3-ansible-caddy/) |

## HA Postgres Cluster

На MacBook проверены запись через HAProxy, отказ записи на реплике, автоматическое переключение и возврат бывшего лидера в кластер. Новый лидер ответил через HAProxy через **44,17 с** от начала `docker compose stop`. После запуска бывший лидер получил строку, записанную в его отсутствие, и вернулся к синхронной репликации за **3,98 с** от начала `docker compose start`.

- [Настройка, запуск и проверка стенда](lab-1-ha-postgres/README.md)
- [Отчёт Word](<lab-1-ha-postgres/Отчёт — HA Postgres Cluster.docx>)
- [Скриншоты эксперимента](lab-1-ha-postgres/screenshots/)

## Loki + Zabbix + Grafana

В Loki найдена контрольная запись из журнала Nextcloud. Zabbix подтвердил включение обслуживания через **9,47 с** и восстановление через **3,80 с** от начала соответствующих команд. В Grafana проверены цветной индикатор состояния и таблица журналов.

- [Настройка, запуск и проверка стенда](lab-2-loki-zabbix-grafana/README.md)
- [Отчёт Word](<lab-2-loki-zabbix-grafana/Отчёт — Loki Zabbix Grafana.docx>)
- [Скриншоты эксперимента](lab-2-loki-zabbix-grafana/screenshots/)

## Ansible + Caddy

Плейбук проверил создание, изменение и удаление файла. Роль развернула собственную страницу с HTTPS и JSON-журналом. Изменение заголовка применилось через `caddy reload` с тем же PID. Повторный запуск роли дал `changed=0` и `failed=0`.

- [Настройка, запуск и проверка стенда](lab-3-ansible-caddy/README.md)
- [Отчёт Word](<lab-3-ansible-caddy/Отчёт — Ansible и Caddy.docx>)
- [Скриншоты эксперимента](lab-3-ansible-caddy/screenshots/)

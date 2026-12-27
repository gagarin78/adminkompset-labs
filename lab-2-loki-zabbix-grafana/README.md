# Loki + Zabbix + Grafana

Вторая работа в комплекте. В методичке `lab_2.pdf` она обозначена как «ЛР 1. Loki + Zabbix + Grafana». Стенд запускает Nextcloud для проверки мониторинга и журналирования.

## Запуск

```bash
docker compose config --quiet
docker compose up -d
docker compose ps
python3 zabbix/setup.py
```

Compose использует отдельный проект `lab2-observability` и собственные тома. Nextcloud устанавливается автоматически с SQLite. Скрипт `zabbix/setup.py` импортирует шаблон `Nextcloud via HTTP`, создаёт или обновляет группу `Applications` и хост `nextcloud`. Grafana загружает источники, плагин и два дашборда из `grafana/provisioning/` и `grafana/dashboards/`.

| Сервис | Адрес с MacBook | Учебная учётная запись |
| --- | --- | --- |
| Nextcloud | <http://127.0.0.1:8081/> | `labadmin` / `lab-nextcloud-demo` |
| Zabbix | <http://127.0.0.1:8082/> | `Admin` / `zabbix` |
| Grafana | <http://127.0.0.1:3002/> | `labadmin` / `lab-grafana-demo` |
| Loki | <http://127.0.0.1:3100/ready> | Локальная точка проверки |
| Promtail | <http://127.0.0.1:9080/ready> | Локальная точка проверки |

## Что проверяется

### Журналирование

Nextcloud пишет JSON в `/var/www/html/data/nextcloud.log`. Promtail читает тот же том в режиме `ro`, добавляет метку `job=nextcloud_logs`, использует время события из JSON и отправляет записи в `http://loki:3100/loki/api/v1/push`. Grafana получает данные от Loki и выводит поля JSON в таблице.

Примеры запросов LogQL:

```logql
{job="nextcloud_logs"}
{job="nextcloud_logs"} |= "lab2-log-check"
sum(count_over_time({job="nextcloud_logs"} |= "lab2-log-check" [1h]))
```

### Мониторинг

Zabbix опрашивает `http://nextcloud/status.php` каждые 10 секунд. `nextcloud.ping` преобразует поле `maintenance` из JSON в `healthy` или `unhealthy`. Зависимый элемент `nextcloud.health` преобразует состояние в `1` или `0` для Grafana. Триггер открывает проблему при `unhealthy` и закрывает её при возврате `healthy`. Эта проверка ориентирована на режим обслуживания Nextcloud. Для событий полной сетевой недоступности нужен отдельный триггер.

```bash
curl -fsS http://127.0.0.1:8081/status.php
docker compose exec -T -u www-data nextcloud php occ maintenance:mode --on
# В Zabbix посмотреть Monitoring → Problems, в Grafana открыть индикатор Nextcloud.
docker compose exec -T -u www-data nextcloud php occ maintenance:mode --off
```

Папка `Nextcloud` в Grafana содержит два дашборда:

- [Мониторинг Zabbix](http://127.0.0.1:3002/d/nextcloud-zabbix/) — цветной индикатор и история значений 0/1.
- [Журналы Loki](http://127.0.0.1:3002/d/nextcloud-loki/) — таблица с временем, уровнем, приложением, методом, сообщением и путём запроса.

## Материалы

В итоговом опыте Zabbix открыл проблему № 26 через 9,47 с от начала включения режима обслуживания и подтвердил её закрытие через 3,80 с от начала выключения режима. Grafana показала переход `HEALTHY → MAINTENANCE → HEALTHY`. В Loki найдена одна запись с контрольным маркером за час.

- [Итоговый отчёт PDF](<Отчёт — Loki Zabbix Grafana.pdf>)
- [Редактируемый отчёт Word](<Отчёт — Loki Zabbix Grafana.docx>)
- [Скриншоты эксперимента](screenshots/)

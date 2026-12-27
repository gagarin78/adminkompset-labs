# Ansible + Caddy

Третья работа в комплекте. В `lab_3.pdf` она обозначена как «ЛР 2. Ansible + Caddy». Выполнен вариант **2а**. Ansible разворачивает собственную страницу, HTTP-заголовки, точку проверки `/healthz` и JSON-журнал доступа.

## Запуск стенда

```bash
docker compose config --quiet
docker compose up -d --build
docker compose exec -T debian ansible-inventory --graph
docker compose exec -T debian ansible my_servers -m ansible.builtin.ping
docker compose exec -T debian ansible-playbook file_lifecycle.yml
docker compose exec -T debian ansible-playbook caddy_deploy.yml
```

Ansible Core 2.19.4 установлен в виртуальное окружение Debian 12. Управляющий и целевой узел находятся в том же контейнере. `inventory/hosts.ini` использует `ansible_connection=local`. `file_lifecycle.yml` выделяет отдельный временный файл, проверяет исходный и изменённый текст и удаляет файл через `always`.

Роль `caddy_deploy` добавляет официальный APT-репозиторий Caddy с отдельным ключом `signed-by`. Плейбук устанавливает пакет, копирует `index.html`, формирует и проверяет `Caddyfile` по шаблону Jinja2. Supervisor запускает процесс от пользователя `caddy`. При изменении конфигурации Ansible вызывает `caddy reload` через handler. Для локального TLS Caddy использует собственный центр сертификации. Административный порт Caddy доступен внутри контейнера.

## Проверка с MacBook

HTTP на `http://localhost:8083/` перенаправляет на HTTPS `https://localhost:8443/`. Для проверки достаточно передать `curl` корневой сертификат стенда. Из контейнера копируется только открытый сертификат. Закрытые ключи остаются в томе Caddy.

```bash
mkdir -p certs
docker compose cp debian:/var/lib/caddy/.local/share/caddy/pki/authorities/local/root.crt certs/caddy-root.crt
curl -4 -fsSI http://localhost:8083/
curl -4 --cacert certs/caddy-root.crt -fsSI https://localhost:8443/
curl -4 --cacert certs/caddy-root.crt -fsS https://localhost:8443/healthz
docker compose exec -T debian tail -n 5 /var/log/caddy-lab/access.log
```

Для страницы и `/healthz` получен HTTP 200. Ответы содержат `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer` и `X-Lab-Deployment: ansible-caddy`. В журнале есть оба запроса и их коды ответа.

## Повторное применение конфигурации

```bash
docker compose exec -T debian ansible-playbook caddy_deploy.yml \
  -e caddy_referrer_policy=strict-origin-when-cross-origin
curl -4 --cacert certs/caddy-root.crt -fsSI https://localhost:8443/
docker compose exec -T debian ansible-playbook caddy_deploy.yml
docker compose exec -T debian ansible-playbook caddy_deploy.yml
```

При изменении переменной срабатывает handler, заголовок меняется, PID Caddy сохраняется. Обычный запуск возвращает исходное значение. Следующий запуск роли без правок показывает `changed=0` и `failed=0`.

## Материалы

- [Итоговый отчёт PDF](<Отчёт — Ansible и Caddy.pdf>)
- [Редактируемый отчёт Word](<Отчёт — Ansible и Caddy.docx>)
- [Скриншоты эксперимента](screenshots/)

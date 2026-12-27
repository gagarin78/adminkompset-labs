#!/usr/bin/env python3
import json
from pathlib import Path
import time
from urllib.error import URLError
from urllib.request import Request, urlopen

ZABBIX_API = 'http://127.0.0.1:8082/api_jsonrpc.php'
TEMPLATE = 'Nextcloud via HTTP'
HOST_GROUP = 'Applications'


class Zabbix:
    def __init__(self):
        self.token = None

    def call(self, method, params):
        payload = {'jsonrpc': '2.0', 'method': method, 'params': params, 'id': 1}
        if self.token:
            payload['auth'] = self.token
        request = Request(ZABBIX_API, json.dumps(payload).encode(),
                          {'Content-Type': 'application/json-rpc'})
        with urlopen(request, timeout=8) as response:
            result = json.load(response)
        if 'error' in result:
            raise RuntimeError(f'{method}: {result["error"]}')
        return result['result']

    def login(self):
        self.token = self.call('user.login', {'username': 'Admin', 'password': 'zabbix'})


def main():
    zabbix = Zabbix()
    deadline = time.monotonic() + 180
    while True:
        try:
            version = zabbix.call('apiinfo.version', [])
            zabbix.login()
            break
        except (URLError, RuntimeError, json.JSONDecodeError):
            if time.monotonic() >= deadline:
                raise
            time.sleep(3)

    print(f'Zabbix API: {version}')
    create_or_update = {'createMissing': True, 'updateExisting': True}
    rules = {key: create_or_update for key in ('templates', 'items', 'triggers')}
    rules['template_groups'] = {'createMissing': True}
    imported = zabbix.call('configuration.import', {
        'format': 'yaml', 'source': Path(__file__).with_name('nextcloud.yml').read_text(),
        'rules': rules,
    })
    print(f'Import template {TEMPLATE}: {imported}')

    template, = zabbix.call('template.get', {'filter': {'host': [TEMPLATE]}})
    groups = zabbix.call('hostgroup.get', {'filter': {'name': [HOST_GROUP]}})
    group_id = groups[0]['groupid'] if groups else zabbix.call('hostgroup.create', {
        'name': HOST_GROUP,
    })['groupids'][0]
    attrs = {'host': 'nextcloud', 'name': 'Nextcloud', 'groups': [{'groupid': group_id}],
             'templates': [{'templateid': template['templateid']}]}
    hosts = zabbix.call('host.get', {'filter': {'host': ['nextcloud']}})
    if hosts:
        zabbix.call('host.update', {**attrs, 'hostid': hosts[0]['hostid']})
    else:
        zabbix.call('host.create', attrs)
    print(f'Host: nextcloud, group: {HOST_GROUP}, template: {TEMPLATE}')


if __name__ == '__main__':
    main()

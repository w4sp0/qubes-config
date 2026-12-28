{#
SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{%- from "qvm/template.jinja" import load -%}

## The qube has no netvm here. The state 'firewall' connects it, after it has
## set the firewall rules.
{% load_yaml as defaults -%}
name: {{ slsdotpath }}
force: True
present:
- template: tpl-ssh
- label: purple
prefs:
- template: tpl-ssh
- label: purple
- netvm: ""
- default_dispvm: ""
- audiovm: ""
- vcpus: 1
- memory: 300
- maxmem: 500
- autostart: False
- include_in_backups: True
features:
- disable:
  - service.cups
  - service.cups-browsed
  - service.tinyproxy
- set:
  - menu-items: "qubes-run-terminal.desktop qubes-start.desktop"
{%- endload %}
{{ load(defaults) }}

{% from 'utils/macros/policy.sls' import policy_set with context -%}
{{ policy_set(sls_path, '45') }}

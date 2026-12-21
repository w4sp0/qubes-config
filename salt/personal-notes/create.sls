{#
SPDX-FileCopyrightText: 2026 w4sp0

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{%- from "qvm/template.jinja" import load -%}

include:
  - personal-dev.create

{% load_yaml as defaults -%}
name: {{ slsdotpath }}
force: True
require:
- sls: personal-dev.create
present:
- template: tpl-personal-dev
- label: blue
prefs:
- template: tpl-personal-dev
- label: blue
- netvm: ""
- audiovm: ""
- vcpus: 1
- memory: 400
- maxmem: 800
- autostart: False
- include_in_backups: True
features:
- enable:
  - service.qusal-proxy-client
- disable:
  - service.cups
  - service.cups-browsed
{%- endload %}
{{ load(defaults) }}

{% from 'utils/macros/policy.sls' import policy_set with context -%}
{{ policy_set(sls_path, '45') }}

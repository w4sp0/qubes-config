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
- template: tpl-browser
- label: yellow
prefs:
- template: tpl-browser
- netvm: ""
- vcpus: 4
- memory: 800
- maxmem: 4000
{%- endload %}
{{ load(defaults) }}

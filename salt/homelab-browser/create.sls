{#
SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{%- from "qvm/template.jinja" import load -%}

## The qubes have no netvm here. The state 'firewall' connects them, after it
## has set their firewall rules.
{% load_yaml as defaults -%}
name: dvm-{{ slsdotpath }}
force: True
present:
- template: tpl-browser
- label: red
prefs:
- template: tpl-browser
- label: red
- netvm: ""
- default_dispvm: ""
- audiovm: ""
- vcpus: 1
- memory: 300
- maxmem: 2000
- autostart: False
- template_for_dispvms: True
- include_in_backups: False
features:
- enable:
  - service.qubes-ctap-proxy
- disable:
  - appmenus-dispvm
  - service.cups
  - service.cups-browsed
  - service.tracker
  - service.evolution-data-server
- set:
  - menu-items: "qubes-run-terminal.desktop qubes-start.desktop"
{%- endload %}
{{ load(defaults) }}

{% load_yaml as defaults -%}
name: disp-{{ slsdotpath }}
force: True
require:
- qvm: dvm-{{ slsdotpath }}
present:
- template: dvm-{{ slsdotpath }}
- label: red
- class: DispVM
prefs:
- template: dvm-{{ slsdotpath }}
- label: red
- netvm: ""
- default_dispvm: ""
- audiovm: ""
- vcpus: 2
- memory: 400
- maxmem: 2000
- autostart: False
- include_in_backups: False
features:
- enable:
  - service.qubes-ctap-proxy
- disable:
  - appmenus-dispvm
  - service.cups
  - service.cups-browsed
  - service.tracker
  - service.evolution-data-server
- set:
  # editorconfig-checker-disable
  - menu-items: "qusal-mullvad-browser.desktop org.mozilla.firefox.desktop firefox.desktop firefox-esr.desktop chromium.desktop google-chrome.desktop qubes-run-terminal.desktop qubes-start.desktop" # noqa: 204
  # editorconfig-checker-enable
{%- endload %}
{{ load(defaults) }}

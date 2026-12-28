{#
SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{% if grains['nodename'] == 'dom0' %}

include:
  - {{ slsdotpath }}.create

## Without a pillar only DNS is allowed.
{% set rules = salt['pillar.get']('qusal:' ~ slsdotpath ~ ':firewall', []) -%}
{% set netvm = salt['pillar.get']('qusal:' ~ slsdotpath ~ ':netvm', 'sys-tailscale') -%}

## The state 'create' disconnects the qube, so it is offline while the rules
## change. If a command fails, it stays offline.
"{{ slsdotpath }}-firewall":
  cmd.run:
    - require:
      - sls: {{ slsdotpath }}.create
    - runas: root
    - name: |
        set -eu
        qvm-firewall {{ slsdotpath }} reset
        qvm-firewall {{ slsdotpath }} add accept specialtarget=dns
        qvm-firewall {{ slsdotpath }} add drop
        qvm-firewall {{ slsdotpath }} del --rule-no 0
{%- for rule in rules %}
        qvm-firewall {{ slsdotpath }} add --before {{ loop.index }} {{ rule }}
{%- endfor %}
        qvm-prefs {{ slsdotpath }} netvm {{ netvm }}

{% endif -%}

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

## The state 'create' disconnects the qubes, so they are offline while the
## rules change. If a command fails, they stay offline.
{% for qube in ['dvm-' ~ slsdotpath, 'disp-' ~ slsdotpath] %}
"{{ qube }}-firewall":
  cmd.run:
    - require:
      - sls: {{ slsdotpath }}.create
    - runas: root
    - name: |
        set -eu
        qvm-firewall {{ qube }} reset
        qvm-firewall {{ qube }} add accept specialtarget=dns
        qvm-firewall {{ qube }} add drop
        qvm-firewall {{ qube }} del --rule-no 0
{%- for rule in rules %}
        qvm-firewall {{ qube }} add --before {{ loop.index }} {{ rule }}
{%- endfor %}

"{{ qube }}-netvm":
  qvm.prefs:
    - require:
      - cmd: "{{ qube }}-firewall"
    - name: {{ qube }}
    - netvm: {{ netvm }}
{% endfor %}

{% endif -%}

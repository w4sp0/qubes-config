{#
SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{% if grains['nodename'] == 'dom0' %}

include:
  - {{ slsdotpath }}.create

{% set default_rules = [
  'accept proto=icmp',
  'accept proto=tcp dstports=443',
] -%}

{% for port in [22, 6443, 9000, 9001, 50000] -%}
{% set _ = default_rules.append('accept proto=tcp dsthost=10.0.0.0/24 dstports=' ~ port) -%}
{% endfor -%}
{% for port in [22, 6443, 8006, 50000] -%}
{% set _ = default_rules.append('accept proto=tcp dsthost=100.64.0.0/10 dstports=' ~ port) -%}
{% endfor -%}
{% set rules = salt['pillar.get']('qusal:' ~ slsdotpath ~ ':firewall', default_rules) -%}

"{{ slsdotpath }}-firewall":
  cmd.run:
    - require:
      - sls: {{ slsdotpath }}.create
    - runas: root
    - name: |
        set -eu
        qvm-firewall {{ slsdotpath }} reset
        qvm-firewall {{ slsdotpath }} add accept specialtarget=dns
{%- for rule in rules %}
        qvm-firewall {{ slsdotpath }} add {{ rule }}
{%- endfor %}
        qvm-firewall {{ slsdotpath }} add drop
        qvm-firewall {{ slsdotpath }} del --rule-no 0

{% endif -%}

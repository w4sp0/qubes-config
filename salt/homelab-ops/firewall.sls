{#
SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{% if grains['nodename'] == 'dom0' %}

include:
  - {{ slsdotpath }}.create

{% set endpoints = [
  {'hosts': ['10.0.0.0/24'], 'ports': [22, 6443, 9000, 9001, 50000]},
  {'hosts': ['100.111.118.45', '100.85.15.55', '100.124.199.103'],
   'ports': [8006, 22]},
] -%}

{% set default_rules = [
  'accept proto=icmp',
  'accept proto=tcp dstports=443',
] -%}
{% for endpoint in endpoints -%}
{% for host in endpoint['hosts'] -%}
{% for port in endpoint['ports'] -%}
{% set _ = default_rules.append('accept proto=tcp dsthost=' ~ host ~ ' dstports=' ~ port) -%}
{% endfor -%}
{% endfor -%}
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

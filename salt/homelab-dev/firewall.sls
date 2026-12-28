{#
SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{% if grains['nodename'] == 'dom0' %}

## HTTPS to public addresses only. The order matters: the private networks are
## dropped before HTTPS is allowed. DNS and the final drop are always set.
{% set default_rules = [
  'drop dsthost=10.0.0.0/8',
  'drop dsthost=172.16.0.0/12',
  'drop dsthost=192.168.0.0/16',
  'drop dsthost=169.254.0.0/16',
  'drop dsthost=100.64.0.0/10',
  'accept proto=tcp dstports=443',
] -%}
{% set rules = salt['pillar.get']('qusal:' ~ slsdotpath ~ ':firewall', default_rules) -%}

## The state 'create' is not included, as it also updates the base template.
## The qubes must exist.
{% for qube in ['dvm-' ~ slsdotpath, 'disp-' ~ slsdotpath] %}
"{{ qube }}-firewall":
  cmd.run:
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
{% endfor %}

{% endif -%}

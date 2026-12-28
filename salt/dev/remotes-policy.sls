{#
SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{% if grains['nodename'] == 'dom0' -%}

## Without remotes in the pillar, no policy is written.
{% if salt['pillar.get']('qusal:dev:remotes', {}) -%}
{% from 'utils/macros/policy.sls' import policy_set_full with context -%}
{{ policy_set_full('dev-remotes', '/etc/qubes/policy.d/45-dev-remotes.policy', 'salt://dev/files/admin/policy/remotes.policy') }}
{% else -%}
"{{ sls }}-no-remotes-in-pillar":
  test.nop
{% endif %}

{% endif -%}

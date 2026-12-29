{#
SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{% if grains['nodename'] == 'dom0' -%}

{% from 'utils/macros/policy.sls' import policy_set_full with context -%}
{{ policy_set_full('dev-devrun', '/etc/qubes/policy.d/45-dev-devrun.policy', 'salt://dev/files/admin/policy/devrun.policy') }}

{% endif -%}

{#
SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{% if grains['nodename'] != 'dom0' -%}

{% set remotes = salt['pillar.get']('qusal:dev:remotes:' ~ grains['nodename'], {}) -%}

{% if not remotes -%}
"{{ sls }}-no-remotes-in-pillar":
  test.nop
{% endif %}

{% for name, remote in remotes.items() %}
"{{ slsdotpath }}-remote-{{ name }}-ssh-config":
  file.managed:
    - name: /home/user/.ssh/config.d/{{ name }}.conf
    - source: salt://{{ slsdotpath }}/files/client/remote.conf
    - template: jinja
    - context:
        remote: {{ remote|json }}
    - user: user
    - group: user
    - mode: '0600'
    - dir_mode: '0700'
    - makedirs: True

{% if remote.get('host_key') -%}
"{{ slsdotpath }}-remote-{{ name }}-host-key":
  file.managed:
    - name: /home/user/.ssh/known_hosts.d/{{ remote['host'] }}.host
    - contents: "{{ remote['host'] }} {{ remote['host_key'] }}"
    - user: user
    - group: user
    - mode: '0600'
    - dir_mode: '0700'
    - makedirs: True
{% endif %}
{% endfor %}

{% endif -%}

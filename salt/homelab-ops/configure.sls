{#
SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{% if grains['nodename'] != 'dom0' -%}

{% set hosts = salt['pillar.get']('qusal:' ~ slsdotpath ~ ':hosts', {}) -%}
{% set agent = salt['pillar.get']('qusal:' ~ slsdotpath ~ ':agent', '') -%}

## The template provides the rest of the SSH configuration and the service.
## Without hosts or agent in the pillar, their configuration is removed.
{% if hosts -%}
"{{ slsdotpath }}-ssh-config":
  file.managed:
    - name: /home/user/.ssh/config.d/homelab.conf
    - source: salt://{{ slsdotpath }}/files/client/homelab.conf
    - template: jinja
    - context:
        agent: "{{ agent }}"
        hosts: {{ hosts|json }}
    - user: user
    - group: user
    - mode: '0600'
    - dir_mode: '0700'
    - makedirs: True
{% else -%}
"{{ slsdotpath }}-ssh-config-absent":
  file.absent:
    - name: /home/user/.ssh/config.d/homelab.conf
{% endif %}

{% for name, host in hosts.items() if host.get('host_key') %}
"{{ slsdotpath }}-host-key-{{ name }}":
  file.managed:
    - name: /home/user/.ssh/known_hosts.d/{{ name }}.host
    - contents: "{{ host.get('hostname', name) }} {{ host['host_key'] }}"
    - user: user
    - group: user
    - mode: '0600'
    - dir_mode: '0700'
    - makedirs: True
{% endfor %}

{% if agent -%}
"{{ slsdotpath }}-rc.local":
  file.managed:
    - name: /rw/config/rc.local.d/50-{{ slsdotpath }}.rc
    - source: salt://{{ slsdotpath }}/files/client/50-homelab-ops.rc
    - template: jinja
    - context:
        agent: "{{ agent }}"
    - user: root
    - group: root
    - mode: '0755'
    - makedirs: True

"{{ slsdotpath }}-ssh-agent-forwarder":
  service.running:
    - name: qusal-ssh-agent-forwarder@{{ agent }}.service
{% else -%}
"{{ slsdotpath }}-rc.local-absent":
  file.absent:
    - name: /rw/config/rc.local.d/50-{{ slsdotpath }}.rc
{% endif %}

{% endif -%}

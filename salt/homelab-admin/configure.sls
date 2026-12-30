{#
SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{% if grains['nodename'] != 'dom0' -%}

{% set hosts = salt['pillar.get']('qusal:' ~ slsdotpath ~ ':hosts', {}) -%}

include:
  - ssh.configure
  - dotfiles.copy-font
  - dotfiles.copy-sh
  - dotfiles.copy-tmux

"{{ slsdotpath }}-ssh-config":
  file.managed:
    - require:
      - sls: ssh.configure
    - name: /home/user/.ssh/config.d/homelab.conf
    - source: salt://{{ slsdotpath }}/files/client/homelab.conf
    - template: jinja
    - context:
        agent: {{ slsdotpath }}
        hosts: {{ hosts|json }}
    - user: user
    - group: user
    - mode: '0600'

{% for name, host in hosts.items() if host.get('host_key') %}
"{{ slsdotpath }}-host-key-{{ name }}":
  file.managed:
    - require:
      - sls: ssh.configure
    - name: /home/user/.ssh/known_hosts.d/{{ host.get('key_alias', name) }}.host
    - contents: "{{ host.get('key_alias', host['hostname']) }} {{ host['host_key'] }}"
    - user: user
    - group: user
    - mode: '0600'
{% endfor %}

"{{ slsdotpath }}-rc.local":
  file.managed:
    - name: /rw/config/rc.local.d/50-{{ slsdotpath }}.rc
    - source: salt://{{ slsdotpath }}/files/client/50-homelab-admin.rc
    - user: root
    - group: root
    - mode: '0755'
    - makedirs: True

"{{ slsdotpath }}-ssh-agent-forwarder":
  service.running:
    - name: qusal-ssh-agent-forwarder@{{ slsdotpath }}.service

{% endif -%}

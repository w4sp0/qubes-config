{#
SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{% if grains['nodename'] != 'dom0' -%}

include:
  - dev.configure-dvm

{% set modules = salt['pillar.get']('qusal:' ~ slsdotpath ~ ':modules', {}) -%}

## Each stack would download its own copy of the providers without a cache.
"{{ slsdotpath }}-plugin-cache":
  file.directory:
    - name: /home/user/.cache/tofu-plugins
    - user: user
    - group: user
    - mode: '0700'
    - makedirs: True

"{{ slsdotpath }}-tofurc":
  file.managed:
    - name: /home/user/.tofurc
    - contents: |
        plugin_cache_dir = "/home/user/.cache/tofu-plugins"
        disable_checkpoint = true
    - user: user
    - group: user
    - mode: '0600'

## Get private modules from sys-git, as there are no credentials here. The
## dotfiles include this file.
{% if modules.get('repos') and modules.get('prefixes') -%}
"{{ slsdotpath }}-private-modules":
  file.managed:
    - require:
      - sls: dev.configure-dvm
    - name: /home/user/.gitconfig.local
    - contents: |
        [url "qrexec://@default/"]
{%- for prefix in modules['prefixes'] %}
          insteadOf = {{ prefix }}
{%- endfor %}
    - user: user
    - group: user
    - mode: '0600'
{% else -%}
"{{ slsdotpath }}-private-modules-absent":
  file.absent:
    - name: /home/user/.gitconfig.local
{% endif %}

{% endif -%}

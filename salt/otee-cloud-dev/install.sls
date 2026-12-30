{#
SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{% if grains['nodename'] != 'dom0' -%}

{%- import slsdotpath ~ "/binaries.jinja" as binaries -%}
{%- from 'utils/macros/install-binary.sls' import install_binary_pin %}

include:
  - utils.tools.common.update
  - dev.install-common
  - dev.install-devrun
  - builder.install-target

"{{ slsdotpath }}-installed":
  pkg.installed:
    - require:
      - sls: utils.tools.common.update
    - install_recommends: False
    - skip_suggestions: True
    - setopt: "install_weak_deps=False"
    - pkgs:
      - opentofu
      - yamllint
      - codespell
      - jq
      - yq

{% for bin in binaries.pins %}
{{ install_binary_pin(bin) }}
{% endfor %}

{% endif -%}

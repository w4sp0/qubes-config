{#
SPDX-FileCopyrightText: 2023 - 2024 Benjamin Grande M. S. <ben.grande.b@gmail.com>
SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{% if grains['nodename'] != 'dom0' -%}
{%- import slsdotpath ~ "/binaries.jinja" as binaries -%}
{%- from 'utils/macros/install-binary.sls' import install_binary_pin %}

include:
  - dev.install-common
  - dev.install-devrun
  - dev.install-c-tools
  - dev.install-rust-tools
  - dev.install-go-tools
  - dev.install-python-tools
  - builder.install-target
  - docker.install

{% for bin in binaries.pins %}
{{ install_binary_pin(bin) }}
{% endfor %}
{% endif -%}

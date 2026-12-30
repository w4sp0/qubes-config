# SPDX-FileCopyrightText: 2023 - 2025 Benjamin Grande M. S. <ben.grande.b@gmail.com>
#
# SPDX-License-Identifier: AGPL-3.0-or-later

%define project         homelab-dev
%define license_csv     AGPL-3.0-or-later
## Reproducibility.
%define source_date_epoch_from_changelog 1
%define use_source_date_epoch_as_buildtime 1
%define clamp_mtime_to_source_date_epoch 1
## Changelog is trimmed according to current date, not last date from changelog.
%define _changelog_trimtime 0
%define _changelog_trimage 0
%global _buildhost %{name}
## Python bytecode interferes when updates occur and restart is not done.
%undefine __brp_python_bytecompile

Name:           qusal-homelab-dev
Version:        0.0.1
Release:        1%{?dist}
Summary:        Homelab development environment in Qubes OS
Group:          qusal
Packager:       %{?_packager}%{!?_packager:wassp <cyberwassp@gmail.com>}
Vendor:         wassp
License:        AGPL-3.0-or-later
URL:            https://github.com/w4sp0/qubes-config
BugURL:         https://github.com/w4sp0/qubes-config/issues
Source0:        %{name}-%{version}.tar.gz
BuildArch:      noarch

Requires:       qubes-mgmt-salt
Requires:       qubes-mgmt-salt-dom0
Requires:       qusal-builder
Requires:       qusal-dev
Requires:       qusal-sys-net
Requires:       qusal-utils


%description
Creates an app qube named "homelab-dev" to edit the homelab repository, and
a disposable "disp-homelab-dev" to validate it. Both use the template
"tpl-homelab-dev", which has the editor, shell and dotfiles of the
[dev](../dev/README.md) formula, the formatters `tofu fmt` and
`terragrunt hcl fmt`, the renderers `kubectl kustomize` and `helm`, the
validator kubeconform, and the linters yamllint, ShellCheck, hadolint,
codespell and gitlint, as well as uv and ruff for python.
A disposable of the [builder](../builder/README.md) formula downloads the
pinned releases of terragrunt and kubeconform, and the template installs
each binary only if its SHA-256 matches the pin in `binaries.jinja`.

The qube "homelab-dev" holds no credentials and has no netvm. It reaches
only sys-pgp, sys-git and sys-ssh-agent through Qrexec. Code that downloads
or runs less trusted content, such as `tofu init`, `helm template` or
`kubeconform`, runs in the disposable, whose firewall allows HTTPS to public
addresses only and drops private, link-local and tailnet ranges, so it
cannot reach the homelab management plane.

The cluster is operated from the [homelab-ops](../homelab-ops/README.md)
formula, the only one with cluster credentials. The hosts are administered
from [homelab-admin](../homelab-admin/README.md).

%prep
%setup -q

%build

%check

%pre

%install
rm -rf -- %{buildroot}
install -m 755 -d -- \
  %{buildroot}/srv/salt/qusal \
  %{buildroot}%{_docdir}/%{name} \
  %{buildroot}%{_defaultlicensedir}/%{name}

for license in $(printf '%s\n' "%{license_csv}" | tr "," " "); do
  license_dir="LICENSES"
  if test -d "salt/%{project}/LICENSES"; then
    license_dir="salt/%{project}/LICENSES"
  fi
  install -m 644 -- \
    "${license_dir}/${license}.txt" %{buildroot}%{_defaultlicensedir}/%{name}/
done

install -m 644 -- salt/%{project}/README.md %{buildroot}%{_docdir}/%{name}/
rm -rf -- \
  salt/%{project}/LICENSES \
  salt/%{project}/README.md \
  salt/%{project}/.*
cp -rv -- salt/%{project} %{buildroot}/srv/salt/qusal/%{name}

%post
if test "$1" = "1"; then
  ## Install
  qubesctl state.apply homelab-dev.create
  qubesctl --skip-dom0 --targets=tpl-homelab-dev state.apply homelab-dev.install
  qubesctl state.apply homelab-dev.install-binary
  qubesctl --skip-dom0 --targets=dvm-homelab-dev state.apply homelab-dev.configure-dvm
  qubesctl --skip-dom0 --targets=homelab-dev state.apply homelab-dev.configure
  qubesctl state.apply homelab-dev.firewall
  proxy_target="$(qusal-report-updatevm-origin)"
  if test -n "${proxy_target}"; then
    qubesctl --skip-dom0 --targets="${proxy_target}" state.apply sys-net.install-proxy
  fi
elif test "$1" = "2"; then
  ## Upgrade
  true
fi

%preun
if test "$1" = "0"; then
  ## Uninstall
  true
elif test "$1" = "1"; then
  ## Upgrade
  true
fi

%postun
if test "$1" = "0"; then
  ## Uninstall
  true
elif test "$1" = "1"; then
  ## Upgrade
  true
fi

%files
%defattr(-,root,root,-)
%license %{_defaultlicensedir}/%{name}/*
%doc %{_docdir}/%{name}/README.md
%dir /srv/salt/qusal/%{name}
/srv/salt/qusal/%{name}/*
%dnl TODO: missing '%ghost', files generated during %post, such as Qrexec policies.

%changelog
* Tue Dec 29 2026 wassp <cyberwassp@gmail.com> - 5a16635
- feat(dev): add devrun to the other dev qubes

* Mon Dec 28 2026 wassp <cyberswassp@gmail.com> - 7f82cf4
- feat(dev): manage git remotes from the pillar

* Mon Dec 28 2026 wassp <cyberswassp@gmail.com> - c99f3c3
- fix: fix homelab-dev documentation and firewall

* Mon Dec 28 2026 wassp <cyberswassp@gmail.com> - 97bb685
- fix: targed dom0 in homelab-ops firewall top

* Mon Dec 28 2026 wassp <cyberswassp@gmail.com> - dbea773
- docs: Update documentation

* Fri Nov 27 2026 wassp <cyberswassp@gmail.com> - 1e2f9b6
- chore(homelab-dev): update app resource file name

* Thu Nov 26 2026 wassp <cyberswassp@gmail.com> - 974f396
- feat: Add python uv and linting to homelab-dev

* Sun Nov 22 2026 wassp <cyberswassp@gmail.com> - 1af0264
- feat: Add initial formulas

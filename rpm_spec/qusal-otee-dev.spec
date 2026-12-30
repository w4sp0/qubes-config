# SPDX-FileCopyrightText: 2023 - 2025 Benjamin Grande M. S. <ben.grande.b@gmail.com>
#
# SPDX-License-Identifier: AGPL-3.0-or-later

%define project         otee-dev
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

Name:           qusal-otee-dev
Version:        0.0.1
Release:        1%{?dist}
Summary:        Development environment in Qubes OS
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
Requires:       qusal-docker
Requires:       qusal-sys-net
Requires:       qusal-utils


%description
Set up a development qube named "otee-dev", dedicated to contributing to OTee
AS repositories. As there is a very broad set of repositoris, only common
packages will be installed. The qube has no netvm but can reach remote servers
if the policy allows.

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
  qubesctl state.apply otee-dev.create
  qubesctl --skip-dom0 --targets=tpl-otee-dev state.apply otee-dev.install
  qubesctl --skip-dom0 --targets=dvm-otee-dev state.apply otee-dev.configure-dvm
  qubesctl --skip-dom0 --targets=otee-dev state.apply otee-dev.configure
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
* Tue Dec 29 2026 wassp <cyberwassp@gmail.com> - 133dc0b
- feat(otee-dev): add docker to disposables

* Tue Dec 29 2026 wassp <cyberwassp@gmail.com> - 3feede3
- feat(otee-dev): install uv from a pinned release

* Tue Dec 29 2026 wassp <cyberwassp@gmail.com> - 5a16635
- feat(dev): add devrun to the other dev qubes

* Sun Sep 27 2026 Radek Janik <cyberwassp@gmail.com> - 9d826a3
- feat(otee-dev): Replace otee-dev for current otee

* Sun Sep 27 2026 Radek Janik <cyberwassp@gmail.com> - b51e9d3
- feat(otee-dev): Add otee-dev states

* Thu Sep 10 2026 Radek Janik <cyberwassp@gmail.com> - d7ddf61
- feat(mail): split OAuth2 token handling into a mail-token qube

* Thu Oct 30 2025 wassp <cyberwassp@gmail.com> - 436369e
- feat: Update otee-dev resources

* Wed Oct 29 2025 wassp <cyberwassp@gmail.com> - c3263ec
- feat: Add otee-dev qube to states

* Fri Sep 12 2025 wassp <cyberwassp@gmail.com> - 90f64ed
- feat: Add rust tools to dev qube

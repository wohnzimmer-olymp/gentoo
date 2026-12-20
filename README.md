# Olymp Gentoo Overlay

Personal ebuild repository (overlay) for the Olymp smart-home project.

## Structure

```
gentoo/
├── metadata/
│   └── layout.conf        # Repo layout settings (thin-manifests, md5-cache)
├── metadata.xml           # Overlay maintainer information
├── profiles/
│   ├── repo.master        # Points to the base profile
│   ├── repo.params        # masters = gentoo repo
│   └── base/
│       ├── make.defaults  # Profile defaults
│       └── packages.use   # Global USE flags
├── eclass/                # Custom .eclass files
└── <category>/<package>/  # Ebuilds, e.g. net-misc/mosquitto/
    └── ...
```

## Adding an ebuild

```
gentoo/<category>/<package>/<version>/<package>-<version>.ebuild
```

Then bump the package with `repoman check` / `ebump` as usual.

## Using this overlay on a Gentoo host

With `eselect repository` (git-sync):

```sh
sudo eselect repository enable olymp
# or manually in /etc/portage/repos.conf/olymp.conf:
```

```ini
[olymp]
location = /var/db/repositories/olymp
sync-uri = https://github.com/wohnzimmer-olymp/gentoo.git
sync-repo-type = none
```

The repository at https://github.com/wohnzimmer-olymp/gentoo is kept in sync
automatically: the GitHub Action `.github/workflows/sync-gentoo.yml` in this
repository pushes every change below `gentoo/` to that repo.

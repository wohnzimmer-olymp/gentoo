# Olymp Gentoo Overlay

Personal ebuild repository (overlay) for the Olymp smart-home project.

The content of this folder is mirrored automatically to
[github.com/wohnzimmer-olymp/gentoo](https://github.com/wohnzimmer-olymp/gentoo)
by the GitHub Action `.github/workflows/sync-gentoo.yml` (triggered on every
push touching `gentoo/**` in the olymp repository).

## Structure

```
gentoo/
├── metadata/
│   └── layout.conf        # Repo layout settings (thin-manifests, md5-cache)
├── metadata.xml           # Overlay maintainer information
├── profiles/
│   ├── repo_name          # Repository name ("olymp")
│   ├── repo.master        # Points to the base profile
│   ├── repo.params        # masters = gentoo repo
│   └── base/
│       ├── make.defaults  # Profile defaults
│       └── packages.use   # Global USE flags
├── eclass/                # Custom .eclass files
└── <category>/<package>/  # Ebuilds, e.g. net-wireless/zigbee2mqtt/
    └── ...
```

## Adding this repository to a Gentoo host

### Option A — one command via `eselect repository` (recommended)

```sh
sudo emerge -av app-eselect/eselect-repository
sudo eselect repository add olymp git https://github.com/wohnzimmer-olymp/gentoo.git
sudo emaint sync -r olymp
```

`add` works for any unregistered (personal) git overlay. Note that
`eselect repository enable olymp` does **not** work here — `enable` only
knows repositories that are listed in the official repository mirror list.

`add` creates the equivalent of the manual entry shown under Option B.

### Option B — manual `repos.conf` entry

```ini
# /etc/portage/repos.conf/olymp.conf
[olymp]
location = /var/db/repos/olymp
sync-type = git
sync-uri = https://github.com/wohnzimmer-olymp/gentoo.git
auto-sync = yes
```

```sh
sudo mkdir -p /var/db/repos/olymp
sudo chown portage:portage /var/db/repos/olymp
sudo -u portage git clone https://github.com/wohnzimmer-olymp/gentoo /var/db/repos/olymp
```

Afterwards `emaint sync -r olymp` (or `emerge --sync`) keeps it current.

### Keywords

All ebuilds are masked by default (no stable keywords). On amd64/arm64
hosts nothing extra is needed beyond the arch keyword if your profile
already accepts the matching `~amd64`/`~arm64` (default in every modern
profile). Pin individual versions only if your profile accepts only `~x86`
or similar.

## Per-package special requirements

| Package | Needs | Why |
|---|---|---|
| `net-wireless/zigbee2mqtt` | `FEATURES="-network-sandbox"` (package.env) | Build resolves the whole pnpm dependency tree (incl. `zigbee-herdsman`, `zigbee2mqtt-frontend`) online, directly from the GitHub sources. |
| | nodejs restricted to `^22.2 \|\| ^24 \|\| <=26.2` (as upstream's package.json engines) | The tree currently also offers nodejs 26.13.x, which is outside that range — emerge will therefore keep/replace nodejs with a 24.x for this package. The build fetches the lockfile-pinned `pnpm` (currently 11.26.0) via npm at compile time (Gentoo's nodejs strips corepack). |
| | service user/group | `acct-user/zigbee2mqtt` + `acct-group/zigbee2mqtt` are created by this overlay (no upstream Gentoo package provides them). |
| `acct-user/zigbee2mqtt`, `acct-group/zigbee2mqtt` | nothing extra | Standard `acct-*` eclasses; omit `LICENSE` like upstream acct ebuilds (Public-Domain is rejected by the default `ACCEPT_LICENSE`). |

For zigbee2mqtt the network-sandbox exception must be configured
**before** the first merge:

```ini
# /etc/portage/package.env/zigbee2mqtt
net-wireless/zigbee2mqtt    network.conf

# /etc/portage/env/network.conf
FEATURES="-network-sandbox"
```

USE flags: `+frontend` (web frontend on/off in the shipped config),
`homeassistant` (MQTT discovery in the shipped config, off by default —
the Olymp stack talks plain MQTT), `+systemd` (service unit + tmpfiles).

Runtime: edit `/var/lib/zigbee2mqtt/configuration.yaml` — point
`mqtt.server` at your broker (default `mqtt://localhost`, which matches the
Olymp MQTT setup). Config is `CONFIG_PROTECT`ed, updates won't clobber it.
Start with `systemctl enable --now zigbee2mqtt`.

## Adding an ebuild

```
gentoo/<category>/<package>/<version>/<package>-<version>.ebuild
```

Then bump with `repoman check` / `ebump` as usual.

## Testing changes

`scripts/gentoo-overlay-test.sh user@host` rsyncs this folder to the given
Gentoo host and runs a throwaway `gentoo/stage3:<arch>` container test
there (native arch, nothing of the host system touched).

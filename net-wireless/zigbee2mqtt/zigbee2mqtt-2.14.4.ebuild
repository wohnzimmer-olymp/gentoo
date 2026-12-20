# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit systemd tmpfiles

DESCRIPTION="Zigbee to MQTT bridge: get rid of your proprietary Zigbee bridges"
HOMEPAGE="https://www.zigbee2mqtt.io/"
SRC_URI="https://github.com/Koenkk/${PN}/archive/${PV}.tar.gz -> ${P}.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="~amd64 ~arm64"
IUSE="+frontend homeassistant +systemd"

# NOTE: this ebuild builds *directly* from the Koenkk GitHub sources. That
# means pnpm (via corepack, pinned to pnpm@11.26.0 by the packageManager
# field), the whole dependency tree (zigbee-herdsman, zigbee-herdsman-converters,
# ...) and the zigbee2mqtt-frontend release are downloaded at build time, so
# the network sandbox must be disabled for this package on the Gentoo host:
#
#   /etc/portage/package.env/zigbee2mqtt:
#       net-wireless/zigbee2mqtt    network.conf
#   /etc/portage/env/network.conf:
#       FEATURES="-network-sandbox"
DEPEND=">=net-libs/nodejs-22"
RDEPEND="
	>=net-libs/nodejs-22
	acct-group/zigbee2mqtt
	acct-user/zigbee2mqtt
	systemd? ( sys-apps/systemd )
"

# node_modules ships prebuilt native binaries (esbuild etc.) - do not strip
RESTRICT="strip"

src_prepare() {
	# Upstream only ships an example config; preconfigure a sane log
	# directory and MQTT defaults (server: mqtt://localhost is upstream's).
	sed -e '/^advanced:/a\    log_directory: /var/log/zigbee2mqtt' \
		data/configuration.example.yaml > configuration.yaml || die

	# USE-driven defaults for the packaged configuration
	if ! use frontend; then
		sed -i -e '/^frontend:/{n;s/enabled: true/enabled: false/}' configuration.yaml || die
	fi
	if use homeassistant; then
		sed -i -e '/^homeassistant:/{n;s/enabled: false/enabled: true/}' configuration.yaml || die
	fi
	default
}

src_compile() {
	# corepack resolves the pnpm version from the packageManager field.
	# Downloads go to a throwaway cache, never into ${D}.
	export COREPACK_HOME="${T}/corepack"
	export COREPACK_ENABLE_DOWNLOAD_PROMPT=0
	export npm_config_audit=false npm_config_fund=false CI=1
	(
		corepack pnpm install --frozen-lockfile &&
		corepack pnpm run build
	) || die "pnpm install/build failed (network access required? see header)"
}

src_install() {
	local app="usr/$(get_libdir)/${PN}"

	# Keep the whole pnpm tree intact: cli.js resolves its node_modules
	# relative to its own location.
	dodir "/${app}"
	cp -a node_modules dist lib "${ED}${app}/" || die

	into "/${app}"
	doins package.json index.js
	newexe cli.js cli.js
	dosym "/${app}/cli.js" /usr/bin/zigbee2mqtt

	# Ready-to-run, Portage-owned configuration (protected, see envd below).
	# Zigbee2MQTT reads <data>/configuration.yaml; data dir = /var/lib/zigbee2mqtt.
	insinto "/var/lib/${PN}"
	doins configuration.yaml
	keepdir "/var/log/${PN}"

	newenvd - "90${PN}" <<-EOF
		CONFIG_PROTECT="/var/lib/${PN}"
	EOF

	if use systemd; then
		newtmpfiles "${FILESDIR}/${PN}.tmpfiles" "${PN}.conf"
		systemd_newunit "${FILESDIR}/${PN}.service" "${PN}.service"
	fi
}

pkg_postinst() {
	if use systemd; then
		tmpfiles_process "${PN}.conf"
	fi

	elog "Configuration: /var/lib/zigbee2mqtt/configuration.yaml"
	elog "(Portage-owned, CONFIG_PROTECT'ed - edit freely, updates won't overwrite it)."
	elog "Default MQTT server is mqtt://localhost; point it at your broker."
	elog ""
	elog "Start with:  systemctl enable --now zigbee2mqtt"
	elog ""
	elog "This ebuild downloads dependencies during the build - see the"
	elog "network-sandbox note at the top of the ebuild."
}

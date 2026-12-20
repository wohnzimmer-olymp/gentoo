# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit acct-user

DESCRIPTION="User for the zigbee2mqtt service"
HOMEPAGE="https://wiki.gentoo.org/wiki/Project:ACCT"

SLOT="0"
KEYWORDS="~amd64 ~arm64"

ACCT_USER_ID="245"
ACCT_USER_GROUPS=( zigbee2mqtt )

acct-user_add_deps

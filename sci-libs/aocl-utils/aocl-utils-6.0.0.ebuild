# Copyright 2024-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake dot-a

DESCRIPTION="A uniform interface to all AOCL libraries to access CPU features"
HOMEPAGE="https://github.com/amd/aocl-utils"
SRC_URI="https://github.com/amd/aocl-utils/archive/${PV}.tar.gz -> ${P}.tar.gz"

LICENSE="BSD"
SLOT="0"
KEYWORDS="~amd64"
IUSE="static-libs test"
RESTRICT="!test? ( test )"

BDEPEND="
	test? (
		app-emulation/qemu[qemu_user_targets_x86_64]
		dev-cpp/gtest
	)
"

DOCS=( Readme.md version.txt )

PATCHES=(
	"${FILESDIR}/${PN}-5.3.2-install.patch"
	"${FILESDIR}/${P}-test.patch"
)

src_configure() {
	local mycmakeargs=(
		-DCMAKE_INSTALL_LIBDIR="$(get_libdir)"
		-DAU_BUILD_TESTS="$(usex test)"
		-DAU_BUILD_SHARED_LIBS=ON
		-DAU_BUILD_STATIC_LIBS=$(usex static-libs)
		-DCLANG_TIDY:FILEPATH=""
	)

	use static-libs && lto-guarantee-fat
	cmake_src_configure
}

src_install() {
	cmake_src_install
	use static-libs && strip-lto-bytecode
}

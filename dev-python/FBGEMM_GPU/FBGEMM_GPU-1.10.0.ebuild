# Copyright 2024-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..15} python3_{14..15}t)
DISTUTILS_EXT=1
DISTUTILS_SINGLE_IMPL=1
DISTUTILS_USE_PEP517=setuptools
inherit distutils-r1 cuda

# CommitId=05b82cb98e4c29212511d14a98cdba07fe00625b

DESCRIPTION="A collection of high-performance PyTorch GPU operator libraries for training and inference"
HOMEPAGE="https://github.com/pytorch/FBGEMM"
SRC_URI="https://github.com/pytorch/FBGEMM/archive/v${PV}.tar.gz -> FBGEMM-${PV}.tar.gz"

S="${WORKDIR}/FBGEMM-${PV}/fbgemm_gpu"

# SRC_URI="https://github.com/pytorch/FBGEMM/archive/${CommitId}.tar.gz
# 	-> ${P}.gh.tar.gz"

# S="${WORKDIR}/FBGEMM-${CommitId}/fbgemm_gpu"

LICENSE="BSD"
SLOT="0"
KEYWORDS="~amd64"
IUSE="cuda"
RESTRICT="test"	# Need too much VRAM

RDEPEND="
	>=sci-ml/pytorch-2.14[${PYTHON_SINGLE_USEDEP}]
	$(python_gen_cond_dep '
		dev-python/numpy[${PYTHON_USEDEP}]
	')
"
DEPEND="
	dev-cpp/glog
	sci-ml/FBGEMM
	cuda? (
		dev-util/nvidia-cuda-toolkit
		dev-libs/cudnn
		sci-ml/pytorch:=[cuda?]
		dev-libs/nccl
		>=dev-libs/cutlass-3.8
	)
"
BDEPEND="
	${PYTHON_DEPS}
	dev-build/cmake
	dev-build/ninja
	$(python_gen_cond_dep '
		dev-python/scikit-build[${PYTHON_USEDEP}]
		dev-python/tabulate[${PYTHON_USEDEP}]
		dev-python/jinja2[${PYTHON_USEDEP}]
		test? (
			dev-python/hypothesis[${PYTHON_USEDEP}]
		)
	')
	dev-util/patchelf
"

PARENT_PATCHES=(
	"${FILESDIR}/${P}-gentoo.patch"
	"${FILESDIR}/${P}-install.patch"
	"${FILESDIR}/${P}-cuda-13.4.patch"
	"${FILESDIR}/${P}-version.patch"
	"${FILESDIR}/${P}-compat.patch"
)

QA_PRESTRIPPED=".*/site-packages/fbgemm_gpu/.*so"

src_prepare() {
	[[ ${#PARENT_PATCHES[@]} -gt 0 ]] && eapply -p2 -- "${PARENT_PATCHES[@]}"

	sed -i \
		-e "s@-L{nccl_root}/lib@-L{nccl_root}/$(get_libdir)@" \
		setup.py || die

	use cuda && cuda_src_prepare
	distutils-r1_src_prepare
}

python_configure_all() {
	DISTUTILS_ARGS=(
		--package_channel release
		--build-target default
	)
	use cuda && DISTUTILS_ARGS+=(
		--build-variant cuda
		--nccl_lib_path "${EPREFIX}"/usr/$(get_libdir)/libnccl.so.2
	) || DISTUTILS_ARGS+=(--build-variant cpu)
}

python_install() {
	distutils-r1_python_install

	patchelf --add-rpath "$(python_get_sitedir)/torch/lib" "${D}$(python_get_sitedir)"/fbgemm_gpu/*.so || die
	if has_version "dev-cpp/tbb"; then
		patchelf --add-needed libtbb.so "${D}$(python_get_sitedir)"/fbgemm_gpu/fbgemm_gpu_py.so || die
	fi
}

distutils_enable_tests pytest

python_test() {
	rm -rf fbgemm_gpu || die
	if has_version "dev-cpp/tbb"; then
		patchelf --add-needed libtbb.so "${BUILD_DIR}/install$(python_get_sitedir)"/fbgemm_gpu/fbgemm_gpu_py.so
	fi
	local EPYTEST_IGNORE=(
		experimental
		codegen
	)
	epytest -p no:xdist
}

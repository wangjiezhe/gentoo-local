# Copyright 2024-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..15} python3_{14..15}t )
DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=standalone
inherit cuda distutils-r1 edo multiprocessing

DESCRIPTION="CUDA Python Low-level Bindings"
HOMEPAGE="https://github.com/NVIDIA/cuda-python"
SRC_URI="https://github.com/NVIDIA/cuda-python/archive/v${PV}.tar.gz -> cuda-python-${PV}.gh.tar.gz"

S=${WORKDIR}/cuda-python-${PV}/cuda_bindings

LICENSE="NVIDIA-CUDA-Python"
SLOT="0"
KEYWORDS="~amd64"

RDEPEND="
	dev-python/numpy[${PYTHON_USEDEP}]
"
DEPEND="
	=dev-util/nvidia-cuda-toolkit-13*:=
	>=dev-python/cuda-pathfinder-1.4.2[${PYTHON_USEDEP}]
"
BDEPEND="
	${PYTHON_DEPS}
	>=dev-python/setuptools-80.0.0
	dev-python/setuptools-scm
	>=dev-python/cython-3.2[${PYTHON_USEDEP}]
	test? (
		dev-python/numpy[${PYTHON_USEDEP}]
		dev-python/pyglet[image,${PYTHON_USEDEP}]
	)
"

PARENT_PATCHES=(
	"${FILESDIR}"/${P}-pytest.patch
)

QA_PRESTRIPPED=".*/site-packages/cuda/.*so"

python_prepare_all() {
	[[ -n "${PARENT_PATCHES[*]}" ]] && eapply -p2 -- "${PARENT_PATCHES[@]}"

	distutils-r1_python_prepare_all

	export CUDA_HOME="${EPREFIX}/opt/cuda"
	export SETUPTOOLS_SCM_PRETEND_VERSION_FOR_CUDA_BINDINGS="${PV}"
	export SETUPTOOLS_SCM_PRETEND_VERSION_FOR_CUDA_PYTHON="${PV}"
	export CUDA_PYTHON_PARALLEL_LEVEL="$(get_nproc)"
}

distutils_enable_tests pytest

python_test() {
	cuda_add_sandbox -w
	rm -rf cuda || die
	local EPYTEST_IGNORE=(
		examples
	)
	local EPYTEST_DESELECT=(
		# cython 3.3
		tests/test_cuda.py::test_eglFrame
		tests/test_cudart.py::test_cudart_eglFrame
	)
	edo ./tests/cython/build_tests.sh
	epytest
}

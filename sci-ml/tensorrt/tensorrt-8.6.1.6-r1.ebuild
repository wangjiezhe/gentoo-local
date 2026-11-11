# Copyright 2023 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CUDA_VER="12.0"
BASE_VER="$(ver_cut 1-3)"
EXTEND_VER="${BASE_VER}"
GRAPHSURGEON_VER="0.4.6"
ONNX_GRAPHSURGEON_VER="0.3.12"
UFF_VER="0.6.9"

DESCRIPTION="An SDK for high-performance deep learning inference"
HOMEPAGE="https://developer.nvidia.com/tensorrt"
SRC_URI="https://developer.nvidia.com/downloads/compute/machine-learning/tensorrt/secure/${BASE_VER}/tars/tensorrt-${PV}.linux.x86_64-gnu.cuda-${CUDA_VER}.tar.gz"
S="${WORKDIR}/TensorRT-${PV}"

LICENSE="NVIDIA-TensorRT"
SLOT="0/${BASE_VER}"
KEYWORDS="~amd64"
IUSE="data samples"
RESTRICT="bindist mirror test"

RDEPEND="
	=dev-util/nvidia-cuda-toolkit-12*
	dev-libs/cudnn
"
BDEPEND="
	dev-util/patchelf
"

src_install() {
	into /opt/cuda
	dobin targets/x86_64-linux-gnu/bin/*

	insinto /opt/cuda/targets/x86_64-linux/
	doins -r include targets/x86_64-linux-gnu/lib

	dosym "libnvinfer_builder_resource.so.${BASE_VER}" \
		"/opt/cuda/targets/x86_64-linux/lib/libnvinfer_builder_resource.so.${BASE_VER%%.*}"
	dosym "libnvinfer_builder_resource.so.${BASE_VER}" \
		"/opt/cuda/targets/x86_64-linux/lib/libnvinfer_builder_resource.so"
	dosym "libnvinfer_builder_resource.so.${BASE_VER}" \
		"/opt/cuda/targets/x86_64-linux/lib/do_not_link_against_nvinfer_builder_resource"

	# See https://github.com/NVIDIA/TensorRT/issues/2218#issuecomment-1258227217
	# and https://docs.nvidia.com/deeplearning/tensorrt/release-notes/index.html#rel-8-4-1
	patchelf --add-rpath '$ORIGIN' "${ED}/opt/cuda/targets/x86_64-linux/lib/libnvinfer.so"|| die "patchelf failed"

	if use data; then
		insinto "/usr/share/${P}"
		doins -r data
	fi

	if use samples; then
		insinto "/usr/share/${P}"
		doins -r samples
	fi
}

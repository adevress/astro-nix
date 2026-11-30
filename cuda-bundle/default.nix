# cuda-bundle — Meson-friendly merged view of the Nixpkgs CUDA redistributables.
#
# Nixpkgs splits the CUDA toolkit into "splayed" packages (`cuda_cudart`,
# `cuda_nvrtc`, `libcufft`, `libcufile`, ...), each installing into a plain
# `lib/` + `include/` prefix. Meson's built-in `dependency('cuda', modules: [...])`
# instead expects a *single* toolkit root laid out as
#
#     <root>/targets/<cpu_family>-<kernel>/{include,lib,lib/stubs}
#
# (`CudaDependency._detect_target_path`). This recipe merges the relevant
# Nixpkgs packages into one root, adds the redistributables they miss
# (`cuda_culibos`, and the `libcufile`/GPUDirect Storage libraries), and drops
# in the `targets/<triplet> -> ..` compatibility symlink so Meson resolves the
# libraries. The legacy `cudatoolkit` attr is used as the bulk of the merge
# because it already carries nvcc, cudart, nvrtc, cufft and the `libcuda.so`
# driver stub.
#
# This recipe is an internal helper of astro-nix: `all_packages.nix` builds it
# once and exposes it as `defaultCudaPackages.toolkit`, so the
# `cyberether`/`stelline` recipes only take a single `cudaPackages` argument.
# They set `CUDA_PATH` to the result and add `cudaPackages.cuda_nvcc` to their
# `nativeBuildInputs` (the latter also propagates the Nixpkgs `setup-cuda-hook`
# that points nvcc at the Nix toolchain).
{
  lib,
  symlinkJoin,
  stdenv,
  cudaPackages,
}:

let
  inherit (stdenv.hostPlatform) parsed;
  # Meson canonical CUDA target, e.g. `x86_64-linux` / `aarch64-linux`.
  triplet = "${parsed.cpu.name}-${parsed.kernel.name}";
in
symlinkJoin {
  name = "cuda-toolkit-${cudaPackages.cudaMajorMinorVersion}";

  paths = [
    cudaPackages.cudatoolkit
  ]
  ++ lib.optional (cudaPackages.cuda_culibos != null) cudaPackages.cuda_culibos
  ++ lib.optionals (cudaPackages.libcufile != null) [
    cudaPackages.libcufile.lib
    cudaPackages.libcufile.include
    cudaPackages.libcufile.dev
  ];

  # `targets/<triplet>` pointing back at the merged root is what Meson's CUDA
  # dependency uses as its `libdir`/`includedir`.
  postBuild = ''
    mkdir -p "$out/targets"
    ln -sfn .. "$out/targets/${triplet}"
  '';

  meta = with lib; {
    description = "Merged CUDA toolkit root expected by Meson's dependency('cuda')";
    homepage = "https://developer.nvidia.com/cuda-toolkit";
    license = licenses.nvidiaCudaRedist;
    platforms = platforms.linux;
    maintainers = with maintainers; [ ];
  };
}

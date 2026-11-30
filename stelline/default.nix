# Stelline 1.0.0 — GPU-accelerated radio astronomy (Allen Telescope Array)
# plugin for CyberEther / Jetstream.
#
# Stelline is a CyberEther plugin (like BLADE): `meson install` installs
# nothing, the build's real artifact is a
# `stelline-<ver>-cyberether-<ver>-<build_id>.cep` bundle (zip: plugin module +
# examples + manifest) that CyberEther loads. installPhase copies that bundle
# into `$out/share/stelline`.
#
# Stelline requires a Linux *CUDA* build of CyberEther (the upstream build
# errors out on a non-CUDA SDK), so the `cyberether` input must be the astro-nix
# `cyberetherCuda` variant (see all_packages.nix). CUDA provides both the `.cu`
# DSP kernels (nvcc) and the GPUDirect Storage stack (cufile).
#
# Meson subprojects are resolved fully offline. `jetstream` and `hdf5` come
# from astro-nix / Nixpkgs (their wraps are dropped), while the remaining
# wrap-git checkouts are pre-seeded into MESON_PACKAGE_CACHE_DIR pinned to the
# exact revisions in subprojects/*.wrap. Meson then applies the upstream
# `patch_directory` overlays (daqiri, vfd-gds) and `diff_files` (h5dsc99,
# filterbankc99) itself, exactly as the wrap files describe.
{
  lib,
  stdenv,
  fetchgit,
  runCommand,
  meson,
  ninja,
  pkg-config,
  python3,
  # CUDA-enabled Jetstream SDK (astro-nix `cyberetherCuda`).
  cyberether,
  # astro-nix `defaultCudaPackages`: the CUDA 13 namespace, whose `toolkit`
  # attribute is the merged root Meson's `dependency('cuda')` expects.
  cudaPackages,
  fmt,
  vulkan-headers,
  vulkan-loader,
  libxcb,
  hdf5,
  zlib,
}:

let
  # --- pinned subproject checkouts (mirror subprojects/*.wrap) -------------
  daqiriSrc = fetchgit {
    url = "https://github.com/NVIDIA/daqiri.git";
    rev = "ea1a5f93b482b13b5a4a33e043a5fd6cdb1e4b29";
    sha256 = "sha256-VeedVwNGYGHnR0ANXU1ctnrd1h/xBFdAbno3MSemDq0=";
  };
  vfdGdsSrc = fetchgit {
    url = "https://github.com/hpc-io/vfd-gds.git";
    rev = "e33bae67a16238c2677f23abac76b9fe30b99869";
    sha256 = "sha256-hwYbgKFKcVuKbNNu+2tZViaEoyNFRR0e1a8YkIFlvAU=";
  };
  h5dsc99Src = fetchgit {
    url = "https://github.com/MydonSolutions/h5dsc99.git";
    rev = "8cdf3e5aebefd16b591dc1e2f1459348397d72dc"; # v0.5.0
    sha256 = "sha256-xoeHjY5lN/1be86ow15MkDWFvhohStHatncBc7WLj1Y=";
  };
  filterbankc99Src = fetchgit {
    url = "https://github.com/MydonSolutions/filterbankc99.git";
    rev = "47495a9cdc652af54b69c9b71e1a5fc3fb9e0881"; # h5_read
    sha256 = "sha256-nBZN32TrzjeiJuETTHvbckiCOg8JtPszsvu/P5GOr9I=";
  };
  radiointerferometryc99Src = fetchgit {
    url = "https://github.com/MydonSolutions/radiointerferometryc99.git";
    rev = "f8f7aa8ca2b9ba13a958c23f21a0faf04cc93ebc";
    sha256 = "sha256-aX9toZzYKhuHraSqUkchq96eeIYCIRBQ37U1R4KuLIo=";
  };
  erfaSrc = fetchgit {
    url = "https://github.com/liberfa/erfa.git";
    rev = "v2.0.1";
    sha256 = "sha256-NtHYgiN5mo3kWC2H+5TUDbU1nFrwuhNyOIhg2jZbssM=";
  };
  uvh5c99Src = fetchgit {
    url = "https://github.com/MydonSolutions/uvh5c99.git";
    rev = "01dc849d1d1e8355b40f430b22a95667a29dd6c6"; # read
    sha256 = "sha256-ROEiS6hssilWZ034npLPJG8MSM8HsNbhjy+qXRHm4ag=";
    fetchSubmodules = true; # external_src/tomlc99
  };

  # Meson looks wrap-git sources up as $MESON_PACKAGE_CACHE_DIR/<directory>
  # and copies them into subprojects/<directory> itself (applying the wrap's
  # patch_directory/diff_files afterwards), so the build stays offline.
  mesonSubprojectCache = runCommand "stelline-meson-subproject-cache" { } ''
    mkdir -p $out
    seed() {
      cp -r "$1" "$out/$2"
      chmod -R u+w "$out/$2"
    }
    seed ${daqiriSrc} daqiri
    seed ${vfdGdsSrc} vfd-gds
    seed ${h5dsc99Src} h5dsc99
    seed ${filterbankc99Src} filterbankc99
    seed ${radiointerferometryc99Src} radiointerferometryc99
    seed ${erfaSrc} erfa
    seed ${uvh5c99Src} uvh5c99
  '';
in
stdenv.mkDerivation (finalAttrs: {
  pname = "stelline";
  version = "1.0.0";

  src = fetchgit {
    url = "https://github.com/luigifcruz/stelline.git";
    rev = "5f94d3dfc1e8b961c894ff85a477a3705c9363d8"; # v1.0.0
    sha256 = "sha256-i/ZTQWhtN1XbEDXDQGXXuKpfz59VwyHJyEoIsdGx+6U=";
  };

  patches = [
    # Use the Nixpkgs HDF5 (pkg-config) instead of the pinned CMake subproject.
    ./patches/001-use-system-hdf5.patch
    # Make daqiri's vendored, header-only spdlog use the system fmt: the
    # Jetstream headers pull in <fmt/...>, and spdlog's bundled fmt copy then
    # redefines the same fmt internals.
    ./patches/003-daqiri-external-fmt.patch
    # The astro-nix cyberether drops the bundled `jetstream/fmt/*` headers in
    # favour of the system fmt (006-use-system-fmt.patch); go through
    # jetstream/logger.hh, which aliases `jst::fmt` back to `::fmt`.
    ./patches/004-use-system-fmt.patch
  ];

  nativeBuildInputs = [
    meson
    ninja
    pkg-config
    python3
    cudaPackages.cuda_nvcc
  ];

  buildInputs = [
    # CUDA Jetstream SDK; also provides the Vulkan/xcb headers its headers use.
    cyberether
    cudaPackages.toolkit
    fmt
    vulkan-headers
    vulkan-loader
    libxcb
    hdf5
    zlib
  ];

  # Meson's `dependency('cuda')` locates the toolkit through CUDA_PATH.
  env.CUDA_PATH = "${cudaPackages.toolkit}";

  # Parallel nvcc compilation is memory-hungry; CI may want `-j` limits.
  enableParallelBuilding = true;

  postPatch = ''
    # Provided by astro-nix / Nixpkgs instead of the pinned wraps: the CUDA
    # Jetstream SDK (`cyberether`), HDF5 and Catch2 (tests are disabled).
    rm -f subprojects/cyberether.wrap subprojects/hdf5.wrap subprojects/catch2.wrap
  '';

  # The wrap cache must be in place before `meson setup` reads the wraps, so
  # this cannot live in preBuild.
  preConfigure = ''
    export MESON_PACKAGE_CACHE_DIR="$(pwd)/meson-cache"
    cp -a ${mesonSubprojectCache}/. "$MESON_PACKAGE_CACHE_DIR/"
    chmod -R u+w "$MESON_PACKAGE_CACHE_DIR"

    # filterbankc99 derives a version banner with `git describe`, but the
    # pinned cache checkout has no `.git`; hardcode it (cosmetic only).
    patch -p1 -d "$MESON_PACKAGE_CACHE_DIR/filterbankc99" \
      < ${./patches/002-filterbankc99-no-git-describe.patch}
  '';

  mesonBuildType = "release";

  mesonFlags = [ "-Dtests=false" ];

  # Subproject artifacts are linked into the plugin and must not be installed.
  mesonInstallFlags = [ "--skip-subprojects" ];

  # The meson hook installs nothing (every upstream target is install:false);
  # the `.cep` bundle built by default is the distributable plugin.
  postInstall = ''
    mkdir -p "$out/share/stelline"
    cp ./*.cep "$out/share/stelline/"
  '';

  doCheck = false;

  meta = with lib; {
    description = "Stelline - GPU-accelerated radio astronomy (ATA) plugin for CyberEther/Jetstream (CUDA)";
    homepage = "https://stelline.space";
    license = licenses.mit;
    platforms = platforms.linux;
    maintainers = with maintainers; [ ];
  };
})

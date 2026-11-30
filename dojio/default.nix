# dojio — value-semantics asynchronous I/O for Modern C++ (Linux io_uring).
#
# dojio is a Linux-only static C++20 library driven by CMake.  Upstream pulls
# its four dependencies (fmt, doctest, nanobench, tl::expected) through
# FetchContent; the Nix build redirects each of them to the matching Nixpkgs
# source with FETCHCONTENT_SOURCE_DIR_<NAME> and turns off all network access,
# so the build stays pure and nothing is downloaded at build time.
#
# The io_uring test-suite is off by default: io_uring_setup(2) is blocked by
# the default seccomp profile of most container runtimes and by hardened CI
# sandboxes, so running ctest would fail the build on hosts where the library
# itself compiles and links fine.  Enable it on a host that allows io_uring
# with the callPackage override, which also runs the three end-to-end demos:
#
#   nix-build -E '(import ./. {}).dojio.override { doCheck = true; }'
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  ninja,
  fmt,
  doctest,
  nanobench,
  tl-expected,
  doCheck ? false,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "dojio";
  version = "0.2.0";

  # No upstream release tag exists yet: the version mirrors the single source
  # of truth in dojio.pc.in and the revision is pinned to the tip of main.
  src = fetchFromGitHub {
    owner = "radiostreams";
    repo = "dojio";
    rev = "339796f9721071d574b18157f9720f4339b69639";
    hash = "sha256-Lb9rg0YAEAyTeTTwnbdSKdpW93ty/P81KzwhJCXMKuA=";
  };

  nativeBuildInputs = [
    cmake
    ninja
  ];

  # Nixpkgs' CMake hook points CMAKE_INSTALL_LIBDIR/INCLUDEDIR at absolute store
  # paths (for multi-output splitting), which the upstream relocatable template
  # would turn into `${prefix}//nix/store/...`.  Derive both paths from
  # ${pcfiledir} instead; see the patch.
  patches = [ ./0001-pc-relocatable.patch ];

  # dojio links nothing at runtime: fmt is consumed in header-only mode and
  # tl::expected is header-only, both built and installed from source by
  # FetchContent (see below).  Only the C++ standard library and pthreads end
  # up in the static libdojio.a.
  cmakeFlags = [
    "-DFETCHCONTENT_FULLY_DISCONNECTED=ON"
    "-DFETCHCONTENT_SOURCE_DIR_FMT=${fmt.src}"
    "-DFETCHCONTENT_SOURCE_DIR_DOCTEST=${doctest.src}"
    "-DFETCHCONTENT_SOURCE_DIR_NANOBENCH=${nanobench.src}"
    "-DFETCHCONTENT_SOURCE_DIR_TL_EXPECTED=${tl-expected.src}"
    # Nix's binutils cannot resolve slim-LTO objects stored inside the static
    # libdojio.a; build the library without LTO (same workaround as the
    # CyberEther cpp-httplib bundle).
    "-DDOJIO_LTO_OPT=OFF"
  ];

  # Tests and the three end-to-end demos are always compiled; `doCheck` only
  # controls whether ctest runs them.
  inherit doCheck;

  enableParallelBuilding = true;

  meta = with lib; {
    description = "Value-semantics asynchronous I/O for Modern C++ built on io_uring";
    homepage = "https://github.com/radiostreams/dojio";
    # Upstream ships no LICENSE file and GitHub reports no detected license, so
    # no reuse rights are granted yet; switch to the real license as soon as
    # the project declares one.
    license = licenses.unfree;
    platforms = platforms.linux;
    maintainers = with maintainers; [ ];
  };
})

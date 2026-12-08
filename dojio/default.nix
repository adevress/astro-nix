# dojio — value-semantics asynchronous I/O for Modern C++ (Linux io_uring).
#
# astro-nix does not re-implement the build: the recipe shipped by upstream
# (dojio/package.nix) is imported from the pinned source tree and fed the
# FetchContent source trees resolved from nixpkgs.  That keeps the CMake flags,
# the LTO archive handling (gcc-ar/gcc-ranlib, dontStrip) and the relocatable
# pkg-config file in sync with upstream instead of duplicating them here.
#
# The io_uring test-suite is off by default: io_uring_setup(2) is blocked by the
# default seccomp profile of most container runtimes and by hardened CI
# sandboxes, so running ctest would fail the build on hosts where the library
# itself compiles and links fine.  Enable it on a host that allows io_uring with
# the callPackage override, which also runs the three end-to-end demos:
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
  cxxopts,
  doCheck ? false,
}:
let
  # single source of truth for the upstream release tag: `src.rev` is derived
  # from it below.  Upstream derives the package/pkg-config version from the
  # in-tree VERSION file, which matches this tag again since v0.7.1.
  version = "0.7.1";

  src = fetchFromGitHub {
    owner = "radiostreams";
    repo = "dojio";
    rev = "v${version}";
    hash = "sha256-+Nj7L2Uk/e1VjQLoqDt6MCiII/WXj0kiN2cIka/wQjI=";
  };

  # Upstream's own recipe lives in the source tree.  Inside it `src`/`VERSION`
  # resolve next to package.nix, i.e. inside the fetched source, so it builds
  # exactly the tree pinned above.  The FetchContent dependencies are pointed at
  # the matching nixpkgs sources and all network access is disabled by upstream.
  upstream = import (src + "/package.nix");
in
(upstream {
  inherit
    lib
    stdenv
    cmake
    ninja
    ;
  fmt_source = fmt.src;
  doctest_source = doctest.src;
  nanobench_source = nanobench.src;
  tl_expected_source = tl-expected.src;
  cxxopts_source = cxxopts.src;
}).overrideAttrs
  (old: {
    inherit doCheck;

    meta = old.meta // {
      homepage = "https://github.com/radiostreams/dojio";
      maintainers = with lib.maintainers; [ ];
    };
  })

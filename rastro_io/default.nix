# rastro-io 0.1.0 — I/O toolkit for radio astronomy.
#
# A C++20 library plus the `rastro` command-line front-end to inspect and
# stream-convert visibility datasets between MeasurementSet v2, MSv4 (Zarr)
# and UVH5.  Upstream has no tagged release yet, so the source is pinned to
# the current `master` revision.
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  ninja,
  pkg-config,
  casacore,
  hdf5,
  highfive,
  xtensor,
  xtensor-io,
  xtl,
  nlohmann_json,
  tl-expected,
  fmt,
  cxxopts,
  c-blosc,
  zstd,
  zlib,
  lz4,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "rastro-io";
  version = "0.1.0";

  src = fetchFromGitHub {
    owner = "radiostreams";
    repo = "rastro_io";
    rev = "bd42b37a2916ed1bf728a0dbf505dab1da9f3ab0";
    hash = "sha256-lkC6XpS6jot//gMBJCQtRe4PpvXK/vzer369d3VI3co=";
  };

  nativeBuildInputs = [
    cmake
    ninja
    pkg-config
  ];

  buildInputs = [
    casacore
    hdf5
    highfive
    xtensor
    xtensor-io
    xtl
    nlohmann_json
    tl-expected
    fmt
    cxxopts
    c-blosc
    zstd
    zlib
    lz4
  ];

  # Resolve every dependency through pkg-config / find_package instead of the
  # FetchContent fallback, which would clone sources from the network during
  # the build.
  cmakeFlags = [
    "-DCMAKE_BUILD_TYPE=RelWithDebInfo"
    "-DRASTRO_IO_EXTERNAL_XTENSOR=ON"
    "-DRASTRO_IO_EXTERNAL_XTENSOR_IO=ON"
    "-DRASTRO_IO_EXTERNAL_XTL=ON"
    "-DRASTRO_IO_EXTERNAL_TL_EXPECTED=ON"
    "-DRASTRO_IO_EXTERNAL_FMT=ON"
    "-DRASTRO_IO_EXTERNAL_CXXOPTS=ON"
  ];

  # The test suite is self-contained: it round-trips the committed SKA-Low
  # MeasurementSet subset under `test_data/` through every supported format and
  # writes its scratch files under `$TMPDIR`.
  doCheck = true;
  enableParallelBuilding = true;

  meta = with lib; {
    description = "I/O toolkit for radio astronomy (UVH5, MSv2, MSv4)";
    homepage = "https://github.com/radiostreams/rastro_io";
    license = licenses.eupl12;
    platforms = platforms.linux;
    mainProgram = "rastro";
    maintainers = with maintainers; [ ];
  };
})

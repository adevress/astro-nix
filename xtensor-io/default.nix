# xtensor-io 0.12.9 — file, image and audio I/O for xtensor arrays.
#
# Not packaged in nixpkgs 25.11; required by rastro-io, which imports its
# pkg-config module.  Only the core (header-only) part is built: every optional
# file-format backend is disabled, so no OIIO/SndFile/Blosc/GDAL is needed.
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  xtensor,
  xtl,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "xtensor-io";
  version = "0.12.9";

  src = fetchFromGitHub {
    owner = "xtensor-stack";
    repo = "xtensor-io";
    rev = finalAttrs.version;
    hash = "sha256-JiN9ohw6h1orVa0bsMjvR9SoALB1N7ItE+knys/6lTo=";
  };

  nativeBuildInputs = [ cmake ];
  buildInputs = [
    xtensor
    xtl
  ];

  cmakeFlags = [
    "-DBUILD_TESTS=OFF"
    "-DDOWNLOAD_GBENCHMARK=OFF"
  ];

  # Upstream's `xtensor-io.pc` joins `${prefix}` with the absolute store path
  # CMake receives as `CMAKE_INSTALL_LIBDIR`, producing
  # `${prefix}//nix/store/...` that pkg-config consumers and the pkg-config
  # sanity check reject.  Rewrite the offending line before fixup runs.
  preFixup = ''
    sed -i "s|^libdir=.*|libdir=$out/lib|" "$out/lib/pkgconfig/xtensor-io.pc"
  '';

  meta = with lib; {
    description = "File, image and audio I/O for xtensor arrays";
    homepage = "https://github.com/xtensor-stack/xtensor-io";
    license = licenses.bsd3;
    platforms = platforms.all;
    maintainers = with maintainers; [ ];
  };
})

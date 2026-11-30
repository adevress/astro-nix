# astro-nix package reference

All packages below are attributes of the merged set returned by the repo root `default.nix`, i.e. usable as `nix <cmd> -f ./ <name>` from the repo root. All of nixpkgs (pinned release 25.11) is also available through the same set.

## Custom astro packages

| Attribute | Description | Notes |
|---|---|---|
| `casacore` | Core radio-astronomy data/libs (MeasurementSet, `readms`, ...) | v3.8.0; built against `wcslib` + single-threaded OpenBLAS |
| `aocommon` | ASTRON common C++ utilities | depends on casacore |
| `schaapcommon` | SKA/LOFAR common C++ utilities | depends on aocommon |
| `radler` | Radio deconvolution library (C++ + optional python) | `override { pythonBuild = true; }` for bindings |
| `wsclean` | Wide-field interferometric imager | v3.7-dev; external aocommon/radler/schaapcommon; idg enabled, `ska-sdp-func = null` by default |
| `idg` | Image Domain Gridding (CPU/GPU) | used by wsclean |
| `everybeam` | Beam response models (LOFAR, SKA, ...) | |
| `ska-sdp-func` | SDP processing function library | optional input to wsclean/everybeam/oskar |
| `dysco` | MeasurementSet compression | casacore table data manager |
| `aoflagger` | RFI flagger | |
| `oskar` | SKA simulator | CLI build |
| `oskarWithGUI` | OSKAR with Qt5 GUI | |
| `wcslib` / `wcstools` | WCS library / WCS CLI tools | wcslib feeds casacore |
| `ds9` | SAOImage DS9 FITS viewer | `nix run -f ./ ds9` |
| `xtensor-fftw` | FFTW bindings for xtensor | top-level C++ package |
| `alea` | Counter based RNGs (threefry, philox, ars) in C++20 | header only, found via pkg-config `alea`; `callPackage { validation = true; }` also runs the random123 comparison tests |
| `aleaWithCuda` | `alea` + the GPU tests (nvcc, kernels checked against the host) | pass `cudaPackages = null` for the host-only build; needs `sandbox = false` in nix.conf and `NIXPKGS_ALLOW_UNFREE=1`, and is not pushed to the shared cache |
| `openblasSingleThreaded` | openblas with `singleThreaded = true` | used by casacore/aocommon |
| `hello` | trivial test package | smoke-test the setup |
| `pocketfft` | Header-only FFT library | installs `pocketfft_hdronly.h` and a `pocketfft` pkg-config file; used by CyberEther |
| `limesuiteng` | LimeSuiteNG 25.1.0 driver/C++ API for LimeSDR | next-generation API required by CyberEther 2.x (Nixpkgs only has legacy `limesuite`) |
| `cyberether` | CyberEther/Jetstream 2.0 signal-processing framework (Vulkan GUI, SDR stack, Python bindings) | CPU/Vulkan build; `jetstream.pc` exports `build_id`/`backends` |
| `cyberetherCuda` | `cyberether` with the CUDA compute backend (`backends=cpu,cuda,vulkan`) | unfree CUDA redistributables; needs `config.nix`'s `allowUnfree` |
| `defaultCudaPackages` | CUDA 13 namespace (nixpkgs `cudaPackages_13_0`) plus a `toolkit` attribute holding the merged Meson toolkit root | single CUDA argument for `cuda-hello`, `cyberetherCuda`, `stelline` and `torch-cuda`; recipes read `cudaPackages.toolkit` |
| `stelline` | Stelline 1.0 GPU-accelerated radio-astronomy (ATA) plugin for CyberEther | built against `cyberetherCuda`; output is a `.cep` bundle in `share/stelline` |
| `mpi-hello-cpp` | minimal Open MPI hello world (C++) | `srun --mpi=pmix_v5 nix run -f ./ mpi-hello-cpp` on Slurm |
| `mpi-hello-python` | alias for `python3Packages.mpi-hello` | Python / mpi4py hello world |

## Python environment

| Attribute | Contents |
|---|---|
| `astroPyEnv` | python3 with radler (python bindings), scipy, numpy, dask, xarray, matplotlib, astropy |
| `python3Packages.radler` | radler built with `pythonBuild = true` |
| `python3Packages.xtensor-python` | xtensor python bindings |
| `python3Packages.mpi-hello` | minimal MPI hello world using mpi4py (same Open MPI as `mpi-hello-cpp`) |

To build a custom Python env, mirror `astroPyEnv` in root `default.nix`:

```nix
astro.python3Packages.python.withPackages (ps: [
  astro.python3Packages.radler
  ps.astropy ps.numpy ps.scipy ps.matplotlib
])
```

## Dependency graph

```
wcslib ──> casacore ──┬──> aocommon ──┬──> schaapcommon ──┬──> radler ──> wsclean
                      │               │                   ├──> idg ──────────┘
                      │               │                   └──> everybeam
                      │               └──> aoflagger
                      ├──> dysco
                      └──> oskar / oskarWithGUI
ska-sdp-func ─────────┴──> everybeam, oskar, (optionally wsclean)
```

Implication: overriding a low-level package (e.g. `casacore` or `openblas`) propagates to everything downstream — prefer overriding at the top-level package unless you intend a full-stack rebuild.

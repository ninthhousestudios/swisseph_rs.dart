## 0.7.0

This release corresponds to Swiss Ephemeris **SE3 3.02.01**, via swisseph-rs
**0.5.2** (`swisseph-ffi` pinned from `c0a774d` to the `v0.5.2` tag, `7b756eb`).
`engineVersion` still reports `0.5.0`, because swisseph-ffi's own crate version
did not change. The C ABI and the Dart API are unchanged, and so are results for
valid input. See swisseph-rs's CHANGELOG § 0.5.2.

- **Heliacal longitudes beyond ±360 are now rejected.** `heliacalUt`,
  `heliacalPhenoUt` and `heliacalAngle` throw `CErrorException` for a longitude
  outside -360..360, a latitude outside -90..90, or NaN. A longitude such as 361
  used to be accepted; normalize it first. `visLimitMag` and
  `topoArcusVisionis` do not check, as in C.
- `calc` and `calcUt` throw `CErrorException` ("swe_calc: tjd is not a number
  (NaN)") for a NaN date. `Body.eclipticNutation`, the geocentric Earth and
  bodies whose position is zero by definition used to succeed; other bodies
  threw `BeyondEphemerisLimitsException`.
- `solEclipseWhenLoc`, `lunEclipseWhenLoc` and `lunOccultWhenLoc` throw
  `CErrorException` for a NaN or infinite position, without searching.
- `lunOccultWhenGlob` and `lunOccultWhenLoc` throw `CErrorException` for the
  Moon, the Earth and bodies 9100 to 9199, without searching.
- A JPL file whose records do not start at midnight, or whose step is not a
  whole number of days, throws `FileFormatException` for a date past the end of
  its record.
- The committed `wasm/swisseph_ffi.wasm` is rebuilt from the new pin.
- Testing: `test_oracle/` still compares against SE 3.02.00, the latest
  published `package:swisseph3`; results for valid input are the same.

## 0.6.0

This release corresponds to Swiss Ephemeris **SE3 3.02.00**, via swisseph-rs
**0.5.1** (`swisseph-ffi` pinned from `1bb3bcc` to the `v0.5.1` tag, `c0a774d`).
`engineVersion` reports `0.5.0`, because swisseph-ffi's own crate version did
not change in swisseph-rs 0.5.1. The C ABI and the Dart API are unchanged. See
swisseph-rs's CHANGELOG § 0.5.0 and § 0.5.1 for the full list.

- **Results change** (SE3 3.02.00), each small and documented upstream:
  - `nodAps`/`nodApsUt` with `CalcFlags.speed`: planets' descending node,
    perihelion and aphelion now equal the values without `speed` (Jupiter's
    descending node moves by up to 7e-4°). Ascending node and the Moon's points
    are unchanged.
  - Heliacal events (`heliacalUt`, `heliacalPhenoUt`): risings and settings now
    use `riseTrans` with the `datm` refraction; the optimum time moves by up to
    ~90 s, some events by a day. Mercury evening lasts near stations are fixed
    (could be weeks early). The Moon's `HeliacalFlags.avkindVr` evening first no longer
    lands a lunation late.
  - Sidereal whole-sign houses with `SiderealBits.eclT0` / `ssyPlane` (and the
    J2000, J1900, B1950 and Galactic Alignment modes) now start at sidereal sign
    boundaries with zero speed.
  - The apparent Moon from Swiss files no longer steps (up to 47 mas) for ~1.3 s
    after each file segment boundary.
  - Topocentric fixed stars and their rise/set times now match C exactly.
  - `getAyanamsaEx*` with `CalcFlags.dpsideps1980`/`jplHorApprox` no longer applies those
    flags to the precession of the ayanamsa.
  - Swiss-file and JPL speeds (planets, asteroids, fictitious bodies) now match
    SE3 C exactly (swisseph-rs 0.5.1). Light deflection used the Sun at the
    observation time instead of the light-time-retarded Sun, which moved
    longitude/latitude speeds by up to ~2e-8 °/day. Positions are unchanged.
- **Fictitious bodies 55–69** (Vulcan, White Moon, Proserpina, Waldemath,
  Planet 9, …) now work without `seorbel.txt`. Without the file five names
  change: Vulcanus (was Vulkanus), Leverrier, Adams, Lowell, Pickering.
- **Errors instead of wrong answers**: damaged `.se1`/`.se3`/JPL files (header
  CRC, implausible segment data) throw `FileFormatException`; impossible eclipse
  and occultation types throw immediately instead of searching for up to a
  minute; NaN dates on JPL, and `solcross` heliocentric at 0°, throw.
  `BeyondEphemerisLimitsException` reports the range the loaded files actually
  cover.
- **New optional embedded fixed stars.** The engine can compile in the
  upstream `sefstars.txt` (1351 stars, ~133 KB), so `fixstar2*` work without
  the file; a `sefstars.txt` in `ephePath` still replaces them. Native: off by
  default, opt in with `hooks: user_defines: swisseph_rs: embedded_stars:
  true`. **The prebuilt web wasm includes it** (wasm 953 KB → 1.1 MB), so web
  apps no longer need to `loadEpheFile('sefstars.txt')` — a deliberate
  native/web default difference: on native without the define or the file,
  only the 8 ayanamsa reference stars resolve.
- The committed `wasm/swisseph_ffi.{js,wasm}` are rebuilt from the new pin.
- Dependencies: `code_assets ^2.2.0` (was `^1.2.0`) and `hooks ^2.2.0`.
- Testing: the `test_oracle/` harness is unparked. It now compares against
  Astrodienst's SE3 C (`package:swisseph3` 3.2.0, SE 3.02.00) on Swiss files,
  with no skips, including a speed date sweep; `ephe/` needs the `sepl*.se3`
  files.

## 0.5.0

This release corresponds to Swiss Ephemeris **SE3 3.00.01**, via swisseph-rs
**0.4.1** (`swisseph-ffi` pinned from `c45fd26` to the 0.4.1 release commit
`1bb3bcc`; untagged upstream). `engineVersion` reports `0.4.0`, because
swisseph-ffi's own crate version did not change in swisseph-rs 0.4.1. SE3 changes
default results by design. See swisseph-rs's CHANGELOG § 0.4.0 and § 0.4.1 for
the full list.

- **`heliacalUt` latitude limit** (SE3 3.00.01): at or beyond geographic
  latitude 90° − obliquity − 0.6° (about 66° N/S) it throws `CErrorException`,
  because the Sun does not rise or set there on some days.

- **Breaking: leap-second config removed.** `EphemerisConfig.leapSecondsFile`
  and `EphemerisConfig.extraLeapSeconds` are gone, matching the engine, which
  now uses only its built-in leap-second table.

- **New `PrecessionModel.vondrakOwen` (12), now the default.** It uses Vondrák
  2011 between years 0 and 4000, Owen 1990 outside −200..4200, and a linear
  blend in between. `AstroModels()` defaults both precession slots to it (was
  `vondrak2011`). Results between 0 and 4000 CE are unchanged by this alone.

- **New `RiseSetFlags.astrologicalRising`** (768): disc centre, no refraction,
  and ecliptic latitude kept (unlike `hinduRising`).

- **No more silent Moshier fallback.** A Swiss or JPL request whose files are
  missing or out of range now throws `EphemerisNotAvailableException` or
  `BeyondEphemerisLimitsException` instead of answering from Moshier. An
  explicit `EphemerisSource.moshier` / `CalcFlags.mosEph` is unaffected. An
  invalid precession model id surfaces as `InvalidArgException`, as an invalid
  delta-T model already did.

- **Results change** (SE3): apparent speeds (up to ~6e-5 °/day here); the
  topocentric observer and Earth ellipsoid (WGS84); the Hipparchos ayanamsa
  (−5.3e-4°); galactic-centre ayanamsas (SgrA* now ICRS, ~20 mas); the delta-T
  table; and eclipse, rise/set, nodes/apsides and heliacal details. Swiss-file
  Sun positions at J2000 are unchanged.

- **Optional embedded ephemeris (native).** The engine can compile in
  sepl_12/18.se3 (1200–2400 CE, ~4.6 MB; the native library grows from ~1.6 MB
  to ~6.2 MB on linux-x64), so a Swiss config needs no `ephePath` in that
  range. On-disk files still win. It is **off by default** so that a Swiss
  config without files fails rather than being answered from embedded data,
  which apps that offer Moshier/Swiss/JPL as separate choices rely on. Opt in
  from the app's pubspec with `hooks: user_defines: swisseph_rs: embedded_ephe:
  true`. The prebuilt web wasm is built without it (it would grow ~6×); web apps
  keep loading files with `loadEpheFile()`.

- The committed `wasm/swisseph_ffi.{js,wasm}` are rebuilt from the new pin.
  The wasm32 `SweConfig` layout shrank from 144 to 136 bytes; it was verified
  against the v0.4.0 header with `offsetof` asserts.

- Testing: the `test_oracle/` harness (C 2.10.04 via swisseph.dart) is
  **parked** with a package-level skip, because no SE3 oracle with Dart
  bindings exists yet. Four cross-validation groups that SE3 moved were
  re-recorded from the engine as regression goldens
  (`tool/rerecord_cross_validation.dart`). SE3 has no Moshier, so no C build
  can reproduce them.

## 0.4.0

- Bumps the pinned `swisseph-ffi` revision from `f2f2045` (swisseph-rs 0.2.1) to
  `c45fd26` (swisseph-rs **0.3.0**, a port of Swiss Ephemeris **2.10.04**). The FFI
  symbol surface is unchanged; `engineVersion` now reports `0.3.0`.

- **New `DeltaTModel.stephensonEtc2020`** (Morrison, Stephenson, Hohenkerk &
  Zawilski 2020), and it is now the **default**: `AstroModels()` defaults
  `deltaT` to it (was `stephensonEtc2016`), matching the engine default. The
  tidal-acceleration default is now DE441 (was DE431), and the default JPL file
  is `de441.eph`.

- **Results change** — not just for the new model:
  - **Every `*Ut` result before 1962 moves**, because UT → TT changes. The Moon
    moves most, by up to ~100″. Modern dates shift slightly too: the delta-T
    table now runs to 2033 (e.g. delta T for 2024-06-15 changes by ~0.1 s, which
    moves `utcToJd`'s UT1, Mars by ~1e-7° and the Moon by ~5e-6° at a 2023 date). To keep the old values, pass
    `AstroModels(deltaT: DeltaTModel.stephensonEtc2016)` in `EphemerisConfig`.
  - **House cusp speeds** (`housesEx2` and friends with `CalcFlags.speed`) follow
    C 2.10.04's `swehouse.c` fixes. Placidus cusp speeds at mid latitudes can
    change by several °/day.
  - Calling `calc`/`calcUt` with `baryctr` under Moshier now throws
    **`CErrorException`** with C's exact message ("barycentric Moshier positions
    are not supported."). It used to throw `UnsupportedFlagsException`.
  - Fixed stars: when `sefstars.txt` has several records with the same name, the
    first one is used (as in C; it used to be the last). `%` wildcard matches
    come in sorted order.
  - `.se1` file selection and JPL → Moshier fallback follow C 2.10.04. A partial
    `.se1` set (e.g. no `semo_*.se1`) no longer makes the whole engine fall back
    to Moshier; the fallback happens per file and shows in `flagsUsed`.
  - `swe_deltat.txt` / `sedeltat.txt` in the ephemeris path are now read and
    override/extend the built-in delta-T table, as in C.
  - Upstream also changed `SplitDegFlags.NAKSHATRA` handling in core
    `split_degrees`. That function is not exposed over FFI, so the Dart API is
    unaffected.

- `wasm/build.sh` linked a **stale engine**: newer cargo writes the archive to
  `build/swisseph-ffi/<hash>/out/`, but the script took the first
  `deps/libswisseph_ffi-*.a` it found, which was an older pin's. It now takes the
  newest archive in either location. The committed `wasm/swisseph_ffi.{js,wasm}`
  are rebuilt from the new pin.

## 0.3.3

- Bumps the pinned `swisseph-ffi` revision from `d8ef3bb` (swisseph-rs 0.1.8) to
  `f2f2045` (0.2.1). No API change, no Dart code change — the FFI symbol surface is
  byte-for-byte identical between the two revisions; only the underlying numerics
  change. Two upstream bug fixes flow through:

  - **`fixstar2Ut` now reports the plausibilized `flagsUsed`** (swisseph-rs 0.2.1).
    Previously the UT-domain fixed-star call echoed the raw input flags, dropping the
    resolved ephemeris bit and `NONUT` for sidereal — so `flagsUsed` disagreed with
    `calcUt` for the same input and with the C `swe_fixstar2_ut` retflag. It now
    matches both (e.g. input `SPEED` → `SWIEPH|SPEED`, `SIDEREAL|SPEED` →
    `SIDEREAL|SPEED|NONUT|SWIEPH`). Positions are unchanged. The TT-domain `fixstar2`
    still echoes the raw input, faithful to C's `swe_fixstar2`.

  - **House cusps/angles at extreme latitudes** (swisseph-rs 0.2.0). Some house
    systems produced divergent cusp/angle speeds near the ecliptic–horizon tangency;
    those speeds are now capped, and an extreme-latitude edge case is corrected.

  If you build for web, **rebuild the WASM artifacts** (`wasm/build.sh`) before
  publishing: the committed `wasm/swisseph_ffi.{js,wasm}` are prebuilt binaries and
  do not pick up the new revision automatically.

## 0.3.2

- Apple platform (macOS/iOS) native builds now work out of the box. Two gaps
  blocked them:
  - `_rustTarget` returned `null` for `OS.macOS`, so a macOS build never
    cross-compiled to a Rust target. It now maps `arm64`/`x64` to
    `aarch64-apple-darwin`/`x86_64-apple-darwin`, mirroring the existing iOS
    handling.
  - `cargo` and `rustup` were invoked by bare name, resolved via `PATH`.
    Xcode's build-phase sandbox runs with a minimal `PATH` that excludes
    `~/.cargo/bin`, so the toolchain was "not found" mid-build even when
    installed. Both are now resolved through `_rustTool`, which prefers the
    rustup default install location (`~/.cargo/bin/<name>`) and falls back to
    the bare name (PATH) elsewhere, so non-Apple builds are unaffected.

  This removes the need for downstream apps to carry a `dependency_overrides`
  fork of this package just to build for Apple platforms.

## 0.3.1

- The native build no longer requires SSH credentials. `rust/Cargo.toml` reached its
  `swisseph-ffi` dependency over `ssh://git@github.com/...`, which demands a key even
  though `ninthhousestudios/swisseph-rs` is a public repository — so on any machine
  without a GitHub SSH key on the agent (a fresh Windows box, a CI runner), the native
  assets build died with `spurious network error ... exit code 128` followed by
  `failed to get 'swisseph-ffi' as a dependency`. The dependency now uses
  `https://github.com/ninthhousestudios/swisseph-rs` at the same pinned rev `d8ef3bb`,
  which fetches anonymously via both cargo's bundled libgit2 and the `git` CLI.

  No API change and no rebuilt binary — the compiled Rust is byte-for-byte the same
  revision. If you hit the build failure above on 0.3.0, upgrading is the whole fix;
  no `.cargo/config.toml`, git `insteadOf` rewrite, or deploy key is needed.

## 0.3.0

- The web WASM artifacts now ship as Flutter package assets. `wasm/swisseph_ffi.js`
  and `wasm/swisseph_ffi.wasm` are declared under a `flutter: assets:` block, so a
  Flutter consumer receives both files from the resolved `swisseph_rs` version with
  no copy step, and the new `wasmAssetPath` constant names where the bundler puts
  them: `await initializeWasm(wasmAssetPath)`.

  **Delete any vendored `web/swisseph_ffi.js` / `web/swisseph_ffi.wasm` from your
  app.** Hand-copied glue was the only delivery mechanism through 0.2.9 and it had
  no link to the version in `pubspec.yaml`: bumping the dependency updated the Dart
  loader in `lib/` and left the copied binaries untouched. That is why the 0.2.8
  fix for the resizable-`ArrayBuffer` class of bug (Web Crypto and `TextDecoder`
  both reject views onto a growable `WebAssembly.Memory`) did not reach an app whose
  pubspec already said `^0.2.9` — the pubspec bump was never the delivery path. The
  failure is web-only, release-only and browser-version-dependent (older embedded
  Chromium still hands out a non-resizable buffer), and the `.wasm` is byte-identical
  across 0.2.7–0.2.9 because the fixes are glue-only, so "the wasm didn't change" is
  true and useless as a diagnostic. Bundled assets make the skew unrepresentable
  instead of detectable.

  Cost: Flutter's asset system has no per-platform filtering, so every consumer
  carries ~924 KB on every platform, including native builds that never load it.

  Non-Flutter web consumers (plain `package:web` apps, no asset bundler) still copy
  both files and pass their own path; `initializeWasm` is unchanged.

## 0.2.9

- Bumped swisseph-ffi to `d8ef3bb` (swisseph-rs 0.1.8), which fixes an
  infinite Newton loop in crossing refinement against DE441 ephemeris files.
  0.1.6 introduced that fix along with `swisseph::Error::NoConvergence`, which
  the FFI now maps to the new append-only code `-17`, surfaced in Dart as
  `NoConvergenceException`. 0.1.7 and 0.1.8 carry that mapping plus a
  correction to the generated C header's `swisseph_azalt` signature; neither
  changes an ABI this package consumes.
- Added `NoConvergenceException`, the counterpart to
  `swisseph::Error::NoConvergence`. It joins the `SweException` hierarchy, so
  exhaustive switches over `SweException` need a new arm.

## 0.2.8

- Fixed web builds throwing `TypeError: The provided ArrayBufferView value
  must not be resizable` on every `Ephemeris` construction in current Chrome.
  Under `ALLOW_MEMORY_GROWTH`, WASM memory is exposed as a resizable
  ArrayBuffer, and Web Crypto rejects views backed by one — so the engine's
  first entropy request (16 bytes, inside `swisseph_new`) threw. The WASM
  module loaded fine, so the failure landed on first use rather than at
  startup. Fixed at the source via an `--js-library` override of Emscripten's
  `$initRandomFill` (`wasm/lib-random-fill.js`), so generated glue fills a
  plain buffer and copies. The `.wasm` binary is unchanged.
- Fixed `initializeWasm()` hanging forever instead of throwing when the glue
  script fails to load. The pre-load used `modulePath` verbatim while
  `wasm_ffi` resolves an extensionless path to `<path>.js`, so the documented
  default (`'swisseph_ffi'`) fetched a 404; awaiting only `onLoad` then hung
  indefinitely. The pre-load now mirrors the extension resolution and rejects
  on load error.
- Fixed `initializeWasm()` appending a second `.js` to glue URLs that carry a
  query string, e.g. a cache-busted `swisseph_ffi.js?v=1`. The extension is
  now resolved from the parsed URI's last path segment, matching how
  `wasm_ffi` decides.
- Fixed `loadEpheFile()`/MEMFS being silently dead when `initializeWasm()`
  was given a `..`-relative `modulePath`. `wasm_ffi`'s script dedup compares
  a tag's *resolved* URL against the raw string with `endsWith`, so any
  relative path got a second glue tag injected; the re-executed glue stripped
  the module-capture wrapper and every MEMFS call threw
  `StateError('Emscripten module not available.')`. The capture is now an
  accessor property on `globalThis` that survives any number of glue
  executions, and only the active initialization attempt may publish a
  module — a post-initialization consumer instantiating the glue for its own
  purposes can no longer redirect this package's filesystem handle.
- Fixed the glue's string decoding throwing `TypeError: The provided
  ArrayBuffer value must not be resizable` for strings longer than 16 bytes
  (same Chrome resizable-memory change as above — `TextDecoder` refuses
  views into a resizable heap). The Swiss-file path was the first to return
  a string that long. Patched via an idempotent post-processing step in
  `wasm/build.sh` (`.slice()` instead of `.subarray()` when the heap is
  resizable), matching what newer Emscripten does upstream.
- `initializeWasm()` is now bounded end to end: 30 s for the glue script
  load and 60 s for module instantiation (which includes the sibling `.wasm`
  fetch), each failing with a `TimeoutException` instead of hanging on a
  server that accepts the connection and never responds. A failed
  initialization releases the single-flight latch, so it may be retried.

Web consumers who added a `crypto.getRandomValues` workaround to their
`index.html` for the resizable-buffer error can remove it after upgrading;
the fix now ships inside the package's WASM glue.

Note for anyone else shipping an Emscripten module: this is not specific to
this package. emcc 6.0.2 still emits an unguarded
`crypto.getRandomValues(HEAPU8.subarray(...))` for non-`SHARED_MEMORY`
builds, so any module built with `ALLOW_MEMORY_GROWTH` hits it on current
Chrome. Bumping the Emscripten SDK does not fix it.

## 0.2.7

- Fixed `nodAps`/`nodApsUt` for numbered asteroids (e.g. Eros 433) with the
  Swiss ephemeris backend. The internal position provider was constructed with
  empty asteroid and planet-moon file lists, causing `EphemerisNotAvailable`
  errors. Also includes `calcPctr` alias normalization for asteroid bodies.
  Bumped swisseph-ffi to `a4cf744`.

## 0.2.6

- Fixed `calcPctr` for main asteroid bodies (Chiron, Pholus, Ceres, Pallas,
  Juno, Vesta). The internal position provider was missing the main asteroid
  file set, causing `BeyondEphemerisLimits` errors for these bodies even when
  `.se1` files were present. Bumped swisseph-ffi to `c3c27cb`.

## 0.2.5

- Fixed asteroid file parsing for MPC numbers > 22767 (e.g. Quaoar 50000).
  2-byte `ipl[]` entries were sign-extended from i16, wrapping body IDs above
  32767 to negative values and causing "ephemeris not available" errors despite
  valid files on disk. Bumped swisseph-ffi to `b6a9f82`.

## 0.2.4

- **Breaking:** `getAyanamsaEx`, `getAyanamsaExWithConfig`, and
  `getAyanamsaUt` now return `({double ayanamsa, CalcFlags flagsUsed})`
  instead of bare `double`, exposing ephemeris-fallback information.

## 0.2.3

- Added `siderealTime` and `siderealTime0` methods on `Ephemeris` for
  Greenwich Apparent Sidereal Time (GAST).
- Added `cotrans` and `cotransWithSpeed` free functions for ecliptic ↔
  equatorial coordinate transformation.
- Bumped swisseph-ffi to `64bc1533` (adds `swisseph_cotrans` /
  `swisseph_cotrans_sp` FFI exports).

## 0.2.2

- Build hook: Android and iOS cross-compilation support. Maps
  `targetOS`/`targetArchitecture` to Rust target triples, wires the NDK
  clang linker for Android, and fails early with an actionable message
  when a `rustup` target is missing. Desktop path unchanged.

## 0.2.1

- Fixed web: `loadEpheFile` threw "Emscripten module not available" because
  the raw Emscripten module instance was never stored for `getEmscriptenFS()`.
  `initializeWasm` now pre-loads the glue script and wraps the factory to
  capture the module in `__swissephRsModule` before `DynamicLibrary.open`
  consumes it.
- Added `web` dependency (used by `loader_web.dart` for script injection).

## 0.2.0

- Added `fixstar2WithConfig` and `fixstar2UtWithConfig` for per-call sidereal
  and topocentric overrides on fixed-star computations.

## 0.1.1

- Added proper copyright notes to LICENSE and source files.

## 0.0.1-dev

- Initial development release.
- Full transliteration of the swisseph-rs Rust API: positions, houses,
  ayanamsa, eclipses, occultations, rise/set, crossings, fixed stars,
  heliacal, phenomena, nodes/orbits, horizon, refraction, date/time.
- Native platforms via Cargo build hook.
- Web platform via prebuilt wasm artifact.
- Cross-isolate engine sharing via `Ephemeris.share()`.

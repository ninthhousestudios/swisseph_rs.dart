# swisseph_rs

Idiomatic Dart transliteration of the [swisseph-rs](https://github.com/ninthhousestudios/swisseph-rs)
Rust API — typed, stateless, isolate-safe Swiss Ephemeris bindings via FFI.

Every public Dart symbol mirrors exactly one `swisseph::*` counterpart
(camelCased), documented with a `/// Counterpart:` dartdoc line. Deviations
from the Rust API follow named
[systematic divergences](https://github.com/ninthhousestudios/swisseph_rs.dart/blob/main/CONTEXT.md)
(thrown exceptions instead of `Result<T, E>`, extension-type flags instead of
bitflags, etc.).

**Engine version.** swisseph_rs 0.6.x binds swisseph-rs 0.5.0, a pure-Rust
port of Swiss Ephemeris **SE3 3.02.00**. 0.5.x bound SE3 3.00.01; earlier
releases (≤ 0.4.x) bound ports of C 2.10.x. SE3 changes default results; see
the CHANGELOG.

## Quick start

```dart
import 'package:swisseph_rs/swisseph_rs.dart';

void main() {
  final eph = Ephemeris(const EphemerisConfig());

  // Sun position at J2000.0
  final sun = eph.calcUt(
    const JdUt1(2451545.0),
    Body.sun,
    CalcFlags.speed,
  );
  print('Sun longitude: ${sun.longitude}');
  print('Sun speed: ${sun.longitudeSpeed} deg/day');

  // Houses for Delhi
  final houses = eph.houses(
    const JdUt1(2451545.0),
    28.6139,  // latitude
    77.2090,  // longitude
    HouseSystem.placidus,
  );
  print('Ascendant: ${houses.ascmc.ascendant}');

  eph.close();
}
```

## Features

- **Typed API** — `JdUt1`/`JdTt` extension types prevent time-scale mixups;
  `Body`, `CalcFlags`, `HouseSystem`, and 47 `SiderealMode` variants are
  all typed enums or extension types.
- **Immutable configuration** — `EphemerisConfig` is `const`-constructible.
  Sidereal, topographic, and ephemeris-source settings are per-call via
  `*WithConfig` variants, not mutable state.
- **Isolate-safe sharing** — `ephemeris.share()` returns a token sendable
  to another isolate. The underlying engine is refcounted (`Arc`); any close
  order is safe.
- **Native + Web** — Cargo build hook compiles the Rust engine for native
  platforms. Web uses a prebuilt wasm artifact with `initializeWasm()` +
  `loadEpheFile()` for MEMFS-backed ephemeris data.
- **Moshier without files** — `EphemerisSource.moshier` (the default) works
  without any ephemeris files. Point `ephePath` at Swiss Ephemeris data files
  and select `EphemerisSource.swiss` for higher precision. Since SE3 a Swiss or
  JPL request whose files are missing fails (`EphemerisNotAvailableException`,
  `BeyondEphemerisLimitsException`) instead of silently falling back to Moshier.
- **Optional embedded ephemeris (native)** — the engine can compile in
  sepl_12/18.se3 (1200–2400 CE, ~4.6 MB), so a Swiss config needs no files in
  that range; on-disk files still win. Off by default. Opt in from your app's
  pubspec:

  ```yaml
  hooks:
    user_defines:
      swisseph_rs:
        embedded_ephe: true
  ```

  The prebuilt web wasm never includes it; web apps load files with
  `loadEpheFile()`.
- **Optional embedded fixed stars** — the engine can compile in the upstream
  `sefstars.txt` (1351 stars, ~133 KB), so `fixstar2*` resolve stars by name,
  designation or number without the file; a `sefstars.txt` in `ephePath` still
  replaces them. Without it and without the file, only the 8 ayanamsa
  reference stars resolve. Off by default on native; opt in with
  `embedded_stars: true` under the same `user_defines` key. The prebuilt web
  wasm **includes** it, so web apps need not load `sefstars.txt`.

## API overview

### Ephemeris (instance methods)

| Family | Methods |
|---|---|
| Positions | `calcUt`, `calc`, `calcUtWithConfig`, `calcWithConfig`, `calcPctr` |
| Houses | `houses`, `housesEx2`, `gauquelinSector`, `gauquelinSectorGeometric` |
| Ayanamsa | `getAyanamsa`, `getAyanamsaUt`, `getAyanamsaEx`, `getAyanamsaExWithConfig` |
| Eclipses | `solEclipseWhenGlob`, `solEclipseWhenLoc`, `solEclipseWhere`, `solEclipseHow`, `lunEclipseWhen`, `lunEclipseWhenLoc`, `lunEclipseHow` |
| Occultations | `lunOccultWhenGlob`, `lunOccultWhenLoc`, `lunOccultWhere` |
| Rise/set | `riseTrans`, `riseTransTrueHor` |
| Crossings | `solcross`, `solcrossUt`, `mooncross`, `mooncrossUt`, `mooncrossNode`, `mooncrossNodeUt`, `helioCross`, `helioCrossUt` |
| Fixed stars | `fixstar2`, `fixstar2Ut`, `fixstar2Mag` |
| Heliacal | `heliacalUt`, `heliacalPhenoUt`, `visLimitMag`, `heliacalAngle`, `topoArcusVisionis` |
| Phenomena | `phenoUt`, `pheno`, `phenoUtWithConfig`, `phenoWithConfig` |
| Nodes/orbits | `nodApsUt`, `nodAps`, `getOrbitalElements`, `orbitMaxMinTrueDistance` |
| Horizon | `azalt`, `azaltRev` |
| Date/time | `deltaT`, `timeEqu`, `lmtToLat`, `latToLmt`, `utcToJd`, `jdetToUtc`, `jdut1ToUtc` |
| Utility | `getPlanetName`, `close`, `share` |

### Free functions

`julday`, `revjul`, `dateConversion`, `dayOfWeek`, `utcTimeZone`,
`splitDegrees`, `normalizeDegrees`, `housesArmc`, `housePos`, `houseName`,
`getAyanamsaName`, `refrac`, `refracExtended`, `engineVersion`

## Platform support

| Platform | Mechanism |
|---|---|
| Linux, macOS, Windows | Cargo build hook compiles `swisseph-ffi` from source |
| Web | `initializeWasm(wasmAssetPath)` + prebuilt `.wasm` artifact |
| iOS, Android | Cargo build hook (same as desktop) |

## Web setup

The package declares `wasm/swisseph_ffi.js` and `wasm/swisseph_ffi.wasm` as
Flutter assets, so a Flutter app gets both files from the resolved
`swisseph_rs` version automatically. There is nothing to copy:

```dart
import 'package:swisseph_rs/swisseph_rs.dart';

await initializeWasm(wasmAssetPath);   // assets/packages/swisseph_rs/wasm/swisseph_ffi.js
```

Pass `wasmAssetPath` rather than hardcoding the string — that is what keeps the
glue and the Dart loader on one version.

> **Upgrading from ≤ 0.2.9:** delete the vendored `web/swisseph_ffi.js` and
> `web/swisseph_ffi.wasm` from your app. Those copies were unversioned, so a
> `swisseph_rs` bump updated the Dart loader and left the binaries stale — the
> exact failure this replaces. A leftover copy is dead weight at best, and if
> you keep passing `'swisseph_ffi.js'` you are still running whatever glue you
> last copied.

Every consumer carries the ~856 KB `.wasm` on *every* platform: Flutter's asset
system has no per-platform filtering, so a native desktop/mobile build ships a
blob it never loads (~924 KB, gzips to ~390 KB).

**Non-Flutter web apps** (plain `package:web` / `build_web_compilers`) have no
asset bundler. Copy both files out of the resolved package into whatever
directory you serve, and pass that path:

```dart
await initializeWasm('swisseph_ffi.js');
```

Both files must sit in the same directory — the Emscripten glue resolves its
`.wasm` relative to its own script URL.

## Testing

```bash
dart test                         # unit, integration, totality (84 tests)
SWE_EPHE_PATH=ephe dart test      # includes Swiss Ephemeris file tests
dart test -t stress               # 100-isolate stress test (~30 min)
```

### Differential (oracle) tests

The `test_oracle/` directory contains differential tests that compare
swisseph_rs against [swisseph.dart](https://github.com/ninthhousestudios/swisseph.dart)
(the C-based Swiss Ephemeris bindings, C 2.10.04). Since 0.5.0 the engine is
SE3 3.00, which changes results by design, so the harness is **parked**
(package-level skip in `test_oracle/dart_test.yaml`) until an SE3 C oracle
with Dart bindings is available. It is its own package:

```
cd test_oracle && SWE_EPHE_PATH=../ephe dart test   # reports all skipped
```

## License

AGPL-3.0-or-later. See [LICENSE](LICENSE).

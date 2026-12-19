// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 Ninth House Studios LLC

import 'dart:io' show Directory, Platform;

import 'package:swisseph_rs/swisseph_rs.dart';
import 'package:test/test.dart';

void main() {
  group('Ephemeris lifecycle', () {
    test('constructs with Moshier (no files needed)', () {
      final eph = Ephemeris(const EphemerisConfig());
      addTearDown(eph.close);
    });

    test('close() is idempotent', () {
      final eph = Ephemeris(const EphemerisConfig());
      eph.close();
      eph.close();
    });

    test('use-after-close throws StateError', () {
      final eph = Ephemeris(const EphemerisConfig());
      eph.close();
      expect(
        () => eph.calcUt(const JdUt1(2451545.0), Body.sun, CalcFlags.speed),
        throwsStateError,
      );
    });

    test('bad ephePath throws FileNotFoundException', () {
      expect(
        () => Ephemeris(
          const EphemerisConfig(
            ephemerisSource: EphemerisSource.swiss,
            ephePath: '/nonexistent/path',
          ),
        ),
        throwsA(isA<FileNotFoundException>()),
      );
    });

    // The engine is built without embedded-ephe unless the consuming app
    // opts in (hook user-define `embedded_ephe`), so a Swiss config needs an
    // ephe path. Consumers offering Moshier/Swiss/JPL as distinct sources
    // rely on this (swisseph-rs-dart/66).
    test('Swiss source without ephePath is rejected (no embedded-ephe)', () {
      expect(
        () => Ephemeris(
          const EphemerisConfig(ephemerisSource: EphemerisSource.swiss),
        ),
        throwsA(isA<FileFormatException>()),
      );
    });

    // embedded-stars is opt-in on native (hook user-define `embedded_stars`),
    // so without sefstars.txt only the 8 ayanamsa reference stars resolve.
    // The prebuilt web wasm does include the stars (web_test.dart)
    // (swisseph-rs-dart/69).
    test(
      'fixed star outside the ayanamsa set needs sefstars.txt (no embedded-stars)',
      () {
        final eph = Ephemeris(const EphemerisConfig());
        addTearDown(eph.close);
        expect(
          () =>
              eph.fixstar2Ut('Sirius', const JdUt1(2451545.0), CalcFlags.none),
          throwsA(isA<FileFormatException>()),
        );
      },
    );

    // SE3: a missing Swiss file is an error, not a silent Moshier fallback.
    test('Swiss source with missing files does not fall back to Moshier', () {
      final dir = Directory.systemTemp.createTempSync('swe_empty_ephe');
      addTearDown(() => dir.deleteSync(recursive: true));
      final eph = Ephemeris(
        EphemerisConfig(
          ephemerisSource: EphemerisSource.swiss,
          ephePath: dir.path,
        ),
      );
      addTearDown(eph.close);
      expect(
        () => eph.calcUt(
          const JdUt1(2451545.0),
          Body.sun,
          CalcFlags.speed | CalcFlags.swiEph,
        ),
        throwsA(isA<EphemerisNotAvailableException>()),
      );
    });
  });

  group('engineVersion', () {
    test('returns non-empty string', () {
      expect(engineVersion, isNotEmpty);
    });
  });

  group('calcUt Sun longitude', () {
    late Ephemeris eph;

    setUp(() {
      eph = Ephemeris(const EphemerisConfig());
    });

    tearDown(() => eph.close());

    test('Moshier: Sun at J2000 epoch', () {
      final result = eph.calcUt(
        const JdUt1(2451545.0),
        Body.sun,
        CalcFlags.speed,
      );
      // Moshier Sun at J2000.0 (2000-01-01 12:00 UT).
      // Positional agreement class: 1e-9°.
      expect(result.longitude, closeTo(280.36891967534336, 1e-9));
      expect(result.longitudeSpeed, closeTo(1.0194320944233946, 1e-9));
      expect(result.distance, closeTo(0.9833276448202026, 1e-12));
    });

    test('Moshier: Sun returns speed components when SPEED flag set', () {
      final result = eph.calcUt(
        const JdUt1(2451545.0),
        Body.sun,
        CalcFlags.speed,
      );
      expect(result.longitudeSpeed, isNot(0.0));
    });

    test('Moshier: Moon returns reasonable longitude', () {
      final result = eph.calcUt(
        const JdUt1(2451545.0),
        Body.moon,
        CalcFlags.speed,
      );
      expect(result.longitude, greaterThanOrEqualTo(0));
      expect(result.longitude, lessThan(360));
      expect(result.longitudeSpeed, closeTo(13.0, 2.0));
    });

    test('Swiss-file: Sun at J2000 epoch', () {
      final ephePath = Platform.environment['SWE_EPHE_PATH'];
      if (ephePath == null) {
        markTestSkipped('SWE_EPHE_PATH not set');
        return;
      }
      final swissEph = Ephemeris(
        EphemerisConfig(
          ephemerisSource: EphemerisSource.swiss,
          ephePath: ephePath,
        ),
      );
      addTearDown(swissEph.close);
      final result = swissEph.calcUt(
        const JdUt1(2451545.0),
        Body.sun,
        CalcFlags.speed | CalcFlags.swiEph,
      );
      // Swiss-file Sun at J2000.0. Positional agreement class: 1e-9°.
      //
      // Data-dependent golden, recorded from the SE3 C oracle
      // (package:swisseph3 3.2.0, SE 3.02.00) reading the same ephe/: the
      // engine and SE3 both prefer sepl_18.se3 ("Created for Astrodienst in
      // Switzerland 2026/11/21 13:55:04, based on JPL Ephemeris DE441")
      // over sepl_18.se1 (swisseph-rs-dart/67).
      //
      // History: DE431 -> DE441 (.se1, 2026/05/26) moved this longitude by
      // ~2.9e-8°; .se1 -> .se3 (2026/11/21) by ~1.5e-7°. Both exceed the
      // agreement class. Re-record from the oracle -- do not loosen the
      // tolerance -- if ephe/ is upgraded again.
      expect(result.longitude, closeTo(280.3689185203509, 1e-9));
      expect(result.longitudeSpeed, closeTo(1.0194340371831432, 1e-9));
    });
  });

  // SE3 3.00.01 (swisseph-rs 0.4.1): heliacal events need a sunrise/sunset,
  // so latitudes at or beyond 90° − obliquity − 0.6° (~66° N/S) are rejected.
  group('heliacalUt latitude limit', () {
    late Ephemeris eph;
    setUp(() => eph = Ephemeris(const EphemerisConfig()));
    tearDown(() => eph.close());

    HeliacalEvent at(double geolat) => eph.heliacalUt(
      const JdUt1(2451545.0),
      'venus',
      HeliacalEventType.morningFirst,
      CalcFlags.mosEph,
      HeliacalFlags.none,
      geolon: 0,
      geolat: geolat,
    );

    test('rejects 70° N', () {
      expect(() => at(70), throwsA(isA<CErrorException>()));
    });

    test('computes at 50° N', () {
      expect(at(50).startVisible, greaterThan(2451545.0));
    });
  });
}

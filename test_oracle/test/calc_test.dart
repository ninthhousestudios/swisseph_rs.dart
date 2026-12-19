// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 Ninth House Studios LLC

import 'package:swisseph3/swisseph3.dart' as swe;
import 'package:swisseph_rs/swisseph_rs.dart';
import 'package:test/test.dart';

import 'src/agreement.dart';
import 'src/oracle.dart';
import 'src/swiss.dart';

const _calcResultFields = {
  'longitude',
  'latitude',
  'distance',
  'longitudeSpeed',
  'latitudeSpeed',
  'distanceSpeed',
};

final _positionalSpec = ComparisonSpec<CalcResult, OracleCalcResult>([
  FieldPairSpec(
    'longitude',
    (r) => r.longitude,
    (o) => o.longitude,
    AgreementClass.positional,
  ),
  FieldPairSpec(
    'latitude',
    (r) => r.latitude,
    (o) => o.latitude,
    AgreementClass.positional,
  ),
  FieldPairSpec(
    'distance',
    (r) => r.distance,
    (o) => o.distance,
    AgreementClass.positional,
  ),
  FieldPairSpec(
    'longitudeSpeed',
    (r) => r.longitudeSpeed,
    (o) => o.longitudeSpeed,
    AgreementClass.positional,
  ),
  FieldPairSpec(
    'latitudeSpeed',
    (r) => r.latitudeSpeed,
    (o) => o.latitudeSpeed,
    AgreementClass.positional,
  ),
  FieldPairSpec(
    'distanceSpeed',
    (r) => r.distanceSpeed,
    (o) => o.distanceSpeed,
    AgreementClass.positional,
  ),
], _calcResultFields);

final _pctrSpec = ComparisonSpec<CalcResult, OracleCalcResult>([
  FieldPairSpec(
    'longitude',
    (r) => r.longitude,
    (o) => o.longitude,
    AgreementClass.boundary,
    tolerance: 1e-8,
    boundaryArtifact: 'planetocentric subtraction amplification',
  ),
  FieldPairSpec(
    'latitude',
    (r) => r.latitude,
    (o) => o.latitude,
    AgreementClass.boundary,
    tolerance: 1e-8,
    boundaryArtifact: 'planetocentric subtraction amplification',
  ),
  FieldPairSpec(
    'distance',
    (r) => r.distance,
    (o) => o.distance,
    AgreementClass.boundary,
    tolerance: 1e-8,
    boundaryArtifact: 'planetocentric subtraction amplification',
  ),
  FieldPairSpec(
    'longitudeSpeed',
    (r) => r.longitudeSpeed,
    (o) => o.longitudeSpeed,
    AgreementClass.boundary,
    tolerance: 1e-8,
    boundaryArtifact: 'planetocentric subtraction amplification',
  ),
  FieldPairSpec(
    'latitudeSpeed',
    (r) => r.latitudeSpeed,
    (o) => o.latitudeSpeed,
    AgreementClass.boundary,
    tolerance: 1e-8,
    boundaryArtifact: 'planetocentric subtraction amplification',
  ),
  FieldPairSpec(
    'distanceSpeed',
    (r) => r.distanceSpeed,
    (o) => o.distanceSpeed,
    AgreementClass.boundary,
    tolerance: 1e-8,
    boundaryArtifact: 'planetocentric subtraction amplification',
  ),
], _calcResultFields);

final _topoSpec = ComparisonSpec<CalcResult, OracleCalcResult>([
  FieldPairSpec(
    'longitude',
    (r) => r.longitude,
    (o) => o.longitude,
    AgreementClass.positional,
  ),
  FieldPairSpec(
    'latitude',
    (r) => r.latitude,
    (o) => o.latitude,
    AgreementClass.positional,
  ),
  FieldPairSpec(
    'distance',
    (r) => r.distance,
    (o) => o.distance,
    AgreementClass.positional,
  ),
  FieldPairSpec(
    'longitudeSpeed',
    (r) => r.longitudeSpeed,
    (o) => o.longitudeSpeed,
    AgreementClass.boundary,
    tolerance: 1e-7,
    boundaryArtifact: 'SPEED3 topocentric 3-point differentiation',
  ),
  FieldPairSpec(
    'latitudeSpeed',
    (r) => r.latitudeSpeed,
    (o) => o.latitudeSpeed,
    AgreementClass.boundary,
    tolerance: 1e-7,
    boundaryArtifact: 'SPEED3 topocentric 3-point differentiation',
  ),
  FieldPairSpec(
    'distanceSpeed',
    (r) => r.distanceSpeed,
    (o) => o.distanceSpeed,
    AgreementClass.boundary,
    tolerance: 1e-7,
    boundaryArtifact: 'SPEED3 topocentric 3-point differentiation',
  ),
], _calcResultFields);

void main() {
  late Ephemeris eph;
  late Oracle oracle;

  setUpAll(() {
    eph = Ephemeris(
      EphemerisConfig(
        ephemerisSource: EphemerisSource.swiss,
        ephePath: ephePath,
      ),
    );
    oracle = Oracle();
  });

  tearDownAll(() {
    eph.close();
    oracle.close();
  });

  // -----------------------------------------------------------------------
  // Direct mapping: calc (TT)
  // -----------------------------------------------------------------------

  group('Direct mapping: calc', () {
    test('Sun at J2000 epoch', () {
      const jd = JdTt(2451545.0);
      final actual = eph.calc(jd, Body.sun, CalcFlags.speed);
      final expected = oracle.calc(jd.value, swe.SE_SUN, swe.SEFLG_SPEED);
      _positionalSpec.compare(actual, expected);
    });

    test('Moon at J2000 epoch', () {
      const jd = JdTt(2451545.0);
      final actual = eph.calc(jd, Body.moon, CalcFlags.speed);
      final expected = oracle.calc(jd.value, swe.SE_MOON, swe.SEFLG_SPEED);
      _positionalSpec.compare(actual, expected);
    });

    test('Mars at arbitrary date', () {
      const jd = JdTt(2460000.5);
      final actual = eph.calc(jd, Body.mars, CalcFlags.speed);
      final expected = oracle.calc(jd.value, swe.SE_MARS, swe.SEFLG_SPEED);
      _positionalSpec.compare(actual, expected);
    });

    // Speed date sweep (the swisseph-rs/289 probe). Before the 0.5.1 fix,
    // speeds differed by up to ~1e-8 °/day at most epochs but agreed exactly
    // at some, so a single date can pass by luck. Half-day steps around
    // JD 2460000.5 cover both kinds of epoch.
    for (final (name, body, seBody) in [
      ('Mars', Body.mars, swe.SE_MARS),
      ('Venus', Body.venus, swe.SE_VENUS),
      ('Jupiter', Body.jupiter, swe.SE_JUPITER),
    ]) {
      test('$name speed sweep JD 2459997.5..2460003.0', () {
        for (var i = 0; i < 12; i++) {
          final jd = JdTt(2459997.5 + i * 0.5);
          final actual = eph.calc(jd, body, CalcFlags.speed);
          final expected = oracle.calc(jd.value, seBody, swe.SEFLG_SPEED);
          _positionalSpec.compare(actual, expected);
        }
      });
    }
  });

  // -----------------------------------------------------------------------
  // Flag matrix: calc
  // -----------------------------------------------------------------------

  group('Flag matrix: calc', () {
    const jd = JdTt(2451545.0);
    const body = Body.sun;
    const oracleBody = swe.SE_SUN;

    test('equatorial', () {
      final flags = CalcFlags.speed | CalcFlags.equatorial;
      final actual = eph.calc(jd, body, flags);
      final expected = oracle.calc(
        jd.value,
        oracleBody,
        swe.SEFLG_SPEED | swe.SEFLG_EQUATORIAL,
      );
      _positionalSpec.compare(actual, expected);
    });

    test('xyz', () {
      final flags = CalcFlags.speed | CalcFlags.xyz;
      final actual = eph.calc(jd, body, flags);
      final expected = oracle.calc(
        jd.value,
        oracleBody,
        swe.SEFLG_SPEED | swe.SEFLG_XYZ,
      );
      _positionalSpec.compare(actual, expected);
    });

    test('radians', () {
      final flags = CalcFlags.speed | CalcFlags.radians;
      final actual = eph.calc(jd, body, flags);
      final expected = oracle.calc(
        jd.value,
        oracleBody,
        swe.SEFLG_SPEED | swe.SEFLG_RADIANS,
      );
      _positionalSpec.compare(actual, expected);
    });

    test('heliocentric', () {
      const moonJd = JdTt(2451545.0);
      final flags = CalcFlags.speed | CalcFlags.helctr;
      final actual = eph.calc(moonJd, Body.mars, flags);
      final expected = oracle.calc(
        moonJd.value,
        swe.SE_MARS,
        swe.SEFLG_SPEED | swe.SEFLG_HELCTR,
      );
      _positionalSpec.compare(actual, expected);
    });

    test('barycentric', () {
      final flags = CalcFlags.speed | CalcFlags.baryctr;
      final actual = eph.calc(jd, body, flags);
      final expected = oracle.calc(
        jd.value,
        oracleBody,
        swe.SEFLG_SPEED | swe.SEFLG_BARYCTR,
      );
      _positionalSpec.compare(actual, expected);
    });

    test('barycentric rejects Moshier (engine-only: SE3 has no Moshier)', () {
      final moshierEph = Ephemeris(const EphemerisConfig());
      addTearDown(moshierEph.close);
      final flags = CalcFlags.speed | CalcFlags.baryctr;
      expect(
        () => moshierEph.calc(jd, body, flags),
        // swisseph-rs 0.3.0 (/211) reports C's exact swe_calc error as
        // Error::CError, no longer UnsupportedFlags.
        throwsA(
          isA<CErrorException>().having(
            (e) => e.toString(),
            'message',
            contains('barycentric Moshier positions are not supported.'),
          ),
        ),
      );
    });

    test('J2000', () {
      final flags = CalcFlags.speed | CalcFlags.j2000;
      final actual = eph.calc(jd, body, flags);
      final expected = oracle.calc(
        jd.value,
        oracleBody,
        swe.SEFLG_SPEED | swe.SEFLG_J2000,
      );
      _positionalSpec.compare(actual, expected);
    });

    test('noNut', () {
      final flags = CalcFlags.speed | CalcFlags.noNut;
      final actual = eph.calc(jd, body, flags);
      final expected = oracle.calc(
        jd.value,
        oracleBody,
        swe.SEFLG_SPEED | swe.SEFLG_NONUT,
      );
      _positionalSpec.compare(actual, expected);
    });

    test('truePos', () {
      final flags = CalcFlags.speed | CalcFlags.truePos;
      final actual = eph.calc(jd, body, flags);
      final expected = oracle.calc(
        jd.value,
        oracleBody,
        swe.SEFLG_SPEED | swe.SEFLG_TRUEPOS,
      );
      _positionalSpec.compare(actual, expected);
    });

    test('astrometric (noAberr | noGdefl)', () {
      final flags = CalcFlags.speed | CalcFlags.astrometric;
      final actual = eph.calc(jd, body, flags);
      final expected = oracle.calc(
        jd.value,
        oracleBody,
        swe.SEFLG_SPEED | swe.SEFLG_NOABERR | swe.SEFLG_NOGDEFL,
      );
      _positionalSpec.compare(actual, expected);
    });

    test('EclipticNutation pseudo-body', () {
      final actual = eph.calc(jd, Body.eclipticNutation, CalcFlags.none);
      final expected = oracle.calc(jd.value, swe.SE_ECL_NUT, 0);
      _positionalSpec.compare(actual, expected);
    });

    test('speed3 (explicit)', () {
      final actual = eph.calc(jd, body, CalcFlags.speed3);
      final expected = oracle.calc(jd.value, oracleBody, swe.SEFLG_SPEED3);
      // SPEED3 uses 3-point numeric differentiation — boundary class for speeds
      _topoSpec.compare(actual, expected);
    });

    test('icrs', () {
      final flags = CalcFlags.speed | CalcFlags.icrs;
      final actual = eph.calc(jd, body, flags);
      final expected = oracle.calc(
        jd.value,
        oracleBody,
        swe.SEFLG_SPEED | swe.SEFLG_ICRS,
      );
      _positionalSpec.compare(actual, expected);
    });

    test('dpsideps1980 (JPL Horizons mode)', () {
      final flags = CalcFlags.speed | CalcFlags.dpsideps1980;
      final actual = eph.calc(jd, body, flags);
      final expected = oracle.calc(
        jd.value,
        oracleBody,
        swe.SEFLG_SPEED | swe.SEFLG_JPLHOR,
      );
      _positionalSpec.compare(actual, expected);
    });

    test('jplHorApprox', () {
      final flags = CalcFlags.speed | CalcFlags.jplHorApprox;
      final actual = eph.calc(jd, body, flags);
      final expected = oracle.calc(
        jd.value,
        oracleBody,
        swe.SEFLG_SPEED | swe.SEFLG_JPLHOR_APPROX,
      );
      _positionalSpec.compare(actual, expected);
    });

    test('centerBody', () {
      final flags = CalcFlags.speed | CalcFlags.centerBody;
      final actual = eph.calc(jd, Body.moon, flags);
      final expected = oracle.calc(
        jd.value,
        swe.SE_MOON,
        swe.SEFLG_SPEED | swe.SEFLG_CENTER_BODY,
      );
      _positionalSpec.compare(actual, expected);
    });
  });

  // -----------------------------------------------------------------------
  // Engine-bit precedence
  // -----------------------------------------------------------------------

  // Engine-only (no oracle comparison): which engine serves a request whose
  // flag engine bit disagrees with the config source. SE3 has no Moshier, so
  // the Moshier legs cannot be oracle-checked; only flagsUsed is asserted.
  group('Engine-bit precedence (engine-only)', () {
    const jd = JdTt(2451545.0);
    late Ephemeris moshierEph;

    setUpAll(() => moshierEph = Ephemeris(const EphemerisConfig()));
    tearDownAll(() => moshierEph.close());

    test('MOSEPH on Moshier config stays Moshier', () {
      final actual = moshierEph.calc(
        jd,
        Body.sun,
        CalcFlags.speed | CalcFlags.mosEph,
      );
      expect(
        actual.flagsUsed.contains(CalcFlags.mosEph),
        isTrue,
        reason: 'flagsUsed should contain MOSEPH',
      );
    });

    // swisseph-rs 0.4.0: an explicit Swiss/JPL engine bit no longer falls
    // back to Moshier; it fails (api-surface.md, 0.4.0 delta).
    test('SWIEPH on Moshier config is not served by Moshier', () {
      expect(
        () => moshierEph.calc(jd, Body.sun, CalcFlags.speed | CalcFlags.swiEph),
        throwsA(isA<EphemerisNotAvailableException>()),
      );
    });

    // swisseph-rs 0.4.0: an explicit Swiss/JPL engine bit no longer falls
    // back to Moshier; it fails (api-surface.md, 0.4.0 delta).
    test('JPLEPH on Moshier config is not served by Moshier', () {
      expect(
        () => moshierEph.calc(jd, Body.sun, CalcFlags.speed | CalcFlags.jplEph),
        throwsA(isA<EphemerisNotAvailableException>()),
      );
    });
  });

  // -----------------------------------------------------------------------
  // Direct mapping: calcPctr
  // -----------------------------------------------------------------------

  group('Direct mapping: calcPctr', () {
    test('rejects Moshier (Swiss/JPL only; engine-only)', () {
      const jd = JdTt(2451545.0);
      final moshierEph = Ephemeris(const EphemerisConfig());
      addTearDown(moshierEph.close);
      expect(
        () => moshierEph.calcPctr(jd, Body.moon, Body.jupiter, CalcFlags.speed),
        throwsA(isA<SweException>()),
      );
    });
  });

  // -----------------------------------------------------------------------
  // Composite mapping: calcWithConfig
  // -----------------------------------------------------------------------

  group('Composite mapping: calcWithConfig', () {
    test('sidereal Lahiri Sun', () {
      const jd = JdTt(2451545.0);
      final actual = eph.calcWithConfig(
        jd,
        Body.sun,
        CalcFlags.speed | CalcFlags.sidereal,
        EphemerisConfig(
          ephemerisSource: EphemerisSource.swiss,
          ephePath: ephePath,
          siderealMode: SiderealMode.lahiri,
        ),
      );
      final expected = oracle.calcSidereal(
        jd.value,
        swe.SE_SUN,
        swe.SEFLG_SPEED,
        swe.SE_SIDM_LAHIRI,
      );
      _positionalSpec.compare(actual, expected);
    });

    test('sidereal FaganBradley Moon', () {
      const jd = JdTt(2460000.5);
      final actual = eph.calcWithConfig(
        jd,
        Body.moon,
        CalcFlags.speed | CalcFlags.sidereal,
        EphemerisConfig(
          ephemerisSource: EphemerisSource.swiss,
          ephePath: ephePath,
          siderealMode: SiderealMode.faganBradley,
        ),
      );
      final expected = oracle.calcSidereal(
        jd.value,
        swe.SE_MOON,
        swe.SEFLG_SPEED,
        swe.SE_SIDM_FAGAN_BRADLEY,
      );
      _positionalSpec.compare(actual, expected);
    });

    test('topocentric Moon', () {
      const jd = JdTt(2451545.0);
      final actual = eph.calcWithConfig(
        jd,
        Body.moon,
        CalcFlags.speed | CalcFlags.topoctr,
        EphemerisConfig(
          ephemerisSource: EphemerisSource.swiss,
          ephePath: ephePath,
          topographic: const TopoPosition(
            longitude: 13.41,
            latitude: 52.52,
            altitude: 34,
          ),
        ),
      );
      final expected = oracle.calcTopo(
        jd.value,
        swe.SE_MOON,
        swe.SEFLG_SPEED,
        13.41,
        52.52,
        34,
      );
      _topoSpec.compare(actual, expected);
    });

    test('sidereal + topocentric combined', () {
      const jd = JdTt(2451545.0);
      final actual = eph.calcWithConfig(
        jd,
        Body.sun,
        CalcFlags.speed | CalcFlags.sidereal | CalcFlags.topoctr,
        EphemerisConfig(
          ephemerisSource: EphemerisSource.swiss,
          ephePath: ephePath,
          siderealMode: SiderealMode.lahiri,
          topographic: const TopoPosition(
            longitude: 77.59,
            latitude: 12.97,
            altitude: 920,
          ),
        ),
      );
      final sWeOracle = Oracle.rawEphemeris()
        ..setSidMode(swe.SE_SIDM_LAHIRI)
        ..setTopo(77.59, 12.97, 920);
      try {
        final oResult = sWeOracle.calc(
          jd.value,
          swe.SE_SUN,
          swe.SEFLG_SPEED | swe.SEFLG_SIDEREAL | swe.SEFLG_TOPOCTR,
        );
        final expected = OracleCalcResult.fromXx(oResult.xx);
        _topoSpec.compare(actual, expected);
      } finally {
        sWeOracle.dispose();
      }
    });
  });

  // -----------------------------------------------------------------------
  // Asteroid config
  // -----------------------------------------------------------------------

  group('Asteroid config', () {
    test('undeclared asteroid throws EphemerisNotAvailableException', () {
      const jd = JdTt(2451545.0);
      expect(
        () => eph.calc(
          jd,
          const Body.asteroid(AsteroidId(99942)),
          CalcFlags.speed,
        ),
        throwsA(isA<EphemerisNotAvailableException>()),
      );
    });
  });

  // -----------------------------------------------------------------------
  // calcPctr positive test (Swiss files)
  // -----------------------------------------------------------------------

  group('Direct mapping: calcPctr (Swiss)', () {
    late Ephemeris swissEph;
    late Oracle swissOracle;

    setUpAll(() {
      swissEph = Ephemeris(
        EphemerisConfig(
          ephemerisSource: EphemerisSource.swiss,
          ephePath: ephePath,
        ),
      );
      swissOracle = Oracle(ephePath: ephePath);
    });

    tearDownAll(() {
      swissEph.close();
      swissOracle.close();
    });

    test('Moon relative to Jupiter', () {
      const jd = JdTt(2451545.0);
      final actual = swissEph.calcPctr(
        jd,
        Body.moon,
        Body.jupiter,
        CalcFlags.speed,
      );
      final expected = swissOracle.calcPctr(
        jd.value,
        swe.SE_MOON,
        swe.SE_JUPITER,
        swe.SEFLG_SPEED,
      );
      _pctrSpec.compare(actual, expected);
    });
  });
}

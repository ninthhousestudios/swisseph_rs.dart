// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 Ninth House Studios LLC

// The numerical reference: Astrodienst's SE3 C library through its Dart
// binding (package:swisseph3). One `swe.Ephemeris` = one C context
// (`swe_ctx`), so the sid-mode / topo state set here never leaks into other
// Oracle instances. SE3 has no Moshier ephemeris: SEFLG_MOSEPH (2) equals
// SEFLG_SWIEPH, so a Moshier-flagged oracle call silently reads Swiss files.

import 'dart:io';

import 'package:swisseph3/swisseph3.dart' as swe;

import 'oracle_types.dart';

export 'oracle_types.dart';

class OracleCalcResult {
  final double longitude;
  final double latitude;
  final double distance;
  final double longitudeSpeed;
  final double latitudeSpeed;
  final double distanceSpeed;

  OracleCalcResult.fromXx(List<double> xx)
    : longitude = xx[0],
      latitude = xx[1],
      distance = xx[2],
      longitudeSpeed = xx[3],
      latitudeSpeed = xx[4],
      distanceSpeed = xx[5];

  OracleCalcResult.fromFields({
    required this.longitude,
    required this.latitude,
    required this.distance,
    required this.longitudeSpeed,
    required this.latitudeSpeed,
    required this.distanceSpeed,
  });
}

class NodeApsResult {
  final OracleCalcResult ascending;
  final OracleCalcResult descending;
  final OracleCalcResult perihelion;
  final OracleCalcResult aphelion;

  NodeApsResult(swe.NodesApsides r)
    : ascending = OracleCalcResult.fromXx(r.ascending),
      descending = OracleCalcResult.fromXx(r.descending),
      perihelion = OracleCalcResult.fromXx(r.perihelion),
      aphelion = OracleCalcResult.fromXx(r.aphelion);
}

class Oracle {
  final swe.Ephemeris _swe;

  /// [ephePath] defaults to `SWE_EPHE_PATH`, the variable swisseph_rs reads,
  /// so both sides read the same `ephe/` files. Without it SE3 falls back to
  /// its built-in compressed data, which differs from the files by ~1e-6°.
  Oracle({String? ephePath})
    : _swe = swe.Ephemeris(
        ephePath: ephePath ?? Platform.environment['SWE_EPHE_PATH'],
      );

  /// A bare oracle context on the same ephemeris path, for tests that need
  /// state combinations the wrapper does not expose. Caller disposes.
  static swe.Ephemeris rawEphemeris() =>
      swe.Ephemeris(ephePath: Platform.environment['SWE_EPHE_PATH']);

  /// The oracle's C Swiss Ephemeris version (`swe_version`).
  String get cVersion => swe.version();

  OracleCalcResult _xx(swe.Calc c) => OracleCalcResult.fromXx(c.xx);

  T _sidereal<T>(int sidMode, double t0, double ayanT0, T Function() f) {
    _swe.setSidMode(sidMode, t0: t0, ayanT0: ayanT0);
    try {
      return f();
    } finally {
      _swe.setSidMode(0);
    }
  }

  OracleCalcResult calcUt(double jdUt, int body, int flags) =>
      _xx(_swe.calcUt(jdUt, body, flags));

  OracleCalcResult calcUtSidereal(
    double jdUt,
    int body,
    int flags,
    int sidMode, {
    double t0 = 0,
    double ayanT0 = 0,
  }) => _sidereal(
    sidMode,
    t0,
    ayanT0,
    () => _xx(_swe.calcUt(jdUt, body, flags | swe.SEFLG_SIDEREAL)),
  );

  OracleCalcResult calc(double jdEt, int body, int flags) =>
      _xx(_swe.calc(jdEt, body, flags));

  OracleCalcResult calcSidereal(
    double jdEt,
    int body,
    int flags,
    int sidMode, {
    double t0 = 0,
    double ayanT0 = 0,
  }) => _sidereal(
    sidMode,
    t0,
    ayanT0,
    () => _xx(_swe.calc(jdEt, body, flags | swe.SEFLG_SIDEREAL)),
  );

  OracleCalcResult calcTopo(
    double jdEt,
    int body,
    int flags,
    double geolon,
    double geolat,
    double altitude,
  ) {
    _swe.setTopo(geolon, geolat, altitude);
    return _xx(_swe.calc(jdEt, body, flags | swe.SEFLG_TOPOCTR));
  }

  OracleCalcResult calcUtTopo(
    double jdUt,
    int body,
    int flags,
    double geolon,
    double geolat,
    double altitude,
  ) {
    _swe.setTopo(geolon, geolat, altitude);
    return _xx(_swe.calcUt(jdUt, body, flags | swe.SEFLG_TOPOCTR));
  }

  OracleCalcResult calcPctr(double jdEt, int body, int centerBody, int flags) =>
      _xx(_swe.calcPctr(jdEt, body, centerBody, flags));

  double julday(
    int year,
    int month,
    int day,
    double hour, {
    bool gregorian = true,
  }) => swe.julday(year, month, day, hour, gregorian: gregorian);

  ({int year, int month, int day, double hour}) revjul(
    double jd, {
    bool gregorian = true,
  }) => swe.revjul(jd, gregorian: gregorian);

  /// Null when the date is invalid (C returns ERR), as the previous oracle.
  double? dateConversion(
    int year,
    int month,
    int day,
    double hour, {
    bool gregorian = true,
  }) {
    try {
      return swe.dateConversion(year, month, day, hour, gregorian: gregorian);
    } on swe.SweException {
      return null;
    }
  }

  int dayOfWeek(double jd) => swe.dayOfWeek(jd);

  ({int year, int month, int day, int hour, int min, double sec}) _utc(
    swe.UtcDate r,
  ) => (
    year: r.year,
    month: r.month,
    day: r.day,
    hour: r.hour,
    min: r.minute,
    sec: r.second,
  );

  ({int year, int month, int day, int hour, int min, double sec}) utcTimeZone(
    int year,
    int month,
    int day,
    int hour,
    int min,
    double sec,
    double timezone,
  ) => _utc(swe.utcTimeZone(year, month, day, hour, min, sec, timezone));

  ({double et, double ut1}) utcToJd(
    int year,
    int month,
    int day,
    int hour,
    int min,
    double sec, {
    bool gregorian = true,
  }) {
    final r = _swe.utcToJd(
      year,
      month,
      day,
      hour,
      min,
      sec,
      gregorian: gregorian,
    );
    return (et: r.jdEt, ut1: r.jdUt);
  }

  ({int year, int month, int day, int hour, int min, double sec}) jdetToUtc(
    double jdEt, {
    bool gregorian = true,
  }) => _utc(_swe.jdetToUtc(jdEt, gregorian: gregorian));

  ({int year, int month, int day, int hour, int min, double sec}) jdut1ToUtc(
    double jdUt, {
    bool gregorian = true,
  }) => _utc(_swe.jdut1ToUtc(jdUt, gregorian: gregorian));

  double deltat(double jd) => _swe.deltat(jd);

  double siderealTime(double jdUt) => _swe.sidtime(jdUt);

  double siderealTime0(double jdUt, double eps, double nut) =>
      _swe.sidtime0(jdUt, eps, nut);

  double timeEqu(double jd) => _swe.timeEqu(jd);

  double lmtToLat(double jdLmt, double geolon) => _swe.lmtToLat(jdLmt, geolon);

  double latToLmt(double jdLat, double geolon) => _swe.latToLmt(jdLat, geolon);

  String getPlanetName(int body) => _swe.getPlanetName(body);

  ({int degrees, int minutes, int seconds, double secondsFraction, int sign})
  splitDeg(double degrees, int roundFlag) {
    final r = _swe.splitDeg(degrees, roundFlag);
    return (
      degrees: r.deg,
      minutes: r.min,
      seconds: r.sec,
      secondsFraction: r.secfr,
      sign: r.sign,
    );
  }

  ({double lon, double lat, double dist}) cotrans(
    double lon,
    double lat,
    double dist,
    double eps,
  ) {
    final r = swe.cotrans([lon, lat, dist], eps);
    return (lon: r[0], lat: r[1], dist: r[2]);
  }

  // -----------------------------------------------------------------------
  // Houses
  // -----------------------------------------------------------------------

  ({
    List<double> cusps,
    List<double> ascmc,
    List<double> cuspSpeeds,
    List<double> ascmcSpeeds,
  })
  houses(double jdUt, double geolat, double geolon, int hsys) =>
      housesEx2(jdUt, 0, geolat, geolon, hsys);

  ({
    List<double> cusps,
    List<double> ascmc,
    List<double> cuspSpeeds,
    List<double> ascmcSpeeds,
  })
  housesEx2(double jdUt, int flags, double geolat, double geolon, int hsys) {
    final r = _swe.housesEx2(
      jdUt,
      geolat,
      geolon,
      String.fromCharCode(hsys),
      flags: flags,
    );
    return (
      cusps: r.cusps,
      ascmc: r.ascmc,
      cuspSpeeds: r.cuspSpeed ?? const [],
      ascmcSpeeds: r.ascmcSpeed ?? const [],
    );
  }

  ({List<double> cusps, List<double> ascmc}) housesArmc(
    double armc,
    double geolat,
    double eps,
    int hsys,
  ) {
    final r = _swe.housesArmc(armc, geolat, eps, String.fromCharCode(hsys));
    return (cusps: r.cusps, ascmc: r.ascmc);
  }

  double housePos(
    double armc,
    double geolat,
    double eps,
    int hsys,
    double bodyLon,
    double bodyLat,
  ) => _swe.housePos(
    armc,
    geolat,
    eps,
    String.fromCharCode(hsys),
    bodyLon,
    bodyLat,
  );

  String houseName(int hsys) => swe.houseName(String.fromCharCode(hsys));

  double gauquelinSector(
    double jdUt,
    int body,
    int flags,
    int method, {
    required double geolon,
    required double geolat,
    double geoalt = 0,
    double atpress = 0,
    double attemp = 0,
  }) => _swe.gauquelinSector(
    jdUt,
    body,
    flags,
    method,
    [geolon, geolat, geoalt],
    atpress: atpress,
    attemp: attemp,
  );

  // -----------------------------------------------------------------------
  // Ayanamsa
  // -----------------------------------------------------------------------

  double getAyanamsaEx(
    double jdEt,
    int flags,
    int sidMode, {
    double t0 = 0,
    double ayanT0 = 0,
  }) => _sidereal(sidMode, t0, ayanT0, () => _swe.getAyanamsaEx(jdEt, flags));

  double getAyanamsaUt(
    double jdUt,
    int flags,
    int sidMode, {
    double t0 = 0,
    double ayanT0 = 0,
  }) => _sidereal(sidMode, t0, ayanT0, () => _swe.getAyanamsaExUt(jdUt, flags));

  double getAyanamsa(
    double jdEt,
    int sidMode, {
    double t0 = 0,
    double ayanT0 = 0,
  }) => _sidereal(sidMode, t0, ayanT0, () => _swe.getAyanamsa(jdEt));

  String getAyanamsaName(int sidMode) => swe.getAyanamsaName(sidMode) ?? '';

  // -----------------------------------------------------------------------
  // Eclipses & occultations
  // -----------------------------------------------------------------------

  SolarEclipseGlobalResult solEclipseWhenGlob(
    double jdStart,
    int flags, {
    int eclType = 0,
    bool backward = false,
  }) {
    final r = _swe.solEclipseWhenGlob(
      jdStart,
      flags,
      eclType: eclType,
      backward: backward,
    );
    return SolarEclipseGlobalResult(r.tret, r.retflag);
  }

  SolarEclipseLocalResult solEclipseWhenLoc(
    double jdStart,
    int flags, {
    required double geolon,
    required double geolat,
    double geoalt = 0,
    bool backward = false,
  }) {
    final r = _swe.solEclipseWhenLoc(jdStart, flags, [
      geolon,
      geolat,
      geoalt,
    ], backward: backward);
    return SolarEclipseLocalResult(r.tret, r.attr ?? const [], r.retflag);
  }

  SolarEclipseAttrResult solEclipseHow(
    double jdUt,
    int flags, {
    required double geolon,
    required double geolat,
    double geoalt = 0,
  }) {
    final r = _swe.solEclipseHow(jdUt, flags, [geolon, geolat, geoalt]);
    return SolarEclipseAttrResult(r.attr, r.retflag);
  }

  EclipseWhereResult solEclipseWhere(double jdUt, int flags) {
    final r = _swe.solEclipseWhere(jdUt, flags);
    return EclipseWhereResult(r.geopos, r.attr, r.retflag);
  }

  LunarEclipseAttrResult lunEclipseHow(
    double jdUt,
    int flags, {
    required double geolon,
    required double geolat,
    double geoalt = 0,
  }) {
    final r = _swe.lunEclipseHow(jdUt, flags, [geolon, geolat, geoalt]);
    return LunarEclipseAttrResult(r.attr, r.retflag);
  }

  LunarEclipseGlobalResult lunEclipseWhen(
    double jdStart,
    int flags, {
    int eclType = 0,
    bool backward = false,
  }) {
    final r = _swe.lunEclipseWhen(
      jdStart,
      flags,
      eclType: eclType,
      backward: backward,
    );
    return LunarEclipseGlobalResult(r.tret, r.retflag);
  }

  LunarEclipseLocalResult lunEclipseWhenLoc(
    double jdStart,
    int flags, {
    required double geolon,
    required double geolat,
    double geoalt = 0,
    bool backward = false,
  }) {
    final r = _swe.lunEclipseWhenLoc(jdStart, flags, [
      geolon,
      geolat,
      geoalt,
    ], backward: backward);
    return LunarEclipseLocalResult(r.tret, r.attr ?? const [], r.retflag);
  }

  SolarEclipseGlobalResult lunOccultWhenGlob(
    double jdStart,
    int body,
    int flags, {
    String? starname,
    int eclType = 0,
    bool backward = false,
  }) {
    final r = _swe.lunOccultWhenGlob(
      jdStart,
      body,
      flags,
      star: starname,
      eclType: eclType,
      backward: backward,
    );
    return SolarEclipseGlobalResult(r.tret, r.retflag);
  }

  SolarEclipseLocalResult lunOccultWhenLoc(
    double jdStart,
    int body,
    int flags, {
    String? starname,
    required double geolon,
    required double geolat,
    double geoalt = 0,
    bool backward = false,
  }) {
    final r = _swe.lunOccultWhenLoc(
      jdStart,
      body,
      flags,
      [geolon, geolat, geoalt],
      star: starname,
      backward: backward,
    );
    return SolarEclipseLocalResult(r.tret, r.attr ?? const [], r.retflag);
  }

  EclipseWhereResult lunOccultWhere(
    double jdUt,
    int body,
    int flags, {
    String? starname,
  }) {
    final r = _swe.lunOccultWhere(jdUt, body, flags, star: starname);
    return EclipseWhereResult(r.geopos, r.attr, r.retflag);
  }

  // -----------------------------------------------------------------------
  // Rise/set & crossings (task /32)
  // -----------------------------------------------------------------------

  RiseTransResult riseTrans(
    double jdUt,
    int body, {
    String? starName,
    int epheflag = 0,
    int rsmi = swe.SE_CALC_RISE,
    required double geolon,
    required double geolat,
    double geoalt = 0,
    double atpress = 1013.25,
    double attemp = 15.0,
  }) => RiseTransResult(
    _swe.riseTrans(
      jdUt,
      body,
      epheflag,
      rsmi,
      [geolon, geolat, geoalt],
      star: starName,
      atpress: atpress,
      attemp: attemp,
    ),
  );

  RiseTransResult riseTransTrueHor(
    double jdUt,
    int body, {
    String? starName,
    int epheflag = 0,
    int rsmi = swe.SE_CALC_RISE,
    required double geolon,
    required double geolat,
    double geoalt = 0,
    double atpress = 1013.25,
    double attemp = 15.0,
    required double horizonHeight,
  }) => RiseTransResult(
    _swe.riseTransTrueHor(
      jdUt,
      body,
      epheflag,
      rsmi,
      [geolon, geolat, geoalt],
      horizonHeight,
      star: starName,
      atpress: atpress,
      attemp: attemp,
    ),
  );

  double solcrossUt(double longitude, double jdUt, int flags) =>
      _swe.solcrossUt(longitude, jdUt, flags);

  double solcross(double longitude, double jdEt, int flags) =>
      _swe.solcross(longitude, jdEt, flags);

  double mooncrossUt(double longitude, double jdUt, int flags) =>
      _swe.mooncrossUt(longitude, jdUt, flags);

  double mooncross(double longitude, double jdEt, int flags) =>
      _swe.mooncross(longitude, jdEt, flags);

  MoonNodeCrossResult mooncrossNodeUt(double jdUt, int flags) =>
      MoonNodeCrossResult(_swe.mooncrossNodeUt(jdUt, flags));

  MoonNodeCrossResult mooncrossNode(double jdEt, int flags) =>
      MoonNodeCrossResult(_swe.mooncrossNode(jdEt, flags));

  double helioCrossUt(
    int body,
    double longitude,
    double jdUt,
    int flags,
    int dir,
  ) => _swe.helioCrossUt(body, longitude, jdUt, flags, dir: dir);

  double helioCross(
    int body,
    double longitude,
    double jdEt,
    int flags,
    int dir,
  ) => _swe.helioCross(body, longitude, jdEt, flags, dir: dir);

  // -----------------------------------------------------------------------
  // Phenomena, orbital, nodes/apsides (task /33)
  // -----------------------------------------------------------------------

  PhenoResult phenoUt(double jdUt, int body, int flags) =>
      PhenoResult(_swe.phenoUt(jdUt, body, flags));

  PhenoResult pheno(double jdEt, int body, int flags) =>
      PhenoResult(_swe.pheno(jdEt, body, flags));

  NodeApsResult nodApsUt(double jdUt, int body, int flags, int method) =>
      NodeApsResult(_swe.nodApsUt(jdUt, body, flags, method));

  NodeApsResult nodAps(double jdEt, int body, int flags, int method) =>
      NodeApsResult(_swe.nodAps(jdEt, body, flags, method));

  OrbitalElementsResult getOrbitalElements(double jdEt, int body, int flags) =>
      OrbitalElementsResult(_swe.getOrbitalElements(jdEt, body, flags));

  OrbitDistanceResult orbitMaxMinTrueDistance(
    double jdEt,
    int body,
    int flags,
  ) => OrbitDistanceResult(_swe.orbitMaxMinTrueDistance(jdEt, body, flags));

  // -----------------------------------------------------------------------
  // Fixed stars (task /33)
  // -----------------------------------------------------------------------

  FixstarResult fixstar2Ut(String star, double jdUt, int flags) {
    final r = _swe.fixstar2Ut(star, jdUt, flags);
    return FixstarResult(r.name, r.calc.xx);
  }

  FixstarResult fixstar2(String star, double jdEt, int flags) {
    final r = _swe.fixstar2(star, jdEt, flags);
    return FixstarResult(r.name, r.calc.xx);
  }

  double fixstar2Mag(String star) => _swe.fixstar2Mag(star).mag;

  // -----------------------------------------------------------------------
  // Heliacal (task /33)
  // -----------------------------------------------------------------------

  HeliacalResult heliacalUt(
    double jdStart, {
    required double geolon,
    required double geolat,
    double geoalt = 0,
    required AtmoConditions atmo,
    required ObserverConditions observer,
    required String objectName,
    required int typeEvent,
    int flags = 0,
  }) => HeliacalResult(
    _swe.heliacalUt(
      jdStart,
      [geolon, geolat, geoalt],
      atmo.datm,
      observer.dobs,
      objectName,
      typeEvent,
      flags,
    ),
  );

  HeliacalPhenoResult heliacalPhenoUt(
    double jdUt, {
    required double geolon,
    required double geolat,
    double geoalt = 0,
    required AtmoConditions atmo,
    required ObserverConditions observer,
    required String objectName,
    required int typeEvent,
    int flags = 0,
  }) => HeliacalPhenoResult(
    _swe.heliacalPhenoUt(
      jdUt,
      [geolon, geolat, geoalt],
      atmo.datm,
      observer.dobs,
      objectName,
      typeEvent,
      flags,
    ),
  );

  VisLimitResult visLimitMag(
    double jdUt, {
    required double geolon,
    required double geolat,
    double geoalt = 0,
    required AtmoConditions atmo,
    required ObserverConditions observer,
    required String objectName,
    int flags = 0,
  }) => VisLimitResult(
    _swe.visLimitMag(
      jdUt,
      [geolon, geolat, geoalt],
      atmo.datm,
      observer.dobs,
      objectName,
      flags,
    ),
  );

  HeliacalAngleResult heliacalAngle(
    double jdUt, {
    required double geolon,
    required double geolat,
    double geoalt = 0,
    required AtmoConditions atmo,
    required ObserverConditions observer,
    required int helflag,
    required double mag,
    required double aziObj,
    required double aziSun,
    required double aziMoon,
    required double altMoon,
  }) => HeliacalAngleResult(
    _swe.heliacalAngle(
      jdUt,
      [geolon, geolat, geoalt],
      atmo.datm,
      observer.dobs,
      helflag,
      mag,
      aziObj,
      aziSun,
      aziMoon,
      altMoon,
    ),
  );

  double topoArcusVisionis(
    double jdUt, {
    required double geolon,
    required double geolat,
    double geoalt = 0,
    required AtmoConditions atmo,
    required ObserverConditions observer,
    required int helflag,
    required double mag,
    required double aziObj,
    required double altObj,
    required double aziSun,
    required double aziMoon,
    required double altMoon,
  }) => _swe.topoArcusVisionis(
    jdUt,
    [geolon, geolat, geoalt],
    atmo.datm,
    observer.dobs,
    helflag,
    mag,
    aziObj,
    altObj,
    aziSun,
    aziMoon,
    altMoon,
  );

  // -----------------------------------------------------------------------
  // Horizon & refraction (task /34)
  // -----------------------------------------------------------------------

  AzAltResult azalt(
    double jdUt,
    int calcFlag, {
    required double geolon,
    required double geolat,
    double geoalt = 0,
    double atpress = 1013.25,
    double attemp = 15.0,
    required double xin0,
    required double xin1,
  }) => AzAltResult(
    _swe.azalt(
      jdUt,
      calcFlag,
      [geolon, geolat, geoalt],
      atpress,
      attemp,
      [xin0, xin1, 1],
    ),
  );

  AzAltRevResult azaltRev(
    double jdUt,
    int calcFlag, {
    required double geolon,
    required double geolat,
    double geoalt = 0,
    required double azimuth,
    required double altitude,
  }) => AzAltRevResult(
    _swe.azaltRev(
      jdUt,
      calcFlag,
      [geolon, geolat, geoalt],
      [azimuth, altitude],
    ),
  );

  double refrac(double altitude, double atpress, double attemp, int calcFlag) =>
      swe.refrac(altitude, atpress, attemp, calcFlag);

  RefracResult refracExtended(
    double altitude,
    double geoalt,
    double atpress,
    double attemp,
    double lapseRate,
    int calcFlag,
  ) => RefracResult(
    swe
        .refracExtended(altitude, geoalt, atpress, attemp, lapseRate, calcFlag)
        .dret,
  );

  void close() => _swe.dispose();
}

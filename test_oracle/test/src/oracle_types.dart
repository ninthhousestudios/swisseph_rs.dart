// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 Ninth House Studios LLC

// Named views over package:swisseph3's flat C arrays (tret, attr, dret, ...).
// swisseph3 hands back the C library's arrays as-is; the harness compares
// field-by-field against swisseph_rs's typed results, so these name the
// indices once (manual swephprg3 sections cited per class). The field names
// are those of the previous oracle (package:swisseph), so test bodies are
// unchanged by the swap.

/// Solar eclipse, global search (manual 8.3). `tret[8]`/`[9]` are not
/// implemented in C and read 0.
class SolarEclipseGlobalResult {
  final List<double> tret;
  final int returnFlag;
  SolarEclipseGlobalResult(this.tret, this.returnFlag);

  double get maxEclipse => tret[0];
  double get localNoon => tret[1];
  double get begin => tret[2];
  double get end => tret[3];
  double get totalityBegin => tret[4];
  double get totalityEnd => tret[5];
  double get centerLineBegin => tret[6];
  double get centerLineEnd => tret[7];
  double get annularTotalBegin => tret[8];
  double get annularTotalEnd => tret[9];
}

/// Solar eclipse `attr` array (manual 8.4–8.6).
mixin SolarAttr {
  List<double> get attr;
  double get magnitude => attr[0];
  double get diameterRatio => attr[1];
  double get obscuration => attr[2];
  double get coreShadowKm => attr[3];
  double get sunAzimuth => attr[4];
  double get sunTrueAltitude => attr[5];
  double get sunApparentAltitude => attr[6];
  double get moonSunAngle => attr[7];
  double get magnitudeNasa => attr[8];
  double get sarosSeries => attr[9];
  double get sarosMember => attr[10];
}

/// Solar eclipse or occultation, local search (manual 8.4).
class SolarEclipseLocalResult with SolarAttr {
  final List<double> tret;
  @override
  final List<double> attr;
  final int returnFlag;
  SolarEclipseLocalResult(this.tret, this.attr, this.returnFlag);

  double get maxEclipse => tret[0];
  double get firstContact => tret[1];
  double get secondContact => tret[2];
  double get thirdContact => tret[3];
  double get fourthContact => tret[4];
  double get sunrise => tret[5];
  double get sunset => tret[6];
}

/// `swe_sol_eclipse_how` (manual 8.6).
class SolarEclipseAttrResult with SolarAttr {
  @override
  final List<double> attr;
  final int returnFlag;
  SolarEclipseAttrResult(this.attr, this.returnFlag);
}

/// `swe_sol_eclipse_where` / `swe_lun_occult_where` (manual 8.5).
class EclipseWhereResult with SolarAttr {
  final List<double> geopos;
  @override
  final List<double> attr;
  final int returnFlag;
  EclipseWhereResult(this.geopos, this.attr, this.returnFlag);

  double get geolon => geopos[0];
  double get geolat => geopos[1];
}

/// Lunar eclipse `tret` array (manual 8.8, 8.9).
mixin LunarTret {
  List<double> get tret;
  double get maxEclipse => tret[0];
  double get partialBegin => tret[2];
  double get partialEnd => tret[3];
  double get totalityBegin => tret[4];
  double get totalityEnd => tret[5];
  double get penumbralBegin => tret[6];
  double get penumbralEnd => tret[7];
}

/// Lunar eclipse `attr` array (manual 8.9, 8.10).
mixin LunarAttr {
  List<double> get attr;
  double get umbralMagnitude => attr[0];
  double get penumbralMagnitude => attr[1];
  double get moonAzimuth => attr[4];
  double get moonTrueAltitude => attr[5];
  double get moonApparentAltitude => attr[6];
  double get moonOppositionAngle => attr[7];
  double get sarosSeries => attr[9];
  double get sarosMember => attr[10];
}

/// `swe_lun_eclipse_when` (manual 8.8).
class LunarEclipseGlobalResult with LunarTret {
  @override
  final List<double> tret;
  final int returnFlag;
  LunarEclipseGlobalResult(this.tret, this.returnFlag);
}

/// `swe_lun_eclipse_when_loc` (manual 8.9).
class LunarEclipseLocalResult with LunarTret, LunarAttr {
  @override
  final List<double> tret;
  @override
  final List<double> attr;
  final int returnFlag;
  LunarEclipseLocalResult(this.tret, this.attr, this.returnFlag);

  double get moonrise => tret[8];
  double get moonset => tret[9];
}

/// `swe_lun_eclipse_how` (manual 8.10).
class LunarEclipseAttrResult with LunarAttr {
  @override
  final List<double> attr;
  final int returnFlag;
  LunarEclipseAttrResult(this.attr, this.returnFlag);
}

/// `swe_rise_trans`; swisseph3 maps the C circumpolar return (-2) to null,
/// restored here as `returnFlag == -2` with `transitTime == 0`.
class RiseTransResult {
  final double transitTime;
  final int returnFlag;
  RiseTransResult(double? t)
    : transitTime = t ?? 0,
      returnFlag = t == null ? -2 : 0;
}

class MoonNodeCrossResult {
  final double jdUt;
  final double longitude;
  final double latitude;
  MoonNodeCrossResult(({double jd, double lon, double lat}) r)
    : jdUt = r.jd,
      longitude = r.lon,
      latitude = r.lat;
}

/// `swe_pheno` `attr` (manual 8.13).
class PhenoResult {
  final List<double> attr;
  PhenoResult(this.attr);

  double get phaseAngle => attr[0];
  double get phase => attr[1];
  double get elongation => attr[2];
  double get apparentDiameter => attr[3];
  double get apparentMagnitude => attr[4];
}

/// `swe_get_orbital_elements` `dret` (manual 7.2).
class OrbitalElementsResult {
  final List<double> dret;
  OrbitalElementsResult(this.dret);

  double get semimajorAxis => dret[0];
  double get eccentricity => dret[1];
  double get inclination => dret[2];
  double get ascendingNode => dret[3];
  double get argPeriapsis => dret[4];
  double get lonPeriapsis => dret[5];
  double get meanAnomalyEpoch => dret[6];
  double get trueAnomalyEpoch => dret[7];
  double get eccentricAnomalyEpoch => dret[8];
  double get meanLongitudeEpoch => dret[9];
  double get siderealPeriodYears => dret[10];
  double get meanDailyMotion => dret[11];
  double get tropicalPeriodYears => dret[12];
  double get synodicPeriodDays => dret[13];
  double get perihelionPassage => dret[14];
  double get perihelionDistance => dret[15];
  double get aphelionDistance => dret[16];
}

class OrbitDistanceResult {
  final double maxDist;
  final double minDist;
  final double trueDist;
  OrbitDistanceResult(({double max, double min, double distance}) r)
    : maxDist = r.max,
      minDist = r.min,
      trueDist = r.distance;
}

class FixstarResult {
  final String starName;
  final List<double> xx;
  FixstarResult(this.starName, this.xx);

  double get longitude => xx[0];
  double get latitude => xx[1];
  double get distance => xx[2];
  double get longitudeSpeed => xx[3];
  double get latitudeSpeed => xx[4];
  double get distanceSpeed => xx[5];
}

/// `swe_heliacal_ut` `dret` (manual 8.17).
class HeliacalResult {
  final List<double> dret;
  HeliacalResult(this.dret);

  double get startVisible => dret[0];
  double get bestVisible => dret[1];
  double get endVisible => dret[2];
}

/// `swe_heliacal_pheno_ut` `darr` (manual 8.19). Indices as the previous
/// oracle mapped them.
class HeliacalPhenoResult {
  final List<double> darr;
  HeliacalPhenoResult(this.darr);

  double get tcAltitude => darr[0];
  double get tcApparentAltitude => darr[1];
  double get gcAltitude => darr[2];
  double get azimuth => darr[3];
  double get sunAltitude => darr[4];
  double get sunAzimuth => darr[5];
  double get objectActualVisibleArc => darr[7];
  double get objectMinVisibleArc => darr[8];
  double get objectOptimalVisibleArc => darr[9];
}

/// `swe_vis_limit_mag` `dret` (manual 8.18).
class VisLimitResult {
  final List<double> dret;
  final int returnFlag;
  VisLimitResult(({int retflag, List<double> dret}) r)
    : dret = r.dret,
      returnFlag = r.retflag;

  double get limitMagnitude => dret[0];
  double get objectAltitude => dret[1];
  double get objectAzimuth => dret[2];
  double get sunAltitude => dret[3];
  double get sunAzimuth => dret[4];
  double get moonAltitude => dret[5];
  double get moonAzimuth => dret[6];
  double get objectMagnitude => dret[7];
}

/// `swe_heliacal_angle` `dret` (swehel.c HeliacalAngle()).
class HeliacalAngleResult {
  final List<double> dret;
  HeliacalAngleResult(this.dret);

  double get optimalAngle => dret[0];
  double get arcusVisionis => dret[1];
  double get residual => dret[2];
}

class AzAltResult {
  final List<double> xaz;
  AzAltResult(this.xaz);

  double get azimuth => xaz[0];
  double get trueAltitude => xaz[1];
  double get apparentAltitude => xaz[2];
}

class AzAltRevResult {
  final List<double> xout;
  AzAltRevResult(this.xout);

  double get lon => xout[0];
  double get lat => xout[1];
}

/// `swe_refrac_extended` `dret` (manual 8.16).
class RefracResult {
  final List<double> dret;
  RefracResult(this.dret);

  double get trueAltitude => dret[0];
  double get apparentAltitude => dret[1];
  double get refraction => dret[2];
  double get horizonDip => dret[3];
}

/// Atmospheric conditions, packed into C `datm[4]` (manual 8.17).
class AtmoConditions {
  final double pressure;
  final double temperature;
  final double humidity;
  final double extinction;
  const AtmoConditions({
    this.pressure = 0,
    this.temperature = 0,
    this.humidity = 0,
    this.extinction = 0,
  });

  List<double> get datm => [pressure, temperature, humidity, extinction];
}

/// Observer conditions, packed into C `dobs[6]` in the previous oracle's
/// order (manual 8.17).
class ObserverConditions {
  final double age;
  final double snellenRatio;
  final double monoNoBino;
  final double telescopeDia;
  final double telescopeMag;
  final double eyeHeight;
  const ObserverConditions({
    this.age = 36,
    this.snellenRatio = 1.0,
    this.monoNoBino = 1,
    this.telescopeDia = 0,
    this.telescopeMag = 0,
    this.eyeHeight = 0,
  });

  List<double> get dobs => [
    age,
    snellenRatio,
    monoNoBino,
    telescopeMag,
    telescopeDia,
    eyeHeight,
  ];
}

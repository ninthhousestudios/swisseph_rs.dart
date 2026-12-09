// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 Ninth House Studios LLC

/// Re-records the SE3-divergent groups of
/// test/integration/cross_validation/reference_data.json from this engine.
///
/// The file was recorded from swetest 2.10.04 (Moshier). SE3 changed results
/// in four of its groups and removed Moshier altogether, so no C SE3 build
/// can re-record them (swisseph-rs-dart/66). Those groups are re-recorded
/// here as regression goldens; every other group keeps its 2.10.04 values and
/// still agrees with them at the test tolerances. `_meta` names which is
/// which.
///
/// Run from the package root: `dart run tool/rerecord_cross_validation.dart`.
/// Inputs (dates, bodies, modes, locations) are never changed, only outputs.
library;

import 'dart:convert';
import 'dart:io';

import 'package:swisseph_rs/swisseph_rs.dart';

const _path = 'test/integration/cross_validation/reference_data.json';

const _engine = 'swisseph_rs 0.5.0 (swisseph-rs 0.4.1 1bb3bcc, SE3 3.00.01)';

const _rerecorded = [
  'planet_positions_moshier',
  'sidereal_positions',
  'ayanamsa_values',
  'topocentric',
];

void main() {
  final file = File(_path);
  final ref = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final eph = Ephemeris(const EphemerisConfig());
  try {
    _planets(eph, _entries(ref, 'planet_positions_moshier'));
    _sidereal(eph, _entries(ref, 'sidereal_positions'));
    _ayanamsas(_entries(ref, 'ayanamsa_values'));
    _topocentric(eph, _entries(ref, 'topocentric'));
  } finally {
    eph.close();
  }

  final meta = ref['_meta'] as Map<String, dynamic>;
  meta['se3_rerecorded'] = {
    'groups': _rerecorded,
    'source': _engine,
    'generator': 'tool/rerecord_cross_validation.dart',
    'note':
        'Regression goldens, not oracle values: SE3 has no Moshier, so no C '
        'SE3 build can produce these. All other groups are swetest 2.10.04 '
        'values that SE3 left unchanged at the test tolerances.',
  };

  file.writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(ref)}\n',
  );
  stdout.writeln('Re-recorded ${_rerecorded.join(', ')} in $_path');
}

List<Map<String, dynamic>> _entries(Map<String, dynamic> ref, String key) =>
    (ref[key] as List).cast<Map<String, dynamic>>();

JdUt1 _jd(Map<String, dynamic> e) => JdUt1((e['jd'] as num).toDouble());

SiderealMode _sid(int id) =>
    SiderealMode.values.firstWhere((m) => m.value == id);

void _planets(Ephemeris eph, List<Map<String, dynamic>> entries) {
  for (final e in entries) {
    if (e.containsKey('error')) continue;
    final r = eph.calcUt(
      _jd(e),
      Body.fromRawId(e['body'] as int),
      CalcFlags.speed,
    );
    e
      ..['longitude'] = r.longitude
      ..['latitude'] = r.latitude
      ..['distance'] = r.distance
      ..['longitude_speed'] = r.longitudeSpeed
      ..['latitude_speed'] = r.latitudeSpeed
      ..['distance_speed'] = r.distanceSpeed;
  }
}

void _sidereal(Ephemeris eph, List<Map<String, dynamic>> entries) {
  for (final e in entries) {
    final config = EphemerisConfig(siderealMode: _sid(e['ayanamsa_id'] as int));
    final r = eph.calcUtWithConfig(
      _jd(e),
      Body.fromRawId(e['body'] as int),
      CalcFlags.speed | CalcFlags.sidereal,
      config,
    );
    final ayan = Ephemeris(config);
    try {
      e['ayanamsa_value'] = ayan.getAyanamsaUt(_jd(e), CalcFlags.none).ayanamsa;
    } finally {
      ayan.close();
    }
    e
      ..['longitude'] = r.longitude
      ..['latitude'] = r.latitude
      ..['longitude_speed'] = r.longitudeSpeed;
  }
}

void _ayanamsas(List<Map<String, dynamic>> entries) {
  for (final e in entries) {
    final eph = Ephemeris(
      EphemerisConfig(siderealMode: _sid(e['ayanamsa_id'] as int)),
    );
    try {
      e['value'] = eph.getAyanamsaUt(_jd(e), CalcFlags.none).ayanamsa;
    } finally {
      eph.close();
    }
  }
}

void _topocentric(Ephemeris eph, List<Map<String, dynamic>> entries) {
  for (final e in entries) {
    final loc = e['location'] as Map<String, dynamic>;
    final r = eph.calcUtWithConfig(
      _jd(e),
      Body.fromRawId(e['body'] as int),
      CalcFlags.speed | CalcFlags.topoctr,
      EphemerisConfig(
        topographic: TopoPosition(
          longitude: (loc['lon'] as num).toDouble(),
          latitude: (loc['lat'] as num).toDouble(),
          altitude: (loc['alt'] as num).toDouble(),
        ),
      ),
    );
    e
      ..['longitude'] = r.longitude
      ..['latitude'] = r.latitude
      ..['distance'] = r.distance;
  }
}

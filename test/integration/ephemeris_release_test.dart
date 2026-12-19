// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 Ninth House Studios LLC

/// Pins the ephemeris data release that this suite's Swiss-file goldens were
/// recorded against.
///
/// `ephe/` is a git-ignored directory, so the data release is
/// invisible to git: refreshing it silently invalidates every golden taken
/// from a `.se1` file. That is not hypothetical — the 2026-07-19 DE431 ->
/// DE441 upgrade moved the J2000 Sun longitude by ~2.9e-8 deg, 28x the 1e-9
/// positional agreement class, and surfaced only as an unexplained numeric
/// drift in a single test (swisseph-rs-dart/50).
///
/// This test converts that into a legible failure: it reads the release
/// provenance out of the data files themselves and compares it against the
/// release recorded below. A data swap then fails here, naming the file and
/// both release strings, instead of as a bare tolerance failure somewhere
/// downstream.
///
/// The inventory of which goldens depend on which file lives in
/// `docs/ephemeris-data-releases.md`. Updating the pin below is a deliberate
/// act: it means re-recording those goldens against the new release.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:test/test.dart';

/// Header line 1 of a `.se1`/`.se3` file: the Swiss Ephemeris file format version.
const _pinnedFileFormat = 'SWISSEPH  3';

/// Header line 3 of a `.se1` file: the Astrodienst build and its JPL source.
const _se1Release =
    'Created for Astrodienst in Switzerland 2026/05/26, '
    'based on JPL Ephemeris DE441.';

/// Data files this suite's Swiss-file goldens are computed from: release
/// string (header line 3) and the reason each is pinned. All Swiss-file
/// goldens query JD 2451545.0 (J2000.0), which lands in the 1800–2400 AD
/// segment — the `_18` files. `.se3` headers carry a per-file build
/// timestamp, so the release is pinned per file.
const _pinnedFiles = <String, ({String release, String reason})>{
  'sepl_18.se3': (
    release:
        'Created for Astrodienst in Switzerland 2026/11/21 13:55:04, '
        'based on JPL Ephemeris DE441.',
    reason:
        'SE3 planetary file — the engine and the SE3 oracle both prefer it '
        'over sepl_18.se1, so the native J2000 Sun golden in '
        'ephemeris_test.dart resolves from here. If it goes missing both '
        'sides silently fall back to different data (the engine to '
        'sepl_18.se1, the oracle to its built-in copy)',
  ),
  'sepl_18.se1': (
    release: _se1Release,
    reason:
        'planetary file — the web_test.dart MEMFS golden stages it '
        'explicitly; natively it is shadowed by sepl_18.se3',
  ),
  'semo_18.se1': (
    release: _se1Release,
    reason:
        'lunar file — staged with sepl_18.se1 by the web_test.dart MEMFS '
        'golden',
  ),
  'seas_18.se1': (
    release: _se1Release,
    reason:
        'asteroid file — no golden depends on it today, but it ships as '
        'part of the same Astrodienst release, so pinning it catches a '
        'partial refresh of ephe/',
  ),
};

/// `sefstars.txt` carries no version line, so it is pinned by content digest.
/// Consumed by the fixed-star tests in fixstar_config_test.dart.
const _pinnedFixedStarDigest =
    '9818f61e5481f1b911d5bf594c0dfaae9413e89666f00ba9deb901dfac6d2633';

/// Master copy of the star catalogue, relative to the package root (the
/// working directory of `dart test`).
const _masterFixedStarPath = '../ephemeris-data/sefstars.txt';

/// Reads the three `\r\n`-terminated ASCII header lines that open a
/// `.se1`/`.se3` file: format version, file name, release provenance.
List<String> _readHeader(File file) {
  // 512 bytes comfortably spans the header; the binary payload follows.
  final raw = file.openSync().readSync(512);
  final text = ascii.decode(raw, allowInvalid: true);
  final lines = text.split('\r\n');
  if (lines.length < 3) {
    fail('${file.path}: not a Swiss Ephemeris data file (no \\r\\n header)');
  }
  return [lines[0].trim(), lines[1].trim(), lines[2].trim()];
}

void main() {
  final ephePath = Platform.environment['SWE_EPHE_PATH'];

  group('ephemeris data release pin', () {
    for (final MapEntry(key: name, value: (:release, :reason))
        in _pinnedFiles.entries) {
      test('$name is the pinned release', () {
        final file = File('$ephePath/$name');
        if (!file.existsSync()) {
          fail(
            'ephemeris data file missing: $ephePath/$name\n'
            'Pinned because: $reason\n'
            'SWE_EPHE_PATH points at an incomplete ephemeris directory.',
          );
        }

        final header = _readHeader(file);

        expect(
          header[0],
          _pinnedFileFormat,
          reason:
              'ephemeris FILE FORMAT changed for $name.\n'
              '  pinned:  $_pinnedFileFormat\n'
              '  on disk: ${header[0]}\n'
              'This is a Swiss Ephemeris format change, not just a data '
              'refresh — expect more than numeric drift.',
        );

        expect(
          header[1],
          name,
          reason:
              '$name reports itself as "${header[1]}" — the file at this '
              'path is not the file it claims to be.',
        );

        expect(
          header[2],
          release,
          reason:
              'EPHEMERIS DATA RELEASE CHANGED for $name.\n'
              '  pinned:  $release\n'
              '  on disk: ${header[2]}\n'
              'Pinned because: $reason\n'
              'The Swiss-file goldens in this suite were recorded against '
              'the pinned release. A different JPL ephemeris moves '
              'positions by more than the 1e-9 deg positional agreement '
              'class, so downstream tolerance failures are expected and '
              'are NOT a binding regression. Re-record the goldens listed '
              'in docs/ephemeris-data-releases.md against the new release, '
              'then update _pinnedFiles in this file.',
        );
      });
    }

    test('sefstars.txt is the pinned catalogue', () {
      final file = File('$ephePath/sefstars.txt');
      if (!file.existsSync()) {
        fail(
          'fixed star catalogue missing: $ephePath/sefstars.txt\n'
          'SWE_EPHE_PATH points at an incomplete ephemeris directory.',
        );
      }

      final digest = sha256.convert(file.readAsBytesSync()).toString();

      expect(
        digest,
        _pinnedFixedStarDigest,
        reason:
            'FIXED STAR CATALOGUE CHANGED (sefstars.txt).\n'
            '  pinned:  $_pinnedFixedStarDigest\n'
            '  on disk: $digest\n'
            'sefstars.txt carries no version line, so it is pinned by '
            'content digest. Star positions, magnitudes, or catalogue '
            'membership have changed; the fixed-star tests in '
            'fixstar_config_test.dart read from here. Confirm the new '
            'catalogue is intended, then update _pinnedFixedStarDigest.',
      );
    });
  }, skip: ephePath == null ? 'SWE_EPHE_PATH not set' : null);

  // The catalogue's master copy is tracked in the ephemeris-data repo; this
  // repo's copy must never be edited, only replaced from there. The digest
  // pin above freezes whatever is on disk, so on its own it cannot notice the
  // master moving on — which is how ephe/ fell behind (swisseph-rs-dart/68).
  // Checking the pin against the master closes that gap. Needs no
  // SWE_EPHE_PATH: it reads only the master and the pin.
  final master = File(_masterFixedStarPath);
  test(
    'pinned sefstars.txt is the ephemeris-data master copy',
    () {
      final digest = sha256.convert(master.readAsBytesSync()).toString();
      expect(
        digest,
        _pinnedFixedStarDigest,
        reason:
            'FIXED STAR MASTER CATALOGUE MOVED ($_masterFixedStarPath).\n'
            '  pinned: $_pinnedFixedStarDigest\n'
            '  master: $digest\n'
            'Copy the master over ephe/sefstars.txt, run the suite, then '
            'update _pinnedFixedStarDigest and add a history row to '
            'docs/ephemeris-data-releases.md.',
      );
    },
    skip: master.existsSync()
        ? null
        : '$_masterFixedStarPath not found (ephemeris-data not checked out '
              'alongside this repo)',
  );
}

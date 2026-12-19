// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 Ninth House Studios LLC

import 'dart:io';

/// The `ephe/` directory both sides of the harness read.
///
/// SE3 has no Moshier ephemeris, so the oracle always computes from Swiss
/// files (or, without a path, from its built-in compressed data — not the
/// same numbers). The engine side therefore runs on
/// `EphemerisSource.swiss` with this same path; swisseph_rs's default
/// `EphemerisConfig()` is Moshier and can never be oracle-checked again.
final String ephePath =
    Platform.environment['SWE_EPHE_PATH'] ??
    (throw StateError(
      'The oracle harness needs SWE_EPHE_PATH (run: '
      'cd test_oracle && SWE_EPHE_PATH=../ephe dart test)',
    ));

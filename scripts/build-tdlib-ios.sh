#!/usr/bin/env bash
set -euo pipefail

cat <<'MESSAGE'
TDLib iOS build automation is intentionally left for the TDLib-linking commit.

Planned inputs:
  TDLIB_SOURCE_DIR=/path/to/td
  OPENSSL_IOS_ROOT=/path/to/openssl-ios

Planned output:
  Vendor/TDLib/TDLib.xcframework

For now, follow docs/SETUP_AND_PLAN.md and the official TDLib build generator.
MESSAGE

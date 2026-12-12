#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
python3 - <<'PY'
from pathlib import Path
from zipfile import ZipFile
p=Path('vendor');
if not (p/'luau-master'/'CMakeLists.txt').is_file():
    with ZipFile(p/'luau.zip') as z: z.extractall(p)
PY
cmake -S native -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --target minidex-native -j "${JOBS:-2}"
if [[ ${1:-} == --decompiler ]]; then
  command -v cargo >/dev/null || { echo 'Instale Rust: pkg install rust'; exit 1; }
  python3 - <<'PY'
from pathlib import Path
from zipfile import ZipFile
p=Path('vendor')
if not (p/'luau-decompiler-master'/'Cargo.toml').is_file():
    with ZipFile(p/'offline-decompiler.zip') as z: z.extractall(p)
PY
  cargo build --locked --release --manifest-path vendor/luau-decompiler-master/Cargo.toml -p luau-cli --bin luau-decompiler
  cp vendor/luau-decompiler-master/target/release/luau-decompiler build/
fi
python3 tests/test_renamer.py

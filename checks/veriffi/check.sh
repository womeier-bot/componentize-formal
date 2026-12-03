#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
wc=$(realpath "${WASMCOMPONENTS:?set WASMCOMPONENTS to the pinned wasmcomponents checkout}")
vf=$(realpath "${VERIFFI:?set VERIFFI to the VeriFFI Wasm checkout}")
make -C "$wc" rocq
python3 - "$wc" <<'PY'
import sys
from pathlib import Path
sys.path.insert(0, str(Path(sys.argv[1]) / "testing"))
from generate_certirocq_bytes import render
for fixture, module in [("negb","Binary"), ("plus1","Plus1Binary")]:
    if Path(f"{module}.v").read_text() != render(Path(f"artifacts/{fixture}/rocq-{fixture}.comp.wasm").read_bytes()):
        sys.exit(f"{fixture}: component byte list differs from the binary")
if Path("Plus1Backend.v").read_text() != render(Path("artifacts/plus1/rocq-plus1.wasm").read_bytes()):
    sys.exit("plus1: compiled core byte list differs from the binary")
PY
flags=(-Q "$wc/theories" wasmcomponents -Q "$vf/library" VeriFFI.library -Q "$vf/wasm" VeriFFI.wasm -Q . Componentize.Checks)
for file in "$vf"/library/{reification,target_contract}.v "$vf/wasm/Contracts.v" {Binary,Plus1Binary,Plus1Backend,UnaryShell,Plus1Roundtrip}.v; do
  rocq compile "${flags[@]}" "$file"
done
rocq check -silent "${flags[@]}" Componentize.Checks.Plus1Roundtrip
for target in negb:Negation plus1:Plus1; do
  dir=../../examples/${target%:*}
  mod=${target#*:}
  (cd "$dir" && rocq compile interface.v && rocq compile impl.v)
  rocq compile "${flags[@]}" -Q "$dir" '' "$mod.v"
  rocq check -silent "${flags[@]}" -Q "$dir" '' "Componentize.Checks.$mod"
done

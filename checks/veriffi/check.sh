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
for fixture, stem, module, backend in [
    ("negb","negb","Binary",None), ("plus1","plus1","Plus1Binary","Plus1Backend"),
    ("record","grow","GrowBinary","GrowBackend")]:
    for name, suffix in [(module,".comp.wasm"), (backend,".wasm")]:
        if name and Path(f"{name}.v").read_text() != render(Path(f"artifacts/{fixture}/rocq-{stem}{suffix}").read_bytes()):
            sys.exit(f"{name}: byte list differs from the binary")
PY
flags=(-Q "$wc/theories" wasmcomponents -Q "$vf/library" VeriFFI.library -Q "$vf/wasm" VeriFFI.wasm -Q . Componentize.Checks)
for file in "$vf"/library/{reification,target_contract}.v "$vf/wasm/Contracts.v" {Boxing,Binary,Plus1Binary,Plus1Backend,GrowBinary,GrowBackend,UnaryShell,Plus1Roundtrip,GrowRoundtrip}.v; do
  rocq compile "${flags[@]}" "$file"
done
rocq check -silent "${flags[@]}" Componentize.Checks.Boxing Componentize.Checks.Plus1Roundtrip Componentize.Checks.GrowRoundtrip
for target in negb:Negation plus1:Plus1 record:Grow; do
  dir=../../examples/${target%:*}
  mod=${target#*:}
  (cd "$dir" && rocq compile interface.v && rocq compile impl.v)
  rocq compile "${flags[@]}" -Q "$dir" '' "$mod.v"
  rocq check -silent "${flags[@]}" -Q "$dir" '' "Componentize.Checks.$mod"
done

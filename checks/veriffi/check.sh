#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
wc=$(realpath "${WASMCOMPONENTS:?set WASMCOMPONENTS to the pinned wasmcomponents checkout}")
vf=$(realpath "${VERIFFI:?set VERIFFI to the VeriFFI Wasm checkout}")
make -C "$wc" rocq
flags=(-Q "$wc/theories" wasmcomponents -Q "$vf/library" VeriFFI.library -Q "$vf/wasm" VeriFFI.wasm -Q . Componentize.Checks)
for file in "$vf"/library/{reification,target_contract}.v "$vf/wasm/Contracts.v" {ArtifactBytes,Boxing,Binary,Plus1Binary,Plus1Backend,GrowBinary,GrowBackend,UnaryShell,Plus1Roundtrip,GrowRoundtrip}.v; do
  rocq compile "${flags[@]}" "$file"
done
rocq check -silent "${flags[@]}" Componentize.Checks.Boxing Componentize.Checks.Plus1Roundtrip Componentize.Checks.GrowRoundtrip
for target in negb:Negation plus1:Plus1 record:Grow; do
  dir=../../examples/${target%:*}
  mod=${target#*:}
  (cd "$dir" && rocq compile interface.v && rocq compile impl.v)
  if [[ $mod == Plus1 ]]; then
    rocq compile "${flags[@]}" -Q "$dir" '' Plus1Contract.v
    rocq check -silent "${flags[@]}" -Q "$dir" '' Componentize.Checks.Plus1Contract
    rocq compile "${flags[@]}" -Q "$dir" '' Plus2Contract.v
    rocq check -silent "${flags[@]}" -Q "$dir" '' Componentize.Checks.Plus2Contract
  fi
  rocq compile "${flags[@]}" -Q "$dir" '' "$mod.v"
  rocq check -silent "${flags[@]}" -Q "$dir" '' "Componentize.Checks.$mod"
  if [[ $mod == Plus1 ]]; then
    rocq compile "${flags[@]}" -Q "$dir" '' Plus1Range.v
    rocq check -silent "${flags[@]}" -Q "$dir" '' Componentize.Checks.Plus1Range
    rocq compile "${flags[@]}" -Q "$dir" '' Plus2Linked.v
    rocq check -silent "${flags[@]}" -Q "$dir" '' Componentize.Checks.Plus2Linked
    for proof in Plus2Shell Plus2Memory WordReplay Plus2Success Plus1Budget; do
      rocq compile "${flags[@]}" -Q "$dir" '' "$proof.v"
    done
    rocq check -silent "${flags[@]}" -Q "$dir" '' Componentize.Checks.Plus2Shell \
      Componentize.Checks.Plus2Memory Componentize.Checks.Plus1Budget
  fi
done

  ;; Canonical UTF-8 input bytes use the same bump heap as the backend.
  ;; Canonical string lowering requests fresh storage aligned to 1. Keep the
  ;; backend's 4-byte alignment and enough space for its adapter reservation.
  (func (export "cabi_realloc") (param $old i32) (param $len i32) (param $align i32) (param $new i32) (result i32)
    (local $base i32) (local $end i64) (local $pages i32)
    (local.set $base (global.get $mem_ptr))
    (local.set $end (i64.and (i64.add (i64.add (i64.extend_i32_u (local.get $base)) (i64.extend_i32_u (local.get $new))) (i64.const 3)) (i64.const -4)))
    ;; Round the adapter-alignment slack and its entire frame into the page
    ;; count, without consuming that frame from the bump heap here.
    (if (i64.ge_u (i64.add (local.get $end) (i64.const @SLACK@)) (i64.const 4294901760)) (then unreachable))
    (local.set $pages (i32.wrap_i64 (i64.add (i64.shr_u (i64.add (local.get $end) (i64.const @SLACK@)) (i64.const 16)) (i64.const 1))))
    (if (i32.gt_u (local.get $pages) (memory.size)) (then
      (if (i32.eq (memory.grow (i32.sub (local.get $pages) (memory.size))) (i32.const -1)) (then unreachable))))
    (global.set $mem_ptr (i32.wrap_i64 (local.get $end)))
    (memory.copy (local.get $base) (local.get $old) (select (local.get $len) (local.get $new) (i32.lt_u (local.get $len) (local.get $new))))
    (local.get $base))

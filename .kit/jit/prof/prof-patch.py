#!/usr/bin/env python3
# prof-patch.py CK.C OUT.C: the walker with exact instruction accounting, for the leaf of the cell of frame.
#   cc -std=c99 -O2 -o ck-prof OUT.C      (put the binary beside ice/seed.ck, run as ck-prof run FILE.ck)
#   CK_PROF=1            prints, to stderr, the instructions retired (proc_pid_rusage, minus the cost of one reading) in each
#                        step of the walker by its key (1000+blueprint handle for an eval, 2000+frame type for a return) and
#                        in the leaf's calls ("leafn", "leafin": calls and instructions inside host.call, trampoline included)
#   CK_DUMP=PREFIX       also writes PREFIX.N before each of the leaf calls 20000 to 20007: the leaf's code, the head and the areas
# emu.py runs a dump (the AArch64 forms the emitter writes) and counts each executed word; cats.py sorts them into categories.
import sys
src = open(sys.argv[1]).read()
def sub(old, new):
    global src
    assert old in src, old
    src = src.replace(old, new, 1)
sub('#include "fb.h"', '#include <libproc.h>\n#include "fb.h"\nstatic uint64_t region_bytes;')
sub('static H ret_door; static void *ret_fn;', 'static uint64_t PK[4096], PC_[4096], PI[4096], K0; static uint64_t pprev; static int pkey = -1, pon; static uint64_t leafin, leafn;\nstatic uint64_t ri(void) { struct rusage_info_v4 r; proc_pid_rusage(getpid(), RUSAGE_INFO_V4, (rusage_info_t *)&r); return r.ri_instructions; }\nstatic void pdump(void) { if (!pon) return; fprintf(stderr, "K0 %llu leafn %llu leafin %llu\\n", (unsigned long long)K0, (unsigned long long)leafn, (unsigned long long)leafin);\n  for (int i = 0; i < 4096; i++) if (PC_[i]) fprintf(stderr, "key %d n %llu instr %llu\\n", i, (unsigned long long)PC_[i], (unsigned long long)PK[i]); }\n' + 'static H ret_door; static void *ret_fn;')
sub('static void walk(H x0) {', 'static void pdumpleaf(void *fn, int64_t k, uint64_t n) {\n  char name[256]; snprintf(name, sizeof name, "%s.%llu", getenv("CK_DUMP"), (unsigned long long)n);\n  FILE *f = fopen(name, "wb"); if (!f) return;\n  uint64_t hdr[6] = { (uint64_t)(uintptr_t)fn, (uint64_t)(uintptr_t)fb, (uint64_t)k, region_bytes, 0, 0 };\n  fwrite(hdr, 8, 6, f); fwrite(fn, 1, 40000, f);\n  { uint64_t z = 0; uint64_t off = 0, hl = FB_PAGE; fwrite(&off, 8, 1, f); fwrite(&hl, 8, 1, f); fwrite(fb, 1, FB_PAGE, f); (void)z;\n    for (int i = 0; i < A_COUNT; i++) { if (i == A_STACK) continue; uint64_t o = fb->a[i].off, len = fb->a[i].peak * fb->a[i].size; if (len > (16u << 20)) len = 16u << 20; if (!len) continue;\n      uint64_t s = o / 4096 * 4096, e = (o + len + 4095) / 4096 * 4096; fwrite(&s, 8, 1, f); uint64_t l = e - s; fwrite(&l, 8, 1, f); fwrite((uint8_t *)fb + s, 1, l, f); } }\n  fclose(f);\n}\n' + 'static void ptick(void) {\n  if (!pon) return;\n  int key = W->mode == M_EVAL ? 1000 + (int)(nd[W->x].bp & 1023) : W->mode == M_RET ? (W->k ? 2000 + fr[W->k].t : 2999) : 3000 + W->mode;\n  uint64_t now = ri();\n  if (pkey >= 0) { PK[pkey] += now - pprev - K0; PC_[pkey]++; }\n  pkey = key; pprev = ri();\n}\n' + 'static void walk(H x0) {')
sub('if (!(fb = host.region(getenv("CK_FB"), at))) die("cannot make the framebuffer");', 'if (!(fb = host.region(getenv("CK_FB"), at))) die("cannot make the framebuffer"); region_bytes = at;')
head = 'for (nhand = 0;; W->step++, nhand = 0) switch' if 'for (nhand = 0;; W->step++, nhand = 0) switch' in src else 'for (nhand = 0;; nhand = 0) switch'
ticked = head.replace('nhand = 0) switch', 'nhand = 0, ptick()) switch')
sub(head, 'if (getenv("CK_PROF") && !pon) { pon = 1; uint64_t a = ri(), b = ri(), c = ri(); (void)a; K0 = c - b; atexit(pdump); }\n  ' + ticked)
sub('if (!ret_fn || (r = host.call(ret_fn, arg)).k', 'if (getenv("CK_DUMP") && leafn >= 20000 && leafn < 20008) pdumpleaf(ret_fn, (int64_t)W->k, leafn);\n    uint64_t li = pon ? ri() : 0; Ret rr = ret_fn ? host.call(ret_fn, arg) : (Ret){0}; if (pon) { leafin += ri() - li - K0; leafn++; }\n    if (!ret_fn || (r = rr).k')
open(sys.argv[2], 'w').write(src)

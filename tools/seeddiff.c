/* seeddiff.c - the walker run with two leaves for each of its returns and restores: the leaf the run holds in the cell (the one compiled again
 * at the start, when there is one) and the seed's. Each call is made from one state of the region twice: the head and every area but the nodes'
 * are copied, the seed's leaf is called, the copy is put back, the held leaf is called, and the two are compared byte for byte, the answer too.
 * What differs is named by the area, the record and the place in it, and the process ends with 3. A run that ends with none having differed
 * says on its last line how many returns and restores it compared.
 *
 *   seeddiff run FILE [START..]      as ck, which this is built from. The files of a start are not compared (they run on what they are
 *                                    given, and what they compile is the leaf the program runs on); the nodes' areas are not, since a leaf of
 *                                    the seed that asks the bootstrap for a number makes the node of it where one that has it in a register does not.
 * It is built from bootstrap/ck.c through the macro ck.c calls its two leaves by, so the walker that runs is the one that runs everywhere.
 * Its cost is the size of the used areas at every call: a program of some hundred thousand returns takes minutes, so it is run on small ones. */
#include <stdint.h>
static void seeddiff_call(void *out, void *fn, int64_t *arg);
#define LEAF_CALL(r, fn, arg) (seeddiff_call(&(r), (fn), (arg)), (r))
#include "../bootstrap/ck.c"

typedef struct { uint64_t off, len; int area; } Seg;
static Seg seg[A_COUNT + 2]; static int nseg; static uint8_t *snap[3]; static uint64_t snapcap, compared[2];
static void *seed_fn[2]; static int seed_read;   /* index 1 is the return, 0 the restore */

static void segments(void) {
  nseg = 0; seg[nseg++] = (Seg){ 0, FB_PAGE, -1 };
  for (int i = 0; i < A_COUNT; i++) {
    if (i == A_STACK || i <= A_BY_ID) continue;
    uint64_t o = fb->a[i].off, len = fb->a[i].peak * fb->a[i].size; if (len > (16u << 20)) len = 16u << 20; if (!len) continue;
    uint64_t s = o / 4096 * 4096, e = (o + len + 4095) / 4096 * 4096; seg[nseg++] = (Seg){ s, e - s, i };
  }
}
static void take(uint8_t *to) { for (int i = 0; i < nseg; i++) { memcpy(to, (uint8_t *)fb + seg[i].off, seg[i].len); to += seg[i].len; } }
static void put_back(const uint8_t *from) {
  uint8_t keep[sizeof(Head)]; memcpy(keep, fb, sizeof(Head));   /* the nodes made meanwhile stay made, and the head says how many */
  for (int i = 0; i < nseg; i++) { memcpy((uint8_t *)fb + seg[i].off, from, seg[i].len); from += seg[i].len; }
  uint64_t m = offsetof(Head, m), a = offsetof(Head, a);
  memcpy((uint8_t *)fb + m + offsetof(Machine, handed), keep + m + offsetof(Machine, handed), offsetof(Machine, handeds) + 4 - offsetof(Machine, handed));
  memcpy((uint8_t *)fb + a, keep + a, (A_BY_ID + 1) * sizeof(Area));
}
static int private_byte(int area, uint64_t j) {   /* what the making of nodes moves */
  uint64_t m = offsetof(Head, m);
  return area == -1 && ((j >= m + offsetof(Machine, handed) && j < m + offsetof(Machine, handeds) + 4) || (j >= offsetof(Head, a) && j < offsetof(Head, a) + (A_BY_ID + 1) * sizeof(Area)));
}
/* The seed's leaf is copied to the end of the code the run maps, where what is born under a choice, and given back with it, never comes. */
static void *publish_apart(H leaf, uint64_t at) {
  uint64_t cap = fb->a[A_TEXT].cap < CODE_REGION ? fb->a[A_TEXT].cap : CODE_REGION; uint8_t *where = (uint8_t *)(uintptr_t)W->code + cap - (1u << 17) + at;
  if (at + nd[leaf].n > (1u << 16) || !host.code_publish(where, bytes + nd[leaf].off, nd[leaf].n)) die("seeddiff: the seed's leaf is not published");
  return where;
}
static void seed_leaves(void) {
  size_t len; Status why; H x = read_nodes(load(seed_path, &len), len, &why), frame = 0, choice = 0;
  if (!x) die("seeddiff: the seed beside the executable is not records");
  for (uint32_t i = 2; i < nd[x].n; i++) { H r = KID(x, i);
    if (!nd[r].comp || nd[r].n != 2 || !local_code(KID(r, 1))) continue;
    if (KID(r, 0) == E(FRAME)) frame = KID(r, 1); else if (KID(r, 0) == E(CHOICE_POINT)) choice = KID(r, 1); }
  if (!frame || !choice) die("seeddiff: the seed has no leaf for frame or for choice-point");
  seed_fn[1] = publish_apart(frame, 0); seed_fn[0] = publish_apart(choice, (nd[frame].n + 15) & ~15ull); seed_read = 1;
}
static void seeddiff_call(void *out, void *fn, int64_t *arg) {
  Ret *r = out;
  if (!seed_read && !ncp) seed_leaves();            /* read where no choice is open, which would give the nodes it made back */
  if (reading || !seed_read) { *r = host.call(fn, arg); return; }   /* a start runs on the leaves it is given; what it made is given back when its image is saved */
  int frame = fn == ret_fn; void *seeds = seed_fn[frame];
  segments(); uint64_t total = 0; for (int i = 0; i < nseg; i++) total += seg[i].len;
  if (total > snapcap) { for (int i = 0; i < 3; i++) snap[i] = realloc(snap[i], total); snapcap = total; }
  take(snap[0]); Ret seeded = host.call(seeds, arg); take(snap[2]); put_back(snap[0]); Ret held = host.call(fn, arg); take(snap[1]);
  *r = held; compared[frame]++;
  int bad = held.k != seeded.k || held.v != seeded.v; uint64_t at = 0;
  for (int i = 0; i < nseg; i++) {
    for (uint64_t j = 0; j < seg[i].len; j++) {
      if (private_byte(seg[i].area, j) || snap[1][at + j] == snap[2][at + j]) continue;
      bad = 1; fprintf(stderr, "seeddiff: %s %llu: area %d, record %llu +%llu: held %02x, seed %02x\n", frame ? "return" : "restore", (unsigned long long)compared[frame], seg[i].area,
        (unsigned long long)(seg[i].area < 0 ? 0 : (seg[i].off + j - fb->a[seg[i].area].off) / fb->a[seg[i].area].size),
        (unsigned long long)(seg[i].area < 0 ? j : (seg[i].off + j - fb->a[seg[i].area].off) % fb->a[seg[i].area].size), snap[1][at + j], snap[2][at + j]);
      break;
    }
    at += seg[i].len;
  }
  if (bad) { fprintf(stderr, "seeddiff: %s %llu: held (v %lld k %lld), seed (v %lld k %lld)\n", frame ? "return" : "restore", (unsigned long long)compared[frame], (long long)held.v, (long long)held.k, (long long)seeded.v, (long long)seeded.k); fflush(stderr); _exit(3); }
}
static void __attribute__((destructor)) seeddiff_end(void) { fprintf(stderr, "seeddiff: %llu returns and %llu restores compared, none differing\n", (unsigned long long)compared[1], (unsigned long long)compared[0]); }

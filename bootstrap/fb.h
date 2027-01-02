/* fb.h - the framebuffer's layout and the catalogue's numbers, as the C compiler needs them.
 * Made by region/header.ck from lens/words.ck and region/layout.ck (spec/framebuffer.md).
 * It is not written by hand: change the nodes and run 'make header'. */
#ifndef CK_FB_H
#define CK_FB_H
#include <stdint.h>
typedef uint32_t H;                       /* a handle: an index into the node table; 0 is nothing */
#define ROOT 1u
#define E(n) ((H)((n) + 1))               /* handle of catalogue entry n, n below SEEDED */
#define SEEDED 128u
enum {
BYTES = 1, TEXT = 2, NAT = 3, INT = 4, U8 = 5, U16 = 6, U32 = 7,
U64 = 8, I8 = 9, I16 = 10, I32 = 11, I64 = 12, F32 = 13, F64 = 14, LIST = 16, NO = 32, YES = 33, QUOTE = 34, ARG = 35, RECIPE = 36, CALL = 37, SELF = 38, SEQ = 39,
CHOICE = 40, FAIL = 41, CUT = 42, ALL = 43, NEED = 44, RECOVER = 45, ADD = 46, SUB = 47,
MUL = 48, EQ = 49, LT = 50, NATIVE_OP = 51, CODE = 52, FRAMEBUFFER = 53, AREA = 54, MACHINE = 55,
NODE = 56, FRAME = 57, LINK = 58, ACTIVATION = 59, CHOICE_POINT = 60, GATHERED = 61, WORD_TABLE = 62, BYTE_TABLE = 63,
BLUEPRINT = 64, COUNT = 65, CHILD = 66, BYTE = 67, LEAF = 68, PACK = 69, JOIN = 70, BIND = 71,
BINDING = 72, UP = 73, BASE = 74, LAZY = 75, READ = 76, PRINT = 77, ID = 78, FILE_OP = 79,
CLOCK = 80, STEP = 81, OUTCOME = 82, DIV = 83, MOD = 84, FAULT = 85, LAYER = 86, ENCODE = 87,
DECODE = 88, HOLD = 89, HELD = 90, TRAIL = 91, NOTE = 92, UNBIND = 93, PEEK = 94, HANDLE = 95,
AT = 96, CAS = 97, HOST = 98, RANGE = 99, LET = 100, OUTSIDE = 101, BOUND = 102, AFTER = 103,
NOTHING = 104, CLOSE = 105, CLOSED = 106, BAND = 107, BOR = 108, BXOR = 109, SHL = 110, SHR = 111,
FAST = 112, ROOM = 113, ROOM_TRAIL = 114, TAKE = 115, LOAD = 116, STORE = 117, WADD = 118, WSUB = 119,
WMUL = 120, ULT = 121, UDIV = 122, UMOD = 123, HOST_TARGET = 124, HAS_TARGET = 125, SUBSTRATE = 126, LANE = 127,
LAST = 127 };
#define FB_ENTRY_NAMES \
[0] = "root", [1] = "bytes", [2] = "text", [3] = "nat", [4] = "int", [5] = "u8", \
[6] = "u16", [7] = "u32", [8] = "u64", [9] = "i8", [10] = "i16", [11] = "i32", \
[12] = "i64", [13] = "f32", [14] = "f64", [16] = "list", [32] = "no", [33] = "yes", [34] = "quote", [35] = "arg", \
[36] = "recipe", [37] = "call", [38] = "self", [39] = "seq", [40] = "choice", [41] = "fail", \
[42] = "cut", [43] = "all", [44] = "need", [45] = "recover", [46] = "add", [47] = "sub", \
[48] = "mul", [49] = "eq", [50] = "lt", [51] = "native", [52] = "code", [53] = "framebuffer", \
[54] = "area", [55] = "machine", [56] = "node", [57] = "frame", [58] = "link", [59] = "activation", \
[60] = "choice-point", [61] = "gathered", [62] = "word-table", [63] = "byte-table", [64] = "blueprint", [65] = "count", \
[66] = "child", [67] = "byte", [68] = "leaf", [69] = "pack", [70] = "join", [71] = "bind", \
[72] = "binding", [73] = "up", [74] = "base", [75] = "lazy", [76] = "read", [77] = "print", \
[78] = "id", [79] = "file", [80] = "clock", [81] = "step", [82] = "outcome", [83] = "div", \
[84] = "mod", [85] = "fault", [86] = "layer", [87] = "encode", [88] = "decode", [89] = "hold", \
[90] = "held", [91] = "trail", [92] = "note", [93] = "unbind", [94] = "peek", [95] = "handle", \
[96] = "at", [97] = "cas", [98] = "host", [99] = "range", [100] = "let", [101] = "outside", \
[102] = "bound", [103] = "after", [104] = "nothing", [105] = "close", [106] = "closed", [107] = "band", \
[108] = "bor", [109] = "bxor", [110] = "shl", [111] = "shr", [112] = "fast", [113] = "room", \
[114] = "room-trail", [115] = "take", [116] = "load", [117] = "store", [118] = "wadd", [119] = "wsub", \
[120] = "wmul", [121] = "ult", [122] = "udiv", [123] = "umod", [124] = "host-target", [125] = "has-target", \
[126] = "substrate", [127] = "lane",
#define TARGET_AAPCS64 UINT64_C(1297036695148953601)
#define TARGET_AMD64_SYSV UINT64_C(1297036695148953602)
#define E_MEMBER_INDEX UINT64_C(1153484467445170460)
#define E_MEMBER_SHAPE UINT64_C(1153484467445170461)
#define OBSERVES UINT64_C(966770)
#define HANDS UINT64_C(913979)
#define REST_TOLD UINT64_C(796227)
enum { A_NODES, A_LEAF_BYTES, A_CHILDREN, A_BY_CONTENT, A_BY_ID, A_FRAMES, A_LINKS, A_ACTIVATIONS, A_ARGUMENTS, A_CHOICE_POINTS, A_GATHERED, A_BORN_CODE, A_BINDINGS, A_BOUND_BY_NODE, A_OUTSIDE, A_CELLS, A_TRAIL, A_READER_OPENED, A_GATHERING_CHILDREN, A_GATHERING_BYTES, A_PRINT_NUMBERS, A_TEXT, A_STACK, A_ASKED, A_ANSWERED, A_AFTER, A_NOTED, A_ROOMS, A_ROOM_TRAIL, A_GIVES, A_IDS, A_VALUES, A_SEEN, A_TOUCHED, A_FOREIGN_CELLS, A_SUSPENDED, A_PENDING, A_TALLIES, A_EFFECTS, A_ASKS, A_DECLINES, A_COUNT };
#define FB_AREA_NAMES "nodes", "leaf-bytes", "children", "by-content", "by-id", "frames", "links", "activations", "arguments", "choice-points", "gathered", "born-code", "bindings", "bound-by-node", "outside", "cells", "trail", "reader-opened", "gathering-children", "gathering-bytes", "print-numbers", "text", "stack", "asked", "answered", "after", "noted", "rooms", "room-trail", "gives", "ids", "values", "seen", "touched", "foreign-cells", "suspended", "pending", "tallies", "effects", "asks", "declines",
enum { S_LANES, S_NODES, S_LEAF_BYTES, S_CHILDREN, S_IDS, S_BY_CONTENT, S_BY_ID, S_COUNT };
#define FB_SUBSTRATE_AREA_NAMES "lanes", "nodes", "leaf-bytes", "children", "ids", "by-content", "by-id",
enum { F_NONE, F_SEQ, F_ARGS, F_CUT, F_FAIL, F_ALL, F_NEED, F_RECOVER, F_HANDLER, F_OUTCOME, F_LAYER, F_LET, F_ASIDE, F_COUNT };
#define FB_FRAME_NAMES "?", "seq", "args", "cut", "fail", "all", "need", "recover", "handler", "outcome", "layer", "let", "aside",
enum { M_EVAL, M_RET, M_FAILED, M_FAULT, M_DONE, M_COUNT };
#define FB_MODE_NAMES "eval", "ret", "failed", "fault", "done",
enum { S_OK, S_ARG, S_ARITY, S_CHILD_LENGTH, S_COMPOSITE_ONLY, S_CRASH, S_DECLINED, S_EMPTY, S_FAULT, S_FORWARD, S_FULL, S_ID, S_IMAGE, S_IRREVERSIBLE, S_KEPT, S_KIND, S_LEAF_ONLY, S_MINIMAL, S_NAN, S_NO_ANSWER, S_NO_FILE, S_NO_NATIVE, S_NO_NODE, S_NO_PATH, S_NO_RECIPE, S_NO_REGION, S_NO_SYMBOL, S_NODE, S_NOT_A_RECIPE, S_NOT_CANONICAL, S_NOTHING, S_NOTHING_BLUEPRINT, S_NOTHING_CHILD, S_NOTHING_IN, S_ORDINAL, S_RANGE, S_ROOT, S_SHORT, S_SYNTAX, S_TRAILING, S_UNBOUND, S_UNKNOWN, S_UTF8, S_WIDTH, S_ZERO, };
#define FB_STATUS_NAMES "ok", "arg", "arity", "child-length", "composite-only", "crash", "declined", "empty", "fault", "forward", "full", "id", "image", "irreversible", "kept", "kind", "leaf-only", "minimal", "nan", "no-answer", "no-file", "no-native", "no-node", "no-path", "no-recipe", "no-region", "no-symbol", "node", "not-a-recipe", "not-canonical", "nothing", "nothing-blueprint", "nothing-child", "nothing-in", "ordinal", "range", "root", "short", "syntax", "trailing", "unbound", "unknown", "utf8", "width", "zero",
typedef struct { H bp; H by; uint32_t mode; H at; H x; H v; H reason; uint32_t env; uint32_t cut; uint32_t k; uint32_t outcome; uint32_t gathers; uint32_t ids; uint32_t hand; uint32_t ncode; H handed; uint32_t handeds; uint32_t fresh; uint64_t step; uint64_t code; uint64_t serve; uint64_t one; uint32_t loose; uint32_t in_native; } Machine;
typedef struct { H bp; H by; H of; uint32_t size; uint64_t peak; uint64_t off; uint64_t cap; uint64_t n; } Area;
typedef struct { H bp; H by; uint32_t ida; uint8_t comp; uint8_t settled; uint8_t trusted; uint8_t stands; uint64_t n; uint64_t off; } Node;
typedef struct { H bp; H by; uint64_t aux; uint32_t t; H node; uint32_t i; uint32_t env; uint32_t cut; uint32_t vals; uint32_t k; uint32_t mact; uint32_t mlink; uint8_t pad[4]; } Frame;
typedef struct { H bp; H by; H v; uint32_t next; } Link;
typedef struct { H v; H why; } Argument;
typedef struct { H bp; H by; uint64_t lim; H recipe; uint32_t off; uint32_t n; uint32_t up; uint32_t cut; uint32_t charged; uint32_t since; uint8_t pad[4]; } Activation;
typedef struct { H bp; H by; uint32_t all; H node; uint32_t i; uint32_t env; uint32_t k; uint32_t mfr; uint32_t mlink; uint32_t mact; uint32_t marg; uint32_t coll; uint32_t mbind; uint32_t mtrail; uint32_t mafter; uint32_t mroom; uint32_t mnode; uint32_t mcoll; uint32_t hand; uint8_t pad[4]; uint64_t mkids; uint64_t mbytes; uint64_t mtake; uint64_t mids; } ChoicePoint;
typedef struct { H bp; H by; uint32_t id; H v; } Gathered;
typedef struct { H bp; H by; H leaf; uint32_t off; } Code;
typedef struct { H bp; H by; H entry; H impl; uint32_t prev; uint32_t sees; H fast; uint32_t uses; uint64_t steps; uint64_t under; uint32_t made; uint32_t seen; uint32_t ran; uint32_t fell; uint64_t coded; uint32_t delay; uint32_t skip; uint64_t over; uint64_t laid; } Binding;
typedef struct { H bp; H by; H key; H old; } Trail;
typedef struct { H bp; H by; uint32_t writes; uint8_t pad[4]; uint64_t size; } Room;
typedef struct { H bp; H by; uint32_t old; uint8_t pad[4]; uint64_t at; } RoomTrail;
typedef struct { uint64_t symbol; uint64_t adopt; uint64_t region; uint8_t leaves[256]; uint8_t cells[512]; } Doors;
typedef struct { H bp; H by; uint32_t pid; uint32_t group; uint64_t steps; uint64_t uses; uint64_t ran; uint64_t fell; uint64_t coded; uint64_t timed; uint64_t cpu; uint64_t trodden; uint8_t program[80]; uint32_t entered; uint32_t missed; uint64_t reads; uint64_t writes; uint64_t peak; uint64_t instructions; uint32_t unvouched; uint32_t faulted; } Tally;
typedef struct { uint64_t step; uint64_t entry; uint64_t offset; uint64_t told; uint32_t kind; uint32_t reason; } Decline;
typedef struct { uint64_t ticket; uint64_t pid; uint64_t state; uint64_t steps; uint64_t raised; uint64_t left; } Ask;
typedef struct { uint32_t count; H node; uint32_t low; uint32_t top; uint32_t crest; uint32_t returning; uint64_t visited; } Give;
typedef struct { uint64_t word; } Heads;
typedef struct { uint64_t share; uint64_t charged; uint32_t lane; H leave; uint8_t name[32]; uint64_t allowance; uint32_t taken; uint32_t rested; uint32_t entered; uint32_t started; uint32_t chosen; uint32_t claimed; uint32_t unchosen; uint32_t imaged; uint64_t choosing; uint64_t trodden; uint64_t coded; uint64_t timed; uint64_t roots; uint32_t unvouched; uint32_t faulted; uint64_t unclean; uint64_t moved; uint64_t entering; uint64_t loading; uint64_t deciding; uint64_t saving; uint64_t resuming; uint64_t unbound; uint64_t later; uint64_t handed; uint32_t missed; uint32_t depth; uint32_t forwarding; uint32_t low; uint32_t top; uint32_t active; uint32_t outer; uint32_t pending; uint64_t resolves; uint64_t hits; uint64_t births; uint64_t recent; uint64_t adopts; uint64_t joins; uint64_t forwarded; uint8_t constants[512]; uint8_t entries[192]; uint64_t cellbit; uint64_t celldense; uint64_t boundbit; uint64_t bounddense; uint64_t printbit; uint64_t printdense; uint64_t foreignbit; uint64_t foreigndense; uint64_t interpreted; } Member;
typedef struct { uint8_t magic[8]; H bp; H by; uint32_t version; uint32_t areas; uint32_t lanes; uint32_t pid; uint64_t share; uint64_t bytes; uint64_t ids; uint64_t start; uint64_t made; uint64_t allowance; uint64_t charged; uint64_t buried; uint64_t tide; uint64_t catalogue; Area a[S_COUNT]; } Substrate;
typedef struct { H bp; H by; uint64_t who; uint64_t start; uint32_t n; uint32_t sw; uint64_t charged; uint64_t forwarded; uint64_t inbox; uint64_t bell; uint64_t post; uint64_t pending; uint64_t postFirst; uint64_t nodes; uint64_t leaves; uint64_t children; uint64_t ids; uint64_t turn; uint64_t refused; uint64_t starved; uint64_t waited; } Lane;
typedef struct { uint8_t magic[8]; H bp; H by; uint32_t version; uint32_t areas; uint32_t pid; uint32_t floor; uint64_t bytes; Machine m; Area a[A_COUNT]; Doors d; Member me; uint64_t mki; uint64_t keep; uint64_t declined; } Head;
#define FB_MAGIC "CKFB1\n\0"
#define FB_SUBSTRATE_MAGIC "CKSUB1\n\0"
#define FB_VERSION 72u
#define FB_CATALOGUE UINT64_C(11324625994981726)
#define FB_PAGE 16384u
#define FB_HUE 128u
#define PM 1073741823ull
#define COOL 1073741824ull
#define FB_OUTSIDE_SHIFT 31u
#define OUT 2147483648ull
#define OMOST 2147483647ull
#define OWN 4611686018427387904ull
#define FB_STACK_SHARE 8u
#define FB_STACK_LEAST 1048576u
enum { FB_LANE, FB_HANDLES, FB_STACK, FB_BITS };   /* a reservation made by the bootstrap */
#define FB_AREA_ROWS {NODE, sizeof(Node), FB_LANE}, {BYTE_TABLE, 1, FB_LANE}, {WORD_TABLE, 4, FB_LANE}, {WORD_TABLE, 4, 1073741824ull}, {WORD_TABLE, 4, 1073741824ull}, {FRAME, sizeof(Frame), 103079215104ull}, {LINK, sizeof(Link), 34359738368ull}, {ACTIVATION, sizeof(Activation), 85899345920ull}, {WORD_TABLE, 4, 8589934592ull}, {CHOICE_POINT, sizeof(ChoicePoint), 240518168576ull}, {GATHERED, sizeof(Gathered), 34359738368ull}, {CODE, sizeof(Code), 4294967296ull}, {BINDING, sizeof(Binding), 17179869184ull}, {BYTE_TABLE, sizeof(Heads), FB_HANDLES}, {BINDING, sizeof(Binding), 4294967296ull}, {WORD_TABLE, 4, FB_HANDLES}, {TRAIL, sizeof(Trail), 34359738368ull}, {WORD_TABLE, 4, 8589934592ull}, {WORD_TABLE, 4, 8589934592ull}, {BYTE_TABLE, 1, 274877906944ull}, {WORD_TABLE, 4, FB_HANDLES}, {BYTE_TABLE, 1, 274877906944ull}, {BYTE_TABLE, 1, 67108864ull}, {BYTE_TABLE, 1, 274877906944ull}, {BYTE_TABLE, 1, 274877906944ull}, {WORD_TABLE, 4, 8589934592ull}, {WORD_TABLE, 4, 8589934592ull}, {BYTE_TABLE, 1, 4294967296ull}, {ROOM_TRAIL, sizeof(RoomTrail), 51539607552ull}, {BYTE_TABLE, sizeof(Give), 32ull}, {BYTE_TABLE, 1, FB_LANE}, {WORD_TABLE, 4, 8589934592ull}, {WORD_TABLE, 4, 1024ull}, {BYTE_TABLE, 1, FB_BITS}, {WORD_TABLE, 4, FB_HANDLES}, {BYTE_TABLE, 1, 274877906944ull}, {WORD_TABLE, 4, 8589934592ull}, {BYTE_TABLE, sizeof(Tally), 33554432ull}, {BYTE_TABLE, 1, 4294967296ull}, {BYTE_TABLE, sizeof(Ask), 16777216ull}, {BYTE_TABLE, sizeof(Decline), 4294967296ull}, {LANE, sizeof(Lane), 152ull}, {NODE, sizeof(Node), 137438953472ull}, {BYTE_TABLE, 1, 274877906944ull}, {WORD_TABLE, 4, 274877906944ull}, {BYTE_TABLE, 1, 154618822656ull}, {WORD_TABLE, 4, 34359738368ull}, {WORD_TABLE, 4, 34359738368ull},
#define FB_OWN(X) X(fb->pid) X(fb->bytes) X(fb->mki) X(fb->keep) X(W->code) X(W->serve) X(fb->d.symbol) X(fb->d.adopt) X(fb->d.region) X(fb->d.leaves) X(fb->d.cells) X(fb->me.allowance) X(fb->me.entered) X(fb->me.coded) X(fb->me.timed) X(fb->me.chosen) X(fb->me.claimed) X(fb->me.unchosen) X(fb->me.imaged) X(fb->me.missed) X(fb->me.choosing) X(fb->me.trodden) X(fb->me.interpreted) X(fb->me.unvouched) X(fb->me.faulted) X(fb->me.unclean) X(fb->me.moved) X(fb->me.entering) X(fb->me.loading) X(fb->me.deciding) X(fb->me.saving) X(fb->me.resuming) X(fb->me.unbound) X(fb->me.later) X(fb->me.handed) X(fb->me.depth) X(fb->me.forwarding) X(fb->me.low) X(fb->me.top) X(fb->me.active) X(fb->me.outer) X(fb->me.pending) X(fb->me.resolves) X(fb->me.hits) X(fb->me.births) X(fb->me.recent) X(fb->me.adopts) X(fb->me.joins) X(fb->me.forwarded) X(fb->me.constants) X(fb->me.entries) X(fb->me.cellbit) X(fb->me.boundbit) X(fb->me.printbit) X(fb->me.foreignbit) X(fb->a[A_STACK]) X(sub->pid) X(sub->allowance) X(sub->bytes) X(ln->who)
#define FB_KEPT(X) X(fb->a[A_BINDINGS]) X(fb->a[A_BOUND_BY_NODE]) X(fb->a[A_CELLS]) X(fb->a[A_ROOMS]) X(fb->a[A_GIVES]) X(fb->a[A_TOUCHED]) X(fb->a[A_FOREIGN_CELLS]) X(sub->a[S_LANES]) X(sub->a[S_NODES]) X(sub->a[S_LEAF_BYTES]) X(sub->a[S_CHILDREN]) X(sub->a[S_IDS]) X(sub->a[S_BY_CONTENT]) X(sub->a[S_BY_ID])
#if defined(CK_LATE) && defined(__APPLE__)   /* the loader binds each function a program names at every start, about 40,000 instructions; looked up where it is first called, 11,000, and none for a start that does not call it */
#define LATE(N) ({ static __typeof__(N) *late_; if (!late_ && !(late_ = (__typeof__(N) *)dlsym(RTLD_NEXT, #N))) die("the host lacks " #N); late_; })
#define access(...) LATE(access)(__VA_ARGS__)
#define atexit(...) LATE(atexit)(__VA_ARGS__)
#define connect(...) LATE(connect)(__VA_ARGS__)
#define ftruncate(...) LATE(ftruncate)(__VA_ARGS__)
#define futimens(...) LATE(futimens)(__VA_ARGS__)
#define getcwd(...) LATE(getcwd)(__VA_ARGS__)
#define geteuid(...) LATE(geteuid)(__VA_ARGS__)
#define getrlimit(...) LATE(getrlimit)(__VA_ARGS__)
#define host_statistics64(...) LATE(host_statistics64)(__VA_ARGS__)
#define kill(...) LATE(kill)(__VA_ARGS__)
#define mach_host_self(...) LATE(mach_host_self)(__VA_ARGS__)
#define mach_port_deallocate(...) LATE(mach_port_deallocate)(__VA_ARGS__)
#define madvise(...) LATE(madvise)(__VA_ARGS__)
#define mkdir(...) LATE(mkdir)(__VA_ARGS__)
#define poll(...) LATE(poll)(__VA_ARGS__)
#define pthread_attr_destroy(...) LATE(pthread_attr_destroy)(__VA_ARGS__)
#define pthread_attr_getstacksize(...) LATE(pthread_attr_getstacksize)(__VA_ARGS__)
#define pthread_attr_init(...) LATE(pthread_attr_init)(__VA_ARGS__)
#define pthread_attr_setstack(...) LATE(pthread_attr_setstack)(__VA_ARGS__)
#define pthread_create(...) LATE(pthread_create)(__VA_ARGS__)
#define pthread_jit_write_protect_np(...) LATE(pthread_jit_write_protect_np)(__VA_ARGS__)
#define pthread_join(...) LATE(pthread_join)(__VA_ARGS__)
#define rename(...) LATE(rename)(__VA_ARGS__)
#define send(...) LATE(send)(__VA_ARGS__)
#define setsockopt(...) LATE(setsockopt)(__VA_ARGS__)
#define shm_open(...) LATE(shm_open)(__VA_ARGS__)
#define shm_unlink(...) LATE(shm_unlink)(__VA_ARGS__)
#define shutdown(...) LATE(shutdown)(__VA_ARGS__)
#define sigaction(...) LATE(sigaction)(__VA_ARGS__)
#define sigaltstack(...) LATE(sigaltstack)(__VA_ARGS__)
#define signal(...) LATE(signal)(__VA_ARGS__)
#define socket(...) LATE(socket)(__VA_ARGS__)
#define sys_icache_invalidate(...) LATE(sys_icache_invalidate)(__VA_ARGS__)
#define sysconf(...) LATE(sysconf)(__VA_ARGS__)
#define sysctlbyname(...) LATE(sysctlbyname)(__VA_ARGS__)
#define unlink(...) LATE(unlink)(__VA_ARGS__)
#define usleep(...) LATE(usleep)(__VA_ARGS__)
#define vm_copy(...) LATE(vm_copy)(__VA_ARGS__)
#define _NSGetExecutablePath(...) LATE(_NSGetExecutablePath)(__VA_ARGS__)
#endif
#endif

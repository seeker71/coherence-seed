/* Seed bootstrap. ck run evaluates a program, ck text emits its bytes, and seed-run accepts numeric requests.
 * The host backs the shared framebuffer. share/share.ck joins it through adopt.
 * region/header.ck derives fb.h from the catalogue and layout. See spec/framebuffer.md. */
#define _GNU_SOURCE   /* Darwin's headers do not read it */
#ifdef __CYGWIN__
#include <io.h>
#define CK_LEAF_ABI __attribute__((sysv_abi))   /* a leaf is called as the Seed calls, not as Windows does */
#define GIVE_PAGE(p, reused) ((void)0)
#else
#define CK_LEAF_ABI
#endif
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stddef.h>
#include <limits.h>
#include <errno.h>
#include <fcntl.h>
#include <unistd.h>
#include <pthread.h>
#include <sys/mman.h>
#ifdef __APPLE__
#include <mach-o/dyld.h>
#include <Block.h>
#include <mach/mach.h>
#include <libkern/OSCacheControl.h>
#include <dispatch/dispatch.h>
#include <sys/sysctl.h>
#define GIVE_PAGE(p, reused) madvise(p, FB_PAGE, (reused) ? MADV_FREE_REUSE : MADV_FREE_REUSABLE)   /* a page goes back to the host, from a shared object too, and is counted again once reused */
#endif
#include <sys/resource.h>
#ifdef __linux__
#include <sys/statvfs.h>
#define GIVE_PAGE(p, reused) ((reused) ? 0 : madvise(p, FB_PAGE, MADV_REMOVE))
#endif
#include <sys/stat.h>
#include <sys/socket.h>
#include <poll.h>
#include <sys/un.h>
#include <dlfcn.h>
#include <signal.h>
#include <setjmp.h>
#define CK_LATE   /* fb.h names the functions a start seldom calls, which are looked up when called */
#include "fb.h"
#ifdef __APPLE__
/* The copied unary callback owns its one-shot event even if the waiter has already left. */
static void *h_completion(dispatch_block_t event) { return event ? (void *)Block_copy(^(void *value){ (void)value; event(); }) : (void *)dispatch_block_create(0, ^{}); }
static void *h_dlsym(void *handle, const char *name) { return handle == RTLD_DEFAULT && !strcmp(name, "ck_completion") ? (void *)h_completion : dlsym(handle, name); }
#define h_profile_clock() ((int64_t)clock_gettime_nsec_np(CLOCK_UPTIME_RAW)) /* elapsed awake time for timed and coded */
static int64_t h_clock(int work) { return (int64_t)clock_gettime_nsec_np(work ? CLOCK_PROCESS_CPUTIME_ID : CLOCK_MONOTONIC_RAW); }
#define STAMP(st, w) (st).st_##w##timespec   /* a file's time of change (m) or of status (c) as the host names it */
/* A jump out of a handler that keeps no signal mask leaves the thread, for macOS, on the handler's stack, where the next overflow would
 * find none: a signal whose handler returns gives the stack back. Elsewhere the stack pointer alone says it. */
static void die(const char *); static void h_back(int sig, siginfo_t *info, void *at) { (void)sig; (void)info; ((ucontext_t *)at)->uc_onstack = 0; }
static void h_landed(void) { struct sigaction sa, was; memset(&sa, 0, sizeof sa); sa.sa_sigaction = h_back; sa.sa_flags = SA_SIGINFO | SA_ONSTACK; sigemptyset(&sa.sa_mask);
  sigaction(SIGFPE, &sa, &was); raise(SIGFPE); sigaction(SIGFPE, &was, NULL); }
#else
#define h_landed() ((void)0)
static void *h_dlsym(void *handle, const char *name) { return dlsym(handle == (void *)(intptr_t)-2 ? RTLD_DEFAULT : handle, name); }   /* Darwin's default handle is -2, Linux's NULL. */
#define h_profile_clock() h_clock(0)
static int64_t h_clock(int work) { struct timespec t; clock_gettime(work ? CLOCK_PROCESS_CPUTIME_ID : CLOCK_MONOTONIC, &t); return (int64_t)t.tv_sec * 1000000000 + t.tv_nsec; }
#define STAMP(st, w) (st).st_##w##tim
#endif
/* Code leaves name the Seed calling convention and the processor that implements it. */
#if defined(__aarch64__) && defined(__LP64__) && (defined(__APPLE__) || defined(__linux__))
#define HOST_ABI TARGET_AAPCS64
#elif defined(__x86_64__) && defined(__LP64__) && (defined(__APPLE__) || defined(__linux__) || defined(__CYGWIN__))
#define HOST_ABI TARGET_AMD64_SYSV
#else
#define HOST_ABI 0
#endif

static int send_fd(int fd, const uint8_t *p, uint64_t n) {   /* a write takes at most 2^31 - 1 bytes */
  while (n) { ssize_t w = write(fd, p, n < (1u << 30) ? (size_t)n : (1u << 30)); if (w < 0 && errno == EINTR) continue;
    if (w <= 0) return 0;
    p += w; n -= (uint64_t)w; }
  return 1;
}
static void put(int fd, const char *s) { if (!send_fd(fd, (const uint8_t *)s, strlen(s))) exit(2); }
static void die(const char *m) { put(2, "ck: "); put(2, m); put(2, "\n"); exit(2); }
static void say(const char *a, const char *b) { put(1, a); put(1, b); put(1, "\n"); }
/* Every process stands in /ck.seen, a row each with the name its region is published under or none (spec/framebuffer.md, "The processes
 * seen"): a start takes away the rows of processes now gone, and writes its own; the row goes when the process ends by exit. */
typedef struct { uint32_t pid; char name[60]; } Seen;
#define SEEN 1024
static Seen *seen_slot = &(Seen){ 0, "" }; static const char *seen_name;   /* a row of its own while the table has none */
static void release_seen(Seen *row, uint32_t pid) { __atomic_compare_exchange_n(&row->pid, &pid, 0, 0, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST); }
static void unseen(void) { release_seen(seen_slot, (uint32_t)getpid()); }
static void *everyone(const char *name, size_t n) {   /* a table every process shares by its name, sized by the first that made it */
  int fd = shm_open(name, O_CREAT | O_RDWR, 0600); void *rows = MAP_FAILED;
  if (fd >= 0) { if (ftruncate(fd, (off_t)n)) errno = 0; rows = mmap(NULL, n, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0); close(fd); }
  return rows == MAP_FAILED ? NULL : rows;
}
static const char *shown_as(const char *asked) {
  uint32_t me = (uint32_t)getpid(), none = 0; Seen *seen_rows = everyone("/ck.seen", SEEN * sizeof(Seen));
  for (int i = 0; seen_rows && i < SEEN; i++) { uint32_t pid = __atomic_load_n(&seen_rows[i].pid, __ATOMIC_ACQUIRE);
    if (pid && kill((pid_t)pid, 0) && errno == ESRCH) release_seen(&seen_rows[i], pid); }
  for (int i = SEEN; seen_rows && i-- > 0; none = 0)   /* a row that still names a region an ended run left is not taken: tools/fb.ck lets those go */
    if (!seen_rows[i].name[0] && __atomic_compare_exchange_n(&seen_rows[i].pid, &none, me, 0, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST)) {
      if (seen_rows[i].name[0]) { release_seen(&seen_rows[i], me); continue; }  /* a publisher finished between the read and claim */
      seen_slot = &seen_rows[i]; snprintf(seen_slot->name, sizeof seen_slot->name, "%s", asked ? asked : ""); atexit(unseen); break; }
  return asked;
}
/* ---- the host: every capability the floor takes from it, one function each ------- */
typedef struct { int64_t v, k; } Ret;              /* what code answers: v, and k saying what v is */
typedef struct {
  void *(*region)(const char *name, uint64_t n);   /* the one shared region, zeroed */
  void *(*code_map)(size_t);                       /* reserve the one executable region */
  int (*code_publish)(void *, const void *, size_t); /* copy and expose one completed function */
  int64_t (*file_read)(const char *, uint8_t *to, uint64_t cap, uint64_t *written);
  int64_t (*exchange)(const char *, const uint8_t *send, uint64_t n, uint8_t *to, uint64_t cap, uint64_t *written, int64_t seconds, int keep_write);   /* a local socket: send n, read to its end; -3 past seconds (0: no limit) */
  int64_t (*file_write)(const char *, const uint8_t *, uint64_t n);   /* a file written whole under a name of its folder, then renamed */
  Ret (*call)(void *fn, const int64_t *a);
  int64_t (*clock)(int work);                      /* nanoseconds that only move forward: the clock's, or with work this process's on the processor */
  void *(*symbol)(const char *name);               /* where the host keeps what it calls by that name */
  void (*guard)(void (*on)(int), void *stack, size_t n);   /* a fault of the processor is handed to on, on its own stack */
  uint64_t (*memory)(void);                        /* available bytes on this host now */
  int64_t (*file_piece)(const char *, uint64_t at, uint8_t *to, uint64_t n, uint64_t says[5]);   /* n bytes of a file from at, and what
                                                   stat says of it: device, inode, size, and its times of change and of status to the nanosecond */
  int (*file_kept)(const char *, uint8_t *to, uint64_t n);   /* a kept answer of exactly n bytes, marked used; not a read of the run */
} Host;
#ifdef __CYGWIN__
/* Windows x64 exception record prefix. The SDK's BYTE, INT and HANDLE
 * names collide with the catalogue. */
typedef struct { uint32_t code, flags; void *nested, *address; uint32_t count; uintptr_t args[15]; } WinFault;
__declspec(dllimport) void *VirtualAlloc(void *, size_t, unsigned, unsigned);
__declspec(dllimport) int VirtualFree(void *, size_t, unsigned);
__declspec(dllimport) int DeviceIoControl(void *, unsigned, void *, unsigned, void *, unsigned, unsigned *, void *);
__declspec(dllimport) void *CreateFileMappingW(void *, void *, unsigned, unsigned, unsigned, const void *);
__declspec(dllimport) void *MapViewOfFileEx(void *, unsigned, unsigned, unsigned, size_t, void *);
__declspec(dllimport) int UnmapViewOfFile(void *);
__declspec(dllimport) int CloseHandle(void *);
/* An NTFS sparse file keeps the named region available after its owner exits. */
static void *win_view(int fd, uint64_t n, int writing, int create, void *place) {
  void *file = (void *)(intptr_t)_get_osfhandle(fd);
  unsigned done;
  if (create && !DeviceIoControl(file, 0x900c4, NULL, 0, NULL, 0, &done, NULL)) return MAP_FAILED;
  void *mapping = CreateFileMappingW(file, NULL, writing ? 4 : 2, n >> 32, (unsigned)n, NULL);
  if (!mapping) return MAP_FAILED;
  /* Leave the low MSYS process table slots free for later joins. */
  void *view = place ? MapViewOfFileEx(mapping, writing ? 2 : 4, 0, 0, n, place) : NULL;
  for (uintptr_t at = 0x300000000000ULL; !place && !view && at < 0x700000000000ULL; at += 0x40000000000ULL)
    view = MapViewOfFileEx(mapping, writing ? 2 : 4, 0, 0, n, (void *)at);
  CloseHandle(mapping);
  return view ? view : MAP_FAILED;
}
static void *win_mmap(void *p, size_t n, int prot, int flags, int fd, off_t offset) {
  if (!offset && flags == MAP_SHARED && fd >= 0 && n > UINT32_MAX)
    return win_view(fd, n, prot & PROT_WRITE, 0, p);
  return mmap(p, n, prot, flags, fd, offset);
}
static int win_munmap(void *p, size_t n) {
  if (n > UINT32_MAX && UnmapViewOfFile(p)) return 0;
  return munmap(p, n);
}
__declspec(dllimport) void *AddVectoredExceptionHandler(unsigned, int (*)(WinFault **));
enum { MEM_COMMIT = 4096, MEM_RESERVE = 8192, PAGE_READWRITE = 4 };
static uintptr_t sparse_base, sparse_end, table_span;
static int commit_page(WinFault **e) {
  WinFault *r = *e;
  if (r->code != 0xc0000005u || r->count < 2 || r->args[0] > 1) return 0;
  uintptr_t p = r->args[1] & ~(uintptr_t)(FB_PAGE - 1);
  if (p < sparse_base || p >= sparse_end) return 0;
  return VirtualAlloc((void *)p, FB_PAGE, MEM_COMMIT, PAGE_READWRITE) ? -1 : 0;
}
#endif
static void *h_region(const char *name, uint64_t n) {   /* the tables reserve addresses; room() admits their touched pages */
#ifdef __CYGWIN__
  if (!name) {
    /* Publication can replace the tables while the walker stays on its stack. */
    sparse_base = (uintptr_t)VirtualAlloc((void *)0x200000000000ULL, table_span, MEM_RESERVE, PAGE_READWRITE);
    sparse_end = sparse_base + table_span;
    if (!sparse_base || !VirtualAlloc((void *)sparse_end, n - table_span, MEM_RESERVE, PAGE_READWRITE) || !VirtualAlloc((void *)(sparse_end + FB_PAGE), n - table_span - FB_PAGE, MEM_COMMIT, PAGE_READWRITE)) return NULL;
    return AddVectoredExceptionHandler(1, commit_page) ? (void *)sparse_base : NULL;
  }
#endif
  char own[32]; int fd = -1;
#if defined(__APPLE__) || defined(__linux__)   /* Darwin takes 6.6 M instructions for each TiB mapped of no object and none for an object's, so a region */
  if (!name) { snprintf(own, sizeof own, "/ck.own.%d", (int)getpid()); name = own; }   /* with no name is an object too, unlinked once mapped; Linux does the same so a nameless run and a named one touch the same pages */
#endif
  if (name) { shm_unlink(name); if ((fd = shm_open(name, O_CREAT | O_EXCL | O_RDWR, 0600)) < 0 && name != own) return NULL; }
#ifdef __CYGWIN__
  void *p = win_view(fd, n, 1, 1, NULL);
#else
#ifdef __linux__
  /* A 48-bit process cannot place the substrate at region+2^43 when the region sits near 0x7f……; 128 GiB leaves that place inside the lower half, and a phone's 39 bits have it too. */
  void *want = (void *)(uintptr_t)0x2000000000ULL;
  int flags = MAP_SHARED | MAP_FIXED_NOREPLACE | MAP_NORESERVE | (fd < 0 ? MAP_ANON : 0);
  void *p = fd >= 0 && ftruncate(fd, (off_t)n) ? MAP_FAILED
    : mmap(want, n, PROT_READ | PROT_WRITE, flags, fd, 0);
  if (p != MAP_FAILED && p != want) { munmap(p, (size_t)n); p = MAP_FAILED; errno = ENOMEM; }
#else
  void *p = fd < 0 ? mmap(NULL, n, PROT_READ | PROT_WRITE, MAP_SHARED | MAP_ANON | MAP_NORESERVE, -1, 0)
    : ftruncate(fd, (off_t)n) ? MAP_FAILED : mmap(NULL, n, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
#endif
#endif
  if (fd >= 0) { close(fd); if (p == MAP_FAILED || name == own) shm_unlink(name); }
  if (p == MAP_FAILED) { fprintf(stderr, "region %llu: %s\n", (unsigned long long)n, strerror(errno)); }
  return p == MAP_FAILED ? NULL : p;
}
static void *h_code_map(size_t n) {
#ifdef __CYGWIN__
  return VirtualAlloc((void *)0x100000000000ULL, n, MEM_RESERVE, PAGE_READWRITE);
#endif
#ifdef __APPLE__
  int flags = MAP_PRIVATE | MAP_ANON | MAP_JIT, protection = PROT_READ | PROT_WRITE | PROT_EXEC;
#else
  int flags = MAP_PRIVATE | MAP_ANON, protection = PROT_READ | PROT_EXEC;
#endif
  void *p = mmap(NULL, n, protection, flags, -1, 0); return p == MAP_FAILED ? NULL : p;
}
static int h_code_publish(void *p, const void *source, size_t n) {
#ifdef __CYGWIN__
  __declspec(dllimport) int VirtualProtect(void *, size_t, unsigned, unsigned *);
  unsigned old;
  if (!VirtualAlloc(p, n, MEM_COMMIT, PAGE_READWRITE) || !VirtualProtect(p, n, PAGE_READWRITE, &old)) return 0;
  memcpy(p, source, n);
  if (!VirtualProtect(p, n, 0x20, &old)) die("cannot seal executable pages");
  __builtin___clear_cache((char *)p, (char *)p + n);
#elif defined(__APPLE__)
  pthread_jit_write_protect_np(0);   /* on an Intel processor, which has no such protection, it does nothing */
  memcpy(p, source, n);
  pthread_jit_write_protect_np(1);
  sys_icache_invalidate(p, n);
#else
  long page = sysconf(_SC_PAGESIZE);
  if (page <= 0) return 0;
  uintptr_t start = (uintptr_t)p / page * page;
  size_t span = (uintptr_t)p - start + n;
  if (mprotect((void *)start, span, PROT_READ | PROT_WRITE)) return 0;
  memcpy(p, source, n);
  if (mprotect((void *)start, span, PROT_READ | PROT_EXEC)) die("cannot seal executable pages");
  __builtin___clear_cache((char *)p, (char *)p + n);
#endif
  return 1;
}
static Ret h_call(void *fn, const int64_t *a) {
  return ((Ret (CK_LEAF_ABI *)(int64_t, int64_t, int64_t, int64_t, int64_t, int64_t, int64_t, int64_t))fn)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7]);
}
static int64_t ck_freeze(int64_t value, int64_t status, uint8_t *out, int64_t cap);
#if defined(__CYGWIN__) && defined(__x86_64__)
/* Windows x64 uses one calling convention for DLL exports. */
static int *win_errno(void) { return &errno; }
/* A raw host call reads all 64 bits of RAX. An int failure needs its sign. */
static int64_t win_open(const char *path, int flags, mode_t mode) { return open(path, flags, mode); }
static int64_t win_shm_open(const char *name, int flags, mode_t mode) { return shm_open(name, flags, mode); }
static int64_t win_read(int fd, void *data, size_t n) {
  if (n && (uintptr_t)data >= sparse_base && (uintptr_t)data < sparse_end &&
      (n > sparse_end - (uintptr_t)data || !VirtualAlloc(data, n, MEM_COMMIT, PAGE_READWRITE))) return -1;
  return read(fd, data, n);
}
static Ret CK_LEAF_ABI win_dispatch(const int64_t *a, int64_t b, int64_t c, int64_t d, int64_t e, int64_t f, int64_t g, int64_t h) {
  (void)b; (void)c; (void)d; (void)e; (void)f; (void)g; (void)h;
  typedef int64_t (*Raw)(int64_t,int64_t,int64_t,int64_t,int64_t,int64_t,int64_t,int64_t);
  return (Ret){ ((Raw)(intptr_t)a[0])(a[1],a[2],a[3],a[4],a[5],a[6],a[7],a[8]), 0 };
}
#endif
static void *h_symbol(const char *name) {
#if defined(__CYGWIN__) && defined(__x86_64__)
  static const struct { const char *name; void *fn; } windows[] = {
    { "exit", exit }, { "_exit", _Exit }, { "__errno_location", win_errno }, { "read", win_read }, { "open", win_open },
    { "shm_open", win_shm_open }, { "ck_sparse_view", win_view }, { "mmap", win_mmap }, { "munmap", win_munmap } };
  for (size_t i = 0; i < sizeof windows / sizeof *windows; i++) if (!strcmp(name, windows[i].name)) return windows[i].fn;
#endif
  if (!strcmp(name, "ck_freeze")) return (void *)ck_freeze;
  if (!strcmp(name, "dlsym")) return (void *)h_dlsym;
#ifdef RTLD_NEXT
  void *found = dlsym(RTLD_NEXT, name);   /* the libraries after this program: 11,000 instructions a name where the default scope takes 26,000 */
  if (found) return found;
#endif
  return dlsym(RTLD_DEFAULT, name);
}
#ifdef __CYGWIN__
static void *win_symbol(void *handle, const char *name) {
  if (!handle && !strcmp(name, "ck_msys_stat")) return stat;
  return handle == (void *)(intptr_t)-2 || handle == RTLD_DEFAULT ? h_symbol(name) : h_dlsym(handle, name);
}
#endif
static void h_guard(void (*on)(int), void *stack, size_t n) {   /* the signal is not held off in its handler: what jumps out of it has no mask to put back */
  stack_t ss; struct sigaction sa; memset(&sa, 0, sizeof sa); memset(&ss, 0, sizeof ss);
  ss.ss_sp = stack; ss.ss_size = n; sa.sa_handler = on; sa.sa_flags = SA_ONSTACK | SA_NODEFER; sigemptyset(&sa.sa_mask);
  sigaltstack(&ss, NULL); sigaction(SIGSEGV, &sa, NULL); sigaction(SIGBUS, &sa, NULL); sigaction(SIGILL, &sa, NULL); sigaction(SIGFPE, &sa, NULL);
}
static uint64_t h_memory(void) {   /* the process's share of the machine's memory, not the free pages of one moment, which a neighbour's passing spike empties */
  long size = sysconf(_SC_PAGESIZE), pages = sysconf(_SC_PHYS_PAGES), cpus = sysconf(_SC_NPROCESSORS_ONLN);
  uint64_t available = size > 0 && pages > 0 ? (uint64_t)pages * (uint64_t)size / (1 + (uint64_t)(cpus > 0 ? cpus : 1)) : 0;
#ifdef __linux__
  struct statvfs fs;
  if (!statvfs("/dev/shm", &fs)) {
    uint64_t backing = (uint64_t)fs.f_blocks * fs.f_frsize / 2;
    if (backing < available) available = backing;
  }
#endif
  return available;
}
#define GROW_CHUNK (1u << 20)     /* resample host headroom as new memory is touched */
/* CK_READS names a file that takes a line for each file read: the path the host has for what was opened (a file given as the input is
 * named as itself), or the path asked for and a question mark. A verdict is keyed by them. They are written once, as the process ends. */
static char reads_buf[1 << 16]; static size_t reads_len; static int reads_enabled;
static void reads_flush(void) { int fd = reads_len ? open(getenv("CK_READS"), O_WRONLY | O_APPEND | O_CREAT, 0600) : -1; if (fd >= 0) { if (write(fd, reads_buf, reads_len) < 0) {} close(fd); } reads_len = 0; }
static void read_noted(int fd, const char *path) {
  char real[PATH_MAX + 8] = "", line[2 * PATH_MAX + 16]; if (!reads_enabled) return;
#ifdef __APPLE__
  if (fd >= 0 && fcntl(fd, F_GETPATH, real) < 0) real[0] = 0;
#else
  char link[64]; ssize_t k = -1; if (fd >= 0) { snprintf(link, sizeof link, "/proc/self/fd/%d", fd); k = readlink(link, real, PATH_MAX); } real[k > 0 ? k : 0] = 0;
#endif
  if (fd < 0 && path[0] != '/' && getcwd(real, PATH_MAX)) { size_t m = strlen(real); snprintf(real + m, sizeof real - m, "/"); } else if (fd < 0) real[0] = 0;
  int n = fd < 0 ? snprintf(line, sizeof line, "?%s%s\n", real, path) : snprintf(line, sizeof line, "%s\n", real);
  if (n > 1 && (fd < 0 || real[0] == '/')) { static int ends; if (!ends++) atexit(reads_flush); if (reads_len + (size_t)n > sizeof reads_buf) reads_flush(); memcpy(reads_buf + reads_len, line, (size_t)n); reads_len += (size_t)n; }
}
static int file_window(uint8_t *, uint64_t);
static int64_t read_to_end(int fd, uint8_t *to, uint64_t cap, uint64_t *written, int64_t until, uint64_t extent) {   /* until: a time of h_clock, or 0 */
  uint64_t n = 0, admitted = 0; uint8_t extra;
  int64_t result;
  for (;;) {
    if (n == admitted && n < cap) {
      uint64_t more = cap - n < GROW_CHUNK ? cap - n : GROW_CHUNK;
      if (n <= extent && more > extent - n) more = n == extent ? 1 : extent - n;
      if ((!n || more <= h_memory()) && file_window(to, n + more)) admitted += more;
    }
    uint64_t chunk = admitted - n;
    if (until) {                          /* wait for the peer only until then; past it the peer has not answered */
      int64_t left = until - h_clock(0); struct pollfd p = { fd, POLLIN, 0 };
      int ready = left > 0 ? poll(&p, 1, (int)((left + 999999) / 1000000)) : 0;
      if (ready < 0 && errno == EINTR) continue;
      if (ready <= 0) { result = -3; break; }
    }
#ifdef __CYGWIN__
    if (chunk > 65536) chunk = 65536;
    if (chunk && (uintptr_t)(to+n) >= sparse_base && (uintptr_t)(to+n) < sparse_end &&
        !VirtualAlloc(to+n, chunk, MEM_COMMIT, PAGE_READWRITE)) { result = -2; break; }
#endif
    ssize_t r = read(fd, chunk ? to + n : &extra, chunk ? (size_t)chunk : 1);
    if (r < 0 && errno == EINTR) continue;
    if (r <= 0 || !chunk) { result = r < 0 ? -1 : r == 0 ? (int64_t)n : -2; break; }
    n += (uint64_t)r;
  }
  *written = n; close(fd); return result;
}
static const char *running_file; static uint64_t running_stamp[5]; static char home[PATH_MAX];                             /* the executable's folder: a name that is not in the folder a run was started in is the tree's own, beside it */
static void beside(char *path, const char *file) { if (snprintf(path, PATH_MAX, "%s%s", home, file) >= PATH_MAX) die("path beside the executable is too long"); }
static int tree_fd(const char *path) {   /* a descriptor the run was given, by its name: asked of the descriptor, as Darwin's /dev/fd answers a stat of a pipe's name EBADF while other processes ask of theirs */
  if (!strcmp(path, "/dev/stdin")) return STDIN_FILENO;
  if (!strncmp(path, "/dev/fd/", 8) && path[8] >= '0' && path[8] <= '9' && !path[9]) return path[8] - '0';
  return -1;
}
static int tree_open(const char *path) {
#ifdef __CYGWIN__
  int inherited = tree_fd(path);
  if (inherited >= 0) return dup(inherited);
#endif
  int fd = open(path, O_RDONLY); char at[PATH_MAX]; if (fd < 0 && path[0] != '/' && *home && snprintf(at, sizeof at, "%s%s", home, path) < (int)sizeof at) { read_noted(-1, path); fd = open(at, O_RDONLY); } return fd; }
static int64_t h_file_read(const char *path, uint8_t *to, uint64_t cap, uint64_t *written) { int fd = tree_open(path); read_noted(fd, path);
  struct stat st = {0}; if (fd < 0) return -1;
  if (!fstat(fd, &st) && S_ISREG(st.st_mode) && st.st_size > 0 && (uint64_t)st.st_size > cap) {
    off_t offset = lseek(fd, 0, SEEK_CUR);
    if (offset >= 0 && offset < st.st_size && (uint64_t)(st.st_size - offset) > cap) { close(fd); return -2; }
  }
  return read_to_end(fd, to, cap, written, 0, S_ISREG(st.st_mode) && st.st_size >= 0 ? (uint64_t)st.st_size : UINT64_MAX);
}
/* The door to a local peer: a stream socket at a path, the request written whole and the peer's answer read to its end,
 * as a file's bytes are. Nothing else of the network: no address, no port, no name to look up. Given seconds, a peer that
 * has not taken the request and ended its answer by then has not answered: -3. */
static int64_t h_exchange(const char *path, const uint8_t *out, uint64_t n, uint8_t *to, uint64_t cap, uint64_t *written, int64_t seconds, int keep_write) {
  struct sockaddr_un at = { .sun_family = AF_UNIX }; *written = 0;
  int64_t until = seconds > 0 ? h_clock(0) + seconds * 1000000000LL : 0;
  if (strlen(path) >= sizeof at.sun_path) return -1;
  memcpy(at.sun_path, path, strlen(path) + 1);
  int fd = socket(AF_UNIX, SOCK_STREAM, 0); if (fd < 0) return -1;
#ifdef SO_NOSIGPIPE
  int one = 1; setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &one, sizeof one);
#endif
  if (seconds > 0) { struct timeval tv = { (time_t)seconds, 0 }; setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &tv, sizeof tv); }
  int r; while ((r = connect(fd, (struct sockaddr *)&at, sizeof at)) < 0 && errno == EINTR) {}
  if (r < 0) { close(fd); return -1; }
  for (uint64_t sent = 0; sent < n;) {
    ssize_t k = send(fd, out + sent, (size_t)(n - sent), MSG_NOSIGNAL);
    if (k < 0 && errno == EINTR) continue;
    if (k <= 0) { close(fd); return k < 0 && (errno == EAGAIN || errno == EWOULDBLOCK) ? -3 : -1; }
    sent += (uint64_t)k;
  }
  if (!keep_write) shutdown(fd, SHUT_WR);
  return read_to_end(fd, to, cap, written, until, UINT64_MAX);
}
/* A file written whole: the bytes go to a name of their own in the same folder, which is then renamed to the path, so a
 * reader sees the file before or after, never half of it. A named pipe or device takes the bytes directly. */
static int64_t h_file_write(const char *path, const uint8_t *b, uint64_t n) {
  struct stat st; int stream = !strncmp(path, "/dev/", 5) || (!lstat(path, &st) && (S_ISFIFO(st.st_mode) || S_ISCHR(st.st_mode)));
  char part[PATH_MAX]; if (snprintf(part, sizeof part, stream ? "%s" : "%s.%ld.part", path, (long)getpid()) >= (int)sizeof part) return -1;
  int fd = open(part, stream ? O_WRONLY | O_APPEND : O_WRONLY | O_CREAT | O_TRUNC, 0600); if (fd < 0) return -1;
  if (!send_fd(fd, b, n)) { close(fd); if (!stream) unlink(part); return -1; }
  if (close(fd) || (!stream && rename(part, path))) { if (!stream) unlink(part); return -1; }
  return (int64_t)n; }
static uint64_t pread_all(int fd, uint8_t *to, uint64_t n, int64_t at) {   /* up to n bytes from at, or the next n on a stream (-1) */
  uint64_t got = 0;
  while (got < n) { ssize_t k = at < 0 ? read(fd, to + got, n - got) : pread(fd, to + got, n - got, (off_t)(at + got)); if (k < 0 && errno == EINTR) continue; if (k <= 0) break; got += (uint64_t)k; }
  return got;
}
static void file_signature(struct stat st, uint64_t says[5]) {
  struct timespec m = STAMP(st, m), c = STAMP(st, c);
  says[0] = (uint64_t)st.st_dev; says[1] = (uint64_t)st.st_ino; says[2] = (uint64_t)st.st_size;
  says[3] = (uint64_t)m.tv_sec * 1000000000u + (uint64_t)m.tv_nsec; says[4] = (uint64_t)c.tv_sec * 1000000000u + (uint64_t)c.tv_nsec;
}
/* A file read in pieces stays open from its first piece to its last: one open for a file of any size. */
static int64_t h_file_piece(const char *path, uint64_t at, uint8_t *to, uint64_t n, uint64_t says[5]) {
  static int fd = -1; struct stat st; uint64_t got = 0;
  if (!at) { if (fd >= 0) close(fd); fd = tree_open(path); read_noted(fd, path); }
  if (fd < 0 || fstat(fd, &st) || S_ISDIR(st.st_mode)) return -1;
  file_signature(st, says);
#ifdef __CYGWIN__
  if (n && sparse_base && !VirtualAlloc(to, n, MEM_COMMIT, PAGE_READWRITE)) return -1;
#endif
  got = pread_all(fd, to, n, S_ISREG(st.st_mode) ? (int64_t)at : -1);
  if (!S_ISREG(st.st_mode)) says[2] = at + got + (got == n);
  if (at + got >= says[2]) { close(fd); fd = -1; }
  return (int64_t)got;
}
static int h_file_kept(const char *path, uint8_t *to, uint64_t n) {
  int fd = open(path, O_RDONLY); struct stat st; uint64_t got = 0;
  if (fd < 0) return 0;
  if (!fstat(fd, &st) && S_ISREG(st.st_mode) && (uint64_t)st.st_size == n) got = pread_all(fd, to, n, 0);
  int ok = got == n && !futimens(fd, NULL); close(fd); return ok;
}
static Host host = { h_region, h_code_map, h_code_publish, h_file_read, h_exchange, h_file_write, h_call, h_clock, h_symbol, h_guard, h_memory, h_file_piece, h_file_kept };
/* ---- the framebuffer: the one region, and where each table lies in it (fb.h) --------
 * These pointers are set once and never move. Every count is a field of the region. */
static Head *fb; static Substrate *sub; static Lane *ln, *lanes;   /* the substrate, this process's lane in it, and every lane */
static int shared; static uint32_t LS = 32; static H lb, *ftab, none, live_floor;   /* a member of a named substrate: lanes of 2^LS handles each, this one's from lb */
#define LD(x) __atomic_load_n(&(x), __ATOMIC_SEQ_CST)          /* what another member may write is read whole, */
#define ST(x, v) __atomic_store_n(&(x), v, __ATOMIC_RELEASE)   /* written after what it makes reachable, */
#define CAS(x, was, v) __atomic_compare_exchange_n(&(x), was, v, 0, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST)   /* and claimed by one */
#define TIDE __atomic_add_fetch(&sub->tide, 1, __ATOMIC_SEQ_CST)   /* the substrate's tide moves before any lane's settled mark rises, so a look at every lane that began */
static __attribute__((noinline)) uint32_t lsw(uint64_t j, uint64_t past) {   /* and ended at one tide saw one moment (opening). How far lane j is settled: what is in the index is */
  uint32_t s = LD(lanes[j].sw); if (s < past) TIDE; while (s < past && !CAS(lanes[j].sw, &s, (uint32_t)past)) {} return s; }   /* settled with all below it in its lane, so who takes it from there says so, past it */
static const uint8_t LANED[A_COUNT] = { [A_NODES] = S_NODES + 1, [A_LEAF_BYTES] = S_LEAF_BYTES + 1, [A_CHILDREN] = S_CHILDREN + 1, [A_IDS] = S_IDS + 1 };   /* in the lane: which area, plus one */
static Node *nd; static uint8_t *bytes, *tb, *text, *tbits;
static Binding nobody, *charged = &nobody;   /* the binding the step now running counts for: a recipe's steps and the nodes they make are its binding's cost */
static H *kids, *tab, *idtab, *stab, *sidt, *seen, *argp, *opened, *tk, *aft, *noted, *hand; static uint32_t *pnum, *fcell; static H *held;
static Frame *fr; static Link *lk; static Activation *act; static ChoicePoint *cp; static Gathered *coll; static Code *born; static Binding *bd, *out; static Trail *trail; static uint8_t *rooms, *susp; static uint32_t *pend; static RoomTrail *rtrail; static Give *gives; static uint8_t *ids;
static uint64_t *fx, *bykey, passing, passend; static int acted, unkept; static uint64_t peeked, nwere, mwere, clocked, still; static H still_at; static int within, redo; static uint64_t undo_lo, undo_hi, *room_at, room_n; static uint8_t *were; enum { FX = 11, WORK_MIN = 1024, READS = 1 << 24 };   /* the rows of effects; the walker passes over those from byte passing to passend (below) */
#define N(i) (fb->a[i].n)
#define SA(s) (A_COUNT + (s))                 /* a substrate area, numbered after the process's own */
#define AR(i) ((i) < A_COUNT ? &fb->a[i] : &sub->a[(i) - A_COUNT])
#define W (&fb->m)
#define coding (((volatile Member *)&fb->me)->depth)
#define sw (ln->sw)                           /* nodes below it are settled: no fail can reach them */
#define scap (sub->a[S_BY_CONTENT].n)
#define sicap (sub->a[S_BY_ID].n)
#define nn N(A_NODES)
#define nbytes N(A_LEAF_BYTES)
#define nkids N(A_CHILDREN)
#define tcap N(A_BY_CONTENT)
#define icap N(A_BY_ID)
#define nfr N(A_FRAMES)
#define nlink N(A_LINKS)
#define nact N(A_ACTIVATIONS)
#define nargp N(A_ARGUMENTS)                     /* in words: an argument is two (fb.h, Argument) */
#define ARGS(off) ((Argument *)(argp + (off)))      /* the arguments of an activation, from its first word */
#define ncp N(A_CHOICE_POINTS)
#define ncoll N(A_GATHERED)
#define nborn N(A_BORN_CODE)
#define nbind N(A_BINDINGS)
#define nout N(A_OUTSIDE)
#define nafter N(A_AFTER)
#define nnoted N(A_NOTED)
#define ntrail N(A_TRAIL)
#define nrtrail N(A_ROOM_TRAIL)
#define nopen N(A_READER_OPENED)
#define ntk N(A_GATHERING_CHILDREN)
#define ntb N(A_GATHERING_BYTES)
#define ntext N(A_TEXT)
#define nids N(A_IDS)
#define nhand N(A_VALUES)
#define IDREC 36                          /* a node's id: whose it is, and its 32 bytes */
#define NID(h) (ids + (uint64_t)nd[h].ida * IDREC + 4)
static const char *const AREA_NAME[A_COUNT + S_COUNT] = { FB_AREA_NAMES FB_SUBSTRATE_AREA_NAMES };
/* Peaks charge touched pages. Growth beyond the allowance faults in the walker or exits before it can handle faults. */
static sigjmp_buf in_code; static volatile sig_atomic_t walking, ended; static pid_t parent; static int full, parting, answering, finishing, stacked; static uint32_t hidden, act_floor = 1;   /* a fault once printed, what runs after it goes above the stacks it left (stacked), so the region still says where; answering and final accounting share the same bounded spare */ static H full_at[A_COUNT + S_COUNT], fault_at; static pthread_t walker;
#define SPARE ((uint64_t)16 << 20)   /* and while the answer line is printed, as much again: the printer's tables double with the program's */
static int reading;                       /* a start is running: what it takes from the host or the process is counted in member.taken */
static uint64_t choosing, choice_ns, native_since, code_turns, gap = 4096; static int code_written;                      /* a speculative compile has its own checkpoint, and cannot be saved after a refusal */
static sigjmp_buf *volatile back;                     /* while code with a recipe to fall back on runs: a fault, or an area full, declines it */
static void area_full(int a) {            /* how far memory goes follows the process, not the program: a start that met it is not saved */
  fb->me.taken += reading; if (ln) ln->refused++;   /* a growth refused, in a lane alone or shared */
  if (walking && (choosing || W->mode != M_FAULT)) { if (back && !choosing) siglongjmp(*back, 1); full = a; siglongjmp(in_code, 2); }
  put(2, "ck: the framebuffer has no room left for "); put(2, AREA_NAME[a]); put(2, "\n"); exit(2);
}
/* The machine's account (share/account.ck): past 64 MiB what a process touched is its claim of bytes, which a growth waits on. */
static uint64_t *account, *claim, mine, came;
#ifdef __linux__
static uint64_t linux_began(void) {   /* /proc/self/stat field 22, the same tick share.linux-started reads */
  char b[512]; int fd = open("/proc/self/stat", O_RDONLY); ssize_t n = fd < 0 ? -1 : read(fd, b, sizeof b - 1); if (fd >= 0) close(fd);
  if (n < 3) return 0; b[n] = 0; char *p = strchr(b, ')'); if (!p || p[1] != ' ' || p[2] == 'Z') return 0;
  for (int f = 0, i = 2; p[i];) {
    if (p[i] == ' ') { f++; i++; }
    else if (f == 19) { uint64_t v = 0; while (p[i] >= '0' && p[i] <= '9') v = v * 10 + (uint64_t)(p[i++] - '0'); return v & 0xffffffffff; }
    else i++;
  } return 0;
}
#endif
static int machine_gives(uint64_t growth) {
#ifdef __APPLE__
  struct kinfo_proc kp; size_t n = sizeof kp; int asked[4] = { CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid() }, level = 0;   /* a row the account's processes see living */
  if (!came && !sysctl(asked, 4, &kp, &n, NULL, 0)) came = ((uint64_t)kp.kp_proc.p_starttime.tv_sec * 1000000 + (uint64_t)kp.kp_proc.p_starttime.tv_usec) & 0xffffffffff;
  if (!sysctlbyname("kern.memorystatus_vm_pressure_level", &level, &(size_t){ sizeof level }, NULL, 0) && level & DISPATCH_MEMORYPRESSURE_CRITICAL) return 0;
#endif
#ifdef __linux__
  if (!came) came = linux_began();
  { struct statvfs shm; if (!statvfs("/dev/shm", &shm) && growth > (uint64_t)shm.f_bavail * (uint64_t)shm.f_frsize) return 0; }   /* remaining tmpfs, named or unnamed; the default allowance stays half of f_blocks */
#endif
  uint64_t held = mine + growth, none = 0, top, who, me = (uint64_t)getpid() << 42 | came << 2 | 2;
  if (held < (64u << 20) || (!account && !(account = everyone(getenv("CK_ACCOUNT") ? getenv("CK_ACCOUNT") : "/ck.account", 16384)))) { mine = held; return 1; }
  for (int i = 0; !claim && i < 128; i++, none = 0) if (CAS(account[8 + 4 * i], &none, me)) { claim = account + 8 + 4 * i; ST(claim[3], 0); ST(claim[2], mine); ST(claim[1], 2);
    for (top = LD(account[3]); top <= (uint64_t)i && !CAS(account[3], &top, (uint64_t)i + 1);) ; }   /* the account reads its rows up to the top */
  for (uint64_t *row = account + 8; row < account + 8 + 4 * 128; row += 4)
    if (kill((pid_t)((who = LD(row[0])) >> 42), 0) && errno == ESRCH) CAS(row[0], &who, 0);   /* a row of a process gone is given back */
    else if (row != claim && who % 4 == 2 && LD(row[1]) % 256 == 2 && !(LD(row[2]) >> 50 & 1)) held += LD(row[2]);   /* the standing claims, not those asking */
  if (held > (uint64_t)sysconf(_SC_PHYS_PAGES) * (uint64_t)sysconf(_SC_PAGESIZE)) return 0;
  mine += growth; if (claim) ST(claim[2], mine);
  return 1;
}
static void machine_takes(uint64_t old, uint64_t next) { uint64_t back = old / GROW_CHUNK == next / GROW_CHUNK ? 0 : old - next < GROW_CHUNK ? GROW_CHUNK : old - next; mine -= back < mine ? back : mine; if (claim) ST(claim[2], mine); }
static int host_has_growth(uint64_t old, uint64_t next) {   /* how long its growths waited on the account, and those it gave up on, are state of its lane */
  if (old / GROW_CHUNK == next / GROW_CHUNK) return 1;
  for (int64_t left = 10000000000LL; !machine_gives(next - old < GROW_CHUNK ? GROW_CHUNK : next - old);) {
    if (left <= 0) { ln->starved++; return 0; }
    int64_t slice = left < 10000000 ? left : 10000000, start = host.clock(0); usleep((unsigned)((slice + 999) / 1000));
    int64_t elapsed = host.clock(0) - start; ln->waited += elapsed; left -= elapsed < slice ? elapsed : slice;
  } return 1;
}
static uint64_t pages_for(uint64_t bytes_needed) { return (bytes_needed + FB_PAGE - 1) & ~(uint64_t)(FB_PAGE - 1); }
static uint64_t area_extent(const Area *a, uint64_t count) {
  return count ? a->off % FB_PAGE + count * a->size : 0;
}
/* Charge peaks after backtracking, both heads, the native stack and each keyed page. */
static uint32_t farthest;   /* where code born ever ended: its pages stay with the process, claimed once */ static uint64_t used_in(const Head *h, const Substrate *s) {   /* what a region with these heads charges: this process's stack */
  uint64_t used = 2 * FB_PAGE + fb->a[A_STACK].cap + pages_for(farthest > h->m.ncode ? farthest : h->m.ncode) + h->me.charged * FB_PAGE;
  for (int i = 0; i < A_COUNT + S_COUNT; i++) if (i != A_STACK && (!shared || (i < A_COUNT && !LANED[i]))) {
    const Area *a = i < A_COUNT ? &h->a[i] : &s->a[i - A_COUNT]; used += pages_for(area_extent(a, a->peak)); }
  return used;
}
static uint64_t remaining_memory(void) { uint64_t used = used_in(fb, sub), limit = fb->me.allowance + (answering == 1 ? fb->me.allowance + SPARE : answering || finishing ? SPARE : 0); return used < limit ? limit - used : 0; }
static int fits_growth(uint64_t old, uint64_t next) {
  uint64_t extra = pages_for(next) - pages_for(old);
  return !extra || (extra <= remaining_memory() && host_has_growth(old, next));
}
static int further(int a, uint64_t need) {
  Area *area = AR(a); uint64_t old = area_extent(area, area->peak), next = area_extent(area, need), extra = pages_for(next) - pages_for(old); int s = shared && a < A_COUNT && LANED[a];   /* a lane's growth is charged to the named substrate by whole pages: */
  if (s && extra && need <= area->cap) { uint64_t c = LD(sub->charged);    /* asked of what stands and taken by one swap, so a growth that has no room never counts against another's */
    do if ((c + extra > sub->allowance + (answering || finishing ? SPARE : 0) && !parting) || !host_has_growth(old, next)) { need = ~0ull; break; } while (!CAS(sub->charged, &c, c + extra)); }   /* but for a member that is leaving */
  if (need > area->cap || (!s && !fits_growth(old, next))) return 0;
  uint64_t whole = a < A_COUNT && (LANED[a] || a == A_ROOM_TRAIL) ? (pages_for(area_extent(area, need)) - area->off % FB_PAGE) / area->size : 0;   /* a lane's last page is charged */
  area->peak = whole > need && whole <= area->cap ? whole : need; if (s) ln->charged += extra; return 1;   /* whole: a node made in form, or a store of code, writes into the rest of it */
}
/* Keep uncommon growth out of the hot loop. */
#define HOT static inline __attribute__((always_inline))
#define COLD static __attribute__((noinline))
HOT void room(int a, uint64_t need) { if (need > AR(a)->peak && !further(a, need)) area_full(shared && a < A_COUNT && LANED[a] ? SA(LANED[a] - 1) : a); }   /* any area, the substrate's too */
static int file_window(uint8_t *to, uint64_t n) { return !shared || to != bytes + nbytes || nbytes + n <= fb->a[A_LEAF_BYTES].peak || further(A_LEAF_BYTES, nbytes + n); }

static const struct { uint32_t of, size; uint64_t reserve; } L[A_COUNT + S_COUNT] = { FB_AREA_ROWS };   /* region/layout.ck */
/* Four keyed tables. Their page bits and dense prefixes follow each region across a start. */
#define PAGE_KEY(a, field) (*((a)==A_CELLS ? &fb->me.cell##field : (a)==A_BOUND_BY_NODE ? &fb->me.bound##field : (a)==A_PRINT_NUMBERS ? &fb->me.print##field : &fb->me.foreign##field))
static uint64_t page_bit(int a, uint64_t k) { return PAGE_KEY(a,bit) + (fb->a[a].off % FB_PAGE + L[a].size * k) / FB_PAGE; }
static int on_page(int a, uint64_t k) { uint64_t b = page_bit(a, k); return tbits[b >> 3] >> (b & 7) & 1; }
static void charge(int a, uint64_t k) {
  uint64_t b = page_bit(a, k); if (N(a) <= k) N(a) = k + 1;
  if (!(tbits[b >> 3] >> (b & 7) & 1)) { tbits[b >> 3] |= (uint8_t)(1u << (b & 7)); fb->me.charged++; if (gives->returning) GIVE_PAGE((uint8_t *)fb + ((fb->a[a].off + L[a].size * k) & ~(uint64_t)(FB_PAGE - 1)), 1); }
  while (PAGE_KEY(a,dense) < N(a) && on_page(a, PAGE_KEY(a,dense))) PAGE_KEY(a,dense)++; }
HOT int later(int a, uint64_t k) { return k < N(a) && on_page(a, k); }
#define USED(a, k) ((k) < PAGE_KEY(a,dense) || later(a, k))   /* a key whose page holds what it was given */
static int moved(int a, uint64_t k) {      /* a key that must be taken, in the middle of what cannot stop: whether its page had no room */
  int over = !on_page(a, k) && !fits_growth(fb->me.charged * FB_PAGE, (fb->me.charged + 1) * FB_PAGE); charge(a, k); return over;
}
static int node_watch; static void touch(int a, uint64_t k) { node_watch |= a == A_CELLS && k == E(NODE); if (moved(a, k)) area_full(a); }   /* watch: a make asks the cell of node */
static void read_seen(const char *path, uint64_t at, uint64_t n, H name, H content); static int as_saved(uint64_t o, uint64_t n); static void published(void);
/* The files a start read: what no fail undoes, as a note, since what it kept was made of them. As many as it reads. */
typedef struct { const char *path; uint64_t at, n; H name, content; } Read;
static Read *reads; static uint32_t nreads, nreads_cap;
static void leaving(void); static void ending(int sig);
static const uint64_t SPAN = (uint64_t)1 << 32;   /* a named substrate: the handles its lanes share */
static Ret adopt(int64_t base, int64_t lane, int64_t name, int64_t leave);
#ifdef __CYGWIN__
static int64_t win_adopt(int64_t base, int64_t lane, int64_t name, int64_t leave) {
  return adopt(base, lane, name, leave).v;
}
#endif
/* Layout and charge are distinct. See spec/framebuffer.md for the reserved areas and lanes. */
static uint64_t cap[A_COUNT + S_COUNT], off[A_COUNT + S_COUNT], at, share;
static void fb_reset(void) {             /* the region's head as fb_open made it: the start of a cold run */
  for (int i = 0; i < A_COUNT + S_COUNT; i++) *AR(i) = (Area){ E(AREA), 0, E(L[i].of), L[i].size, 0, off[i] - (i < A_COUNT ? 0 : share), cap[i], 0 };
  fb->bp = E(FRAMEBUFFER); fb->version = FB_VERSION; fb->floor = (uint32_t)(off[A_STACK] / FB_PAGE) + 1; fb->areas = A_COUNT; fb->pid = (uint32_t)getpid(); fb->bytes = at; W->bp = E(MACHINE);
  fb->d.symbol = (uint64_t)(uintptr_t)h_dlsym; fb->d.adopt = (uint64_t)(uintptr_t)adopt; fb->d.region = (uint64_t)(uintptr_t)fb;
#ifdef __CYGWIN__
  fb->d.symbol = (uint64_t)(uintptr_t)win_symbol;
  fb->d.adopt = (uint64_t)(uintptr_t)win_adopt;
#endif
  sub->bp = E(SUBSTRATE); sub->version = FB_VERSION; sub->areas = S_COUNT; sub->lanes = 1; sub->pid = fb->pid; sub->share = fb->me.share = share; sub->bytes = at - share; sub->catalogue = FB_CATALOGUE;
  nn = 1; nids = IDREC;                   /* the first id lies after a record of none */
  *ln = (Lane){ .bp = E(LANE), .who = (uint64_t)fb->pid << 42 | 2, .n = 1 }; sw = 1; room(SA(S_LANES), 1); sub->a[S_LANES].n = 1;   /* lane 0 is this process's, nothing settled yet */
  room(A_SEEN, 1); N(A_SEEN) = 1; room(A_TOUCHED, cap[A_TOUCHED]); N(A_TOUCHED) = cap[A_TOUCHED];
}
static void fb_open(void) {
  seen_name = shown_as(getenv("CK_FB")); uint64_t budget = host.memory(), bits = 0; struct rlimit limit;   /* the host's share for each processor, or the allowance */
  const char *setting = getenv("CK_MEMORY_BYTES");                                                        /* a person named, above it too: the host is asked again */
  if (setting) {                                                                                         /* at each step of growth, and says full when it has no more */
    char *end; errno = 0; unsigned long long requested = strtoull(setting, &end, 10);
    if (*setting < '0' || *setting > '9' || *end || errno || !requested) die("CK_MEMORY_BYTES takes a positive byte count");
    budget = requested;
  }
  int limited = !getrlimit(RLIMIT_AS, &limit) && limit.rlim_cur != RLIM_INFINITY;
  if (limited && limit.rlim_cur < budget) budget = limit.rlim_cur;
  uint64_t mem = budget / FB_PAGE * FB_PAGE;
  if (mem < (1u << 17) + 4 * FB_PAGE) die("insufficient host memory for the framebuffer");
  uint64_t bound = mem <= (UINT64_MAX - SPARE) / 2 ? 2 * mem + SPARE : UINT64_MAX;   /* run, answer and finishing space */
  for (int i = 0; i < A_COUNT + S_COUNT; i++) {
    uint64_t bytes = L[i].reserve < bound ? L[i].reserve : bound;
    cap[i] = bytes > FB_BITS ? bytes / L[i].size : 0; }
  for (int i = 0; i < A_COUNT; i++) {
    if (LANED[i]) cap[i] = cap[SA(LANED[i] - 1)];
    if (L[i].reserve == FB_HANDLES) { cap[i] = getenv("CK_SHARE") ? SPAN : cap[SA(S_NODES)] + 8;   /* one for each handle: of the lane, or of any lane */
      bits += cap[i] * L[i].size / FB_PAGE + 2; } }                                           /* where the process may become a member */
  cap[A_TOUCHED] = (bits + 7) / 8;
  uint64_t deep = mem / FB_STACK_SHARE, least = mem / 2 < FB_STACK_LEAST ? mem / 2 : FB_STACK_LEAST; if (cap[A_STACK] > (deep > least ? deep : least)) cap[A_STACK] = (deep > least ? deep : least) / FB_PAGE * FB_PAGE;   /* the stack is charged whole: a part of the allowance, up to what the layout reserves; the walker's thread's own */
  if (cap[A_STACK] < (uint64_t)PTHREAD_STACK_MIN) die("insufficient host memory for the stack");
  at = FB_PAGE;
  for (int i = 0; i <= A_COUNT + S_COUNT; i++) {
    int a = i == A_COUNT + S_COUNT ? A_STACK : i;
    if (i == A_STACK || (a < A_COUNT && LANED[a])) continue;   /* the stack comes last; a laned table lies in the lane, below */
    if (a == A_STACK) {
#ifdef __CYGWIN__
      table_span = at = (at + 65535) & ~UINT64_C(65535);
#endif
      at += FB_PAGE; }                      /* a page nothing may touch, under the stack */
    if (a == SA(0)) { share = at; at += FB_PAGE; }        /* the substrate's head */
    uint64_t hue = a == A_STACK ? 0 : FB_HUE * (uint64_t)a;   /* each area's first records on a */
    off[a] = at + hue; at += (L[a].size * cap[a] + hue + FB_PAGE - 1) / FB_PAGE * FB_PAGE;     /* cache set no other's first use */
  }
  for (int i = 0; i < A_COUNT; i++) if (LANED[i]) off[i] = off[SA(LANED[i] - 1)];
  if (!(fb = host.region(seen_name, at))) die("cannot make the framebuffer");
  sub = (Substrate *)((uint8_t *)fb + share);
#define AT(i) ((void *)((uint8_t *)fb + off[i]))
  nd = AT(A_NODES); bytes = AT(A_LEAF_BYTES); kids = AT(A_CHILDREN); tab = AT(A_BY_CONTENT); idtab = AT(A_BY_ID); fr = AT(A_FRAMES);
  lk = AT(A_LINKS); act = AT(A_ACTIVATIONS); argp = AT(A_ARGUMENTS); cp = AT(A_CHOICE_POINTS); coll = AT(A_GATHERED); born = AT(A_BORN_CODE); bd = AT(A_BINDINGS); out = AT(A_OUTSIDE); aft = AT(A_AFTER); noted = AT(A_NOTED); bykey = AT(A_BOUND_BY_NODE); held = AT(A_CELLS); trail = AT(A_TRAIL); rooms = AT(A_ROOMS); rtrail = AT(A_ROOM_TRAIL); susp = AT(A_SUSPENDED); pend = AT(A_PENDING); fx = AT(A_EFFECTS);
  opened = AT(A_READER_OPENED); tk = AT(A_GATHERING_CHILDREN); tb = AT(A_GATHERING_BYTES); pnum = AT(A_PRINT_NUMBERS); text = AT(A_TEXT); gives = AT(A_GIVES); ids = AT(A_IDS); hand = AT(A_VALUES);
  seen = AT(A_SEEN); tbits = AT(A_TOUCHED); fcell = AT(A_FOREIGN_CELLS); stab = AT(SA(S_BY_CONTENT)); sidt = AT(SA(S_BY_ID)); ln = lanes = AT(SA(S_LANES));
#ifdef __CYGWIN__
  if (seen_name)
#endif
  mprotect((uint8_t *)fb + off[A_STACK] - FB_PAGE, FB_PAGE, PROT_NONE);
  for (int i = 0, b = 0; i < A_COUNT; i++) if (L[i].reserve == FB_HANDLES) { PAGE_KEY(i,bit) = b; b += cap[i] * L[i].size / FB_PAGE + 2; }
  fb->me.allowance = sub->allowance = mem; fb_reset();
}
#define PLACE(i) ((void *)((uint8_t *)fb + fb->a[i].off))
/* Working bytes, taken from the top of the text area and given back by resetting ntext. */
static void *talloc(size_t n) {
  room(A_TEXT, (uint64_t)ntext + n + 16); void *p = text + ntext;
  memset(p, 0, n); ntext += (n + 7) & ~(size_t)7; return p;
}
/* A note, which no fail undoes, goes on the trail while a choice is open: a fail back past it keeps its cell and what it holds (reclaim, below). */
static void kept(H kind, uint32_t key, H v) {
  if (!ncp) return;
  room(A_TRAIL, (uint64_t)ntrail + 1); trail[ntrail++] = (Trail){ kind, W->at, key, v };
}
static uint64_t byte_limit(int a) {          /* how far a table of bytes, the text or a process's own leaf bytes, may reach: its pages and what the allowance has left */
  const Area *t = &fb->a[a];
  uint64_t extent = pages_for(area_extent(t, t->peak)) + remaining_memory(), skip = t->off % FB_PAGE, limit = extent > skip ? extent - skip : 0;
  return limit < t->cap ? limit : t->cap;
}
static int64_t read_text(int a, const char *path, const uint8_t *send, uint64_t sendn, int64_t seconds, int keep_write) {   /* a file, or with send the answer of a local peer, */
  Area *t = &fb->a[a]; uint8_t *to = (a == A_TEXT ? text : bytes) + t->n; room(a, t->n + 16);   /* past what the area holds: the text, or the leaf bytes a node takes as they lie */
  uint64_t written = 0, free_bytes = shared && a == A_LEAF_BYTES ? t->cap - t->n : byte_limit(a) - t->n - 16;
  int64_t result = send ? host.exchange(path, send, sendn, to, free_bytes, &written, seconds, keep_write)
                        : host.file_read(path, to, free_bytes, &written);
  if (t->n + written > t->peak) t->peak = t->n + written;
  return result;
}
static char *cstr(void *to, H y) { memcpy(to, bytes + nd[y].off, nd[y].n); ((char *)to)[nd[y].n] = 0; return to; }   /* a leaf's bytes as a string, a zero after them */
static uint8_t *load(const char *path, size_t *len) {      /* a file read straight into the region, a zero after it */
  uint8_t *b = text + ntext;
  int64_t n = read_text(A_TEXT, path, 0, 0, 0, 0);
  if (n == -2) area_full(A_TEXT);
  if (n < 0) { put(2, "ck: "); put(2, path); put(2, ": cannot read\n"); exit(2); }
  b[n] = 0; room(A_TEXT, ntext + (uint64_t)n + 1); ntext += (uint64_t)(n + 8) & ~7ull; *len = (size_t)n; return b;
}

/* ---- SHA-256 (FIPS 180-4) ------------------------------------------------------- */
/* The leaf the seed holds in the cell of id (form/digest.ck) hashes in the text: it is given the message's place, its
 * length and a scratch of 480 bytes, and leaves the digest first in it. A message lying elsewhere is copied there a piece at a time. */
#define PIECE (1u << 20)
static int local_code(H leaf); static void *birth(H leaf); static Ret remade(void *leaf, int64_t *arg);
static H in_cell(H k) { return USED(A_CELLS, k) ? held[k] : 0; } static void *cell_leaf(H cell) { H door = in_cell(cell); return door && local_code(door) ? birth(door) : NULL; }   /* what the seed holds in a cell is a leaf the walker calls straight, host.call and no landing */
static int digest(const uint8_t *msg, size_t len, uint8_t out[32], int fd, uint64_t prefix) {
  void *fn = cell_leaf(E(ID)); if (!fn) die("the cell of id holds no digest for this processor");
  uintptr_t at = (uintptr_t)msg - (uintptr_t)text; int in = msg && at <= ntext && len <= ntext - at;
  if (msg && !in && at < fb->a[A_TEXT].cap) die("a message to hash lies in the text beyond what it uses");
  uint64_t mark = ntext, done = 0, k; uint8_t *w = talloc(480 + (in ? 0 : len < PIECE ? len : PIECE)), *m = w + 480;
  do {
    k = in || len - done < PIECE ? len - done : PIECE;
    if (!msg) { uint64_t got = pread_all(fd, m, k, len == SIZE_MAX ? -1 : (int64_t)done);
      if (got < k) { if (len != SIZE_MAX) { ntext = mark; return 0; } len = done + (k = got); }
      if (done < prefix) memset(m, 0, k < prefix - done ? k : prefix - done);
    } else if (!in) memcpy(m, msg + done, k);
    int64_t arg[8] = { (in ? msg : m) - text, (int64_t)k, w - text, (int64_t)done, done + k == len, 0, (int64_t)(intptr_t)fb, 5 };
    if (host.call(fn, arg).k) die("the leaf of id did not run");
  } while ((done += k) < len);
  memcpy(out, w, 32); ntext = mark; return 1; }
static char kept_at[PATH_MAX]; static int64_t kept_most[3];   /* the budgets region/rest.ck states: digests, code, shared code */
static int trim_path(char *path, const char *dir) {
  return *dir && snprintf(path, PATH_MAX, "%s/.ck-trim-due", dir) < PATH_MAX; }
static void written_cache(const char *dir) { char p[PATH_MAX]; if (trim_path(p, dir)) mkdir(p, 0700); }
static int tallied(int again) {   /* each kept digest adds an octet: the first, and one in 4096 after it, ask for a trim, so no other write pays for a look at the folder */
  char p[PATH_MAX]; int fd = *kept_at && snprintf(p, sizeof p, "%s/.ck-written", kept_at) < PATH_MAX ? open(p, O_WRONLY | O_APPEND | O_CREAT | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK | (again ? O_TRUNC : 0), 0600) : -1;
  int64_t at = fd >= 0 && write(fd, "", 1) == 1 ? (int64_t)lseek(fd, 0, SEEK_CUR) : 1; if (fd >= 0) close(fd); else remove(p); return at % 4096 == 1; }
static int kept_name(char *to, const uint64_t s[5]) {
  return *kept_at && snprintf(to, PATH_MAX, "%s/%016llx%016llx%016llx%016llx%016llx", kept_at,
    (unsigned long long)s[0], (unsigned long long)s[1], (unsigned long long)s[2], (unsigned long long)s[3], (unsigned long long)s[4]) < PATH_MAX; }
/* A hit reads no piece. Otherwise compare the open file again after the last piece. */
static int sha256_file(int fd, int cache, uint64_t prefix, uint8_t out[32], const uint64_t *expected) {
  uint64_t first[5], last[5]; struct stat st; char name[PATH_MAX];
  if (fd < 0 || fstat(fd, &st) || S_ISDIR(st.st_mode)) return 0;
  if (!S_ISREG(st.st_mode)) return cache && digest(NULL, SIZE_MAX, out, fd, 0);
  file_signature(st, first); if (expected && memcmp(expected, first, sizeof first)) return 0;
  int keep = cache && kept_name(name, first), hit = keep && host.file_kept(name, out, 32);
  if (!hit && (prefix > first[2] || !digest(NULL, first[2], out, fd, prefix))) return 0;
  if (fstat(fd, &st)) return 0;
  file_signature(st, last); if (memcmp(first, last, sizeof last)) return 0;
  if (keep && !hit && host.file_write(name, out, 32) == 32 && tallied(0)) written_cache(kept_at);
  return 1; }

/* The store compares content for equality and computes ids on demand. */
static uint64_t natural(H h) { uint64_t v = 0; for (uint64_t i = nd[h].n; i > 0; i--) v = v << 8 | bytes[nd[h].off + i - 1]; return v; }   /* a leaf's bytes as a number, the lowest first */
static long long catn(H h) {              /* catalogue number of h, or -1 */
  if (h >= 1 && h <= SEEDED) return h - 1;
  return !h || nd[h].comp || nd[h].bp != ROOT ? -1 : (long long)natural(h);
}
/* The statuses are rows of region/layout.ck (fb.statuses), made into fb.h: a number for each, S_OK the first, and its word. */
typedef int Status;
/* spec/node-encoding.md sections 4 and 5: the rule a node with this blueprint breaks, or S_OK. For a catalogue kind the leaf the seed
 * holds in the cell of leaf answers it (form/store.ck, store.rule); before the seed is sown there is none, and its own nodes are taken. */
static int numeric_io, ported;             /* ids in and out (ck execute IMAGE); ported: the numeric port, called with the image alone (seed-run IMAGE) */
static const char *const status_words[] = { FB_STATUS_NAMES };
static H notice(Status status); static H make_far(int comp, H bp, const void *payload, uint64_t n);
static Status rule(int comp, H bp, const void *payload, uint64_t n) {
  if (!bp) return S_NOTHING_BLUEPRINT;
  if (comp) for (uint64_t i = 0; i < n; i++) if (!((const H *)payload)[i]) return S_NOTHING_CHILD;
  long long c = catn(bp); if (c < 0 || c >= 32 || c == (comp ? 16 : 1)) return S_OK;   /* lists and bytes have no rule, whatever their size */
  void *fn = cell_leaf(E(LEAF)); if (!fn) { if (in_cell(E(LEAF))) die("the cell of leaf holds no rules for this processor"); return S_OK; }
  int64_t arg[8] = { comp, c, (int64_t)(intptr_t)payload, (int64_t)n, 0, 0, (int64_t)(intptr_t)fb, 6 }; Ret r = host.call(fn, arg);
  if (r.k) die("the leaf of the rules did not run"); return (Status)r.v;
}
static uint64_t hash(int comp, H bp, const void *payload, uint64_t n) {   /* FNV-1a over 64 bits */
  uint64_t h = 14695981039346656037ull ^ (uint64_t)comp; const uint8_t *p = payload;
  h = (h ^ bp) * 1099511628211ull;
  for (uint64_t i = 0, m = comp ? n * sizeof(H) : n; i < m; i++) h = (h ^ p[i]) * 1099511628211ull;
  return h;
}
static const void *payload_of(H h) { return nd[h].comp ? (const void *)(kids + nd[h].off) : (const void *)(bytes + nd[h].off); }
static void *table_leaf(void) { void *fn = cell_leaf(E(WORD_TABLE)); if (!fn) die("the cell of word-table holds no leaf for this processor that puts nodes in a table by content"); return fn; }
static void tables(void *fn, int op, int a, H from, H to) {   /* the seed's leaf (form/store.ck, store.table-op): 0, the nodes [from, to) enter the table by content of area a, each at the first */
  int64_t arg[8] = { op, a, (int64_t)AR(a)->n, from, to, 0, (int64_t)(intptr_t)fb, 5 }; Ret r = remade(fn, arg);   /* free place from its hash; 1, those from from up leave the settled one, which is filled in the order of node numbers */
  if (r.k || r.v != (int64_t)to) die("the leaf of word-table did not put the nodes in their table, or take them out"); }
static void regrow(int a, H *t, H from, H to, uint64_t want) {   /* a table by content made again for want, with [from, to); the first holds what a start makes before an image (catalogue, region/rest.ck) and the seed, whose leaf fills each later one */
  if (from > to) die("cannot rebuild the content table below the lane's settled prefix");
  uint64_t c = AR(a)->n ? AR(a)->n : a == A_BY_CONTENT ? WORK_MIN : 32768; while (want * 2 > c) c *= 2;
  room(a, c); memset(t, 0, (size_t)c * sizeof *t); AR(a)->n = c; if (to > from) tables(table_leaf(), 0, a, from, to);
}
static inline H found(const H *t, uint64_t c, uint64_t *i, int comp, H bp, const void *payload, uint64_t n, int far) {   /* or where it would go; */
  size_t sz = comp ? (size_t)n * sizeof(H) : n; H v;                                                  /* far: other members write this table */
  for (*i &= c - 1; (v = far ? LD(t[*i]) : t[*i]); *i = (*i + 1) & (c - 1)) { const Node *x = &nd[v];
    if (x->comp == comp && x->bp == bp && x->n == n && !memcmp(payload_of(v), payload, sz)) return v; }
  return 0;
}
/* A search sees of another lane what was settled when it began (opening, below), so going an option again meets the same nodes. now: none runs. */
COLD int seenp(H h, int now) { uint64_t j = (uint64_t)h >> LS; if (j == fb->me.lane) return 1; if (now) lsw(j, (uint64_t)h + 1); return now || h < seen[j]; }
static H known(int64_t v) { H h = (H)v; uint64_t j = (uint64_t)h >> LS;   /* the node a number names here: one of this lane's, or a settled one of another's this run may see */
  return v > 0 && v >> 32 == 0 && ((h >= lb && h < nn) || (shared && j != fb->me.lane && h < (ncp ? seen[j] : lsw(j, 0)))) ? h : 0;
}
COLD H met(uint64_t *s, int comp, H bp, const void *payload, uint64_t n) { return found(ftab, sub->a[S_BY_CONTENT].cap, s, comp, bp, payload, n, 1); }   /* in a named substrate's index */
COLD H publish(H h, uint64_t s) { Node *x = &nd[h]; H o, e = 0; x->settled = 1;   /* a settled record, whole, enters a named substrate's index by one swap; equal content met there answers */
  for (;; e = 0) { if ((o = met(&s, x->comp, x->bp, payload_of(h), x->n)) && o != h) { x->settled = 0; seenp(o, 1); return o; } if (o || CAS(ftab[s], &e, h)) return h; }
}
/* The cell of node makes a node under a choice in a process alone (form/store.ck, store.make): its leaf, given the content as the last of its area, answers the node it found;
 * or its place in the working index, one more, above the record it wrote, and the C makes it seen; or 0, a failure or a decline, and the C makes. A make inside its call is the C's. */
static H node_door, hand_e; static void *node_fn;
COLD H through_node(int comp, H bp, const void *payload, uint64_t n) { H door = in_cell(E(NODE)); uint64_t was = nn, top = comp ? nkids : nbytes;
  if (door != node_door) { node_fn = NULL; node_door = door; node_fn = door && local_code(door) ? birth(door) : NULL; } if (!node_fn) return 0;
  room(A_NODES, nn + 1); if (comp) { room(A_CHILDREN, top + n); memcpy(kids + top, payload, n * sizeof(H)); nkids = top + n; } else { room(A_LEAF_BYTES, top + ((n + 3) & ~3ull)); memcpy(bytes + top, payload, n); nbytes = top + ((n + 3) & ~3ull); }
  void *fn = node_fn; int64_t arg[8] = { comp, bp, (int64_t)(comp ? top * 4 : top), (int64_t)n, 0, 0, (int64_t)(intptr_t)fb, 4 }; node_fn = NULL; Ret r = host.call(fn, arg); node_fn = fn;
  int no = r.k == 3 || r.k == 7; uint64_t at = no ? 0 : (uint64_t)r.v >> 32; H h = no ? 0 : (H)r.v; if ((r.k && !no) || nn != was || (at ? h != was || at > tcap || tab[at - 1] : h >= was)) die("the cell of node holds no maker for this processor, or it answered no node of this content");
  if (at) { tab[at - 1] = h; nn++; charged->made++; } else *(comp ? &nkids : &nbytes) = top; return h; }
/* The one node with this content. Refused content sets *why and answers nothing. A node made while
 * no choice is open, and none made under one still stands, is settled at once: no fail can reach
 * it. Any other is working and found by the process's own index until a commit settles it (walk).
 * A settled node's parts are settled, so the settled index is asked only when this node's are.
 * A new record is whole before nn moves past it; its writer is the node now running. */
HOT H make(int comp, H bp, const void *payload, uint64_t n, Status *why, const int far) {     /* far: in a named substrate */
  if (why && (bp || nn > 1)) { if ((*why = rule(comp, bp, payload, n))) return 0; }     /* a member comes here from the other, past its rule */
  size_t sz = comp ? (size_t)n * sizeof(H) : n; int settle = !ncp && sw == nn && (shared ? coding || !live_floor : !coding), parts = bp < sw || (far && bp >= nn); H h;   /* code gives back what it makes alone */
  if (settle && !far && (!scap || nn * 2 > scap)) { if (shared) return make_far(comp, bp, payload, n); regrow(SA(S_BY_CONTENT), stab, 1, sw, nn); }
  if (!settle && (!tcap || (nn - sw + 1) * 2 > tcap)) regrow(A_BY_CONTENT, tab, sw, nn, nn - sw + 1);
  if (node_watch && !settle && !far && !shared && (h = through_node(comp, bp, payload, n))) return h;
  uint64_t i = hash(comp, bp, payload, n), s = i;
  if (!settle && (h = found(tab, tcap, &i, comp, bp, payload, n, 0))) return h;
  for (uint64_t j = 0; !settle && comp && parts && j < n; j++) parts = ((const H *)payload)[j] < sw || (far && ((const H *)payload)[j] >= nn);
  if (parts && (far ? (h = met(&s, comp, bp, payload, n)) && seenp(h, !ncp) : (h = found(stab, scap, &s, comp, bp, payload, n, 0)) != 0)) return h;
  if (!far && !settle && scap == 1) return make_far(comp, bp, payload, n);    /* a member: the settled index a process alone asks is one empty place for it */
  room(A_NODES, nn + 1); Node *x = &nd[nn]; memset(x, 0, sizeof *x);
  x->bp = bp; x->by = W->at; x->comp = (uint8_t)comp; x->n = n; x->settled = (uint8_t)settle;
  if (comp) { room(A_CHILDREN, nkids + n); x->off = nkids; memcpy(kids + nkids, payload, sz); nkids += n; }
  else { room(A_LEAF_BYTES, nbytes + ((n + 3) & ~3ull)); x->off = nbytes; if (payload != bytes + nbytes) memcpy(bytes + nbytes, payload, sz); nbytes += (n + 3) & ~3ull; }   /* a file read whole lies there */
  if (!settle) tab[i] = (H)nn; else if (!far) stab[s] = (H)nn; else if ((h = publish((H)nn, s)) != nn) { *(comp ? &nkids : &nbytes) = x->off; return h; }   /* its place is free again: none saw it */
  h = (H)nn++; charged->made++; if (settle && !far) sw = (uint32_t)nn; else if (far) { ST(ln->n, (uint32_t)nn); if (settle) { TIDE; ST(sw, (uint32_t)nn); } } return h;
}
COLD H make_far(int comp, H bp, const void *payload, uint64_t n) { return make(comp, bp, payload, n, NULL, 1); }   /* two makers, so that a process alone runs what */
static H mk(int comp, H bp, const void *payload, uint64_t n, Status *why) { return make(comp, bp, payload, n, why, 0); }   /* it ran; a member's leaves that one where it asks the settled index */
#define KID(x, i) (kids[nd[x].off + (i)])
#define TOMB 0xffffffffu                  /* a place in the table by id whose node was given back */
static uint64_t idstart(const uint8_t *id, uint64_t c) { uint64_t u; memcpy(&u, id, 8); return u & (c - 1); }
static uint64_t idslot(const H *t, uint64_t c, const uint8_t *id) {
  uint64_t i = idstart(id, c);
  while (t[i] && (t[i] == TOMB || memcmp(NID(t[i]), id, 32))) i = (i + 1) & (c - 1);
  return i;
}
/* Section 2: canonical bytes of h, in working bytes the caller gives back. */
static const uint8_t *idof(H h);
static uint8_t *cbytes(H h, size_t *len) {
  uint64_t n = nd[h].n; *len = 33 + (nd[h].comp ? (size_t)n * 32 : n);
  uint8_t *b = talloc(*len);
  b[0] = nd[h].comp;
  if (nd[h].bp) memcpy(b + 1, idof(nd[h].bp), 32);
  if (nd[h].comp) for (uint64_t i = 0; i < n; i++) memcpy(b + 33 + 32 * (size_t)i, idof(KID(h, i)), 32);
  else memcpy(b + 33, bytes + nd[h].off, n);
  return b;
}
/* A table by id made again with only live places, larger while half would be taken: the settled one
 * over the settled nodes, or the process's own over its working nodes. */
static void idmake(int a, H *t, H from, H to, H skip) {
  uint64_t live = 0, c = AR(a)->n ? AR(a)->n : 4096;
  for (H x = from; x < to; x++) live += nd[x].ida && x != skip;
  while ((live + 1) * 2 >= c) c *= 2;
  room(a, c); memset(t, 0, (size_t)c * sizeof *t); AR(a)->n = c;
  if (a == A_BY_ID) W->ids = (uint32_t)live; else sub->ids = live;
  for (H x = from; x < to; x++) if (nd[x].ida && x != skip) t[idslot(t, c, NID(x))] = x;
}
static uint64_t idgap, idstop;   /* cleared slots before a shared id that must stay in place */
static void index_id(H h) {
  int s = nd[h].settled; H *t = s ? sidt : idtab, e = 0;
  if (s && shared) { for (uint64_t j; !LD(sidt[j = idslot(sidt, sicap, NID(h))]) && !CAS(sidt[j], &e, h); e = 0) {} return; }   /* made once: a place is swapped in */
  if (s ? !sicap || sub->ids * 2 >= sicap : !icap || (uint64_t)W->ids * 2 >= icap) s ? idmake(SA(S_BY_ID), sidt, 1, sw, h) : idmake(A_BY_ID, idtab, sw, nn, h);
  uint64_t j = idslot(t, s ? sicap : icap, NID(h));
  if (!t[j]) { if (s) sub->ids++; else W->ids++; }      /* ids counts the places taken, given back ones too */
  t[j] = h;
}
static void setid(H h, const uint8_t *id) {
  if (nd[h].ida) { if (shared && nd[h].settled) index_id(h); return; }     /* whoever gave it its id may have gone before it was found by it */
  uint64_t *next = shared && nd[h].settled && idgap < idstop ? &idgap : &nids;   /* reuse the cleared gap for a fixed id */
  room(A_IDS, *next + IDREC); memcpy(ids + *next, &h, 4); memcpy(ids + *next + 4, id, 32); uint32_t z = 0, r = (uint32_t)(*next / IDREC);
  if (shared ? CAS(nd[h].ida, &z, r) : (nd[h].ida = r, 1)) *next += IDREC; else memset(ids + *next, 0, 4); index_id(h);
}
static const uint8_t *idof(H h) {         /* section 3 */
  if (!nd[h].ida) { uint64_t m = ntext; size_t len; uint8_t *b = cbytes(h, &len), id[32]; digest(b, len, id, -1, 0); ntext = m; setid(h, id); }
  return NID(h);
}
static int catalogued;
static void catalogue_ids(void) { if (!catalogued) { catalogued = 1; for (H h = 1; h <= SEEDED; h++) idof(h); } }   /* where a node is found by its id */
static H byid(const uint8_t *id) {        /* a working node first, then a settled one */
  H h = icap ? idtab[idslot(idtab, icap, id)] : 0; if (!h && sicap) h = sidt[idslot(sidt, sicap, id)];
  return h && shared && !seenp(h, !ncp) ? 0 : h;          /* one a search may not see is not there for it */
}
static const uint8_t ZERO[32];
/* Section 2 read backwards: the node these canonical bytes are, every part already known. */
static H from_bytes(const uint8_t *b, size_t len, Status *why) {
  *why = S_OK;
  if (len < 33) { *why = S_SHORT; return 0; }
  if (b[0] > 1) { *why = S_KIND; return 0; }
  size_t n = len - 33; int comp = b[0];
  if (!memcmp(b + 1, ZERO, 32)) { if (!comp && !n) return ROOT; *why = S_NOTHING_BLUEPRINT; return 0; }
  if (comp) {
    if (n % 32) { *why = S_CHILD_LENGTH; return 0; }
    for (size_t i = 0; i < n; i += 32) if (!memcmp(b + 33 + i, ZERO, 32)) { *why = S_NOTHING_CHILD; return 0; }
  }
  catalogue_ids(); H bp = byid(b + 1), h; if (!bp) { *why = S_UNKNOWN; return 0; }
  if (comp) {
    uint64_t m = n / 32, base = ntk; room(A_GATHERING_CHILDREN, ntk + m);
    for (uint64_t i = 0; i < m; i++) if (!(tk[base + i] = byid(b + 33 + 32 * (size_t)i))) { *why = S_UNKNOWN; return 0; }
    h = mk(1, bp, tk + base, m, why);
  } else h = mk(0, bp, b + 33, n, why);
  if (h) { uint8_t id[32]; digest(b, len, id, -1, 0); setid(h, id); }
  return h;
}
static H catalogue(uint64_t n) {
  Status why;
  if (n < SEEDED) return E(n);
  uint8_t b[8]; uint32_t len = 0;
  for (; n; n >>= 8) b[len++] = (uint8_t)n;
  return mk(0, ROOT, b, len, &why);
}
static void store_init(uint64_t records) {
  Status why; uint8_t b[4]; regrow(SA(S_BY_CONTENT), stab, 1, 1, SEEDED + records + 1);
  mk(0, 0, "", 0, &why);                                  /* the root: blueprint nothing, no bytes */
  for (uint32_t n = 1; n < SEEDED; n++) { b[0] = (uint8_t)n; mk(0, ROOT, b, 1, &why); }
  memcpy(sub->magic, FB_SUBSTRATE_MAGIC, 8); memcpy(fb->magic, FB_MAGIC, 8);   /* from here a reader can make sense of the region */
}
static H txt(const char *s) { Status why; return mk(0, E(TEXT), s, strlen(s), &why); }
static int geti(H h, int64_t *out) {
  if (!h || nd[h].comp || nd[h].bp != E(INT) || nd[h].n > 8) return 0;
  uint32_t n = (uint32_t)nd[h].n; const uint8_t *b = bytes + nd[h].off; uint64_t u = n ? (uint64_t)(int64_t)(int8_t)b[n-1] : 0;
  while (n > 1) u = u << 8 | b[--n - 1];
  *out = (int64_t)u; return 1;
}
static H CK_LEAF_ABI mki(int64_t v) {
  static H few[256]; H h; int64_t is;
  if ((uint64_t)v < 256 && (h = known(few[v])) && geti(h, &is) && is == v) return h;
  uint32_t n = v ? (72 - __builtin_clzll(((uint64_t)v ^ (uint64_t)(v >> 63)) | 1)) / 8 : 0;   /* minimal signed width, including the sign bit */
  h = mk(0, E(INT), &v, n, NULL); if ((uint64_t)v < 256) few[v] = h; return h;   /* The maker can itself box an argument before declining. */
}

/* ---- section 6: stored nodes, read --------------------------------------------------------
 * spec/node-encoding.md, section 8: CKNODES and a line end, the format word 1, how many records and how
 * many bytes they take, then each record: its kind, its blueprint, how many parts, then its bytes or its parts. A part is
 * an entry below 128, or 128 more than an earlier record. Each node is one record, written once; the last is the node,
 * and what follows the records lies beside it. The canonical print is read and written in form/read.ck and form/print.ck. */
static const uint8_t NODES_MAGIC[8] = { 'C', 'K', 'N', 'O', 'D', 'E', 'S', '\n' };
#define LE4(p) ((uint32_t)(p)[0] | (uint32_t)(p)[1] << 8 | (uint32_t)(p)[2] << 16 | (uint32_t)(p)[3] << 24)
static H read_nodes(const uint8_t *b, uint64_t len, Status *why, int vouching) {   /* vouching: the bytes are those of a file our writers' rows are read from */
  uint64_t count = len >= 20 ? LE4(b + 12) : 0, size = len >= 20 ? LE4(b + 16) : 0, at = 20; H x = 0; nopen = 0;
  if (len < 8 || memcmp(b, NODES_MAGIC, 8)) { *why = S_SYNTAX; return 0; }
  if (len < 20 || LE4(b + 8) != 1 || size > len - 20 || !count || count > size / 9) { *why = S_SHORT; return 0; }
  if (nn == 1) store_init(count);   /* The seed supplies the leaf for later table growth. */
  room(A_READER_OPENED, count); *why = S_OK;
  for (uint64_t i = 0; i < count && !*why; i++) {
    if (size + 20 - at < 9 || b[at] > 1) { *why = size + 20 - at < 9 ? S_SHORT : S_KIND; break; }
    uint32_t comp = b[at], r = LE4(b + at + 1), n = LE4(b + at + 5), base = ntk; at += 9;
    if (size + 20 - at < (uint64_t)n * (comp ? 4 : 1)) { *why = S_SHORT; break; }
    H refs[2] = { r, 0 }; const H *part = refs;
    if (comp) { room(A_GATHERING_CHILDREN, ntk + n); for (uint32_t j = 0; j < n; j++) tk[ntk + j] = LE4(b + at + 4 * j); part = tk + ntk; ntk += n; }
    for (uint32_t j = 0; j < (comp ? n : 0) + 1 && !*why; j++) {   /* the blueprint, then each part, from a number to a node */
      H *p = j ? &tk[base + j - 1] : &refs[0], v = *p;
      *p = v < SEEDED ? E(v) : v - SEEDED < nopen ? opened[v - SEEDED] : 0; if (!*p) *why = S_FORWARD; }
    if (!*why && (x = mk((int)comp, refs[0], comp ? (const void *)part : b + at, n, why))) {
      touch(A_PRINT_NUMBERS, x); if (x <= SEEDED || pnum[x]) { *why = S_NOT_CANONICAL; x = 0; } else { pnum[x] = 1; opened[nopen++] = x; } }
    ntk = base; at += (uint64_t)n * (comp ? 4 : 1);
  }
  for (uint32_t j = 0; j < nopen; j++) { pnum[opened[j]] = 0; nd[opened[j]].trusted |= vouching; }
  for (*why = !*why && at != size + 20 ? S_TRAILING : *why; !*why && at < len; at += 20 + LE4(b + at + 16)) if (len - at < 20 || memcmp(b + at, NODES_MAGIC, 8) || LE4(b + at + 16) > len - at - 20) *why = S_TRAILING;   /* beside the node: records or nothing */
  return *why ? 0 : x;
}
/* ---- code pages -----------------------------------------------------------------------
 * The host does not let executable pages be shared, so the runnable copy of a code leaf
 * lies outside the region. The leaf, where its copy starts and who asked for it are here. */
#define CODE_REGION 0xfffff000u          /* as far as a 32-bit offset into it reaches; pages are taken as written */
static uint64_t code_target(H leaf) {
  if (!leaf || nd[leaf].comp) return 0;
  H bp = nd[leaf].bp;
  if (bp == E(CODE)) return TARGET_AAPCS64;  /* the original AArch64 image format */
  long long abi = bp && nd[bp].comp && nd[bp].bp == E(CODE) && nd[bp].n == 1 ? catn(KID(bp, 0)) : -1;
  return abi > 0 ? (uint64_t)abi : 0;
}
static int local_code(H leaf) { return HOST_ABI && code_target(leaf) == HOST_ABI; }
/* The rows that name nodes from outside them: the program's bindings, those from outside, the rooms. For each, places before which no row names a node newer than below (outside, below); a row written cuts them back to itself. The last place of a kind is what the last look can say widest, that none names a node made since its mark. reaches: the newest any of them names. */ enum { OWNED, OUTER, STANDING, BORN }; static struct { uint64_t from; H below; } clear[4][9]; static H reaches[4] = { UINT32_MAX, UINT32_MAX, UINT32_MAX, UINT32_MAX };
static H ours(H h) { return shared && (uint64_t)(h ^ lb) >> LS ? 0 : h; }   /* a node of another lane: no fail here gives it back, so no row that names it names one made since */
static void outward(int k, uint64_t at, H h) { if (h != UINT32_MAX) h = ours(h); if (h > reaches[k]) reaches[k] = h; for (int i = 0; i < 9; i++) if (clear[k][i].from > at && h > clear[k][i].below) clear[k][i].from = at; }
static uint32_t tight;   /* the rows before it leave no gap */ static uint64_t code_end(uint32_t i) { return born[i].off + ((nd[born[i].leaf].n + 15) & ~15ull); } static void *birth(H leaf) {              /* the leaf's instructions, runnable; NULL if this host cannot */
  uint8_t *code = (uint8_t *)(uintptr_t)W->code; uint64_t n = nd[leaf].n; H h; uint32_t i; uint8_t *slot = fb->me.entries + sizeof i * (leaf % (sizeof fb->me.entries / sizeof i));
  fb->me.births++; memcpy(&i, slot, sizeof i); if (i < nborn && born[i].leaf == leaf) { fb->me.recent++; return code + born[i].off; }
  for (i = ours(leaf) > reaches[BORN] ? nborn : 0; i < nborn; i++) if (born[i].leaf == leaf) { memcpy(slot, &i, sizeof i); return code + born[i].off; }
  uint64_t cap = fb->a[A_TEXT].cap < CODE_REGION ? fb->a[A_TEXT].cap : CODE_REGION; if (!n) return NULL;
  if (tight > nborn) tight = nborn; for (; tight < nborn && born[tight].off == (tight ? code_end(tight - 1) : 0); tight++) {} uint64_t at = tight ? code_end(tight - 1) : 0, next = 0; for (i = tight; i < nborn && (next = at + ((n + 15) & ~15ull)) > born[i].off; i++) at = code_end(i);   /* the first gap code that ended left, or the end */
  if ((next = at + ((n + 15) & ~15ull)) > cap) area_full(A_BORN_CODE); room(A_BORN_CODE, (uint64_t)nborn + 1);
  if (next > farthest) { if (!fits_growth(farthest > W->ncode ? farthest : W->ncode, next)) area_full(A_BORN_CODE); farthest = (uint32_t)next; }
  if (!code) { if (!(code = host.code_map((size_t)cap))) return NULL; W->code = (uint64_t)(uintptr_t)code; } void *fn = code + at; if (!host.code_publish(fn, bytes + nd[leaf].off, n)) return NULL;
  memcpy(slot, &i, sizeof i); memmove(born + i + 1, born + i, (nborn++ - i) * sizeof *born); born[i] = (Code){ E(CODE), W->at, leaf, (uint32_t)at }; if (next > W->ncode) W->ncode = (uint32_t)next;
  h = ours(leaf) > ours(W->at) ? ours(leaf) : ours(W->at); if (reaches[BORN] > h) h = reaches[BORN]; outward(BORN, i, UINT32_MAX); reaches[BORN] = h; return fn;
}

static uint32_t foreign;                  /* how often a step of a clean activation ran what no writer vouches for: an activation
                                          * is clean while this is what it was when it began (since) */
/* ---- the walker ------------------------------------------------------------------------
 * A machine with no C recursion whose registers are the region's Machine record.
 * Continuation frames are never changed once made, so a choice point can keep one and
 * return to it; fail drops whatever was made after it. */
static uint32_t push(uint32_t t, H node, uint32_t i, uint32_t env, uint32_t cut, uint32_t vals, uint32_t k, uint64_t aux) {
  room(A_FRAMES, (uint64_t)nfr + 1); fr[nfr] = (Frame){ E(FRAME), W->at, aux, t, node, i, env, cut, vals, k, nact, nlink, {0} }; return nfr++;
}
/* A tail call or let reuses activations above its frame, open choices and user (up). */
static void last(uint32_t up) {
  uint32_t keep = W->k ? fr[W->k].mact : act_floor;
  if (ncp && cp[ncp-1].mact > keep) keep = cp[ncp-1].mact;
  if (up >= keep) keep = up + 1;
  if (keep < nact) { nargp = act[keep].off; nact = keep; }
}
static uint32_t again(uint32_t env, uint32_t n) {       /* a new activation like env, with room for n arguments */
  Activation o = act[env]; if (n < o.n) n = o.n;
  last(o.up); room(A_ACTIVATIONS, (uint64_t)nact + 1); room(A_ARGUMENTS, (uint64_t)nargp + 2 * (uint64_t)n);
  if (nargp != o.off && o.n) memmove(ARGS(nargp), ARGS(o.off), sizeof(Argument) * o.n);      /* its own arguments may be the ones just given back */
  for (uint32_t i = o.n; i < n; i++) ARGS(nargp)[i] = (Argument){ 0, 0 };
  o.by = W->at; o.off = nargp; o.n = n; act[nact] = o; nargp += 2 * n; return nact++;
}
static uint32_t enter(H recipe, const H *a, uint32_t n, uint64_t lim, uint32_t up, uint32_t cut, uint32_t charged) {   /* charged: the binding its steps count for */
  room(A_ACTIVATIONS, (uint64_t)nact + 1); room(A_ARGUMENTS, (uint64_t)nargp + 2 * (uint64_t)n);
  for (uint32_t i = 0; i < n; i++) ARGS(nargp)[i] = (Argument){ a[i], 0 };
  act[nact] = (Activation){ E(ACTIVATION), W->at, lim, recipe, nargp, n, up, cut, charged, foreign, {0} }; nargp += 2 * n;
  fb->me.interpreted += recipe != 0; return nact++;
}
/* Each implementation sees earlier bindings and outside ones above OUT. Limit 0 selects the bootstrap. OWN selects program
 * bindings. COOL avoids retrying a faster form that already declined higher in the call. An entry's word in bound-by-node
 * names its newest own binding in the bits of PM and its newest from outside above them; each prev, the one before it. */
#define B(b) ((b) > OUT ? &out[(b) - OUT - 1] : &bd[(b) - 1])
static uint32_t newest(H e, uint64_t lim) { uint32_t i = USED(A_BOUND_BY_NODE, e) ? bykey[e] & PM : 0; while (i > lim) i = bd[i-1].prev; return i > hidden ? i : 0; }
static uint32_t outer(H e, uint32_t j) { uint32_t i = USED(A_BOUND_BY_NODE, e) ? bykey[e] / (PM + 1) : 0; while (i > j) i = out[i-1].prev; return i; }   /* e's newest from outside at or below j */
static uint32_t resolve_binding(H e, H any, uint64_t lim) {       /* any: a second entry that also counts, or nothing */
  uint32_t j = (uint32_t)(lim >> FB_OUTSIDE_SHIFT & OMOST), i, k;
  if (j && nout) { i = outer(e, j); k = any ? outer(any, j) : 0; if (i || k) return OUT + (i > k ? i : k); }
  i = newest(e, lim & PM); k = any ? newest(any, lim & PM) : 0; return i > k ? i : k;
}
HOT uint32_t bound(H e, H any, uint64_t lim) {
  if (e < fb->me.bounddense && any < fb->me.bounddense && !(bykey[e] | bykey[any])) return 0;
  return resolve_binding(e, any, lim); }
static uint64_t under(uint32_t b, uint64_t lim) {       /* the limit that leaves out b and all above it */
  return b > OUT ? (lim & ~(OMOST << FB_OUTSIDE_SHIFT)) | (b - OUT - 1) << FB_OUTSIDE_SHIFT : (lim & ~PM) | (b - 1);
}
/* The c links ending at vals hold values already copied out. When they are the newest
 * links and no open choice could return to them, their room is given back. */
static void unlink_vals(uint32_t vals, uint32_t c) {
  if (vals != nlink - 1 || nlink < c + 1 || (ncp && nlink - c < cp[ncp-1].mlink)) return;
  for (uint32_t j = 0, q = vals; j < c; j++, q = lk[q].next) if (q != vals - j) return;
  nlink -= c;
}
static long long argn(H x) {              /* which argument a node (arg k) names; -1 when it is not one */
  H i = x && nd[x].comp && nd[x].bp == E(ARG) && nd[x].n == 1 ? KID(x, 0) : 0;
  return !i || nd[i].comp || nd[i].bp != E(NAT) ? -1 : nd[i].n == 1 ? bytes[nd[i].off] : nd[i].n > 3 ? -1 : (long long)natural(i);
}
/* Values in hand: the values of a node's children while its operation runs, and what a call is
 * given. They lie in the area values, taken from its top and all given back at the walker's next
 * step, so a call passes as many values as memory holds. */
static H *in_hand(uint64_t n) { room(A_VALUES, nhand + n); H *p = hand + nhand; nhand += n; return p; }
/* The calls held back by after, oldest first, as one node to run now that no choice is open. */
static H due(void) {
  uint32_t n = 0, at = 0; Status why;
  for (uint64_t j = 0; j < nafter; j += (uint64_t)aft[j] + 1, n++)      /* each: how many words follow, the recipe, its values */
    if ((uint64_t)aft[j] + 1 > nafter - j) die("a call held back runs past the calls held back");
  for (uint32_t k = W->k; k; k = fr[k].t == F_ALL ? fr[k].vals : fr[k].k)       /* a recover around this place marked */
    if (fr[k].t == F_RECOVER) fr[k].i = 0;                                       /* records this settling uses up */
  H *s = in_hand(n); n = 0;
  while (at < nafter) {
    uint32_t c = aft[at++]; H *p = in_hand(c); p[0] = aft[at];
    for (uint32_t j = 1; j < c; j++) p[j] = mk(1, E(QUOTE), &aft[at + j], 1, &why);
    s[n++] = mk(1, E(CALL), p, c, &why); at += c;
  }
  nafter = 0;
  return mk(1, E(SEQ), s, n, &why);
}
static int is_recipe(H f) { return f && nd[f].comp && nd[f].bp == E(RECIPE) && nd[f].n == 1; }
static int is_lazy(H f) { return f && nd[f].comp && nd[f].bp == E(LAZY) && nd[f].n == 1; }
/* Entry e names data: a node under it answers itself and e cannot be bound. A leaf, e below 0, is data too. */
enum { BLUEPRINTS = 1 };              /* the package of the kinds */
/* What each operation is: data answers itself, basic acts on values in hand, quick makes a value, standing takes no step. */
enum { K_DATA = 1, K_BASIC = 2, K_QUICK = 4, K_STANDS = 8, DATUM = K_DATA | K_STANDS, VALUED = K_BASIC | K_QUICK };
static const uint8_t kind_of[LAST + 1] = { [0 ... QUOTE - 1] = DATUM, [QUOTE] = K_STANDS, [ARG] = K_STANDS, [RECIPE] = DATUM, [SELF] = K_STANDS,
  [ADD ... LT] = VALUED, [NATIVE_OP + 1 ... BLUEPRINT - 1] = DATUM, [BLUEPRINT ... JOIN] = VALUED, [BIND] = K_BASIC, [BINDING] = DATUM, [LAZY] = DATUM,
  [READ ... CLOCK] = K_BASIC, [DIV] = VALUED, [MOD] = VALUED, [FAULT] = K_BASIC, [ENCODE ... HOLD] = K_BASIC, [HELD] = VALUED, [TRAIL] = DATUM,
  [NOTE ... HOST] = K_BASIC, [BOUND] = K_BASIC, [NOTHING ... CLOSE] = K_BASIC, [CLOSED] = DATUM, [BAND ... SHR] = VALUED, [FAST] = K_BASIC,
  [ROOM ... ROOM_TRAIL] = DATUM, [TAKE ... STORE] = K_BASIC, [WADD ... UMOD] = VALUED, [HOST_TARGET ... HAS_TARGET] = K_BASIC, [SUBSTRATE ... LANE] = DATUM };
static int is(long long op, int k) { return (uint64_t)op <= LAST && kind_of[op] & k; }
static int is_data(long long e) { return e < 0 || is(e, K_DATA); }
/* What is called is a recipe, or a recipe closed over values: those come first among its arguments.
 * Answers the recipe or nothing, and in full the n values of a made ready for it, in hand. */
static int closed(H v) { return v && nd[v].comp && nd[v].bp == E(CLOSED) && nd[v].n; }
static H recipe_of(H v) { while (closed(v)) v = KID(v, 0); return is_recipe(v) ? v : 0; }
static H callee(H v, const H *a, uint32_t n, const H **full, uint32_t *nfull) {
  if (!closed(v)) { *full = a; *nfull = n; return is_recipe(v) ? v : 0; }     /* a plain call: its values where they lie */
  uint64_t m = 0, at;
  for (H u = v; closed(u); u = KID(u, 0)) m += nd[u].n - 1;
  H *p = in_hand(m + n); if (n) memcpy(p + m, a, sizeof(H) * n);      /* a, when in hand, lies below p */
  for (at = m; closed(v); v = KID(v, 0)) { uint32_t k = nd[v].n - 1; at -= k; memcpy(p + at, kids + nd[v].off + 1, sizeof(H) * k); }
  *full = p; *nfull = (uint32_t)(m + n);
  return is_recipe(v) ? v : 0;
}
static void fault(Status w) { W->reason = notice(w); W->mode = M_FAULT; }
static void answer(H v) { W->v = v; W->mode = M_RET; }
static void nothing_as(Status s) { W->v = 0; W->reason = notice(s); }   /* an answer of nothing, and its reason */
/* What an outcome answers: a word and a node, as 'ck run' prints them. */
static H seen_as(Status tag, H v) { Status why; H p[2] = { notice(tag), v }; return mk(1, E(LIST), p, 2, &why); }
/* ---- what a fail gives back ---------------------------------------------------------------------
 * A choice point marks where the nodes, their parts, what was gathered and the rooms stood when it
 * was made. A fail back to it gives back every node made since, as a backtracking machine gives
 * back its heap, except what no fail undoes and what that holds: what was gathered, the answer and
 * the reason in hand, an outcome's answer, a range's numbers, what the kept trail holds (notes and
 * their cells, faster forms, born code), bindings made from outside, and the rooms a kept node
 * names. Those move down in the order they were made. A node is always newer than its parts, so one
 * pass from the newest finds what is kept and one from the oldest moves it; a kept node whose
 * writer is given back is written by the choice that kept it. */
static uint32_t *fw; static H fnode, ret_door, seed_frame_door; static uint64_t live_next; static uint32_t live_every = 1; static void forwarded(void); enum { LIVE_AT_EXIT = 256, PINNED_AT = 4096 };   /* fb->me.forwarding: 1 marks what the run holds, 2 forwards it */
static void root(H h) { if (h >= fb->me.low && h < fb->me.top) fw[h - fb->me.low] = 1; }
#define FW(x) do { H f_ = (x); if (fb->me.forwarding == 1) root(f_); else if (f_ >= fb->me.low && f_ < fb->me.top && fw[f_ - fb->me.low]) (x) = fw[f_ - fb->me.low]; } while (0)   /* a commit's forwarding: only what met equal content moves */
static H fwd(H h) { return h >= fb->me.low && h < fb->me.top ? fw[h - fb->me.low] : h; }
static H byfwd(H h) { return h >= fb->me.low && h < fb->me.top ? (fw[h - fb->me.low] ? fw[h - fb->me.low] : fnode) : h; }
static uint64_t roomlen(uint64_t at) { return sizeof(Room) + ((((Room *)(rooms + at))->size + 7) & ~7ull); }
/* Replay keeps the leaf, each argument tagged as a handle, and any node result. The first rows, up to still, hold no node made since still_at: a reclaim from there on leaves them alone, so a loop that adds rows does not go over all of them each time. */
static void effect_handles(int mark) { if (still_at > fb->me.low) still = 0; still_at = fb->me.low; int moves = 0; for (uint64_t *e = fx + still, *end = fx + N(A_EFFECTS) / 8; e < end; e += FX) { unsigned handles = 1 | ((e[8] >> 7) & 126) | ((e[10] == 4) << 9); for (unsigned i = 0; handles; ++i, handles >>= 1) if (handles & 1) { moves |= e[i] >= still_at; if (mark) root((H)e[i]); else FW(e[i]); } if (!moves) still += FX; } }
static void rows_back(uint64_t rows, uint64_t raw) { N(A_EFFECTS) = rows; nwere = raw; if (still > rows / 8) still = rows / 8; }
/* Compiled loops link pending calls from fb->me.active. Each stamp excludes earlier nodes from reclamation.
 * Slots 1 through PEND_MOST+1 head free lists by length. Suspension owns its chain until resumed or dropped. */
enum { PC_NEXT, PC_NEWER, PC_OLDER, PC_STAMP, PC_N, PC_NOTED, PC_BOUND, PC_OUT, PC_VALUES, PEND_MOST = 127, PEND_FIRST = PEND_MOST + 2 };
enum { J_NOTE, J_HOLD, J_MARK, J_WORDS = 6 };          /* the journal of a call of code (below) */
enum { PEND_PUSH, PEND_POP, PEND_MOVE, PEND_DROP };
static void pend_free(uint32_t c) { uint32_t *f = &pend[1 + pend[c + PC_N]]; pend[c + PC_NEXT] = *f; *f = c; }
static void pend_list_dropped(uint32_t c) { while (c) { uint32_t older = pend[c + PC_OLDER]; pend_free(c); c = older; } }
static void pend_taken(uint32_t c) {                  /* out of this call's list and given back */
  uint32_t newer = pend[c + PC_NEWER], older = pend[c + PC_OLDER]; *(newer ? &pend[newer + PC_OLDER] : &fb->me.active) = older;
  if (older) pend[older + PC_NEWER] = newer;
  pend_free(c); }
static uint32_t pend_new(uint32_t n) {
  if (!N(A_PENDING)) { room(A_PENDING, PEND_FIRST); memset(pend, 0, PEND_FIRST * 4); N(A_PENDING) = PEND_FIRST; }
  uint32_t c = pend[1 + n];
  if (c) pend[1 + n] = pend[c + PC_NEXT];
  else { c = (uint32_t)N(A_PENDING); room(A_PENDING, (uint64_t)c + PC_VALUES + n); N(A_PENDING) = c + PC_VALUES + n; }
  pend[c + PC_NEWER] = 0; pend[c + PC_OLDER] = fb->me.active; if (fb->me.active) pend[fb->me.active + PC_NEWER] = c; fb->me.active = c;
  pend[c + PC_STAMP] = (uint32_t)nn; pend[c + PC_N] = n; pend[c + PC_NOTED] = nnoted; pend[c + PC_BOUND] = nbind; pend[c + PC_OUT] = nout; return c;
}
/* Push n handles at b onto a (zero is nothing), pop a call into b, move b onto a in reverse order, or drop both. */
static uint64_t pend_asked(uint64_t *a, uint64_t *b, uint64_t n, uint64_t what) {
  if (what == PEND_PUSH) {
    if (n > PEND_MOST) return 1;
    for (uint64_t j = 0; j < n; j++) if (b[j] >> 32) return 1;
    uint32_t c = pend_new((uint32_t)n); for (uint64_t j = 0; j < n; j++) pend[c + PC_VALUES + j] = (uint32_t)b[j];
    pend[c + PC_NEXT] = (uint32_t)*a; *a = c;
  } else if (what == PEND_POP) {
    uint32_t c = (uint32_t)*a; for (uint32_t j = 0; j < pend[c + PC_N]; j++) b[j] = pend[c + PC_VALUES + j];
    *a = pend[c + PC_NEXT]; pend_taken(c);
  } else if (what == PEND_MOVE) {
    for (uint32_t c = (uint32_t)*b, next; c; c = next) { next = pend[c + PC_NEXT]; pend[c + PC_NEXT] = (uint32_t)*a; *a = c; }
    *b = 0;
  } else for (int k = 0; k < 2; k++) { uint64_t *s = k ? b : a;
    for (uint32_t c = (uint32_t)*s, next; c; c = next) { next = pend[c + PC_NEXT]; pend_taken(c); } *s = 0; }
  return 0;
}
/* What code holds that a path left inside it keeps, as roots when marking, else moved down with what it names: what it gathered from code_gathered in the gathering area on, the calls it has not made yet, what its journal names,
 * and the slots the self tail calls of its loops write. A loop links those in its frame while it runs, the newest at the machine's roots: the link before, then the slots' address with their number in its top sixteen bits. */
static uint32_t code_gathered = UINT32_MAX; static uint64_t walked_too;   /* what the last look walked beside nodes */
static void path_left(uint32_t, int, int); static void journal_holds(int);
static void journal_scan(uint32_t *b, uint32_t n, int marking) {
  for (uint32_t *e = b; e + J_WORDS <= b + n; e += J_WORDS) if (e[0] != J_MARK) {
    if (marking & 1) { root(e[1]); root(e[2]); root(e[3]); }
    else { if (!marking) held[fwd(e[1])] = fwd(e[3]); e[1] = fwd(e[1]); e[2] = fwd(e[2]); e[3] = fwd(e[3]); if (e[4] > nn) e[4] = (uint32_t)nn; } }
}
static void code_holds(int marking) {
  if (marking) walked_too = ntk - code_gathered; for (uint32_t i = code_gathered; i < ntk; i++) if (marking) root(tk[i]); else tk[i] = fwd(tk[i]);
  uint32_t s = nnoted; while (s && (noted[s - J_WORDS] == J_MARK || noted[s - J_WORDS + 4] > fb->me.low)) s -= J_WORDS;   /* an entry written with fb->me.low nodes or fewer names none that moves */
  uint32_t from = nnoted, aside = fb->me.active ? pend[fb->me.active + PC_NOTED] : 0;   /* what this path wrote again since its last mark, or since a call was put aside, names nothing any more */
  while (from > s && from > aside && noted[from - J_WORDS] != J_MARK) from -= J_WORDS;
  if (marking && from + J_WORDS < nnoted) path_left(from, 0, 1);
  journal_scan(noted + s, nnoted - s, marking); journal_holds(marking);
  for (uint32_t c = fb->me.active; c && pend[c + PC_STAMP] > fb->me.low; c = pend[c + PC_OLDER]) { walked_too += pend[c + PC_N];
    for (uint32_t j = 0; j < pend[c + PC_N]; j++) { uint32_t *v = &pend[c + PC_VALUES + j]; if (marking) root(*v); else *v = fwd(*v); }
    if (!marking && pend[c + PC_STAMP] > nn) pend[c + PC_STAMP] = (uint32_t)nn;
  }
  for (const uint64_t *l = (const uint64_t *)(uintptr_t)fb->me.roots; l; l = (const uint64_t *)(uintptr_t)l[0]) { walked_too++;
    uint64_t *slot = (uint64_t *)(uintptr_t)(l[1] & 0xffffffffffffull);
    for (uint64_t j = 0; j < l[1] >> 48; j++) if (!(slot[j] >> 32)) { if (marking) root((H)slot[j]); else slot[j] = fwd((H)slot[j]); }
  }
}
/* A room is given back with the choice that made it, as a binding is: an answer that names one names a place a later answer takes again.
 * Only what stands through a fail, a note's cell and what it holds, keeps the rooms it names, and those under them. */
static void kept_room(H h, ChoicePoint *q, uint64_t *rtop, int rooting) {
  if (!h || nd[h].comp || nd[h].bp != E(ROOM) || nd[h].n != 8) return;
  uint64_t at; memcpy(&at, bytes + nd[h].off, 8);
  if (at >= q->mtake && at < N(A_ROOMS)) { if (rooting) root(((Room *)(rooms + at))->bp); if (at + roomlen(at) > *rtop) *rtop = at + roomlen(at); } }
static void forgot(H h, H from, H top) { uint64_t i;   /* A whole dense discard needs no second pass over the payloads. */
  if (from == sw && top - from >= 16) { if (h == from) { while (tcap > WORK_MIN && top - from < tcap / 8) tcap /= 2; memset(tab, 0, tcap * sizeof *tab); } }
  else { uint64_t s = hash(nd[h].comp, nd[h].bp, payload_of(h), nd[h].n); i = s & (tcap - 1); while (tab[i] && tab[i] != h) i = (i + 1) & (tcap - 1); if (tab[i] == h) tab[i] = 0; }   /* the working indexes forget h, newest first */
  if (nd[h].ida && icap) { for (i = idstart(NID(h), icap); idtab[i] && idtab[i] != h; i = (i + 1) & (icap - 1)) {} if (idtab[i] == h) idtab[i] = TOMB; } }
static void rekey(int a, void *t, H h, H n, int values) {   /* what a table keyed by handle holds for h goes with it to n; values: it holds a node, forwarded here */
  uint64_t v = 0, s = L[a].size; if (later(a, h)) memcpy(&v, (uint8_t *)t + s * h, s); if (v) { memset((uint8_t *)t + s * h, 0, s); charge(a, n); v = values ? fwd((H)v) : v; memcpy((uint8_t *)t + s * n, &v, s); } }
static uint32_t freed; /* changes of a word that a writer had asked for: a call that began before one is made by the walker */ static uint32_t crossed[2]; /* the newest binding inside, and from outside, that code written for the other side took where an older one of its word stands: a caller that does not see it is answered by the walker */ static int64_t look; static int unit_watch = -1;   /* 0 clear, 1 intercepted, -1 reconstruct at the next unit entry after removal, rollback or relocation */
static void ended_keys(H to) { int a[] = { A_CELLS, A_BOUND_BY_NODE, A_PRINT_NUMBERS, A_FOREIGN_CELLS }; uint64_t was = fb->me.charged; if (N(A_CELLS) > gives->crest) gives->crest = (uint32_t)N(A_CELLS);   /* each table keyed by handle ends at to alone, and for a member past the last key it holds, since its keys are every lane's handles. A page wholly past the end goes back to the host, and its account; gives names the give-back, and its crest the most the cells came to (an ask sets it to where it began) */
  for (int i = 0; i < 4; i++) { int k = a[i]; uint8_t *t = (uint8_t *)fb + fb->a[k].off; uint64_t hue = fb->a[k].off % FB_PAGE, b, s = L[k].size, none = 0, n, at, low;
    while ((n = N(k)) > to) { int on = on_page(k, n - 1); at = (hue + s * (n - 1)) / FB_PAGE * FB_PAGE; low = at > hue ? (at - hue) / s : 0; if (low < to) low = to;   /* a page at a time: the keys between two lanes are many and hold nothing */
      if (shared && on) while (n > low && !memcmp(t + s * (n - 1), &none, s)) n--; else n = low; N(k) = n; if (n > low) break; if (on && hue + s * low == at) { b = page_bit(k, low); tbits[b >> 3] &= (uint8_t)~(1u << (b & 7)); fb->me.charged--; gives->returning = gives->count; GIVE_PAGE(t + s * low, 0); } }
    if (PAGE_KEY(k,dense) > N(k)) PAGE_KEY(k,dense) = N(k); } machine_takes(was * FB_PAGE, fb->me.charged * FB_PAGE); }
/* What stands outside the nodes and names one: the code born, the bindings, the rooms below upto. way 0 forwards what a commit moved, 1 roots, 2 follows what was kept. Fast code lives as long as its binding;
 * code born ends with its leaf, its place is taken again, and no address is kept past here beside a handle. A fail and a loop of code read the rows that can name a node made since, a collection and a commit all of them. */
static H named(H *x, int by, int way) { if (way == 1) { if (!by || fb->me.forwarding) root(*x); } else if (!way) FW(*x); else *x = by ? byfwd(*x) : fwd(*x); return *x; }   /* a writer given back is the choice's */
static void outside(int way, uint64_t upto) { int all = !way || fb->me.forwarding; H low = fb->me.low, h; if (way != 1 && (all || reaches[BORN] >= low || node_door >= low || ret_door >= low)) node_door = ret_door = UINT32_MAX;
  if ((all || reaches[BORN] >= low) && (way != 1 || all)) { uint32_t w = all || clear[BORN][8].below >= low ? 0 : (uint32_t)clear[BORN][8].from, first = UINT32_MAX; if (w > nborn) w = nborn; H over = w ? clear[BORN][8].below : 0;
    for (uint32_t i = w; i < nborn; i++) { Code c = born[i]; H leaf = way == 1 ? 0 : named(&c.leaf, 0, way); h = ours(named(&c.by, 1, way)); if (way == 1) continue; if ((h = h > ours(leaf) ? h : ours(leaf)) > over) over = h; if (!leaf) { if (w < tight) tight = w; continue; } if (h >= low && first == UINT32_MAX) first = w; born[w++] = c; }
    if (way != 1) reaches[BORN] = over, clear[BORN][8].from = first < w ? first : w, clear[BORN][8].below = low - 1; if (way == 2) nborn = w, W->ncode = w ? (uint32_t)code_end(w - 1) : 0; }
  for (int k = 0; k < 3; k++) if (all || reaches[k] >= low) {   /* what a walk of the rows found stands in place of one it says more than, or of the least */
    uint64_t at = 0, end = k == OWNED ? nbind : k == OUTER ? nout : upto, next, first = UINT64_MAX; H below = 0, over = 0; int i, to = 0;
    for (i = 0; !all && i < 9; i++) if (clear[k][i].below < low && clear[k][i].from > at) at = clear[k][i].from, below = clear[k][i].below;
    for (; at < end; at = next) { Room *r = (Room *)(rooms + at); Binding *b = k ? out + at : bd + at; int room = k == STANDING; next = at + (room ? roomlen(at) : 1); H *x[] = { room ? &r->by : &b->by, room ? &r->bp : &b->entry, &b->impl, &b->fast }, most = 0;
      for (i = 0; i < (room ? 2 : 4); i++) if ((h = ours(named(x[i], !i, way))) > most) most = h;
      if (most > over) over = most; if (first == UINT64_MAX && most >= low) first = at; else if (first == UINT64_MAX && most > below) below = most; }
    if (first == UINT64_MAX) first = at; for (i = 0; i < 8; i++) if (clear[k][i].from <= first && clear[k][i].below >= below) { to = i; break; } else if (clear[k][i].from < clear[k][to].from) to = i;
    if (way != 1) clear[k][to].from = first, clear[k][to].below = below, reaches[k] = over > below ? over : below, clear[k][8].from = first, clear[k][8].below = low - 1; } }
static void rewriting(uint64_t i) { while (i < nrtrail) { if (rtrail[i].bp == E(HOST)) { i++; continue; } outward(STANDING, rtrail[i].at - offsetof(Room, by), rtrail[i].old); for (i += 3; i < nrtrail && rtrail[i].at == rtrail[i-1].at + 4; i++) {} } }   /* those the room trail puts back: of each store it holds the writer, the count and then the words */
static void reclaim(ChoicePoint *q) {
  fb->me.low = q->mnode; fb->me.top = nn; fnode = q->node; if (sw > fb->me.low) die("a fail would give back settled nodes");
  uint64_t rtop = q->mtake, pending = ncoll - q->mcoll, page = FB_PAGE / sizeof(Node), span = fb->me.top - fb->me.low, need = ntext + span * 4 + 64;
  for (uint32_t i = q->mtrail; i < ntrail; i++) if (trail[i].bp == E(NOTE)) { kept_room(trail[i].key, q, &rtop, 0); kept_room(trail[i].old, q, &rtop, 0); }
  if (q->all == 3 && ncoll > q->mcoll && pending > page && coll[ncoll-1].v < q->mnode) pending = page;  /* a range over old nodes gives indices back by the page */
  int batch = q->all == 3 && ncoll > q->mcoll && ntrail == q->mtrail && span < page && nbytes - q->mbytes < FB_PAGE && nkids - q->mkids < page;
  if (fb->me.top <= fb->me.low || (q->bp && q->all != 2 && ncp > 1 && (batch || (int64_t)fb->me.top + q->mnode < 2 * look + (int64_t)pending))) { N(A_ROOMS) = q->mtake = rtop; fb->me.top = 0; return; }  /* advance retained rooms even when no nodes move */
  if (need > fb->a[A_TEXT].peak && (need > fb->a[A_TEXT].cap || !fits_growth(area_extent(&fb->a[A_TEXT], fb->a[A_TEXT].peak), area_extent(&fb->a[A_TEXT], need)))) return;
  uint64_t mark = ntext, k = q->mkids, b = q->mbytes; fw = talloc(span * 4);
  if (q->all == 2 || q->all == 3) { root(q->coll); } if (q->all == 3) root(q->i);
  root(W->v); root(W->reason); if (code_gathered != UINT32_MAX) code_holds(1); if (fb->me.forwarding) forwarded(); else { effect_handles(1); outside(1, q->mtake); }
  for (uint32_t i = q->mcoll; i < ncoll; i++) root(coll[i].v);
  for (uint32_t i = q->mtrail; i < ntrail; i++) { root(trail[i].old); root(trail[i].key); kept_room(trail[i].key, q, &rtop, 1); kept_room(trail[i].old, q, &rtop, 1); }
  for (uint32_t i = 0; i < nreads; i++) { root(reads[i].name); root(reads[i].content); }
  for (H h = fb->me.top; h-- > fb->me.low; ) {          /* what is kept holds its blueprint, its parts, the room it names */
    if (!fw[h - fb->me.low]) continue;            /* nothing is kept for having been asked its id: the id of a node given back finds nothing */
    root(nd[h].bp);
    if (nd[h].comp) for (uint64_t i = 0; i < nd[h].n; i++) root(KID(h, i));
    else if ((icap || fb->me.forwarding) && code_target(h)) for (uint64_t o = 0; o + 32 <= nd[h].n; o++) { H r = byid(bytes + nd[h].off + o); if (r && r != TOMB) { int newer = r > h && r < fb->me.top && !fw[r - fb->me.low]; root(r); if (newer) { h = r + 1; break; } } }   /* the nodes its bytes name by id, one made after it passed again */
  }
  for (uint32_t i = q->mtrail; i < ntrail; i++) if (trail[i].bp == E(NOTE) && trail[i].key >= fb->me.low && trail[i].key < fb->me.top) fw[trail[i].key - fb->me.low] |= 2;
  H to = fb->me.low; uint64_t pages = 0, last = ~0ull, flast = ~0ull;   /* where each kept node goes, and each page not yet used that */
  for (H h = fb->me.low; h < fb->me.top; h++) if (fw[h - fb->me.low]) {   /* a cell moves onto, held or noted, counted once, and so does its mark */
    if ((fw[h - fb->me.low] & 2 || (later(A_CELLS, h) && held[h])) && !on_page(A_CELLS, to) && page_bit(A_CELLS, to) != last) {
      pages++; last = page_bit(A_CELLS, to); }
    if (later(A_FOREIGN_CELLS, h) && fcell[h] && !on_page(A_FOREIGN_CELLS, to) && page_bit(A_FOREIGN_CELLS, to) != flast) {
      pages++; flast = page_bit(A_FOREIGN_CELLS, to); }
    fw[h - fb->me.low] = to++; }
  if (fb->me.forwarding) fnode = fwd(fnode);       /* the writer of a kept node whose own was given back: the node now running, where it comes to lie */
  if (pages && !fits_growth(fb->me.charged * FB_PAGE, (fb->me.charged + pages) * FB_PAGE)) { ntext = mark; return; }
  void *put = table_leaf(); room(A_GIVES, 1);   /* nothing past here can be full until every kept node is put back */
  /* Before the first hole, handles and their older parts stay put. Keep both indexes for that prefix. */
  H same = fb->me.low; while (same < to && fw[same - fb->me.low] == same) same++;
  for (H h = fb->me.top; h-- > fb->me.low; ) {          /* only the suffix leaves the working indexes; fb->me.forwarding, they are settled, and their indexes are made again whole */
    if (h >= same && (!fb->me.forwarding || ncp || shared)) forgot(h, same, fb->me.top);
    if (!fw[h - fb->me.low]) { if (later(A_CELLS, h)) held[h] = 0; if (later(A_FOREIGN_CELLS, h)) fcell[h] = 0; }
    if (!(fb->me.forwarding && fw[h - fb->me.low]) && later(A_BOUND_BY_NODE, h)) { bykey[h] = 0; unit_watch = -1; } if (later(A_PRINT_NUMBERS, h)) pnum[h] = 0;   /* fb->me.forwarding, a binding stays with its entry */
  }
  *gives = (Give){ gives->count + 1, fnode, fb->me.low, fb->me.top, gives->crest, gives->returning, gives->visited + (q->bp ? fb->me.top - fb->me.low : 0) }; N(A_GIVES) = 1;
  nn = fb->me.low; if (shared) ST(ln->n, fb->me.low);     /* a watcher sees that places were given back, and none half moved */
  for (H h = fb->me.low; h < fb->me.top; h++) {         /* each kept node moves down, its parts and cell with it */
    H n = fw[h - fb->me.low]; if (!n) continue;
    Node x = nd[h]; x.bp = fwd(x.bp); x.by = byfwd(x.by);
    if (x.comp) { for (uint64_t i = 0; i < x.n; i++) kids[k + i] = fwd(kids[x.off + i]); x.off = k; k += x.n; }
    else { memmove(bytes + b, bytes + x.off, x.n); x.off = b; b += (x.n + 3) & ~3ull; }
    nd[n] = x;
    rekey(A_CELLS, held, h, n, !fb->me.forwarding); rekey(A_FOREIGN_CELLS, fcell, h, n, 0); if (fb->me.forwarding) rekey(A_BOUND_BY_NODE, bykey, h, n, 0);
  }
  nn = to; nkids = k; nbytes = b; if (shared) ST(ln->n, to); ended_keys(to);
  look += (q->bp ? (fb->me.top - q->mnode) / 2 : 0) + (int64_t)to - fb->me.top; if (look > to) look = to;
  uint64_t w = q->mids; if (w < idstop) idstop = 0;   /* ids made since stay for the nodes that stay, moved down with them */
  for (uint64_t r = q->mids; r < nids; r += IDREC) {
    H o; memcpy(&o, ids + r, 4); H n = fwd(o); if (!n) continue;
    if (shared && (o < fb->me.low || o >= fb->me.top)) { if (w < r) { memset(ids + w, 0, r - w); idgap = w; idstop = r; } w = r + IDREC; continue; }
    if (w != r) memmove(ids + w, ids + r, IDREC);
    memcpy(ids + w, &n, 4); nd[n].ida = (uint32_t)(w / IDREC); w += IDREC;
  }
  nids = w;
  if (fb->me.forwarding) { fb->me.forwarding = 2; forwarded(); if (!ncp && !shared) { ntext = mark; return; } }   /* all the run holds is forwarded there, each once; live makes the settled indexes again, or with a choice open the working ones are made here */
  if (same < nn) tables(put, 0, A_BY_CONTENT, same, (H)nn);   /* back where they were found, in places they had */
  for (H h = same; h < nn; h++) if (nd[h].ida) { uint64_t j = idslot(idtab, icap, NID(h)); W->ids += !idtab[j]; idtab[j] = h; }
  if (icap && (uint64_t)W->ids * 2 >= icap) { idmake(A_BY_ID, idtab, sw, nn, 0); } if (fb->me.forwarding) { ntext = mark; return; }
  if (q->all == 2 || q->all == 3) { q->coll = fwd(q->coll); } if (q->all == 3) q->i = fwd(q->i);
  W->v = fwd(W->v); W->reason = fwd(W->reason); if (code_gathered != UINT32_MAX) code_holds(0); effect_handles(0);
  for (uint32_t i = q->mcoll; i < ncoll; i++) { coll[i].v = fwd(coll[i].v); coll[i].by = byfwd(coll[i].by); }
  for (uint32_t i = q->mtrail; i < ntrail; i++) {   /* a note is written where its cell now lies */
    Trail *e = &trail[i]; e->old = fwd(e->old); e->by = byfwd(e->by); e->key = fwd(e->key); charge(A_CELLS, e->key); held[e->key] = e->old; }
  for (uint32_t i = 0; i < nout; i++) if (USED(A_BOUND_BY_NODE, out[i].entry)) bykey[out[i].entry] &= PM; unit_watch = -1;   /* the newest from outside is found again where its entry now lies */
  outside(2, rtop);
  for (uint32_t i = 0; i < nout; i++) { H e = out[i].entry; if (e) { touch(A_BOUND_BY_NODE, e); out[i].prev = bykey[e] / (PM + 1); bykey[e] = (bykey[e] & PM) | (i + 1) * (PM + 1); } }
  for (uint32_t i = 0; i < nreads; i++) { reads[i].name = fwd(reads[i].name); reads[i].content = fwd(reads[i].content); }
  N(A_ROOMS) = rtop; ntext = mark;
}
/* A choice that stays open after a fail back to it begins again where things stand now. */
static void rise(ChoicePoint *q) {
  q->mnode = (uint32_t)nn; q->mkids = nkids; q->mbytes = nbytes; q->mcoll = (uint32_t)ncoll; q->mtrail = (uint32_t)ntrail;
  q->mtake = N(A_ROOMS); q->mids = nids; }
/* Code gives back as the walker does, from m on, all but what is held as above; a choice point's marks are read from the nodes made since. */
static uint64_t give_since(uint32_t m, uint32_t gathered) {   /* answers what stands above m, weighed */
  if (W->handed >= m) { if (W->handed >= nn) W->handed = (H)nn - 1; m = W->handed + 1; }   /* a number given as a handle keeps its node's place, as in live */
  if (sw > m) return 0;                                     /* a settled node stays: a member's, made where no choice was open */
  ChoicePoint q = {0}; rise(&q); q.node = W->at; q.mnode = m;   /* the oldest node of each kind made since says where its parts began, and the lowest id where the ids did */
  for (H h = (H)nn; h-- > m; ) { *(nd[h].comp ? &q.mkids : &q.mbytes) = nd[h].off; if (nd[h].ida && (uint64_t)nd[h].ida * IDREC < q.mids) q.mids = (uint64_t)nd[h].ida * IDREC; }
  uint64_t below = m + q.mkids + q.mbytes / 4; code_gathered = gathered < ntk ? gathered : (uint32_t)ntk; reclaim(&q); code_gathered = UINT32_MAX; return nn + nkids + nbytes / 4 - below;
}
/* A loop of code goes on where a path was left (spec/core-operations.md, ask 252): nothing older than fb->keep is given back. */ static int code_frozen; static struct { uint32_t from, to; uint64_t due, gone; } trust;   /* the last wide look: where it began and ended, the weight made at which it says nothing more, and what looks gave back */
static void code_dropped(void) {                          /* a run of code that was left by a jump */
  back = NULL; fb->me.roots = 0; fb->keep = 0; code_frozen = 0; code_gathered = UINT32_MAX; pend_list_dropped(fb->me.active); fb->me.active = fb->me.pending = 0;
  while (fb->me.outer) { uint32_t c = fb->me.outer; fb->me.outer = pend[c + PC_NEWER]; pend[c + PC_NEWER] = 0; pend_list_dropped(c); }
}
static uint64_t room_left(void) {   /* the bytes nodes may still take: what is not charged, and what is charged and stands empty since a give-back */
  uint64_t n = shared ? LD(sub->charged) < sub->allowance ? sub->allowance - LD(sub->charged) : 0 : remaining_memory();
  for (int a = A_NODES; a <= A_CHILDREN; a++) if (AR(a)->peak > N(a)) n += (AR(a)->peak - N(a)) * AR(a)->size; return n; }
static Ret code_gives(uint64_t mark) {   /* the weight above the mark and what the look walked beside nodes: from both the loop makes the weight it asks at next, which leaves half of the room */
  if (choosing && !(++code_turns & (gap - 1))) { uint64_t now = host.clock(1); if (!native_since) native_since = now; if (W->step >= choosing || (now - native_since) / choice_ns >= choosing - W->step) siglongjmp(in_code, 4); }
  uint32_t m = (uint32_t)mark < fb->keep ? fb->keep : (uint32_t)mark; if (code_frozen || coding != 1) return (Ret){ 0, 0 };
  uint64_t made = trust.gone + nn + nkids + nbytes / 4, left = trust.due > made ? trust.due - made : 0; if (trust.to > nn) trust.to = (uint32_t)nn;   /* what a loop inside has just looked at is let past: no more stands than twice what that look left */
  uint32_t f = trust.from > m ? trust.from : m; if (left && f < trust.to && 2 * (uint64_t)(trust.to - f) > nn - m && 64 * (nn - m) < room_left()) return (Ret){ (int64_t)(nn - m), 0 };
  uint64_t above = give_since(m, (uint32_t)(mark >> 32)); trust.gone = made - nn - nkids - nbytes / 4; if (m <= trust.from || 2 * left < above) { trust.from = m; trust.to = (uint32_t)nn; trust.due = made + above / 2; }
  uint64_t fits = room_left() / 32; if (fits < above / 16) fits = above / 16; return (Ret){ (int64_t)(above < fits ? above : fits), (int64_t)(walked_too < fits / 4 ? walked_too : fits / 4) };
}
/* A store bounded by what is live: spec/core-operations.md, What is live, says when nodes are given back, and when a number or a leaf collects first. */
static int lifted; static H collected;   /* collected: where the last collection ended */
static uint64_t since_floor(void) { H from = collected > live_floor ? collected : live_floor; return nn > from ? nn - from : 0; }
static int pressed(void) { return (shared ? LD(sub->charged) : used_in(fb, sub)) * 8 > (shared ? sub->allowance : fb->me.allowance); }
static uint64_t next_collection(uint32_t pace) {
  uint64_t nodes = nn - lb, used = shared ? LD(sub->charged) : used_in(fb, sub), most = shared ? sub->allowance : fb->me.allowance;
  uint64_t available = used < most ? most - used : 0, interval = pace ? nodes / pace : nodes, affordable = nodes && available < used ? available / (used / nodes + 1) : interval;
  if (affordable < interval) interval = affordable;
  return nn + (interval < LIVE_AT_EXIT ? LIVE_AT_EXIT : interval);
}
static void collect_from_here(int frequent) { const char *s = getenv("CK_LIVE"); live_every = s ? (uint32_t)atoi(s) : frequent ? (shared ? 4 : 8) : (shared ? 1 : 2); live_floor = live_every ? (H)nn : 0; lifted = 0; live_next = next_collection(s || frequent ? live_every : 1); }
#define LIVE_DUE (live_floor && !coding && nn >= live_next)
static void live(int young) { if (W->handed >= nn) W->handed = (H)nn - 1; if (W->handed >= live_floor) live_floor = W->handed + 1; H low = shared && sw > live_floor ? sw : live_floor, f = ncp && cp[ncp-1].mnode > low ? cp[ncp-1].mnode : low; int alone = !ncp && !shared, ids_above = 0; if ((!shared && live_every > 2 ? (uint64_t)live_every : 2) * (nn - f) < nn - low) return; void *put = alone ? table_leaf() : NULL; /* Early handle collections can revisit just the suffix. Preserve the ordinary deadline. */ young = young && alone && collected > f && collected <= sw && !LIVE_DUE && !pressed(); if (young) f = collected; else live_next = next_collection(live_every); if (alone && sicap && sub->ids * 2 + 4 >= sicap) idmake(SA(S_BY_ID), sidt, 1, (H)nn, 0); room(A_GIVES, 1); if (alone) { for (H h = sw = f; h < nn; h++) ids_above |= nd[h].ida != 0; tables(put, 1, SA(S_BY_CONTENT), sw, (H)nn); } fb->me.forwarding = 1; give_since(f, (uint32_t)ntk);
  fb->me.forwarding = 0; if (alone) { tables(put, 0, SA(S_BY_CONTENT), sw, (H)nn); sw = (uint32_t)nn; if (ids_above && sicap) idmake(SA(S_BY_ID), sidt, 1, (H)nn, 0); } collected = (H)nn; if (!young) live_next = next_collection(live_every); }   /* under a choice: what was made since its mark, all of it working */
static void forwarded(void) { fb->me.forwarded++; effect_handles(0);   /* everything the run holds, as a fail's giving back forwards what it keeps; with no choice open no fail is left for the trail to serve */
  FW(W->x); FW(W->v); FW(hand_e); FW(W->reason); FW(W->at); for (uint64_t i = 0; i < nhand; i++) FW(hand[i]); if (!ncp) ntrail = 0; for (uint32_t i = 0; i < ntrail; i++) { FW(trail[i].old); FW(trail[i].by); if (trail[i].bp == E(TRAIL) || trail[i].bp == E(NOTE)) FW(trail[i].key); }   /* with a choice open, what a fail would put back */
  for (uint32_t i = 0; i < ncp; i++) { FW(cp[i].node); FW(cp[i].by); if (cp[i].all == 2 || cp[i].all == 3) FW(cp[i].coll); if (cp[i].all == 3) FW(cp[i].i); } for (uint32_t i = 0; i < nrtrail; i++) FW(rtrail[i].by);
  for (uint32_t i = 1; i < nfr; i++) { FW(fr[i].node); FW(fr[i].by); if (fr[i].t == F_ASIDE) FW(fr[i].vals); }
  for (uint32_t i = 1; i < nlink; i++) { FW(lk[i].v); FW(lk[i].by); } for (uint32_t i = 0; i < nact; i++) { FW(act[i].recipe); FW(act[i].by); } for (uint32_t i = 0; i < nargp; i++) FW(argp[i]);
  for (uint32_t i = 0; i < ncoll; i++) { FW(coll[i].v); FW(coll[i].by); } outside(fb->me.forwarding, N(A_ROOMS));
  for (uint64_t j = 0; j < nafter; j += (uint64_t)aft[j] + 1) for (uint32_t k = 1; k <= aft[j]; k++) FW(aft[j + k]);
  for (uint64_t k = 0, o = fb->a[A_CELLS].off % FB_PAGE / 4, m; k < N(A_CELLS); k = m) { uint64_t bit = page_bit(A_CELLS, k), on = on_page(A_CELLS, k), run = on ? 64 : FB_PAGE / 4; m = k + run * (tbits[bit >> 3] ? 1 : 8 - (bit & 7)) - (k + o) % run; if (m > N(A_CELLS)) m = N(A_CELLS); uint32_t any = on && m > fb->me.low; for (uint64_t j = k; on && j < m; j++) any |= (uint32_t)(held[j] - fb->me.low) < fb->me.top - fb->me.low; for (uint64_t j = k; any && j < m; j++) if (held[j]) { FW(held[j]); if (fb->me.forwarding == 1) root((H)j); } }   /* a cell that holds is found again by its key's content; a run with no key and no value of the region is passed over, and a page nothing was written to is passed over whole, eight where their marks are one empty byte: a member's cells lie above those of every lane before it */
  for (uint32_t i = 0; i < nreads; i++) { FW(reads[i].name); FW(reads[i].content); } FW(seed_frame_door);   /* the files read, and the walker's door */
}
/* With no choice open, settle in place. Only a shared lane can meet equal content and need forwarding. */
COLD void commit(void) {
  H from = sw, top = (H)nn; uint64_t m = 0, mark = ntext; int any = 0, over = 0;
  if (shared) { fb->me.low = from; fb->me.top = top; fw = talloc((size_t)(top - from) * 4); }   /* where each goes that meets equal content; taken, like the room */
  else if (nn * 2 > scap) regrow(SA(S_BY_CONTENT), stab, 1, sw, nn);   /* both settled indexes have for them, before any moves, so a full leaves */
  for (H h = from; !shared && h < top; h++) m += nd[h].ida != 0;       /* nothing half done */
  if (m && (!sicap || (sub->ids + m) * 2 >= sicap)) idmake(SA(S_BY_ID), sidt, 1, top, 0);
  for (H h = top; h-- > from; ) forgot(h, from, top);
  /* Settle oldest first. After the first collision, compact children and bytes at k and b and forward all references. */
  H to = from; uint64_t k = ~0ull, b = ~0ull;
  for (H h = from; h < top; h++) {
    Node x = nd[h]; H o = to; uint32_t z = 0; uint64_t *c = x.comp ? &k : &b;
    if (*c == ~0ull) *c = x.off;
    if (any) {
      FW(x.bp); FW(x.by); for (uint64_t i = 0; x.comp && i < x.n; i++) FW(kids[x.off + i]);
      if (x.comp) memmove(kids + k, kids + x.off, (size_t)x.n * sizeof(H)); else memmove(bytes + (b = (b + 3) & ~3ull), bytes + x.off, x.n);
      x.off = *c; nd[to] = x;
    }
    uint64_t s = hash(x.comp, x.bp, payload_of(to), x.n); if (shared) o = publish(to, s); else if (found(stab, scap, &s, x.comp, x.bp, payload_of(to), x.n, 0)) die("a commit met content already settled"); else { nd[to].settled = 1; stab[s] = to; }
    if (o == to) *c = x.off + x.n; else ln->forwarded++;
    if (o != h) {
      if (!any) { any = 1; room(A_GIVES, 1); *gives = (Give){ gives->count + 1, 0, fb->me.low, fb->me.top, gives->crest, gives->returning, gives->visited }; N(A_GIVES) = 1; nn = to; ST(ln->n, to); }   /* a watcher sees places given back */
      fw[h - fb->me.low] = o;
      if (in_cell(h)) { over |= moved(A_CELLS, o); held[o] = held[h]; held[h] = 0;
        if (USED(A_FOREIGN_CELLS, h) && fcell[h]) { over |= moved(A_FOREIGN_CELLS, o); fcell[o] = fcell[h]; fcell[h] = 0; }
        else if (USED(A_FOREIGN_CELLS, o)) fcell[o] = 0; }
      if (USED(A_BOUND_BY_NODE, h) && bykey[h]) { over |= moved(A_BOUND_BY_NODE, o); bykey[o] = bykey[h]; bykey[h] = 0; unit_watch = -1; }
      if (x.ida) memcpy(ids + (uint64_t)x.ida * IDREC, &o, 4);
    }
    if (x.ida) { if (o != to) CAS(nd[o].ida, &z, x.ida); index_id(o); }
    to += o == to;
  }
  if (any) { nn = to; if (k != ~0ull) nkids = k; if (b != ~0ull) nbytes = (b + 3) & ~3ull; ST(ln->n, to); top = to; forwarded(); ended_keys(to); }
  ntext = mark; if (shared) { TIDE; ST(sw, top); } else sw = top;
  if (over) area_full(A_CELLS);            /* the cells a forwarding moved took pages past the allowance: all is forwarded, and the run is told full */
}
/* A choice point is about to be made. The first one open keeps in seen how far each lane was settled
 * when the search began: one moment for all of them, so the lanes are looked at again when the tide moved meanwhile. */
static void opening(void) { uint64_t t; room(A_CHOICE_POINTS, (uint64_t)ncp + 1); if (ncp) return; look = nn;
  if (shared) do { t = LD(sub->tide); for (uint64_t j = LD(sub->a[S_LANES].n); j-- > 0; ) seen[j] = lsw(j, 0); } while (t != LD(sub->tide)); else seen[0] = sw; }
static void choice(H x, uint32_t all, uint32_t i, uint32_t coll, uint32_t env) {   /* a choice point made at x, where things stand now */
  opening(); cp[ncp] = (ChoicePoint){ E(CHOICE_POINT), x, all, x, i, env, W->k, nfr, nlink, nact, nargp, coll, nbind, ntrail, nafter, nrtrail, (uint32_t)nn, (uint32_t)ncoll, W->hand, {0}, nkids, nbytes, N(A_ROOMS), nids }; ncp++; }
static void CK_LEAF_ABI remake_request(void) { die("a remake leaf asked the walker while its node tables were moving"); }
static Ret remade(void *leaf, int64_t *arg) { uint64_t serve = W->serve; W->serve = (uintptr_t)remake_request; Ret r = host.call(leaf, arg); W->serve = serve; return r; }
/* Remake the start oldest first. Once forwarding begins the member must finish or exit. */
static Ret adopt(int64_t base, int64_t lane, int64_t name, int64_t leave) {
  Substrate *to = (Substrate *)(intptr_t)base; Ret no = { 0, 0 }, r = no; void *remake = cell_leaf(E(SUBSTRATE)); if (!remake) die("the cell of substrate holds no leaf for this processor to make its start again in a lane: it cannot join");
  fb->me.adopts++; if (shared || ncp || coding != 1 || !to || !name || to->version != FB_VERSION || lane < 0 || lane >= to->lanes || fb->a[A_CELLS].cap < SPAN) return no;   /* not from inside code, which holds handles */
  int joining = lane || to->magic[0]; if (joining && (W->handeds > 1 || (W->handeds && W->handed != (H)leave))) return no;   /* a number given as a handle would name another node after: refused, not guessed */
  if (nn > sw) commit();
  const Node *ond = nd; H top = (H)nn, same = 1, from = joining ? SEEDED + 1 : 1; uint64_t mark = ntext, made; int was = coding, over = 0;
  fb->me.low = 0; fb->me.top = top; fw = talloc((size_t)top * 4);
  int64_t b[31] = { (int64_t)(intptr_t)fb, base, (int64_t)(intptr_t)nd, (int64_t)(intptr_t)kids, (int64_t)(intptr_t)bytes, (int64_t)(intptr_t)ids, (int64_t)(intptr_t)fw, from, 0, top, 0, fb->me.rested, lane, [30] = 100000 };   /* the block the leaf reads (share/remake.ck) */
  int64_t arg[8] = { (int64_t)(intptr_t)b, from, 2, 0, 0, 0, (int64_t)(intptr_t)fb, 3 };
  if (joining && ((r = remade(remake, arg)).k || (same = (H)r.v) < fb->me.rested)) { ntext = mark; return no; }   /* the leaf waits for a maker still taking its start (remake.wait); handles the start gave would name other nodes */
  memset(fb->me.constants, 0, sizeof fb->me.constants); fb->me.joins += joining; coding = walking = 0; sub = to; shared = 1; strncpy((char *)fb->me.name, (const char *)(intptr_t)name, 31); arg[2] = 3; if (remade(remake, arg).k) die("the leaf did not point the tables at the lane");   /* the leaf points the process's tables at its part of the lane */
  LS = (uint32_t)__builtin_clz(sub->lanes) + 1; lb = (H)((uint64_t)lane << LS);
  nd = PLACE(A_NODES); bytes = PLACE(A_LEAF_BYTES); kids = PLACE(A_CHILDREN); ids = PLACE(A_IDS); stab = &none;
  ftab = (H *)((uint8_t *)sub + sub->a[S_BY_CONTENT].off); sidt = (H *)((uint8_t *)sub + sub->a[S_BY_ID].off); lanes = (Lane *)((uint8_t *)sub + sub->a[S_LANES].off); ln = lanes + lane;
  room(A_SEEN, sub->lanes); N(A_SEEN) = sub->lanes;
  b[8] = same; b[10] = LS; arg[1] = from; arg[2] = 0; made = nn;   /* what lies below same keeps its handle. A node is newer than its parts, so each other is made from parts already forwarded */
  while ((r = remade(remake, arg)).k || (H)r.v < top) { H h = (H)r.v;
    if (r.k || r.v >> 33) die("the substrate's lane did not take the start as its leaf made it again");
    if ((arg[2] = r.v >> 32)) room(A_IDS, nids + IDREC); else { room(A_NODES, nn + 1); room(ond[h].comp ? A_CHILDREN : A_LEAF_BYTES, (ond[h].comp ? nkids : nbytes) + ond[h].n); }
    arg[1] = h; }
  charged->made += (uint32_t)(nn - made);
  b[26] = (int64_t)PAGE_KEY(A_CELLS,bit); b[27] = (int64_t)PAGE_KEY(A_BOUND_BY_NODE,bit); arg[1] = from; arg[2] = 4; if ((r = remade(remake, arg)).k) die("the leaf did not count the cells and bindings"); room(A_GATHERING_CHILDREN, ntk + 4 * r.v); b[28] = (int64_t)(intptr_t)(tk + ntk);
  for (arg[2] = 5; (r = remade(remake, arg)).k || r.v; arg[2] = 6) { if (r.k) die("the leaf did not move the cells and bindings"); over |= moved(r.v >> 32 & 1 ? A_CELLS : A_BOUND_BY_NODE, (H)r.v); }   /* the leaf moves each node's bindings and cell to its new handle (remake.carry); a page a new key needs is charged here */
  forwarded(); opening(); if (seen[lane] < lb || seen[0] < same) die("adopt: the settled start is not visible"); for (int i = 0; i < A_COUNT + S_COUNT; i++) FW(full_at[i]);   /* what the member has seen of each lane is taken now, as a search that begins takes it: the handles its start became lie below */
  fb->me.leave = leave > 0 && leave < top ? fwd((H)leave) : 0; atexit(leaving);   /* what the member runs last, however its run ends: */
  signal(SIGTERM, ending); signal(SIGINT, ending); signal(SIGHUP, ending);        /* at a signal that would end it, too */
  ntext = mark; walking = 1; coding = was; if (over) area_full(A_CELLS);
  return (Ret){ 1, 0 };
}
/* A cut closes the choices opened since c, but not a running outcome's: its body is failed out of,
 * and what the body did, a cut in it too, does not stay. So no choice ever opens again. */
static void cutto(uint32_t c) { uint32_t i = ncp; while (i > c && cp[i-1].all != 2) i--; ncp = i; }
/* A processor fault inside code a program gave returns to the walker (landed says what code answers); any other ends the process. */
static void crashed(int sig) {
  (void)sig; if (fb && coding && pthread_equal(pthread_self(), walker)) { if (back && !W->in_native) siglongjmp(*back, 3); siglongjmp(in_code, 1); }   /* decline a replacement, fault a direct call */
  reads_flush(); put(2, "ck: the processor faulted outside any code a program gave it\n"); _exit(3);
}
static uint32_t left;
static void printing_dropped(uint32_t from) {            /* the marks of a print or a reading that was left by a jump */
  while (ntk > from) { H h = tk[--ntk]; if (later(A_PRINT_NUMBERS, h)) pnum[h] = 0; }
  for (uint32_t j = 0; j < nopen; j++) if (later(A_PRINT_NUMBERS, opened[j])) pnum[opened[j]] = 0;
}
/* Speculative faults restart in the walker. A guarded fault with no omitted handler carries its final reason. */
static Ret called(void *fn, const int64_t *a, int again, uint32_t count) {        /* coding: how deep in calls of code; coded, the clock's time in them */
  int was = coding; volatile int64_t t = was ? 0 : h_profile_clock();
  sigjmp_buf here, *outer = back; uint64_t text = ntext, parts = ntb; volatile Ret r = { 0, 3 };
  if (again) switch (sigsetjmp(here, 0)) {   /* without the signal mask, which the system is asked for: a hundred times what a call of code takes */
    case 2: r.k = 6; goto unwound;
    case 3: h_landed();   /* fall through */
    case 1: W->mode = M_EVAL;
    unwound: printing_dropped(left); ntext = text; ntb = parts; goto done; }
  back = again ? &here : NULL;   /* Publish only the initialized checkpoint. */
  coding = was + 1;
  typedef int64_t I; typedef Ret (CK_LEAF_ABI *StackCall)(I,I,I,I,I,I,I,I,I,I,I,I,I,I,I,I,I,I,I,I,I,I,I,I,I,I,I,I,I,I,I,I,I);
  Ret got = count <= 6 ? host.call(fn, a) : ((StackCall)fn)(a[0],a[1],a[2],a[3],a[4],a[5],a[6],a[7],a[8],a[9],a[10],a[11],a[12],a[13],a[14],a[15],a[16],a[17],a[18],a[19],a[20],a[21],a[22],a[23],a[24],a[25],a[26],a[27],a[28],a[29],a[30],a[31],a[32]);
  r.v = got.v; r.k = got.k;
done: back = outer; if (!was) fb->me.coded += (uint64_t)(h_profile_clock() - t);
  coding = was; return (Ret){ r.v, r.k }; }
static void faulted(void) { if (back) siglongjmp(*back, 1); siglongjmp(in_code, 3); }   /* an operation code asked for faulted */
static int making;                        /* the code running was written by a writer, so what it packs is too */
static uint8_t writers[8][32]; static int nwriters;   /* the ids of our writers' (pack code ..) nodes, as the seed gives them */
static uint8_t entries[8][32]; static int nentries;   /* the ids of the writers' recipes the seed lists as entry points (rows of call) */
static int owned = 1;                     /* the code running was called as its writer's own: from a clean step, or at an entry point */
static uint8_t vouched[16][32]; static uint64_t vsize[16]; static int nvouched;   /* the ids and sizes of the files their rows are read from: a node read from one is trusted */
static char vname[16][64]; static uint8_t strange[16][32]; static uint16_t odd, said;   /* the path the seed names each by, bytes read by that name it does not vouch for, and which were said */
static void stranger(const char *path, H leaf) {   /* a file read by the name of one the seed vouches for, whose bytes are not those it vouches for */
  for (int i = 0; i < nvouched; i++)     /* the path as the seed names it: a file of another tree is that tree's, and is not said */
    if (!strcmp(path, vname[i]) && (nd[leaf].n != vsize[i] || memcmp(idof(leaf), vouched[i], 32))) { memcpy(strange[i], idof(leaf), 32); odd |= (uint16_t)(1u << i); }
}
static void untrusted(H x) {             /* nodes read from those bytes run as no writer's, and slower: said once a file */
  for (int i = 0; i < nvouched; i++) if ((odd & ~said & 1u << i) && !memcmp(idof(x), strange[i], 32)) { said |= (uint16_t)(1u << i);
    put(2, "ck: "); put(2, vname[i]); put(2, " is not the file the seed vouches for: its rows run untrusted and slower until make header writes the seed for it\n"); }
}
static void stray(uint32_t env) { if (foreign != UINT32_MAX && act[env].since == foreign) foreign++; }   /* those that began before it are not clean now */
static uint32_t codex;                    /* what foreign was when the code running began: code a writer wrote is clean while it is still that */
static int writers_own(uint32_t env) {       /* an activation of a writer's recipe, or of a writer's file stepped: its places hold what that bound */
  H r = act[env].recipe; return nd[recipe_of(r)].trusted || (nd[r].trusted && !recipe_of(r));
}
static int clean(uint32_t env) { return foreign != UINT32_MAX && (coding ? making && owned && codex == foreign : act[env].since == foreign && writers_own(env)); }
/* A writer's recipe is its writer's own when a clean step calls it, or when it is an entry point the seed lists: what it is
 * given then is what its writer gave, or what an entry takes from anyone. Called from a step no writer took, any other recipe of
 * a writer holds what that step chose, so its activation is never clean and what it writes is marked. */
static int entry_point(H r) { const uint8_t *id = idof(r); for (int i = 0; i < nentries; i++) if (!memcmp(id, entries[i], 32)) return 1; return 0; }
static uint32_t since_for(H recipe, uint32_t from) {
  H r = recipe_of(recipe);
  return foreign == UINT32_MAX || !r || !nd[r].trusted || clean(from) || entry_point(r) ? foreign : UINT32_MAX;
}
/* A cell is marked in foreign-cells when what wrote it is not clean or not a writer's: a node no writer's file holds, or code
 * no writer wrote, or a step outside an activation of a writer's recipe or file, whose places hold what the start bound. A clean
 * step that reads a marked cell is not clean after it, as when it runs what no writer vouches for. A
 * clean write while a choice is open keeps the mark it found, since a fail puts back the value the mark was for. */
static void wrote(H key, uint32_t env, int by) {
  if (!(by && clean(env))) { touch(A_FOREIGN_CELLS, key); fcell[key] = 1; }
  else if (USED(A_FOREIGN_CELLS, key) && fcell[key] && !(ncp && in_cell(key))) fcell[key] = 0;
}
static void read_cell(H key, uint32_t env) {
  if (USED(A_FOREIGN_CELLS, key) && fcell[key] && clean(env)) { if (coding) foreign++; else stray(env); }
}
static int vouches(H w, uint32_t env) {   /* a writer's (pack code ..) node, in a row read from its files, with nothing else run since that row began */
  int ok = w && nd[w].bp == E(PACK) && foreign != UINT32_MAX && act[env].since == foreign && nd[recipe_of(act[env].recipe)].trusted;
  for (int i = 0; w && i < nwriters; i++) if (!memcmp(idof(w), writers[i], 32)) { if (!ok && nd[w].bp == E(PACK)) ++*(act[env].since == UINT32_MAX ? &fb->me.unclean : &fb->me.moved); return ok; }   /* a writer's pack not vouched: called from a step no writer took, or foreign moved since (rows of the region) */
  return 0;
}
/* Kind 5 carries the reason for nothing. A loose failure lacks that reason and declines. */
#define NOTHING_WHY(s) ((s) == 0x10 ? S_RANGE : (s) == 0x40 ? S_OK : (s) == 0x100 ? S_ZERO : (s) == 0x80 || (s) == 0x200 ? S_NOTHING_IN : (s) == 0x400 ? S_KIND : (s) == 0x800 ? S_NO_ANSWER : (s) == 0x1000 ? S_ARG : (s) == 0x2000 ? S_EMPTY : (s) == 0x4000 ? S_FAULT : S_DECLINED)
/* ASK_SUSPEND keeps the frame and return address under CHOICE_RESUME. Kind 9 gives one answer.
 * Backtracking supplies RESUMED so ASK_RESUME can restore that frame. A cut leaves it for the next suspension.
 * A root recover can revoke gathered answers on re-entry, just as F_RECOVER restores f.vals. */
enum { ASK_ROOM_TRAIL = 246, ASK_MKI = 247, ASK_MARKS = 248, ASK_MADE = 249, ASK_SUSPEND = 250, ASK_RESUME = 251, ASK_GIVE = 252, ASK_PEND = 253, LEAF_ARGS = 31, ASIDE_UP = 8, ASIDE_COMPARE = 7, ASIDE_PASS = 4, ASIDE_DURING = 5, ASIDE_HAND = 6, CHOICE_RESUME = 4, CHOICE_PASS = 5, CHOICE_COUNT = 6 }; static void reason_noted(void) { if (NOTHING_WHY(W->loose) != S_DECLINED) W->reason = notice(NOTHING_WHY(W->loose)), W->loose = 0; }   /* code passed over a part that came to nothing, and said why (base.loop-aside) */
/* Where marks stand: the bindings, those made from outside, the room trail, the cells' trail and the rooms. */
typedef struct { uint32_t bind, out, rtrail, trail, rooms; } Stood;
typedef struct { H bp; H by; H impl; H leaf; H v; uint32_t cp, given, argn, b, up, cut, since, own, words, pend, kept; uint64_t sees; H a[LEAF_ARGS]; uint32_t path_cell; int64_t told, pc; Stood began; uint64_t clocks; uint32_t gathered, freed; uint32_t preserve, gap, jcow, jpark_cap; uint32_t *jpark; } Suspended;
static Suspended *who;   /* Each nested call has its own suspended recipe, values and continuation. */
static int trying, tried_more; static H tried;   /* a call handed to a recipe: its code is tried first, and what it answered kept as an outcome; */
static int quiet(void) { return W->hand && nfr > W->hand && fr[W->hand].t == F_ASIDE && (fr[W->hand].aux == ASIDE_HAND || fr[W->hand].aux == ASIDE_COMPARE); }
static uint64_t suspended, resuming;      /* the record code just made, its place plus one; the place of the one being entered again */
static int journal_keep(int64_t mark, int64_t token) { return mark == 1 && token == 19089; }   /* suspend-kept asks this; a chain that does not keep its journal leaves both zero */
static Suspended *suspended_top(void) {
  uint64_t at; if (!N(A_SUSPENDED)) return 0; memcpy(&at, susp + N(A_SUSPENDED) - 8, 8); return (Suspended *)(susp + at); }
static void journal_holds(int marking) {
  for (uint64_t at = 0; at < N(A_SUSPENDED); ) { Suspended *s = (Suspended *)(susp + at); uint64_t head = (sizeof *s + 7) & ~7ull, n = head + 8ull * s->words + 8;
    if (s->jcow) journal_scan(s->jpark, s->kept, marking ? 1 : 2);   /* a parked journal's notes stand on the trail: a cell may have been written since */ at += n; } }
/* The bytes of a kept journal stay in the noted area across a suspend. The first note of the caller, or of a call it makes, copies them aside once and may reuse the area. Resuming puts that copy back, as the stack copy did on every answer. */
static void journal_cow(void) {
  Suspended *s = suspended_top(); if (!s || !s->gap || s->jcow || !s->kept) return;
  uint32_t cap = s->jpark_cap < s->kept ? s->kept : s->jpark_cap; uint32_t *p = realloc(s->jpark, (size_t)cap * sizeof(uint32_t)); if (!p) die("journal");
  memcpy(p, noted, (size_t)s->kept * sizeof(uint32_t)); s->jpark = p; s->jpark_cap = cap; s->jcow = 1; }
static void suspend(H v, const uint8_t *frame, int64_t size, int64_t pc, int keep) {
  while (N(A_SUSPENDED)) {                /* the records of choices that are gone */
    uint64_t at; Suspended s; memcpy(&at, susp + N(A_SUSPENDED) - 8, 8); memcpy(&s, susp + at, sizeof s);
    if (s.cp < ncp && cp[s.cp].all == CHOICE_RESUME && cp[s.cp].i == at / 8) break;
    pend_list_dropped(s.pend); N(A_SUSPENDED) = at; }
  Suspended s = *who; s.pend = fb->me.active; s.bp = E(CHOICE_POINT); s.by = W->at; s.v = v; s.cp = ncp; s.words = (uint32_t)(size - 96) / 8; s.pc = pc; s.kept = nnoted; s.preserve = who->preserve = keep ? 1 : 0; s.gap = 0; s.jcow = 0;   /* the slots lie from byte 96 */
  uint64_t at = N(A_SUSPENDED), head = (sizeof s + 7) & ~7ull, n = head + 8 * (uint64_t)s.words + 8; room(A_SUSPENDED, at + n);
  for (; fb->me.active; fb->me.active = pend[fb->me.active + PC_OLDER]) pend[fb->me.active + PC_NOTED] = 0, pend[fb->me.active + PC_BOUND] = pend[fb->me.active + PC_OUT] = UINT32_MAX;   /* a later call's journal is all theirs to put back, and none of what it binds is known */
  memcpy(susp + at, &s, sizeof s); memcpy(susp + at + head, frame + 96, 8 * (size_t)s.words); memcpy(susp + at + n - 8, &at, 8);
  N(A_SUSPENDED) = at + n; suspended = at / 8 + 1;
}
static int64_t resume_frame(uint8_t *frame) {
  Suspended s; memcpy(&s, susp + resuming, sizeof s); memcpy(frame + 96, susp + resuming + ((sizeof s + 7) & ~7ull), 8 * (size_t)s.words); return s.pc; }
COLD void code_over(uint32_t i, uint64_t since) { if (!since) return; freed++; for (uint32_t j = i > nbind && i <= OUT ? nbind : 0; j < nbind + nout; j++) { Binding *b = j < nbind ? &bd[j] : &out[j - nbind]; if (b->fast && b->laid >= since && (i > OUT || j >= nbind || b->sees >= i)) b->fast = 0; } } static void code_back(uint32_t to) { uint32_t low = OUT; uint64_t since = 0; for (uint32_t i = nbind, j; i > to; i--) if (bd[i-1].over) { j = bd[i-1].impl ? i : bd[i-1].prev; if (j < low) low = j; if (!since || bd[i-1].over < since) since = bd[i-1].over; } code_over(low, since); if (crossed[0] > to) crossed[0] = to; }   /* binding i means something else: code laid since a writer first asked for it may hold it, in each binding that sees it. And a fail does so for all bound and unbound above to */
/* ---- what code marked --------------------------------------------------------------------------------------------------
 * The journal of a call of code, in the order done: a note or a hold with its key, what the cell held and what was written,
 * and a mark, where the marks stood when a path code may leave was begun. A call that declines puts all of it back. A path
 * left puts back what a fail would, and notes stand. A call that answers writes the notes and the holds as the walker would
 * have, a hold on the cells' trail where a choice is open or its function is suspended. Each entry keeps fb->keep. */
static Stood stood(void) { return (Stood){ nbind, nout, (uint32_t)nrtrail, (uint32_t)ntrail, (uint32_t)N(A_ROOMS) }; }
static void restood(const Stood *s) { undo_hi = 0; code_back(s->bind);     /* bindings, rooms and their bytes put back */
  while (nbind > s->bind) { nbind--; unit_watch = -1; bykey[bd[nbind].entry] = (bykey[bd[nbind].entry] & ~PM) | bd[nbind].prev; }
  for (; nout > s->out; nout--, unit_watch = -1) if (out[nout-1].entry) bykey[out[nout-1].entry] = (bykey[out[nout-1].entry] & PM) | out[nout-1].prev * (PM + 1);
  rewriting(s->rtrail); while (nrtrail > s->rtrail) { nrtrail--; memcpy(rooms + rtrail[nrtrail].at, &rtrail[nrtrail].old, 4); }
  N(A_ROOMS) = s->rooms;
}
static uint32_t *journal(uint32_t kind) {
  journal_cow(); room(A_NOTED, (uint64_t)nnoted + J_WORDS); uint32_t *e = noted + nnoted; nnoted += J_WORDS; e[0] = kind; e[5] = fb->keep; if (kind == J_MARK) undo_hi = 0; return e; }
static void unsuspended(uint64_t from) {  /* the records of suspended functions from byte from on given up, with the calls they had not made */
  uint64_t top; Suspended over; while (N(A_SUSPENDED) && (memcpy(&top, susp + N(A_SUSPENDED) - 8, 8), top >= from)) { memcpy(&over, susp + top, sizeof over); pend_list_dropped(over.pend); N(A_SUSPENDED) = top; } }
static void unjournal(uint32_t from) {    /* latest first: the cells as they were, and what stood at each mark */
  for (uint32_t j = nnoted; j > from; ) { uint32_t *e = noted + (j -= J_WORDS);
    if (e[0] != J_MARK) held[e[1]] = e[2];
    else { Stood s = { e[1], e[2], e[3], 0, e[4] }; restood(&s); } }
}
static void path_left(uint32_t w, int marked, int goes_on) {   /* to the mark at w, which stays for the next path; or to where a call not made yet was put aside, or where a path that goes on began */
  uint32_t old = who ? who->kept : 0; uint64_t took = N(A_ROOMS), stay; unjournal(w); if (marked) fb->keep = noted[w + 5], w += J_WORDS;
  for (uint32_t j = nnoted; j > w; ) { uint32_t *e = noted + (j -= J_WORDS); if (e[0] == J_MARK) continue;      /* of each cell its last note stays, and on a path that goes on its last hold after that */
    H *c = &held[e[1]]; if (*c == TOMB || (e[0] == J_HOLD && (!goes_on || *c == TOMB - 1))) e[0] = J_WORDS; else *c = e[0] == J_NOTE ? TOMB : TOMB - 1; }
  ChoicePoint q = {0}; q.mtake = stay = N(A_ROOMS); unjournal(w); N(A_ROOMS) = took; uint32_t end = nnoted; nnoted = w;   /* the marks inside put no room back over what the outer one said, and a note keeps the rooms it names, as at a fail of the walker */
  for (uint32_t j = w; j < end; j += J_WORDS) { if (noted[j] < J_MARK) { uint32_t *e = noted + nnoted; memmove(e, noted + j, J_WORDS * 4); e[2] = held[e[1]]; held[e[1]] = e[3]; nnoted += J_WORDS; if (stay < took) { kept_room(e[1], &q, &stay, 0); kept_room(e[3], &q, &stay, 0); } } if (j < old) who->kept = nnoted; } N(A_ROOMS) = stay;   /* what an earlier answer wrote is counted where it now lies: a later note taken for one of those would not reach the trail, and be lost */
}
static void stay(int made, int suspends) {   /* what a call that stays did, written in its order */
  uint32_t from = who && who->preserve && who->kept <= nnoted ? who->kept : 0;   /* notes already committed stay; this answer walks only what it added */
  for (uint32_t j = nnoted; j > from; ) { uint32_t *e = noted + (j -= J_WORDS); if (e[0] != J_MARK && !(e[0] == J_NOTE && j < who->kept)) held[e[1]] = e[2]; }
  for (uint32_t j = from; j < nnoted; j += J_WORDS) { uint32_t *e = noted + j;   /* a note an earlier answer wrote stands as it was: the entry is kept for a decline to put back */
    if (e[0] == J_MARK || (e[0] == J_NOTE && j < who->kept)) continue;
    wrote(e[1], W->env, made);
    /* A fenced replay sees its own notes; a fail past it puts them back. */
    if (e[0] == J_NOTE && !(quiet() && !who->impl && who->leaf == B(fr[W->hand].i)->fast)) kept(E(NOTE), e[1], e[3]);
    else if (ncp || suspends) { room(A_TRAIL, (uint64_t)ntrail + 1); trail[ntrail++] = (Trail){ E(TRAIL), W->at, e[1], held[e[1]] }; }
    held[e[1]] = e[3];
  }
  nnoted = 0;
}
static H truth(int x) { return x ? E(YES) : E(NO); }   /* yes or no, as a node */
static H answered(Ret r) { return r.k == 0 ? mki(r.v) : r.k == 1 ? truth(r.v != 0) : r.k == 4 ? known(r.v) : 0; }
static int declined(Ret r) { return r.k == 3 || (r.k == 4 && !r.v) || (r.k == 5 && NOTHING_WHY(r.v) == S_DECLINED); }
static Status deliver(Ret r) {   /* Shared by the walker, a completed native effect and its replay. Trial calls only probe answered(). */
  if (r.k == 6) { if (W->mode != M_FAULT) fault(NOTHING_WHY(r.v)); return S_FAULT; }
  if (!(W->v = answered(r))) { Status why = declined(r) ? S_DECLINED : r.k == 5 ? NOTHING_WHY(r.v) : S_RANGE; if (why != S_OK) W->reason = notice(why); }
  return S_OK; }
static H entered(H x, uint64_t *at) { int64_t k; *at = 0; const uint64_t slot = HOST_ABI == TARGET_AMD64_SYSV ? 8 : 4;   /* a unit's table: a jump on arm64, a call of its gate on x86-64 */
  if (!x || !nd[x].comp) return x;
  H leaf = nd[x].bp;
  if (nd[x].n != 1 || !leaf || nd[leaf].comp || !code_target(leaf) || !geti(KID(x, 0), &k) || k < 0 || (uint64_t)k + 2 > nd[leaf].n / slot) return 0;
  const uint8_t *row = bytes + nd[leaf].off + slot * ((uint64_t)k + 1); if (slot == 8 ? *row != 0xe8 : row[3] >> 2 != 5) return 0;
  *at = slot * ((uint64_t)k + 1); return leaf;
}
/* A decline survives undo: catalogue numbers and table offsets, never handles into released frames. The newest 65,536 stay, each in the place of the oldest, so no row moves under a reader. */
COLD void missed(uint32_t b, H target, uint64_t told, Ret r) {
  uint64_t off, n = N(A_DECLINES), at = n < 65536 ? n : fb->declined % 65536; entered(target, &off); if (at == n) room(A_DECLINES, n + 1);
  ((Decline *)PLACE(A_DECLINES))[at] = (Decline){ W->step, b ? (uint64_t)catn(B(b)->entry) : 0, off, told, (uint32_t)r.k, !r.k || r.k == 5 || r.k == 7 ? (uint32_t)r.v : 0 };
  if (at == n) N(A_DECLINES) = n + 1; fb->declined++; }
static int redoing(void) { if (redo) for (uint32_t k = W->k;; k = fr[k].t == F_ALL || fr[k].t == F_OUTCOME ? fr[k].vals : fr[k].k) { if (fr[k].pad[0]) return 1; if (!k && !ncp) redo = 0; if (!k || (fr[k].t == F_ASIDE && (!fr[k].aux || fr[k].aux == ASIDE_DURING))) break; } return 0; }   /* The walker redoes a call that code began with no choice open and that made effects: the choices in it are code's own, so it may call the host there as code does, and what that writes into rooms is on the trail. The frame that waits for its answer is marked, and it is in that call while a marked frame is under it; what runs between two steps is not. */
static Status landed(void *fn, int64_t *arg, H leaf, int own, uint64_t base) {
  H prior_reason = W->reason; int fc = trying; trying = 0;   /* A declined call leaves the walker its incoming reason, below the keep floor. */
  arg[6] = (int64_t)(intptr_t)fb;         /* every call of code carries the region's address as its seventh argument */
  suspended = 0;
  int made = nd[leaf].trusted, was = making;       /* code given as bytes */
  if (!made) stray(W->env);                /* code a program runs that no writer vouched for */
  fb->me.taken += reading && !made;       /* can read anything: a start that runs it is not saved. Code a writer wrote from nodes, here, in an image or read back by base.leaf, may */
  Stood stands = stood(); uint64_t rooms_n = stands.rooms;         /* code that declines is run again by the walker: what */
  if (!(arg[7] & (1ULL << (8 + LEAF_ARGS)))) { who->began = stands; who->gathered = ncoll; } /* it marked is put back first */
  uint64_t chain = fb->me.roots, held_back = nafter; fb->me.roots = 0;      /* each call of code links its own loops */
  uint32_t floor = fb->keep, began = (uint32_t)nn, gathering = (uint32_t)ntk, trailed = (uint32_t)ntrail, bindings = nbind + nout; fb->keep = began;
  uint64_t effects = N(A_EFFECTS), redone = passing < passend ? passing : effects;     /* its rows of effects, and those a walk of it passes */
  uint32_t around = fb->me.active; if (around) { pend[around + PC_NEWER] = fb->me.outer; fb->me.outer = around; }
  fb->me.active = fb->me.pending; fb->me.pending = 0;                           /* each call of code holds its own calls not made */
  if (!coding && passing >= passend) rows_back(0, 0), passing = passend = effects = redone = acted = 0;   /* a walk has passed them all */
  uint64_t raw = nwere; uint32_t open = ncp, waits = W->k; undo_hi = 0; if (who) who->clocks = clocked; W->fresh = !ncp && rooms_n < UINT32_MAX ? (uint32_t)rooms_n : UINT32_MAX;   /* those it takes itself, no choice open, are given back whole */
  uint32_t had = codex; codex = foreign; uint32_t loose = W->loose; W->loose = 0; int was_owned = owned; owned = own;
  left = ntk; making = made; Ret r = who->impl && who->freed != freed ? (Ret){ 0, 3 } : called(fn, arg, who->impl != 0, who->argn); making = was; ntk = left;   /* what code gathered and left is given back */ if (who->impl && (who->freed != freed || (r.k == 9 && nout > stands.out))) { if (r.k == 9) unsuspended((suspended - 1) * 8); r = (Ret){ 0, 3 }; } /* a word changed under it, in this call or between two of its answers, or it would be suspended with a binding from outside that only it may take back */
  pend_list_dropped(fb->me.active); fb->me.active = around; if (around) { fb->me.outer = pend[around + PC_NEWER]; pend[around + PC_NEWER] = 0; }
  fb->me.roots = chain; fb->keep = floor ? (uint32_t)nn : 0;
  if (!coding && !fc && nn > began + 16 && (!r.k || r.k == 1 || r.k == 4) && !declined(r) && ntrail == trailed && nbind + nout == bindings && nafter == held_back) {   /* what the loops put off is settled when the outermost call ends */
    H v = W->v; W->v = r.k == 4 ? (H)r.v : 0; give_since(began, gathering); if (r.k == 4) r.v = W->v; W->v = v; }
  reason_noted(); int failed = r.k == 7 && r.v == 4 && !W->loose; W->loose |= loose; owned = was_owned;
  H v = 0; if (fc && ((v = answered(r)) || failed || (r.k == 5 && NOTHING_WHY(r.v) != S_DECLINED) || r.k == 9)) {   /* a call tried keeps its first answer */ if ((tried_more = r.k == 9)) v = suspended_top()->v, unsuspended((suspended - 1) * 8); journal_cow(); room(A_NOTED, (uint64_t)nnoted + 1); noted[nnoted] = nrtrail > stands.rtrail || nbind + nout > bindings || N(A_ROOMS) > rooms_n ? J_HOLD : J_WORDS; tried = v ? seen_as(S_NODE, v) : seen_as(failed ? S_NO_PATH : S_NOTHING, !failed && NOTHING_WHY(r.v) ? notice(NOTHING_WHY(r.v)) : W->reason ? W->reason : notice(S_NO_PATH)); r.k = 3; }
  if (declined(r) || (r.k == 7 && !failed)) {   /* a note stands, so no walk can redo what follows one: code that noted answers more than once only where it has no recipe */
    if (!(fc && tried)) W->reason = prior_reason, missed(who->b, who->leaf, arg[7], r);   /* an answer held against the walk keeps the reason its code left */
    unjournal(0); nnoted = 0; restood(&stands); codex = had; unkept = 0; peeked = 0; if (!coding && !open && N(A_EFFECTS) > effects) redo = 1, fr[waits].pad[0] = 1; if (who->impl && acted) passing = redone, passend = N(A_EFFECTS); else rows_back(effects, raw);   /* the walker makes again what it */
    if (!coding && !tried && ntrail == trailed && nbind + nout == bindings && nafter == held_back) give_since(began, gathering);   /* needs, */
    return S_DECLINED; }                                                                           /* so the nodes made here are given back */
  if (!ncp && r.k != 9) nrtrail = 0;                               /* a function suspended keeps what puts back all it marked */
  if (!coding && passing >= passend) rows_back(0, 0), passing = passend = peeked = acted = unkept = 0; if (redo && !coding && !ncp) redoing();     /* no call of code is open that a walk could run again */
  coding++; int was_making = making; making = made; owned = own;
  stay(made, r.k == 9);
  if (r.k == 9 && who && who->preserve) { Suspended *sp = suspended_top(); if (sp) { sp->gap = 1; sp->preserve = 1; sp->jcow = 0; } W->fresh = UINT32_MAX; }   /* the noted bytes stay; a later note copies them aside */
  coding--; making = was_making; owned = was_owned; codex = had;
  if (r.k == 9) {                         /* an answer, and the function suspended: the choice that enters it again */
    if (!suspended) die("code answered that it suspended and kept nothing");
    W->v = suspended_top()->v; choice(W->at, CHOICE_RESUME, (uint32_t)(suspended - 1), 0, W->env);
    return S_OK; }
  if (base && r.k == 10 && r.v == arg[0]) { W->one = base; return S_OK; }   /* (base $0) after stay: the step's effects stand */
  if (r.k == 11 && known(r.v)) { W->v = (H)r.v; W->k = push(F_ASIDE, W->v, 0, who->up, who->cut, W->reason, W->k, ASIDE_UP); return S_OK; }
  if (r.k == 4 && known(r.v)) { W->v = (H)r.v; if (nd[r.v].comp && in_cell(E(FAST)) && nd[r.v].bp == held[E(FAST)]) W->k = push(F_ASIDE, (H)r.v, 0, 0, W->cut, W->reason, W->k, 1); return S_OK; }   /* code answered a node under the entry the cell of fast holds: the rest of its call, which the walker goes on with from the top, so what waits between two steps has its turn */
  if (failed) { W->v = 0; return S_NO_PATH; }   /* it failed: the reason is in the machine */
  return deliver(r);
}
/* The low byte counts arguments. Each bit above it identifies a node handle among raw numbers. */
static int given(const H *a, uint32_t c, int64_t *arg, uint32_t slots) {
  if (c > slots) return 0;   /* base.args. Values past the sixth follow the region and mask on the stack. */
  arg[7] = c; for (uint32_t j = 0; j < c; j++) { int64_t *p = arg + j + (j < 6 ? 0 : 2); if (!geti(a[j], p)) { *p = a[j]; arg[7] |= 256ull << j; } }
  return 1; }
static Status execute_code(H leaf, const H *values, uint32_t count, H node, uint32_t from, int own, Suspended *as, uint64_t base) {
  H whole = leaf; uint64_t at; leaf = entered(leaf, &at);
  uint64_t abi = code_target(leaf); int64_t args[LEAF_ARGS + 2] = {0}; uint32_t b = as ? as->b : 0;
  if (!abi || (!node && !given(values, count, args, sizeof args / sizeof *args - 2))) { missed(b, whole, count, (Ret){ S_KIND, 0 }); return S_KIND; }
  if (node) { args[0] = node; args[1] = from; args[7] = count; }
  void *fn = abi == HOST_ABI ? birth(leaf) : NULL; if (!fn) { missed(b, whole, args[7], (Ret){ S_NO_NATIVE, 0 }); return S_NO_NATIVE; }
  Suspended bare = { .up = act[from].up, .cut = act[from].cut, .argn = node ? 0 : count }, *outer = who; who = as ? as : &bare; who->leaf = at ? whole : leaf; who->told = args[7]; who->own = (uint32_t)own;
  Status got = landed((uint8_t *)fn + at, args, leaf, own, base); who = outer; return got;
}
/* Reserve before entering foreign code. A decline consumes each completed effect in order, checking the original Form arguments. The bytes a call wrote into a room go on the room trail, so a decline finds the room as code did, and stay in were beside a row, so the walker finds them once it passes the call. What peek and the clock answered is kept as well, up to READS bytes with the rows; code that read more, or gives the host more, hands back before its next effect. */
static void reserve_effect(const H *a, uint32_t c, int64_t *arg) { if (unkept || !given(a, c, arg, 6)) siglongjmp(*back, 1); arg[6] = (int64_t)(intptr_t)fb; room(A_EFFECTS, N(A_EFFECTS) + 8 * 8 * FX); }
static void completed(H leaf, const int64_t *arg, Ret r) { uint64_t *e = fx + N(A_EFFECTS) / 8; e[0] = leaf; memcpy(e + 1, arg, 64); e[9] = (uint64_t)r.v; e[10] = (uint64_t)r.k; N(A_EFFECTS) += 8 * FX; acted |= leaf != E(PEEK) && leaf != E(CLOCK); deliver(r); }
static int trail_full(uint64_t need) { const Area *rt = &fb->a[A_ROOM_TRAIL]; return need > rt->peak && (need > rt->cap || !fits_growth(area_extent(rt, rt->peak), area_extent(rt, need))); }
static void trailed(H kind, uint64_t lo, uint64_t hi, const uint8_t *was) {   /* the words of the rooms from byte lo to hi: as they are, or as they were; what the host wrote has its blueprint */ uint64_t g = lo & ~3ull; room(A_ROOM_TRAIL, nrtrail + (hi - g + 3) / 4); for (; g < hi; g += 4) { RoomTrail t = { kind, W->at, 0, {0}, g }; memcpy(&t.old, rooms + g, 4); if (was) for (uint64_t i = g < lo ? lo : g; i < g + 4 && i < hi; i++) ((uint8_t *)&t.old)[i - g] = was[i - lo]; rtrail[nrtrail++] = t; } }
/* What a host call may write into the rooms, from byte lo to hi of them, at most one place for each argument. The cell of (host name) tells it by the places of the arguments: (list address size) where the call answers how many bytes it wrote there; (list address count unit) for count times unit bytes; an empty list where it writes nothing. With no such cell, or one that does not say this, it may be every byte of a room it is given an address in. */ typedef struct { uint64_t lo[6], hi[6], was; int n, lands; } Windows;
/* The room that holds byte off of the rooms, found by halving among the places where rooms begin. The list grows when it is asked; a room begins only where take makes it, which drops the places from there on. */
static uint64_t room_with(uint64_t off) { static uint64_t room_m; static uint8_t *of; if (of != rooms) room_n = 0, of = rooms; while (room_n && room_at[room_n-1] >= N(A_ROOMS)) room_n--; for (uint64_t at = room_n ? room_at[room_n-1] + roomlen(room_at[room_n-1]) : 0; at < N(A_ROOMS); at += roomlen(at)) { if (room_n == room_m && !(room_at = realloc(room_at, (room_m = 2 * room_m + 64) * 8))) die("rooms"); room_at[room_n++] = at; } uint64_t lo = 0, hi = room_n; while (hi - lo > 1) { uint64_t mid = (lo + hi) / 2; if (room_at[mid] <= off) lo = mid; else hi = mid; } return room_at[lo]; }
static int cell_told(H said, const int64_t *arg, uint32_t c, int64_t *p) { p[2] = 1; if (!said || !nd[said].comp || nd[said].bp != E(LIST) || nd[said].n > 3) return 0; if (!nd[said].n) return 1; if (nd[said].n < 2) return 0; for (uint32_t i = 0; i < nd[said].n; i++) if (!geti(KID(said, i), p + i)) return 0; for (int i = 0; i < 2; i++) if (p[i] < 1 || p[i] >= c || arg[7] >> (8 + p[i]) & 1) return 0; return p[0] != p[1] && p[2] > 0 && p[2] <= FB_PAGE ? (int)nd[said].n : 0; }
/* Before the call the bytes in its windows are kept in were. A call that answers how many it wrote writes them there instead, as many as it was asked for, so it costs what came and not what was asked. */
static void before_host(Windows *w, int64_t *call, const int64_t *arg, H said, uint32_t c) { uint64_t base = (uint64_t)(uintptr_t)rooms, all = N(A_ROOMS), size = 0, most; int64_t p[3]; int how = cell_told(said, arg, c, p); w->was = nwere; w->n = w->lands = 0;
  if (how > 1 && (uint64_t)arg[p[0]] - base < all) { uint64_t lo = (uint64_t)arg[p[0]] - base, n = (uint64_t)arg[p[1]]; most = n > READS ? READS + 1ull : n * (uint64_t)p[2]; w->lands = how == 2 && most <= READS && most <= all - lo; w->lo[0] = lo; w->hi[0] = most < all - lo ? lo + most : all; w->n = most > 0; size = most > all - lo ? all - lo : most; } for (int i = 0, k; !how && i < 6; i++) if ((uint64_t)arg[i] - base < all) { uint64_t at = room_with((uint64_t)arg[i] - base), lo = at + sizeof(Room), z = ((Room *)(rooms + at))->size; for (k = 0; k < w->n && w->lo[k] != lo; k++) {} if (k == w->n && (uint64_t)arg[i] - base - lo < z) { w->lo[w->n] = lo; w->hi[w->n++] = lo + z; size += z; } } if (!w->n) return; most = w->lands && size > 1 << 18 ? 1 << 18 : size; if (peeked + (w->lands ? 0 : size) + 8 * FX > READS || trail_full(nrtrail + most / 4 + 16)) { if (back) siglongjmp(*back, 1); } room(A_ROOM_TRAIL, nrtrail + most / 4 + 16);
  if (nwere + size > mwere && !(were = realloc(were, mwere = 2 * nwere + size + FB_PAGE))) die("effects"); if (w->lands) call[p[0]] = (int64_t)(intptr_t)(were + nwere); else for (int i = 0; i < w->n; nwere += w->hi[i] - w->lo[i], i++) memcpy(were + nwere, rooms + w->lo[i], w->hi[i] - w->lo[i]); }
/* After it, those that changed. Where more came than the trail can take, no byte is in the room yet: code hands back, and the walker finds them in the row. What the trail holds of these bytes since the last mark, from undo_lo to undo_hi, it need not hold twice. */
static void after_host(Windows *w, int64_t got) { uint64_t from = w->was; H v = W->v; nwere = w->was; for (int i = 0; i < w->n; i++) { uint64_t lo = w->lo[i], a = 0, b = w->hi[i] - lo; uint8_t *p = rooms + lo, *o = were + from; from += b;
    if (w->lands) b = got < 0 ? 0 : (uint64_t)got < b ? (uint64_t)got : b; else { while (b - a >= 1024 && !memcmp(p + a, o + a, 1024)) a += 1024; while (a < b && p[a] == o[a]) a++; while (b - a >= 1024 && !memcmp(p + b - 1024, o + b - 1024, 1024)) b -= 1024; while (b > a && p[b-1] == o[b-1]) b--; } if (a == b) continue;
    int64_t row[8] = { (int64_t)(lo + a), (int64_t)(b - a) }; int full = back && w->lands && lo < W->fresh && trail_full(nrtrail + (b - a) / 4 + 2); if (!full && (lo < W->fresh || within) && (within || lo + a < undo_lo || lo + b > undo_hi)) { trailed(E(HOST), lo + a, lo + b, w->lands ? NULL : o + a); undo_lo = lo + a; undo_hi = lo + b; } if (!w->lands) memmove(were + nwere, p + a, b - a); else if (!full) memcpy(p, o, b); if (back) completed(E(ROOM), row, (Ret){ (int64_t)nwere, 0 }); if (back) nwere += b - a, peeked += b - a + 8 * FX; if (full) siglongjmp(*back, 1); } W->v = v; }
static int passed(H leaf, const H *a, uint32_t c, int code) { int64_t arg[8] = {0}; uint64_t *e = fx + passing / 8; if (passing >= passend || (!code && e[0] != leaf)) return 0; passing += 8 * FX; if (e[0] != leaf || !given(a, c, arg, 6) || (arg[6] = (int64_t)(intptr_t)fb, memcmp(e + 1, arg, 64))) { fault(S_IRREVERSIBLE); if (!coding) passing = passend; return 1; } deliver((Ret){ (int64_t)e[9], (int64_t)e[10] }); for (; e += FX, passing < passend && e[0] == E(ROOM); passing += 8 * FX) { if (e[1] + e[2] > N(A_ROOMS)) { fault(S_IRREVERSIBLE); if (!coding) passing = passend; break; } if (coding || ncp) trailed(E(HOST), e[1], e[1] + e[2], NULL); memcpy(rooms + e[1], were + e[9], e[2]); } return 1; }
static void native_asked(const H *a, uint32_t c) {
  uint64_t at; H leaf = c ? entered(a[0], &at) : 0; int64_t arg[8] = {0}; void *fn = leaf && local_code(leaf) ? birth(leaf) : NULL;
  if (!fn && code_target(leaf) && !local_code(leaf) && !bound(nd[leaf].bp, 0, ~0ull)) { nothing_as(S_NO_NATIVE); return; } if (!fn || !given(a + 1, c - 1, arg, 6)) { fault(S_KIND); return; } if (passed(a[0], a + 1, c - 1, 1)) return; if (unkept && back) siglongjmp(*back, 1);
  arg[6] = (int64_t)(intptr_t)fb; Windows w = {0}; if (back) room(A_EFFECTS, N(A_EFFECTS) + 8 * 8 * FX), before_host(&w, arg, arg, 0, 7);   /* what it does to rooms is found after it */ uint32_t from = (uint32_t)nrtrail; uint64_t rows = N(A_EFFECTS), raw = nwere; int outer = within; within |= back != NULL; Ret r = called((uint8_t *)fn + at, arg, 0, 0); within = outer; if (declined(r)) missed(0, a[0], arg[7], r); if (!back) { deliver(r); return; } rows_back(rows, raw); completed(a[0], arg, r); H v = W->v; uint32_t to = (uint32_t)nrtrail, runs = to, last = 0; after_host(&w, 0);
  /* What the leaf stored itself, or had the host write, is on the trail: each run of words is a row too, and what its windows said goes below it, since that is older. */ for (uint32_t i = from, n; i < to; i += n) { if (rtrail[i].bp != E(HOST)) i += 2; for (n = 1; i + n < to && rtrail[i+n].at == rtrail[i+n-1].at + 4; n++) {} if (runs < to && rtrail[runs].at == rtrail[i].at && n == last) continue; runs = i; last = n; int64_t row[8] = { (int64_t)rtrail[i].at, 4 * (int64_t)n }; if (nwere + 4 * n > mwere && !(were = realloc(were, mwere = 2 * nwere + 4 * n + FB_PAGE))) die("effects"); memcpy(were + nwere, rooms + rtrail[i].at, 4 * n); room(A_EFFECTS, N(A_EFFECTS) + 8 * FX); completed(E(ROOM), row, (Ret){ (int64_t)nwere, 0 }); nwere += 4 * n; peeked += 4 * n + 8 * FX; } uint32_t more = (uint32_t)nrtrail - to; RoomTrail *t = more && to > from ? malloc(more * sizeof *t) : NULL; if (t) { memcpy(t, rtrail + to, more * sizeof *t); memmove(rtrail + from + more, rtrail + from, (to - from) * sizeof *t); memcpy(rtrail + from, t, more * sizeof *t); free(t); } W->v = v; }
/* What the walker runs a recipe on when binding b of it is applied under lim from activation from. */
static uint64_t sees_of(uint32_t b, uint64_t lim, uint32_t from) {
  return b > OUT ? (lim & PM) | (uint64_t)out[b-OUT-1].sees << FB_OUTSIDE_SHIFT                         /* bound from outside, it acts from there */
                 : (lim & OMOST << FB_OUTSIDE_SHIFT) | bd[b-1].sees | (act[from].lim & OWN);  /* the program's own acts as its user does */
}
/* On a resumed decline an immediate all can gather afresh: a late recover may replace earlier answers. Other callers already used them. */
static void again_in(uint64_t at) {
  unsuspended(at + 1); Suspended s; memcpy(&s, susp + at, sizeof s); N(A_SUSPENDED) = at; resuming = at; fb->me.pending = s.pend;   /* those above it are of choices the fail passed */
  if (s.preserve) { if (s.jcow && s.jpark) memcpy(noted, s.jpark, (size_t)s.kept * sizeof(uint32_t)); nnoted = s.kept; s.jcow = 0; s.gap = 0; W->fresh = UINT32_MAX; memcpy(susp + at, &s, sizeof s); }   /* the snapshot returns once, not on every answer */
  Suspended as = s, *outer = who; as.given++;
  uint64_t off; H leaf = entered(s.leaf, &off); void *fn = leaf ? birth(leaf) : NULL;
  if (!fn) die("a suspended function is no longer code");
  /* On re-entry a chain checks its old stack interval before restoring it once. A flat frame restores its own arguments. */
  int64_t args[LEAF_ARGS + 2] = { s.pc, 0, (int64_t)s.words * 8 }; args[7] = s.told | (1ULL << (8 + LEAF_ARGS));
  if (s.words) memcpy(args + 1, susp + at + ((sizeof s + 7) & ~7ull), 8);
  int froze = code_frozen; code_frozen = 1;
  who = &as; Status got = landed((uint8_t *)fn + off, args, leaf, (int)s.own, 0); who = outer; code_frozen = froze;
  if (got != S_DECLINED) { if (got != S_FAULT) W->mode = got == S_NO_PATH ? M_FAILED : M_RET; return; }
  if (!s.impl) { fault(S_DECLINED); return; }    /* code asked for as it is has no recipe: a nothing after its answers would end them as all there are */
  s.began.out = nout; restood(&s.began); uint32_t w = s.began.trail, i;   /* the holds on the cells' trail since then are put back; what no fail undoes stays on it */
  for (i = ntrail; i-- > w; ) if (trail[i].bp == E(TRAIL)) held[trail[i].key] = trail[i].old;
  for (i = w; i < ntrail; i++) if (trail[i].bp != E(TRAIL)) trail[w++] = trail[i];
  ntrail = w;   /* what the function did before its answers is done again by the walker */
  B(s.b)->fell++; B(s.b)->skip = B(s.b)->delay; if (W->k && fr[W->k].t == F_ALL && !fr[W->k].i) ncoll = s.gathered;   /* a count keeps no answers to take back: the walker passes those counted */
  else { uint32_t i = ncp; choice(W->at, CHOICE_PASS, s.given + 1, 0, W->env);
    W->k = push(F_ASIDE, 0, i, W->env, W->cut, 0, W->k, ASIDE_PASS); }
  W->env = enter(s.impl, s.a, s.argn, s.sees | COOL, s.up, s.cut, s.b); act[W->env].since = s.since; W->cut = ncp; W->x = KID(s.impl, 0); W->mode = M_EVAL;
}
static H cell_of(uint64_t w, H e) { Status why; H k = mk(1, catalogue(w), &e, 1, &why); return k ? in_cell(k) : 0; }   /* (held (join w (tuple e))) */
/* Generated internal calls share this decision. Outside replacement closes the unit gate at bind time. */
static int unit_ready(Binding *b, uint64_t sees) {
  if (choosing) { uint64_t offset; H leaf = entered(b->fast, &offset); if (!leaf || !nd[leaf].trusted) return 0; }
  if (unit_watch < 0) { unit_watch = 0;
    for (uint32_t j = 0; j < nout; j++) { H e = out[j].entry; long long n = catn(e);
      if (e && ((n >= 0 && n < SEEDED) || (USED(A_BOUND_BY_NODE, e) && bykey[e] & PM && bd[(bykey[e] & PM) - 1].impl != out[j].impl))) unit_watch = 1; for (uint32_t i = e && !unit_watch && USED(A_BOUND_BY_NODE, e) ? bykey[e] & PM : 0; i; i = bd[i-1].prev) if (bd[i-1].over && bd[i-1].impl != out[j].impl) unit_watch = 1; } }   /* one file read inside and outside binds the same, and so must each older binding that code may hold */
  if (!unit_watch && b->skip) { b->skip--; return 0; }   /* Only eligible calls spend a pause. */
  return !unit_watch && (sees & PM) >= crossed[0] && (sees >> FB_OUTSIDE_SHIFT & OMOST) >= crossed[1];
}
/* Give a step the node and activation, other code the values. Zero leaves the call to the next binding. */
static int apply(uint32_t b, uint64_t lim, const H *a, uint32_t c, uint32_t from, H node) {
  H impl = B(b)->impl; if (!nd[B(b)->by].trusted) stray(from);   /* a row bound by a node no writer's file holds */
  if (!nd[impl].comp && !code_target(impl)) {       /* another kind of implementation: what its blueprint */
    uint32_t r = bound(nd[impl].bp, 0, lim = under(b, lim));       /* is bound to runs it, given the leaf and the values */
    if (!r || !nd[B(r)->impl].comp) { fault(S_KIND); return 1; }
    H *t = in_hand((uint64_t)c + 1); t[0] = impl; if (c) memcpy(t + 1, a, sizeof(H) * c); a = t; c++; b = r; impl = B(r)->impl;
  }
  uint64_t sees = sees_of(b, lim, from), cool = node ? 0 : act[from].lim & COOL; B(b)->uses += !quiet();
  if (quiet() && cell_of(OBSERVES, B(b)->entry)) { touch(A_CELLS, catalogue(OBSERVES)); held[catalogue(OBSERVES)] = E(YES); }   /* the handed call read the machine: (held observes) */
  if (nd[impl].comp && !node && B(b)->fast && !(cool && B(b)->fell) && passing >= passend && !quiet() && unit_ready(B(b), sees)) {   /* a faster form is tried first, not in the fence's walk nor while a walk passes rows of effects (code reads in place, past its row): beneath one */
    uint32_t since = since_for(impl, from); Suspended as = {0};
    if (c <= sizeof as.a / sizeof *as.a) { as = (Suspended){ .impl = impl, .b = b, .argn = c, .sees = sees | cool, .up = act[from].up, .cut = act[from].cut, .since = since, .freed = freed }; if (c) memcpy(as.a, a, sizeof(H) * c); }
    H h = hand_e ? in_cell(hand_e) : 0, own = nd[h].comp && nd[h].n == 2 ? KID(h, 0) : 0, compare = nd[own].comp && nd[own].bp == E(BINDING) && nd[own].n == 3 ? KID(own, 1) : 0; int64_t most;   /* hands: a binding as (bound e) gives it and how many answers by code per binding (node 0 is a record of none) */
    trying = is_recipe(compare) && geti(KID(h, 1), &most) && B(b)->ran < most && !cell_of(OBSERVES, B(b)->entry); tried = 0;
    for (uint32_t j = 0; trying && j < c; j++) trying = a[j] != 0;   /* A comparison closure cannot capture nothing. Keep the native answer in that case. */
    H image = B(b)->fast, ticket = trying && nd[h].bp == hand_e ? hand_e : 0; uint64_t in = fb->me.coded; Status result = execute_code(image, a, c, 0, from, since != UINT32_MAX, &as, 0); B(b)->coded += fb->me.coded - in;   /* that declined, only if its own never has; the clock's time in its code, at the outermost call */
    if (result == S_OK || result == S_NO_PATH || result == S_FAULT) { B(b)->ran += !quiet(); if (result != S_FAULT) W->mode = result == S_OK ? M_RET : M_FAILED; return 1; }
    Status why; H *p = in_hand((uint64_t)c + 4); p[0] = impl; if (c) memcpy(p + 1, a, sizeof(H) * c);   /* the call is handed to the recipe hands holds, given the entry, */
    H t = tried ? mk(1, E(CLOSED), p, c + 1, &why) : 0;   /* what code answered and the recipe closed over the values: the recipe is entered below as the binding's own */
    if (t) { B(b)->ran++; W->hand = W->k = push(F_ASIDE, t, b, from, W->cut, W->reason, W->k, ASIDE_COMPARE);
      p[0] = B(b)->entry; p[1] = tried; p[2] = t; p[3] = tried_more ? image : E(NO); if (ticket) p[3] = mk(1, ticket, (H[]){ image, p[3] }, 2, &why); a = p; c = 4; impl = compare;
      uint32_t by = bound(KID(own, 0), 0, ~0ull); while (by && B(by)->impl != impl) by = bound(KID(own, 0), 0, under(by, ~0ull)); if (by) sees = sees_of(by, ~0ull, from); }   /* it compares in its own view: what the program names after it shapes no comparison */
    else { B(b)->fell += !quiet(); B(b)->skip = B(b)->delay; if (result == S_DECLINED || (result == S_NO_NATIVE && local_code(B(b)->fast))) cool = COOL; }   /* declined: the walker runs it */
  }
  if (nd[impl].comp) {
    uint32_t up = node ? from : act[from].up, cut = node ? W->cut : act[from].cut;      /* given answers, it has no user */
    if (!node) last(up);                                                                /* of its own: its caller's */
    if (!nd[impl].trusted) stray(from);              /* a recipe no writer's file holds */
    W->env = enter(impl, a, c, sees | cool, up, cut, b); act[W->env].since = since_for(impl, from); if (!node || !is_lazy(impl)) W->cut = ncp;
    W->x = KID(impl, 0); W->mode = M_EVAL; return 1;
  }
  uint64_t base = node && B(b)->entry == E(STEP) ? sees + 1 : 0;
  Status got = execute_code(impl, a, c, node, from, 1, NULL, base);
  if (base && got == S_OK && W->one) { W->x = node; W->mode = M_EVAL; return 1; }   /* still evaluating this node, now beneath the step */
  if (got != S_OK && got != S_NO_PATH && got != S_FAULT) { if (base) B(b)->fell += !quiet(); return 0; }
  if (base) B(b)->ran += !quiet();
  if (got != S_FAULT) W->mode = got == S_OK ? M_RET : M_FAILED; return 1;
}
/* region/rest.ck checks ownership. Local code is content keyed and trimmed. Shared compiler slots rotate in form/once.ck. */
static char kept_code[3][PATH_MAX];   /* local code, shared code, images */
static int kept_file(const char *in, char *out) {      /* 0 not a kept name; 1 the file it names; -1 a kept name that names none here */
  const char *at = !strncmp(in, "ck:kept/", 8) ? kept_code[0] : !strncmp(in, "ck:once/", 8) ? kept_code[1] : NULL;
  return !at ? 0 : *at && in[8] && in[8] != '.' && !strchr(in + 8, '/') && snprintf(out, PATH_MAX, "%s/%s", at, in + 8) < PATH_MAX ? 1 : -1;
}
/* Entries 64 to 71: a node taken apart, a node built from parts, and an entry bound. A build
 * the encoding refuses answers nothing, and the reason is the refusal's word. */
static const uint8_t takes[DIV - BLUEPRINT][2] = { {1, 1}, {1, 1}, {2, 3}, {2, 2}, {1, 1}, [PACK - BLUEPRINT ... LAZY - BLUEPRINT] = {2, 2},
  {1, 1}, {1, 1}, {1, 2}, {1, 4}, {0, 0}, {1, 1}, {1, 1} };   /* the fewest and most parts of blueprint, count, child, byte, leaf; pack to lazy; read, print, id, file, clock, step, outcome */
static void parts(long long op, const H *a, uint32_t c, int own) {
  Status why = S_OK; int64_t k = 0; H x = a[0], l = c >= 2 ? a[1] : 0;
  if (c < takes[op - BLUEPRINT][0] || c > takes[op - BLUEPRINT][1]) { fault(S_ARITY); return; }
  int64_t within = 0;                    /* (file path request seconds): the peer answers within seconds, or has not answered */
  if (op == FILE_OP && c == 4 && (a[3] != E(YES) || a[2] == E(STORE))) { fault(S_KIND); return; }
  if (op == FILE_OP && c >= 3 && a[2] != E(STORE) && (!geti(a[2], &within) || within <= 0)) { fault(S_KIND); return; }
  if (op == FILE_OP && c == 3 && !within) {        /* (file path content store): content written whole to the file at path, by a name of its own then renamed */
    if (!x || !l || nd[x].comp || nd[l].comp) { fault(S_KIND); return; }
    uint64_t m = ntext; char *s = cstr(talloc((size_t)nd[x].n + 1), x);
    char kp[PATH_MAX]; int kept = kept_file(s, kp); int64_t put = -1;   /* the kept code: no read of the start. Empty content removes the file (probe cleanup). */
    if (kept > 0 && nd[l].n == 0) put = unlink(kp) == 0 || errno == ENOENT ? 0 : -1;
    else if (kept >= 0) put = host.file_write(kept ? kp : s, bytes + nd[l].off, nd[l].n);
    if (!kept && strcmp(s, "/dev/stderr")) read_seen(0, 0, 0, 0, 0); else if (kept > 0 && put > 0) { int o = s[3] == 'o'; written_cache(kept_code[o]); code_written |= choosing; } ntext = m;
    if (put < 0) { nothing_as(S_NO_FILE); } else W->v = E(YES);
    return;
  }
  if (c == 3 && op == CHILD) {             /* a field: child k of a record whose blueprint is s; a record of another */
    H s = a[2], r[3]; uint32_t n = 1;     /* shape, a leaf, k outside it or a part that is nothing fault as */
    int shaped = x && s && nd[x].bp == s; /* nums/access.ck says, the parts that are nothing left out */
    if (shaped && nd[x].comp && l) { if (!geti(l, &k)) { fault(S_KIND); return; } if (k >= 0 && (uint64_t)k < nd[x].n) { W->v = KID(x, k); return; } }
    r[0] = catalogue(shaped ? E_MEMBER_INDEX : E_MEMBER_SHAPE);
    if (s) r[n++] = s;
    if (shaped ? l : x && nd[x].bp) r[n++] = shaped ? l : nd[x].bp;
    W->reason = mk(1, E(LIST), r, n, &why); W->mode = M_FAULT; return;
  }
  if (!x || (c >= 2 && !l)) { nothing_as(S_NOTHING_IN); return; }
  if (op == PRINT) { fault(S_UNBOUND); return; }        /* the canonical print is form/print.ck's */
  if (op == ID && c == 2 && l == E(FILE_OP)) {   /* A path, or an open file with a prefix hashed as zeros. The caller owns the descriptor. */
    int64_t fd = -1, prefix = 0; uint64_t m = ntext; uint8_t d[32]; char *s = NULL;
    if (x == E(HOST_TARGET)) { s = (char *)running_file; fd = open(s, O_RDONLY); }
    else if (!nd[x].comp) { s = cstr(talloc((size_t)nd[x].n + 1), x); fd = tree_open(s); read_noted((int)fd, s); }
    else if (nd[x].bp != E(LIST) || nd[x].n != 2 || !geti(KID(x, 0), &fd) || fd < 0 || fd > INT_MAX || !geti(KID(x, 1), &prefix) || prefix < 0) { fault(S_KIND); return; }
    int ok = sha256_file((int)fd, s != NULL, (uint64_t)prefix, d, x == E(HOST_TARGET) ? running_stamp : NULL); fb->me.taken += reading && (!ok || x != E(HOST_TARGET)); if (s && fd >= 0) close((int)fd); ntext = m;
    if (ok) W->v = mk(0, E(BYTES), d, 32, &why); else { nothing_as(S_NO_FILE); }
    return; }
  if (op == ID && c == 2) {               /* (id x bytes): the digest of a leaf's own bytes, by the leaf in the cell of id */
    if (l != E(BYTES) || nd[x].comp) { fault(S_KIND); return; }
    uint8_t d[32]; digest(bytes + nd[x].off, (size_t)nd[x].n, d, -1, 0); W->v = mk(0, E(BYTES), d, 32, &why); return; }
  if (op == ID) { W->v = mk(0, E(BYTES), idof(x), 32, &why); return; }
  if (op == FILE_OP && c == 2 && nd[l].comp) {   /* (file path (list at n)): n bytes of the file from at, fewer past its end; a start that reads one is not saved */
    int64_t at = 0, n = 0; uint64_t says[5];
    if (nd[x].comp || nd[l].bp != E(LIST) || nd[l].n != 2 || !geti(KID(l, 0), &at) || !geti(KID(l, 1), &n) || at < 0 || n < 0) { fault(S_KIND); return; }
    uint64_t m = ntext; char *s = cstr(talloc((size_t)nd[x].n + 1), x); struct stat st;
    static char open_path[PATH_MAX]; static uint64_t open_file[2];   /* the piece reader keeps a file open while pieces of it are read */
    int inherited = tree_fd(s);
    int64_t got = (inherited >= 0 ? fstat(inherited, &st) : stat(s, &st)) || S_ISDIR(st.st_mode) ? -1 : 0;
    uint64_t size = got < 0 ? 0 : S_ISREG(st.st_mode) ? (uint64_t)st.st_size : (uint64_t)at + (uint64_t)n, want = (uint64_t)at >= size ? 0 : size - (uint64_t)at < (uint64_t)n ? size - (uint64_t)at : (uint64_t)n;
    if (want > byte_limit(A_TEXT) - ntext - 16) { ntext = m; area_full(A_TEXT); }
    room(A_TEXT, ntext + want + 16);
    for (int tries = 0; want && got >= 0 && tries < 2; tries++) {   /* another reader may have closed it or opened its own */
      int stream = !S_ISREG(st.st_mode), fresh = tries || stream || strcmp(open_path, s) || open_file[0] != (uint64_t)st.st_dev || open_file[1] != (uint64_t)st.st_ino;
      open_path[0] = 0;
      if (fresh && at && host.file_piece(s, 0, text + ntext, 0, says) < 0) { got = -1; break; }   /* the piece reader opens a file at its start */
      got = host.file_piece(s, (uint64_t)at, text + ntext, want, says);
      if (got >= 0 && (stream || (says[0] == (uint64_t)st.st_dev && says[1] == (uint64_t)st.st_ino))) {   /* a stream was just opened by its path */
        if ((uint64_t)at + (uint64_t)got < says[2]) { snprintf(open_path, sizeof open_path, "%s", s); open_file[0] = says[0]; open_file[1] = says[1]; }
        break; }                                                     /* a piece that reaches the end has closed it */
      got = tries ? -1 : 0; }
    read_seen(0, 0, 0, 0, 0);
    if (got < 0) { nothing_as(S_NO_FILE); } else W->v = mk(0, E(BYTES), text + ntext, (uint64_t)got, &why);
    ntext = m; return;
  }
  if (op == READ || op == FILE_OP) {       /* a leaf's bytes as stored nodes to read, or as the path of a file; (file path request) is a local peer's answer, read as a file is: a fail does not unsend it */
    if (nd[x].comp || (c >= 2 && (op == READ || nd[l].comp))) { fault(S_KIND); return; }
    uint64_t m = ntext; int kept; char *s = cstr(talloc((size_t)nd[x].n + 1), x), kp_[PATH_MAX];
    if (op == READ) { int vouching = 0; for (int i = 0; i < nvouched && !vouching; i++) vouching = nd[x].n == vsize[i] && !memcmp(idof(x), vouched[i], 32);
      if (!(W->v = read_nodes((uint8_t *)s, nd[x].n, &why, vouching))) { W->reason = notice(why); } if (!vouching) untrusted(x); }
    else if (c == 1 && (kept = kept_file(s, kp_))) {   /* kept code is no read of the start */
      struct stat st; int64_t got = -1;
      if (kept > 0 && !stat(kp_, &st) && S_ISREG(st.st_mode) && st.st_size > 0 && (uint64_t)st.st_size + 16 <= byte_limit(A_TEXT) - ntext) {
        room(A_TEXT, ntext + st.st_size + 16); if (host.file_kept(kp_, text + ntext, st.st_size)) got = st.st_size; }
      if (got < 0) { nothing_as(S_NO_FILE); } else W->v = mk(0, E(BYTES), text + ntext, (uint64_t)got, &why); }
    else { int a = c < 2 ? A_LEAF_BYTES : A_TEXT; int64_t got = c >= 2 ? read_text(a, s, bytes + nd[l].off, nd[l].n, within, c == 4) : read_text(a, s, 0, 0, 0, 0);   /* a file read whole by a process alone lies */
      if (got == -2) area_full(shared && a == A_LEAF_BYTES ? SA(LANED[a] - 1) : a);                                                                                                                         /* where its leaf takes it: once, not twice */
      if (got < 0) { nothing_as(got == -3 ? S_NO_ANSWER : S_NO_FILE); read_seen(0, 0, 0, 0, 0); } else { room(a, N(a) + (uint64_t)got); W->v = mk(0, E(BYTES), (a == A_TEXT ? text : bytes) + N(a), (uint64_t)got, &why); int once = c >= 2 || !strncmp(s, "/dev/", 5); read_seen(0, 0, 0, once ? 0 : x, once ? 0 : W->v); if (c < 2) stranger(s, W->v); } }   /* a stream or a peer's answer is no image's */
    ntext = m; return;
  }
  if (op == BIND) {                       /* x: an entry that is not data, or a composite such as a recipe or an */
    long long e = catn(x);                /* instance of one; l: a recipe, a lazy or a leaf */
    if ((e >= 0 && is_data(e)) || (e < 0 && !nd[x].comp) || (nd[l].comp && !is_recipe(l) && !is_lazy(l))) { fault(S_KIND); return; }
    touch(A_BOUND_BY_NODE, x);
    if (!own) { room(A_OUTSIDE, (uint64_t)nout + 1);   /* bound from outside the run: seen at every limit, and no fail undoes it */
      out[nout] = (Binding){ .bp = E(BINDING), .by = W->at, .entry = x, .impl = l, .prev = bykey[x] / (PM + 1), .sees = nout }; nout++; if (out[nout-1].prev) code_over(out[nout-1].prev + OUT, out[out[nout-1].prev - 1].over); freed += e >= 0 && e < SEEDED; for (uint32_t i = bykey[x] & PM; i; i = bd[i-1].prev) freed += bd[i-1].over != 0; if ((e >= 0 && e < SEEDED) || (bykey[x] & PM)) unit_watch = -1; outward(OUTER, nout - 1, UINT32_MAX); bykey[x] = (bykey[x] & PM) | nout * (PM + 1); W->v = E(YES); return; }
    room(A_BINDINGS, (uint64_t)nbind + 1);
    bd[nbind] = (Binding){ .bp = E(BINDING), .by = W->at, .entry = x, .impl = l, .prev = bykey[x] & PM, .sees = nbind }; bykey[x] = (bykey[x] & ~PM) | ++nbind; if (nout) code_over(nbind + 1, bd[nbind-1].prev ? bd[bd[nbind-1].prev - 1].over : e >= 0 && e < SEEDED); if (bykey[x] > PM) unit_watch = -1; outward(OWNED, nbind - 1, UINT32_MAX); W->v = E(YES); return;
  }
  if (op == BLUEPRINT) { if (!(W->v = nd[x].bp)) W->reason = notice(S_ROOT); return; }
  if (op == COUNT) { W->v = mki(nd[x].n); return; }
  if (op == LEAF) { W->v = truth(!nd[x].comp); return; }
  if (op == CHILD || op == BYTE) {
    if (nd[x].comp != (op == CHILD) || !geti(l, &k)) { fault(S_KIND); return; }
    if (k < 0 || (uint64_t)k >= nd[x].n) { nothing_as(S_RANGE); return; }
    W->v = op == CHILD ? KID(x, k) : mki(bytes[nd[x].off + k]); return;
  }
  if (!nd[l].comp || nd[l].bp != E(LIST)) { fault(S_KIND); return; }
  uint64_t n = nd[l].n;
  if (op == JOIN) W->v = mk(1, x, kids + nd[l].off, n, &why);
  else {
    uint64_t m = 0;                 /* an element is a number, one byte, or a leaf that is no number, all of its bytes */
    for (uint64_t i = 0; i < n; i++) {
      H e = KID(l, i); int number = geti(e, &k);
      if (!number && (nd[e].comp || nd[e].bp == E(INT))) { fault(S_KIND); return; }
      if (number && (k < 0 || k > 255)) { nothing_as(S_RANGE); return; }
      uint64_t w = number ? 1 : nd[e].n;
      room(A_GATHERING_BYTES, ntb + m + w);
      if (number) tb[ntb + m] = (uint8_t)k; else memcpy(tb + ntb + m, bytes + nd[e].off, w);
      m += w;
    }
    W->v = mk(0, x, tb + ntb, m, &why);
  }
  if (!W->v) W->reason = notice(why);
}
/* The operations on values alone, the values in hand. env is the activation they are done in, and
 * node the node that asked, for a range. */
/* w bytes at o in area a of the region, or past the areas its head (A_COUNT + S_COUNT) and the substrate's head, within
 * what the area holds at its peak or its count; far: a substrate's bytes, which another member reads and writes, so they are read
 * whole after what made them (acquire), written after what they make reachable (release) and swapped in one step. */
static uint8_t *spot(int64_t a, int64_t o, int64_t w, int *far, int live) {   /* live: a read, which stops at the count of an area of the process's own: past it was given back */
  uint64_t base, top; int s = a >= A_COUNT;
  if ((w != 1 && w != 2 && w != 4 && w != 8) || a < 0 || a > A_COUNT + S_COUNT + 1 || a == A_STACK || o < 0) return NULL;
  if (a >= A_COUNT + S_COUNT) { s = a > A_COUNT + S_COUNT; base = s ? fb->me.share : 0; top = s ? sizeof(Substrate) : sizeof(Head); }
  else { const Area *r = AR(a); base = r->off + (s ? fb->me.share : 0); top = (r->peak > r->n && (s || (!LANED[a] && !live)) ? r->peak : r->n) * r->size; }   /* a substrate made in form may count its records in n alone; past a lane's count is code's */
  if ((uint64_t)o + (uint64_t)w > top || (uint64_t)o % (uint64_t)w) return NULL;
  *far = s; return (uint8_t *)fb + base + (uint64_t)o;
}
static uint64_t word_load(const uint8_t *p, int64_t w, int far) {
  if (far) return w == 1 ? LD(*(const uint8_t *)p) : w == 2 ? LD(*(const uint16_t *)p) : w == 4 ? LD(*(const uint32_t *)p) : LD(*(const uint64_t *)p);
  uint64_t u = 0; memcpy(&u, p, (size_t)w); return u;   /* both targets are little-endian */
}
static void word_store(uint8_t *p, int64_t w, int far, uint64_t v) {
  if (!far) { memcpy(p, &v, (size_t)w); return; }
  if (w == 1) ST(*(uint8_t *)p, (uint8_t)v); else if (w == 2) ST(*(uint16_t *)p, (uint16_t)v); else if (w == 4) ST(*(uint32_t *)p, (uint32_t)v); else ST(*(uint64_t *)p, v);
}
static uint64_t word_cas(uint8_t *p, int64_t w, uint64_t old, uint64_t v) {   /* what was there; it is v now when that was old */
#define SWAPPED(T) { T e = (T)old; CAS(*(T *)p, &e, (T)v); return e; }
  if (w == 1) SWAPPED(uint8_t) else if (w == 2) SWAPPED(uint16_t) else if (w == 4) SWAPPED(uint32_t) else SWAPPED(uint64_t)
}
static const uint8_t parts_of[HAS_TARGET + 1][2] = { [QUOTE] = {1, 1}, [ALL] = {1, 1}, [NEED] = {1, 1}, [LAYER] = {1, 1}, [OUTSIDE] = {1, 1}, [FAIL] = {0, 1}, [CUT] = {0, 1}, [OUTCOME] = {0, 3}, [FAULT] = {1, 1}, [ENCODE] = {1, 1}, [DECODE] = {1, 1},
  [NOTHING] = {1, 1}, [UNBIND] = {1, 1}, [AT] = {1, 1}, [PEEK] = {2, 2}, [HELD] = {1, 1}, [NOTE] = {2, 2}, [HOLD] = {2, 2}, [HANDLE] = {1, 1}, [FAST] = {1, 2}, [BOUND] = {1, 2}, [HAS_TARGET] = {1, 1} };   /* the fewest and most parts an operation takes, where they are a row */
static int misfit(long long op, uint32_t c) { return (uint64_t)op <= HAS_TARGET && parts_of[op][1] && (c < parts_of[op][0] || c > parts_of[op][1]); }
static void base(long long op, H *a, uint32_t c, uint32_t env, H node) {
  if (misfit(op, c)) { fault(S_ARITY); return; }
  Status why; int64_t m, n, r = 0; if (op >= ADD && op <= LT) goto binary;
  if (op == CLOCK || op == HOST_TARGET) { if (c) fault(S_ARITY); else if (op == HOST_TARGET) W->v = catalogue(HOST_ABI ? HOST_ABI : NO); else { fb->me.taken += reading; if (passed(E(CLOCK), a, 0, 0)) return; int64_t now = host.clock(0), saved[8] = {0}; clocked += coding != 0; if (back && !unkept && (peeked += 8 * FX) <= READS) { reserve_effect(a, 0, saved); completed(E(CLOCK), saved, (Ret){ now, 0 }); } else { unkept |= back != NULL; W->v = mki(now); } } return; }
  if (op >= BLUEPRINT && op < DIV) { parts(op, a, c, !!(act[env].lim & OWN)); if (op == PACK && W->v) nd[W->v].trusted |= W->at == E(PACK) || (code_target(W->v) && vouches(node, env)); return; }
  if (op == HOLD || op == HELD || op == NOTE) {   /* a cell is any node; what it holds is a node. While a choice is */
    H key = a[0];                     /* open, what it held before goes on the trail, and a fail puts it back */
    if (!key || (op != HELD && !a[1])) { nothing_as(S_NOTHING_IN); return; }
    if (op == HELD) { if (!(W->v = in_cell(key))) W->reason = notice(S_EMPTY); else read_cell(key, env); return; }
    touch(A_CELLS, key); wrote(key, env, node ? nd[node].trusted : making);
    if (op == NOTE) kept(E(NOTE), key, a[1]);      /* a note is what was seen of a run, not part of it: no fail undoes it */
    else if (ncp) kept(E(TRAIL), key, held[key]); else ntrail = 0;
    W->v = held[key] = a[1]; return;
  }
  if (op == HAS_TARGET) { long long target = catn(a[0]); W->v = truth(target > 0 && (uint64_t)target == HOST_ABI); return; }
  if (op == CLOSE) {                  /* a recipe and values: the recipe closed over them, a node that can be called */
    if (!recipe_of(a[0])) { fault(S_NOT_A_RECIPE); return; }
    for (uint32_t j = 1; j < c; j++) if (!a[j]) a[0] = 0;
    if (!a[0]) { nothing_as(S_NOTHING_IN); return; }
    W->v = mk(1, E(CLOSED), a, c, &why); return;
  }
  if (op == FAULT) {                  /* the program's own fault: its reason is whatever node it gives */
    W->reason = a[0] ? a[0] : notice(S_NOTHING_IN); W->mode = M_FAULT; return;
  }
  if ((op >= TAKE && op <= STORE) || op == CAS) {   /* a room: bytes in the region under a blueprint, read and changed in place. While */
    int64_t o = 0, w = 0, v = 0, old = 0, ar = 0; uint64_t at = 0, found = 0; Room *h; uint8_t *p; int far = 0;   /* a choice is open a */
    uint32_t want = op == CAS ? 5 : (uint32_t)(op - TAKE + 2), j;   /* store puts what it changes on the room trail, and a fail puts it back */
    if (c != want) { fault(S_ARITY); return; }
    for (j = 0; j < c; j++) if (!a[j]) { nothing_as(S_NOTHING_IN); return; }
    if (!geti(a[1], &o) || (op != TAKE && !geti(a[2], &w)) || (op == STORE && !geti(a[3], &v)) || (op == CAS && (!geti(a[3], &old) || !geti(a[4], &v)))) { fault(S_KIND); return; }
    if (op == TAKE) {
      if (o < 0) { nothing_as(S_RANGE); return; }
      at = N(A_ROOMS); uint64_t len = sizeof(Room) + (((uint64_t)o + 7) & ~7ull); room(A_ROOMS, at + len);
      while (room_n && room_at[room_n-1] >= at) room_n--; memset(rooms + at, 0, len); *(Room *)(rooms + at) = (Room){ a[0], W->at, 0, {0}, (uint64_t)o }; outward(STANDING, at, UINT32_MAX); N(A_ROOMS) = at + len;
      W->v = mk(0, E(ROOM), &at, 8, &why); return;   /* its place, as the region's words lie: little-endian */
    }
    uint64_t mask = w == 8 ? ~0ull : (1ull << (8 * w)) - 1;
    if (geti(a[0], &ar)) {   /* an area of the region by its number, past them the head and the substrate's */
      if (!(p = spot(ar, o, w, &far, op == LOAD)) || (op != LOAD && ar >= A_COUNT + S_COUNT)) { nothing_as(S_RANGE); return; }   /* the heads, which place the areas, are only read; */
      if (reading && (op != LOAD || !as_saved((uint64_t)(p - (uint8_t *)fb), (uint64_t)w))) fb->me.taken++;   /* an area's bytes are written as they are, given back by their counts, not the trail */
      if (op == LOAD) { W->v = mki((int64_t)word_load(p, w, far)); return; }
      if (op == STORE) { int64_t saved[8] = {0}; if (ar == A_ROOMS && passed(E(STORE), a, c, 0)) return;
        if (back) reserve_effect(a, c, saved);
        word_store(p, w, far, (uint64_t)v); if (back) completed(E(STORE), saved, (Ret){v, 0}); else W->v = a[3]; return; }
      W->v = mki((int64_t)word_cas(p, w, (uint64_t)old & mask, (uint64_t)v & mask)); return;
    }
    if (nd[a[0]].comp || nd[a[0]].bp != E(ROOM) || nd[a[0]].n != 8) { fault(S_KIND); return; }
    memcpy(&at, bytes + nd[a[0]].off, 8); h = (Room *)(rooms + at);
    if (at % 8 || at + sizeof(Room) > N(A_ROOMS) || (w != 1 && w != 2 && w != 4 && w != 8) || o < 0 || (uint64_t)o + (uint64_t)w > h->size) {
      nothing_as(S_RANGE); return; }
    p = rooms + at + sizeof(Room) + o; found = word_load(p, w, 0);
    if (op == LOAD) { W->v = mki((int64_t)found); return; }
    if (op == CAS && found != ((uint64_t)old & mask)) { W->v = mki((int64_t)found); return; }
    if (!ncp && !coding) nrtrail = 0;
    else if (!coding || within || at < W->fresh) {  /* the bytes it changes, and the room's writer and count; in code always, so a decline */
      if (coding && trail_full(nrtrail + (uint64_t)w / 4 + 4)) { nothing_as(S_FULL); return; }   /* code declines and the walker writes */
      trailed(E(ROOM_TRAIL), at + offsetof(Room, by), at + offsetof(Room, by) + 8, NULL); trailed(E(ROOM_TRAIL), at + sizeof(Room) + (uint64_t)o, at + sizeof(Room) + (uint64_t)o + (uint64_t)w, NULL); }   /* undoes them, but in a room code took itself */
    word_store(p, w, 0, (uint64_t)v);
    h->by = W->at; outward(STANDING, at, W->at); h->writes++; W->v = op == CAS ? mki((int64_t)found) : a[3]; return;
  }
  if (op == ENCODE || op == DECODE) {             /* the encoding's section 2, forwards and backwards */
    if (!a[0]) { nothing_as(S_NOTHING_IN); return; }
    if (op == ENCODE) { uint64_t mark = ntext; size_t len; uint8_t *cb = cbytes(a[0], &len); W->v = mk(0, E(BYTES), cb, len, &why); ntext = mark; return; }
    if (nd[a[0]].comp) { fault(S_KIND); return; }
    if (!(W->v = from_bytes(bytes + nd[a[0]].off, nd[a[0]].n, &why))) W->reason = notice(why);
    return;
  }
  if (op == HOST) {                   /* one raw call of what the host knows by a name: integers go as they are, */
    int64_t arg[9] = {0}; uint64_t mark = ntext; int raw = !numeric_io || (c && a[0] && (geti(a[0], arg) || nd[a[0]].bp == E(NAT)));   /* an integer first is the address itself; */
    if (c < 1 || (raw && c > 9)) { fault(S_ARITY); return; }      /* any other leaf goes as the address of its bytes with a zero after; eight registers */
    int own = 0, outer = within; if (ncp && (passing >= passend || fx[passing / 8] != E(HOST)) && !(own = c <= 6 && redoing())) { if (!coding) passing = passend; fault(S_IRREVERSIBLE); return; }   /* what cannot be undone is refused while a choice is open; what code did there before it gave back is done, and is passed */
    if (back && !raw) siglongjmp(*back, 1); if (!raw) {
      H *quoted = in_hand(c - 1), target = a[0];
      if (!target || !bound(target, 0, act[env].lim)) { nothing_as(S_UNBOUND); return; }
      for (uint32_t j = 1; j < c; ++j) {
        if (!a[j]) { nothing_as(S_NOTHING_IN); return; }
        quoted[j-1] = mk(1, E(QUOTE), a + j, 1, &why);
      }
      W->x = mk(1, target, quoted, c - 1, &why); W->mode = M_EVAL; stray(env); return;
    }
    int64_t saved[8] = {0}; if (passed(E(HOST), a, c, 1)) return; if (back) reserve_effect(a, c, saved);
    for (uint32_t j = 0; j < c && W->mode != M_FAULT; j++) {
      if (!a[j] || nd[a[j]].comp) { fault(S_KIND); return; }
      if (geti(a[j], &arg[j])) continue;
      if (!j && nd[a[0]].bp == E(NAT)) { uint64_t o = natural(a[0]); if (nd[a[0]].n > 8 || o % 8 || o + 8 > sizeof(Head)) { fault(S_RANGE); return; } memcpy(&arg[0], (uint8_t *)fb + o, 8); continue; }   /* a nat first is a row of the head: the address is the word it holds, and no node holds it */
      char *s = cstr(talloc((size_t)nd[a[j]].n + 1), a[j]);
      arg[j] = (int64_t)(intptr_t)(j ? (void *)s : host.symbol(s));
    }
    if (W->mode == M_FAULT) { ntext = mark; return; } fb->me.taken += reading;   /* a start that takes from the host is not saved */
    if (!arg[0]) { nothing_as(S_NO_SYMBOL); ntext = mark; return; } ntext = mark; Windows w; within |= own && !back; if (within && !back) memcpy(saved, arg, 48); if (back || within) before_host(&w, arg, saved, cell_of(HOST, a[0]), c);   /* given back before the call, since a crash does not return here */
#ifdef __CYGWIN__
    int64_t block[8] = { (int64_t)(intptr_t)arg };
    int64_t result = called(win_dispatch, block, 0, 0).v;
#else
    int64_t result = called((void *)(intptr_t)arg[0], arg + 1, 0, 0).v;
#endif
    if (back) completed(E(HOST), saved, (Ret){ result, 0 }); else W->v = mki(result); if (back || within) after_host(&w, result); within = outer; return;
  }
  if (op == PEEK || op == HANDLE || op == AT) {   /* the region read by a program in it: its bytes, and where a node is */
    int64_t o = 0, n = 0; uint64_t guard = fb->a[A_STACK].off;
    if (!a[0] || (op == PEEK && !a[1])) { nothing_as(S_NOTHING_IN); return; }
    if (op == HANDLE) { if (a[0] > SEEDED && a[0] < nn && a[0] != W->handed) { W->handed = a[0] > W->handed ? a[0] : W->handed; W->handeds++; } if (live_floor && a[0] >= live_floor && a[0] < nn) lifted |= ncp > 0 || coding != 0; W->v = mki(a[0]); return; }   /* adopt asks what was given: the highest handle above the catalogue, and how many changes */
    if (!geti(a[0], &o) || (op == PEEK && !geti(a[1], &n))) { fault(S_KIND); return; }
    if (op == AT && !known(o) && o > 0 && o >> 32 == 0 && (H)o < lsw((uint64_t)o >> LS, 0)) { fault(S_IRREVERSIBLE); return; }   /* settled since this search began */
    if (op == AT ? !known(o) : (o < 0 || n < 0 || ((uint64_t)o + (uint64_t)n > fb->bytes && ((uint64_t)o < fb->me.share || (uint64_t)o + (uint64_t)n > fb->me.share + sub->bytes))
                                          || ((uint64_t)o < guard && (uint64_t)o + (uint64_t)n > guard - FB_PAGE))) { nothing_as(S_RANGE); return; }
    if (op == AT) { W->v = (H)o; return; } if (passed(E(PEEK), a, c, 0)) return;
    if (reading && !as_saved((uint64_t)o, (uint64_t)n)) fb->me.taken++;   /* only what an image keeps as it was may a start read */
    uint64_t mark = ntext; uint8_t *copy = talloc((size_t)n); memcpy(copy, (uint8_t *)fb + o, (size_t)n); int64_t c0 = (uint8_t *)&ncp - (uint8_t *)fb; if (ncp && o < c0 + (int64_t)sizeof ncp && c0 < o + n && redoing()) for (int64_t i = o > c0 ? o : c0; i < o + n && i < c0 + (int64_t)sizeof ncp; i++) copy[i - o] = 0;   /* the choices code would count */
    W->v = mk(0, E(BYTES), copy, (uint64_t)n, &why); ntext = mark; int again = !(who && who->given), kept = back && (acted || ((again || N(A_EFFECTS)) && (peeked += (uint64_t)n + 8 * FX) <= READS)); if (back && !kept) unkept |= again && (uint64_t)o - fb->a[A_ROOMS].off < N(A_ROOMS);
    if (kept && W->v) { int64_t saved[8] = {0}; reserve_effect(a, c, saved); completed(E(PEEK), saved, (Ret){ W->v, 4 }); } return;
  }
  if (op == NOTHING) {                /* an answer of nothing, and the reason beside it */
    W->v = 0; W->reason = a[0] ? a[0] : notice(S_NOTHING_IN); return;
  }
  if (op == FAST) {                   /* code as a faster form of the newest binding of an entry or a recipe: tried first */
    uint64_t at;   /* wherever that binding runs. A form of what is there, it is not undone. */
    uint32_t r = bound(a[0], 0, ~0ull);      /* With the entry alone it answers whether that binding has one. Node 0 is never bound. */
    if (r && c == 1) { W->v = truth(B(r)->fast != 0); return; }
    if (!r || !a[1]) { nothing_as(r ? S_NOTHING_IN : S_UNBOUND); return; }
    if (!is_recipe(B(r)->impl) || (a[1] != E(NO) && !code_target(entered(a[1], &at)))) { fault(S_KIND); return; }   /* (fast e no) takes it away */
    if (choosing && a[1] != E(NO) && !nd[entered(a[1], &at)].trusted) { fb->me.unvouched++; W->v = E(NO); return; }   /* a start is given only code a writer vouched for: what none did it walks, and the region counts each */
    W->v = a[1] != E(NO) ? E(YES) : B(r)->fast ? B(r)->fast : E(NO); B(r)->delay = B(r)->skip = 0; B(r)->laid = W->step; B(r)->fast = a[1] == E(NO) ? 0 : a[1]; outward(r > OUT ? OUTER : OWNED, r > OUT ? r - OUT - 1 : r - 1, B(r)->fast); return;   /* and answers the code it took, or no */
  }
  if (op == BOUND) { uint32_t of = c == 2 ? bound(a[1], 0, ~0ull) : 0;
    uint32_t r = c != 2 || of ? bound(a[0], 0, of ? sees_of(of, ~0ull, env) : ~0ull) : 0;
    if (!r) { nothing_as(S_UNBOUND); return; } if (c == 2 && !B(r)->over) B(r)->over = W->step;   /* the two-part form is how a writer asks */ if (c == 2 && B(r)->prev && (of > OUT) != (r > OUT) && (uint32_t)(r & OMOST) > crossed[r > OUT]) crossed[r > OUT] = (uint32_t)(r & OMOST);
    H p[3] = { a[0], B(r)->impl, truth((r > OUT ? B(r)->sees + OUT : B(r)->sees) >= r) };
    W->v = mk(1, E(BINDING), p, 3, &why); return;
  }
  if (op == UNBIND) {                 /* the newest binding of an entry is taken out of its chain; the record that says so points back at it, so a fail restores it */
    if (!(act[env].lim & OWN)) {    /* from outside: the newest one made there, which no fail brings back */
      uint32_t j = outer(a[0], OMOST);
      if (j) { code_over(j + OUT, out[j-1].over); out[j-1].entry = 0; unit_watch = -1; bykey[a[0]] = (bykey[a[0]] & PM) | out[j-1].prev * (PM + 1); while (nout && !out[nout-1].entry) nout--; }
      W->v = truth(j != 0); return; }
    uint32_t i = USED(A_BOUND_BY_NODE, a[0]) ? bykey[a[0]] & PM : 0; if (!i) { W->v = E(NO); return; } code_over(i, bd[i-1].over);
    room(A_BINDINGS, (uint64_t)nbind + 1); bd[nbind] = (Binding){ .bp = E(BINDING), .by = W->at, .entry = a[0], .prev = i, .sees = nbind, .over = W->step }; nbind++; unit_watch = -1; outward(OWNED, nbind - 1, UINT32_MAX);
    bykey[a[0]] = (bykey[a[0]] & ~PM) | bd[i - 1].prev; W->v = E(YES); return;
  }
binary: if (c != 2) { fault(S_ARITY); return; }
  if (!a[0] || !a[1]) { nothing_as(S_NOTHING_IN); return; }
  if (op == EQ) { W->v = truth(a[0] == a[1]); return; }
  if (!geti(a[0], &m) || !geti(a[1], &n)) { fault(S_KIND); return; }
  if (op == LT) { W->v = truth(m < n); return; }
  if (op == RANGE) {                  /* each integer from a up to b: a choice that counts instead of holding options */
    if (m >= n) { W->mode = M_FAILED; return; }
    if (m + 1 < n) choice(node, 3, mki(m + 1), a[1], env);
    W->v = a[0]; return;
  }
  if ((op >= BAND && op <= SHR) || (op >= WADD && op <= UMOD)) {   /* the 64 bits of an integer: and, or, exclusive or, shifts that fill with zero, */
    uint64_t u = (uint64_t)m, w = (uint64_t)n;        /* sum, difference and product modulo 2^64, and less-than, quotient and remainder read unsigned */
    if (op == ULT) { W->v = truth(u < w); return; }
    if (op >= SHL && op <= SHR && w > 63) { nothing_as(S_RANGE); return; }
    if (op >= UDIV && !w) { nothing_as(S_ZERO); return; }
    W->v = mki((int64_t)(op == BAND ? u & w : op == BOR ? u | w : op == BXOR ? u ^ w : op == SHL ? u << w : op == SHR ? u >> w
                       : op == WADD ? u + w : op == WSUB ? u - w : op == WMUL ? u * w : op == UDIV ? u / w : u % w)); return;
  }
  if (op == DIV || op == MOD) {       /* the quotient rounds toward zero; the remainder has the sign of a */
    if (!n) { nothing_as(S_ZERO); return; }
    if (m == INT64_MIN && n == -1) { nothing_as(S_RANGE); return; }
    W->v = mki(op == DIV ? m / n : m % n); return;
  }
  if (op != ADD && op != SUB && op != MUL) { fault(S_KIND); return; }   /* a number no operation stands at */
  if (op == ADD ? __builtin_add_overflow(m, n, &r) : op == SUB ? __builtin_sub_overflow(m, n, &r)
                : __builtin_mul_overflow(m, n, &r)) { nothing_as(S_RANGE); return; }
  W->v = mki(r);
}
/* Generated code passes six values, an operation and a count with bits for node handles.
 * Bit 8 of the operation requests a number (tags 0, 2 missing, 3 decline), otherwise tag 4 carries a handle.
 * Gathered saves a cursor or appends an answer. List closes it. A decline restores the cell journal. */
COLD Ret ask(int64_t a0, int64_t a1, int64_t a2, int64_t a3, int64_t a4, int64_t a5, int64_t op, int64_t cm) {
  int64_t v[6] = { a0, a1, a2, a3, a4, a5 }, m; H a[8] = {0}, x; uint32_t c = cm & 255, n = 0; int num = op >> 8 & 1; Status why;
  if (op == (NOTHING | 512)) {   /* A yielded nothing keeps the last ask's reason or the arithmetic reason encoded by the caller. */
    why = NOTHING_WHY(a0); if (why == S_DECLINED) { fault(S_KIND); faulted(); } if (why != S_OK) W->reason = notice(why); return (Ret){ 0, 4 }; }
  if ((op & 255) == ASK_SUSPEND) { if (back && who && ((who->impl && who->clocks != clocked) || (who->path_cell && (!W->k || fr[W->k].t != F_ALL)))) siglongjmp(*back, 1);   /* what it read of the clock is not kept for its later answers */ if (coding != 1 || (a0 && !known(a0))) { fault(S_KIND); faulted(); } suspend((H)a0, (const uint8_t *)(intptr_t)a1, a2, a3, c >= 6 && journal_keep(a4, a5)); return (Ret){ 1, 4 }; }   /* four values do not keep the journal; a later compiler passes the mark in the fifth and sixth */
  if ((op & 255) == ASK_MARKS) {          /* 0: a mark where a path code may leave begins, and its place in the journal is answered, one more than it is. A place: the path left, to that mark */
    if (c != 1) { fault(S_KIND); faulted(); }
    if (!coding) return (Ret){ a0 ? a0 : 1, 0 };          /* a leaf the walker calls for itself marks the walker's own state, which no path of its is to put back */
    if (!a0) { uint32_t m = nnoted, *e = journal(J_MARK); e[1] = nbind; e[2] = nout; e[3] = (uint32_t)nrtrail; e[4] = (uint32_t)N(A_ROOMS);
      W->fresh = UINT32_MAX; return (Ret){ (int64_t)m + 1, 0 }; }          /* a room it took is put back by a path left as the walker does */
    if (a0 < 1 || (uint64_t)a0 - 1 + J_WORDS > nnoted || (a0 - 1) % J_WORDS || noted[a0 - 1] != J_MARK) { fault(S_KIND); faulted(); }
    path_left((uint32_t)(a0 - 1), 1, 0); return (Ret){ a0, 0 };
  }
  if ((op & 255) == ASK_RESUME) return (Ret){ resume_frame((uint8_t *)(intptr_t)a0), 4 };
  if (op == (RECOVER | 512) && !c && who && who->given && who->gathered <= ncoll) { ncoll = who->gathered; return (Ret){ E(YES), 4 }; }
  if ((op & 255) == ASK_MKI) return (Ret){ mki(a0), 4 };
  if (op == (HELD | 768)) return (Ret){ geti(in_cell(known(a0)), &m) ? m : -1, 0 };   /* An optional dispatch hint cannot change the caller's reason. */
  if (op == (BOUND | 512) && who && (c == 1 || c == 2)) {   /* Code guards the body visible at this call, optionally through a callee. */
    uint64_t lim = who->impl ? who->sees : act[W->env].lim, via = c == 2 && known(a1) ? bound((H)a1, 0, lim) : 0, b = known(a0) && (c == 1 || via) ? bound((H)a0, 0, via ? sees_of(via, lim, W->env) : lim) : 0;
    H f = b ? B(b)->impl : 0; return (Ret){ !b ? 0 : is_recipe(f) ? KID(f, 0) : E(NO), 4 }; }
  int terminal = op & 512; op &= 255; if ((op == HELD || op == HOLD) && who) who->path_cell = 1; if (c > 6) { if (op == HOST) return (Ret){ 0, 3 }; c = 6; }   /* base.op sets bit 9 only where a fault can leave the call */
  if (op == GATHERED && c < 2) {
    if (!c) return (Ret){ ntk, num ? 0 : 3 };
    H g = cm >> 8 & 1 ? known(a0) : mki(a0);
    if (g) { room(A_GATHERING_CHILDREN, (uint64_t)ntk + 1); tk[ntk++] = g; }
    return (Ret){ 0, 4 }; }
  if (op == LIST) {
    if (c != 1 || cm != 1 || a0 < 0 || (uint64_t)a0 > ntk) { fault(S_KIND); faulted(); }
    x = mk(1, E(LIST), tk + a0, ntk - (uint32_t)a0, &why); ntk = (uint32_t)a0; return (Ret){ x, 4 }; }
  if (coding && c == 2 && (op == NOTE || op == HOLD)) {
    H key = cm >> 8 & 1 ? known(a0) : mki(a0), value = cm >> 9 & 1 ? known(a1) : mki(a1);
    if (key && value) { touch(A_CELLS, key); uint32_t *e = journal(op == NOTE ? J_NOTE : J_HOLD);   /* in the cell at once, and in the journal */
      e[1] = key; e[2] = held[key]; e[3] = value; e[4] = (uint32_t)nn; held[key] = value; return (Ret){ value, 4 }; }
  }
  if (op == NODE) { fault(S_NO_NODE); faulted(); }
  for (uint32_t j = 0; j < c; j++) a[j] = (cm >> (8 + j) & 1) ? known(v[j]) : 0;
  x = a[0];                               /* what code reads most is answered without a number being built for it */
  if (x && op == COUNT && num && c == 1) return (Ret){ nd[x].n, 0 };
  if (x && op == BYTE && num && c == 2 && !(cm >> 9 & 1) && !nd[x].comp && (uint64_t)v[1] < nd[x].n) return (Ret){ bytes[nd[x].off + v[1]], 0 };
  if (op == AT && !num && c == 1 && !(cm >> 8 & 1) && known(v[0])) return (Ret){ v[0], 4 };
  if (x && op == CHILD && c == 2 && !(cm >> 9 & 1) && nd[x].comp && (uint64_t)v[1] < nd[x].n) W->v = KID(x, v[1]);
  else {
    if ((op == STORE || op == CAS) && c && (cm >> 8 & 1 ? geti(a[0], &m) : (m = v[0], 1)) && (uint64_t)m < A_COUNT + S_COUNT && !(op == STORE && m == A_ROOMS)) return (Ret){ 0, num ? 3 : 4 };   /* Only a writable area requires an inline store. */
    for (uint32_t j = 0; j < c; j++) if (!(cm >> (8 + j) & 1)) a[j] = mki(v[j]);   /* (declined before a number is made for it, so asking made nothing) */
    if (back && ((op == FILE_OP && c >= 2) || (shared && nn > sw && op == HANDLE))) { fault(S_IRREVERSIBLE); faulted(); }
    if (op == QUOTE) W->v = c == 1 ? a[0] : 0;   /* asked here, code declines unwritten and the walker writes once */
    else if (op == ALL) { for (uint32_t j = 0; j < c; j++) if (a[j]) a[n++] = a[j]; if (terminal && n != c) { fault(S_NOTHING_IN); faulted(); } W->v = mk(1, E(LIST), a, n, &why); }
    else if (op == ASK_MADE) { if (!c || !(W->v = a[0] ? mk(1, a[0], a + 1, c - 1, &why) : 0)) W->reason = notice(c && a[0] ? why : S_NOTHING_IN); }
    else if (op == NATIVE_OP) native_asked(a, c); else if (!is(op, K_BASIC)) fault(S_KIND); else { H at = W->at; if (op == PACK && making && codex == foreign) W->at = E(PACK); base(op, a, c, W->env, 0); W->at = at; }
    if (W->mode == M_FAULT) { if (terminal && back && !W->loose) siglongjmp(*back, 2); faulted(); }
  }
  if (!num) return (Ret){ W->v, 4 };
  return !W->v ? (Ret){ 0, 2 } : geti(W->v, &m) ? (Ret){ m, 0 } : (Ret){ 0, 3 };
}
/* The machine's value is the walker's: the leaf of the cell of frame reads it between two asks, so an ask leaves it as it found it. An
 * answer of nothing leaves its reason, as the operation walked would: code that answers that nothing hands back that reason. */
static int same_id(H h, const uint8_t *id) { return nd[h].ida && !memcmp(NID(h), id, 32); }  /* Hints hold no roots. */
COLD Ret resolve_id(const uint8_t *id, uint8_t *slot, H h) { if (shared && known(h) && same_id(h, id)) { fb->me.hits++; return (Ret){ h, 4 }; }
  catalogue_ids(); h = byid(id); memcpy(slot, &h, sizeof h); if (!h) { fault(S_NO_NODE); faulted(); } return (Ret){ h, 4 }; }
COLD Ret request(int64_t a0, int64_t a1, int64_t a2, int64_t a3, int64_t a4, int64_t a5, int64_t op, int64_t cm) {
  if ((op & 255) == ASK_GIVE) return code_gives((uint64_t)a0);   /* the machine's value and reason move with what is kept */
  if ((op & 255) == ASK_ROOM_TRAIL) {   /* code's room store grows the trail the way the walker does, and declines only when that growth cannot stand */
    uint64_t need = (uint64_t)a0; const Area *rt = &fb->a[A_ROOM_TRAIL];
    if (need > rt->peak && (need > rt->cap || !fits_growth(area_extent(rt, rt->peak), area_extent(rt, need)))) return (Ret){ 0, 3 };
    room(A_ROOM_TRAIL, need); return (Ret){ 0, 0 }; }
  if ((op & 255) == ASK_PEND) { if ((a3 & 3) == PEND_POP) { const uint32_t *p = pend + *(uint64_t *)(intptr_t)a0; Stood s = { p[PC_BOUND], p[PC_OUT], (uint32_t)nrtrail, 0, (uint32_t)N(A_ROOMS) }; if (nnoted > p[PC_NOTED]) path_left(p[PC_NOTED], 0, 0); restood(&s); }   /* a call taken up begins where it was put aside, as at a fail: holds and bindings put back, notes standing */ return (Ret){ (int64_t)pend_asked((uint64_t *)(intptr_t)a0, (uint64_t *)(intptr_t)a1, (uint64_t)a2, (uint64_t)a3 & 3), 0 }; }
  reason_noted(); H v = W->v, why = W->reason; Ret r = ask(a0, a1, a2, a3, a4, a5, op, cm); W->v = v;
  if (!(r.k == 2 || (r.k == 4 && !r.v))) W->reason = why; return r;
}
static Ret CK_LEAF_ABI serve(int64_t a0, int64_t a1, int64_t a2, int64_t a3, int64_t a4, int64_t a5, int64_t op, int64_t cm) {
  if (op == NODE && cm == 1) { const uint8_t *id = (const uint8_t *)(uintptr_t)a0; H h; uint8_t *slot = fb->me.constants + sizeof h * idstart(id, sizeof fb->me.constants / sizeof h);
    fb->me.resolves++; memcpy(&h, slot, sizeof h); if (h && h >= lb && h < nn && same_id(h, id)) { fb->me.hits++; return (Ret){ h, 4 }; } return resolve_id(id, slot, h); }
  if (op == BLUEPRINT && !W->loose) { if (cm == 1) return (Ret){ E(INT), 4 }; if (cm == 257 && a0 > 0 && a0 >= lb && (uint64_t)a0 < nn && nd[a0].bp) return (Ret){ nd[a0].bp, 4 }; }
  if (op == HELD && cm == 257 && !W->loose) { H key = known(a0), value;
    if (key && (value = in_cell(key))) { if (who) who->path_cell = 1; read_cell(key, W->env); return (Ret){ value, 4 }; } }
  return request(a0, a1, a2, a3, a4, a5, op, cm); }
/* A binding's cost (spec/framebuffer.md): steps, the walker's steps that began in an activation of its recipe, or of a recipe with no
 * binding that it called; made, the nodes those steps made; uses, the times it was applied. under is looked at, not counted: at
 * every gap-th step each binding with an activation on the continuation is given the steps since the last look, once however often it
 * stands there. The gap is 4,096 steps, or the power of two at least four times as long as the continuation was, so a deep one is looked
 * at in time linear in the run. */
static uint64_t looked, between; static uint32_t looks;
COLD void under_all(void) {
  if (choosing) { native_since = 0; if (W->step >= choosing) siglongjmp(in_code, 4); }   /* speculative work has used the steps paid for by this start */
  uint32_t look = ++looks; uint64_t depth = 0, since = W->step > looked && W->step - looked <= gap ? W->step - looked : gap; looked = W->step;
  for (uint32_t e = W->env, k = W->k;; e = fr[k].env, k = fr[k].t == F_ALL || fr[k].t == F_OUTCOME ? fr[k].vals : fr[k].k, depth++) {
    uint32_t b = act[e].charged;
    if (b && (b > OUT ? b - OUT <= nout : b <= nbind) && B(b)->seen != look) { B(b)->seen = look; B(b)->under += since; }
    if (!k) break;
  }
  for (gap = 4096; gap < 4 * depth; gap *= 2) {}   if (!parting && getppid() != parent) ended = SIGHUP;   /* a walker whose parent is gone ends as one hung up on */
}
HOT void tick(void) { W->step++; if (!(W->step & (gap - 1))) under_all(); }   /* Count the run here. Charge the binding once we know which expression runs. */
/* A quick operation takes its own operands, or the arms of (all (choice ...)). Plain
 * operands cannot act or fault. Before any nested operation runs, check the rest. */
static H quick(H y, long long op) { H x = op == ALL ? (nd[y].n == 1 ? KID(y, 0) : 0) : is(op, K_QUICK) ? y : 0; return x == y || (nd[x].comp && nd[x].bp == E(CHOICE)) ? x : 0; }
HOT long long operation(H y) { return nd[y].comp ? catn(nd[y].bp) : -1; }
HOT int plain(H y, long long op) { return op < 0 ? !nd[y].comp : is(op, K_STANDS); }
static int standing(H y, int deep) {
  long long op = operation(y); if (plain(y, op)) return 1;
  if (!deep || !(y = quick(y, op)) || !nd[y].n || nd[y].n > 6) return 0;
  for (uint32_t j = 0; j < nd[y].n; j++) if (!standing(KID(y, j), deep - 1)) return 0;
  return 1; }
HOT int stands(H y) { uint8_t k = nd[y].stands; if (!k) nd[y].stands = k = standing(y, 4) ? 1 : 2; return k == 1; }   /* kept with the node, which never changes: 1 yes, 2 no, 0 not asked; four deep */
static int foreign_node(H x) { /* Stop at trusted nodes and standing arguments. */
  if (!nd[x].comp || nd[x].trusted) return 0;
  if (nd[x].bp != E(CALL)) return 1;
  for (uint64_t i = 0; i < nd[x].n; i++) if (!stands(KID(x, i)) && foreign_node(KID(x, i))) return 1;
  return 0; }
HOT int plain_value(H y, H *v, long long op) { const Activation *e = &act[W->env];
  if ((nbind || nout) && bound(nd[y].comp && (op >= QUOTE || op < 0) ? nd[y].bp : 0, E(STEP), e->lim)) return 0;
  if (op == ARG) { long long j = argn(y); return j >= 0 && j < e->n && (*v = ARGS(e->off)[j].v) != 0; }
  return (*v = op == SELF ? e->recipe : op != QUOTE ? y : nd[y].n == 1 ? KID(y, 0) : 0) != 0; }
static int compound_value(H y, H *v, int checked, long long op) {
  H b[6], at = W->at, x = quick(y, op); uint32_t c = nd[x].n; Status why;
  if (!x || !c || c > 6 || ((nbind || nout) && (bound(nd[y].bp, E(STEP), act[W->env].lim) || (x != y && bound(E(CHOICE), E(STEP), act[W->env].lim))))) return 0;
  for (uint32_t j = 0; j < c; j++) {
    H child = KID(x, j); long long kind = operation(child);
    if (plain(child, kind)) { if (!plain_value(child, &b[j], kind)) return 0; continue; }
    if (!checked && !stands(y)) return 0;
    checked = 1;
    if (!compound_value(child, &b[j], 1, kind) || (x != y && !b[j])) return 0; }
  W->at = y; if (x != y) W->v = mk(1, E(LIST), b, c, &why); else base(op, b, c, W->env, y);
  if (W->mode == M_FAULT) return 0;
  W->at = at; *v = W->v; return 1; }
HOT int valued(H y, H *v, int checked) { long long op = operation(y); if (is(op, K_QUICK) || op == ALL) return compound_value(y, v, checked, op);
  return (checked || plain(y, op)) && plain_value(y, v, op); }
/* A part of a seq done where it stands: a value (0), the need of one (1), the cut of such a need (2); t is the node valued. -1: it is walked. */
static int part(H s, H *t) {
  uint64_t lim = act[W->env].lim; *t = s;
  if (!nd[s].comp || nd[s].n != 1) return 0;
  int cut = nd[s].bp == E(CUT); H need = cut ? KID(s, 0) : s;
  if (!nd[need].comp || nd[need].bp != E(NEED) || nd[need].n != 1) return 0;
  if ((nbind || nout) && ((cut && bound(E(CUT), E(STEP), lim)) || bound(E(NEED), E(STEP), lim))) return -1;
  *t = KID(need, 0); return 1 + cut; }
static void *ret_fn;   /* the leaf of the cell of frame, born; seed_frame_door is what ice planted */
static uint64_t top = OWN * 2 - 1 - COOL;            /* what the top of a run sees: every binding, or with 0 the bootstrap's code alone */
static void let_value(uint32_t env, uint32_t i, H v) { W->env = again(env, i + 1); ARGS(act[W->env].off)[i] = (Argument){ v, v ? 0 : W->reason }; }
/* Ordinary alls have positive ids. Bounded outcomes own deliveries at id zero above their restore mark. */
static void gather(uint32_t id) { room(A_GATHERED, (uint64_t)ncoll + 1); coll[ncoll] = (Gathered){ E(GATHERED), W->at, id, W->v }; ncoll++; }
static H gathered(uint32_t start, uint32_t id) { Status why; uint32_t base = ntk, w = start;
  for (uint32_t i = start; i < ncoll; i++) {
    if (coll[i].id == id) { room(A_GATHERING_CHILDREN, (uint64_t)ntk + 1); tk[ntk++] = coll[i].v; } else if (id) coll[w++] = coll[i]; }
  ncoll = w; H list = mk(1, E(LIST), tk + base, ntk - base, &why); ntk = base; return list; }
static void walk(H x0) {                 /* ends with mode M_DONE; outcome is 'n' node, '0' nothing, 'f' fault */
  Status why; H *a = hand; Frame f; uint32_t i, entry;
  const uint64_t text_base = ntext;
  stacked |= answering == 1 && W->outcome == 'f'; ret_door = 0; ret_fn = NULL; seed_frame_door = in_cell(E(FRAME)); W->serve = (uint64_t)(uintptr_t)serve; fb->mki = (uint64_t)(uintptr_t)mki; W->x = x0; W->v = W->reason = 0; W->env = W->cut = W->k = W->hand = 0; W->outcome = 0; W->mode = M_EVAL;
  if (!stacked) { nfr = nlink = nact = 1; nargp = 0; } act_floor = stacked ? nact : 1; ncp = ncoll = foreign = 0; act[0] = (Activation){ E(ACTIVATION), 0, top, 0, 0, 0, 0, 0, 0, 0, {0} }; W->one = 0;
  switch (sigsetjmp(in_code, 1)) {        /* the walker goes on from here after what cannot go on where it happened: */
  case 1: code_dropped(); W->in_native = 0; coding = making = 0; ntk = left; unjournal(0); nnoted = 0; fb->me.taken += reading; fault(S_CRASH); break;              /* the processor faulted inside code a program gave */
  case 4: case 2: code_dropped(); if (answering == 2) answering = 0; printing_dropped(0);
    unjournal(0); nnoted = 0; coding = making = 0; ntb = 0; ntext = text_base;
    if (choosing) { W->v = W->reason = 0; W->outcome = 'f'; W->mode = M_DONE; return; } W->reason = full_at[full]; W->mode = M_FAULT; break;
  case 3: code_dropped(); coding = making = 0; ntk = left; stay(0, 0); break;                              /* an operation code asked for faulted: the fault is the program's */
  }
  within = 0; uint32_t during = 0; int declined = 0, ready = 0;           /* a replacement left this step to the seed; C did its step's preamble */
  for (nhand = 0;; nhand = 0) { uint32_t cb = act[W->env].charged; charged = cb && !quiet() ? B(cb) : &nobody;
  int from_eval = 0;                     /* leaf entered from M_EVAL: a positive answer is a step taken, not a popped frame */
  switch (W->mode) {
  case M_EVAL: {
    H door0 = in_cell(E(FRAME));
    if (!declined && door0 && door0 != seed_frame_door) { from_eval = 1; goto leaf; }  /* go-family held: try leaf first with busy */
    declined = 0; tick();
    if (!ncp) { ntrail = 0; nrtrail = 0; if (nn > sw && (!shared || !live_floor || nn >= live_next)) { if (shared && LIVE_DUE) live(0); commit(); } if (lifted && !shared && live_floor && !coding && passing >= passend && since_floor() >= LIVE_AT_EXIT && (since_floor() >= PINNED_AT || pressed())) live(1); } if (LIVE_DUE) live(0);   /* every choice is closed: what was made under one settles before */
    H bell = !ncp && !nafter && in_cell(E(LANE)) != E(NO) ? in_cell(E(LANE)) : 0; int64_t ba, bo; int bf; uint64_t *bw = 0, bv;   /* the cell of lane, (list area place recipe): a word this member is rung at, */
    if (bell) { if (!(nd[bell].comp && nd[bell].n == 3 && geti(KID(bell, 0), &ba) && geti(KID(bell, 1), &bo) && (bw = (uint64_t *)spot(ba, bo, 8, &bf, 0)))) { fault(S_RANGE); break; } if (*bw && (bv = __atomic_exchange_n(bw, 0, __ATOMIC_SEQ_CST))) { room(A_AFTER, 3); aft[0] = 2; aft[1] = KID(bell, 2); aft[2] = mki((int64_t)bv); nafter = 3; } }   /* what rang is taken */
    int pending = nafter && !ncp; H q = W->one ? 0 : pending ? due() : fb->me.started && !answering && !finishing && W->step >= between && (between = W->step + 4096) && !(during && during < nfr && fr[during].t == F_ASIDE && fr[during].aux == ASIDE_DURING) ? in_cell(txt("walked.during")) : 0;
    if (q) { charged = &nobody; W->k = push(F_ASIDE, W->x, 0, W->env, W->cut, W->reason, W->k, pending ? 1 : ASIDE_DURING); if (!pending) during = W->k; W->x = q; W->env = W->one = 0; W->cut = ncp; }   /* and once in a gap of steps what the cell of walked.during holds, under any choice (form/walked.ck) */
    if (ended) { int s = ended; ended = 0; exit(128 + s); } if (seen_slot->name[0] == '?') published(); if (N(A_ASKED) && !N(A_ANSWERED) && !W->one) {   /* asked to end it ends; another process asks: its node is evaluated here, between two steps of the */
      charged = &nobody; uint64_t n = LD(N(A_ASKED)), mark = ntext; H q, p, w = 0;  /* run, as from outside and leaving no other trace; in text, */
      if (n > fb->a[A_ASKED].cap) n = 0;
      room(A_ASKED, n);
      N(A_ANSWERED) = 1;
      why = S_ID; q = read_nodes((uint8_t *)fb + fb->a[A_ASKED].off, n, &why, 0);   /* records, on the numeric port too, read where the asker wrote them once taken: an id names only what the run already holds */
      if (q && nd[q].comp && nd[q].bp == E(LIST) && nd[q].n == 2 && is_recipe(KID(q, 0))) { w = KID(q, 0); q = KID(q, 1); } else if (q) { why = S_KIND; q = 0; }   /* a writer and a node */
      if (!q) { p = notice(why); q = mk(1, E(FAULT), &p, 1, &why); }
      ntext = mark; q = mk(1, E(OUTSIDE), &q, 1, &why); q = mk(1, E(OUTCOME), &q, 1, &why);
      W->k = push(F_ASIDE, W->x, 0, W->env, W->cut, W->reason, W->k, 0); if (w) W->k = push(F_ASIDE, w, 0, 0, 0, 0, W->k, 3);
      W->x = q; W->env = W->one = 0; W->cut = ncp;
    }
    charged->steps++; H x = W->x; W->at = x;   /* a node a writer's activation evaluates is its recipe's own, or was asked where it was taken in hand */
    long long op = nd[x].comp ? catn(nd[x].bp) : -1; uint32_t c = nd[x].n, b = 0; int given = 0; H v, t, u;
    uint64_t lim = W->one ? W->one - 1 : act[W->env].lim; W->one = 0;
    /* The newest binding that says what runs x: its blueprint's, which may be a composite such as
     * an instance of a recipe, or the step's, which is given every node. A step or a lazy gets x
     * itself; when its code declines, what lies beneath runs. */
    while ((nbind || nout) && (b = bound(nd[x].comp && (op >= QUOTE || op < 0) ? nd[x].bp : 0, E(STEP), lim)) && (B(b)->entry == E(STEP) || is_lazy(B(b)->impl))) {
      a = in_hand(1); a[0] = x; if ((given = apply(b, lim, a, 1, W->env, x))) break;
      lim = under(b, lim); b = 0;
    }
    if (given) break;
    if (!b && (is_data(op) || op > LAST)) {     /* data answers itself, and so does a kind: an entry of the blueprints' package */
      if (op <= LAST || op >> 56 == BLUEPRINTS) { answer(x); break; }        /* (spec/nums.md, Coordinates: bits 56 to 63) */
      W->reason = seen_as(S_UNBOUND, nd[x].bp); W->mode = M_FAULT; break; }   /* any other entry with no binding faults and names itself */
    if (!b && misfit(op, c)) { fault(S_ARITY); break; }
    switch (b ? -1 : op) {
    case QUOTE: answer(KID(x, 0)); break;
    case ARG: { long long j = argn(x);
      if (j < 0) fault(S_ARITY); else if (j >= act[W->env].n) fault(S_ARG);
      else { const Argument *g = &ARGS(act[W->env].off)[j]; if (!g->v && g->why) W->reason = g->why; answer(g->v); } break; }
    case SELF: if (!act[W->env].recipe) fault(S_NO_RECIPE); else answer(act[W->env].recipe); break;
    case LET:                             /* (let $k v body): body runs on the same arguments, with argument k being v */
      if (c != 3 || (i = (uint32_t)argn(KID(x, 0))) == UINT32_MAX) { fault(S_ARITY); break; }
      if (valued(KID(x, 1), &v, 0)) { let_value(W->env, i, v); W->x = KID(x, 2); break; }
      if (W->mode == M_FAULT) break;
      W->k = push(F_LET, x, 0, W->env, W->cut, 0, W->k, 0); W->x = KID(x, 1); break;
    case SEQ:                             /* none: yes, as the parts below answer when there are none */
      i = 0; v = E(YES);
    parts:                                /* its parts that stand are done here, in order: a need that fails fails the step, a cut cuts */
      for (int k; i < c && (k = part(KID(x, i), &t)) >= 0 && valued(t, &v, 0); i++) {
        if (k && (!v || v == E(NO))) { W->v = v; W->mode = M_FAILED; break; }
        if (k == 2) cutto(W->cut); }
      if (W->mode != M_EVAL) break;
      if (i == c) { answer(v); break; }
      if (i + 1 < c) W->k = push(F_SEQ, x, i + 1, W->env, W->cut, 0, W->k, 0);
      W->x = KID(x, i); break;
    case CHOICE:
      if (!c) { W->mode = M_FAILED; break; }
      W->cut = ncp; t = KID(x, 0);        /* an option that begins with the cut of a need that stands is an if: its test is had before a choice is opened */
      if (c > 1 && nd[t].comp && nd[t].bp == E(SEQ) && nd[t].n && !((nbind || nout) && bound(E(SEQ), E(STEP), act[W->env].lim)) && part(KID(t, 0), &u) == 2) {
        if (valued(u, &v, 0)) {
          if (v && v != E(NO)) { cutto(W->cut); W->at = x = t; c = nd[t].n; i = 1; goto parts; }      /* it holds: the cut would close the choice, so none was opened */
          W->v = 0; W->x = KID(x, 1);     /* it fails with nothing to put back: the next option, the choice left open if more follow */
          if (c > 2) choice(x, 0, 2, 0, W->env);
          break; }
        if (W->mode == M_FAULT) break; }
      if (c > 1) choice(x, 0, 1, 0, W->env);
      W->x = KID(x, 0); break;
    case CUT: case FAIL:
      if (!c) { if (op == FAIL) W->mode = M_FAILED; else { cutto(W->cut); answer(E(YES)); } break; }
      W->k = push(op == CUT ? F_CUT : F_FAIL, x, 0, W->env, W->cut, 0, W->k, 0); W->x = KID(x, 0); break;
    case ALL: {
      Frame *p = &fr[W->k];   /* count of this search consumes each answer once. A rebound count still receives the list. */
      int tally = W->k && p->t == F_ARGS && p->i == 1 && nd[p->node].n == 1 && KID(p->node, 0) == x
        && catn(nd[p->node].bp) == COUNT && !bound(nd[p->node].bp, 0, p->aux)
        && W->k + 1 == nfr && (!ncp || cp[ncp-1].mfr <= W->k);   /* no choice can return to the consumed frame */
      if (tally) { nfr--; W->k = p->k; choice(x, CHOICE_COUNT, 0, 0, W->env); } else choice(x, 1, (uint32_t)ncoll, ++W->gathers, W->env);
      W->k = push(F_ALL, x, tally ? ncp : 0, W->env, W->cut, W->k, 0, W->gathers); W->cut = ncp; W->x = KID(x, 0); break; }
    case NEED:
      if (valued(KID(x, 0), &v, 0)) { if (v && v != E(NO)) answer(v); else { W->v = v; W->mode = M_FAILED; } break; }
      if (W->mode == M_FAULT) break;
      W->k = push(F_NEED, x, 0, W->env, W->cut, 0, W->k, 0); W->x = KID(x, 0); break;
    case RECOVER: if (c != 2) { fault(S_ARITY); break; } W->k = push(F_RECOVER, x, nafter, W->env, W->cut, ncoll, W->k, ncp); W->x = KID(x, 0); break;
    case OUTSIDE:                         /* x runs as if asked from outside the run: what it binds is seen by every layer of the program, and a fail does not take it away */
      W->env = again(W->env, 0); act[W->env].lim &= ~OWN; W->x = KID(x, 0); break;
    case LAYER: W->k = push(F_LAYER, x, 0, W->env, W->cut, nout, W->k, nbind); W->x = KID(x, 0); break;
    case OUTCOME:                         /* x's first outcome is seen from behind a choice point, then failed into: nothing x did stays, and the outcome is the answer */
      if (!c) { H tags[sizeof status_words / sizeof *status_words]; Status why; uint32_t n = sizeof tags / sizeof *tags; for (uint32_t i = 0; i < n; i++) tags[i] = notice(i); answer(mk(1, E(LIST), tags, n, &why)); break; }
      if (c >= 2) { int64_t cap, runs = 1;
        if (!geti(KID(x, 1), &cap) || cap < 0 || (c == 3 && (!geti(KID(x, 2), &runs) || (uint64_t)runs > UINT32_MAX))) { fault(S_KIND); break; }
        if (!runs) { answer(gathered(ncoll, 0)); break; } }
      W->reason = 0; choice(x, 2, 0, 0, W->env);
      W->k = push(F_OUTCOME, x, ncoll, W->env, W->cut, W->k, 0, ncp - 1); W->cut = ncp; W->x = KID(x, 0); break;
    default:                              /* call, arithmetic, eq, lt, native, parts: children first, in order */
      if (!b && op == STEP && c == 1 && nd[KID(x, 0)].bp == E(ARG) && plain_value(KID(x, 0), &v, ARG)) { W->v = v; goto prepared; }
      if (!c) {
        while (b && !apply(b, lim, hand, 0, W->env, 0)) b = bound(nd[x].bp, 0, lim = under(b, lim));
        if (!b) { if (op == CLOCK || op == HOST_TARGET) { base(op, hand, 0, W->env, x); answer(W->v); } else fault(S_ARITY); }
        break; }
      a = in_hand(c); i = 0;              /* the children that stand are valued here: when all are, the node has its values in this step; */
      while (i < c && valued(KID(x, i), &a[i], 0)) i++;      /* else the first that does not is walked, after links of */
      if (W->mode == M_FAULT) break;                                                  /* those before it. When all after it stand, the frame's */
      f.aux = lim; f.node = x; f.env = W->env; f.cut = W->cut;   /* child is the count and one more than its own place: its */
      if (i == c) { entry = b; W->mode = M_RET; goto given; }                                    /* return is the node's last, and they are valued then */
    relink: f.vals = 0; uint32_t n = nd[f.node].n, j = i + 1; while (j < n && stands(KID(f.node, j))) j++;
      for (uint32_t k = 0; k < i; k++) { room(A_LINKS, (uint64_t)nlink + 1); lk[nlink] = (Link){ E(LINK), f.node, a[k], f.vals }; f.vals = nlink++; }
      W->k = push(F_ARGS, f.node, i + 1 + (j == n && i + 1 < n ? n : 0), f.env, f.cut, f.vals, W->k, f.aux); W->x = KID(f.node, i); W->mode = M_EVAL; break;
    }
    break; }
  case M_RET: {
    if (!W->k) { charged->steps++; tick(); fr[0].pad[0] = 0;
      if (W->v && (nafter || (!answering && nd[in_cell(txt("walked.end"))].comp))) {   /* the run ends with an answer: its choices are closed, what waited is done, then what the cell walked.end holds */
        ncp = 0; H q = nafter ? due() : in_cell(txt("walked.end")); W->k = push(F_ASIDE, W->v, 0, 0, 0, 0, 0, 2); W->x = q; W->env = W->cut = 0; W->mode = M_EVAL; break;
      }
      if (W->v) W->reason = 0; else if (!W->reason) W->reason = notice(S_NO_ANSWER);
      W->outcome = W->v ? 'n' : '0'; W->mode = M_DONE; return;
    }
    leaf: {
    H door = declined ? seed_frame_door : in_cell(E(FRAME)); declined = 0;
    if (door != ret_door) { ret_fn = local_code(door) ? birth(door) : NULL; ret_door = door; }
    int busy_proto = door && door != seed_frame_door;   /* ice walk.ret wants k; go-lite/go want busy */
    int64_t arg[8] = { busy_proto ? (!ready && (nn > sw || LIVE_DUE)) : (int64_t)W->k, 0, 0, 0, 0, 0, (int64_t)(intptr_t)fb, 1 };
    room(A_FRAMES, (uint64_t)nfr + 1); room(A_LINKS, (uint64_t)nlink + 1);
    left = ntk; ready = 0;                /* and answers 0, -1 for room, -2 less a status for a fault, 1 for an eval step taken, or the frame it popped and left: */
    Ret r = ret_fn ? host.call(ret_fn, arg) : (Ret){0, 3};
    if (busy_proto && r.k == 3 && (ret_fn || code_target(door))) { declined = 1; break; }  /* another target or an explicit decline: retry the untouched step using the seed */
    if (r.k ||
        (busy_proto ? (r.v < -2 - (int64_t)S_ZERO || (!from_eval && r.v > 0 && ((uint64_t)r.v >= fb->a[A_FRAMES].peak || fr[r.v].k != W->k)))
                    : (r.v < 0 || (uint64_t)r.v >= fb->a[A_FRAMES].peak || (r.v && fr[r.v].k != W->k))))
      die("the frame leaf did not answer a frame it popped");
    if (busy_proto && r.v < -1) fault((Status)(-r.v - 2));
    if (r.v <= 0) { declined = !r.v && W->mode == M_EVAL; break; }
    if (from_eval) break;                 /* Form took the eval step (walk.value); continue with the head it wrote */
    charged->steps++; tick();
    f = fr[r.v];
    switch (f.t) {
    case F_CUT: cutto(f.cut); break;
    case F_ALL:
      if (W->v && f.i) { ChoicePoint *sum = &cp[f.i-1]; if (!++sum->i) sum->coll++; }
      else if (W->v) gather(f.aux);
      W->mode = M_FAILED; break;
    case F_ASIDE: { if (f.aux == ASIDE_UP && foreign_node(f.node)) stray(f.env);  /* resume the expression in the caller's scope */
      if (f.aux == ASIDE_DURING) { during = 0; } else if (f.aux == ASIDE_HAND || f.aux == ASIDE_COMPARE) { if (f.aux == ASIDE_COMPARE && W->v) W->reason = f.vals; W->hand = 0; W->env = f.env; break; }   /* A successful comparison preserves the caller's pending reason. */
      if (f.aux == ASIDE_PASS) { if (cp[f.i].i) { cp[f.i].i--; W->mode = M_FAILED; } else if (ncp == f.i + 1) ncp--; break; }
      if (f.aux == 2) { W->v = f.node; break; }            /* or ends with the answer it had */
      if (f.aux == 3) { H c[2] = { f.node, mk(1, E(QUOTE), &W->v, 1, &why) }; W->x = mk(1, E(CALL), c, 2, &why);   /* the outcome, */
        W->x = mk(1, E(OUTCOME), &W->x, 1, &why); W->env = enter(0, 0, 0, 0, 0, ncp, 0); W->cut = ncp; W->mode = M_EVAL; answering = 2; break; }   /* with SPARE */   /* written beneath every binding */
      if (!f.aux) {                       /* it was asked from outside: the outcome goes back to who asked */
        H b = nd[W->v].comp && nd[W->v].n == 2 && KID(W->v, 0) == notice(S_NODE) && !nd[KID(W->v, 1)].comp ? KID(W->v, 1) : 0;   /* the bytes */
        uint64_t n = b && nd[b].n <= fb->a[A_ANSWERED].cap ? nd[b].n : 0;  /* the asked node answered, */
        room(A_ANSWERED, n); memcpy((uint8_t *)fb + fb->a[A_ANSWERED].off, bytes + nd[b].off, n);  /* or none */
        N(A_ANSWERED) = n; ST(N(A_ASKED), 0); if (answering == 2) answering = 0;
      }
      W->env = f.env; W->cut = f.cut; W->x = f.node; W->reason = f.vals; W->mode = M_EVAL; break; }
    case F_LET: let_value(f.env, (uint32_t)argn(KID(f.node, 0)), W->v); W->cut = f.cut; W->x = KID(f.node, 2); W->mode = M_EVAL; break;
    case F_OUTCOME: { ChoicePoint *q = &cp[f.aux];
      if (ncp <= f.aux) die("an outcome's choice was closed under it");
      if (nd[f.node].n == 1) { ncoll = f.i; q->coll = W->v ? seen_as(S_NODE, W->v) : seen_as(S_NOTHING, W->reason ? W->reason : notice(S_NO_ANSWER)); }
      else if (W->v) { int64_t limit = 0; H cap = KID(f.node, 1); geti(cap, &limit);
        if (ncoll - q->mcoll >= (uint64_t)limit) q->coll = seen_as(S_FULL, cap); else gather(0); }
      if (q->coll) ncp = f.aux + 1; W->mode = M_FAILED; break; }
    case F_HANDLER: {
      const H *full; H node = f.node; uint32_t n; H to = callee(W->v, &node, 1, &full, &n);
      if (!to) { fault(S_NOT_A_RECIPE); break; }
      if (!nd[to].trusted) stray(f.env);              /* a handler no writer's file holds */
      W->env = enter(W->v, full, n, act[f.env].lim, act[f.env].up, act[f.env].cut, act[f.env].charged); act[W->env].since = since_for(W->v, f.env); W->cut = ncp; W->x = KID(to, 0); W->mode = M_EVAL; break; }
    case F_ARGS: {                        /* the leaf linked the last value */
      uint32_t c = nd[f.node].n, vals = nlink - 1; if (lk[vals].next != f.vals) die("the cell of frame linked no value");
      i = f.i > c ? f.i - c : c;          /* how many values are linked: all, or those up to the last child walked */
      a = in_hand(c); for (uint32_t j = i, q = vals; j > 0; j--, q = lk[q].next) a[j-1] = lk[q].v;
      unlink_vals(vals, i); W->cut = f.cut; W->env = f.env;
      while (i < c && valued(KID(f.node, i), &a[i], 1)) i++;
      if (W->mode == M_FAULT) break;
      if (i < c) goto relink;
      entry = bound(nd[f.node].bp == E(STEP) ? 0 : nd[f.node].bp, 0, f.aux); /* Only walked operands could have rebound the entry. */
    given: c = nd[f.node].n; W->v = a[c-1]; long long op = catn(nd[f.node].bp);
      uint64_t b = entry, lim = f.aux;        /* code that declines leaves the values to what lies beneath it. So does a */
      W->cut = f.cut; W->env = f.env;     /* lazy bound after this node began: it takes nodes, and here are answers */
      while (b && (is_lazy(B(b)->impl) || !apply(b, lim, a, c, f.env, 0))) { lim = under(b, lim); b = bound(nd[f.node].bp, 0, lim); }
      if (b) break; else if (!ncp && (shared ? nn > sw && (op == HANDLE || op == NATIVE_OP) : op == HANDLE && c == 1 && a[0] >= live_floor && a[0] > W->handed && since_floor())) { W->x = f.node; if (!shared && nn > sw) commit();   /* a number leaves, or a leaf may publish: what is live settles first, */
        if (live_floor && passing >= passend && (!shared || nn - sw >= LIVE_AT_EXIT || (nn - lb >= PINNED_AT && pressed()))) { live(0); } if (shared) commit(); f.node = W->x; }
      if (op == UP || op == BASE || op == STEP) {
        if (c != 1) { fault(S_ARITY); break; }
        if (!(W->v = a[0])) { nothing_as(S_NOTHING_IN); break; }
        if (op != STEP) { W->one = op == BASE ? act[f.env].lim + 1 : 0; W->cut = act[f.env].cut; W->env = act[f.env].up; }
        else { prepared: W->one = 0;    /* A writer's file steps in its own activation, including when supplied by an argument. */
          if (nd[W->v].trusted && foreign != UINT32_MAX && !writers_own(W->env)) {
            W->env = again(W->env, 0); act[W->env].recipe = W->v; act[W->env].since = foreign; } }
        if (act[W->env].since == foreign && foreign_node(W->v)) stray(W->env);
        W->x = W->v; W->mode = M_EVAL; break; }
      if (op == AFTER) {                  /* a call held back until every choice now open is closed; a fail that */
        if (!recipe_of(a[0])) { fault(S_NOT_A_RECIPE); break; }                /* returns past here first drops it */
        if (!ncp) op = CALL;
        else {
          for (uint32_t j = 1; j < c; j++) if (!a[j]) a[0] = 0;
          if (!a[0]) { nothing_as(S_NOTHING_IN); break; }
          room(A_AFTER, (uint64_t)nafter + c + 1); aft[nafter++] = c; memcpy(aft + nafter, a, sizeof(H) * c); nafter += c;
          W->v = E(YES); break;
        }
      }
      if (op == CALL) {                 /* a binding as (bound e) gives it: the entry's newest, as the top sees it, applied in its own view */
        if (nd[a[0]].bp == E(BINDING) && (b = bound(KID(a[0], 0), 0, ~0ull)) && apply(b, ~0ull, a + 1, c - 1, f.env, 0)) break;
        const H *full; uint32_t n, d = act[f.env].charged; uint64_t on = act[f.env].lim;    /* a recipe whose code declined is charged its own walk */
        H to = callee(a[0], a + 1, c - 1, &full, &n);    /* a call its own code declined runs wholly on what lies beneath that code */
        if (!to) { fault(S_NOT_A_RECIPE); break; }
        if (!nd[to].trusted) stray(f.env);              /* a recipe no writer's file holds */
        uint32_t of = quiet() ? fr[W->hand].i : 0, by = fr[W->hand].env; if (of && fr[W->hand].aux == ASIDE_COMPARE && a[0] == B(of)->impl && act[f.env].recipe == act[fr[W->hand].mact].recipe) f.aux = on = sees_of(of, act[by].lim, by) | (act[by].lim & COOL);   /* the walk a comparison asks for sees what the binding it compares sees: the call its own recipe makes, and none beneath that */
        for (lim = f.aux; (b = bound(to, 0, lim)) && !apply(b, lim, full, n, f.env, 0); b = 0) { d = b; lim = under(b, lim); on = (lim & ~OWN) | (on & OWN); }
        if (b) break;
        if (d && d == act[f.env].charged && a[0] == act[f.env].recipe && B(d)->impl == a[0]) B(d)->uses += !quiet();
        uint32_t up = act[f.env].up, cut = act[f.env].cut; last(up);
        W->env = enter(a[0], full, n, on, up, cut, d); act[W->env].since = since_for(a[0], f.env); W->cut = ncp; W->x = KID(to, 0); W->mode = M_EVAL; break;
      }
      if (op == NATIVE_OP) {              /* code for a target this processor does not run is run by what its blueprint */
        if (c && passed(a[0], a + 1, c - 1, 0)) break;                                               /* (a row of effects passed over) */
        b = c && code_target(a[0]) && !local_code(a[0]) ? bound(nd[a[0]].bp, 0, f.aux) : 0;       /* is bound to, given the leaf */
        if (b && nd[B(b)->impl].comp) {                                                           /* and the list of the values */
          H two[2] = { a[0], mk(1, E(LIST), a + 1, c - 1, &why) };
          if (!two[1]) fault(why); else apply(b, f.aux, two, 2, f.env, 0);
          break; }
        Status result = execute_code(a[0], a + 1, c - 1, 0, f.env, 1, NULL, 0);
        if (result == S_KIND || result == S_ARITY) fault(result);
        else if (result == S_NO_PATH) W->mode = M_FAILED;
        else if (result != S_OK && result != S_FAULT) nothing_as(result);
        break;
      }
      if (op > LAST) { fault(S_KIND); break; }       /* an entry only code ran, and the code declined these values */
      base(op, a, c, f.env, f.node); if (op == AT && shared && !ncp && nn > sw) commit(); break; }  /* Resolve the number first so forwarding updates W->v. */
    default: die("the cell of frame left a frame it takes itself");
    }
    } break; }
  case M_FAILED: { charged->steps++; tick();
    if (!ncp) { if (!W->reason) W->reason = notice(S_NO_PATH); W->v = 0; W->outcome = '0'; W->mode = M_DONE; return; }
    ChoicePoint *q = &cp[ncp-1]; W->at = q->node; W->v = 0;      /* a fail carries no answer: what the failed path last answered is not kept */
    void *fn = cell_leaf(E(CHOICE_POINT)); Ret r; rewriting(q->mroom); code_back(q->mbind);
    int64_t arg[8] = { ncp - 1, 0, 0, 0, 0, 0, (int64_t)(intptr_t)fb, 1 };   /* the leaf the seed holds in the cell of choice-point puts back */
    if (!fn || (r = host.call(fn, arg)).k || r.v != (int64_t)ncp - 1 || nfr != q->mfr || nbind != q->mbind || nrtrail != q->mroom || ntrail < q->mtrail)   /* what lies below */
      die("the cell of choice-point holds no restore for this processor, or it did not restore the choice");   /* the nodes, or the process ends */
    reclaim(q);   /* the leaf left one entry a noted key, the last; with nothing made it gives back the rooms only, else each kept note stands in its cell, moved with it */
    if (q->all == CHOICE_RESUME) { uint64_t at = (uint64_t)q->i * 8; ncp--; again_in(at); break; }
    if (q->all == CHOICE_PASS) { ncp--; break; }  /* what a walked run had left of the answers to pass goes with it */
    if (q->all == CHOICE_COUNT) { ncp--; W->mode = M_RET;
      if (q->coll >> 31) nothing_as(S_RANGE); else W->v = mki((int64_t)((uint64_t)q->coll << 32 | q->i)); break; }
    if (q->all == 3) {                    /* a range: its next integer, and the choice closes with the last */
      int64_t m = 0, n = 0; geti((H)q->i, &m); geti((H)q->coll, &n);
      if (q->k && fr[q->k].t == F_ALL && fr[q->k].i) {   /* Only the counter sees the remaining range. */
        ChoicePoint *sum = &cp[fr[q->k].i-1]; uint64_t before = (uint64_t)sum->coll << 32 | sum->i, more = (uint64_t)n - (uint64_t)m;
        uint64_t total = more > INT64_MAX || before > INT64_MAX - more ? 1ull << 63 : before + more;
        sum->i = (uint32_t)total; sum->coll = (uint32_t)(total >> 32); ncp--; break; }
      W->v = (H)q->i; if (m + 1 < n) { q->i = mki(m + 1);
        if (fb->me.top && ncp > 1 && cp[ncp-2].all == CHOICE_COUNT && ncoll == q->mcoll && ntrail == q->mtrail)
          look += FB_PAGE / sizeof(Node) / 2; else if (fb->me.top) rise(q); } else ncp--;   /* counted inputs go back by the page */
      W->mode = M_RET; break;
    }
    if (q->all == 2) { H x = q->node;    /* the first answer, or every delivery through the terminal event */
      if (nd[x].n == 1) W->v = q->coll ? q->coll : seen_as(S_NOTHING, W->reason ? W->reason : notice(S_NO_PATH));
      else { W->reason = 0; W->v = gathered(q->mcoll, 0);
        if (q->coll) { H row[] = { KID(q->coll, 0), KID(q->coll, 1), W->v }; W->v = mk(1, E(OUTCOME), row, 3, &why); }
        if (nd[x].n == 3) { int64_t runs = 0; geti(KID(x, 2), &runs); gather(0);
          if (++q->i < runs) { q->coll = 0; rise(q);   /* the next restore cannot revoke a completed invocation */
            W->k = push(F_OUTCOME, x, ncoll, W->env, W->cut, W->k, 0, ncp - 1); W->cut = ncp; W->x = KID(x, 0); W->mode = M_EVAL; break; }
          W->v = gathered(ncoll - q->i, 0); } }
      ncp--; W->reason = 0; W->mode = M_RET; break; }
    if (q->all) { W->v = gathered(q->i, q->coll); ncp--; W->mode = M_RET; break; }
    W->x = KID(q->node, q->i); W->cut = ncp - 1; W->mode = M_EVAL;
    if (q->i + 1 >= nd[q->node].n) ncp--; else { q->i++; q->by = W->at; if (fb->me.top) rise(q); }
    break; }
  case M_FAULT: { charged->steps++; tick();
    uint32_t j = W->k, a = W->env;                    /* an all's frame keeps the way out of it in vals; its own k is nothing */
    while (j && fr[j].t != F_RECOVER && fr[j].t != F_OUTCOME) j = fr[j].t == F_ALL ? fr[j].vals : fr[j].k;
    if (!j && !quiet() && in_cell(fault_at) > E(NO)) {   /* a fault nothing recovers is handed to the node the cell of walked.fault holds (not nothing, not no), at the call it met: the frames of that call and those it made are given back down to the */
      for (j = W->k; j && fr[j].env >= W->env; j = fr[j].t == F_ALL ? fr[j].vals : fr[j].k) a = fr[j].env;   /* frame its answer goes to, with the */
      while (ncp && cp[ncp-1].mfr > j) ncp--; nfr = j + 1;   /* choices the call opened; the frame holds the faulted node, the call's activation and the reason, */
      W->hand = W->k = push(F_ASIDE, W->x, a, fr[j].env, W->cut, W->reason, j, ASIDE_HAND); W->x = held[fault_at]; W->env = 0; W->cut = ncp; W->mode = M_EVAL; break; }   /* and what that node answers is the call's */
    if (!j) { W->v = 0; W->outcome = 'f'; W->mode = M_DONE; return; }
    Frame f = fr[j];
    if (f.t == F_OUTCOME) { if (ncp <= f.aux) die("an outcome's choice was closed under it");
      cp[f.aux].coll = seen_as(S_FAULT, W->reason); if (nd[f.node].n == 1) ncoll = f.i; ncp = f.aux + 1; W->mode = M_FAILED; break; }
    while (ncp && cp[ncp-1].mfr > j) ncp--;   /* the choices the body opened close, though a cut in it closed older ones */
    nfr = j; if (f.mlink < nlink) nlink = f.mlink;     /* the faulted body's frames, values and calls are given back, */
    if (f.mact < nact) { nargp = act[f.mact].off; nact = f.mact; }
    nafter = f.i;                         /* what the faulted body held back is dropped with it */
    uint32_t kept = f.vals;   /* a handler can revoke an unfinished all, but cannot recall a delivery */
    for (uint32_t i = kept; i < ncoll; i++) if (!coll[i].id) coll[kept++] = coll[i];
    ncoll = kept;
    W->k = push(F_HANDLER, W->reason, 0, f.env, f.cut, 0, f.k, 0);      /* and the handler takes the recover's frame */
    W->env = f.env; W->cut = f.cut; W->x = KID(f.node, 1); W->mode = M_EVAL; break; }
  default: return;
  } }
}

static void run(H top) { int64_t t = h_profile_clock(); uint64_t from = W->step; cell_leaf(E(CHOICE_POINT)); walking = 1; walk(top); walking = 0; if (shared && !ncp && nn > sw) commit(); fb->me.trodden += W->step - from; fb->me.timed += (uint64_t)(h_profile_clock() - t); }   /* timed: the clock's time in runs; what a member still holds as working is settled, its answer forwarded; the restore a fail runs is born first, with no choice open, as born inside a fail it would take the trail, and an outcome taking a full trail's fault would fail into it again */
/* A finalizer runs above the original result. Its own failure cannot replace that result. */
static void finalize(H action) {
  Machine m = *W; ntk = ntb = nafter = 0; run(action); m.ncode = W->ncode; m.ids = W->ids; *W = m;
}
/* ---- commands: a program is run, and everything else is a program -------------------------- */
#define SAYS(s) ((s) ? status_words[s] : "")   /* S_OK says nothing */
static H notice(Status status) { if (!numeric_io) return txt(SAYS(status));
  uint8_t ordinal[8] = { (uint8_t)status, 0, 0, 0, 3, 0, 2, 16 }; Status why;
  return mk(0, ROOT, ordinal, sizeof ordinal, &why);
}
static H file_records(const char *path, int seed, Status *why) {      /* a node file: its records */ size_t len; uint8_t *b = load(path, &len);
  H x = read_nodes(b, len, why, seed); ntext = (uint64_t)(b - text); return x;  /* decoded nodes own their bytes */
}
static H file_node(const char *path) { Status why; H x = file_records(path, 0, &why);
  if (!x) { say("refused ", SAYS(why)); exit(1); }
  read_seen(path, 0, 0, 0, x); return x;                  /* a start file is checked by the node it reads to */
}
/* A program's loads are its start, after the files the run is given: region/rest.ck spreads the start (spread), its leading
 * `(step (read (file "p")))` as files of their own, so any program that begins with them enters one image, and its nodes up to
 * the last other load before its last node as one part named by its path, so what it loads in any form is held by its image and
 * chosen. A node after its last load waits and serves as the program. A file given as a stream (`/dev/..`) comes after the loads. */
static int program_skip, program_lead; static const char *program_path;   /* how many of the program's first nodes its start steps as files; and up to its last load */
static H program_node(const char *path, int from, int to) {   /* the program's nodes from one to before another (0: its end) */
  H x = file_node(path); if (!from && !to) return x;
  uint64_t n = (to ? (uint64_t)to : nd[x].n) - (uint64_t)from; H *rest = talloc(n * sizeof *rest); Status why;
  for (uint64_t i = 0; i < n; i++) rest[i] = KID(x, (uint64_t)from + i);
  return mk(1, E(SEQ), rest, n, &why);   /* a seq has no rule and these parts are a node's: it is never refused */
}
/* The numeric port accepts resolved content ids. A frozen graph already contains its links. */
static const uint8_t ice_header[8] = { 67, 75, 73, 67, 69, 49, 10, 0 };
static H open_image(const uint8_t *p, size_t n, Status *why) {
  *why = S_IMAGE;
  if (n < 8 || memcmp(p, ice_header, 8)) return 0;
  H last = 0;
  for (size_t i = 8; i < n;) {
    if (n - i < 4) { *why = S_SHORT; return 0; }
    size_t len = LE4(p + i); i += 4;
    if (len > n - i) { *why = S_SHORT; return 0; }
    if (!(last = from_bytes(p + i, len, why))) return 0;
    i += len;
  }
  if (!last || !nd[last].comp || catn(nd[last].bp) != INT64_C(0x1002000400000001)
      || nd[last].n != 2 || nd[KID(last, 1)].bp != E(LIST)) { *why = S_IMAGE; return 0; }
  return last;
}
/* region/rest.ck checks the start and its reads before the region maps any pages.
 * The process keeps its own words (FB_OWN) across the mapping. */
typedef struct { uint64_t off, n, at; int64_t fd; } Extent;   /* n bytes of the region at off, in the file fd at at */
static uint64_t text_base; static const char *rest_path; static char rest_buf[PATH_MAX];
static void read_seen(const char *path, uint64_t at, uint64_t n, H name, H content) {   /* a file the start read */
  if (!reading) return;   /* a file read again for the same bytes is the one read (nodes of the same bytes are one node), so a start may load a package twice */
  for (uint32_t i = 0; i < nreads; i++) if (reads[i].name == name && reads[i].content == content && reads[i].at == at && reads[i].n == n && (path ? reads[i].path && !strcmp(reads[i].path, path) : !reads[i].path)) return;
  if (!path && !content) { fb->me.taken++; return; }                 /* a file not there is not a file the image can check; */
  if (nreads == nreads_cap) { uint32_t cap = nreads_cap ? 2 * nreads_cap : 64; Read *more = realloc(reads, cap * sizeof *reads);
    if (!more) { fb->me.taken++; return; }                             /* no memory to name the files it read: the start is not saved, and `taken` says so */
    reads = more; nreads_cap = cap; }
                                                                       /* one read under a choice stays read when the choice is given back */
  reads[nreads++] = (Read){ path, at, n, name, content };
}
#define OWN_SIZE(w) + sizeof(w)
#define OWN_KEEP(w) memcpy(k, &(w), sizeof(w)); k += sizeof(w);
#define OWN_PUT(w) memcpy(&(w), k, sizeof(w)); k += sizeof(w);
#define OWN_ZERO(w) memset(&(w), 0, sizeof(w));
#define OWN_HIT(w) hit |= o < (uint64_t)((uint8_t *)&(w) - (uint8_t *)fb) + sizeof(w) && (uint64_t)((uint8_t *)&(w) - (uint8_t *)fb) < o + n;
static uint8_t own_words[0 FB_OWN(OWN_SIZE)];
static void keep_own(void) { uint8_t *k = own_words; FB_OWN(OWN_KEEP) } static void put_own(void) { uint8_t *k = own_words; FB_OWN(OWN_PUT) }
static int headed(int fd, uint64_t to, uint64_t n, uint64_t from) {   /* the head as zeros, or as an image holds it, made aside: who watches the region finds the process's own words true at any moment */
  static Head h; Head *is = fb; if (fd < 0) memset(&h, 0, sizeof h); else h = *fb;
  int whole = fd < 0 || pread(fd, (uint8_t *)&h + to, (size_t)n, (off_t)from) == (ssize_t)n; fb = &h; put_own(); fb = is; *fb = h; return whole; }
static void own_in(uint8_t *copy, uint64_t text) {   /* the process's own words in a copy of its region: 0, with its text at text, or as they were kept */
  Head *f = fb; Substrate *b = sub; Lane *l = ln; fb = (Head *)copy; sub = (Substrate *)(copy + share); ln = (Lane *)(copy + off[SA(S_LANES)]);
  if (text) { FB_OWN(OWN_ZERO) N(A_TEXT) = fb->a[A_TEXT].peak = text; } else put_own(); fb = f; sub = b; ln = l; }
#define KEPT_IN(w) hit |= o >= (uint64_t)((uint8_t *)&(w) < (uint8_t *)sub ? 0 : share) + (w).off && o + n <= (uint64_t)((uint8_t *)&(w) < (uint8_t *)sub ? 0 : share) + (w).off + (w).cap * (w).size;
static int as_saved(uint64_t o, uint64_t n) {   /* bytes an image keeps as they were: the heads and the areas of fb.kept, but the process's own words */
  int hit = o + n <= sizeof(Head) || (o >= share && o + n <= share + sizeof(Substrate)); FB_KEPT(KEPT_IN)
  if (!hit) return 0;
  hit = 0; FB_OWN(OWN_HIT) return !hit;
}
static void zeroed(uint8_t *p, uint64_t n) {   /* zeros again: whole pages among many go back to the host and are not resident, but a region others see keeps its object */
  if (p == (uint8_t *)fb) { headed(-1, 0, 0, 0); return; }
#ifdef __CYGWIN__
  if (sparse_base) { memset(p, 0, (size_t)n); return; }
#endif
  uint8_t *low = (uint8_t *)(((uintptr_t)p + FB_PAGE - 1) & ~(uintptr_t)(FB_PAGE - 1)), *high = (uint8_t *)(((uintptr_t)p + n) & ~(uintptr_t)(FB_PAGE - 1));
  if (!seen_name && n >= 1u << 16 && mmap(low, (size_t)(high - low), PROT_READ | PROT_WRITE, MAP_SHARED | MAP_ANON | MAP_FIXED, -1, 0) != MAP_FAILED) {
    memset(p, 0, (size_t)(low - p)); memset(high, 0, (size_t)(p + n - high)); }
  else memset(p, 0, (size_t)n);
}
static void written_pages(void (*on)(uint8_t *, uint64_t), int skip) {   /* every page this process wrote, but the stack's and skip's, and the heads */
  for (int i = 0; i < A_COUNT + S_COUNT; i++) {
    if (i == A_STACK || i == skip || (shared && (i >= A_COUNT || LANED[i]))) continue;   /* the named substrate owns its tables, including the member lane */
    Area *a = AR(i); uint8_t *b = (uint8_t *)fb + (i < A_COUNT ? 0 : share) + a->off; uint64_t m = a->peak > a->n ? a->peak : a->n, hue = a->off % FB_PAGE;
    if (i < A_COUNT && L[i].reserve == FB_HANDLES) { for (uint64_t j = 0; j <= (hue + L[i].size * a->n) / FB_PAGE; j++) if (tbits[(PAGE_KEY(i,bit) + j) >> 3] >> ((PAGE_KEY(i,bit) + j) & 7) & 1) on(b - hue + j * FB_PAGE, FB_PAGE); }
    else on(b, m * a->size);
  }
  on((uint8_t *)fb, sizeof(Head)); if (!shared) on((uint8_t *)sub, sizeof(Substrate));
}
static void wipe(void) { written_pages(zeroed, A_TEXT); }   /* every page written, but the stack's and the text's, is zero again */
/* Asked by a '?' in its row of /ck.seen, a region with no name takes /ck.pid.<pid> (spec/framebuffer.md, "The processes seen"). */
static uint8_t *copy_to; static char asked_name[32]; static void copied(uint8_t *p, uint64_t n) { memcpy(copy_to + (p - (uint8_t *)fb), p, (size_t)n); }
static void published(void) { uint64_t n = off[A_STACK] - FB_PAGE; snprintf(asked_name, sizeof asked_name, "/ck.pid.%d", (int)getpid()); shm_unlink(asked_name);
  int fd = shm_open(asked_name, O_CREAT | O_EXCL | O_RDWR, 0600);
#ifdef __CYGWIN__
  if (fd >= 0 && (copy_to = win_view(fd, at, 1, 1, NULL)) != MAP_FAILED) {
    written_pages(copied, A_STACK);
    if (!VirtualFree(fb, 0, 0x8000) || win_view(fd, n, 1, 0, fb) != fb) die("cannot publish framebuffer");
    sparse_base = sparse_end = 0; seen_name = asked_name; UnmapViewOfFile(copy_to);
  }
#else
  copy_to = fd < 0 || ftruncate(fd, (off_t)at) ? MAP_FAILED : mmap(NULL, (size_t)n, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
  if (copy_to != MAP_FAILED) { written_pages(copied, A_STACK); if (mmap(fb, (size_t)n, PROT_READ | PROT_WRITE, MAP_SHARED | MAP_FIXED, fd, 0) == fb) seen_name = asked_name; munmap(copy_to, (size_t)n); }
#endif
  if (!seen_name) shm_unlink(asked_name); snprintf(seen_slot->name, sizeof seen_slot->name, "%s", seen_name ? seen_name : ""); close(fd);   /* a failure leaves no name */
}
/* A start that will not use an image begins as fb_open left the region; what a look at an image did is gone. */
static void fresh(Area t) { keep_own(); wipe(); put_own(); fb_reset(); fb->a[A_TEXT] = t; }
static void image_load(const Extent *e, uint32_t n) {   /* the pages over a region made zero, in their order: an image's base, then those that differ from it */
  keep_own(); wipe();
  for (uint32_t i = 0; i < n; i++) {
    int fd = (int)e[i].fd; uint64_t h = !seen_name || e[i].off >= sizeof(Head) ? 0 : e[i].n < sizeof(Head) - e[i].off ? e[i].n : sizeof(Head) - e[i].off;
    if (h && !headed(fd, e[i].off, h, e[i].at)) die("an image's head could not be read");
#ifdef __CYGWIN__
    if ((!seen_name && !VirtualAlloc((uint8_t *)fb + e[i].off, e[i].n, MEM_COMMIT, PAGE_READWRITE)) ||
        pread_all(fd, (uint8_t *)fb + e[i].off + h, e[i].n - h, e[i].at + h) != e[i].n - h) die("an image could not be read");
#else
    if (seen_name ? pread(fd, (uint8_t *)fb + e[i].off + h, (size_t)(e[i].n - h), (off_t)(e[i].at + h)) != (ssize_t)(e[i].n - h)     /* a region others see is filled */
        : mmap((uint8_t *)fb + e[i].off, (size_t)e[i].n, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_FIXED, fd, (off_t)e[i].at) == MAP_FAILED) die("an image could not be mapped");
#endif
    if (i + 1 == n || e[i + 1].fd != e[i].fd) close(fd); }
  put_own();
}
/* What region/rest.ck is told of a start, a record of rest.told: the port, the start's paths, the layout's facts, which the
 * seed carries as its second part, and the executable's folder, where the files it reads lie. It finds the executable's identity itself. */
static H facts(void) { return in_cell(catalogue(REST_TOLD)); }   /* the seed's facts, in the cell of rest.told: an image carries them */
static int optional;                                       /* how many of the start's first files it may begin without */
static H told(int n, char **paths) {
  Status why; H g[6], seed = facts(); if (!n || !rest_path || !seed) return 0;
  H *v = in_hand((uint64_t)n);
  for (int i = 0; i < n; i++) v[i] = txt(paths[i]);
  g[0] = mki(numeric_io + 2 * ported); g[1] = mk(1, E(LIST), v, (uint64_t)n, &why); g[2] = seed; g[3] = txt(home); g[4] = mki(optional);
  g[5] = program_path ? txt(program_path) : E(NO);         /* the program whose loads region/rest.ck spreads into the start, or none */
  return mk(1, catalogue(REST_TOLD), g, 6, &why);
}
/* The answer line: a word and the node's canonical print, made by the recipe form/print.ck beside the executable answers.
 * It runs after the program, in its region, on the bootstrap's code alone, so nothing the program bound is seen, and
 * nothing it held back for later runs; the machine then shows the program's end again. */
static void show(int fd, const char *word, H v) {
  answering = 1; Status why; if (v && v == full_at[full]) { H p[3] = { KID(v, 0), KID(v, 1), mki((int64_t)AR(full)->n) }; v = mk(1, E(LIST), p, 3, &why); }   /* full: the area and how much it held */
  char path[PATH_MAX]; Machine m = *W; uint64_t later = nafter, was = top; H q[2] = { 0, v ? mk(1, E(QUOTE), &v, 1, &why) : 0 }, t;
  beside(path, "form/print.ck"); nafter = 0; top = 0; if ((q[0] = file_records(path, 0, &why))) run(q[0]);
  if (q[0] && q[1] && W->outcome == 'n') { q[0] = W->v; run(mk(1, E(CALL), q, 2, &why)); }
  t = q[0] && q[1] && W->outcome == 'n' && !nd[W->v].comp ? W->v : 0; m.ncode = W->ncode; m.ids = W->ids; *W = m; nafter = later; top = was; answering = 0;
  if (!t) die("form/print.ck beside the executable did not print the answer");
  put(fd, word); if (!send_fd(fd, bytes + nd[t].off, nd[t].n)) exit(2); put(fd, "\n");
}
/* region/rest.ck, run: its recipes. The file and the bytes it gave are kept, for the saver's check. */
static H rest_read;
static H rest_load(void) {
  size_t len; Status why; uint8_t *b = load(rest_path, &len); H r = read_nodes(b, len, &why, 0), p[2] = { txt(rest_path), mk(0, E(BYTES), b, len, &why) };
  if (!hidden) for (uint32_t i = 0; i < nbind; i++) { long long n = catn(bd[i].entry); if (n >= 0 && n < SEEDED) bykey[bd[i].entry] &= ~PM; }   /* the saver runs on the bootstrap's operations, whatever the start bound over them; the region is put back after */
  rest_read = mk(1, E(LIST), p, 2, &why); if (r) run(r);
  return r && W->outcome == 'n' && nd[W->v].comp && nd[W->v].n == 3 ? W->v : 0;
}
static H turn(H *q, uint32_t n) {        /* q[0] called with the rest, each as it is: its answer, or nothing */
  Status w; for (uint32_t i = 0; i < n; i++) q[i] = mk(1, E(QUOTE), &q[i], 1, &w);
  run(mk(1, E(CALL), q, n, &w)); return W->outcome == 'n' ? W->v : 0;
}
static H rest_call(H v, int w, H *a, uint32_t n) {        /* recipe w of them, called with a */
  H q[8], r; if (!v || n > 7) return 0;
  q[0] = KID(v, w); for (uint32_t i = 0; i < n; i++) q[i + 1] = a[i];
  r = turn(q, n + 1);
  if (W->outcome == 'f') show(2, "region/rest.ck faulted: ", W->reason ? W->reason : E(NO));   /* a mistake of the saver is seen, not taken for no image */
  return r;
}
static int spent(void) { return W->outcome != 'n' && W->reason == full_at[full]; }   /* a region that is full takes no more */
/* The run that takes the mark away is the one that trims; what is written after that marks again. A trim that dies waits for the next mark. */
static void kept_trimmed(void) {
  char path[PATH_MAX]; Status why; struct stat mark; unsigned due = 0; const char *dirs[] = { kept_at, kept_code[0], kept_code[1] };
  for (int i = 0; i < 3; i++) if (trim_path(path, dirs[i]) && !lstat(path, &mark) && S_ISDIR(mark.st_mode)) due |= 1u << i;
  if (!due || spent() || !rest_path || snprintf(path, sizeof path, "%sregion/trim.ck", home) >= (int)sizeof path || access(path, R_OK)) return;
  Stood before = stood(); Machine m = *W; hidden = nbind; top = OWN | PM; H seed = facts(), v = rest_load(), h = v ? rest_call(v, 2, &seed, 1) : 0;
  H t = h ? file_records(path, 0, &why) : 0;
  if (t) run(t);
  t = t && W->outcome == 'n' && nd[W->v].comp && nd[W->v].n == 1 ? W->v : 0;
  for (int i = 0; t && i < 3; i++) if ((due & (1u << i)) && trim_path(path, dirs[i]) && !rmdir(path)) {
    H a[3] = { h, txt(dirs[i]), mki(kept_most[i]) }; if (!rest_call(t, 0, a, 3)) written_cache(dirs[i]); else if (!i) tallied(1); }
  restood(&before); hidden = 0; top = ~COOL; m.ncode = W->ncode; m.ids = W->ids; *W = m;
}
/* region/rest.ck checks the catalogue, layout and reads. Map its answer and replace the files with the spread start.
 * Return the number entered (0 for a miss, -1 without a cache). skip counts omitted optional files. */
static int image_enter(int *n, char ***files, int start, char *entered, int *skip) {
  Area t = fb->a[A_TEXT]; H g = told(*n, *files + start), r = g ? rest_call(rest_load(), 0, &g, 1) : 0; int64_t k = 0, fd = -1, v[4], s = optional;
  uint32_t parts = r && nd[r].comp ? (uint32_t)nd[r].n : 0; H spread = parts ? KID(r, --parts) : 0, ps = spread && nd[spread].comp && nd[spread].n == 3 ? KID(spread, 0) : 0;
  if (ps && nd[ps].comp && geti(KID(spread, 1), &v[0]) && geti(KID(spread, 2), &v[1])) {
    char **w = malloc(((size_t)start + nd[ps].n) * sizeof *w); if (!w) die("no memory for the start's files"); memcpy(w, *files, (size_t)start * sizeof *w);
    for (uint64_t i = 0; i < nd[ps].n; i++) w[start + i] = strndup((const char *)bytes + nd[KID(ps, i)].off, nd[KID(ps, i)].n);
    *files = w; *n = (int)nd[ps].n; program_skip = (int)v[0]; program_lead = (int)v[1]; }
  H kept = parts ? KID(r, --parts) : 0;
  if (kept && nd[kept].comp && nd[kept].n == 5 && !nd[KID(kept, 0)].comp && nd[KID(kept, 0)].n < PATH_MAX && nd[KID(kept, 1)].comp && nd[KID(kept, 1)].n == 3) {
    cstr(kept_at, KID(kept, 0));   /* a budget that is no number keeps nothing past it */
    for (int i = 0; i < 3; i++) { H code = KID(kept, 2 + i); geti(KID(KID(kept, 1), i), &kept_most[i]); if (nd[code].bp == E(TEXT) && nd[code].n < PATH_MAX) cstr(kept_code[i], code); } }
  if (!parts || !geti(KID(r, parts - 1), &s) || s < 0 || s > optional) s = optional;
  *skip = (int)s;
  if (!g) return -1;
  if ((parts == 6 || parts == 8) && geti(KID(r, 0), &k) && k > 0 && geti(KID(r, 1), &fd) && !nd[KID(r, 2)].comp && nd[KID(r, 2)].n < PATH_MAX
      && nd[KID(r, parts - 2)].comp) {
    H es = KID(r, 3), bs = parts == 8 ? KID(r, 5) : 0, stood = KID(r, parts - 2); uint64_t nb = bs ? nd[bs].n : 0, m = nb + nd[es].n; Extent *e = talloc((size_t)m * sizeof *e);
    if (bs && !geti(KID(r, 4), &v[3])) die("an image's base is not a file");   /* an image over a base: the base's extents first */
    for (uint64_t i = 0; i < m; i++) { H x = i < nb ? KID(bs, i) : KID(es, i - nb); if (i == nb) v[3] = fd;
      for (int j = 0; j < 3; j++) if (!geti(KID(x, j), &v[j])) die("an image's extents are not numbers");
      e[i] = (Extent){ (uint64_t)v[0], (uint64_t)v[1], (uint64_t)v[2], v[3] }; }
    cstr(entered, KID(r, 2));
    for (uint64_t i = 0; i < nd[stood].n; i++) { H f = KID(stood, i); char at[PATH_MAX]; int o;   /* the files it stands on, as a read names them, */
      if (nd[f].comp || nd[f].n >= sizeof at) continue;                                              /* before its pages are over these nodes */
      cstr(at, f); o = open(at, O_RDONLY); read_noted(o, at); if (o >= 0) close(o); }
    image_load(e, (uint32_t)m); return (int)k; }
  fresh(t); return parts ? 0 : -1;                            /* as if no image had been looked at */
}
typedef struct { uint8_t *snap; uint64_t top, from[A_COUNT + S_COUNT + 2], to[A_COUNT + S_COUNT + 2]; int m, k, later; uint32_t c; } Rest;   /* the pages the region occupies: at rest, the process's own words are 0 and the text is as before the start */
static Rest rested = { .snap = MAP_FAILED }, now_rest = { .snap = MAP_FAILED };   /* the longest part at rest; the region at its save */
static void copy_pages(Rest *s, uint8_t *dst, const uint8_t *src) {
  for (int i = 0; i < s->m; i++) {
    uint64_t at = s->from[i]; size_t n = (size_t)(s->to[i] - at);
#ifdef __APPLE__
    if ((dst == s->snap || !seen_name) && vm_copy(mach_task_self(), (vm_address_t)(src + at), n, (vm_address_t)(dst + at)) == KERN_SUCCESS) continue;
#endif
    memcpy(dst + at, src + at, n); }
}
static int snapshot(Rest *s, int at_rest) {
  uint64_t *from = s->from, *to = s->to; int m = 2, got = 0; s->top = off[A_STACK] - FB_PAGE; s->snap = MAP_FAILED;
  from[0] = 0; to[0] = FB_PAGE; from[1] = share; to[1] = share + FB_PAGE;   /* where the region holds anything: the heads and what each area uses */
  for (int i = 0; i < A_COUNT + S_COUNT; i++) { const Area *a = AR(i); uint64_t b = (i < A_COUNT ? 0 : share) + a->off;
    if (i != A_STACK && i != A_TEXT && a->n) { from[m] = b / FB_PAGE * FB_PAGE; to[m++] = pages_for(b + a->n * a->size); } }
  for (int i = 1; i < m; i++) for (int j = i; j > 0 && from[j] < from[j-1]; j--) { uint64_t f = from[j], t = to[j]; from[j] = from[j-1]; to[j] = to[j-1]; from[j-1] = f; to[j-1] = t; }
  s->m = m;
#ifndef __CYGWIN__
  s->snap = mmap(NULL, (size_t)s->top, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON | MAP_NORESERVE, -1, 0);
  got = s->snap != MAP_FAILED;
#else
  s->snap = VirtualAlloc((void *)(s == &rested ? 0x400000000000ULL : 0x480000000000ULL), s->top, MEM_RESERVE, PAGE_READWRITE);
  got = s->snap != NULL;
  for (int i = 0; got && i < m; i++) got = VirtualAlloc(s->snap + from[i], to[i] - from[i], MEM_COMMIT, PAGE_READWRITE) != NULL;
  if (!got) { if (s->snap) VirtualFree(s->snap, 0, 0x8000); s->snap = MAP_FAILED; }
#endif
  if (got) { copy_pages(s, s->snap, (uint8_t *)fb); if (at_rest) own_in(s->snap, text_base); }
  return got;
}
static void put_back(Rest *s) {
  look = 0; unit_watch = -1; keep_own(); wipe(); own_in(s->snap, 0);
  copy_pages(s, (uint8_t *)fb, s->snap);
}
static void let_go(Rest *s) {
  if (s->snap == MAP_FAILED) return;
#ifdef __CYGWIN__
  VirtualFree(s->snap, 0, 0x8000);
#else
  munmap(s->snap, (size_t)s->top);
#endif
  s->snap = MAP_FAILED;
}
/* A part of the start is over and nothing is open: what was given back above each area's count is given back to the host
 * too, as zeros, no longer resident and no longer charged, so a start run here holds what one entered from its image holds. */
static void settle(void) {
  if (shared) return;                                       /* a member's areas are the substrate's, charged there */
  for (int i = 0; i < A_COUNT + S_COUNT; i++) {
    Area *a = AR(i); if (i == A_STACK || i == A_TEXT || i == A_TOUCHED || (i < A_COUNT && L[i].reserve == FB_HANDLES) || a->peak <= a->n) continue;
    zeroed((uint8_t *)fb + (i < A_COUNT ? 0 : share) + a->off + a->n * a->size, (a->peak - a->n) * a->size); machine_takes(area_extent(a, a->peak), area_extent(a, a->n)); a->peak = a->n; }
}
static int can_rest(void) { return !fb->me.taken && !nafter && !nout && !nnoted && !N(A_ASKED) && !N(A_ANSWERED) && !shared && rest_path; }
/* A part of the start is over: when it is at rest its pages are copied, in place of an earlier part's, and nothing is written yet. */
static void image_rest(int k) {
  if (nn > sw) commit();
  ntrail = nrtrail = 0;                                     /* no choice is open: nothing on the trails can be undone */
  rested.later = 1;                                         /* the region has gone on past the copy kept */
  if (!can_rest()) return;
  nborn = 0; W->ncode = 0; node_door = ret_door = UINT32_MAX; tcap = icap = 0; W->ids = 0;   /* no code born, no address of it kept, no working index: a later start makes them */
  settle();                                                 /* and none charged: the trails and those indexes are empty now */
  let_go(&rested);
  if (snapshot(&rested, 1)) { rested.k = k; rested.c = nreads; rested.later = 0; }
}
/* The start is over: the longest part that came to rest is saved, once, by region/rest.ck, which writes it from the copy and
 * hashes what that part read. The region then goes on as it was before the save: as a later start has it when that part
 * was the last, else as it is now. */
static int image_save(int n, char **paths, const char *prior, char *saved) {
  if (rested.snap == MAP_FAILED) return 0;
  Rest *back = rested.later ? &now_rest : &rested; int got = !rested.later || snapshot(&now_rest, 0);
  H *list = malloc(((size_t)rested.c + 1) * sizeof *list), pair[2], span[A_COUNT + S_COUNT + 2], q[6]; Status why; uint32_t c = 0;
  if (!list) got = 0;
  for (uint32_t i = 0; got && i < rested.c; i++) {          /* what that part read, each path with the bytes it gave */
    pair[0] = reads[i].path ? txt(reads[i].path) : reads[i].name; pair[1] = reads[i].content ? reads[i].content : mk(0, E(BYTES), text + reads[i].at, reads[i].n, &why);
    list[c++] = mk(1, E(LIST), pair, 2, &why); }
  for (int i = 0; got && i < rested.m; i++) { pair[0] = mki((int64_t)rested.from[i]); pair[1] = mki((int64_t)rested.to[i]); span[i] = mk(1, E(LIST), pair, 2, &why); }
  q[0] = mki((int64_t)(uintptr_t)rested.snap); q[1] = mk(1, E(LIST), span, (uint64_t)rested.m, &why); q[2] = mki(rested.k); q[3] = told(n, paths); q[5] = prior ? txt(prior) : E(NO);
  signal(SIGXFSZ, SIG_IGN);                                 /* a file too large is refused, not a signal */
  int was = reading; reading = 0;                           /* what the saver reads is not the start's: its nodes go with the pages below */
  H v = got && q[3] ? rest_load() : 0;                      /* region/rest.ck writes it */
  if (v) {
    list[c++] = rest_read; q[4] = mk(1, E(LIST), list, c, &why); H r = rest_call(v, 1, q, 6);
    if ((got = r && !nd[r].comp && nd[r].bp == E(TEXT) && nd[r].n < PATH_MAX)) { cstr(saved, r); } }
  else got = 0;
  reading = was;
  if (back->snap != MAP_FAILED) put_back(back);
  let_go(&now_rest); let_go(&rested); free(list);
  return got;
}
/* What a start leaves in the cell under the entry after runs once it is over, in this process, whether the start ran or
 * was entered: so a package's opening, the door, the device, the join, follows its loading and is not saved with it. */
static H after_seen;                      /* what the start's files left under after so far: each new one runs after the last */
static void after_join(void) { H now = in_cell(E(AFTER)), p[2] = { after_seen, now }; Status why;
  if (now && after_seen && now != after_seen) { now = held[E(AFTER)] = mk(1, E(SEQ), p, 2, &why); } after_seen = now; }
static int reborn(void) { H r = in_cell(E(AFTER)); return !r || (run(r), W->outcome == 'n'); }
/* A reply: the status, the value's id, the size of what follows, then the value's closure as records, each part before what holds it.
 * It is written at out when it fits in cap bytes, and its size answered either way. A part may lie in any lane, above its holder's too, so the closure is found from the value:
 * a node is listed once its blueprint and children are, in their order. A leaf of the port calls it as it calls the host. */
static int64_t ck_freeze(int64_t value, int64_t status, uint8_t *out, int64_t cap) {
  uint64_t size = sizeof ice_header, base = ntk, n = 0;
  if (!known(value)) return -1;           /* a leaf of a program may ask: a node this run does not see is no reply */
  room(A_GATHERING_CHILDREN, ntk + 1); tk[ntk++] = (H)value;
  while (ntk > base) {                    /* print-numbers: 1 while a node's parts are being listed, 2 once it is */
    H h = tk[ntk - 1]; Node *x = nd + h; touch(A_PRINT_NUMBERS, h);
    if (pnum[h]) { ntk--; if (pnum[h] == 1) { pnum[h] = 2; room(A_READER_OPENED, n + 1); opened[n++] = h; size += 4 + 33 + (x->comp ? (uint64_t)x->n * 32 : x->n); } continue; }
    pnum[h] = 1; room(A_GATHERING_CHILDREN, ntk + (x->comp ? x->n : 0) + 1);
    for (uint64_t j = x->comp ? x->n : 0; j-- > 0; ) if (KID(h, j) > ROOT && !(USED(A_PRINT_NUMBERS, KID(h, j)) && pnum[KID(h, j)])) tk[ntk++] = KID(h, j);
    if (x->bp > ROOT && !(USED(A_PRINT_NUMBERS, x->bp) && pnum[x->bp])) tk[ntk++] = x->bp;
  }
  if (size <= UINT32_MAX && cap > 0 && out && size + 37 <= (uint64_t)cap) {
    out[0] = (uint8_t)status; memcpy(out + 1, idof((H)value), 32); word_store(out + 33, 4, 0, size); out += 37;
    memcpy(out, ice_header, sizeof ice_header); out += sizeof ice_header;
    for (uint64_t i = 0; i < n; i++) { uint64_t mark = ntext; size_t len; uint8_t *record = cbytes(opened[i], &len); word_store(out, 4, 0, len); memcpy(out + 4, record, len); out += 4 + len; ntext = mark; }
  }
  for (uint64_t i = 0; i < n; i++) pnum[opened[i]] = 0;
  return size > UINT32_MAX ? -1 : (int64_t)size + 37;
}
/* The numeric port is the recipe of ice/port.ck beside the executable, built by form/port.ck. A call of it answers the reply to the
 * request before (a status and what to say, or nothing) and then reads the next, which it answers as a list of the node to run,
 * or answers the number the process leaves with. A request is run here, alone, since a choice open under it refuses the host. */
static int port(int status, H why) {
  char path[PATH_MAX]; Status w; int64_t rc = 2; beside(path, "ice/port.ck");
  H code = file_records(path, 0, &w), r = code ? turn((H[]){ code, why ? mki(status) : E(NO), why ? why : E(NO), E(NO) }, 4) : 0;
  if (!code) die("the port beside the executable, ice/port.ck, is not records");
  while (r && nd[r].comp && nd[r].bp == E(LIST) && !why) {
    run(KID(r, 0)); H v = W->outcome == 'n' ? W->v : W->reason;
    r = turn((H[]){ code, mki(W->outcome == 'n' ? 1 : W->outcome == 'f' ? 2 : 0), v, E(YES) }, 4);
  }
  return r && geti(r, &rc) ? (int)rc : 2;
}
static int execute_image(const char *path, int warm, int keyed, char **starts) {
  Status why; char saved[PATH_MAX] = "";
  if (!warm) {
    size_t len; uint8_t *raw = load(path, &len); reading = 1; read_seen(path, (uint64_t)(raw - text), len, 0, 0); H image = open_image(raw, len, &why);
    if (!image) return port(2, notice(why));
    run(KID(image, 0)); reading = 0;
    if (W->outcome != 'n') return port(W->outcome == 'f' ? 2 : 0, W->reason);
    settle(); if (keyed) { image_rest(1); image_save(1, starts, 0, saved); }
  }
  if (!reborn()) return port(W->outcome == 'f' ? 2 : 0, W->reason);
  fb->me.started = 1; return port(0, 0);                  /* the image was the start, and it is over: a request is the program's */
}
static void fulls(void) { fault_at = txt("walked.fault"); for (int i = 0; i < A_COUNT + S_COUNT; i++) full_at[i] = seen_as(S_FULL, numeric_io ? mki(i) : txt(AREA_NAME[i])); }   /* fault keys belong below the collection floor, including after image restore */
/* ice/seed.ck beside the executable, built by form/seed.ck, runs before anything is walked: it holds the leaves the walker needs in their cells
 * and, before them, the layout's facts that region/rest.ck is told, held in a cell that an image keeps with its nodes. */
static void sow(int seen) {
  static char seed_path[PATH_MAX]; Status why; beside(seed_path, "ice/seed.ck");   /* read_seen keeps it */
  if (!*home || access(seed_path, R_OK)) die("no seed beside the executable, ice/seed.ck");
  H x = file_records(seed_path, 1, &why), k = catalogue(REST_TOLD); int64_t v = 0;   /* the seed is what make header wrote from the writers: each node it holds is theirs */
  if (!x || !nd[x].comp || nd[x].bp != E(LIST) || nd[x].n < 2 || !geti(KID(x, 0), &v) || v != FB_VERSION || !nd[KID(x, 1)].comp) die("the seed beside the executable, ice/seed.ck, is not records of its rows, or was made for another layout");
  int was = reading; reading = seen; read_seen(seed_path, 0, 0, 0, x); reading = was; touch(A_CELLS, k); held[k] = KID(x, 1);
  for (uint32_t i = 2; i < nd[x].n; i++) { H r = KID(x, i);      /* each row: a cell and the leaf it holds */
    if (!nd[r].comp || nd[r].n != 2 || !KID(r, 0)) die("a row of the seed, ice/seed.ck, is not a cell and its leaf");
    H c = KID(r, 0), d = KID(r, 1);
    if (c == E(PACK) || c == E(CALL)) {   /* a row of a writer: the id of its (pack code ..) node; of an entry point (call): the id of a */
      int w = c == E(PACK), *had = w ? &nwriters : &nentries;   /* writer's recipe that stays its own whoever calls it */
      if (nd[d].comp || nd[d].n != 32 || *had == 8) die(w ? "a writer row of the seed, ice/seed.ck, is not the id of a node" : "an entry row of the seed, ice/seed.ck, is not the id of a node");
      if (!seen) memcpy((w ? writers : entries)[(*had)++], bytes + nd[d].off, 32);
    } else if (c == E(FILE_OP)) {        /* a row of a file a writer's rows are read from: the id of its bytes and their count */
      H e = nd[d].comp && nd[d].n == 3 ? KID(d, 0) : 0, p = e ? KID(d, 2) : 0; int64_t size = -1;
      if (!e || nd[e].comp || nd[e].n != 32 || !geti(KID(d, 1), &size) || size < 0 || nd[p].comp || !nd[p].n || nd[p].n >= sizeof vname[0] || nvouched == 16)
        die("a file row of the seed, ice/seed.ck, is not the id, size and path of a file");
      if (!seen) { memcpy(vouched[nvouched], bytes + nd[e].off, 32); memcpy(vname[nvouched], bytes + nd[p].off, nd[p].n); vsize[nvouched++] = (uint64_t)size; }
    } else if (nd[c].bp == E(BYTES)) { int64_t k = -1; char name[64];  /* a door and its place */
      if (nd[c].n >= sizeof name || !geti(d, &k) || k < 0 || (size_t)k >= sizeof fb->d.leaves / 8) die("a door row of the seed, ice/seed.ck, is not a name and a place");
      void *fn = host.symbol(cstr(name, c)); memcpy(fb->d.leaves + 8 * k, &fn, sizeof fn);
    } else if (local_code(d)) { touch(A_CELLS, c); held[c] = d; } }
}
/* Form owns the handoff rule and the locked ledger (form/walked.ck, form/walked-ledger.ck).
 * Heat selects candidates only. Compiled code is keyed by its own inputs (form/keep.ck). */
#define WROWS 512
static uint8_t ledger[24 + 132 * WROWS];                    /* the file as the leaf reads it: what its rows are is the leaf's (form/walked-ledger.ck) */
static uint64_t *began; static uint32_t began_n, began_out;            /* the start's bindings and their steps when the program began */
static char start_image[PATH_MAX];                          /* the image the start was entered from or saved to */
static H walked_rule(int64_t v[4]) {
  H k = txt("walked.rule"), r = in_cell(k);
  if (!r || !nd[r].comp || (nd[r].n != 5 && nd[r].n != 7) || getenv("CK_SHARE")) return 0;   /* a member's start is the maker's: nothing is compiled into it */
  for (int i = 0; i < 4; i++) if (!geti(KID(r, i), &v[i]) || v[i] < 1) return 0;
  return KID(r, 4);
}
/* The ledger's file is read and written by a leaf the seed keeps in the cell walked.ledger, made by form/walked-ledger.ck: its doors
 * are open, flock, lseek, read, write and close (form/doors.ck), and it reads and writes what it is given by address. It is called
 * with the block that walked.ledger reads. */
typedef struct { uint8_t id[32]; uint64_t steps, elen; uint8_t entry[64]; } Walk;
typedef struct { int64_t op, path, buf, fd, keep, n, walks, v[4], start, ns, sum, fresh, spare; uint8_t id[32]; } LedgerCall;
static int64_t ledger_call(LedgerCall *c) {
  char path[PATH_MAX + 9]; int t = c->op == 5;               /* t: the leaf of ice/tally.ck, the other of ice/ledger.ck; the seed holds both */
  if (!t && (shared || !*kept_code[2])) return c->op ? 0 : -1;
  void *leaf = cell_leaf(txt(t ? "walked.tally" : "walked.ledger"));   /* where its pages are now: a part of the start at rest lets the code born so far go */
  if (!leaf) { if (t) return -1; die("the seed, ice/seed.ck, holds no leaf of the ledger for this processor"); }
  const char *n = strrchr(start_image, '/');                  /* a start is named by the first 32 characters of its image's name */
  if (n && strlen(n + 1) >= 32) { memcpy(c->id, n + 1, 32); c->start = (int64_t)(intptr_t)c->id; }
  if (!t) c->spare = O_RDWR | O_CREAT;   /* platform flags for the ledger. Opening must never truncate a concurrent writer. */
  snprintf(path, sizeof path, "%s/.walked", kept_code[2]); c->path = (int64_t)(intptr_t)path; c->buf = (int64_t)(intptr_t)ledger;
  int64_t arg[8] = { (int64_t)(intptr_t)c, 0, 0, 0, 0, 0, (int64_t)(intptr_t)fb, 1 }; uint32_t open = ncp; ncp = 0;   /* a door declines under a choice */
  Ret r = host.call(leaf, arg); ncp = open;
  if (r.k) die("the leaf of the ledger did not run");
  return r.v;
}
static void fresh_profile(void) { fb->me.coded = fb->me.timed = 0; /* the program starts after the compiler claim */
  for (uint32_t i = 0; i < nbind + nout; i++) { Binding *b = i < nbind ? &bd[i] : &out[i - nbind]; b->steps = b->under = b->delay = b->skip = 0; b->coded = b->uses = b->made = b->seen = b->ran = b->fell = 0; }
}
static void walked_begin(void) {                            /* the program begins: what the start's bindings have walked so far */
  int64_t v[4]; began_n = nbind; began_out = nout; if (!walked_rule(v) || !(began = malloc(((size_t)nbind + 1) * sizeof *began))) return;
  for (uint32_t i = 0; i < nbind; i++) began[i] = bd[i].fast ? UINT64_MAX : bd[i].steps;  /* Code attached during the run is absent from the saved start. */
}
static void walked_over(void) {                             /* the run is over: what its program walked in the start's recipes */
  LedgerCall c = { .op = 2, .ns = host.clock(1) - (int64_t)fb->me.coded }; Walk *rows = NULL; uint64_t mark = ntext;
  if (fb->me.started) { for (uint32_t i = began_n; i < nbind; i++) fb->me.later += bd[i].steps;
    for (uint32_t i = began_out; i < nout; i++) fb->me.later += out[i].steps; }
  if (!began || !walked_rule(c.v) || spent()) return;
  for (uint32_t i = 0; i < began_n && i < nbind && c.n < WROWS; i++) {
    Binding *b = &bd[i];
    if (began[i] == UINT64_MAX || b->steps - began[i] < (uint64_t)c.v[0]) continue;
    if (b->entry <= SEEDED || !is_recipe(b->impl) || bound(b->entry, 0, ~0ull) != i + 1) continue;
    /* talloc zeroes the row. Return the encoding scratch before taking the next contiguous row. */
    Walk *w = talloc(sizeof *w); uint64_t then = ntext; size_t len; uint8_t *e = cbytes(b->entry, &len);
    if (len > sizeof w->entry) { ntext = then - sizeof *w; continue; }
    memcpy(w->entry, e, len); w->elen = len; memcpy(w->id, idof(b->impl), 32); w->steps = b->steps - began[i];
    ntext = then; if (!rows) rows = w; c.n++;
  }
  c.walks = (int64_t)(intptr_t)rows; if (c.n && !ledger_call(&c)) fb->me.handed = c.sum; ntext = mark;
}
/* Compile recipes whose walked steps pay for the work. Restore a failed choice before the ledger itself needs nodes. */
static int walked_choose(uint64_t *per, int starts) {
  LedgerCall c = { .op = 3 }; Status why; H a, q[5] = { walked_rule(c.v) }; int64_t n; uint64_t from = fb->me.trodden; uint32_t reads_n = nreads; Rest before;
  if (!q[0] || (USED(A_BOUND_BY_NODE, E(ID)) && bykey[E(ID)] & PM) || !ledger_call(&c)) return 0;   /* the compiler names what it makes by id: where a program bound its own, walked, it walks */
  fb->me.claimed = 1; c.op = 6; if ((n = ledger_call(&c)) <= 0) return 0;
  H rule = in_cell(txt("walked.rule")); int64_t repay = 0; if (nd[rule].n == 7) geti(KID(rule, 5), &repay);
  if (!snapshot(&before, 0)) { let_go(&before); return 0; }
  q[1] = mk(0, E(BYTES), ledger + 24, (uint64_t)n * 128, &why); q[2] = mki(c.ns); q[3] = mki(c.sum); q[4] = mki(c.fresh);
  native_since = code_turns = 0; choice_ns = c.v[1]; choosing = W->step + (uint64_t)c.spare + (uint64_t)(repay > 0 ? repay : c.v[3]) / choice_ns; c.ns = host.clock(1); run(mk(1, E(CALL), q, 5, &why)); choosing = 0; c.ns = host.clock(1) - c.ns; a = W->v;
  if (W->outcome == 'f' && W->reason) { char fell[64] = "a reason without a word"; H r = W->reason; while (nd[r].comp && nd[r].n) { uint32_t i = nd[r].n - 1; while (i && (nd[KID(r, i)].comp || nd[KID(r, i)].bp != E(TEXT))) i--; r = KID(r, i); } if (!nd[r].comp && nd[r].n < sizeof fell) cstr(fell, r); fb->me.faulted++; put(2, "ck: the rule that chooses for a start ended in a fault: "); put(2, fell); put(2, "\n"); }   /* said by a word of its reason, and counted: a start without code still answers right */
  c.op = 7; c.n = can_rest() && W->outcome == 'n' && !nd[a].comp ? nd[a].n : 0; c.walks = c.n ? (int64_t)(intptr_t)(bytes + nd[a].off) : 0; c.sum = (int64_t)(fb->me.trodden - from);
  if (!c.n) { put_back(&before); nreads = reads_n; } n = ledger_call(&c);   /* each row it compiled keeps its share of the steps */
  fb->me.chosen += n & 1; fb->me.unchosen += n >> 2; fb->me.choosing += (uint64_t)c.sum * (n & 1);   /* the chooser's runs and steps are the region's */
  if ((n = n >> 1 & 1)) { settle(); image_rest(starts); } if (c.n && (!n || rested.later)) { put_back(&before); nreads = reads_n; n = 0; } let_go(&before); *per = (uint64_t)c.ns; return (int)n;
}
static int command(int argc, char **argv) {
  char *as_port[3] = { argv[0], (char *)"execute", argc == 2 ? argv[1] : NULL };   /* the image alone (seed-run IMAGE) is the numeric port: */
  if ((ported = argc == 2)) { argv = as_port; argc = 3; }                          /* ck execute IMAGE, its start keyed apart and its process untallied */
  const char *cmd = argc > 1 ? argv[1] : "";
  numeric_io = argc == 3 && !strcmp(cmd, "execute");
  /* Enter a kept stage before the walker and digest. CK_NO_BOOT uses the seed alone. */
  static char walk_path[PATH_MAX], digest_path[PATH_MAX], stage_path[PATH_MAX], passes_path[PATH_MAX]; char *av[argc + 5];
  if (argc >= 3 && (!strcmp(cmd, "run") || !strcmp(cmd, "text")) && *home && !getenv("CK_NO_BOOT")) {
    beside(walk_path, "form/walk.ck"); beside(digest_path, "form/digest.ck");
    beside(stage_path, "form/stage.aarch64.ck"); beside(passes_path, "form/passes.aarch64.ck");
    if (!access(walk_path, R_OK) && !access(digest_path, R_OK)) {
      int k = 3; av[0] = argv[0]; av[1] = argv[1]; av[2] = argv[2];
      if (!access(stage_path, R_OK) && !access(passes_path, R_OK)) { av[k++] = stage_path; av[k++] = passes_path; optional = 2; }
      else for (int j = 0; j < 2; j++) if (access(j ? passes_path : stage_path, R_OK)) read_noted(-1, j ? passes_path : stage_path);   /* a start without them stands on their absence */
      av[k++] = walk_path; av[k++] = digest_path;
      for (int i = 3; i < argc; i++) av[k++] = argv[i];   /* region/rest.ck puts a stream after the program's loads and the program last */
      argv = av; argc = k; program_path = argv[2]; }
  }
  text_base = ntext; sow(0); fulls();
  char entered[PATH_MAX] = "";                              /* the start: the image seed-run opens, or the files before the program */
  int start = numeric_io ? 2 : 3, starts = numeric_io ? 1 : argc > 3 && (!strcmp(cmd, "run") || !strcmp(cmd, "text")) ? argc - 3 : 0;
  int skip = 0, keyed = image_enter(&starts, &argv, start, entered, &skip), warm = keyed > 0 ? keyed : 0;   /* warm: how many of the start's files it stands for */
  optional = 0; fb->me.entering = fb->me.trodden; fb->me.entered = (uint32_t)warm; keyed = keyed >= 0;
  if (starts) argc = start + starts;                          /* the start as region/rest.ck spread it */
  if (skip) { for (int i = start; i + skip < argc; i++) argv[i] = argv[i + skip]; argc -= skip; starts -= skip; }   /* the start without its optional first files */
  if (warm) fresh_profile(); else sow(1); fulls();
  if (numeric_io) return execute_image(argv[2], warm, keyed, argv + start);
  if (argc >= 3 && (!strcmp(cmd, "run") || !strcmp(cmd, "text"))) {
    char saved[PATH_MAX] = ""; reading = 1; after_seen = in_cell(E(AFTER));               /* a start saves the longest part of it at rest, the part it entered with */
    for (int i = 3 + warm; i < argc; i++) { if (!shared) collect_from_here(1); run(i == argc - 1 && program_lead ? program_node(argv[2], program_skip, program_lead) : file_node(argv[i])); live_floor = 0; if (W->outcome != 'n') { say("not bound: ", argv[i]); show(1, W->outcome == '0' ? "nothing " : "fault ", W->reason); return 1; } after_join();
      if (W->handeds) { if (W->handed >= fb->me.rested) fb->me.rested = (uint32_t)W->handed + 1; W->handed = 0; W->handeds = 0; }   /* a file of the start is at rest: the handles it gave lie under rested */
      settle(); if (keyed) image_rest(i - 2); }
    snprintf(start_image, sizeof start_image, "%s", warm ? entered : ""); uint64_t edge = fb->me.trodden; fb->me.loading = edge - fb->me.entering;
    int64_t t0 = host.clock(1); uint64_t per = 0; int again = keyed && warm && warm == starts && can_rest() && walked_choose(&per, starts);  /* a prefix cannot spend its handoffs on another start */
    fb->me.deciding = fb->me.trodden - edge; edge = fb->me.trodden;
    reading = 0; if (keyed && image_save(starts, argv + 3, warm ? entered : 0, saved)) { fb->me.imaged++; snprintf(start_image, sizeof start_image, "%s", saved); }
    LedgerCall cost = { .op = 4, .fresh = fb->me.claimed && code_written && !again, .ns = (host.clock(1) - t0) * again, .sum = (int64_t)per }; if (cost.fresh | cost.ns | cost.sum) ledger_call(&cost);   /* what saving the start again and compiling a recipe took of this process on the processor, kept by that start */
    fb->me.saving = fb->me.trodden - edge; edge = fb->me.trodden; if (fb->me.claimed) fresh_profile();
    if (!reborn()) { say("not bound: ", "after"); return 1; }
    fb->me.resuming = fb->me.trodden - edge; fb->me.unbound = nobody.steps; walked_begin();
    fb->me.started = 1; hand_e = catalogue(HANDS); H end = txt("walked.end"), hands = hand_e ? in_cell(hand_e) : 0; /* code and its reference share the growth interval */
    collect_from_here(hands && nd[hands].comp && nd[hands].n == 2);
    run(program_node(argv[2], program_lead ? program_lead : program_skip, 0)); live_floor = 0; if (USED(A_CELLS, E(LANE))) held[E(LANE)] = 0;   /* the answer line is the bootstrap's: it holds handles of its own, and no bell of the program's is answered in it */
    if (W->outcome != 'n' && nd[in_cell(end)].comp) { stacked = 1; finalize(in_cell(end)); }
    if (cmd[0] == 't' && W->outcome == 'n' && !nd[W->v].comp) {      /* a leaf answer leaves as its own bytes */
      return send_fd(1, bytes + nd[W->v].off, nd[W->v].n) ? 0 : 2;
    }
    char o = W->outcome; show(1, o == 'n' ? "node " : o == '0' ? "nothing " : "fault ", o == 'n' ? W->v : W->reason);
    return o == 'f' || cmd[0] == 't';
  }
  put(2, "usage: ck execute IMAGE | run F [B..] | text F [B..]\n");
  return 2;
}
/* A member leaves: the node adopt was given runs once, last, on the walker's thread, whether the run came to its end or the
 * bootstrap ends the process from inside it; the machine then shows the run's own end again. */
static void ending(int sig) {             /* outside a run nothing is half done, and the process ends here; inside one, the walker ends it between two steps */
  if (!pthread_equal(pthread_self(), walker)) { pthread_kill(walker, sig); return; }
  if (!walking) { exit(128 + sig); } ended = sig;   /* not in the word of an ask: an answer clears that, and one left answered hides it */
}
static void leaving(void) {
  H l = fb->me.leave; if (!l || !pthread_equal(pthread_self(), walker)) return;
  fb->me.leave = 0; parting = 1; live_floor = 0; finalize(l);   /* End collection on signal exit too, so settling a lane keeps the nodes used to count its pages. */
}
/* The process starts on the host's stack only long enough to move onto the region's. */
typedef struct { int argc; char **argv; int rc; } Start;
static void *on_region(void *p) {
  Start *s = p; walker = pthread_self(); room(A_TEXT, ntext + (1u << 17)); host.guard(crashed, text + ntext, 1u << 17); ntext += 1u << 17;   /* pages the host gives as zero */
  s->rc = command(s->argc, s->argv); finishing = 1;
  walked_over();
  kept_trimmed(); LedgerCall c = { .op = 5, .ns = (int64_t)(intptr_t)getenv("CK_WALKED"), .walks = (int64_t)(intptr_t)(s->argc > 2 ? s->argv[2] : ""), .spare = (int64_t)(intptr_t)fb }; if (!ported && c.ns) ledger_call(&c); leaving(); W->mode = M_DONE; return NULL;   /* the tally makes nodes: in its lane before a member leaves it */
}
int main(int argc, char **argv) {
  Start s = { argc, argv, 2 }; parent = getppid(); reads_enabled = getenv("CK_READS") != NULL; pthread_t t; pthread_attr_t at; char raw[PATH_MAX], real[PATH_MAX];   /* the executable's folder, as */
#ifdef __APPLE__                                                                                   /* the host has it, links followed */
  uint32_t size = sizeof raw; int got = !_NSGetExecutablePath(raw, &size);
#else
  ssize_t size = readlink("/proc/self/exe", raw, sizeof raw - 1); int got = size > 0; if (got) raw[size] = 0;
#endif
  const char *exe = (got || strchr(argv[0], '/')) && realpath(got ? raw : argv[0], real) ? real : argv[0], *slash = strrchr(exe, '/');
  struct stat image; running_file = exe; if (!stat(exe, &image)) file_signature(image, running_stamp);
  if (slash && (size_t)(slash - exe) + 16 < sizeof home) { snprintf(home, sizeof home, "%.*s", (int)(slash - exe) + 1, exe);
    beside(rest_buf, "region/rest.ck"); rest_path = access(rest_buf, R_OK) ? 0 : rest_buf; }
  fb_open();
  pthread_attr_init(&at);
  if (pthread_attr_setstack(&at, (uint8_t *)fb + fb->a[A_STACK].off, fb->a[A_STACK].cap)
      || pthread_create(&t, &at, on_region, &s) || pthread_join(t, NULL)) die("cannot run on the framebuffer's stack");
  return s.rc;
}

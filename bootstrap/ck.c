/* The Seed bootstrap keeps nodes in substrate lane 0 of the shared framebuffer.
 * ck run evaluates the input after its optional preludes. ck text emits a leaf's bytes.
 * seed-run opens a numeric image and accepts requests by content ID.
 * CK_FB publishes a region for observers. Anonymous regions end with their process. Every process stands in /ck.seen, with the name it published.
 * A process becomes a member of a named substrate through one door, adopt; share/share.ck does the rest.
 * The host provides virtual memory, files, threads, timing and native dispatch.
 * The node encoding, core operations and framebuffer specs describe the interfaces.
 * region/header.ck derives fb.h from the numeric catalogue and layout.
 */
#if !defined(__APPLE__)
#define _GNU_SOURCE
#endif
#ifdef __CYGWIN__
#include <io.h>
#endif
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <limits.h>
#include <errno.h>
#include <fcntl.h>
#include <unistd.h>
#include <pthread.h>
#include <sys/mman.h>
#ifdef __APPLE__
#include <mach/mach.h>
#include <libkern/OSCacheControl.h>
#include <dispatch/dispatch.h>
#include <sys/sysctl.h>
#endif
#include <sys/resource.h>
#ifdef __linux__
#include <sys/statvfs.h>
#endif
#include <sys/stat.h>
#include <sys/file.h>
#include <sys/socket.h>
#include <poll.h>
#include <sys/un.h>
#ifdef __APPLE__
#include <mach-o/loader.h>
#include <mach-o/dyld.h>
#endif
#include <time.h>
#include <dlfcn.h>
#include <signal.h>
#include <setjmp.h>
#define CK_LATE   /* fb.h names the functions a start seldom calls, which are looked up when called */
#include "fb.h"
#ifdef __APPLE__
#define h_profile_clock() ((int64_t)clock_gettime_nsec_np(CLOCK_UPTIME_RAW)) /* elapsed awake time for timed and coded */
#define STAMP(st, w) (st).st_##w##timespec   /* a file's time of change (m) or of status (c) as the host names it */
#else
#define h_profile_clock h_clock
#define STAMP(st, w) (st).st_##w##tim
#endif
/* Code leaves name the Seed calling convention and the processor that implements it. */
#if defined(__aarch64__) && defined(__LP64__) && (defined(__APPLE__) || defined(__linux__))
#define HOST_ABI TARGET_AAPCS64
#elif defined(__CYGWIN__) && defined(__x86_64__)
#define HOST_ABI TARGET_AMD64_SYSV
#define CK_LEAF_ABI __attribute__((sysv_abi))
#elif defined(__x86_64__) && defined(__LP64__) && (defined(__APPLE__) || defined(__linux__))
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
static Seen *seen_slot; static const char *seen_name;
static void unseen(void) {
  uint32_t me = (uint32_t)getpid();
  if (seen_slot) __atomic_compare_exchange_n(&seen_slot->pid, &me, 0, 0, __ATOMIC_RELEASE, __ATOMIC_RELAXED);
}
static const char *shown_as(const char *asked) {
  uint32_t me = (uint32_t)getpid(), none = 0; int fd; Seen *seen_rows = NULL;
  if ((fd = shm_open("/ck.seen", O_CREAT | O_RDWR, 0600)) >= 0) {
    if (ftruncate(fd, (off_t)(SEEN * sizeof(Seen)))) errno = 0;                 /* sized by the first that made it */
    seen_rows = mmap(NULL, SEEN * sizeof(Seen), PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0); close(fd);
    if (seen_rows == MAP_FAILED) seen_rows = NULL; }
  for (int i = 0; seen_rows && i < SEEN; i++) { uint32_t pid = seen_rows[i].pid;
    if (!pid || !kill((pid_t)pid, 0) || errno != ESRCH) continue;
    __atomic_compare_exchange_n(&seen_rows[i].pid, &pid, 0, 0, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST); }
  for (int i = 0; seen_rows && i < SEEN; i++, none = 0)
    if (__atomic_compare_exchange_n(&seen_rows[i].pid, &none, me, 0, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST)) { seen_slot = &seen_rows[i]; snprintf(seen_slot->name, sizeof seen_slot->name, "%s", asked ? asked : ""); atexit(unseen); break; }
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
  int64_t (*clock)(void);                          /* nanoseconds that only move forward */
  void *(*symbol)(const char *name);               /* where the host keeps what it calls by that name */
  void (*guard)(void (*on)(int), void *stack, size_t n);   /* a fault of the processor is handed to on, on its own stack */
  uint64_t (*memory)(void);                        /* available bytes on this host now */
  int64_t (*file_piece)(const char *, uint64_t at, uint8_t *to, uint64_t n, uint64_t says[5]);   /* n bytes of a file from at, and what
                                                   stat says of it: device, inode, size, and its times of change and of status to the nanosecond */
  int (*file_kept)(const char *, uint8_t *to, uint64_t n);   /* a kept answer of exactly n bytes, marked used; not a read of the run */
} Host;
static int64_t h_clock(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (int64_t)t.tv_sec * 1000000000 + t.tv_nsec; }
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
__declspec(dllimport) void *OpenProcess(unsigned, int, unsigned);
__declspec(dllimport) int GetProcessTimes(void *, uint64_t *, uint64_t *, uint64_t *, uint64_t *);
#include <sys/cygwin.h>
__declspec(dllimport) void *GetProcAddress(void *, const char *);
__declspec(dllimport) unsigned GetLastError(void);
static int64_t win_started(int pid) {
  unsigned id = cygwin_internal(CW_CYGWIN_PID_TO_WINPID, pid);
  if (!id || id == UINT_MAX) return 0;
  void *process = OpenProcess(0x1000, 0, id);
  if (!process) return GetLastError() == 87 ? 0 : -1;
  uint64_t start, end, kernel, user;
  int ok = GetProcessTimes(process, &start, &end, &kernel, &user);
  CloseHandle(process);
  return !ok ? -1 : end ? 0 : (int64_t)(start / 10);
}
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
  /* The observer requests a sparse private copy using Linux MAP_NORESERVE. */
  if (!p && !offset && flags == 16418 && fd == -1 && prot == (PROT_READ | PROT_WRITE)) {
    FILE *scratch = tmpfile();
    if (!scratch) return MAP_FAILED;
    void *copy = win_view(fileno(scratch), n, 1, 1, NULL);
    fclose(scratch);
    return copy;
  }
  if (!offset && flags == MAP_SHARED && fd >= 0 && n > UINT32_MAX)
    return win_view(fd, n, prot & PROT_WRITE, 0, p);
  return mmap(p, n, prot, flags, fd, offset);
}
static int win_munmap(void *p, size_t n) {
  if (n > UINT32_MAX && UnmapViewOfFile(p)) return 0;
  return munmap(p, n);
}
__declspec(dllimport) void *AddVectoredExceptionHandler(unsigned, int (*)(WinFault **));
__declspec(dllimport) void *LoadLibraryExA(const char *, void *, unsigned int);
enum { MEM_COMMIT = 4096, MEM_RESERVE = 8192, PAGE_READWRITE = 4 };
static uintptr_t sparse_base, sparse_end, sparse_guard;
static int commit_page(WinFault **e) {
  WinFault *r = *e;
  if (r->code != 0xc0000005u || r->count < 2 || r->args[0] > 1) return 0;
  uintptr_t p = r->args[1] & ~(uintptr_t)(FB_PAGE - 1);
  if (p < sparse_base || p >= sparse_end || p == sparse_guard) return 0;
  return VirtualAlloc((void *)p, FB_PAGE, MEM_COMMIT, PAGE_READWRITE) ? -1 : 0;
}
#endif
static void *h_region(const char *name, uint64_t n) {   /* the tables reserve addresses; room() admits their touched pages */
#ifdef __CYGWIN__
  if (!name) {
    sparse_base = (uintptr_t)VirtualAlloc((void *)0x200000000000ULL, n, MEM_RESERVE, PAGE_READWRITE);
    sparse_end = sparse_base + n;
    return sparse_base && AddVectoredExceptionHandler(1, commit_page) ? (void *)sparse_base : NULL;
  }
#endif
  char own[32]; int fd = -1;
#ifdef __APPLE__   /* Darwin takes 6.6 M instructions for each TiB mapped of no object and none for an object's, so a region */
  if (!name) { snprintf(own, sizeof own, "/ck.own.%d", (int)getpid()); name = own; }   /* with no name is an object too, unlinked once mapped */
#endif
  if (name) { shm_unlink(name); if ((fd = shm_open(name, O_CREAT | O_EXCL | O_RDWR, 0600)) < 0 && name != own) return NULL; }
#ifdef __CYGWIN__
  if (fd >= 0) {
    void *view = win_view(fd, n, 1, 1, NULL); close(fd);
    if (view == MAP_FAILED) { shm_unlink(name); return NULL; }
    return view;
  }
#endif
#ifdef __CYGWIN__
  int anonymous = MAP_PRIVATE;  /* reserve sparse address space without a shared backing file */
#else
  int anonymous = MAP_SHARED;
#endif
  void *p = fd < 0 ? mmap(NULL, n, PROT_READ | PROT_WRITE, anonymous | MAP_ANON | MAP_NORESERVE, -1, 0)
    : ftruncate(fd, (off_t)n) ? MAP_FAILED : mmap(NULL, n, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
  if (fd >= 0) close(fd);
  if (fd >= 0 && (p == MAP_FAILED || name == own)) shm_unlink(name);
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
  void *p = mmap(NULL, n, protection, flags, -1, 0);
  return p == MAP_FAILED ? NULL : p;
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
#if defined(__aarch64__)
  pthread_jit_write_protect_np(0);
#endif
  memcpy(p, source, n);
#if defined(__aarch64__)
  pthread_jit_write_protect_np(1);
#endif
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
#ifndef CK_LEAF_ABI
#define CK_LEAF_ABI
#endif
static Ret h_call(void *fn, const int64_t *a) {
  return ((Ret (CK_LEAF_ABI *)(int64_t, int64_t, int64_t, int64_t, int64_t, int64_t, int64_t, int64_t))fn)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7]);
}
static int64_t ck_freeze(int64_t value, int64_t status, uint8_t *out, int64_t cap);
/* Apple's RTLD_DEFAULT is (void *)-2; Linux's is NULL. region/rest.ck passes -2 (its stats
 * rows and symbol-of). Map it here so a Linux start does not fault inside dlsym with the
 * loader's lock held: that longjmp left exit() waiting on the lock after the answer printed. */
static void *h_dlsym(void *handle, const char *name) { return dlsym(handle == (void *)(intptr_t)-2 ? RTLD_DEFAULT : handle, name); }   /* Apple's RTLD_DEFAULT is -2 itself */
#if defined(__CYGWIN__) && defined(__x86_64__)
/* Windows x64 uses one calling convention for DLL exports. Keep Windows header
 * macros out of the numeric catalogue. Load the driver once from System32. */
static void *cuda_driver;
static int *win_errno(void) { return &errno; }
/* A raw host call reads all 64 bits of RAX. An int failure needs its sign. */
static int64_t win_open(const char *path, int flags, mode_t mode) { return open(path, flags, mode); }
static int64_t win_shm_open(const char *name, int flags, mode_t mode) { return shm_open(name, flags, mode); }
/* Seed's typed x64 file calls arrive in System V registers. Only the
 * raw host door can call the MSYS exports directly. */
static int64_t CK_LEAF_ABI typed_open(const char *path, int flags, int mode) { return open(path, flags, mode); }
static int64_t CK_LEAF_ABI typed_close(int fd) { return close(fd); }
static int64_t CK_LEAF_ABI typed_create(const char *path, int mode) { return creat(path, mode); }
static int64_t CK_LEAF_ABI typed_shm_open(const char *name, int flags, int mode) { return shm_open(name, flags, mode); }
static int64_t CK_LEAF_ABI typed_write(int fd, const void *data, size_t n) { return write(fd, data, n); }
static int64_t CK_LEAF_ABI typed_read(int fd, void *data, size_t n) {
  if (n && (uintptr_t)data >= sparse_base && (uintptr_t)data < sparse_end &&
      (n > sparse_end - (uintptr_t)data || !VirtualAlloc(data, n, MEM_COMMIT, PAGE_READWRITE))) return -1;
  return read(fd, data, n);
}
static void *CK_LEAF_ABI typed_calloc(size_t count, size_t size) { return calloc(count, size); }
static void CK_LEAF_ABI typed_free(void *p) { free(p); }
static int64_t CK_LEAF_ABI typed_freeze(int64_t value, int64_t status, uint8_t *out, int64_t cap) {
  return ck_freeze(value, status, out, cap);
}
/* Repack the scalar variadic arguments from the Seed register banks into
 * the contiguous eight-byte slots used by the Windows x64 va_list. */
static int64_t CK_LEAF_ABI typed_format(char *out, size_t cap, const char *fmt, ...) {
  __builtin_sysv_va_list ap;
  uint64_t slots[16]; size_t n = 0;
  __builtin_sysv_va_start(ap, fmt);
  for (const char *s = fmt; *s; s++) {
    if (*s != '%') continue;
    if (*++s == '%') continue;
    s += strspn(s, "-+ #0");
    for (int part = 0; part < 2; part++) {
      if (part && *s != '.') break;
      if (part) s++;
      if (*s == '*') {
        if (n == 16) goto bad;
        slots[n++] = __builtin_va_arg(ap, int); s++;
      } else s += strspn(s, "0123456789");
    }
    s += strspn(s, "hljzt");
    if (!*s || n == 16) goto bad;
    if (strchr("fFeEgGaA", *s)) {
      double v = __builtin_va_arg(ap, double); memcpy(&slots[n++], &v, sizeof v);
    } else if (strchr("diouxXcsp", *s)) slots[n++] = __builtin_va_arg(ap, uint64_t);
    else goto bad;
  }
  __builtin_sysv_va_end(ap);
  return vsnprintf(out, cap, fmt, (va_list)(void *)slots);
bad:
  __builtin_sysv_va_end(ap); errno = EINVAL; return -1;
}
/* host.supervisor uses Linux x64 service numbers on non-Darwin amd64. */
static int64_t win_service(int64_t service) {
  if (service == 39) return getpid();
  if (service == 110) return getppid();
  errno = ENOSYS; return -1;
}
static int64_t CK_LEAF_ABI typed_seek(int fd, int64_t at, int origin) { return lseek(fd, at, origin); }
static void *CK_LEAF_ABI typed_map(void *p, size_t n, int prot, int flags, int fd, int64_t at) {
  return mmap(p, n, prot, flags, fd, at);
}
static int64_t CK_LEAF_ABI typed_unmap(void *p, size_t n) { return munmap(p, n); }
static const struct { const char *name; void *address; } files[] = {
    {"snprintf", typed_format},
    {"shm_open", typed_shm_open},
    {"calloc", typed_calloc}, {"free", typed_free}, {"ck_freeze", typed_freeze},
    {"open", typed_open}, {"close", typed_close}, {"lseek", typed_seek},
    {"mmap", typed_map}, {"munmap", typed_unmap}, {"creat", typed_create},
    {"write", typed_write}, {"read", typed_read}
  };
static void *raw_address(void *fn) {
  if (fn == (void *)typed_map) return win_mmap;
  if (fn == (void *)typed_unmap) return win_munmap;
  for (size_t i = 0; i < sizeof files / sizeof *files; i++)
    if (fn == files[i].address) return fn == (void *)typed_freeze ? (void *)ck_freeze : h_dlsym(RTLD_DEFAULT, files[i].name);
  return fn;
}
static Ret CK_LEAF_ABI win_dispatch(const int64_t *a, int64_t b, int64_t c, int64_t d, int64_t e, int64_t f, int64_t g, int64_t h) {
  (void)b; (void)c; (void)d; (void)e; (void)f; (void)g; (void)h;
  typedef int64_t (*Raw)(int64_t,int64_t,int64_t,int64_t,int64_t,int64_t,int64_t,int64_t);
  return (Ret){ ((Raw)(intptr_t)a[0])(a[1],a[2],a[3],a[4],a[5],a[6],a[7],a[8]), 0 };
}
static void *typed_symbol(void *handle, const char *name) {
  if (!strcmp(name, "ck_win_started")) return win_started;
  if (!handle && !strcmp(name, "ck_msys_stat")) return stat;
  if (!strcmp(name, "syscall") && handle == (void *)(intptr_t)-2) return win_service;
  if (handle == (void *)(intptr_t)-2 || handle == RTLD_DEFAULT)
    for (size_t i = 0; i < sizeof files / sizeof *files; i++)
      if (!strcmp(name, files[i].name)) return files[i].address;
  return h_dlsym(handle, name);
}
static pthread_once_t cuda_once = PTHREAD_ONCE_INIT;
static void cuda_open(void) { cuda_driver = LoadLibraryExA("nvcuda.dll", NULL, 0x800); }
/* The raw host door takes eight words. Supply unit y/z and no extra options. */
static int64_t cuda_launch(void *fn, unsigned grid, unsigned block, unsigned shared, void *stream, void **args) {
  typedef int (*Launch)(void *, unsigned, unsigned, unsigned, unsigned, unsigned, unsigned, unsigned, void *, void **, void **);
  Launch launch = (Launch)GetProcAddress(cuda_driver, "cuLaunchKernel");
  return launch ? launch(fn, grid, 1, 1, block, 1, 1, shared, stream, args, NULL) : -1;
}
#endif
static void *h_symbol(const char *name) {
#if defined(__CYGWIN__) && defined(__x86_64__)
  if (!strcmp(name, "exit")) return (void *)exit;
  if (!strcmp(name, "_exit")) return (void *)_Exit;
  if (!strcmp(name, "__errno_location")) return win_errno;
  if (!strcmp(name, "open")) return win_open;
  if (!strcmp(name, "shm_open")) return win_shm_open;
  if (!strcmp(name, "mmap")) return win_mmap;
  if (!strcmp(name, "munmap")) return win_munmap;
  if (!strncmp(name, "cuda.", 5)) {
    pthread_once(&cuda_once, cuda_open);
    if (!cuda_driver) return NULL;
    return !strcmp(name + 5, "launch1d") ? (void *)cuda_launch : GetProcAddress(cuda_driver, name + 5);
  }
#endif
  if (!strcmp(name, "ck_freeze")) return (void *)ck_freeze;
  if (!strcmp(name, "dlsym")) return (void *)h_dlsym;
#ifdef RTLD_NEXT
  void *found = dlsym(RTLD_NEXT, name);   /* the libraries after this program: 11,000 instructions a name where the default scope takes 26,000 */
  if (found) return found;
#endif
  return dlsym(RTLD_DEFAULT, name);
}
static void h_guard(void (*on)(int), void *stack, size_t n) {
  stack_t ss; struct sigaction sa; memset(&sa, 0, sizeof sa); memset(&ss, 0, sizeof ss);
  ss.ss_sp = stack; ss.ss_size = n; sa.sa_handler = on; sa.sa_flags = SA_ONSTACK; sigemptyset(&sa.sa_mask);
  sigaltstack(&ss, NULL); sigaction(SIGSEGV, &sa, NULL); sigaction(SIGBUS, &sa, NULL); sigaction(SIGILL, &sa, NULL); sigaction(SIGFPE, &sa, NULL);
}
static uint64_t h_memory(void) {
  uint64_t available;
#ifdef __APPLE__
  int pressure = 0; size_t len = sizeof pressure;
  if (sysctlbyname("kern.memorystatus_vm_pressure_level", &pressure, &len, NULL, 0)) pressure = 0;
  if (pressure & DISPATCH_MEMORYPRESSURE_CRITICAL) return 0;
  vm_statistics64_data_t vm; mach_msg_type_number_t count = HOST_VM_INFO64_COUNT;
  mach_port_t port = mach_host_self();
  kern_return_t rc = host_statistics64(port, HOST_VM_INFO64, (host_info64_t)&vm, &count);
  mach_port_deallocate(mach_task_self(), port);
  if (rc != KERN_SUCCESS) return 0;
  uint64_t pages = (uint64_t)vm.free_count + (pressure & DISPATCH_MEMORYPRESSURE_WARN ? 0 : vm.inactive_count);
  available = pages * vm_kernel_page_size;   /* Mach counts kernel pages even when the running ABI has smaller pages. */
#else
  long size = sysconf(_SC_PAGESIZE), pages = sysconf(_SC_AVPHYS_PAGES);
  available = size > 0 && pages > 0 ? (uint64_t)pages * (uint64_t)size : 0;
#endif
  long cpus = sysconf(_SC_NPROCESSORS_ONLN);
  available /= 1 + (uint64_t)(cpus > 0 ? cpus : 1);
#ifdef __linux__
  struct statvfs fs;
  if (seen_name && !statvfs("/dev/shm", &fs)) {
    uint64_t backing = (uint64_t)fs.f_bavail * fs.f_frsize / 2;
    if (backing < available) available = backing;
  }
#endif
  return available;
}
#define GROW_CHUNK (1u << 20)     /* resample host headroom as new memory is touched */
/* CK_READS names a file that takes a line for each file read: the path the host has for what was opened (a file given as the input is
 * named as itself), or the path asked for and a question mark. A verdict is keyed by them. They are written once, as the process ends. */
static char reads_buf[1 << 16]; static size_t reads_len;
static void reads_flush(void) { int fd = reads_len ? open(getenv("CK_READS"), O_WRONLY | O_APPEND | O_CREAT, 0600) : -1; if (fd >= 0) { if (write(fd, reads_buf, reads_len) < 0) {} close(fd); } reads_len = 0; }
static void read_noted(int fd, const char *path) {
  const char *to = getenv("CK_READS"); char real[PATH_MAX + 8] = "", line[2 * PATH_MAX + 16]; if (!to) return;
#ifdef __APPLE__
  if (fd >= 0 && fcntl(fd, F_GETPATH, real) < 0) real[0] = 0;
#else
  char link[64]; ssize_t k = -1; if (fd >= 0) { snprintf(link, sizeof link, "/proc/self/fd/%d", fd); k = readlink(link, real, PATH_MAX); } real[k > 0 ? k : 0] = 0;
#endif
  if (fd < 0 && path[0] != '/' && getcwd(real, PATH_MAX)) { size_t m = strlen(real); snprintf(real + m, sizeof real - m, "/"); } else if (fd < 0) real[0] = 0;
  int n = fd < 0 ? snprintf(line, sizeof line, "?%s%s\n", real, path) : snprintf(line, sizeof line, "%s\n", real);
  if (n > 1 && (fd < 0 || real[0] == '/')) { static int ends; if (!ends++) atexit(reads_flush); if (reads_len + (size_t)n > sizeof reads_buf) reads_flush(); memcpy(reads_buf + reads_len, line, (size_t)n); reads_len += (size_t)n; }
}
static int64_t read_to_end(int fd, uint8_t *to, uint64_t cap, uint64_t *written, int64_t until);
static char home[PATH_MAX];                             /* the executable's folder: a name that is not in the folder a run was started in is the tree's own, beside it */
static int tree_fd(const char *path) {
#ifdef __CYGWIN__
  if (!strcmp(path, "/dev/stdin")) return STDIN_FILENO;
  if (!strncmp(path, "/dev/fd/", 8) && path[8] >= '0' && path[8] <= '9' && !path[9]) return path[8] - '0';
#else
  (void)path;
#endif
  return -1;
}
static int tree_open(const char *path) {
  int inherited = tree_fd(path);
  if (inherited >= 0) return dup(inherited);
  int fd = open(path, O_RDONLY); char at[PATH_MAX]; if (fd < 0 && path[0] != '/' && *home && snprintf(at, sizeof at, "%s%s", home, path) < (int)sizeof at) { read_noted(-1, path); fd = open(at, O_RDONLY); } return fd; }
static int64_t h_file_read(const char *path, uint8_t *to, uint64_t cap, uint64_t *written) { int fd = tree_open(path); read_noted(fd, path);
  if (fd < 0) return -1;
  struct stat st;
  if (!fstat(fd, &st) && S_ISREG(st.st_mode) && st.st_size > 0 && (uint64_t)st.st_size > cap) {
    off_t offset = lseek(fd, 0, SEEK_CUR);
    if (offset >= 0 && offset < st.st_size && (uint64_t)(st.st_size - offset) > cap) { close(fd); return -2; }
  }
  return read_to_end(fd, to, cap, written, 0);
}
#ifdef __CYGWIN__
/* Win32 AF_UNIX paths are reparse points. MSYS sockets use a different protocol. */
static int64_t win_exchange(const char *path, const uint8_t *out, uint64_t n, uint8_t *to, uint64_t cap,
                            uint64_t *written, int64_t until, int keep_write) {
  struct { uint16_t family; char path[108]; } at = { 1, {0} };
  if (strlen(path) >= sizeof at.path) return -1;
  strcpy(at.path, path);
  void *ws = LoadLibraryExA("ws2_32.dll", NULL, 0x800);
  if (!ws) return -1;
  __declspec(dllimport) int FreeLibrary(void *);
  int64_t result = -1; uintptr_t fd = UINTPTR_MAX; uint64_t data[64], sent = 0;
#define WS(name, ret, args) ret (*w_##name) args = (void *)GetProcAddress(ws, #name); if (!w_##name) goto done
  WS(WSAStartup, int, (uint16_t, void *)); WS(WSACleanup, int, (void)); WS(WSAGetLastError, int, (void));
  WS(socket, uintptr_t, (int, int, int)); WS(connect, int, (uintptr_t, void *, int));
  WS(setsockopt, int, (uintptr_t, int, int, void *, int)); WS(shutdown, int, (uintptr_t, int));
  WS(send, int, (uintptr_t, const void *, int, int)); WS(recv, int, (uintptr_t, void *, int, int));
  WS(closesocket, int, (uintptr_t));
#undef WS
  if (w_WSAStartup(0x202, data)) goto done;
  fd = w_socket(at.family, 1, 0);
  if (fd == UINTPTR_MAX || w_connect(fd, &at, sizeof at)) goto close_peer;
  uint8_t buffer[16384];
  for (;;) {
    int writing = sent < n;
    if (until) {
      int64_t left = until - h_clock();
      if (left <= 0) { result = -3; break; }
      unsigned ms = left / 1000000 >= INT_MAX ? INT_MAX : (unsigned)((left + 999999) / 1000000);
      if (w_setsockopt(fd, 0xffff, writing ? 0x1005 : 0x1006, &ms, sizeof ms)) break;
    }
    if (!writing && !keep_write) { w_shutdown(fd, 1); keep_write = 1; }
    int k = writing ? w_send(fd, out + sent, n - sent > INT_MAX ? INT_MAX : (int)(n - sent), 0)
                    : w_recv(fd, buffer, sizeof buffer, 0);
    if (k < 0) { if (w_WSAGetLastError() == 10060) result = -3; break; }
    if (!k) { if (!writing) result = (int64_t)*written; break; }
    if (writing) sent += k;
    else if ((uint64_t)k > cap - *written) { result = -2; break; }
    else { memcpy(to + *written, buffer, k); *written += k; }
  }
close_peer:
  if (fd != UINTPTR_MAX) w_closesocket(fd);
  w_WSACleanup();
done:
  FreeLibrary(ws); return result;
}
#endif
/* The door to a local peer: a stream socket at a path, the request written whole and the peer's answer read to its end,
 * as a file's bytes are. Nothing else of the network: no address, no port, no name to look up. Given seconds, a peer that
 * has not taken the request and ended its answer by then has not answered: -3. */
static int64_t h_exchange(const char *path, const uint8_t *out, uint64_t n, uint8_t *to, uint64_t cap, uint64_t *written, int64_t seconds, int keep_write) {
  struct sockaddr_un at = { .sun_family = AF_UNIX }; *written = 0;
  int64_t until = seconds > 0 ? h_clock() + seconds * 1000000000LL : 0;
#ifdef __CYGWIN__
  if (*path && path[1] == ':' && path[2] == '\\')
    return win_exchange(path, out, n, to, cap, written, until, keep_write);
#endif
  if (strlen(path) >= sizeof at.sun_path) return -1;
  memcpy(at.sun_path, path, strlen(path) + 1);
  int fd = socket(AF_UNIX, SOCK_STREAM, 0); if (fd < 0) return -1;
#ifdef SO_NOSIGPIPE
  int one = 1; setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &one, sizeof one);
#endif
#ifndef MSG_NOSIGNAL
#define MSG_NOSIGNAL 0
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
  return read_to_end(fd, to, cap, written, until);
}
/* A file written whole: the bytes go to a name of their own in the same folder, which is then renamed to the path, so a
 * reader sees the file before or after, never half of it. A stream (`/dev/..`) has no name beside it: it takes them as they come. */
static int64_t h_file_write(const char *path, const uint8_t *b, uint64_t n) {
  char part[PATH_MAX]; int stream = !strncmp(path, "/dev/", 5); if (snprintf(part, sizeof part, stream ? "%s" : "%s.%ld.part", path, (long)getpid()) >= (int)sizeof part) return -1;
  int fd = open(part, stream ? O_WRONLY | O_APPEND : O_WRONLY | O_CREAT | O_TRUNC, 0600); if (fd < 0) return -1;
  if (!send_fd(fd, b, n)) { close(fd); if (!stream) unlink(part); return -1; }
  if (close(fd) || (!stream && rename(part, path))) { unlink(part); return -1; }
  return (int64_t)n;
}
static int64_t read_to_end(int fd, uint8_t *to, uint64_t cap, uint64_t *written, int64_t until) {   /* until: a time of h_clock, or 0 */
  uint64_t n = 0, admitted = 0; uint8_t extra;
  int64_t result;
  for (;;) {
    if (n == admitted && n < cap) {
      uint64_t more = cap - n < GROW_CHUNK ? cap - n : GROW_CHUNK;
      if (!n || more <= h_memory()) admitted += more;
    }
    uint64_t chunk = admitted - n;
    if (until) {                          /* wait for the peer only until then; past it the peer has not answered */
      int64_t left = until - h_clock(); struct pollfd p = { fd, POLLIN, 0 };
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
static uint64_t pread_all(int fd, uint8_t *to, uint64_t n, uint64_t at) {   /* up to n bytes from at, as many as the file has */
  uint64_t got = 0;
  while (got < n) { ssize_t k = pread(fd, to + got, (size_t)(n - got), (off_t)(at + got)); if (k < 0 && errno == ESPIPE) k = read(fd, to + got, (size_t)(n - got)); if (k < 0 && errno == EINTR) continue; if (k <= 0) break; got += (uint64_t)k; }
  return got;
}
/* A file read in pieces stays open from its first piece to its last: one open for a file of any size. */
static int64_t h_file_piece(const char *path, uint64_t at, uint8_t *to, uint64_t n, uint64_t says[5]) {
  static int fd = -1; struct stat st; uint64_t got = 0;
  if (!at) { if (fd >= 0) close(fd); fd = tree_open(path); read_noted(fd, path); }
  if (fd < 0 || fstat(fd, &st) || S_ISDIR(st.st_mode)) return -1;
  struct timespec m = STAMP(st, m), c = STAMP(st, c);
  says[0] = (uint64_t)st.st_dev; says[1] = (uint64_t)st.st_ino; says[2] = (uint64_t)st.st_size;
  says[3] = (uint64_t)m.tv_sec * 1000000000u + (uint64_t)m.tv_nsec; says[4] = (uint64_t)c.tv_sec * 1000000000u + (uint64_t)c.tv_nsec;
#ifdef __CYGWIN__
  if (n && sparse_base && !VirtualAlloc(to, n, MEM_COMMIT, PAGE_READWRITE)) return -1;
  if (!S_ISREG(st.st_mode)) {
    while (got < n) {
      ssize_t k = read(fd, to + got, n - got);
      if (k < 0 && errno == EINTR) continue;
      if (k <= 0) break;
      got += k;
    }
  } else
#endif
  got = pread_all(fd, to, n, at);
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
static H *kids, *tab, *idtab, *stab, *sidt, *seen, *argp, *opened, *tk, *aft, *noted, *hand; static uint32_t *pnum, *bykey, *fcell; static H *held;
static Frame *fr; static Link *lk; static Activation *act; static ChoicePoint *cp; static Gathered *coll; static Code *born; static Binding *bd, *out; static Trail *trail; static uint8_t *rooms, *susp; static uint32_t *pend; static RoomTrail *rtrail; static H *gives; static uint8_t *ids;
static uint64_t *fx, passing, passend; enum { FX = 11 };   /* the rows of effects; the walker passes over those from byte passing to passend (below) */
#define N(i) (fb->a[i].n)
#define SA(s) (A_COUNT + (s))                 /* a substrate area, numbered after the process's own */
#define AR(i) ((i) < A_COUNT ? &fb->a[i] : &sub->a[(i) - A_COUNT])
#define W (&fb->m)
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
static sigjmp_buf in_code; static volatile sig_atomic_t coding, walking, ended; static pid_t parent; static int full, parting, answering, finishing;   /* answering and final accounting share the same bounded spare */ static H full_at[A_COUNT + S_COUNT]; static pthread_t walker;
#define SPARE ((uint64_t)16 << 20)
static int reading;                       /* a start is running: what it takes from the host or the process is counted in member.taken */
static jmp_buf *back;                     /* while code with a recipe to fall back on runs: a fault, or an area full, declines it */
static void area_full(int a) {            /* how far memory goes follows the process, not the program: a start that met it is not saved */
  fb->me.taken += reading;
  if (walking && W->mode != M_FAULT) { if (back) _longjmp(*back, 1); full = a; siglongjmp(in_code, 2); }
  put(2, "ck: the framebuffer has no room left for "); put(2, AREA_NAME[a]); put(2, "\n"); exit(2);
}
static int host_has_growth(uint64_t old, uint64_t next) {
  if (old / GROW_CHUNK == next / GROW_CHUNK) return 1;
  uint64_t growth = next - old;
  return (growth < GROW_CHUNK ? GROW_CHUNK : growth) <= host.memory();
}
static uint64_t pages_for(uint64_t bytes_needed) { return (bytes_needed + FB_PAGE - 1) & ~(uint64_t)(FB_PAGE - 1); }
static uint64_t area_extent(const Area *a, uint64_t count) {
  return count ? a->off % FB_PAGE + count * a->size : 0;
}
/* Touched pages can remain resident after backtracking. The peaks already in the region, the
 * substrate's among them, and the pages the tables keyed by handle charged (below) account for
 * them. Charge the whole native stack and both heads up front since they grow without room(). */
static uint64_t used_in(const Head *h, const Substrate *s) {   /* what a region with these heads charges: this process's stack */
  uint64_t used = 2 * FB_PAGE + fb->a[A_STACK].cap + pages_for(h->m.ncode) + h->me.charged * FB_PAGE;
  for (int i = 0; i < A_COUNT + S_COUNT; i++) if (i != A_STACK && (!shared || (i < A_COUNT && !LANED[i]))) {
    const Area *a = i < A_COUNT ? &h->a[i] : &s->a[i - A_COUNT]; used += pages_for(area_extent(a, a->peak)); }
  return used;
}
static uint64_t remaining_memory(void) { uint64_t used = used_in(fb, sub), limit = fb->me.allowance + (answering || finishing ? SPARE : 0); return used < limit ? limit - used : 0; }
static int fits_growth(uint64_t old, uint64_t next) {
  uint64_t extra = pages_for(next) - pages_for(old);
  return !extra || (extra <= remaining_memory() && host_has_growth(old, next));
}
static void further(int a, uint64_t need) {
  Area *area = AR(a); uint64_t old = area_extent(area, area->peak), next = area_extent(area, need), extra = pages_for(next) - pages_for(old); int s = shared && a < A_COUNT && LANED[a];   /* a lane's growth is charged to the named substrate by whole pages: */
  if (s && extra && need <= area->cap) { uint64_t c = LD(sub->charged);    /* asked of what stands and taken by one swap, so a growth that has no room never counts against another's */
    do if ((c + extra > sub->allowance + (answering || finishing ? SPARE : 0) && !parting) || !host_has_growth(old, next)) { need = ~0ull; break; } while (!CAS(sub->charged, &c, c + extra)); }   /* but for a member that is leaving */
  if (need > area->cap || (!s && !fits_growth(old, next))) area_full(s ? SA(LANED[a] - 1) : a);
  uint64_t whole = a < A_COUNT && LANED[a] ? (pages_for(area_extent(area, need)) - area->off % FB_PAGE) / area->size : 0;   /* a lane's last page is charged */
  area->peak = whole > need && whole <= area->cap ? whole : need; if (s) ln->charged += extra;   /* whole: a node made in form writes into the rest of it */
}
/* What every step runs is kept in the walker's loop and what seldom runs is kept out of it. Left
 * to the compiler's choice, the compiled sweep took 15% more cycles (spec/framebuffer.md). */
#define HOT static inline __attribute__((always_inline))
#define COLD static __attribute__((noinline))
HOT void room(int a, uint64_t need) { if (need > fb->a[a].peak) further(a, need); }      /* one of the process's own areas */
static void sroom(int a, uint64_t need) { if (need > AR(a)->peak) further(a, need); }   /* any area, the substrate's too */
/* Cells, bound-by-node and print-numbers are keyed by handle, so a peak would charge every page
 * below the highest key. A page of theirs is charged when first used instead, a bit for each in
 * touched; a page not yet used holds nothing and is not read, since reading it would take it. */
static uint64_t tbit[A_COUNT];             /* where an area's bits begin in touched */
static uint64_t dense[A_COUNT];            /* keys below it lie on used pages: the hot reads skip the bit */
static uint64_t page_bit(int a, uint64_t k) { return tbit[a] + (fb->a[a].off % FB_PAGE + 4 * k) / FB_PAGE; }
static int on_page(int a, uint64_t k) { uint64_t b = page_bit(a, k); return tbits[b >> 3] >> (b & 7) & 1; }
static void charge(int a, uint64_t k) {
  uint64_t b = page_bit(a, k); if (N(a) <= k) N(a) = k + 1;
  if (!(tbits[b >> 3] >> (b & 7) & 1)) { tbits[b >> 3] |= (uint8_t)(1u << (b & 7)); fb->me.charged++; }
  while (dense[a] < N(a) && on_page(a, dense[a])) dense[a]++;
}
COLD int later(int a, uint64_t k) { return k < N(a) && on_page(a, k); }
#define USED(a, k) ((k) < dense[a] || later(a, k))   /* a key whose page holds what it was given */
static int moved(int a, uint64_t k) {      /* a key that must be taken, in the middle of what cannot stop: whether its page had no room */
  int over = !on_page(a, k) && !fits_growth(fb->me.charged * FB_PAGE, (fb->me.charged + 1) * FB_PAGE); charge(a, k); return over;
}
static int node_watch; static void touch(int a, uint64_t k) { node_watch |= a == A_CELLS && k == E(NODE); if (moved(a, k)) area_full(a); }   /* watch: a make asks the cell of node */
/* The limit word an activation runs under counts bindings: 23 bits for the program's own, 7 for
 * those made from outside (see bound, below). */
#define PM 0x7fffffu
#define COOL 0x800000u
#define OUT 0x1000000u
#define OMOST 127u
#define OWN 0x80000000u
static void read_seen(const char *path, uint64_t at, uint64_t n, H name, H content); static int as_saved(uint64_t o, uint64_t n);
/* The files a start read: what no fail undoes, as a note, since what it kept was made of them. As many as it reads. */
typedef struct { const char *path; uint64_t at, n; H name, content; } Read;
static Read *reads; static uint32_t nreads, nreads_cap; static H read_top;   /* the newest node they name */
static void leaving(void); static void ending(int sig);
static const uint64_t SPAN = (uint64_t)1 << 32;   /* a named substrate: the handles its lanes share */
static Ret adopt(int64_t base, int64_t lane, int64_t name, int64_t leave);
#ifdef __CYGWIN__
static int64_t win_adopt(int64_t base, int64_t lane, int64_t name, int64_t leave) {
  return adopt(base, lane, name, leave).v;
}
#endif
static const struct { uint32_t of, size; uint64_t reserve; } L[A_COUNT + S_COUNT] = { FB_AREA_ROWS };   /* region/layout.ck */
/* Each table has stable addresses into which it can grow, reserved as region/layout.ck says, so the layout is the same
 * in every process and does not follow the memory it may use: that is the allowance, a word of its own. After the
 * process's own areas lies a substrate of one lane: its head, then its areas. The nodes, their parts and their ids lie
 * in its lane, and the process's entries for them point there; its indexes find what is settled, the process's own
 * by-content and by-id what is still working. Last, under a page nothing may touch, the stack, as large as the host's. */
static uint64_t cap[A_COUNT + S_COUNT], off[A_COUNT + S_COUNT], at, share;
static void fb_reset(void) {             /* the region's head as fb_open made it: the start of a cold run */
  for (int i = 0; i < A_COUNT + S_COUNT; i++) *AR(i) = (Area){ E(AREA), 0, E(L[i].of), L[i].size, 0, off[i] - (i < A_COUNT ? 0 : share), cap[i], 0 };
  fb->bp = E(FRAMEBUFFER); fb->version = FB_VERSION; fb->floor = (uint32_t)(off[A_STACK] / FB_PAGE) + 1; fb->areas = A_COUNT; fb->pid = (uint32_t)getpid(); fb->bytes = at; W->bp = E(MACHINE);
  fb->d.symbol = (uint64_t)(uintptr_t)h_dlsym; fb->d.adopt = (uint64_t)(uintptr_t)adopt; fb->d.region = (uint64_t)(uintptr_t)fb;
#ifdef __CYGWIN__
  fb->d.symbol = (uint64_t)(uintptr_t)typed_symbol;
  fb->d.adopt = (uint64_t)(uintptr_t)win_adopt;
#endif
  sub->bp = E(SUBSTRATE); sub->version = FB_VERSION; sub->areas = S_COUNT; sub->lanes = 1; sub->pid = fb->pid; sub->share = fb->me.share = share; sub->bytes = at - share; sub->catalogue = FB_CATALOGUE;
  nn = 1; nids = IDREC;                   /* the first id lies after a record of none */
  *ln = (Lane){ .bp = E(LANE), .who = (uint64_t)fb->pid << 42 | 2, .n = 1 }; sw = 1; sroom(SA(S_LANES), 1); sub->a[S_LANES].n = 1;   /* lane 0 is this process's, nothing settled yet */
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
  if (!getrlimit(RLIMIT_AS, &limit) && limit.rlim_cur < budget) budget = limit.rlim_cur;
  uint64_t mem = budget / FB_PAGE * FB_PAGE;
  if (mem < (1u << 17) + 4 * FB_PAGE) die("insufficient host memory for the framebuffer");
  for (int i = 0; i < A_COUNT + S_COUNT; i++)   /* what region/layout.ck reserves, whatever this host or its allowance: one layout on every host */
    cap[i] = L[i].reserve > FB_BITS ? L[i].reserve / L[i].size : 0;
  for (int i = 0; i < A_COUNT; i++) {
    if (LANED[i]) cap[i] = cap[SA(LANED[i] - 1)];
    if (L[i].reserve == FB_HANDLES) { cap[i] = getenv("CK_SHARE") ? SPAN : cap[SA(S_NODES)] + 8;   /* one for each handle: of the lane, or of any lane */
      tbit[i] = bits; bits += cap[i] * 4 / FB_PAGE + 2; } }                                           /* where the process may become a member */
  cap[A_BINDINGS] = cap[A_BINDINGS] < PM ? cap[A_BINDINGS] : PM;   /* numbered inside a limit word: 23 bits for the program's, 7 from outside */
  cap[A_TOUCHED] = (bits + 7) / 8;
  cap[A_STACK] = cap[A_STACK] < mem / 2 ? cap[A_STACK] : mem / 2 / FB_PAGE * FB_PAGE;   /* the walker's thread's own, as the layout reserves it, whatever the shell gives its first thread */
  if (cap[A_STACK] < (uint64_t)PTHREAD_STACK_MIN) die("insufficient host memory for the stack");
  at = FB_PAGE;
  for (int i = 0; i <= A_COUNT + S_COUNT; i++) {
    int a = i == A_COUNT + S_COUNT ? A_STACK : i;
    if (i == A_STACK || (a < A_COUNT && LANED[a])) continue;   /* the stack comes last; a laned table lies in the lane, below */
    if (a == A_STACK) at += FB_PAGE;                      /* a page nothing may touch, under the stack */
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
  if (sparse_base) sparse_guard = sparse_base + off[A_STACK] - FB_PAGE; else
#endif
  mprotect((uint8_t *)fb + off[A_STACK] - FB_PAGE, FB_PAGE, PROT_NONE);
  fb->me.allowance = sub->allowance = mem; fb_reset();
}
#define PLACE(i) ((void *)((uint8_t *)fb + fb->a[i].off))
/* Working bytes, taken from the top of the text area and given back by resetting ntext. */
static void *talloc(size_t n) {
  room(A_TEXT, (uint64_t)ntext + n + 16); void *p = text + ntext;
  memset(p, 0, n); ntext += (n + 7) & ~(size_t)7; return p;
}
/* What no fail undoes, done while a choice is open, goes on the trail as kept: a note and its cell,
 * a faster form, code that was born. A fail back past it keeps what it holds (reclaim, below). */
static void kept(H kind, uint32_t key, H v) {
  if (!ncp) return;
  room(A_TRAIL, (uint64_t)ntrail + 1); trail[ntrail++] = (Trail){ kind, W->at, key, v };
}
static uint64_t byte_limit(int a) {          /* how far a table of bytes, the text or a process's own leaf bytes, may reach: its pages and what the allowance has left */
  const Area *t = &fb->a[a];
  uint64_t extent = pages_for(area_extent(t, t->peak)) + remaining_memory();
  uint64_t skip = t->off % FB_PAGE, limit = extent > skip ? extent - skip : 0;
  return limit < t->cap ? limit : t->cap;
}
static int64_t read_text(int a, const char *path, const uint8_t *send, uint64_t sendn, int64_t seconds, int keep_write) {   /* a file, or with send the answer of a local peer, */
  Area *t = &fb->a[a]; uint8_t *to = (a == A_TEXT ? text : bytes) + t->n; room(a, t->n + 16);   /* past what the area holds: the text, or the leaf bytes a node takes as they lie */
  uint64_t written = 0;
  int64_t result = send ? host.exchange(path, send, sendn, to, byte_limit(a) - t->n - 16, &written, seconds, keep_write)
                        : host.file_read(path, to, byte_limit(a) - t->n - 16, &written);
  if (t->n + written > t->peak) t->peak = t->n + written;
  return result;
}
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
static void *cell_leaf(H cell) { H door = USED(A_CELLS, cell) ? held[cell] : 0; return door && local_code(door) ? birth(door) : NULL; }   /* what the seed holds in a cell is a leaf the walker calls straight, host.call and no landing */
static void sha256(const uint8_t *msg, size_t len, uint8_t out[32]) {
  void *fn = cell_leaf(E(ID)); if (!fn) die("the cell of id holds no digest for this processor");
  size_t at = msg >= text ? (size_t)(msg - text) : ~(size_t)0; int in = at <= ntext && len <= ntext - at;
  if (!in && at < fb->a[A_TEXT].cap) die("a message to hash lies in the text beyond what it uses");
  uint64_t mark = ntext, done = 0, k; uint8_t *w = talloc(480 + (in ? 0 : len < PIECE ? len : PIECE));
  do { k = in || len - done < PIECE ? len - done : PIECE; if (!in) memcpy(w + 480, msg + done, k);   /* the bytes before it, and whether it is the last piece */
    int64_t arg[8] = { (in ? msg : w + 480) - text, (int64_t)k, w - text, (int64_t)done, done + k == len, 0, (int64_t)(intptr_t)fb, 5 };
    if (host.call(fn, arg).k) die("the leaf of id did not run"); } while ((done += k) < len);
  memcpy(out, w, 32); ntext = mark;
}
/* The digest of a file read in pieces of PIECE bytes, a whole number of blocks, through the same leaf: the state stays in its
 * scratch from piece to piece, and the last piece pads with the length of the whole. A file whose device, inode, size or
 * either time moved while it was read answers nothing. The answer is kept by those five: in the process, and as a file of
 * its own named by them in the folder region/rest.ck chose (kept_at), marked when used and held to kept_most bytes by taking
 * away those used longest ago, so a file is read once a machine while it stands as it was. */
static uint64_t kept_says[16][5]; static uint8_t kept_digest[16][32]; static unsigned nkept;
static char kept_at[PATH_MAX]; static uint64_t kept_most; static unsigned kept_due;   /* the folders written to since the start: 1 the digests, 2 the code */
static int kept_name(char *to, const uint64_t says[5]) {
  return *kept_at && snprintf(to, PATH_MAX, "%s/%016llx%016llx%016llx%016llx%016llx", kept_at, (unsigned long long)says[0], (unsigned long long)says[1],
    (unsigned long long)says[2], (unsigned long long)says[3], (unsigned long long)says[4]) < PATH_MAX; }
static void kept_note(const uint64_t says[5], const uint8_t d[32]) { memcpy(kept_says[nkept % 16], says, 5 * 8); memcpy(kept_digest[nkept % 16], d, 32); nkept++; }
static int sha256_file(const char *path, uint8_t out[32]) {
  void *fn = cell_leaf(E(ID)); if (!fn) die("the cell of id holds no digest for this processor");
  uint64_t says[5], first[5], at = 0, mark = ntext; uint8_t *w = talloc(480 + PIECE), *m = w + 480; int64_t got; char name[PATH_MAX];
  do {
    if ((got = host.file_piece(path, at, m, PIECE, says)) < 0) { ntext = mark; return 0; }
    if (!at) { int kept = 0; memcpy(first, says, sizeof first);
      for (unsigned k = 0; k < nkept && k < 16 && !kept; k++) if (!memcmp(kept_says[k], says, sizeof says)) { memcpy(out, kept_digest[k], 32); kept = 1; }
      if (!kept && kept_name(name, says) && host.file_kept(name, out, 32)) { kept_note(says, out); kept = 1; }
      if (kept) { if (says[2] > (uint64_t)got) host.file_piece(path, says[2], m, 0, says); ntext = mark; return 1; } }
    if (memcmp(first, says, sizeof says)) { ntext = mark; return 0; }
    int last = at + (uint64_t)got >= says[2] || (uint64_t)got < PIECE;
    int64_t arg[8] = { m - text, got, w - text, (int64_t)at, last, 0, (int64_t)(intptr_t)fb, 5 };
    if (host.call(fn, arg).k) die("the leaf of id did not run");
    at += (uint64_t)got; if (last) break;
  } while (1);
  if (at != says[2]) { ntext = mark; return 0; }
  memcpy(out, w, 32); kept_note(says, out);
  if (kept_name(name, says) && host.file_write(name, out, 32) == 32) kept_due |= 1;
  ntext = mark; return 1;
}

/* ---- the store ---------------------------------------------------------------------
 * A node record is its blueprint's handle, its writer, and either bytes or child handles.
 * Equal nodes share one handle, found by a cheap hash and decided by comparing content.
 * The content id is computed the first time it is asked for. */
static long long catn(H h) {              /* catalogue number of h, or -1 */
  if (h >= 1 && h <= SEEDED) return h - 1;
  if (!h || nd[h].comp || nd[h].bp != ROOT) return -1;
  long long v = 0; for (uint32_t i = nd[h].n; i > 0; i--) v = v << 8 | bytes[nd[h].off + i - 1];
  return v;
}
static int utf8_ok(const uint8_t *s, size_t n) {
  for (size_t i = 0; i < n; ) {
    uint8_t c = s[i]; uint32_t cp_; size_t k;
    if (c < 0x80) { i++; continue; }
    else if ((c & 0xe0) == 0xc0) { k = 1; cp_ = c & 0x1f; }
    else if ((c & 0xf0) == 0xe0) { k = 2; cp_ = c & 0x0f; }
    else if ((c & 0xf8) == 0xf0) { k = 3; cp_ = c & 0x07; }
    else return 0;
    if (i + k >= n) return 0;
    for (size_t j = 1; j <= k; j++) { if ((s[i+j] & 0xc0) != 0x80) return 0; cp_ = cp_ << 6 | (s[i+j] & 0x3f); }
    if ((k == 1 && cp_ < 0x80) || (k == 2 && cp_ < 0x800) || (k == 3 && cp_ < 0x10000)) return 0;
    if (cp_ > 0x10ffff || (cp_ >= 0xd800 && cp_ <= 0xdfff)) return 0;
    i += k + 1;
  }
  return 1;
}
/* The statuses are rows of region/layout.ck (fb.statuses), made into fb.h: a number for each, S_OK the first, and its word. */
typedef int Status;
/* spec/node-encoding.md sections 4 and 5: the rule a node with this blueprint breaks, or NULL. */
static int numeric_io, ported;             /* ids in and out (ck execute IMAGE); ported: the numeric port, called with the image alone (seed-run IMAGE) */
static H notice(Status status); static H make_far(int comp, H bp, const void *payload, uint64_t n);
static Status rule(int comp, H bp, const void *payload, uint64_t n) {
  const uint8_t *b = payload;
  if (!bp) return S_NOTHING_BLUEPRINT;
  if (comp) for (uint64_t i = 0; i < n; i++) if (!((const H *)payload)[i]) return S_NOTHING_CHILD;
  long long c = catn(bp);
  if (c < 0 || c >= 32) return S_OK;
  if (c == 15 || c >= 17) return S_KEPT;
  if (c == 16) return comp ? S_OK : S_COMPOSITE_ONLY;
  if (comp) return S_LEAF_ONLY;
  switch (c) {
  case 0: return (n >= 1 && n <= 8 && b[n-1] != 0 && !(n == 8 && b[7] & 0x80)) ? S_OK : S_ORDINAL;
  case 2: return utf8_ok(b, n) ? S_OK : S_UTF8;
  case 3: return (n == 0 || b[n-1] != 0) ? S_OK : S_MINIMAL;
  case 4:
    if (n == 0) return S_OK;
    if (b[n-1] == 0x00 && (n == 1 || !(b[n-2] & 0x80))) return S_MINIMAL;
    if (b[n-1] == 0xff && n >= 2 && (b[n-2] & 0x80)) return S_MINIMAL;
    return S_OK;
  case 5: case 9:  return n == 1 ? S_OK : S_WIDTH;
  case 6: case 10: return n == 2 ? S_OK : S_WIDTH;
  case 7: case 11: return n == 4 ? S_OK : S_WIDTH;
  case 8: case 12: return n == 8 ? S_OK : S_WIDTH;
  case 13: {
    if (n != 4) return S_WIDTH;
    uint32_t u = (uint32_t)b[0] | (uint32_t)b[1] << 8 | (uint32_t)b[2] << 16 | (uint32_t)b[3] << 24;
    return ((u & 0x7f800000u) == 0x7f800000u && (u & 0x007fffffu) && u != 0x7fc00000u) ? S_NAN : S_OK; }
  case 14: {
    if (n != 8) return S_WIDTH;
    uint64_t u = 0; for (int i = 7; i >= 0; i--) u = u << 8 | b[i];
    return ((u & 0x7ff0000000000000ull) == 0x7ff0000000000000ull && (u & 0x000fffffffffffffull)
            && u != 0x7ff8000000000000ull) ? S_NAN : S_OK; }
  }
  return S_OK;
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
static void regrow(int a, H *t, H from, H to, uint64_t want) {   /* a table by content made again for want, with [from, to); the first holds what a start makes before an image (catalogue, region/rest.ck) */
  if (from > to) die("a lane's working nodes would begin below what it has settled: the table by content cannot be made again over them"); uint64_t c = AR(a)->n ? AR(a)->n : 16384; while (want * 2 > c) c *= 2;
  sroom(a, c); memset(t, 0, (size_t)c * sizeof *t); AR(a)->n = c; if (to > from) tables(table_leaf(), 0, a, from, to);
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
COLD H through_node(int comp, H bp, const void *payload, uint64_t n) { H door = USED(A_CELLS, E(NODE)) ? held[E(NODE)] : 0; uint64_t was = nn, top = comp ? nkids : nbytes;
  if (door != node_door) { node_fn = NULL; node_door = door; node_fn = door && local_code(door) ? birth(door) : NULL; } if (!node_fn) return 0;
  room(A_NODES, nn + 1); if (comp) { room(A_CHILDREN, top + n); memcpy(kids + top, payload, n * sizeof(H)); nkids = top + n; } else { room(A_LEAF_BYTES, top + n); memcpy(bytes + top, payload, n); nbytes = top + n; }
  void *fn = node_fn; int64_t arg[8] = { comp, bp, (int64_t)(comp ? top * 4 : top), (int64_t)n, 0, 0, (int64_t)(intptr_t)fb, 4 }; node_fn = NULL; Ret r = host.call(fn, arg); node_fn = fn;
  int no = r.k == 3 || r.k == 7; uint64_t at = no ? 0 : (uint64_t)r.v >> 32; H h = no ? 0 : (H)r.v; if ((r.k && !no) || nn != was || (at ? h != was || at > tcap || tab[at - 1] : h >= was)) die("the cell of node holds no maker for this processor, or it answered no node of this content");
  if (at) { tab[at - 1] = h; nn++; charged->made++; } else if (comp) nkids = top; else nbytes = top; return h; }
/* The one node with this content. Refused content sets *why and answers nothing. A node made while
 * no choice is open, and none made under one still stands, is settled at once: no fail can reach
 * it. Any other is working and found by the process's own index until a commit settles it (walk).
 * A settled node's parts are settled, so the settled index is asked only when this node's are.
 * A new record is whole before nn moves past it; its writer is the node now running. */
HOT H make(int comp, H bp, const void *payload, uint64_t n, Status *why, const int far) {     /* far: in a named substrate */
  if (!far && (bp || nn > 1)) { if ((*why = rule(comp, bp, payload, n))) return 0; }     /* a member comes here from the other, past its rule */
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
  else { room(A_LEAF_BYTES, nbytes + n); x->off = nbytes; if (payload != bytes + nbytes) memcpy(bytes + nbytes, payload, sz); nbytes += n; }   /* a file read whole lies there */
  if (!settle) tab[i] = (H)nn; else if (!far) stab[s] = (H)nn; else if ((h = publish((H)nn, s)) != nn) { if (comp) nkids -= n; else nbytes -= n; return h; }   /* its place is free again: none saw it */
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
  sroom(a, c); memset(t, 0, (size_t)c * sizeof *t); AR(a)->n = c;
  if (a == A_BY_ID) W->ids = (uint32_t)live; else sub->ids = live;
  for (H x = from; x < to; x++) if (nd[x].ida && x != skip) t[idslot(t, c, NID(x))] = x;
}
/* A node's id lies beside it, in the area of ids, only once it is asked for. The table by id that
 * finds it is the settled one or the process's own, as the node is; a place is counted when taken. */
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
  room(A_IDS, nids + IDREC); memcpy(ids + nids, &h, 4); memcpy(ids + nids + 4, id, 32); uint32_t z = 0, r = (uint32_t)(nids / IDREC);
  if (shared ? CAS(nd[h].ida, &z, r) : (nd[h].ida = r, 1)) nids += IDREC; index_id(h);     /* the record is whole before one swap gives it to the node */
}
static const uint8_t *idof(H h) {         /* section 3 */
  if (!nd[h].ida) { uint64_t m = ntext; size_t len; uint8_t *b = cbytes(h, &len), id[32]; sha256(b, len, id); ntext = m; setid(h, id); }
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
  if (h) { uint8_t id[32]; sha256(b, len, id); setid(h, id); }
  return h;
}
static H catalogue(uint64_t n) {
  Status why;
  if (n < SEEDED) return E(n);
  uint8_t b[8]; uint32_t len = 0;
  for (; n; n >>= 8) b[len++] = (uint8_t)n;
  return mk(0, ROOT, b, len, &why);
}
static void store_init(void) {
  Status why; uint8_t b[4];
  mk(0, 0, "", 0, &why);                                  /* the root: blueprint nothing, no bytes */
  for (uint32_t n = 1; n < SEEDED; n++) { b[0] = (uint8_t)n; mk(0, ROOT, b, 1, &why); }
  memcpy(sub->magic, FB_SUBSTRATE_MAGIC, 8); memcpy(fb->magic, FB_MAGIC, 8);   /* from here a reader can make sense of the region */
}
static H txt(const char *s) { Status why; return mk(0, E(TEXT), s, strlen(s), &why); }
static int geti(H h, int64_t *out) {
  if (!h || nd[h].comp || nd[h].bp != E(INT) || nd[h].n > 8) return 0;
  uint32_t n = (uint32_t)nd[h].n; const uint8_t *b = bytes + nd[h].off;
  uint64_t u = (n && (b[n-1] & 0x80)) ? ~0ull : 0;
  for (uint32_t i = n; i > 0; i--) u = u << 8 | b[i-1];
  *out = (int64_t)u; return 1;
}
static H CK_LEAF_ABI mki(int64_t v) {
  uint8_t b[8]; uint32_t n = 8; Status why;
  for (int i = 0; i < 8; i++) b[i] = (uint8_t)((uint64_t)v >> (8 * i));
  while (n > 1 && ((b[n-1] == 0x00 && !(b[n-2] & 0x80)) || (b[n-1] == 0xff && (b[n-2] & 0x80)))) n--;
  if (n == 1 && b[0] == 0) n = 0;
  return mk(0, E(INT), b, n, &why);
}

/* ---- section 6: stored nodes, read --------------------------------------------------------
 * spec/node-encoding.md, section 8: CKNODES and a line end, the format word 1, how many records and how
 * many bytes they take, then each record: its kind, its blueprint, how many parts, then its bytes or its parts. A part is
 * an entry below 128, or 128 more than an earlier record. Each node is one record, written once; the last is the node,
 * and what follows the records lies beside it. The canonical print is read and written in form/read.ck and form/print.ck. */
static const uint8_t NODES_MAGIC[8] = { 'C', 'K', 'N', 'O', 'D', 'E', 'S', '\n' };
#define LE4(p) ((uint32_t)(p)[0] | (uint32_t)(p)[1] << 8 | (uint32_t)(p)[2] << 16 | (uint32_t)(p)[3] << 24)
static int vouching;                      /* the bytes read are those of a file our writers' rows are read from */
static H read_nodes(const uint8_t *b, uint64_t len, Status *why) {
  uint64_t count = len >= 20 ? LE4(b + 12) : 0, size = len >= 20 ? LE4(b + 16) : 0, at = 20; H x = 0; nopen = 0;
  if (len < 8 || memcmp(b, NODES_MAGIC, 8)) { *why = S_SYNTAX; return 0; }
  if (len < 20 || LE4(b + 8) != 1 || size > len - 20 || !count || count > size / 9) { *why = S_SHORT; return 0; }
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
static void *birth(H leaf) {              /* the leaf's instructions, runnable; NULL if this host cannot */
  uint8_t *code = (uint8_t *)(uintptr_t)W->code; uint64_t n = nd[leaf].n;
  for (uint32_t i = 0; i < nborn; i++) if (born[i].leaf == leaf) return code + born[i].off;
  uint64_t cap = fb->a[A_TEXT].cap < CODE_REGION ? fb->a[A_TEXT].cap : CODE_REGION;
  if (!n) return NULL;
  uint64_t next = W->ncode + ((n + 15) & ~15ull);
  if (next > cap) area_full(A_BORN_CODE);
  room(A_BORN_CODE, (uint64_t)nborn + 1);
  if (ncp) room(A_TRAIL, (uint64_t)ntrail + 1);
  if (!fits_growth(W->ncode, next)) area_full(A_BORN_CODE);
  if (!code) { if (!(code = host.code_map((size_t)cap))) return NULL; W->code = (uint64_t)(uintptr_t)code; }
  void *fn = code + W->ncode;
  if (!host.code_publish(fn, bytes + nd[leaf].off, n)) return NULL;
  born[nborn] = (Code){ E(CODE), W->at, leaf, W->ncode }; W->ncode = (uint32_t)next;
  kept(E(CODE), nborn, leaf); nborn++;
  return fn;
}

static uint32_t foreign;                  /* how often a step of a clean activation ran what no writer vouches for: an activation
                                          * is clean while this is what it was when it began (since) */
/* ---- the walker ------------------------------------------------------------------------
 * A machine with no C recursion whose registers are the region's Machine record.
 * Continuation frames are never changed once made, so a choice point can keep one and
 * return to it; fail drops whatever was made after it. */
static uint32_t push(uint32_t t, H node, uint32_t i, uint32_t env, uint32_t cut, uint32_t vals, uint32_t k, uint32_t aux) {
  room(A_FRAMES, (uint64_t)nfr + 1); fr[nfr] = (Frame){ E(FRAME), W->at, t, node, i, env, cut, vals, k, aux, nact, nlink }; return nfr++;
}
/* Before a call or a let in the last position makes its activation: the activations made since the
 * frame it answers to are given back when no open choice and no user above (up) can return to
 * them. So a loop written as a recursion runs in the room of one round. */
static void last(uint32_t up) {
  uint32_t keep = W->k ? fr[W->k].mact : 1;
  if (ncp && cp[ncp-1].mact > keep) keep = cp[ncp-1].mact;
  if (up >= keep) keep = up + 1;
  if (keep < nact) { nargp = act[keep].off; nact = keep; }
}
static uint32_t again(uint32_t env, uint32_t n) {       /* a new activation like env, with room for n arguments */
  Activation o = act[env]; if (n < o.n) n = o.n;
  last(o.up); room(A_ACTIVATIONS, (uint64_t)nact + 1); room(A_ARGUMENTS, (uint64_t)nargp + 2 * (uint64_t)n);
  memmove(ARGS(nargp), ARGS(o.off), sizeof(Argument) * o.n);      /* its own arguments may be the ones just given back */
  for (uint32_t i = o.n; i < n; i++) ARGS(nargp)[i] = (Argument){ 0, 0 };
  o.by = W->at; o.off = nargp; o.n = n; act[nact] = o; nargp += 2 * n;
  return nact++;
}
static uint32_t enter(H recipe, const H *a, uint32_t n, uint32_t lim, uint32_t up, uint32_t cut, uint32_t charged) {   /* charged: the binding its steps count for */
  room(A_ACTIVATIONS, (uint64_t)nact + 1); room(A_ARGUMENTS, (uint64_t)nargp + 2 * (uint64_t)n);
  for (uint32_t i = 0; i < n; i++) ARGS(nargp)[i] = (Argument){ a[i], 0 };
  act[nact] = (Activation){ E(ACTIVATION), W->at, recipe, nargp, n, lim, up, cut, charged, foreign }; nargp += 2 * n;
  return nact++;
}
/* What runs entry e. A program's own bindings are counted from 1 and a limit says how many of them
 * count: an implementation runs on the bindings beneath its own, so it can use the entry it
 * replaces and two entries can each be written with the other. Bindings made from outside the run
 * lie above all of those, are seen at every limit and are counted from OUT + 1. A limit holds
 * both counts, OWN when what is bound under it is the program's own, and COOL when a faster form
 * has declined above it: beneath that, the faster form of a binding that has declined in this run is not
 * tried again, so a recursion deeper than the stack declines once. 0: the bootstrap's code. */
#define B(b) ((b) > OUT ? &out[(b) - OUT - 1] : &bd[(b) - 1])
static uint32_t newest(H e, uint32_t lim) {             /* down the chain of e's own bindings, newest first */
  uint32_t i = USED(A_BOUND_BY_NODE, e) ? bykey[e] : 0;
  while (i > lim) i = bd[i-1].prev;
  return i;
}
static uint32_t bound(H e, H any, uint32_t lim) {       /* any: a second entry that also counts, or nothing */
  uint32_t j = lim >> 24 & OMOST, i, k;
  for (j = j > nout ? nout : j; j > 0; j--) if (out[j-1].entry && (out[j-1].entry == e || out[j-1].entry == any)) return OUT + j;
  i = newest(e, lim & PM); k = any ? newest(any, lim & PM) : 0;
  return i > k ? i : k;
}
static uint32_t under(uint32_t b, uint32_t lim) {       /* the limit that leaves out b and all above it */
  return b > OUT ? (lim & ~(OMOST << 24)) | (b - OUT - 1) << 24 : (lim & ~PM) | (b - 1);
}
/* The c links ending at vals hold values already copied out. When they are the newest
 * links and no open choice could return to them, their room is given back. */
static void unlink_vals(uint32_t vals, uint32_t c) {
  if (vals != nlink - 1 || nlink < c + 1 || (ncp && nlink - c < cp[ncp-1].mlink)) return;
  for (uint32_t j = 0, q = vals; j < c; j++, q = lk[q].next) if (q != vals - j) return;
  nlink -= c;
}
static long long argn(H x) {              /* which argument a node (arg k) names; -1 when it is not one */
  H i = x && nd[x].comp && nd[x].bp == E(ARG) && nd[x].n == 1 ? KID(x, 0) : 0; long long j = 0;
  if (!i || nd[i].comp || nd[i].bp != E(NAT) || nd[i].n > 3) return -1;
  for (uint32_t b = nd[i].n; b > 0; b--) j = j << 8 | bytes[nd[i].off + b - 1];
  return j;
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
static int is_data(long long e) { return e < QUOTE || e == RECIPE || (e > NATIVE_OP && e < BLUEPRINT) || e == BINDING || e == LAZY || e == TRAIL || e == CLOSED || e == ROOM || e == ROOM_TRAIL || e == SUBSTRATE || e == LANE; }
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
#define MARKS (uint32_t)nn, (uint32_t)ncoll, nkids, nbytes, N(A_ROOMS), nids
static uint32_t *fw; static H fm, ftop, fnode, ret_door, seed_frame_door; static uint64_t live_next; static uint32_t live_every = 1; static int living; static void forwarded(void); enum { LIVE_AT_EXIT = 256, PINNED_AT = 4096 };   /* living: 1 marks what the run holds, 2 forwards it */
static void root(H h) { if (h >= fm && h < ftop) fw[h - fm] = 1; }
#define FW(x) do { H f_ = (x); if (living == 1) root(f_); else if (f_ >= fm && f_ < ftop && fw[f_ - fm]) (x) = fw[f_ - fm]; } while (0)   /* a commit's forwarding: only what met equal content moves */
static H fwd(H h) { return h >= fm && h < ftop ? fw[h - fm] : h; }
static H byfwd(H h) { return h >= fm && h < ftop ? (fw[h - fm] ? fw[h - fm] : fnode) : h; }
static uint64_t roomlen(uint64_t at) { return sizeof(Room) + ((((Room *)(rooms + at))->size + 7) & ~7ull); }
/* ---- the calls code has not made yet ----------------------------------------------------------------------------------
 * A loop of base.floor's code for a recipe that calls itself more than once keeps the calls it has still to make in the area
 * pending, not in nodes: the walker makes none for them. A cell holds the values of one call; its next is the next of its chain,
 * and the loop keeps the heads of its two chains in slots of its frame, 0 where one is empty. A call of code also links its
 * cells from the newest push to the oldest, from pend_now, each stamped with the nodes' count at its push: a cell below one
 * stamped m or less names no node from m on, so a giving back from m looks no further. A cell popped or dropped is taken again
 * by the next of its length. A suspended function keeps its call's cells with its record, and a record taken away drops them. A
 * call that ends otherwise drops what it left. Words 1 to PEND_MOST + 1 head the free cells of each length. */
enum { PC_NEXT, PC_NEWER, PC_OLDER, PC_STAMP, PC_N, PC_VALUES, PEND_MOST = 127, PEND_FIRST = PEND_MOST + 2 };
enum { PEND_PUSH, PEND_POP, PEND_MOVE, PEND_DROP };
static uint32_t pend_now, pend_outer, pend_given;   /* this call's cells; those of the calls around it, each list's head naming the
                                                     * next such at its newer; those of the suspended function about to be entered */
static void pend_free(uint32_t c) { uint32_t *f = &pend[1 + pend[c + PC_N]]; pend[c + PC_NEXT] = *f; *f = c; }
static void pend_list_dropped(uint32_t c) { while (c) { uint32_t older = pend[c + PC_OLDER]; pend_free(c); c = older; } }
static void pend_taken(uint32_t c) {                  /* out of this call's list and given back */
  uint32_t newer = pend[c + PC_NEWER], older = pend[c + PC_OLDER];
  if (newer) pend[newer + PC_OLDER] = older; else pend_now = older;
  if (older) pend[older + PC_NEWER] = newer;
  pend_free(c);
}
static uint32_t pend_new(uint32_t n) {
  if (!N(A_PENDING)) { room(A_PENDING, PEND_FIRST); memset(pend, 0, PEND_FIRST * 4); N(A_PENDING) = PEND_FIRST; }
  uint32_t c = pend[1 + n];
  if (c) pend[1 + n] = pend[c + PC_NEXT];
  else { c = (uint32_t)N(A_PENDING); room(A_PENDING, (uint64_t)c + PC_VALUES + n); N(A_PENDING) = c + PC_VALUES + n; }
  pend[c + PC_NEWER] = 0; pend[c + PC_OLDER] = pend_now; if (pend_now) pend[pend_now + PC_NEWER] = c; pend_now = c;
  pend[c + PC_STAMP] = (uint32_t)nn; pend[c + PC_N] = n; return c;
}
/* What code asks of its chains, whose heads are the slots at a and b: a push of the n values at b onto a, answering 1 where one is
 * not a node; a pop of a's first call into the slots from b; the calls of b moved onto a, the last pushed first; both dropped. */
static uint64_t pend_asked(uint64_t *a, uint64_t *b, uint64_t n, uint64_t what) {
  if (what == PEND_PUSH) {
    if (n > PEND_MOST) return 1;
    for (uint64_t j = 0; j < n; j++) if (!b[j] || b[j] >> 32) return 1;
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
/* What code holds that a path left inside it keeps: what it gathered since the mark, from code_gathered in the gathering area,
 * the calls it has not made yet, and the slots the self tail calls of its loops write. A loop links those in its frame while it runs, the newest at the
 * machine's roots: the link before, then the slots' address with their number in its top sixteen bits. With marking they
 * are roots, else each is moved down with what it names. */
static uint32_t code_gathered = UINT32_MAX;
static void code_holds(int marking) {
  for (uint32_t i = code_gathered; i < ntk; i++) if (marking) root(tk[i]); else tk[i] = fwd(tk[i]);
  for (uint32_t c = pend_now; c && pend[c + PC_STAMP] > fm; c = pend[c + PC_OLDER]) {
    for (uint32_t j = 0; j < pend[c + PC_N]; j++) { uint32_t *v = &pend[c + PC_VALUES + j]; if (marking) root(*v); else *v = fwd(*v); }
    if (!marking && pend[c + PC_STAMP] > nn) pend[c + PC_STAMP] = (uint32_t)nn;
  }
  for (const uint64_t *l = (const uint64_t *)(uintptr_t)fb->me.roots; l; l = (const uint64_t *)(uintptr_t)l[0]) {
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
static void forgot(H h) { uint64_t s = hash(nd[h].comp, nd[h].bp, payload_of(h), nd[h].n), i = s & (tcap - 1); while (tab[i] && tab[i] != h) i = (i + 1) & (tcap - 1); if (tab[i] == h) tab[i] = 0;   /* the working indexes forget h, newest first */
  if (nd[h].ida) { for (i = idstart(NID(h), icap); idtab[i] && idtab[i] != h; i = (i + 1) & (icap - 1)) {} if (idtab[i] == h) idtab[i] = TOMB; } }
static void rekey(int a, uint32_t *t, H h, H n, int values) {   /* what a table keyed by handle holds for h goes with it to n; values: it holds a node, forwarded here */
  uint32_t v = later(a, h) ? t[h] : 0; if (v) { t[h] = 0; charge(a, n); t[n] = values ? fwd(v) : v; } }
static void reclaim(ChoicePoint *q) {
  fm = q->mnode; ftop = nn; fnode = q->node;
  if (sw > fm) die("a fail would give back settled nodes");
  uint64_t rtop = q->mtake;                 /* the rooms a note's cell keeps stand even where no node was made since: a room's leaf may be one a lane holds already */
  for (uint32_t i = q->mtrail; i < ntrail; i++) if (trail[i].bp == E(NOTE)) { kept_room(trail[i].key, q, &rtop, 0); kept_room(trail[i].old, q, &rtop, 0); }
  if (ftop <= fm) { N(A_ROOMS) = rtop; return; }
  uint64_t need = ntext + (uint64_t)(ftop - fm) * 4 + 64;
  if (need > fb->a[A_TEXT].peak && (need > fb->a[A_TEXT].cap || !fits_growth(area_extent(&fb->a[A_TEXT], fb->a[A_TEXT].peak), area_extent(&fb->a[A_TEXT], need)))) return;
  uint64_t mark = ntext, k = q->mkids, b = q->mbytes; fw = talloc((size_t)(ftop - fm) * 4);
  if (q->all == 2 || q->all == 3) root(q->coll); if (q->all == 3) root(q->i);
  root(W->v); root(W->reason); if (code_gathered != UINT32_MAX) code_holds(1); if (living) forwarded();
  for (uint32_t i = q->mcoll; i < ncoll; i++) root(coll[i].v);
  for (uint32_t i = q->mtrail; i < ntrail; i++) { root(trail[i].old); if (trail[i].bp == E(NOTE)) { root(trail[i].key); kept_room(trail[i].key, q, &rtop, 1); kept_room(trail[i].old, q, &rtop, 1); } }
  for (uint32_t i = 0; i < nout; i++) { root(out[i].entry); root(out[i].impl); root(out[i].fast); }
  for (uint32_t i = 0; read_top >= fm && i < nreads; i++) { root(reads[i].name); root(reads[i].content); }
  for (H h = ftop; h-- > fm; ) {          /* what is kept holds its blueprint, its parts, the room it names */
    if (!fw[h - fm] && !(living && nd[h].ida && (fw[h - fm] = 1))) continue;   /* and, for code, the nodes its bytes name by id; living, a node with an id is found by it */
    root(nd[h].bp);
    if (nd[h].comp) for (uint64_t i = 0; i < nd[h].n; i++) root(KID(h, i));
    else if ((icap || living) && code_target(h)) for (uint64_t o = 0; o + 32 <= nd[h].n; o++) { H r = byid(bytes + nd[h].off + o); if (r && r != TOMB) root(r); }
  }
  for (uint32_t i = q->mtrail; i < ntrail; i++) if (trail[i].bp == E(NOTE) && trail[i].key >= fm && trail[i].key < ftop) fw[trail[i].key - fm] |= 2;
  H to = fm; uint64_t pages = 0, last = ~0ull, flast = ~0ull;   /* where each kept node goes, and each page not yet used that */
  for (H h = fm; h < ftop; h++) if (fw[h - fm]) {   /* a cell moves onto, held or noted, counted once, and so does its mark */
    if ((fw[h - fm] & 2 || (h < N(A_CELLS) && on_page(A_CELLS, h) && held[h])) && !on_page(A_CELLS, to) && page_bit(A_CELLS, to) != last) {
      pages++; last = page_bit(A_CELLS, to); }
    if (h < N(A_FOREIGN_CELLS) && on_page(A_FOREIGN_CELLS, h) && fcell[h] && !on_page(A_FOREIGN_CELLS, to) && page_bit(A_FOREIGN_CELLS, to) != flast) {
      pages++; flast = page_bit(A_FOREIGN_CELLS, to); }
    fw[h - fm] = to++; }
  if (living) fnode = fwd(fnode);       /* the writer of a kept node whose own was given back: the node now running, where it comes to lie */
  if (pages && !fits_growth(fb->me.charged * FB_PAGE, (fb->me.charged + pages) * FB_PAGE)) { ntext = mark; return; }
  void *put = table_leaf(); room(A_GIVES, 4);   /* nothing past here can be full until every kept node is put back */
  for (H h = ftop; h-- > fm; ) {          /* the working indexes forget them all; living, they are settled, and their indexes are made again whole */
    if (!living || ncp || shared) forgot(h);
    if (!fw[h - fm]) { if (later(A_CELLS, h)) held[h] = 0; if (later(A_FOREIGN_CELLS, h)) fcell[h] = 0; }
    if (!(living && fw[h - fm]) && later(A_BOUND_BY_NODE, h)) bykey[h] = 0; if (later(A_PRINT_NUMBERS, h)) pnum[h] = 0;   /* living, a binding stays with its entry */
  }
  gives[0]++; gives[1] = fnode; gives[2] = fm; gives[3] = ftop; N(A_GIVES) = 4;
  nn = fm; if (shared) ST(ln->n, fm);     /* a watcher sees that places were given back, and none half moved */
  for (H h = fm; h < ftop; h++) {         /* each kept node moves down, its parts and cell with it */
    H n = fw[h - fm]; if (!n) continue;
    Node x = nd[h]; x.bp = fwd(x.bp); x.by = byfwd(x.by);
    if (x.comp) { for (uint64_t i = 0; i < x.n; i++) kids[k + i] = fwd(kids[x.off + i]); x.off = k; k += x.n; }
    else { memmove(bytes + b, bytes + x.off, x.n); x.off = b; b += x.n; }
    nd[n] = x;
    rekey(A_CELLS, held, h, n, !living); rekey(A_FOREIGN_CELLS, fcell, h, n, 0); if (living) rekey(A_BOUND_BY_NODE, bykey, h, n, 0);
  }
  nn = to; nkids = k; nbytes = b; if (shared) ST(ln->n, to);
  uint64_t w = q->mids;                   /* ids made since stay for the nodes that stay, moved down with them */
  for (uint64_t r = q->mids; r < nids; r += IDREC) {
    H o; memcpy(&o, ids + r, 4); H n = fwd(o);
    if (!n || (shared && (o < fm || o >= ftop) && (w = r + IDREC))) continue;   /* a settled node's id stays where every member reads it */
    if (w != r) memmove(ids + w, ids + r, IDREC);
    memcpy(ids + w, &n, 4); nd[n].ida = (uint32_t)(w / IDREC); w += IDREC;
  }
  nids = w;
  if (living) { living = 2; forwarded(); if (!ncp && !shared) { ntext = mark; return; } }   /* all the run holds is forwarded there, each once; live makes the settled indexes again, or with a choice open the working ones are made here */
  tables(put, 0, A_BY_CONTENT, fm, (H)nn);   /* back where they were found, in places they had */
  for (H h = fm; h < nn; h++) if (nd[h].ida) { uint64_t j = idslot(idtab, icap, NID(h)); W->ids += !idtab[j]; idtab[j] = h; }
  if (icap && (uint64_t)W->ids * 2 >= icap) idmake(A_BY_ID, idtab, sw, nn, 0); if (living) { ntext = mark; return; }
  if (q->all == 2 || q->all == 3) q->coll = fwd(q->coll); if (q->all == 3) q->i = fwd(q->i);
  W->v = fwd(W->v); W->reason = fwd(W->reason); if (code_gathered != UINT32_MAX) code_holds(0);
  for (uint32_t i = q->mcoll; i < ncoll; i++) { coll[i].v = fwd(coll[i].v); coll[i].by = byfwd(coll[i].by); }
  for (uint32_t i = q->mtrail; i < ntrail; i++) {
    Trail *e = &trail[i]; e->old = fwd(e->old); e->by = byfwd(e->by);
    if (e->bp == E(NOTE)) { e->key = fwd(e->key); charge(A_CELLS, e->key); }   /* its note is written there */
    else if (e->bp == E(FAST)) B(e->key)->fast = e->old;
    else { born[e->key].leaf = e->old; born[e->key].by = byfwd(born[e->key].by); }
  }
  for (uint32_t i = 0; i < nout; i++) {
    out[i].entry = fwd(out[i].entry); out[i].impl = fwd(out[i].impl); out[i].fast = fwd(out[i].fast); out[i].by = byfwd(out[i].by); }
  if (read_top >= fm) for (uint32_t i = read_top = 0; i < nreads; i++) { reads[i].name = fwd(reads[i].name); reads[i].content = fwd(reads[i].content);
    if (reads[i].name > read_top) read_top = reads[i].name; if (reads[i].content > read_top) read_top = reads[i].content; }
  for (uint64_t at = q->mtake; at < rtop; at += roomlen(at)) {          /* rooms made since: the kept and those under them */
    Room *r = (Room *)(rooms + at); r->bp = fwd(r->bp); r->by = byfwd(r->by); }
  N(A_ROOMS) = rtop; ntext = mark;
}
/* A choice that stays open after a fail back to it begins again where things stand now. */
static void rise(ChoicePoint *q) {
  q->mnode = (uint32_t)nn; q->mkids = nkids; q->mbytes = nbytes; q->mcoll = (uint32_t)ncoll; q->mtrail = (uint32_t)ntrail;
  q->mtake = N(A_ROOMS); q->mids = nids; }
/* Code gives back with the walker's own giving back: the nodes from m on, but what is held as above and what no fail undoes.
 * The marks a choice point would have taken there are read from the nodes made since. gathered: where the gathering stood. */
static void give_since(uint32_t m, uint32_t gathered) {
  if (nn <= m || sw > m) return;                          /* a settled node stays: a member's, made where no choice was open */
  ChoicePoint q = {0}; rise(&q); q.node = W->at; q.mnode = m;   /* the oldest node of each kind made since says where its parts began, and the lowest id where the ids did */
  for (H h = (H)nn; h-- > m; ) { *(nd[h].comp ? &q.mkids : &q.mbytes) = nd[h].off; if (nd[h].ida && (uint64_t)nd[h].ida * IDREC < q.mids) q.mids = (uint64_t)nd[h].ida * IDREC; }
  code_gathered = gathered < ntk ? gathered : (uint32_t)ntk; reclaim(&q); code_gathered = UINT32_MAX;
}
/* A loop of code goes on where a path was left (spec/core-operations.md, ask 252): nothing older than fb->keep is given back. */ static int code_frozen;
static void code_dropped(void) {                          /* a run of code that was left by a jump */
  back = NULL; fb->me.roots = 0; fb->keep = 0; code_frozen = 0; code_gathered = UINT32_MAX; pend_list_dropped(pend_now); pend_now = pend_given = 0;
  while (pend_outer) { uint32_t c = pend_outer; pend_outer = pend[c + PC_NEWER]; pend[c + PC_NEWER] = 0; pend_list_dropped(c); }
}
static uint64_t code_gives(uint64_t mark) {
  uint32_t m = (uint32_t)mark;
  if (!code_frozen && coding == 1) give_since(m < fb->keep ? fb->keep : m, (uint32_t)(mark >> 32));
  return (uint64_t)nn | (uint64_t)ntk << 32;
}
/* A store bounded by what is live: spec/core-operations.md, What is live, says when nodes are given back, and when a number or a leaf collects first. */
static int lifted; static H collected;   /* collected: where the last collection ended */
static uint64_t since_floor(void) { H from = collected > live_floor ? collected : live_floor; return nn > from ? nn - from : 0; }
static int pressed(void) { return (shared ? LD(sub->charged) : used_in(fb, sub)) * 8 > (shared ? sub->allowance : fb->me.allowance); }
static uint64_t next_collection(void) {
  uint64_t nodes = nn - lb;
  uint64_t used = shared ? LD(sub->charged) : used_in(fb, sub), most = shared ? sub->allowance : fb->me.allowance, available = used < most ? most - used : 0;
  uint64_t interval = nodes / (live_every ? live_every : 1);
  if (nodes && used && available < used) {
    uint64_t affordable = available / (used / nodes + 1);
    if (affordable < interval) interval = affordable;
  }
  return nn + (interval ? interval : 1);
}
#define LIVE_DUE (live_floor && !coding && nn >= live_next)
static void live(void) { if (W->handed >= nn) W->handed = (H)nn - 1; if (W->handed >= live_floor) live_floor = W->handed + 1; H low = shared && sw > live_floor ? sw : live_floor, f = ncp && cp[ncp-1].mnode > low ? cp[ncp-1].mnode : low; int alone = !ncp && !shared, ids_above = 0; if (2 * (nn - f) < nn - low) return; void *put = alone ? table_leaf() : NULL; live_next = next_collection(); if (alone && sicap && sub->ids * 2 + 4 >= sicap) idmake(SA(S_BY_ID), sidt, 1, (H)nn, 0); room(A_GIVES, 4); if (alone) { for (H h = sw = live_floor; h < nn; h++) ids_above |= nd[h].ida != 0; tables(put, 1, SA(S_BY_CONTENT), sw, (H)nn); } living = 1; give_since(f, (uint32_t)ntk);
  living = 0; if (alone) { tables(put, 0, SA(S_BY_CONTENT), sw, (H)nn); sw = (uint32_t)nn; if (ids_above && sicap) idmake(SA(S_BY_ID), sidt, 1, (H)nn, 0); } collected = (H)nn; live_next = next_collection(); }   /* under a choice: what was made since its mark, all of it working */
static void forwarded(void) {   /* everything the run holds, as a fail's giving back forwards what it keeps; with no choice open no fail is left for the trail to serve */
  FW(W->x); FW(W->v); FW(hand_e); FW(W->reason); FW(W->at); for (uint64_t i = 0; i < nhand; i++) FW(hand[i]); if (!ncp) ntrail = 0; for (uint32_t i = 0; i < ntrail; i++) { FW(trail[i].old); FW(trail[i].by); if (trail[i].bp == E(TRAIL) || trail[i].bp == E(NOTE)) FW(trail[i].key); }   /* with a choice open, what a fail would put back */
  for (uint32_t i = 0; i < ncp; i++) { FW(cp[i].node); FW(cp[i].by); if (cp[i].all == 2 || cp[i].all == 3) FW(cp[i].coll); if (cp[i].all == 3) FW(cp[i].i); } for (uint32_t i = 0; i < nrtrail; i++) FW(rtrail[i].by);
  for (uint32_t i = 1; i < nfr; i++) { FW(fr[i].node); FW(fr[i].by); if (fr[i].t == F_ASIDE) FW(fr[i].vals); }
  for (uint32_t i = 1; i < nlink; i++) { FW(lk[i].v); FW(lk[i].by); } for (uint32_t i = 0; i < nact; i++) { FW(act[i].recipe); FW(act[i].by); } for (uint32_t i = 0; i < nargp; i++) FW(argp[i]);
  for (uint32_t i = 0; i < ncoll; i++) { FW(coll[i].v); FW(coll[i].by); } for (uint32_t i = 0; i < nborn; i++) { FW(born[i].leaf); FW(born[i].by); }
  for (uint32_t i = 0; i < nbind + nout; i++) { Binding *b = i < nbind ? &bd[i] : &out[i - nbind]; FW(b->entry); FW(b->impl); FW(b->fast); FW(b->by); }
  for (uint64_t j = 0; j < nafter; j += (uint64_t)aft[j] + 1) for (uint32_t k = 1; k <= aft[j]; k++) FW(aft[j + k]);
  for (uint64_t at = 0; at < N(A_ROOMS); at += roomlen(at)) { FW(((Room *)(rooms + at))->bp); FW(((Room *)(rooms + at))->by); }
  for (uint64_t k = 0, o = fb->a[A_CELLS].off % FB_PAGE / 4, m; k < N(A_CELLS); k = m) { m = k + 64 - (k + o) % 64; if (m > N(A_CELLS)) m = N(A_CELLS); uint32_t any = on_page(A_CELLS, k) && m > fm; for (uint64_t j = k; on_page(A_CELLS, k) && j < m; j++) any |= (uint32_t)(held[j] - fm) < ftop - fm; for (uint64_t j = k; any && j < m; j++) if (held[j]) { FW(held[j]); if (living == 1) root((H)j); } }   /* a cell that holds is found again by its key's content; a run with no key and no value of the region is passed over */
  for (uint32_t i = 0; i < nreads; i++) { FW(reads[i].name); FW(reads[i].content); } FW(ret_door); FW(seed_frame_door);   /* the files read, and the walker's doors */
}
/* No choice is open: no fail can reach what was made under one, and it is settled where it stands,
 * the newest first as the working index forgets it. In a lone process nothing settles while working
 * nodes stand but this, and mk found no equal settled content for any of them; finding one here would
 * need the working state forwarded onto it, which is not built, so it ends the process. */
COLD void commit(void) {
  H from = sw, top = (H)nn; uint64_t m = 0, mark = ntext; int any = 0, over = 0;
  if (shared) { fm = from; ftop = top; fw = talloc((size_t)(top - from) * 4); }   /* where each goes that meets equal content; taken, like the room */
  else if (nn * 2 > scap) regrow(SA(S_BY_CONTENT), stab, 1, sw, nn);   /* both settled indexes have for them, before any moves, so a full leaves */
  for (H h = from; !shared && h < top; h++) m += nd[h].ida != 0;       /* nothing half done */
  if (m && (!sicap || (sub->ids + m) * 2 >= sicap)) idmake(SA(S_BY_ID), sidt, 1, top, 0);
  for (H h = top; h-- > from; ) forgot(h);
  /* Settling goes oldest first: the settled table is filled in the order of node numbers, so the newest leave it by
   * their places alone. A lone process meets nothing settled; a member may meet content another has settled since the search began. A node that
   * meets it is forwarded to the settled one and gives its place back: those made after it move down, as a fail's
   * giving back moves what it keeps, with their parts, their cells, their bindings and their ids, and are settled
   * where they come to lie. k and b: where the next kept children and bytes go, once a node of each kind was met. */
  H to = from; uint64_t k = ~0ull, b = ~0ull;
  for (H h = from; h < top; h++) {
    Node x = nd[h]; H o = to; uint32_t z = 0; uint64_t *c = x.comp ? &k : &b;
    if (*c == ~0ull) *c = x.off;
    if (any) {
      FW(x.bp); FW(x.by); for (uint64_t i = 0; x.comp && i < x.n; i++) FW(kids[x.off + i]);
      if (x.comp) memmove(kids + k, kids + x.off, (size_t)x.n * sizeof(H)); else memmove(bytes + b, bytes + x.off, x.n);
      x.off = *c; nd[to] = x;
    }
    uint64_t s = hash(x.comp, x.bp, payload_of(to), x.n); if (shared) o = publish(to, s); else if (found(stab, scap, &s, x.comp, x.bp, payload_of(to), x.n, 0)) die("a commit met content already settled"); else { nd[to].settled = 1; stab[s] = to; }
    if (o == to) *c += x.n; else ln->forwarded++;
    if (o != h) {
      if (!any) { any = 1; room(A_GIVES, 4); gives[0]++; gives[1] = 0; gives[2] = fm; gives[3] = ftop; N(A_GIVES) = 4; nn = to; ST(ln->n, to); }   /* a watcher sees places given back */
      fw[h - fm] = o;
      if (USED(A_CELLS, h) && held[h]) { over |= moved(A_CELLS, o); held[o] = held[h]; held[h] = 0;
        if (USED(A_FOREIGN_CELLS, h) && fcell[h]) { over |= moved(A_FOREIGN_CELLS, o); fcell[o] = fcell[h]; fcell[h] = 0; }
        else if (USED(A_FOREIGN_CELLS, o)) fcell[o] = 0; }
      if (USED(A_BOUND_BY_NODE, h) && bykey[h]) { over |= moved(A_BOUND_BY_NODE, o); bykey[o] = bykey[h]; bykey[h] = 0; }
      if (x.ida) memcpy(ids + (uint64_t)x.ida * IDREC, &o, 4);
    }
    if (x.ida) { if (o != to) CAS(nd[o].ida, &z, x.ida); index_id(o); }
    to += o == to;
  }
  if (any) { nn = to; if (k != ~0ull) nkids = k; if (b != ~0ull) nbytes = b; ST(ln->n, to); top = to; }
  if (any) forwarded();
  ntext = mark; if (shared) { TIDE; ST(sw, top); } else sw = top;
  if (over) area_full(A_CELLS);            /* the cells a forwarding moved took pages past the allowance: all is forwarded, and the run is told full */
}
/* Adopt maps a private start into a substrate lane. The target's remake leaf interns each node oldest first,
 * then forwards the member's roots. Lane zero supplies the catalogue. Handles already given to the program
 * must match the maker's start; a joiner waits for an unfinished maker and declines an incompatible start.
 * Once forwarding starts, an unrecoverable fault must terminate the member. */
/* A choice point is about to be made. The first one open keeps in seen how far each lane was settled
 * when the search began: one moment for all of them, so the lanes are looked at again when the tide moved meanwhile. */
static void opening(void) { uint64_t t; room(A_CHOICE_POINTS, (uint64_t)ncp + 1); if (ncp) return;
  if (!shared) seen[0] = sw; else do { t = LD(sub->tide); for (uint64_t j = LD(sub->a[S_LANES].n); j-- > 0; ) seen[j] = lsw(j, 0); } while (t != LD(sub->tide)); }
static void choice(H x, uint32_t all, uint32_t i, uint32_t coll, uint32_t env) {   /* a choice point made at x, where things stand now */
  opening(); cp[ncp] = (ChoicePoint){ E(CHOICE_POINT), x, all, x, i, env, W->k, nfr, nlink, nact, nargp, coll, nbind, ntrail, nafter, nrtrail, MARKS }; ncp++; }
static Ret remade(void *leaf, int64_t *arg) { uint64_t serve = W->serve; W->serve = 0; Ret r = host.call(leaf, arg); W->serve = serve; return r; }   /* the leaf asks the bootstrap nothing: an ask would make nodes, and ends the process here instead */
static Ret adopt(int64_t base, int64_t lane, int64_t name, int64_t leave) {
  Substrate *to = (Substrate *)(intptr_t)base; Ret no = { 0, 0 }, r = no; void *remake = cell_leaf(E(SUBSTRATE)); if (!remake) die("the cell of substrate holds no leaf for this processor to make its start again in a lane: it cannot join");
  if (shared || ncp || coding != 1 || !to || !name || to->version != FB_VERSION || lane < 0 || lane >= to->lanes || fb->a[A_CELLS].cap < SPAN) return no;   /* not from inside code, which holds handles */
  if (lane && (W->handeds > 1 || (W->handeds && W->handed != (H)leave))) return no;   /* a number given as a handle would name another node after: refused, not guessed */
  if (nn > sw) commit();
  const Node *ond = nd; H top = (H)nn, same = 1, from = lane ? SEEDED + 1 : 1; uint64_t mark = ntext, made; int was = coding, over = 0;
  fm = 0; ftop = top; fw = talloc((size_t)top * 4);
  int64_t b[31] = { (int64_t)(intptr_t)fb, base, (int64_t)(intptr_t)nd, (int64_t)(intptr_t)kids, (int64_t)(intptr_t)bytes, (int64_t)(intptr_t)ids, (int64_t)(intptr_t)fw, from, 0, top, 0, fb->me.rested, lane, [30] = 100000 };   /* the block the leaf reads (share/remake.ck) */
  int64_t arg[8] = { (int64_t)(intptr_t)b, from, 2, 0, 0, 0, (int64_t)(intptr_t)fb, 3 };
  if (lane && (r = remade(remake, arg)).k) { ntext = mark; return no; } else if (lane) same = (H)r.v;   /* the leaf waits for a maker still taking its start (remake.wait) */
  if (lane && same < fb->me.rested) { ntext = mark; return no; }   /* handles the start gave would name other nodes */
  coding = walking = 0; sub = to; shared = 1; strncpy((char *)fb->me.name, (const char *)(intptr_t)name, 31); arg[2] = 3; if (remade(remake, arg).k) die("the leaf did not point the tables at the lane");   /* the leaf points the process's tables at its part of the lane */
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
  b[26] = (int64_t)tbit[A_CELLS]; b[27] = (int64_t)tbit[A_BOUND_BY_NODE]; arg[1] = from; arg[2] = 4; if ((r = remade(remake, arg)).k) die("the leaf did not count the cells and bindings"); room(A_GATHERING_CHILDREN, ntk + 3 * r.v); b[28] = (int64_t)(intptr_t)(tk + ntk);
  for (arg[2] = 5; (r = remade(remake, arg)).k || r.v; arg[2] = 6) { if (r.k) die("the leaf did not move the cells and bindings"); over |= moved(r.v >> 32 & 1 ? A_CELLS : A_BOUND_BY_NODE, (H)r.v); }   /* the leaf moves each node's bindings and cell to its new handle (remake.carry); a page a new key needs is charged here */
  forwarded(); opening(); for (int i = 0; i < A_COUNT + S_COUNT; i++) FW(full_at[i]);   /* what the member has seen of each lane is taken now, as a search that begins takes it: the handles its start became lie below */
  fb->me.leave = leave > 0 && leave < top ? fwd((H)leave) : 0; atexit(leaving);   /* what the member runs last, however its run ends: */
  signal(SIGTERM, ending); signal(SIGINT, ending); signal(SIGHUP, ending);        /* at a signal that would end it, too */
  ntext = mark; walking = 1; coding = was; if (over) area_full(A_CELLS);
  return (Ret){ 1, 0 };
}
/* A cut closes the choices opened since c, but not a running outcome's: its body is failed out of,
 * and what the body did, a cut in it too, does not stay. So no choice ever opens again. */
static void cutto(uint32_t c) { uint32_t i = ncp; while (i > c && cp[i-1].all != 2) i--; ncp = i; }
/* A processor fault inside CPU code returns to the walker. Other processor faults end the process.
 * CPU returns carry a number (0), a truth value (1), a decline (3), or a node handle (4). */
static void crashed(int sig) {
  (void)sig; if (coding && pthread_equal(pthread_self(), walker)) siglongjmp(in_code, 1);   /* only on the walker's own thread */
  reads_flush(); put(2, "ck: the processor faulted outside any code a program gave it\n"); _exit(3);
}
static uint32_t left;
static void printing_dropped(uint32_t from) {            /* the marks of a print or a reading that was left by a jump */
  while (ntk > from) { H h = tk[--ntk]; if (h < N(A_PRINT_NUMBERS) && on_page(A_PRINT_NUMBERS, h)) pnum[h] = 0; }
  for (uint32_t j = 0; j < nopen; j++) if (opened[j] < N(A_PRINT_NUMBERS) && on_page(A_PRINT_NUMBERS, opened[j])) pnum[opened[j]] = 0;
}
/* A fault in code, or an area it fills, is met by the walker too, at the same place only when code took everything in the walker's
 * order, and code that keeps what the walker does not (calls not made yet, its own frames) can fill an area the walker does not. Where there is a recipe
 * to fall back on, either one ends the code as a decline: what it did is put back and the walker says what happens. */
static Ret called(void *fn, const int64_t *arg, int again) {        /* coding: how deep in calls of code; coded, the clock's time in them */
  int was = coding; int64_t t = was ? 0 : h_profile_clock();
  jmp_buf here, *outer = back; uint64_t text = ntext, parts = ntb; volatile Ret r = { 0, 3 };
  back = again ? &here : NULL;
  if (!again || !_setjmp(here)) { coding = was + 1; Ret got = host.call(fn, arg); r.v = got.v; r.k = got.k; }
  else { printing_dropped(left); W->mode = M_EVAL; ntext = text; ntb = parts; }
  back = outer; if (!was) fb->me.coded += (uint64_t)(h_profile_clock() - t);
  coding = was; return (Ret){ r.v, r.k }; }
static void faulted(void) { if (back) _longjmp(*back, 1); siglongjmp(in_code, 3); }   /* an operation code asked for faulted */
static int making;                        /* the code running was written by a writer, so what it packs is too */
static uint8_t writers[8][32]; static int nwriters;   /* the ids of our writers' (pack code ..) nodes, as the seed gives them */
static uint8_t entries[8][32]; static int nentries;   /* the ids of the writers' recipes the seed lists as entry points (rows of call) */
static int owned = 1;                     /* the code running was called as its writer's own: from a clean step, or at an entry point */
static uint8_t vouched[16][32]; static uint64_t vsize[16]; static int nvouched;   /* the ids and sizes of the files their rows are read from: a node read from one is trusted */
static char vname[16][64]; static uint8_t strange[16][32]; static uint16_t odd, said;   /* the path the seed names each by, bytes read by that name it does not vouch for, and which were said */
static void stranger(const char *path, H leaf) {   /* a file read by the name of one the seed vouches for, whose bytes are not those it vouches for */
  size_t pn = strlen(path);
  for (int i = 0; i < nvouched; i++) { size_t vn = strlen(vname[i]);
    if (pn < vn || strcmp(path + pn - vn, vname[i]) || (pn > vn && path[pn - vn - 1] != '/')) continue;
    if (nd[leaf].n != vsize[i] || memcmp(idof(leaf), vouched[i], 32)) { memcpy(strange[i], idof(leaf), 32); odd |= (uint16_t)(1u << i); } }
}
static void untrusted(H x) {             /* nodes read from those bytes run as no writer's, and slower: said once a file */
  for (int i = 0; i < nvouched; i++) if ((odd & ~said & 1u << i) && !memcmp(idof(x), strange[i], 32)) { said |= (uint16_t)(1u << i);
    put(2, "ck: "); put(2, vname[i]); put(2, " is not the file the seed vouches for: its rows run untrusted and slower until make header writes the seed for it\n"); }
}
static void stray(uint32_t env) { if (foreign != UINT32_MAX && act[env].since == foreign) foreign++; }   /* those that began before it are not clean now */
static uint32_t codex;                    /* what foreign was when the code running began: code a writer wrote is clean while it is still that */
static int writers_own(uint32_t env) {       /* an activation of a writer's recipe, or of a writer's file stepped: its places hold what that bound */
  H r = act[env].recipe; return nd[recipe_of(r)].trusted || (r && nd[r].trusted && !recipe_of(r));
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
  else if (USED(A_FOREIGN_CELLS, key) && fcell[key] && !(ncp && USED(A_CELLS, key) && held[key])) fcell[key] = 0;
}
static void read_cell(H key, uint32_t env) {
  if (USED(A_FOREIGN_CELLS, key) && fcell[key] && clean(env)) { if (coding) foreign++; else stray(env); }
}
static int vouches(H w, uint32_t env) {   /* a writer's (pack code ..) node, in a row read from its files, with nothing else run since that row began */
  int ok = w && nd[w].comp && nd[w].bp == E(PACK) && foreign != UINT32_MAX && act[env].since == foreign && nd[recipe_of(act[env].recipe)].trusted;
  for (int i = 0; w && nd[w].comp && nd[w].n && KID(w, 0) == E(CODE) && i < nwriters; i++) if (!memcmp(idof(w), writers[i], 32)) { if (!ok && nd[w].comp && nd[w].bp == E(PACK)) { if (act[env].since == UINT32_MAX) fb->me.unclean++; else fb->me.moved++; } return ok; }   /* a writer's pack not vouched: called from a step no writer took, or foreign moved since (rows of the region) */
  return 0;
}
/* Code answers nothing (k 5) with its status in v, when its answer is the nothing a last step gave and no bit of the four of
 * decline, nothing, fail and cut is set: 0x10, a sum out of range; 0x40, an operation it asked, whose reason is in the machine.
 * Code of base.floor declines with k 7 and its status, and fails when the fail is all of it. The walker's reason after a fail is the last nothing's: where
 * code turned a nothing into a fail it marks the machine loose, since an inline step's nothing left no reason there, and a fail
 * of code marked loose declines. The mark of a call is its callers' too: what it saw, they saw. */
#define NOTHING_WHY(s) ((s) == 0x10 ? S_RANGE : (s) == 0x40 ? S_OK : S_DECLINED)   /* any other declines */
/* ---- code that answers more than once ---------------------------------------------------------------------------------
 * A function base.floor writes for a recipe that answers more than once is suspended at each answer: it asks to have its frame
 * and the place it goes on at kept (ASK_SUSPEND), and returns with k 9. The record lies in the area suspended under a choice
 * point of all 4. A fail back to that choice calls the function again with RESUMED among what it is told; it asks for its frame
 * (ASK_RESUME) and goes on from that place, to the next answer or to a fail. A cut closes the choice and leaves its record,
 * which the next record made takes away. When such a function declines after an answer, what it marked since it began is put
 * back and the walker runs the recipe from its start and passes over the answers already given: a choice of all 5 holds how many
 * are left, beneath the walked run, and a frame F_ASIDE 4 passes them. */
enum { ASK_MKI = 247, ASK_MARKS = 248, ASK_MADE = 249, ASK_SUSPEND = 250, ASK_RESUME = 251, ASK_GIVE = 252, ASK_PEND = 253, RESUMED = 1u << 31, ASIDE_PASS = 4, ASIDE_HAND = 6, CHOICE_RESUME = 4, CHOICE_PASS = 5 };
/* Where marks stand: the bindings, those made from outside, the room trail, the cells' trail and the rooms. */
typedef struct { uint32_t bind, out, rtrail, trail, rooms; } Stood;
typedef struct { H bp; H by; H impl; H leaf; H v; uint32_t cp, given, argn, b, sees, up, cut, since, own, words, pend; H a[6]; int64_t told; int64_t pc; Stood began; } Suspended;
static Suspended *who;                    /* what the code being called suspends as: its recipe and values, its leaf, the answers given.
                                           * Each call of code has its own: one made within another leaves the other's as it was */
static int trying; static uint32_t hand_at; static H tried;   /* a call handed to a recipe: its code is tried first, and what it answered kept as an outcome; */
static int quiet(void) { return hand_at && nfr > hand_at && fr[hand_at].t == F_ASIDE && fr[hand_at].aux == ASIDE_HAND; }   /* hand_e: the cell of hands, read once the start is over; hand_at: the frame beneath the recipe, which counts no cost and hands nothing, while a fail or a fault has not taken it */
static uint64_t suspended, resuming;      /* the record code just made, its place plus one; the place of the one being entered again */
static void suspend(H v, const uint8_t *frame, int64_t size, int64_t pc) {
  while (N(A_SUSPENDED)) {                /* the records of choices that are gone */
    uint64_t at; Suspended s; memcpy(&at, susp + N(A_SUSPENDED) - 8, 8); memcpy(&s, susp + at, sizeof s);
    if (s.cp < ncp && cp[s.cp].all == CHOICE_RESUME && cp[s.cp].i == at / 8) break;
    pend_list_dropped(s.pend); N(A_SUSPENDED) = at; }
  Suspended s = *who; s.pend = pend_now; s.bp = E(CHOICE_POINT); s.by = W->at; s.v = v; s.cp = ncp; s.words = (uint32_t)(size - 96) / 8; s.pc = pc;   /* the slots lie from byte 96 */
  uint64_t at = N(A_SUSPENDED), head = (sizeof s + 7) & ~7ull, n = head + 8 * (uint64_t)s.words + 8; room(A_SUSPENDED, at + n);
  pend_now = 0; memcpy(susp + at, &s, sizeof s); memcpy(susp + at + head, frame + 96, 8 * (size_t)s.words); memcpy(susp + at + n - 8, &at, 8);
  N(A_SUSPENDED) = at + n; suspended = at / 8 + 1;
}
static int64_t resume_frame(uint8_t *frame) {
  Suspended s; memcpy(&s, susp + resuming, sizeof s); memcpy(frame + 96, susp + resuming + ((sizeof s + 7) & ~7ull), 8 * (size_t)s.words); return s.pc; }
/* ---- what code marked --------------------------------------------------------------------------------------------------
 * The journal of a call of code, in the order done: a note or a hold with its key, what the cell held and what was written,
 * and a mark, where the marks stood when a path code may leave was begun. A call that declines puts all of it back. A path
 * left puts back what a fail would, and notes stand. A call that answers writes the notes and the holds as the walker would
 * have, a hold on the cells' trail where a choice is open or its function is suspended. Each entry keeps fb->keep. */
enum { J_NOTE, J_HOLD, J_MARK, J_WORDS = 6 };
static Stood stood(void) { return (Stood){ nbind, nout, (uint32_t)nrtrail, (uint32_t)ntrail, (uint32_t)N(A_ROOMS) }; }
static void restood(const Stood *s) {     /* bindings, rooms and their bytes put back */
  while (nbind > s->bind) { nbind--; bykey[bd[nbind].entry] = bd[nbind].prev; }
  if (nout > s->out) nout = s->out;
  while (nrtrail > s->rtrail) { nrtrail--; memcpy(rooms + rtrail[nrtrail].at, &rtrail[nrtrail].old, 4); }
  N(A_ROOMS) = s->rooms;
}
static uint32_t *journal(uint32_t kind) {
  room(A_NOTED, (uint64_t)nnoted + J_WORDS); uint32_t *e = noted + nnoted; nnoted += J_WORDS; e[0] = kind; e[5] = fb->keep; return e; }
static int noting(void) { uint32_t j = 0; while (j < nnoted && noted[j] != J_NOTE) j += J_WORDS; return j < nnoted; }   /* a note the walker's run of the recipe would meet */
static void unsuspended(uint64_t from) {  /* the records of suspended functions from byte from on given up, with the calls they had not made */
  uint64_t top; Suspended over; while (N(A_SUSPENDED) && (memcpy(&top, susp + N(A_SUSPENDED) - 8, 8), top >= from)) { memcpy(&over, susp + top, sizeof over); pend_list_dropped(over.pend); N(A_SUSPENDED) = top; } }
static void unjournal(uint32_t from) {    /* latest first: the cells as they were, and what stood at each mark */
  for (uint32_t j = nnoted; j > from; ) { uint32_t *e = noted + (j -= J_WORDS);
    if (e[0] != J_MARK) held[e[1]] = e[2];
    else { Stood s = { e[1], e[2], e[3], 0, e[4] }; restood(&s); } }
}
static void path_left(uint32_t m) {       /* to the mark at m, which stays for the next path */
  uint32_t end = nnoted, w = m + J_WORDS;
  unjournal(m); fb->keep = noted[m + 5];
  for (uint32_t j = w; j < end; j += J_WORDS) if (noted[j] == J_NOTE) {
    memmove(noted + w, noted + j, J_WORDS * 4); noted[w+2] = held[noted[w+1]]; held[noted[w+1]] = noted[w+3]; w += J_WORDS; fb->keep = (uint32_t)nn; }
  nnoted = w;
}
static void stay(int made, int suspends) {   /* what a call that stays did, written in its order */
  for (uint32_t j = nnoted; j > 0; ) { uint32_t *e = noted + (j -= J_WORDS); if (e[0] != J_MARK) held[e[1]] = e[2]; }
  for (uint32_t j = 0; j < nnoted; j += J_WORDS) { uint32_t *e = noted + j;
    if (e[0] == J_MARK) continue;
    wrote(e[1], W->env, made);
    if (e[0] == J_NOTE) kept(E(NOTE), e[1], e[3]);
    else if (ncp || suspends) { room(A_TRAIL, (uint64_t)ntrail + 1); trail[ntrail++] = (Trail){ E(TRAIL), W->at, e[1], held[e[1]] }; }
    held[e[1]] = e[3];
  }
  nnoted = 0;
}
static void uncells(uint32_t from) {      /* the holds on the cells' trail since from put back; what no fail undoes stays on it */
  uint32_t w = from;
  for (uint32_t i = ntrail; i-- > from; ) if (trail[i].bp == E(TRAIL)) held[trail[i].key] = trail[i].old;
  for (uint32_t i = from; i < ntrail; i++) if (trail[i].bp != E(TRAIL)) trail[w++] = trail[i];
  ntrail = w;
}
static H answered(Ret r) { return r.k == 0 ? mki(r.v) : r.k == 1 ? (r.v ? E(YES) : E(NO)) : 0; }   /* a number or a truth value code answered */
static int landed(void *fn, int64_t *arg, H leaf, int own) {
  int fc = trying; trying = 0;
  arg[6] = (int64_t)(intptr_t)fb;         /* every call of code carries the region's address as its seventh argument */
  suspended = 0;
  int made = nd[leaf].trusted, was = making;       /* code given as bytes */
  if (!made) { stray(W->env); fb->me.unvouched++; }   /* landings of code no writer vouched for: a row of the region */
  fb->me.taken += reading && !made;       /* can read anything: a start that runs it is not saved. Code a writer wrote from nodes, here, in an image or read back by base.leaf, may */
  Stood stands = stood(); uint64_t rooms_n = stands.rooms;         /* code that declines is run again by the walker: what */
  if (!(arg[7] & RESUMED)) who->began = stands;                    /* it marked is put back first */
  uint64_t chain = fb->me.roots, held_back = nafter; fb->me.roots = 0;      /* each call of code links its own loops */
  uint32_t floor = fb->keep, began = (uint32_t)nn, gathering = (uint32_t)ntk, trailed = (uint32_t)ntrail, bindings = nbind + nout; fb->keep = began;
  uint64_t effects = N(A_EFFECTS), redone = passing < passend ? passing : effects;     /* its rows of effects, and those a walk of it passes */
  uint32_t around = pend_now; if (around) { pend[around + PC_NEWER] = pend_outer; pend_outer = around; }
  pend_now = pend_given; pend_given = 0;                           /* each call of code holds its own calls not made */
  W->fresh = !ncp && rooms_n < UINT32_MAX ? (uint32_t)rooms_n : UINT32_MAX;   /* those it takes itself, no choice open, are given back whole */
  uint32_t had = codex; codex = foreign; uint64_t loose = W->loose; W->loose = 0; int was_owned = owned; owned = own;
  left = ntk; making = made; Ret r = called(fn, arg, who->impl != 0); making = was; ntk = left;   /* what code gathered and left is given back */
  pend_list_dropped(pend_now); pend_now = around; if (around) { pend_outer = pend[around + PC_NEWER]; pend[around + PC_NEWER] = 0; }
  fb->me.roots = chain; fb->keep = floor ? (uint32_t)nn : 0;
  int failed = r.k == 7 && r.v == 4 && !W->loose; W->loose |= loose; owned = was_owned;
  if (fc && (r.k <= 1 || (r.k == 4 && r.v && known(r.v)) || failed || (r.k == 5 && NOTHING_WHY(r.v) != S_DECLINED))) {   /* a call tried keeps its answer and declines */ H v = r.k == 0 ? mki(r.v) : r.k == 1 ? (r.v ? E(YES) : E(NO)) : r.k == 4 ? (H)r.v : 0; tried = v ? seen_as(S_NODE, v) : seen_as(S_NOTHING, notice(failed ? S_NO_PATH : NOTHING_WHY(r.v))); r.k = 3; }
  if (r.k == 3 || (r.k == 4 && !r.v) || (r.k == 5 && NOTHING_WHY(r.v) == S_DECLINED) || (r.k == 7 && !failed) || (r.k == 9 && who->impl && noting())) {   /* a note stands, so no walk can redo what follows one: code that noted answers more than once only where it has no recipe */
    if (r.k == 9) unsuspended((suspended - 1) * 8); unjournal(0); nnoted = 0; restood(&stands); codex = had; if (who->impl) passing = redone, passend = N(A_EFFECTS); else N(A_EFFECTS) = effects;   /* the walker makes again what it */
    if (!coding && !tried && ntrail == trailed && nbind + nout == bindings && nafter == held_back) give_since(began, gathering);   /* needs, */
    return 0; }                                                                           /* so the nodes made here are given back */
  if (!ncp && r.k != 9) nrtrail = 0;                               /* a function suspended keeps what puts back all it marked */
  if (!coding && passing >= passend) N(A_EFFECTS) = passing = passend = 0;     /* no call of code is open that a walk could run again */
  coding++; int was_making = making; making = made; int noting_owned = owned; owned = own;
  stay(made, r.k == 9);
  coding--; making = was_making; owned = noting_owned; codex = had;
  if (r.k == 9) {                         /* an answer, and the function suspended: the choice that enters it again */
    if (!suspended) die("code answered that it suspended and kept nothing");
    Suspended s; memcpy(&s, susp + (suspended - 1) * 8, sizeof s); choice(W->at, CHOICE_RESUME, (uint32_t)(suspended - 1), 0, W->env);
    W->v = s.v; return 1; }
  if ((uint64_t)r.k <= 1) W->v = answered(r);
  else if (r.k == 4 && known(r.v)) { W->v = (H)r.v; if (nd[r.v].comp && USED(A_CELLS, E(FAST)) && held[E(FAST)] && nd[r.v].bp == held[E(FAST)]) W->k = push(F_ASIDE, (H)r.v, 0, 0, W->cut, W->reason, W->k, 1); }   /* code answered a node under the entry the cell of fast holds: the rest of its call, which the walker goes on with from the top, so what waits between two steps has its turn */
  else if (r.k == 5) { W->v = 0; if (NOTHING_WHY(r.v) != S_OK) W->reason = notice(NOTHING_WHY(r.v)); }   /* nothing with its reason */
  else if (failed) { W->v = 0; return 2; }                        /* it failed: the reason is the walker's, in the machine */
  else { W->v = 0; W->reason = notice(S_RANGE); }
  return 1;
}
/* The values code is given: an integer as the number it is, any other as its node's handle. The
 * eighth argument says how many there are and, above its low byte, has a bit for each that came
 * as a handle. Code that takes numbers only declines when a bit is set. */
static int given(const H *a, uint32_t c, int64_t *arg) {
  if (c > 6) return 0;
  arg[7] = c; for (uint32_t j = 0; j < c; j++) if (!geti(a[j], &arg[j])) { arg[j] = a[j]; arg[7] |= 256 << j; }
  return 1;
}
/* A leaf entered at function k of its table, (LEAF k): a node whose blueprint is the leaf, as base.floor writes one leaf for a
 * list of recipes. The leaf, and in at the offset of that word of its table, which must be a branch; else nothing. */
static H entered(H x, uint64_t *at) {
  int64_t k; *at = 0;
  if (!x || !nd[x].comp) return x;
  H leaf = nd[x].bp;
  if (nd[x].n != 1 || !leaf || nd[leaf].comp || !code_target(leaf) || !geti(KID(x, 0), &k) || k < 0 || (uint64_t)k + 2 > nd[leaf].n / 4) return 0;
  if (bytes[nd[leaf].off + 4 * ((uint64_t)k + 1) + 3] >> 2 != 5) return 0;
  *at = 4 * ((uint64_t)k + 1); return leaf;
}
/* Every invocation, direct or attached to a recipe, uses the ABI carried by the leaf. */
static Status execute_code(H leaf, const H *values, uint32_t count, H node, uint32_t from, int own, Suspended *as) {
  H whole = leaf; uint64_t at; leaf = entered(leaf, &at);
  uint64_t abi = code_target(leaf);
  int64_t args[8] = {0};
  if (!abi) return S_KIND;
  if (node) { args[0] = node; args[1] = from; args[7] = count; }
  else if (!given(values, count, args)) return S_KIND;
  void *fn = HOST_ABI && abi == HOST_ABI ? birth(leaf) : NULL;
  if (!fn) return S_NO_NATIVE;
  Suspended bare = {0}, *outer = who; who = as ? as : &bare; who->leaf = at ? whole : leaf; who->told = args[7]; who->own = (uint32_t)own;
  int got = landed((uint8_t *)fn + at, args, leaf, own); who = outer; return got == 2 ? S_NO_PATH : got ? S_OK : S_DECLINED;     /* no-path: it failed */
}
/* A native code asks for is called here and kept as a row of effects: its leaf, values as the leaf takes them, answer. When that code declines, the walker
 * running its recipe again passes over each row where it meets its native (code meets the next row whatever its leaf), and a row met with other values faults. */
static int passed(H leaf, const H *a, uint32_t c, int code) { int64_t arg[8] = {0}; uint64_t *e = fx + passing / 8; if (passing >= passend || (!code && e[0] != leaf)) return 0;
  passing += 8 * FX; if (e[0] != leaf || !given(a, c, arg) || (arg[6] = (int64_t)(intptr_t)fb, memcmp(e + 1, arg, 64))) fault(S_IRREVERSIBLE); else W->v = answered((Ret){ (int64_t)e[9], (int64_t)e[10] }); return 1; }
static void native_asked(const H *a, uint32_t c) {
  uint64_t at, n = N(A_EFFECTS), *e; H leaf = c ? entered(a[0], &at) : 0; int64_t arg[8] = {0}; void *fn = leaf && local_code(leaf) ? birth(leaf) : NULL;
  if (!fn || !given(a + 1, c - 1, arg)) { fault(S_KIND); return; } if (passed(a[0], a + 1, c - 1, 1)) return; arg[6] = (int64_t)(intptr_t)fb; Ret r = host.call((uint8_t *)fn + at, arg);
  room(A_EFFECTS, n + 8 * FX); e = fx + n / 8; e[0] = a[0]; memcpy(e + 1, arg, 64); e[9] = (uint64_t)r.v; e[10] = (uint64_t)r.k; N(A_EFFECTS) = n + 8 * FX; W->v = answered(r); }
/* What the walker runs a recipe on when binding b of it is applied under lim from activation from. */
static uint32_t sees_of(uint32_t b, uint32_t lim, uint32_t from) {
  return b > OUT ? (lim & PM) | out[b-OUT-1].sees << 24                         /* bound from outside, it acts from there */
                 : (lim & OMOST << 24) | bd[b-1].sees | (act[from].lim & OWN);  /* the program's own acts as its user does */
}
/* A fail came back to a choice of a suspended function: it is entered again where it was. When it declines, what it marked
 * since it began is put back, and the walker runs its recipe and passes over the answers given. */
static void again_in(uint64_t at) {
  unsuspended(at + 1); Suspended s; memcpy(&s, susp + at, sizeof s); N(A_SUSPENDED) = at; resuming = at; pend_given = s.pend;   /* those above it are of choices the fail passed */
  Suspended as = s, *outer = who; as.given++;
  uint64_t off; H leaf = entered(s.leaf, &off); void *fn = leaf ? birth(leaf) : NULL;
  if (!fn) die("a suspended function is no longer code");
  int64_t args[8] = {0}; args[7] = s.told | RESUMED;
  int froze = code_frozen; code_frozen = 1;
  who = &as; int got = landed((uint8_t *)fn + off, args, leaf, (int)s.own); who = outer; code_frozen = froze;
  if (got) { W->mode = got == 2 ? M_FAILED : M_RET; return; }
  if (!s.impl) { fault(S_DECLINED); return; }    /* code asked for as it is has no recipe: a nothing after its answers would end them as all there are */
  restood(&s.began); uncells(s.began.trail);   /* what the function did before its answers is done again by the walker */
  B(s.b)->fell++; uint32_t i = ncp; choice(W->at, CHOICE_PASS, s.given + 1, 0, W->env);
  W->k = push(F_ASIDE, 0, i, W->env, W->cut, 0, W->k, ASIDE_PASS);
  W->env = enter(s.impl, s.a, s.argn, s.sees | COOL, s.up, s.cut, s.b); act[W->env].since = s.since; W->cut = ncp; W->x = KID(s.impl, 0); W->mode = M_EVAL;
}
static H cell_of(uint64_t w, H e) { Status why; H k = mk(1, catalogue(w), &e, 1, &why); return k && USED(A_CELLS, k) ? held[k] : 0; }   /* (held (join w (tuple e))) */
/* Something bound from outside sits on an operation of the bootstrap or on an entry the program defines:
 * while it does, a binding's faster form steps aside, so what watches sees every use. */
static int watched(void) {
  for (uint32_t j = 0; j < nout; j++) { H e = out[j].entry; long long n = e ? catn(e) : -1;
    if (e && ((n >= 0 && n < SEEDED) || (USED(A_BOUND_BY_NODE, e) && bykey[e]))) return 1; }
  return 0;
}
/* Run binding b: a recipe is entered on the bindings beneath b, a code leaf is called. With
 * node nothing they get values already in hand, code as integers. Otherwise they get the node
 * itself, unevaluated: a lazy keeps the cut scope, code gets the node's handle and the
 * activation it stands in. Answers 0 when code declined. */
static int apply(uint32_t b, uint32_t lim, const H *a, uint32_t c, uint32_t from, H node) {
  H impl = B(b)->impl; if (!nd[B(b)->by].trusted) stray(from);   /* a row bound by a node no writer's file holds */
  if (!nd[impl].comp && !code_target(impl)) {       /* another kind of implementation: what its blueprint */
    uint32_t r = bound(nd[impl].bp, 0, lim = under(b, lim));       /* is bound to runs it, given the leaf and the values */
    if (!r || !nd[B(r)->impl].comp) { fault(S_KIND); return 1; }
    H *t = in_hand((uint64_t)c + 1); t[0] = impl; if (c) memcpy(t + 1, a, sizeof(H) * c); a = t; c++; b = r; impl = B(r)->impl;
  }
  uint32_t cool = node ? 0 : act[from].lim & COOL; B(b)->uses += !quiet();
  if (quiet() && cell_of(OBSERVES, B(b)->entry)) { touch(A_CELLS, catalogue(OBSERVES)); held[catalogue(OBSERVES)] = E(YES); }   /* the handed call read the machine: (held observes) */
  if (nd[impl].comp && !node && B(b)->fast && !(cool && B(b)->fell) && !watched() && passing >= passend) {   /* a faster form is tried first, not while a walk passes rows of effects (code reads in place, past its row): beneath one */
    uint32_t since = since_for(impl, from);
    Suspended as = {0};
    if (c <= 6) { as.impl = impl; as.b = b; as.argn = c; if (c) memcpy(as.a, a, sizeof(H) * c); as.sees = sees_of(b, lim, from) | cool; as.up = act[from].up; as.cut = act[from].cut; as.since = since; }
    H h = hand_e && USED(A_CELLS, hand_e) ? held[hand_e] : 0, to = h && nd[h].comp && nd[h].n == 2 ? KID(h, 0) : 0; int64_t most;   /* hands: a recipe and how many calls of each binding */
    trying = to && is_recipe(to) && geti(KID(h, 1), &most) && B(b)->uses <= most && !quiet() && !cell_of(OBSERVES, B(b)->entry); tried = 0;
    uint64_t in = fb->me.coded; Status result = execute_code(B(b)->fast, a, c, 0, from, since != UINT32_MAX, &as); B(b)->coded += fb->me.coded - in;   /* that declined, only if its own never has; the clock's time in its code, at the outermost call */
    if (result == S_OK || result == S_NO_PATH) { B(b)->ran += !quiet(); W->mode = result == S_OK ? M_RET : M_FAILED; return 1; }
    Status why; H *p = in_hand((uint64_t)c + 3); p[0] = impl; if (c) memcpy(p + 1, a, sizeof(H) * c);   /* the call is handed to the recipe hands holds, given the entry, */
    H t = tried ? mk(1, E(CLOSED), p, c + 1, &why) : 0;   /* what code answered and the recipe closed over the values: the recipe is entered below as the binding's own */
    if (t) { B(b)->ran++; hand_at = W->k = push(F_ASIDE, t, b, from, W->cut, 0, W->k, ASIDE_HAND); p[0] = B(b)->entry; p[1] = tried; p[2] = t; a = p; c = 3; impl = to; }
    else { B(b)->fell += !quiet(); if (result == S_DECLINED || (result == S_NO_NATIVE && local_code(B(b)->fast))) cool = COOL; }   /* declined: the walker runs it */
  }
  if (nd[impl].comp) {
    uint32_t up = node ? from : act[from].up, cut = node ? W->cut : act[from].cut;      /* given answers, it has no user */
    if (!node) last(up);                                                                /* of its own: its caller's */
    uint32_t sees = sees_of(b, lim, from) | cool;
    if (!nd[impl].trusted) stray(from);              /* a recipe no writer's file holds */
    W->env = enter(impl, a, c, sees, up, cut, b); act[W->env].since = since_for(impl, from); if (!node || !is_lazy(impl)) W->cut = ncp;
    W->x = KID(impl, 0); W->mode = M_EVAL; return 1;
  }
  Status got = execute_code(impl, a, c, node, from, 1, NULL);
  if (got != S_OK && got != S_NO_PATH) return 0;
  W->mode = got == S_OK ? M_RET : M_FAILED; return 1;
}
/* The kept code: a file named "ck:kept/NAME" is read or written (file path content store) in a folder of its own beside the
 * digests. What a program keeps there is code written once for what it was made from, entered by every start that makes the
 * same: the program names it by a key of what the code depends on, so a change of any of that reads another file and the old
 * one is never found. It is no read of the start (the image of a start that read it stands on what named it), it is held to
 * kept_code_most bytes by taking away those used longest ago. Its folder, and that of "ck:once/NAME" every folder shares, are region/rest.ck's,
 * made and found the user's own (kept_code[0] and [1], empty when not), and a name is one of its files, not hidden. */
static char kept_code[2][PATH_MAX]; static const uint64_t kept_code_most = 32u << 20;
static int kept_file(const char *in, char *out) {      /* 0 not a kept name; 1 the file it names; -1 a kept name that names none here */
  const char *at = !strncmp(in, "ck:kept/", 8) ? kept_code[0] : !strncmp(in, "ck:once/", 8) ? kept_code[1] : NULL;
  return !at ? 0 : *at && in[8] && in[8] != '.' && !strchr(in + 8, '/') && snprintf(out, PATH_MAX, "%s/%s", at, in + 8) < PATH_MAX ? 1 : -1;
}
static int64_t kept_slurp(const char *path) {      /* the file read into the text, past what it holds, and marked used: its size, or -1 */
  struct stat st;
  if (stat(path, &st) || !S_ISREG(st.st_mode) || st.st_size <= 0 || (uint64_t)st.st_size + 16 > byte_limit(A_TEXT) - ntext) return -1;
  uint64_t size = (uint64_t)st.st_size; room(A_TEXT, ntext + size + 16);
  if (!h_file_kept(path, text + ntext, size)) return -1;
  return (int64_t)size;                            /* room has raised the text's peak past what it holds */
}
/* Entries 64 to 71: a node taken apart, a node built from parts, and an entry bound. A build
 * the encoding refuses answers nothing, and the reason is the refusal's word. */
static void parts(long long op, const H *a, uint32_t c, int own) {
  Status why = S_OK; int64_t k = 0; H x = a[0], l = c >= 2 ? a[1] : 0;
  if (c != (op == CLOCK ? 0u : op == BLUEPRINT || op == COUNT || op == LEAF || op >= READ ? 1u : 2u) && !(op == CHILD && c == 3) && !((op == ID || op == FILE_OP) && c == 2) && !(op == FILE_OP && (c == 3 || c == 4))) { fault(S_ARITY); return; }
  int64_t within = 0;                    /* (file path request seconds): the peer answers within seconds, or has not answered */
  if (op == FILE_OP && c == 4 && (a[3] != E(YES) || a[2] == E(STORE))) { fault(S_KIND); return; }
  if (op == FILE_OP && c >= 3 && a[2] != E(STORE) && (!a[2] || !geti(a[2], &within) || within <= 0)) { fault(S_KIND); return; }
  if (op == FILE_OP && c == 3 && !within) {        /* (file path content store): content written whole to the file at path, by a name of its own then renamed */
    if (!x || !l || nd[x].comp || nd[l].comp || a[2] != E(STORE)) { fault(S_KIND); return; }
    uint64_t m = ntext; char *s = talloc((size_t)nd[x].n + 1); memcpy(s, bytes + nd[x].off, nd[x].n);
    char kp[PATH_MAX]; int kept = kept_file(s, kp); int64_t put = -1;   /* the kept code: no read of the start. Empty content removes the file (probe cleanup). */
    if (kept > 0 && nd[l].n == 0) put = unlink(kp) == 0 || errno == ENOENT ? 0 : -1;
    else if (kept >= 0) put = host.file_write(kept ? kp : s, bytes + nd[l].off, nd[l].n);
    if (!kept && strcmp(s, "/dev/stderr")) read_seen(0, 0, 0, 0, 0); else if (kept && put >= 0) kept_due |= 2; ntext = m;   /* a line on stderr is what this run met, not part of the start */
    if (put < 0) { W->v = 0; W->reason = notice(S_NO_FILE); } else W->v = E(YES);
    return;
  }
  if (c == 3 && op == CHILD) {             /* a field: child k of a record whose blueprint is s; a record of another */
    H s = a[2], r[3]; uint32_t n = 1;     /* shape, a leaf, k outside it or a part that is nothing fault as */
    int shaped = x && s && nd[x].bp == s; /* nums/access.ck says, the parts that are nothing left out */
    if (shaped && nd[x].comp && l && geti(l, &k) && k >= 0 && (uint64_t)k < nd[x].n) { W->v = KID(x, k); return; }
    if (shaped && nd[x].comp && l && !geti(l, &k)) { fault(S_KIND); return; }
    r[0] = catalogue(shaped ? E_MEMBER_INDEX : E_MEMBER_SHAPE);
    if (s) r[n++] = s;
    if (shaped ? l : x && nd[x].bp) r[n++] = shaped ? l : nd[x].bp;
    W->reason = mk(1, E(LIST), r, n, &why); W->mode = M_FAULT; return;
  }
  if (!x || (c >= 2 && !l)) { W->v = 0; W->reason = notice(S_NOTHING_IN); return; }
  if (op == PRINT) { fault(S_UNBOUND); return; }        /* the canonical print is form/print.ck's */
  if (op == ID && c == 2 && l == E(FILE_OP)) {   /* (id p file): the digest of the file at path p, read in pieces; it can read anything, */
    if (nd[x].comp) { fault(S_KIND); return; }    /* so a start that asks it is not saved */
    uint64_t m = ntext; char *s = talloc((size_t)nd[x].n + 1); memcpy(s, bytes + nd[x].off, nd[x].n); uint8_t d[32]; fb->me.taken++;
    int ok = sha256_file(s, d); ntext = m;
    if (ok) W->v = mk(0, E(BYTES), d, 32, &why); else { W->v = 0; W->reason = notice(S_NO_FILE); }
    return; }
  if (op == ID && c == 2) {               /* (id x bytes): the digest of a leaf's own bytes, by the leaf in the cell of id */
    if (l != E(BYTES) || nd[x].comp) { fault(S_KIND); return; }
    uint8_t d[32]; sha256(bytes + nd[x].off, (size_t)nd[x].n, d); W->v = mk(0, E(BYTES), d, 32, &why); return; }
  if (op == ID) { W->v = mk(0, E(BYTES), idof(x), 32, &why); return; }
  if (op == FILE_OP && c == 2 && nd[l].comp) {   /* (file path (list at n)): n bytes of the file from at, fewer past its end; a start that reads one is not saved */
    int64_t at = 0, n = 0; uint64_t says[5];
    if (nd[x].comp || nd[l].bp != E(LIST) || nd[l].n != 2 || !geti(KID(l, 0), &at) || !geti(KID(l, 1), &n) || at < 0 || n < 0) { fault(S_KIND); return; }
    uint64_t m = ntext; char *s = talloc((size_t)nd[x].n + 1); memcpy(s, bytes + nd[x].off, nd[x].n); struct stat st;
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
    if (got < 0) { W->v = 0; W->reason = notice(S_NO_FILE); } else W->v = mk(0, E(BYTES), text + ntext, (uint64_t)got, &why);
    ntext = m; return;
  }
  if (op == READ || op == FILE_OP) {       /* a leaf's bytes as stored nodes to read, or as the path of a file; (file path request) is a local peer's answer, read as a file is: a fail does not unsend it */
    if (nd[x].comp || (c >= 2 && (op == READ || nd[l].comp))) { fault(S_KIND); return; }
    uint64_t m = ntext; char *s = talloc((size_t)nd[x].n + 1), kp_[PATH_MAX]; memcpy(s, bytes + nd[x].off, nd[x].n);
    if (op == READ) { for (int i = 0; i < nvouched && !vouching; i++) vouching = nd[x].n == vsize[i] && !memcmp(idof(x), vouched[i], 32);
      if (!(W->v = read_nodes((uint8_t *)s, nd[x].n, &why))) W->reason = notice(why); if (!vouching) untrusted(x); vouching = 0; }
    else if (c == 1 && kept_file(s, kp_) != 0) {      /* the kept code: the file its name gives, or nothing; no read of the start */
      int64_t got = kept_file(s, kp_) > 0 ? kept_slurp(kp_) : -1;
      if (got < 0) { W->v = 0; W->reason = notice(S_NO_FILE); } else W->v = mk(0, E(BYTES), text + ntext, (uint64_t)got, &why); }
    else { int a = c < 2 && !shared ? A_LEAF_BYTES : A_TEXT; int64_t got = c >= 2 ? read_text(a, s, bytes + nd[l].off, nd[l].n, within, c == 4) : read_text(a, s, 0, 0, 0, 0);   /* a file read whole by a process alone lies */
      if (got == -2) area_full(a);                                                                                                                         /* where its leaf takes it: once, not twice */
      if (got < 0) { W->v = 0; W->reason = notice(got == -3 ? S_NO_ANSWER : S_NO_FILE); read_seen(0, 0, 0, 0, 0); } else { room(a, N(a) + (uint64_t)got); W->v = mk(0, E(BYTES), (a == A_TEXT ? text : bytes) + N(a), (uint64_t)got, &why); int once = c >= 2 || !strncmp(s, "/dev/", 5); read_seen(0, 0, 0, once ? 0 : x, once ? 0 : W->v); if (c < 2) stranger(s, W->v); } }   /* a stream or a peer's answer is no image's */
    ntext = m; return;
  }
  if (op == BIND) {                       /* x: an entry that is not data, or a composite such as a recipe or an */
    long long e = catn(x);                /* instance of one; l: a recipe, a lazy or a leaf */
    if ((e >= 0 && is_data(e)) || (e < 0 && !nd[x].comp) || (nd[l].comp && !is_recipe(l) && !is_lazy(l))) { fault(S_KIND); return; }
    if (!own) {                           /* bound from outside the run: seen at every limit, and no fail undoes it */
      if (nout == OMOST) { fault(S_FULL); return; }
      out[nout] = (Binding){ .bp = E(BINDING), .by = W->at, .entry = x, .impl = l, .sees = nout }; nout++; W->v = E(YES); return; }
    room(A_BINDINGS, (uint64_t)nbind + 1); touch(A_BOUND_BY_NODE, x);
    bd[nbind] = (Binding){ .bp = E(BINDING), .by = W->at, .entry = x, .impl = l, .prev = bykey[x], .sees = nbind }; bykey[x] = ++nbind; W->v = E(YES); return;
  }
  if (op == BLUEPRINT) { if (!(W->v = nd[x].bp)) W->reason = notice(S_ROOT); return; }
  if (op == COUNT) { W->v = mki(nd[x].n); return; }
  if (op == LEAF) { W->v = nd[x].comp ? E(NO) : E(YES); return; }
  if (op == CHILD || op == BYTE) {
    if (nd[x].comp != (op == CHILD) || !geti(l, &k)) { fault(S_KIND); return; }
    if (k < 0 || (uint64_t)k >= nd[x].n) { W->v = 0; W->reason = notice(S_RANGE); return; }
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
      if (number && (k < 0 || k > 255)) { W->v = 0; W->reason = notice(S_RANGE); return; }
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
  if (w == 1) { uint8_t e = (uint8_t)old; CAS(*(uint8_t *)p, &e, (uint8_t)v); return e; }
  if (w == 2) { uint16_t e = (uint16_t)old; CAS(*(uint16_t *)p, &e, (uint16_t)v); return e; }
  if (w == 4) { uint32_t e = (uint32_t)old; CAS(*(uint32_t *)p, &e, (uint32_t)v); return e; }
  uint64_t e = old; CAS(*(uint64_t *)p, &e, v); return e;
}
static void base(long long op, H *a, uint32_t c, uint32_t env, H node) {
  Status why; int64_t m, n, r = 0;
  if (op == HOST_TARGET) { if (c) fault(S_ARITY); else W->v = catalogue(HOST_ABI ? HOST_ABI : NO); return; }
  if (op == HAS_TARGET) {
    if (c != 1) fault(S_ARITY);
    else { long long target = catn(a[0]); W->v = target > 0 && (uint64_t)target == HOST_ABI ? E(YES) : E(NO); }
    return;
  }
  if (op == CLOSE) {                  /* a recipe and values: the recipe closed over them, a node that can be called */
    if (!recipe_of(a[0])) { fault(S_NOT_A_RECIPE); return; }
    for (uint32_t j = 1; j < c && a[0]; j++) if (!a[j]) a[0] = 0;
    if (!a[0]) { W->v = 0; W->reason = notice(S_NOTHING_IN); return; }
    W->v = mk(1, E(CLOSED), a, c, &why); return;
  }
  if (op == FAULT) {                  /* the program's own fault: its reason is whatever node it gives */
    if (c != 1) { fault(S_ARITY); return; }
    W->reason = a[0] ? a[0] : notice(S_NOTHING_IN); W->mode = M_FAULT; return;
  }
  if ((op >= TAKE && op <= STORE) || op == CAS) {   /* a room: bytes in the region under a blueprint, read and changed in place. While */
    int64_t o = 0, w = 0, v = 0, old = 0, ar = 0; uint64_t at = 0, found = 0; Room *h; uint8_t *p; int far = 0;   /* a choice is open a */
    uint32_t want = op == CAS ? 5 : (uint32_t)(op - TAKE + 2), j;   /* store puts what it changes on the room trail, and a fail puts it back */
    if (c != want) { fault(S_ARITY); return; }
    for (j = 0; j < c; j++) if (!a[j]) { W->v = 0; W->reason = notice(S_NOTHING_IN); return; }
    if (!geti(a[1], &o) || (op != TAKE && !geti(a[2], &w)) || (op == STORE && !geti(a[3], &v)) || (op == CAS && (!geti(a[3], &old) || !geti(a[4], &v)))) { fault(S_KIND); return; }
    if (op == TAKE) {
      if (o < 0) { W->v = 0; W->reason = notice(S_RANGE); return; }
      at = N(A_ROOMS); uint64_t len = sizeof(Room) + (((uint64_t)o + 7) & ~7ull); room(A_ROOMS, at + len);
      memset(rooms + at, 0, len); *(Room *)(rooms + at) = (Room){ a[0], W->at, 0, {0}, (uint64_t)o }; N(A_ROOMS) = at + len;
      uint8_t b[8]; for (int i = 0; i < 8; i++) b[i] = (uint8_t)(at >> (8 * i));
      W->v = mk(0, E(ROOM), b, 8, &why); return;
    }
    uint64_t mask = w == 8 ? ~0ull : (1ull << (8 * w)) - 1;
    if (!nd[a[0]].comp && nd[a[0]].bp != E(ROOM) && geti(a[0], &ar)) {   /* an area of the region by its number, past them the head and the substrate's */
      if (!(p = spot(ar, o, w, &far, op == LOAD)) || (op != LOAD && ar >= A_COUNT + S_COUNT)) { W->v = 0; W->reason = notice(S_RANGE); return; }   /* the heads, which place the areas, are only read; */
      if (reading && (op != LOAD || !as_saved((uint64_t)(p - (uint8_t *)fb), (uint64_t)w))) fb->me.taken++;   /* an area's bytes are written as they are, given back by their counts, not the trail */
      if (op == LOAD) { W->v = mki((int64_t)word_load(p, w, far)); return; }
      if (op == STORE) { word_store(p, w, far, (uint64_t)v); W->v = a[3]; return; }
      W->v = mki((int64_t)word_cas(p, w, (uint64_t)old & mask, (uint64_t)v & mask)); return;
    }
    if (nd[a[0]].comp || nd[a[0]].bp != E(ROOM) || nd[a[0]].n != 8) { fault(S_KIND); return; }
    memcpy(&at, bytes + nd[a[0]].off, 8); h = (Room *)(rooms + at);
    if (at % 8 || at + sizeof(Room) > N(A_ROOMS) || (w != 1 && w != 2 && w != 4 && w != 8) || o < 0 || (uint64_t)o + (uint64_t)w > h->size) {
      W->v = 0; W->reason = notice(S_RANGE); return; }
    p = rooms + at + sizeof(Room) + o; uint64_t from = (uint64_t)(p - rooms);
    found = word_load(p, w, 0);
    if (op == LOAD) { W->v = mki((int64_t)found); return; }
    if (op == CAS && found != ((uint64_t)old & mask)) { W->v = mki((int64_t)found); return; }
    if (!ncp && !coding) nrtrail = 0;
    else if (!coding || at < W->fresh) {  /* the bytes it changes, and the room's writer and count; in code always, so a decline */
      uint64_t g0 = from & ~3ull, n4 = (from + (uint64_t)w - g0 + 3) / 4, need = nrtrail + n4 + 2; const Area *rt = &fb->a[A_ROOM_TRAIL];
      if (coding && need > rt->peak && (need > rt->cap || !fits_growth(area_extent(rt, rt->peak), area_extent(rt, need)))) { W->v = 0; W->reason = notice(S_FULL); return; }   /* code declines and the walker writes */
      room(A_ROOM_TRAIL, need);
      for (uint64_t g, k = 0; k < n4 + 2; k++) {
        g = k == 0 ? at + offsetof(Room, by) : k == 1 ? at + offsetof(Room, writes) : g0 + 4 * (k - 2);
        RoomTrail t = { E(ROOM_TRAIL), W->at, 0, {0}, g }; memcpy(&t.old, rooms + g, 4); rtrail[nrtrail++] = t; } }   /* undoes them, but in a room code took itself */
    word_store(p, w, 0, (uint64_t)v);
    h->by = W->at; h->writes++; W->v = op == CAS ? mki((int64_t)found) : a[3]; return;
  }
  if (op >= BLUEPRINT && op < DIV) { parts(op, a, c, act[env].lim >> 31); if (op == PACK && W->v) nd[W->v].trusted |= W->at == E(PACK) || vouches(node, env); return; }
  if (op == ENCODE || op == DECODE) {             /* the encoding's section 2, forwards and backwards */
    if (c != 1) { fault(S_ARITY); return; }
    if (!a[0]) { W->v = 0; W->reason = notice(S_NOTHING_IN); return; }
    if (op == ENCODE) { uint64_t mark = ntext; size_t len; uint8_t *cb = cbytes(a[0], &len); W->v = mk(0, E(BYTES), cb, len, &why); ntext = mark; return; }
    if (nd[a[0]].comp) { fault(S_KIND); return; }
    if (!(W->v = from_bytes(bytes + nd[a[0]].off, nd[a[0]].n, &why))) W->reason = notice(why);
    return;
  }
  if (op == HOST) {                   /* one raw call of what the host knows by a name: integers go as they are, */
    int64_t arg[9] = {0}; uint64_t mark = ntext; int raw = !numeric_io || (c && a[0] && (geti(a[0], arg) || nd[a[0]].bp == E(NAT)));   /* an integer first is the address itself; */
    if (c < 1 || (raw && c > 9)) { fault(S_ARITY); return; }      /* any other leaf goes as the address of its bytes with a zero after; eight registers */
    if (ncp) { fault(S_IRREVERSIBLE); return; }        /* what cannot be undone is refused while a choice is open */
    if (!raw) {
      H *quoted = in_hand(c - 1), target = a[0];
      if (!target || !bound(target, 0, act[env].lim)) { W->v = 0; W->reason = notice(S_UNBOUND); return; }
      for (uint32_t j = 1; j < c; ++j) {
        if (!a[j]) { W->v = 0; W->reason = notice(S_NOTHING_IN); return; }
        quoted[j-1] = mk(1, E(QUOTE), a + j, 1, &why);
      }
      W->x = mk(1, target, quoted, c - 1, &why); W->mode = M_EVAL; stray(env); return;
    }
    for (uint32_t j = 0; j < c && W->mode != M_FAULT; j++) {
      if (!a[j] || nd[a[j]].comp) { fault(S_KIND); return; }
      if (geti(a[j], &arg[j])) continue;
      if (!j && nd[a[0]].bp == E(NAT)) { uint64_t o = 0; for (uint32_t i = (uint32_t)nd[a[0]].n; i-- > 0; ) o = o << 8 | bytes[nd[a[0]].off + i]; if (nd[a[0]].n > 8 || o % 8 || o + 8 > sizeof(Head)) { fault(S_RANGE); return; } memcpy(&arg[0], (uint8_t *)fb + o, 8); continue; }   /* a nat first is a row of the head: the address is the word it holds, and no node holds it */
      char *s = talloc((size_t)nd[a[j]].n + 1); memcpy(s, bytes + nd[a[j]].off, nd[a[j]].n);
      arg[j] = (int64_t)(intptr_t)(j ? (void *)s : host.symbol(s));
    }
    if (W->mode == M_FAULT) { ntext = mark; return; }
    fb->me.taken += reading;          /* a start that takes from the host is not saved */
    if (!arg[0]) { W->v = 0; W->reason = notice(S_NO_SYMBOL); ntext = mark; return; }
    Ret r;
    ntext = mark;                     /* given back before the call, since a crash does not return here */
#ifdef __CYGWIN__
    void *address = raw_address((void *)(intptr_t)arg[0]);
    if (!address) { W->v = 0; W->reason = notice(S_NO_SYMBOL); return; }
    arg[0] = (int64_t)(intptr_t)address;
    int64_t block[8] = { (int64_t)(intptr_t)arg };
    r = called(win_dispatch, block, 0);
#else
    r = called((void *)(intptr_t)arg[0], arg + 1, 0);
#endif
    W->v = mki(r.v);
    return;
  }
  if (op == PEEK || op == HANDLE || op == AT) {   /* the region read by a program in it: its bytes, and where a node is */
    int64_t o = 0, n = 0; uint64_t guard = fb->a[A_STACK].off;
    if (c != (op == PEEK ? 2u : 1u)) { fault(S_ARITY); return; }
    if (!a[0] || (op == PEEK && !a[1])) { W->v = 0; W->reason = notice(S_NOTHING_IN); return; }
    if (op == HANDLE) { if (a[0] > SEEDED && a[0] < nn && a[0] != W->handed) { W->handed = a[0] > W->handed ? a[0] : W->handed; W->handeds++; } if (live_floor && a[0] >= live_floor && a[0] < nn) lifted |= ncp > 0 || coding != 0; W->v = mki(a[0]); return; }   /* adopt asks what was given: the highest handle above the catalogue, and how many changes */
    if (!geti(a[0], &o) || (op == PEEK && !geti(a[1], &n))) { fault(S_KIND); return; }
    if (op == AT && !known(o) && o > 0 && o >> 32 == 0 && (H)o < lsw((uint64_t)o >> LS, 0)) { fault(S_IRREVERSIBLE); return; }   /* settled since this search began */
    if (op == AT ? !known(o) : (o < 0 || n < 0 || ((uint64_t)o + (uint64_t)n > fb->bytes && ((uint64_t)o < fb->me.share || (uint64_t)o + (uint64_t)n > fb->me.share + sub->bytes))
                                          || ((uint64_t)o < guard && (uint64_t)o + (uint64_t)n > guard - FB_PAGE))) { W->v = 0; W->reason = notice(S_RANGE); return; }
    if (op == AT) { W->v = (H)o; return; }
    if (reading && !as_saved((uint64_t)o, (uint64_t)n)) fb->me.taken++;   /* only what an image keeps as it was may a start read */
    uint64_t mark = ntext; uint8_t *copy = talloc((size_t)n); memcpy(copy, (uint8_t *)fb + o, (size_t)n);
    W->v = mk(0, E(BYTES), copy, (uint64_t)n, &why); ntext = mark; return;
  }
  if (op == NOTHING) {                /* an answer of nothing, and the reason beside it */
    if (c != 1) { fault(S_ARITY); return; }
    W->v = 0; W->reason = a[0] ? a[0] : notice(S_NOTHING_IN); return;
  }
  if (op == FAST) {                   /* code as a faster form of the newest binding of an entry or a recipe: tried first */
    uint64_t at; if (c < 1 || c > 2) { fault(S_ARITY); return; }   /* wherever that binding runs. A form of what is there, it is not undone. */
    uint32_t r = a[0] ? bound(a[0], 0, ~0u) : 0;      /* With the entry alone it answers whether that binding has one. */
    if (r && c == 1) { W->v = B(r)->fast ? E(YES) : E(NO); return; }
    if (!r || !a[1]) { W->v = 0; W->reason = notice(r ? S_NOTHING_IN : S_UNBOUND); return; }
    if (!is_recipe(B(r)->impl) || !code_target(entered(a[1], &at))) { fault(S_KIND); return; }
    B(r)->fast = a[1]; kept(E(FAST), r, a[1]); W->v = E(YES); return;
  }
  if (op == BOUND) {                  /* what runs an entry or a recipe: its newest binding as a node, the entry, the */
    if (c < 1 || c > 2) { fault(S_ARITY); return; }     /* implementation and whether that runs on its own binding, as one made */
    uint32_t r = a[0] ? bound(a[0], 0, ~0u) : 0;       /* in a layer does. Seen from the top of the program, or, with a second */
    if (r && c == 2) {                /* entry, as that entry's own implementation sees it */
      uint32_t of = a[1] ? bound(a[1], 0, ~0u) : 0;
      r = of ? bound(a[0], 0, of > OUT ? (PM | out[of-OUT-1].sees << 24) : (OMOST << 24 | bd[of-1].sees)) : 0;
    }
    if (!r) { W->v = 0; W->reason = notice(S_UNBOUND); return; }
    H p[3] = { a[0], B(r)->impl, (r > OUT ? B(r)->sees + OUT : B(r)->sees) >= r ? E(YES) : E(NO) };
    W->v = mk(1, E(BINDING), p, 3, &why); return;
  }
  if (op == UNBIND) {                 /* the newest binding of an entry is taken out of its chain; the record */
    if (c != 1) { fault(S_ARITY); return; }      /* that says so points back at it, so a fail restores it */
    if (!(act[env].lim & OWN)) {    /* from outside: the newest one made there, which no fail brings back */
      uint32_t j = nout; while (j && out[j-1].entry != a[0]) j--;
      if (j && a[0]) { out[j-1].entry = 0; while (nout && !out[nout-1].entry) nout--; }
      W->v = j && a[0] ? E(YES) : E(NO); return;
    }
    if (!a[0] || !USED(A_BOUND_BY_NODE, a[0]) || !bykey[a[0]]) { W->v = E(NO); return; }
    room(A_BINDINGS, (uint64_t)nbind + 1); bd[nbind] = (Binding){ .bp = E(BINDING), .by = W->at, .entry = a[0], .prev = bykey[a[0]], .sees = nbind }; nbind++;
    bykey[a[0]] = bd[bykey[a[0]] - 1].prev; W->v = E(YES); return;
  }
  if (op == HOLD || op == HELD || op == NOTE) {   /* a cell is any node; what it holds is a node. While a choice is */
    H key = a[0];                     /* open, what it held before goes on the trail, and a fail puts it back */
    if (c != (op == HELD ? 1u : 2u)) { fault(S_ARITY); return; }
    if (!key || (op != HELD && !a[1])) { W->v = 0; W->reason = notice(S_NOTHING_IN); return; }
    if (op == HELD) { if (!(W->v = USED(A_CELLS, key) ? held[key] : 0)) W->reason = notice(S_EMPTY); else read_cell(key, env); return; }
    touch(A_CELLS, key); wrote(key, env, node ? nd[node].trusted : making);
    if (op == NOTE) kept(E(NOTE), key, a[1]);      /* a note is what was seen of a run, not part of it: no fail undoes it */
    else if (!ncp) ntrail = 0; else { room(A_TRAIL, (uint64_t)ntrail + 1); trail[ntrail++] = (Trail){ E(TRAIL), W->at, key, held[key] }; }
    W->v = held[key] = a[1]; return;
  }
  if (c != 2) { fault(S_ARITY); return; }
  if (!a[0] || !a[1]) { W->v = 0; W->reason = notice(S_NOTHING_IN); return; }
  if (op == EQ) { W->v = a[0] == a[1] ? E(YES) : E(NO); return; }
  if (!geti(a[0], &m) || !geti(a[1], &n)) { fault(S_KIND); return; }
  if (op == LT) { W->v = m < n ? E(YES) : E(NO); return; }
  if (op == RANGE) {                  /* each integer from a up to b: a choice that counts instead of holding options */
    if (m >= n) { W->mode = M_FAILED; return; }
    if (m + 1 < n) choice(node, 3, mki(m + 1), a[1], env);
    W->v = a[0]; return;
  }
  if ((op >= BAND && op <= SHR) || (op >= WADD && op <= UMOD)) {   /* the 64 bits of an integer: and, or, exclusive or, shifts that fill with zero, */
    uint64_t u = (uint64_t)m, w = (uint64_t)n;        /* sum, difference and product modulo 2^64, and less-than, quotient and remainder read unsigned */
    if (op == ULT) { W->v = u < w ? E(YES) : E(NO); return; }
    if (op >= SHL && op <= SHR && w > 63) { W->v = 0; W->reason = notice(S_RANGE); return; }
    if (op >= UDIV && !w) { W->v = 0; W->reason = notice(S_ZERO); return; }
    W->v = mki((int64_t)(op == BAND ? u & w : op == BOR ? u | w : op == BXOR ? u ^ w : op == SHL ? u << w : op == SHR ? u >> w
                       : op == WADD ? u + w : op == WSUB ? u - w : op == WMUL ? u * w : op == UDIV ? u / w : u % w)); return;
  }
  if (op == DIV || op == MOD) {       /* the quotient rounds toward zero; the remainder has the sign of a */
    if (!n) { W->v = 0; W->reason = notice(S_ZERO); return; }
    if (m == INT64_MIN && n == -1) { W->v = 0; W->reason = notice(S_RANGE); return; }
    W->v = mki(op == DIV ? m / n : m % n); return;
  }
  if (op != ADD && op != SUB && op != MUL) { fault(S_KIND); return; }   /* a number no operation stands at */
  if (op == ADD ? __builtin_add_overflow(m, n, &r) : op == SUB ? __builtin_sub_overflow(m, n, &r)
                : __builtin_mul_overflow(m, n, &r)) { W->v = 0; W->reason = notice(S_RANGE); return; }
  W->v = mki(r);
}

/* Code asks the bootstrap for an operation on values in hand, as the bootstrap asks code: an integer
 * as the number it is, any other value as its handle, the eighth register saying how many and which.
 * The seventh is the operation: quote is the value itself, all the list of those that are something,
 * node the node whose id lies at the address given, so that code names a node by what it is and not
 * by where it is in one run, made the node of a blueprint and the parts after it, as join answers of their list with no list
 * made, and any operation on values alone is itself. Answers found one at a
 * time are gathered here: gathered with no value says where the gathering stands, with one it adds
 * that value if it is something, and list with that place makes the list of what was added since.
 * A note code writes is in its cell at once, with what the cell held kept beside it until the code
 * answers: code that declines is run again by the walker, so the cells are put back. With 256 added the answer is
 * asked as a number: k 0, or k 2 for nothing, or k 3 for a node that is no number. Otherwise k 4 and a handle, none for
 * nothing. A fault goes to the walker and does not come back here. */
static int basic(long long op) {
  return op >= ADD && op <= LAST && !is_data(op) && op != NATIVE_OP && op != UP && op != BASE && op != STEP
      && op != OUTCOME && op != LAYER && !(op >= RANGE && op <= OUTSIDE) && op != AFTER;
}
static Ret ask(int64_t a0, int64_t a1, int64_t a2, int64_t a3, int64_t a4, int64_t a5, int64_t op, int64_t cm) {
  int64_t v[6] = { a0, a1, a2, a3, a4, a5 }, m; H a[8] = {0}, x; uint32_t c = cm & 255, n = 0; int num = op >> 8 & 1; Status why;
  if ((op & 255) == ASK_SUSPEND) { if (coding != 1 || !known(a0)) { fault(S_KIND); faulted(); } suspend((H)a0, (const uint8_t *)(intptr_t)a1, a2, a3); return (Ret){ 1, 4 }; }
  if ((op & 255) == ASK_MARKS) {          /* 0: a mark where a path code may leave begins, and its place in the journal is answered, one more than it is. A place: the path left, to that mark */
    if (c != 1) { fault(S_KIND); faulted(); }
    if (!coding) return (Ret){ a0 ? a0 : 1, 0 };          /* a leaf the walker calls for itself marks the walker's own state, which no path of its is to put back */
    if (!a0) { uint32_t m = nnoted, *e = journal(J_MARK); e[1] = nbind; e[2] = nout; e[3] = (uint32_t)nrtrail; e[4] = (uint32_t)N(A_ROOMS);
      W->fresh = UINT32_MAX; return (Ret){ (int64_t)m + 1, 0 }; }          /* a room it took is put back by a path left as the walker does */
    if (a0 < 1 || (uint64_t)a0 - 1 + J_WORDS > nnoted || noted[a0 - 1] != J_MARK) { fault(S_KIND); faulted(); }
    path_left((uint32_t)(a0 - 1)); return (Ret){ a0, 0 };
  }
  if ((op & 255) == ASK_RESUME) return (Ret){ resume_frame((uint8_t *)(intptr_t)a0), 4 };
  if ((op & 255) == ASK_MKI) return (Ret){ mki(a0), 4 }; op &= 255; if (c > 6) c = 6;
  if (op == GATHERED && c < 2) {
    if (!c) return (Ret){ ntk, num ? 0 : 3 };
    H g = cm >> 8 & 1 ? known(a0) : mki(a0);
    if (g) { room(A_GATHERING_CHILDREN, (uint64_t)ntk + 1); tk[ntk++] = g; }
    return (Ret){ 0, 4 };
  }
  if (op == LIST) {
    if (c != 1 || cm != 1 || a0 < 0 || (uint64_t)a0 > ntk) { fault(S_KIND); faulted(); }
    x = mk(1, E(LIST), tk + a0, ntk - (uint32_t)a0, &why); ntk = (uint32_t)a0; return (Ret){ x, 4 };
  }
  if (op == NOTE || op == HELD || op == HOLD) {
    H key = !c ? 0 : cm >> 8 & 1 ? known(a0) : mki(a0), v = c != 2 ? 0 : cm >> 9 & 1 ? known(a1) : mki(a1);
    if (c == (op == HELD ? 1u : 2u) && key && (op == HELD || v)) {
      if (op != HELD && coding) { touch(A_CELLS, key); uint32_t *e = journal(op == NOTE ? J_NOTE : J_HOLD);   /* in the cell at once, and in the journal */
        e[1] = key; e[2] = held[key]; e[3] = v; held[key] = v; fb->keep = (uint32_t)nn; return (Ret){ v, 4 }; }
    }
  }
  if (op == NODE) { catalogue_ids(); x = c == 1 && cm == 1 ? byid((const uint8_t *)(uintptr_t)a0) : 0; if (x) return (Ret){ x, 4 }; fault(S_NO_NODE); faulted(); }
  for (uint32_t j = 0; j < c; j++) a[j] = (cm >> (8 + j) & 1) ? known(v[j]) : 0;
  x = a[0];                               /* what code reads most is answered without a number being built for it */
  if (x && op == COUNT && num && c == 1) return (Ret){ nd[x].n, 0 };
  if (x && op == BYTE && num && c == 2 && !(cm >> 9 & 1) && !nd[x].comp && (uint64_t)v[1] < nd[x].n) return (Ret){ bytes[nd[x].off + v[1]], 0 };
  if (op == AT && !num && c == 1 && !(cm >> 8 & 1) && known(v[0])) return (Ret){ v[0], 4 };
  if (x && op == CHILD && c == 2 && !(cm >> 9 & 1) && nd[x].comp && (uint64_t)v[1] < nd[x].n) W->v = KID(x, v[1]);
  else {
    if ((op == STORE || op == CAS) && c && (!(cm >> 8 & 1) || geti(a[0], &m))) return (Ret){ 0, num ? 3 : 4 };   /* an area is written by code only inline, as its last act: */
    for (uint32_t j = 0; j < c; j++) if (!(cm >> (8 + j) & 1)) a[j] = mki(v[j]);   /* (declined before a number is made for it, so asking made nothing) */
    if (back && (op == HOST || (op == FILE_OP && c >= 2) || (shared && nn > sw && (op == HANDLE || op == AT)))) { fault(S_IRREVERSIBLE); faulted(); }   /* what cannot be put back is not done by code the walker may run again, and code holds handles, so a member's walker settles for them */
    if (op == QUOTE) W->v = c == 1 ? a[0] : 0;   /* asked here, code declines unwritten and the walker writes once */
    else if (op == ALL) { for (uint32_t j = 0; j < c; j++) if (a[j]) a[n++] = a[j]; W->v = mk(1, E(LIST), a, n, &why); }
    else if (op == ASK_MADE) { if (!c || !(W->v = a[0] ? mk(1, a[0], a + 1, c - 1, &why) : 0)) W->reason = notice(c && a[0] ? why : S_NOTHING_IN); }
    else if (op == NATIVE_OP) native_asked(a, c); else if (!basic(op)) fault(S_KIND); else { H at = W->at; if (op == PACK && making && codex == foreign) W->at = E(PACK); base(op, a, c, W->env, 0); W->at = at;
      if (op == BIND || op == UNBIND || op == TAKE) fb->keep = (uint32_t)nn; }   /* what it marks lies below where code gives back */
    if (W->mode == M_FAULT) faulted();
  }
  if (!num) return (Ret){ W->v, 4 };
  return !W->v ? (Ret){ 0, 2 } : geti(W->v, &m) ? (Ret){ m, 0 } : (Ret){ 0, 3 };
}
/* The machine's value is the walker's: the leaf of the cell of frame reads it between two asks, so an ask leaves it as it found it. An
 * answer of nothing leaves its reason, as the operation walked would: code that answers that nothing hands back that reason. */
static Ret CK_LEAF_ABI serve(int64_t a0, int64_t a1, int64_t a2, int64_t a3, int64_t a4, int64_t a5, int64_t op, int64_t cm) {
  if ((op & 255) == ASK_GIVE) return (Ret){ (int64_t)code_gives((uint64_t)a0), 0 };   /* the machine's value and reason move with what is kept */
  if ((op & 255) == ASK_PEND) return (Ret){ (int64_t)pend_asked((uint64_t *)(intptr_t)a0, (uint64_t *)(intptr_t)a1, (uint64_t)a2, (uint64_t)a3), 0 };
  H v = W->v, why = W->reason; Ret r = ask(a0, a1, a2, a3, a4, a5, op, cm); W->v = v;
  if (!(r.k == 2 || (r.k == 4 && !r.v))) W->reason = why;
  return r;
}

/* A binding's cost (spec/framebuffer.md): steps, the walker's steps that began in an activation of its recipe, or of a recipe with no
 * binding that it called; made, the nodes those steps made; uses, the times it was applied. under is looked at, not counted: at
 * every gap-th step each binding with an activation on the continuation is given the steps since the last look, once however often it
 * stands there. The gap is 4,096 steps, or the power of two at least four times as long as the continuation was, so a deep one is looked
 * at in time linear in the run. */
static uint64_t gap = 4096, looked; static uint32_t looks;
COLD void under_all(void) {
  uint32_t look = ++looks; uint64_t depth = 0, since = W->step > looked && W->step - looked <= gap ? W->step - looked : gap; looked = W->step;
  for (uint32_t e = W->env, k = W->k;; e = fr[k].env, k = fr[k].t == F_ALL || fr[k].t == F_OUTCOME ? fr[k].vals : fr[k].k, depth++) {
    uint32_t b = act[e].charged;
    if (b && (b > OUT ? b - OUT <= nout : b <= nbind) && B(b)->seen != look) { B(b)->seen = look; B(b)->under += since; }
    if (!k) break;
  }
  for (gap = 4096; gap < 4 * depth; gap *= 2) {}   if (shared && !parting && getppid() != parent) ended = SIGHUP;   /* a member whose parent is gone ends as one hung up on */
}
/* What a node answers where it stands, with no step of its own: data itself, a quote its part, an argument its value, self the recipe.
 * Nothing when a binding would run it, or it answers nothing or faults: then it is walked as any node is. */
HOT H own(H y) {
  long long op = nd[y].comp ? catn(nd[y].bp) : -1; const Activation *e = &act[W->env];
  if ((nbind || nout) && bound(nd[y].comp && (op >= QUOTE || op < 0) ? nd[y].bp : 0, E(STEP), e->lim)) return 0;
  if (is_data(op)) return y;
  if (op == QUOTE) return nd[y].n == 1 ? KID(y, 0) : 0;
  if (op == ARG) { long long j = argn(y); return j >= 0 && j < e->n ? ARGS(e->off)[j].v : 0; }
  return op == SELF ? e->recipe : 0;
}
/* The operations that only make a value from values. A node stands when it answers itself or is such an operation on nodes that stand,
 * DEEP levels down: by its shape alone, so nothing is done for a node that will be walked. Its value is then had in the step of the
 * node it is a part of, with no frame, link or return of its own: valued says 0 when a binding, an argument that is nothing or a
 * fault ends that, and the node is walked as before, or the fault is the step's. */
#define DEEP 4
static int quick(long long op) { return (op >= ADD && op <= LT) || (op >= BLUEPRINT && op <= JOIN) || op == DIV || op == MOD || op == HELD || (op >= BAND && op <= SHR) || (op >= WADD && op <= UMOD); }
static int stands(H y, int deep) {
  long long op = nd[y].comp ? catn(nd[y].bp) : -1; uint32_t c = nd[y].n;
  if (op < 0 ? !nd[y].comp : is_data(op) || op == QUOTE || op == ARG || op == SELF) return 1;
  if (!deep || !quick(op) || !c || c > 6) return 0;
  for (uint32_t j = 0; j < c; j++) if (!stands(KID(y, j), deep - 1)) return 0;
  return 1;
}
/* What the walker would step through of x that no writer's file holds: x, or a part of a call x that is walked and not a
 * writer's. A writer's node has only its own parts, a call is judged by its recipe, and a part that stands is a value made from
 * values where it stands, so the look stops there. */
static int foreign_node(H x) {
  if (!nd[x].comp || nd[x].trusted) return 0;
  if (nd[x].bp != E(CALL)) return 1;
  for (uint64_t i = 0; i < nd[x].n; i++) if (!stands(KID(x, i), DEEP) && foreign_node(KID(x, i))) return 1;
  return 0;
}
static int valued(H y, H *v) {
  long long op = nd[y].comp ? catn(nd[y].bp) : -1; uint32_t c = nd[y].n; H b[6], at = W->at;
  if (!quick(op)) return (*v = own(y)) != 0;
  if ((nbind || nout) && bound(nd[y].bp, E(STEP), act[W->env].lim)) return 0;
  for (uint32_t j = 0; j < c; j++) if (!valued(KID(y, j), &b[j])) return 0;
  W->at = y; base(op, b, c, W->env, y); if (W->mode == M_FAULT) return 0;
  W->at = at; *v = W->v; return 1;
}
/* A part of a seq done where it stands: a value (0), the need of one (1), the cut of such a need (2); t is the node valued. -1: it is walked. */
static int part(H s, H *t) {
  int k = 0; uint32_t lim = act[W->env].lim;
  if (nd[s].comp && nd[s].bp == E(CUT) && nd[s].n == 1 && nd[KID(s, 0)].comp && nd[KID(s, 0)].bp == E(NEED)) {
    if ((nbind || nout) && bound(E(CUT), E(STEP), lim)) return -1;
    s = KID(s, 0); k = 1; }
  if (nd[s].comp && nd[s].bp == E(NEED) && nd[s].n == 1) {
    if ((nbind || nout) && bound(E(NEED), E(STEP), lim)) return -1;
    s = KID(s, 0); k++; }
  *t = s; return stands(s, DEEP) ? k : -1;
}
static void *ret_fn;   /* the leaf of the cell of frame, born; seed_frame_door is what ice planted */
static uint32_t top = ~COOL;            /* what the top of a run sees: every binding, or with 0 the bootstrap's code alone */
static void walk(H x0) {                 /* ends with mode M_DONE; outcome is 'n' node, '0' nothing, 'f' fault */
  Status why; H *a = hand; Frame f; uint32_t i;
  const uint64_t text_base = ntext;
  ret_door = 0; ret_fn = NULL; seed_frame_door = USED(A_CELLS, E(FRAME)) ? held[E(FRAME)] : 0; W->serve = (uint64_t)(uintptr_t)serve; fb->mki = (uint64_t)(uintptr_t)mki; W->x = x0; W->v = W->reason = 0; W->env = W->cut = W->k = 0; W->outcome = 0; W->mode = M_EVAL;
  nfr = nlink = nact = 1; nargp = ncp = ncoll = foreign = 0; act[0] = (Activation){ E(ACTIVATION), 0, 0, 0, 0, top, 0, 0, 0, 0 }; W->one = 0;
  switch (sigsetjmp(in_code, 1)) {        /* the walker goes on from here after what cannot go on where it happened: */
  case 1: code_dropped(); coding = making = 0; ntk = left; unjournal(0); nnoted = 0; fb->me.taken += reading; fault(S_CRASH); break;              /* the processor faulted inside code a program gave */
  case 2: code_dropped(); if (answering == 2) answering = 0; printing_dropped(0);
    unjournal(0); nnoted = 0; coding = making = 0; ntb = 0; ntext = text_base; W->reason = full_at[full]; W->mode = M_FAULT; break;
  case 3: code_dropped(); coding = making = 0; ntk = left; stay(0, 0); break;                              /* an operation code asked for faulted: the fault is the program's */
  }
  int declined = 0, ready = 0;           /* the leaf left this eval to C; C did its step's preamble */
  for (nhand = 0;; nhand = 0) { uint32_t cb = act[W->env].charged; charged = cb && !quiet() ? B(cb) : &nobody;
  int from_eval = 0;                     /* leaf entered from M_EVAL: a positive answer is a step taken, not a popped frame */
  switch (W->mode) {
  case M_EVAL: {
    H door0 = USED(A_CELLS, E(FRAME)) ? held[E(FRAME)] : 0;
    if (!declined && door0 && door0 != seed_frame_door) { from_eval = 1; goto leaf; }  /* go-family held: try leaf first with busy */
    declined = 0; charged->steps++; W->step++; if (!(W->step & (gap - 1))) under_all();
    if (!ncp) { ntrail = 0; nrtrail = 0; if (nn > sw && (!shared || !live_floor || nn >= live_next)) { if (shared && LIVE_DUE) live(); commit(); } if (lifted && !shared && live_floor && !coding && passing >= passend && since_floor() >= LIVE_AT_EXIT && (since_floor() >= PINNED_AT || pressed())) live(); } if (LIVE_DUE) live();   /* every choice is closed: what was made under one settles before */
    H bell = !ncp && !nafter && USED(A_CELLS, E(LANE)) && held[E(LANE)] != E(NO) ? held[E(LANE)] : 0; int64_t ba, bo; int bf; uint64_t *bw = 0, bv;   /* the cell of lane, (list area place recipe): a word this member is rung at, */
    if (bell) { if (!(nd[bell].comp && nd[bell].n == 3 && geti(KID(bell, 0), &ba) && geti(KID(bell, 1), &bo) && (bw = (uint64_t *)spot(ba, bo, 8, &bf, 0)))) { fault(S_RANGE); break; } if (*bw && (bv = __atomic_exchange_n(bw, 0, __ATOMIC_SEQ_CST))) { room(A_AFTER, 3); aft[0] = 2; aft[1] = KID(bell, 2); aft[2] = mki((int64_t)bv); nafter = 3; } }   /* what rang is taken */
    if (nafter && !ncp) { H q = due(); W->k = push(F_ASIDE, W->x, W->one, W->env, W->cut, W->reason, W->k, 1); W->x = q; W->env = W->one = 0; W->cut = 0; }   /* and handed to the recipe: anything runs, and what was held back for that, or rang, is done now */
    if (ended) { int s = ended; ended = 0; exit(128 + s); } if (N(A_ASKED) && !N(A_ANSWERED)) {   /* asked to end it ends; another process asks: its node is evaluated here, between two steps of the */
      uint64_t n = N(A_ASKED), mark = ntext; H q, p, w = 0;  /* run, as from outside and leaving no other trace; in text, */
      if (n > fb->a[A_ASKED].cap) n = 0;
      room(A_ASKED, n);
      char *s = talloc((size_t)n + 1); memcpy(s, (uint8_t *)fb + fb->a[A_ASKED].off, n); s[n] = 0; N(A_ANSWERED) = 1;
      why = S_ID; q = numeric_io ? (n == 32 ? (catalogue_ids(), byid((uint8_t *)s)) : 0) : read_nodes((uint8_t *)s, n, &why);
      if (!numeric_io) { if (q && nd[q].comp && nd[q].bp == E(LIST) && nd[q].n == 2 && is_recipe(KID(q, 0))) { w = KID(q, 0); q = KID(q, 1); } else if (q) { why = S_KIND; q = 0; } }   /* a writer and a node */
      if (!q) { p = notice(why); q = mk(1, E(FAULT), &p, 1, &why); }
      ntext = mark; q = mk(1, E(OUTSIDE), &q, 1, &why); q = mk(1, E(OUTCOME), &q, 1, &why);
      W->k = push(F_ASIDE, W->x, W->one, W->env, W->cut, W->reason, W->k, 0); if (w) W->k = push(F_ASIDE, w, 0, 0, 0, 0, W->k, 3);
      W->x = q; W->env = W->one = 0; W->cut = ncp;
    }
    H x = W->x; W->at = x;   /* a node a writer's activation evaluates is its recipe's own, or was asked where it was taken in hand */
    long long op = nd[x].comp ? catn(nd[x].bp) : -1; uint32_t c = nd[x].n, b = 0; int given = 0; H v, t, u;
    uint32_t lim = W->one ? W->one - 1 : act[W->env].lim; W->one = 0;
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
    switch (b ? -1 : op) {
    case QUOTE: if (c != 1) fault(S_ARITY); else answer(KID(x, 0)); break;
    case ARG: {
      long long j = argn(x);
      if (j < 0) fault(S_ARITY); else if (j >= act[W->env].n) fault(S_ARG); else { const Argument *g = &ARGS(act[W->env].off)[j]; if (!g->v && g->why) W->reason = g->why; answer(g->v); }   /* a nothing a let bound, with its reason */
      break; }
    case SELF: if (!act[W->env].recipe) fault(S_NO_RECIPE); else answer(act[W->env].recipe); break;
    case LET:                             /* (let $k v body): body runs on the same arguments, with argument k being v */
      if (c != 3 || argn(KID(x, 0)) < 0) { fault(S_ARITY); break; }
      if (stands(KID(x, 1), DEEP) && valued(KID(x, 1), &v)) {      /* a value that stands: the let's activation is made now, as its return makes it */
        uint32_t j = (uint32_t)argn(KID(x, 0)); W->env = again(W->env, j + 1); ARGS(act[W->env].off)[j] = (Argument){ v, 0 }; W->x = KID(x, 2); break; }
      if (W->mode == M_FAULT) break;
      W->k = push(F_LET, x, 0, W->env, W->cut, 0, W->k, 0); W->x = KID(x, 1); break;
    case SEQ:
      if (!c) { answer(E(YES)); break; }
      i = 0; v = E(YES);
    parts:                                /* its parts that stand are done here, in order: a need that fails fails the step, a cut cuts */
      for (int k; i < c && (k = part(KID(x, i), &t)) >= 0 && valued(t, &v); i++) {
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
        if (valued(u, &v)) {
          if (v && v != E(NO)) { cutto(W->cut); W->at = x = t; c = nd[t].n; i = 1; goto parts; }      /* it holds: the cut would close the choice, so none was opened */
          W->v = 0; W->x = KID(x, 1);     /* it fails with nothing to put back: the next option, the choice left open if more follow */
          if (c > 2) choice(x, 0, 2, 0, W->env);
          break; }
        if (W->mode == M_FAULT) break; }
      if (c > 1) choice(x, 0, 1, 0, W->env);
      W->x = KID(x, 0); break;
    case FAIL:
      if (c > 1) { fault(S_ARITY); break; }
      if (!c) { W->mode = M_FAILED; break; }
      W->k = push(F_FAIL, x, 0, W->env, W->cut, 0, W->k, 0); W->x = KID(x, 0); break;
    case CUT:
      if (c > 1) { fault(S_ARITY); break; }
      if (!c) { cutto(W->cut); answer(E(YES)); break; }
      W->k = push(F_CUT, x, 0, W->env, W->cut, 0, W->k, 0); W->x = KID(x, 0); break;
    case ALL:
      if (c != 1) { fault(S_ARITY); break; }
      choice(x, 1, (uint32_t)ncoll, ++W->gathers, W->env);
      W->k = push(F_ALL, x, 0, W->env, W->cut, W->k, 0, W->gathers); W->cut = ncp; W->x = KID(x, 0); break;
    case NEED: if (c != 1) { fault(S_ARITY); break; }
      if (stands(KID(x, 0), DEEP) && valued(KID(x, 0), &v)) { if (v && v != E(NO)) answer(v); else { W->v = v; W->mode = M_FAILED; } break; }
      if (W->mode == M_FAULT) break;
      W->k = push(F_NEED, x, 0, W->env, W->cut, 0, W->k, 0); W->x = KID(x, 0); break;
    case RECOVER: if (c != 2) { fault(S_ARITY); break; } W->k = push(F_RECOVER, x, nafter, W->env, W->cut, ncoll, W->k, ncp); W->x = KID(x, 0); break;
    case OUTSIDE:                         /* x runs as if asked from outside the run: what it binds is seen by every */
      if (c != 1) { fault(S_ARITY); break; }      /* layer of the program, and a fail does not take it away */
      W->env = again(W->env, 0); act[W->env].lim &= ~OWN; W->x = KID(x, 0); break;
    case LAYER: if (c != 1) { fault(S_ARITY); break; } W->k = push(F_LAYER, x, 0, W->env, W->cut, nout, W->k, nbind); W->x = KID(x, 0); break;
    case OUTCOME:                         /* x's first outcome is seen from behind a choice point, then failed into: */
      if (c != 1) { fault(S_ARITY); break; }      /* nothing x did stays, and the outcome is the answer */
      W->reason = 0; choice(x, 2, 0, 0, W->env);
      W->k = push(F_OUTCOME, x, ncoll, W->env, W->cut, W->k, 0, ncp - 1); W->cut = ncp; W->x = KID(x, 0); break;
    default:                              /* call, arithmetic, eq, lt, native, parts: children first, in order */
      if (!c) {
        while (b && !apply(b, lim, hand, 0, W->env, 0)) b = bound(nd[x].bp, 0, lim = under(b, lim));
        if (!b) { if (op == CLOCK) { fb->me.taken += reading; answer(mki(host.clock())); } else if (op == HOST_TARGET) answer(catalogue(HOST_ABI ? HOST_ABI : NO)); else fault(S_ARITY); }
        break; }
      a = in_hand(c); i = 0;              /* the children that stand are valued here: when all are, the node has its values in this step; */
      while (i < c && stands(KID(x, i), DEEP) && valued(KID(x, i), &a[i])) i++;      /* else the first that does not is walked, after links of */
      if (W->mode == M_FAULT) break;                                                  /* those before it. When all after it stand, the frame's */
      f = (Frame){ E(FRAME), 0, F_ARGS, x, c, W->env, W->cut, 0, W->k, lim, 0, 0 };   /* child is the count and one more than its own place: its */
      if (i == c) { W->mode = M_RET; goto given; }                                    /* return is the node's last, and they are valued then */
    relink: f.vals = 0; uint32_t n = nd[f.node].n, j = i + 1; while (j < n && stands(KID(f.node, j), DEEP)) j++;
      for (uint32_t k = 0; k < i; k++) { room(A_LINKS, (uint64_t)nlink + 1); lk[nlink] = (Link){ E(LINK), f.node, a[k], f.vals }; f.vals = nlink++; }
      W->k = push(F_ARGS, f.node, i + 1 + (j == n && i + 1 < n ? n : 0), f.env, f.cut, f.vals, W->k, f.aux); W->x = KID(f.node, i); W->mode = M_EVAL; break;
    }
    break; }
  case M_RET: {
    if (!W->k) { charged->steps++; W->step++; if (!(W->step & (gap - 1))) under_all();
      if (W->v && nafter) {               /* the run ends with an answer: its choices are closed, and what waited is done */
        ncp = 0; H q = due(); W->k = push(F_ASIDE, W->v, 0, 0, 0, 0, 0, 2); W->x = q; W->env = W->cut = 0; W->mode = M_EVAL; break;
      }
      if (W->v) W->reason = 0; else if (!W->reason) W->reason = notice(S_NO_ANSWER);
      W->outcome = W->v ? 'n' : '0'; W->mode = M_DONE; return;
    }
    leaf: {
    H door = USED(A_CELLS, E(FRAME)) ? held[E(FRAME)] : 0; Ret r;   /* the leaf the seed holds in the cell of frame evaluates and */
    if (door != ret_door) { void *fn = door && local_code(door) ? birth(door) : NULL; ret_fn = fn; ret_door = door; }   /* returns while it can */
    int busy_proto = door && door != seed_frame_door;   /* ice walk.ret wants k; go-lite/go want busy */
    int64_t arg[8] = { busy_proto ? (!ready && (nn > sw || LIVE_DUE)) : (int64_t)W->k, 0, 0, 0, 0, 0, (int64_t)(intptr_t)fb, 1 };
    room(A_FRAMES, (uint64_t)nfr + 1); room(A_LINKS, (uint64_t)nlink + 1);
    left = ntk; ready = 0;                /* and answers 0, -1 for room, -2 less a status for a fault, 1 for an eval step taken, or the frame it popped and left: */
    if (!ret_fn || (r = host.call(ret_fn, arg)).k ||
        (busy_proto ? (r.v < -2 - (int64_t)S_ZERO || (!from_eval && r.v > 0 && ((uint64_t)r.v >= fb->a[A_FRAMES].peak || fr[r.v].k != W->k)))
                    : (r.v < 0 || (uint64_t)r.v >= fb->a[A_FRAMES].peak || (r.v && fr[r.v].k != W->k))))
      die(busy_proto ? "the cell of frame holds no walker for this processor, or it answered no frame it popped"
                     : "the cell of frame holds no return for this processor, or it answered no frame it popped");
    if (busy_proto && r.v < -1) fault((Status)(-r.v - 2));
    if (r.v <= 0) { declined = !r.v && W->mode == M_EVAL; break; }
    if (from_eval) break;                 /* Form took the eval step (walk.value); continue with the head it wrote */
    charged->steps++; W->step++; if (!(W->step & (gap - 1))) under_all();
    f = fr[r.v];
    switch (f.t) {
    case F_CUT: cutto(f.cut); break;
    case F_ALL:
      if (W->v) { room(A_GATHERED, (uint64_t)ncoll + 1); coll[ncoll] = (Gathered){ E(GATHERED), W->at, f.aux, W->v }; ncoll++; }
      W->mode = M_FAILED; break;
    case F_ASIDE: {                       /* something done between two steps is over: the run goes on where it was */
      if (f.aux == ASIDE_HAND) { hand_at = 0; W->env = f.env; break; }   /* the recipe a call was handed to answered for it */
      if (f.aux == ASIDE_PASS) { if (cp[f.i].i) { cp[f.i].i--; W->mode = M_FAILED; } break; }
      if (f.aux == 2) { W->v = f.node; break; }            /* or ends with the answer it had */
      if (f.aux == 3) { H c[2] = { f.node, mk(1, E(QUOTE), &W->v, 1, &why) }; W->x = mk(1, E(CALL), c, 2, &why);   /* the outcome, */
        W->x = mk(1, E(OUTCOME), &W->x, 1, &why); W->env = enter(0, 0, 0, 0, 0, ncp, 0); W->cut = ncp; W->mode = M_EVAL; answering = 2; break; }   /* with SPARE */   /* written beneath every binding */
      if (!f.aux) {                       /* it was asked from outside: the outcome goes back to who asked */
        H b = nd[W->v].comp && nd[W->v].n == 2 && KID(W->v, 0) == notice(S_NODE) && !nd[KID(W->v, 1)].comp ? KID(W->v, 1) : 0;   /* in text: the bytes */
        uint64_t n = numeric_io ? 32 : b && nd[b].n <= fb->a[A_ANSWERED].cap ? nd[b].n : 0;  /* the asked node answered, */
        room(A_ANSWERED, n); memcpy((uint8_t *)fb + fb->a[A_ANSWERED].off, numeric_io ? idof(W->v) : bytes + nd[b].off, n);  /* or none */
        N(A_ANSWERED) = n; N(A_ASKED) = 0; if (answering == 2) answering = 0;
      }
      W->env = f.env; W->cut = f.cut; W->x = f.node; W->one = f.i; W->reason = f.vals; W->mode = M_EVAL; break; }
    case F_LET: {                         /* a new activation: the one the let stands in, with one argument set */
      uint32_t j = (uint32_t)argn(KID(f.node, 0));
      W->env = again(f.env, j + 1); ARGS(act[W->env].off)[j] = (Argument){ W->v, W->v ? 0 : W->reason };   /* a nothing keeps its reason */
      W->cut = f.cut; W->x = KID(f.node, 2); W->mode = M_EVAL; break; }
    case F_OUTCOME:
      if (ncp <= f.aux) die("an outcome's choice was closed under it");
      cp[f.aux].coll = W->v ? seen_as(S_NODE, W->v) : seen_as(S_NOTHING, W->reason ? W->reason : notice(S_NO_ANSWER));
      ncoll = f.i; ncp = f.aux + 1; W->mode = M_FAILED; break;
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
      while (i < c && valued(KID(f.node, i), &a[i])) i++;
      if (W->mode == M_FAULT) break;
      if (i < c) goto relink;             /* one that stood must be walked after all */
    given: c = nd[f.node].n; W->v = a[c-1];      /* the node's values are in hand, f saying where it stands */
      long long op = catn(nd[f.node].bp);
      uint32_t b = 0, lim = f.aux;        /* code that declines leaves the values to what lies beneath it. So does a */
      W->cut = f.cut; W->env = f.env;     /* lazy bound after this node began: it takes nodes, and here are answers */
      while ((nbind || nout) && (b = bound(op == STEP ? 0 : nd[f.node].bp, 0, lim)) && (is_lazy(B(b)->impl) || !apply(b, lim, a, c, f.env, 0))) { lim = under(b, lim); b = 0; }
      if (b) break; else if (!ncp && (shared ? nn > sw && (op == HANDLE || op == AT || op == NATIVE_OP) : op == HANDLE && since_floor())) { W->x = f.node; if (!shared && nn > sw) commit();   /* a number leaves or enters, or a leaf may publish: what is live settles first, */
        if (live_floor && passing >= passend && (!shared || nn - sw >= LIVE_AT_EXIT || (nn - lb >= PINNED_AT && pressed()))) live(); if (shared) commit(); f.node = W->x; }   /* and a lone handle lifts the floor over what is live, moved down */
      if (op == UP || op == BASE || op == STEP) {       /* a node in hand is evaluated: by step where this node */
        if (c != 1) { fault(S_ARITY); break; }           /* stands; by the others where the implementation's user */
        if (!a[0]) { W->v = 0; W->reason = notice(S_NOTHING_IN); break; }
        W->one = op == BASE ? act[f.env].lim + 1 : 0;    /* stands, in that user's cut scope. base: the node's own */
        if (op != STEP) { W->cut = act[f.env].cut; W->env = act[f.env].up; }       /* entry means what it meant beneath */
        if (foreign_node(a[0])) stray(W->env);          /* a node no writer's file holds */
        else if (nd[a[0]].trusted && op == STEP && foreign != UINT32_MAX && !writers_own(f.env)) {   /* a writer's file is stepped in an activation of its own, */
          W->env = again(f.env, 0); act[W->env].recipe = a[0]; act[W->env].since = foreign; }  /* clean while nothing else runs, and only while it runs */
        W->x = a[0]; W->mode = M_EVAL; break;
      }
      if (op == AFTER) {                  /* a call held back until every choice now open is closed; a fail that */
        if (!recipe_of(a[0])) { fault(S_NOT_A_RECIPE); break; }                /* returns past here first drops it */
        if (!ncp) op = CALL;
        else {
          for (uint32_t j = 1; j < c && a[0]; j++) if (!a[j]) a[0] = 0;
          if (!a[0]) { W->v = 0; W->reason = notice(S_NOTHING_IN); break; }
          room(A_AFTER, (uint64_t)nafter + c + 1); aft[nafter++] = c; memcpy(aft + nafter, a, sizeof(H) * c); nafter += c;
          W->v = E(YES); break;
        }
      }
      if (op == CALL) {
        const H *full; uint32_t n, on = act[f.env].lim, d = act[f.env].charged;    /* a recipe whose code declined is charged its own walk */
        H to = callee(a[0], a + 1, c - 1, &full, &n);    /* a call its own code declined runs wholly on what lies beneath that code */
        if (!to) { fault(S_NOT_A_RECIPE); break; }
        if (!nd[to].trusted) stray(f.env);              /* a recipe no writer's file holds */
        for (lim = f.aux; (nbind || nout) && (b = bound(to, 0, lim)) && !apply(b, lim, full, n, f.env, 0); b = 0) { d = b; lim = under(b, lim); on = (lim & ~OWN) | (on & OWN); }
        if (b) break;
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
        Status result = execute_code(a[0], a + 1, c - 1, 0, f.env, 1, NULL);
        if (result == S_KIND || result == S_ARITY) fault(result);
        else if (result == S_NO_PATH) W->mode = M_FAILED;
        else if (result != S_OK) { W->v = 0; W->reason = notice(result); }
        break;
      }
      if (op > LAST) { fault(S_KIND); break; }       /* an entry only code ran, and the code declined these values */
      base(op, a, c, f.env, f.node); break; }
    default: die("the cell of frame left a frame it takes itself");
    }
    } break; }
  case M_FAILED: { charged->steps++; W->step++; if (!(W->step & (gap - 1))) under_all();
    if (!ncp) { if (!W->reason) W->reason = notice(S_NO_PATH); W->v = 0; W->outcome = '0'; W->mode = M_DONE; return; }
    ChoicePoint *q = &cp[ncp-1]; W->at = q->node; W->v = 0;      /* a fail carries no answer: what the failed path last answered is not kept */
    void *fn = cell_leaf(E(CHOICE_POINT)); Ret r;
    int64_t arg[8] = { ncp - 1, 0, 0, 0, 0, 0, (int64_t)(intptr_t)fb, 1 };   /* the leaf the seed holds in the cell of choice-point puts back */
    if (!fn || (r = host.call(fn, arg)).k || r.v != (int64_t)ncp - 1 || nfr != q->mfr || nbind != q->mbind || nrtrail != q->mroom || ntrail < q->mtrail)   /* what lies below */
      die("the cell of choice-point holds no restore for this processor, or it did not restore the choice");   /* the nodes, or the process ends */
    reclaim(q);                                                        /* the nodes made since are given back, */
    for (uint32_t t = q->mtrail; t < ntrail; t++) if (trail[t].bp == E(NOTE)) held[trail[t].key] = trail[t].old;   /* notes stand */
    if (q->all == CHOICE_RESUME) { uint64_t at = (uint64_t)q->i * 8; ncp--; again_in(at); break; }
    if (q->all == CHOICE_PASS) { ncp--; break; }  /* what a walked run had left of the answers to pass goes with it */
    if (q->all == 3) {                    /* a range: its next integer, and the choice closes with the last */
      int64_t m = 0, n = 0; geti((H)q->i, &m); geti((H)q->coll, &n);
      W->v = (H)q->i; if (m + 1 < n) { q->i = mki(m + 1); rise(q); } else ncp--;
      W->mode = M_RET; break;
    }
    if (q->all == 2) {                    /* an outcome: what was seen, or that no path was left */
      ncp--; W->v = q->coll ? q->coll : seen_as(S_NOTHING, W->reason ? W->reason : notice(S_NO_PATH));
      W->reason = 0; W->mode = M_RET; break;
    }
    if (q->all) {                         /* every answer has been gathered */
      uint32_t base = ntk, w = q->i, id = q->coll;       /* its answers lie above where it began: q->i */
      for (uint32_t i = q->i; i < ncoll; i++) {
        if (coll[i].id == id) { room(A_GATHERING_CHILDREN, (uint64_t)ntk + 1); tk[ntk++] = coll[i].v; } else coll[w++] = coll[i]; }
      ncoll = w; ncp--;
      W->v = mk(1, E(LIST), tk + base, ntk - base, &why); ntk = base; W->mode = M_RET; break;
    }
    W->x = KID(q->node, q->i); W->cut = ncp - 1; W->mode = M_EVAL;
    if (q->i + 1 >= nd[q->node].n) ncp--; else { q->i++; q->by = W->at; rise(q); }
    break; }
  case M_FAULT: { charged->steps++; W->step++; if (!(W->step & (gap - 1))) under_all();
    uint32_t j = W->k;                    /* an all's frame keeps the way out of it in vals; its own k is nothing */
    while (j && fr[j].t != F_RECOVER && fr[j].t != F_OUTCOME) j = fr[j].t == F_ALL ? fr[j].vals : fr[j].k;
    if (!j) { W->v = 0; W->outcome = 'f'; W->mode = M_DONE; return; }
    Frame f = fr[j];
    if (f.t == F_OUTCOME) { if (ncp <= f.aux) die("an outcome's choice was closed under it");
      cp[f.aux].coll = seen_as(S_FAULT, W->reason); ncoll = f.i; ncp = f.aux + 1; W->mode = M_FAILED; break; }
    while (ncp && cp[ncp-1].mfr > j) ncp--;   /* the choices the body opened close, though a cut in it closed older ones */
    nfr = j; if (f.mlink < nlink) nlink = f.mlink;     /* the faulted body's frames, values and calls are given back, */
    if (f.mact < nact) { nargp = act[f.mact].off; nact = f.mact; }
    nafter = f.i;                         /* what the faulted body held back is dropped with it */
    ncoll = f.vals;                       /* what the alls inside it had gathered goes with them */
    W->k = push(F_HANDLER, W->reason, 0, f.env, f.cut, 0, f.k, 0);      /* and the handler takes the recover's frame */
    W->env = f.env; W->cut = f.cut; W->x = KID(f.node, 1); W->mode = M_EVAL; break; }
  default: return;
  } }
}

static void run(H top) { int64_t t = h_profile_clock(); uint64_t from = W->step; walking = 1; walk(top); walking = 0; if (shared && !ncp && nn > sw) commit(); fb->me.trodden += W->step - from; fb->me.timed += (uint64_t)(h_profile_clock() - t); }   /* timed: the clock's time in runs; what a member still holds as working is settled, its answer forwarded */
/* ---- commands: a program is run, and everything else is a program -------------------------- */
static const char *const status_words[] = { FB_STATUS_NAMES };
#define SAYS(s) ((s) ? status_words[s] : "")   /* S_OK says nothing */
static H notice(Status status) {
  if (!numeric_io) return txt(SAYS(status));
  uint8_t ordinal[8] = { (uint8_t)status, 0, 0, 0, 3, 0, 2, 16 }; Status why;
  return mk(0, ROOT, ordinal, sizeof ordinal, &why);
}
static H file_node(const char *path) {      /* a node file: its records */
  size_t len; Status why; uint8_t *b = load(path, &len);
  H x = read_nodes(b, len, &why);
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
  if (!(x = mk(1, E(SEQ), rest, n, &why))) { say("refused ", SAYS(why)); exit(1); }
  return x;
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
/* ---- the region at rest: saved once, entered by every later start ------------------------------
 * A start is the files run before the program, or the image seed-run opens with its first part. When it has run and
 * the region is at rest, nothing open, held back, asked, bound from outside or taken from the host or the process, the
 * region is a function of what was read. Its pages are then saved under a name made of the start and the bytes it read,
 * the same in every checkout of that content, and a later start of that name maps them copy-on-write instead of running it. What was read, and whether it still
 * is, is region/rest.ck's: the builder hands it the files the start read, it answers the node the image carries, and a
 * later start runs that node in a fresh region, before anything is mapped, to learn whether the image may be entered.
 * The words of the process's own (FB_OWN) are saved as 0 and are this process's after the map. */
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
  reads[nreads].path = path; reads[nreads].at = at; reads[nreads].n = n; reads[nreads].name = name; reads[nreads++].content = content;
  if (name > read_top) read_top = name; if (content > read_top) read_top = content;
}
#define OWN_SIZE(w) + sizeof(w)
#define OWN_KEEP(w) memcpy(k, &(w), sizeof(w)); k += sizeof(w);
#define OWN_PUT(w) memcpy(&(w), k, sizeof(w)); k += sizeof(w);
#define OWN_ZERO(w) memset(&(w), 0, sizeof(w));
#define OWN_HIT(w) hit |= o < (uint64_t)((uint8_t *)&(w) - (uint8_t *)fb) + sizeof(w) && (uint64_t)((uint8_t *)&(w) - (uint8_t *)fb) < o + n;
static uint8_t own_words[0 FB_OWN(OWN_SIZE)];
static void keep_own(void) { uint8_t *k = own_words; FB_OWN(OWN_KEEP) }
static void put_own(void) { uint8_t *k = own_words; FB_OWN(OWN_PUT) }
#define KEPT_IN(w) hit |= o >= (uint64_t)((uint8_t *)&(w) < (uint8_t *)sub ? 0 : share) + (w).off && o + n <= (uint64_t)((uint8_t *)&(w) < (uint8_t *)sub ? 0 : share) + (w).off + (w).cap * (w).size;
static int as_saved(uint64_t o, uint64_t n) {   /* bytes an image keeps as they were: the heads and the areas of fb.kept, but the process's own words */
  int hit = o + n <= sizeof(Head) || (o >= share && o + n <= share + sizeof(Substrate)); FB_KEPT(KEPT_IN)
  if (!hit) return 0;
  hit = 0; FB_OWN(OWN_HIT) return !hit;
}
/* n bytes of the region from p are zeros again. The whole pages among many of them go back to the host, so what was given
 * back is no longer resident; a region others see keeps its object and is written. */
#define HANDED (1u << 16)
static void zeroed(uint8_t *p, uint64_t n) {
#ifdef __CYGWIN__
  if (sparse_base) { memset(p, 0, (size_t)n); return; }
#endif
  uint8_t *low = (uint8_t *)(((uintptr_t)p + FB_PAGE - 1) & ~(uintptr_t)(FB_PAGE - 1)), *high = (uint8_t *)(((uintptr_t)p + n) & ~(uintptr_t)(FB_PAGE - 1));
  if (!seen_name && n >= HANDED && mmap(low, (size_t)(high - low), PROT_READ | PROT_WRITE, MAP_SHARED | MAP_ANON | MAP_FIXED, -1, 0) != MAP_FAILED) {
    memset(p, 0, (size_t)(low - p)); memset(high, 0, (size_t)(p + n - high)); }
  else memset(p, 0, (size_t)n);
}
/* Every page this process wrote, but the stack's and the text's, is zero again, and so are the heads. */
static void wipe(void) {
  for (int i = 0; i < A_COUNT + S_COUNT; i++) {
    Area *a = AR(i); uint8_t *b = (uint8_t *)fb + (i < A_COUNT ? 0 : share) + a->off; uint64_t m = a->peak > a->n ? a->peak : a->n, hue = a->off % FB_PAGE;
    if (i == A_STACK || i == A_TEXT) continue;
    if (i < A_COUNT && L[i].reserve == FB_HANDLES) { for (uint64_t j = 0; j <= (hue + 4 * a->n) / FB_PAGE; j++) if (tbits[(tbit[i] + j) >> 3] >> ((tbit[i] + j) & 7) & 1) memset(b - hue + j * FB_PAGE, 0, FB_PAGE); }
    else zeroed(b, m * a->size);
  }
  memset(fb, 0, sizeof(Head)); memset(sub, 0, sizeof(Substrate)); memset(dense, 0, sizeof dense);
}
/* A start that will not use an image begins as fb_open left the region; what a look at an image did is gone. */
static void fresh(Area t) { keep_own(); wipe(); put_own(); fb_reset(); fb->a[A_TEXT] = t; store_init(); }
/* The image's pages over a region made zero. After its checks nothing stops it half way. */
static void image_load(const Extent *e, uint32_t n) {   /* in their order: an image's base, then the pages that differ from it */
  keep_own(); wipe();
  for (uint32_t i = 0; i < n; i++) {
    int fd = (int)e[i].fd;
#ifdef __CYGWIN__
    if ((!seen_name && !VirtualAlloc((uint8_t *)fb + e[i].off, e[i].n, MEM_COMMIT, PAGE_READWRITE)) ||
        pread_all(fd, (uint8_t *)fb + e[i].off, e[i].n, e[i].at) != e[i].n) die("an image could not be read");
#else
    if (seen_name ? pread(fd, (uint8_t *)fb + e[i].off, (size_t)e[i].n, (off_t)e[i].at) != (ssize_t)e[i].n     /* a region others see is filled */
        : mmap((uint8_t *)fb + e[i].off, (size_t)e[i].n, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_FIXED, fd, (off_t)e[i].at) == MAP_FAILED) die("an image could not be mapped");
#endif
    if (i + 1 == n || e[i + 1].fd != e[i].fd) close(fd); }
  put_own();
}
/* What region/rest.ck is told of a start, a record of rest.told: the port, the start's paths, the layout's facts, which the
 * seed carries as its second part, and the executable's folder, where the files it reads lie. It finds the executable's identity itself. */
static H facts(void) { H k = catalogue(REST_TOLD); return USED(A_CELLS, k) ? held[k] : 0; }   /* the seed's facts, in the cell of rest.told: an image carries them */
static int optional;                                       /* how many of the start's first files it may begin without */
static H told(int n, char **paths) {
  Status why; H g[6], seed = facts(); if (!n || !rest_path || !seed) return 0;
  H *v = in_hand((uint64_t)n);
  for (int i = 0; i < n; i++) v[i] = txt(paths[i]);
  g[0] = mki(numeric_io + 2 * ported); g[1] = mk(1, E(LIST), v, (uint64_t)n, &why); g[2] = seed; g[3] = txt(home); g[4] = mki(optional);
  g[5] = program_path ? txt(program_path) : E(NO);         /* the program whose loads region/rest.ck spreads into the start, or none */
  return mk(1, catalogue(REST_TOLD), g, 6, &why);
}
/* region/rest.ck, run: its recipes. The file and the bytes it gave are kept, for the saver's check. */
static H rest_read;
static H rest_load(void) {
  size_t len; Status why; uint8_t *b = load(rest_path, &len); H r = read_nodes(b, len, &why), p[2] = { txt(rest_path), mk(0, E(BYTES), b, len, &why) };
  rest_read = mk(1, E(LIST), p, 2, &why); if (r) run(r);
  return r && W->outcome == 'n' && nd[W->v].comp && nd[W->v].n == 3 ? W->v : 0;
}
static H rest_call(H v, int w, H *a, uint32_t n) {        /* recipe w of them, called with a: its answer, or nothing */
  Status why; H q[8]; if (!v || n > 7) return 0;
  q[0] = KID(v, w); for (uint32_t i = 0; i < n; i++) q[i + 1] = a[i];
  for (uint32_t i = 0; i <= n; i++) q[i] = mk(1, E(QUOTE), &q[i], 1, &why);
  run(mk(1, E(CALL), q, n + 1, &why));
  if (W->outcome == 'f') { H r = W->reason; put(2, "region/rest.ck faulted: "); if (r && !nd[r].comp) send_fd(2, bytes + nd[r].off, nd[r].n); put(2, "\n"); }   /* a mistake of the saver is seen, not taken for no image */
  return W->outcome == 'n' ? W->v : 0;
}
/* A folder written to is held to its bytes when the process ends, by taking away the files used longest ago: region/trim.ck, read only then and
 * walked, is given the handle recipe 2 of region/rest.ck makes. (Taken at each write it would run a walk inside the run that wrote.) */
static void kept_trimmed(void) {
  char path[PATH_MAX]; size_t len; Status why;
  if (!kept_due || !rest_path || snprintf(path, sizeof path, "%sregion/trim.ck", home) >= (int)sizeof path || access(path, R_OK)) return;
  Machine m = *W; H seed = facts(), v = rest_load(), h = v ? rest_call(v, 2, &seed, 1) : 0;
  uint8_t *data = h ? load(path, &len) : NULL; H t = h ? read_nodes(data, len, &why) : 0;
  if (t) run(t);
  t = t && W->outcome == 'n' && nd[W->v].comp && nd[W->v].n == 1 ? W->v : 0;
  if (t && (kept_due & 1) && *kept_at) { H a[3] = { h, txt(kept_at), mki((int64_t)kept_most) }; rest_call(t, 0, a, 3); }
  if (t && (kept_due & 2) && *kept_code[0]) { H a[3] = { h, txt(kept_code[0]), mki((int64_t)kept_code_most) }; rest_call(t, 0, a, 3); }
  kept_due = 0; m.ncode = W->ncode; *W = m;
}
/* Whether an image of this start may be entered is region/rest.ck's, run in a region that has the catalogue alone: the
 * name, the head, the extents, the layout and the files the start read. What it answers is mapped. Answers how many of
 * the start's files the image stands for, 0 when none does, -1 when no image is kept; and in skip how many of the
 * optional first files the start goes without: all of them unless region/rest.ck says. Its last part is the folder the
 * digests of files are kept in and the bytes they are held to (kept_at, kept_most); after it, the start as it spread it:
 * its files, the program's loads among them (program_skip, program_lead), which take the place of the files given in *files. */
static int image_enter(int *n, char ***files, int start, char *entered, int *skip) {
  Area t = fb->a[A_TEXT]; H g = told(*n, *files + start), r = g ? rest_call(rest_load(), 0, &g, 1) : 0; int64_t k = 0, fd = -1, v[4], s = optional;
  uint32_t parts = r && nd[r].comp ? (uint32_t)nd[r].n : 0; H spread = parts ? KID(r, --parts) : 0, ps = spread && nd[spread].comp && nd[spread].n == 3 ? KID(spread, 0) : 0;
  if (ps && nd[ps].comp && geti(KID(spread, 1), &v[0]) && geti(KID(spread, 2), &v[1])) {
    char **w = malloc(((size_t)start + nd[ps].n) * sizeof *w); if (!w) die("no memory for the start's files"); memcpy(w, *files, (size_t)start * sizeof *w);
    for (uint64_t i = 0; i < nd[ps].n; i++) w[start + i] = strndup((const char *)bytes + nd[KID(ps, i)].off, nd[KID(ps, i)].n);
    *files = w; *n = (int)nd[ps].n; program_skip = (int)v[0]; program_lead = (int)v[1]; }
  H kept = parts ? KID(r, --parts) : 0; int64_t most = 0;
  if (kept && nd[kept].comp && nd[kept].n == 4 && !nd[KID(kept, 0)].comp && nd[KID(kept, 0)].n < PATH_MAX && geti(KID(kept, 1), &most) && most > 0) {
    kept_most = (uint64_t)most; memcpy(kept_at, bytes + nd[KID(kept, 0)].off, nd[KID(kept, 0)].n); kept_at[nd[KID(kept, 0)].n] = 0;
    for (int i = 0; i < 2; i++) { H code = KID(kept, 2 + i); if (nd[code].bp == E(TEXT) && nd[code].n < PATH_MAX) { memcpy(kept_code[i], bytes + nd[code].off, nd[code].n); kept_code[i][nd[code].n] = 0; } } }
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
    memcpy(entered, bytes + nd[KID(r, 2)].off, nd[KID(r, 2)].n); entered[nd[KID(r, 2)].n] = 0;
    for (uint64_t i = 0; i < nd[stood].n; i++) { H f = KID(stood, i); char at[PATH_MAX]; int o;   /* the files it stands on, as a read names them, */
      if (nd[f].comp || nd[f].n >= sizeof at) continue;                                              /* before its pages are over these nodes */
      memcpy(at, bytes + nd[f].off, nd[f].n); at[nd[f].n] = 0; o = open(at, O_RDONLY); read_noted(o, at); if (o >= 0) close(o); }
    image_load(e, (uint32_t)m); return (int)k; }
  fresh(t); return parts ? 0 : -1;                            /* as if no image had been looked at */
}
/* The pages the region uses, copied on write: at rest, with the process's own words as 0 and the text as it was before the start. */
typedef struct { uint8_t *snap; uint64_t top, from[A_COUNT + S_COUNT + 2], to[A_COUNT + S_COUNT + 2]; int m, k, later; uint32_t c; } Rest;
static Rest rested = { .snap = MAP_FAILED }, now_rest = { .snap = MAP_FAILED };   /* the longest part at rest; the region at its save */
static int snapshot(Rest *s, int at_rest) {
  uint64_t *from = s->from, *to = s->to; int m = 2, got = 0; s->top = off[A_STACK] - FB_PAGE; s->snap = MAP_FAILED;
  from[0] = 0; to[0] = FB_PAGE; from[1] = share; to[1] = share + FB_PAGE;   /* where the region holds anything: the heads and what each area uses */
  for (int i = 0; i < A_COUNT + S_COUNT; i++) { const Area *a = AR(i); uint64_t b = (i < A_COUNT ? 0 : share) + a->off;
    if (i != A_STACK && i != A_TEXT && a->n) { from[m] = b / FB_PAGE * FB_PAGE; to[m++] = pages_for(b + a->n * a->size); } }
  for (int i = 1; i < m; i++) for (int j = i; j > 0 && from[j] < from[j-1]; j--) { uint64_t f = from[j], t = to[j]; from[j] = from[j-1]; to[j] = to[j-1]; from[j-1] = f; to[j-1] = t; }
  s->m = m; Area t = fb->a[A_TEXT]; keep_own(); if (at_rest) { FB_OWN(OWN_ZERO) ntext = fb->a[A_TEXT].peak = text_base; }
#ifdef __APPLE__
  s->snap = mmap(NULL, (size_t)s->top, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0);
  got = s->snap != MAP_FAILED;                              /* each part it holds, not the addresses between: the host walks every page of an object it copies */
  for (int i = 0; got && i < m; i++) got = vm_copy(mach_task_self(), (vm_address_t)(uintptr_t)fb + from[i], (vm_size_t)(to[i] - from[i]), (vm_address_t)(uintptr_t)s->snap + from[i]) == KERN_SUCCESS;
  if (!got && s->snap != MAP_FAILED) { munmap(s->snap, (size_t)s->top); s->snap = MAP_FAILED; }
#elif defined(__CYGWIN__)
  s->snap = VirtualAlloc((void *)(s == &rested ? 0x400000000000ULL : 0x480000000000ULL),
                         s->top, MEM_RESERVE, PAGE_READWRITE);
  got = s->snap != NULL;
  for (int i = 0; got && i < m; i++) {
    size_t n = to[i] - from[i];
    got = VirtualAlloc(s->snap + from[i], n, MEM_COMMIT, PAGE_READWRITE) != NULL;
    if (got) memcpy(s->snap + from[i], (uint8_t *)fb + from[i], n);
  }
  if (!got) { if (s->snap) VirtualFree(s->snap, 0, 0x8000); s->snap = MAP_FAILED; }
#endif
  put_own(); fb->a[A_TEXT] = t;                            /* as 0 and the text as it was before the start, however far it reached */
  return got;
}
static void put_back(Rest *s) {                             /* the region as the copy has it; the copy let go. Its pages are */
  keep_own(); wipe();                                       /* taken copied on write again, so none is made twice */
  for (int i = 0; i < s->m; i++) { uint8_t *to = (uint8_t *)fb + s->from[i]; const uint8_t *from = s->snap + s->from[i]; size_t n = (size_t)(s->to[i] - s->from[i]);
#ifdef __APPLE__
    if (!seen_name && vm_copy(mach_task_self(), (vm_address_t)(uintptr_t)from, (vm_size_t)n, (vm_address_t)(uintptr_t)to) == KERN_SUCCESS) continue;
#endif
    memcpy(to, from, n); }
  put_own();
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
    zeroed((uint8_t *)fb + (i < A_COUNT ? 0 : share) + a->off + a->n * a->size, (a->peak - a->n) * a->size); a->peak = a->n; }
}
/* A part of the start is over: when it is at rest its pages are copied, in place of an earlier part's, and nothing is written yet. */
static void image_rest(int k) {
  if (nn > sw) commit();
  ntrail = nrtrail = 0;                                     /* no choice is open: nothing on the trails can be undone */
  rested.later = 1;                                         /* the region has gone on past the copy kept */
  if (fb->me.taken || nafter || nout || nnoted || N(A_ASKED) || N(A_ANSWERED) || shared || !rest_path) return;
  nborn = 0; W->ncode = 0; tcap = icap = 0; W->ids = 0;   /* no code born, no working index: a later start makes them */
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
    if ((got = r && !nd[r].comp && nd[r].bp == E(TEXT) && nd[r].n < PATH_MAX)) { memcpy(saved, bytes + nd[r].off, nd[r].n); saved[nd[r].n] = 0; } }
  else got = 0;
  reading = was;
  if (back->snap != MAP_FAILED) put_back(back);
  let_go(&now_rest); let_go(&rested); free(list);
  return got;
}
/* What a start leaves in the cell under the entry after runs once it is over, in this process, whether the start ran or
 * was entered: so a package's opening, the door, the device, the join, follows its loading and is not saved with it. */
static H after_seen;                      /* what the start's files left under after so far: each new one runs after the last */
static void after_join(void) { H now = USED(A_CELLS, E(AFTER)) ? held[E(AFTER)] : 0, p[2] = { after_seen, now }; Status why;
  if (now && after_seen && now != after_seen) now = held[E(AFTER)] = mk(1, E(SEQ), p, 2, &why); after_seen = now; }
static int reborn(void) { H r = USED(A_CELLS, E(AFTER)) ? held[E(AFTER)] : 0; if (r) run(r); return !r || W->outcome == 'n'; }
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
static H turn(H code, H status, H why, H more) {
  Status w; H q[4] = { code, status, why, more };
  for (int i = 0; i < 4; i++) q[i] = mk(1, E(QUOTE), &q[i], 1, &w);
  run(mk(1, E(CALL), q, 4, &w)); return W->outcome == 'n' ? W->v : 0;
}
static int port(int status, H why) {
  char path[PATH_MAX]; size_t len; Status w; int64_t rc = 2; snprintf(path, sizeof path, "%sice/port.ck", home);
  uint8_t *data = load(path, &len); H code = read_nodes(data, len, &w), r = code ? turn(code, why ? mki(status) : E(NO), why ? why : E(NO), E(NO)) : 0;
  if (!code) die("the port beside the executable, ice/port.ck, is not records");
  while (r && nd[r].comp && nd[r].bp == E(LIST) && !why) {
    run(KID(r, 0)); H v = W->outcome == 'n' ? W->v : W->reason;
    r = turn(code, mki(W->outcome == 'n' ? 1 : W->outcome == 'f' ? 2 : 0), v, E(YES));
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
/* The answer line: a word and the node's canonical print, made by the recipe form/print.ck beside the executable answers.
 * It runs after the program, in its region, on the bootstrap's code alone, so nothing the program bound is seen, and
 * nothing it held back for later runs; the machine then shows the program's end again. */
static void show(const char *word, H v) {
  answering = 1; char path[PATH_MAX]; size_t len; Status why; Machine m = *W; uint64_t later = nafter; H q[2] = { 0, v ? mk(1, E(QUOTE), &v, 1, &why) : 0 }, t;
  snprintf(path, sizeof path, "%sform/print.ck", home); uint8_t *b = load(path, &len);
  nafter = 0; top = 0; if ((q[0] = read_nodes(b, len, &why))) run(q[0]);
  if (q[0] && q[1] && W->outcome == 'n') { q[0] = W->v; run(mk(1, E(CALL), q, 2, &why)); }
  t = q[0] && q[1] && W->outcome == 'n' && !nd[W->v].comp ? W->v : 0; m.ncode = W->ncode; *W = m; nafter = later; top = ~COOL; answering = 0;
  if (!t) die("form/print.ck beside the executable did not print the answer");
  put(1, word); if (!send_fd(1, bytes + nd[t].off, nd[t].n)) exit(2); put(1, "\n");
}
/* ice/seed.ck beside the executable, built by form/seed.ck, runs before anything is walked: it holds the leaves the walker needs in their cells
 * and, before them, the layout's facts that region/rest.ck is told, held in a cell that an image keeps with its nodes. */
static char seed_path[PATH_MAX];
static void sow(int seen) {
  size_t len; Status why; snprintf(seed_path, sizeof seed_path, "%sice/seed.ck", home);   /* read_seen keeps it */
  if (!*home || access(seed_path, R_OK)) die("no seed beside the executable, ice/seed.ck");
  uint8_t *b = load(seed_path, &len); H x = read_nodes(b, len, &why), k = catalogue(REST_TOLD); int64_t v = 0;
  if (!x || !nd[x].comp || nd[x].bp != E(LIST) || nd[x].n < 2 || !geti(KID(x, 0), &v) || v != FB_VERSION || !nd[KID(x, 1)].comp) die("the seed beside the executable, ice/seed.ck, is not records of its rows, or was made for another layout");
  int was = reading; reading = seen; read_seen(seed_path, 0, 0, 0, x); reading = was; touch(A_CELLS, k); held[k] = KID(x, 1);
  for (uint32_t i = 2; i < nd[x].n; i++) { H r = KID(x, i);      /* each row: a cell and the leaf it holds */
    if (!nd[r].comp || nd[r].n != 2 || !KID(r, 0)) die("a row of the seed, ice/seed.ck, is not a cell and its leaf");
    H c = KID(r, 0); int64_t k = -1; char name[64]; void *fn;
    if (c == E(PACK) || c == E(CALL)) {   /* a row of a writer: the id of its (pack code ..) node; of an entry point (call): the id of a */
      H d = KID(r, 1); int w = c == E(PACK), *had = w ? &nwriters : &nentries;   /* writer's recipe that stays its own whoever calls it */
      if (nd[d].comp || nd[d].n != 32 || *had == 8) die(w ? "a writer row of the seed, ice/seed.ck, is not the id of a node" : "an entry row of the seed, ice/seed.ck, is not the id of a node");
      if (!seen) memcpy((w ? writers : entries)[(*had)++], bytes + nd[d].off, 32);
      continue; }
    if (c == E(FILE_OP)) {        /* a row of a file a writer's rows are read from: the id of its bytes and their count */
      H d = KID(r, 1), e = nd[d].comp && nd[d].n == 3 ? KID(d, 0) : 0, p = e ? KID(d, 2) : 0; int64_t size = -1;
      if (!e || nd[e].comp || nd[e].n != 32 || !geti(KID(d, 1), &size) || size < 0 || nd[p].comp || !nd[p].n || nd[p].n >= sizeof vname[0] || nvouched == 16)
        die("a file row of the seed, ice/seed.ck, is not the id, size and path of a file");
      if (!seen) { memcpy(vouched[nvouched], bytes + nd[e].off, 32); memcpy(vname[nvouched], bytes + nd[p].off, nd[p].n); vsize[nvouched++] = (uint64_t)size; }
      continue; }
    if (nd[c].bp == E(BYTES)) {   /* a row of a door: the name a leaf calls, and the place of its cell among the leaves */
      if (nd[c].n >= sizeof name || !geti(KID(r, 1), &k) || k < 0 || (size_t)k >= sizeof fb->d.leaves / 8) die("a door row of the seed, ice/seed.ck, is not a name and a place");
      memcpy(name, bytes + nd[c].off, nd[c].n); name[nd[c].n] = 0; fn = host.symbol(name);
#ifdef __CYGWIN__
      fn = typed_symbol(RTLD_DEFAULT, name);
#endif
      memcpy(fb->d.leaves + 8 * k, &fn, 8); continue; }
    if (local_code(KID(r, 1))) { touch(A_CELLS, c); held[c] = KID(r, 1); } }
}
/* What walked, handed over and chosen from (form/walked.ck). A start with the stage notes a rule under "walked.rule": the fewest
 * steps of a binding a run hands over, the nanoseconds a walked step takes, the nanoseconds that compiling a recipe and saving a
 * start again are taken to cost until measured, and the recipe that chooses. A run that ends adds what the start's recipes walked
 * to a ledger beside the kept code, rows of a fixed number keyed by the id of the recipe walked, so a changed recipe reads none of
 * another's, and to a row of its start. When that row's walking passes what saving the start again would cost, the next run that
 * enters the start's image claims it, runs the chooser over what it entered and saves the image over the one it entered; a start
 * run from its files runs the chooser too. The cost doubles each time, so a start whose walking nothing takes is made again a
 * handful of times in all. Many processes write at once under a lock of the ledger's file. A row torn by a killed one can mislead
 * a choice and no code: code is kept by what it is made of (form/keep.ck). */
#define WROWS 512
static uint8_t ledger[24 + 128 * WROWS];                    /* the file as the leaf reads it: what its rows are is the leaf's (form/walked-ledger.ck) */
static uint64_t *began; static uint32_t began_n;            /* the start's bindings and their steps when the program began */
static char start_image[PATH_MAX];                          /* the image the start was entered from or saved to */
static H walked_rule(int64_t v[4]) {
  H k = txt("walked.rule"), r = USED(A_CELLS, k) ? held[k] : 0;
  if (!r || !nd[r].comp || nd[r].n != 5 || getenv("CK_SHARE")) return 0;   /* a member's start is the maker's: nothing is compiled into it */
  for (int i = 0; i < 4; i++) if (!geti(KID(r, i), &v[i]) || v[i] < 1) return 0;
  return KID(r, 4);
}
/* The ledger's file is read and written by a leaf the seed keeps in the cell walked.ledger, made by form/walked-ledger.ck: its doors
 * are open, flock, lseek, read, write and close (form/doors.ck), and it reads and writes what it is given by address. It is called
 * with one block: the operation (0 open and read the file whole into `ledger`, 1 write it back and close, 2 add what a run walked,
 * 3 claim a start that is due, 4 note what saving a start and compiling a recipe took, 6 read it and leave the rows a choice is made
 * from, 7 mark the rows a choice took), and what the operation takes. */
typedef struct { uint8_t id[32]; uint64_t steps, elen; uint8_t entry[64]; } Walk;
typedef struct { int64_t op, path, buf, fd, keep, n, walks, v[4], start, ns, sum, fresh, spare; uint8_t id[32]; } LedgerCall;
static int64_t ledger_call(LedgerCall *c) {
  char path[PATH_MAX + 8]; int t = c->op == 5;               /* t: the leaf of ice/tally.ck, the other of ice/ledger.ck; the seed holds both */
  if (!t && (shared || !*kept_code[0])) return c->op ? 0 : -1;
  void *leaf = cell_leaf(txt(t ? "walked.tally" : "walked.ledger"));   /* where its pages are now: a part of the start at rest lets the code born so far go */
  if (!leaf) { if (t) return -1; die("the seed, ice/seed.ck, holds no leaf of the ledger for this processor"); }
  const char *n = strrchr(start_image, '/');                  /* a start is named by the first 32 characters of its image's name */
  if (n && strlen(n + 1) >= 32) { memcpy(c->id, n + 1, 32); c->start = (int64_t)(intptr_t)c->id; }
  snprintf(path, sizeof path, "%s/walked", kept_code[0]); c->path = (int64_t)(intptr_t)path; c->buf = (int64_t)(intptr_t)ledger;
  int64_t arg[8] = { (int64_t)(intptr_t)c, 0, 0, 0, 0, 0, (int64_t)(intptr_t)fb, 1 }; uint32_t open = ncp; ncp = 0;   /* a door declines under a choice */
  Ret r = host.call(leaf, arg); ncp = open;
  if (r.k) die("the leaf of the ledger did not run");
  return r.v;
}
/* CK_WALKED names a published region: a process that ends has the leaf of ice/tally.ck add its row to the area `tallies` (op 5, form/walked-ledger.ck). */
static void walked_noted(const char *program) { LedgerCall c = { .op = 5, .ns = (int64_t)(intptr_t)getenv("CK_WALKED"), .walks = (int64_t)(intptr_t)program, .spare = (int64_t)(intptr_t)fb }; if (c.ns) ledger_call(&c); }
/* A binding a later run of the start has too: a recipe without code, seen from the top as the newest of its entry. */
static H candidate(uint32_t i) {
  Binding *b = &bd[i]; return !b->fast && b->entry > SEEDED && is_recipe(b->impl) && bound(b->entry, 0, ~0u) == i + 1 ? b->entry : 0;
}
static void walked_begin(void) {                            /* the program begins: what the start's bindings have walked so far */
  int64_t v[4]; if (!walked_rule(v) || !(began = malloc(((size_t)nbind + 1) * sizeof *began))) return;
  began_n = nbind; for (uint32_t i = 0; i < nbind; i++) began[i] = bd[i].steps;
}
static void walked_over(void) {                             /* the run is over: what its program walked in the start's recipes */
  LedgerCall c = { .op = 2 }; uint32_t at[WROWS], n = 0, m = 0; uint64_t mark = ntext;
  if (!began || !walked_rule(c.v)) return;
  for (int i = 0; W->outcome != 'n' && i < A_COUNT + S_COUNT; i++) if (W->reason == full_at[i]) return;   /* a region that is full takes no more */
  for (uint32_t i = 0; i < began_n && i < nbind && n < WROWS; i++) if (bd[i].steps - began[i] >= (uint64_t)c.v[0] && candidate(i)) at[n++] = i;
  if (!n) return;
  Walk *w = talloc(n * sizeof *w); uint64_t then = ntext;
  for (uint32_t k = 0; k < n; k++) { uint32_t i = at[k]; size_t len; uint8_t *e = cbytes(bd[i].entry, &len);
    if (len <= sizeof w->entry) { memset(&w[m], 0, sizeof *w); memcpy(w[m].id, idof(bd[i].impl), 32); w[m].steps = bd[i].steps - began[i]; w[m].elen = len; memcpy(w[m++].entry, e, len); }
    ntext = then; }
  c.n = m; c.walks = (int64_t)(intptr_t)w; ledger_call(&c); ntext = mark;
}
static int walked_claim(void) {                             /* this run entered a start that is due: it takes that on, alone */
  LedgerCall c = { .op = 3 }; return walked_rule(c.v) ? (int)ledger_call(&c) : 0;
}
static void walked_cost(uint64_t ns, uint64_t per) { LedgerCall c = { .op = 4, .ns = (int64_t)ns, .sum = (int64_t)per }; if (ns | per) ledger_call(&c); }   /* what saving the start again and compiling a recipe took, measured, kept by that start */
/* The choice (form/walked.ck) is called with the ledger's rows of recipes that have not failed, as the leaf left them (op 6), and the
 * nanoseconds compiling a recipe is taken to cost for this start. It finds those this start holds, compiles the ones without code whose
 * steps walked since they were last compiled pay for compiling them, and answers a leaf: what it did, then each recipe it compiled and
 * whether it has code now. The leaf marks those rows (op 7) with their share of the choice's steps. A start no image can hold with its code is put back as before the choice: its program begins as one entered. */
static int walked_choose(uint64_t *per, int starts) {
  LedgerCall c = { .op = 6 }; Status why; H a, q[3] = { walked_rule(c.v) }, top = read_top; int64_t n; uint64_t from = fb->me.trodden; uint32_t reads_n = nreads; Rest before;
  if (!q[0] || (n = ledger_call(&c)) <= 0) return 0;
  int back = snapshot(&before, 0); q[1] = mk(0, E(BYTES), ledger + 24, (uint64_t)n * 128, &why); q[2] = mki(c.ns);   /* the region before the choice */
  c.ns = host.clock(); run(mk(1, E(CALL), q, 3, &why)); c.ns = host.clock() - c.ns; a = W->v;
  c.op = 7; c.n = W->outcome == 'n' && !nd[a].comp ? nd[a].n : 0; c.walks = (int64_t)(intptr_t)(bytes + nd[a].off); c.sum = (int64_t)(fb->me.trodden - from); n = ledger_call(&c);   /* each row it compiled keeps its share of the steps */
  fb->me.chosen += n & 1; fb->me.unchosen += n >> 2; if (n & 1) fb->me.choosing += (uint64_t)c.sum;   /* the chooser's runs and steps are the region's */
  if ((n = n >> 1 & 1)) { settle(); image_rest(starts); } if (back && (!n || rested.later)) { put_back(&before); nreads = reads_n; read_top = top; n = 0; }   /* what it read is not the start's */
  let_go(&before); *per = (uint64_t)c.ns; return (int)n;
}
static int command(int argc, char **argv) {
  char *as_port[3] = { argv[0], (char *)"execute", argc == 2 ? argv[1] : NULL };   /* the image alone (seed-run IMAGE) is the numeric port: */
  if ((ported = argc == 2)) { argv = as_port; argc = 3; }                          /* ck execute IMAGE, its start keyed apart and its process untallied */
  const char *cmd = argc > 1 ? argv[1] : "";
  numeric_io = argc == 3 && !strcmp(cmd, "execute");
  /* The seed's leaves are the baseline's: every run starts with the files that compile the walker's return and restore and the digest again,
   * so that what a run walks with is the optimizing compiler's, and the region at rest after them is saved once and entered by every later run.
   * CK_NO_BOOT says a run walks with the seed's own, as the checks of the image itself do. A member of a substrate starts the same way and
   * joins after: its start lies in the first lane as the maker's start made it, so the handles its compiling gave still name their nodes. */
  /* Before them the stage and its passes are offered: region/rest.ck takes them when an image of them is kept. */
  static char walk_path[PATH_MAX], digest_path[PATH_MAX], stage_path[PATH_MAX], passes_path[PATH_MAX]; char *av[argc + 5];
  if (argc >= 3 && (!strcmp(cmd, "run") || !strcmp(cmd, "text")) && *home && !getenv("CK_NO_BOOT")) {
    snprintf(walk_path, sizeof walk_path, "%sform/walk.ck", home); snprintf(digest_path, sizeof digest_path, "%sform/digest.ck", home);
    snprintf(stage_path, sizeof stage_path, "%sform/stage.aarch64.ck", home); snprintf(passes_path, sizeof passes_path, "%sform/passes.aarch64.ck", home);
    if (!access(walk_path, R_OK) && !access(digest_path, R_OK)) {
      int k = 3; av[0] = argv[0]; av[1] = argv[1]; av[2] = argv[2];
      if (!access(stage_path, R_OK) && !access(passes_path, R_OK)) { av[k++] = stage_path; av[k++] = passes_path; optional = 2; }
      else for (int j = 0; j < 2; j++) if (access(j ? passes_path : stage_path, R_OK)) read_noted(-1, j ? passes_path : stage_path);   /* a start without them stands on their absence */
      av[k++] = walk_path; av[k++] = digest_path;
      for (int i = 3; i < argc; i++) av[k++] = argv[i];   /* region/rest.ck puts a stream after the program's loads and the program last */
      argv = av; argc = k; program_path = argv[2]; }
  }
  text_base = ntext; store_init(); sow(0);
  char entered[PATH_MAX] = "";                              /* the start: the image seed-run opens, or the files before the program */
  int start = numeric_io ? 2 : 3, starts = numeric_io ? 1 : argc > 3 && (!strcmp(cmd, "run") || !strcmp(cmd, "text")) ? argc - 3 : 0;
  int skip = 0, keyed = image_enter(&starts, &argv, start, entered, &skip), warm = keyed > 0 ? keyed : 0;   /* warm: how many of the start's files it stands for */
  if (starts) argc = start + starts;                          /* the start as region/rest.ck spread it */
  if (skip) { for (int i = start; i + skip < argc; i++) argv[i] = argv[i + skip]; argc -= skip; starts -= skip; }   /* the start without its optional first files */
  optional = 0;
  for (uint32_t i = 0; warm && i < nbind + nout; i++) { Binding *b = i < nbind ? &bd[i] : &out[i - nbind]; b->steps = b->under = 0; b->coded = b->uses = b->made = b->seen = b->ran = b->fell = 0; }   /* a run's costs are its own, not its start's */
  if (warm) fb->me.coded = fb->me.timed = 0;
  keyed = keyed >= 0; fb->me.entered = (uint32_t)warm;        /* the region says whether this run entered an image: how many of the start's files it stood for */
  for (int i = 0; i < A_COUNT + S_COUNT; i++) full_at[i] = seen_as(S_FULL, numeric_io ? mki(i) : txt(AREA_NAME[i]));
  if (!warm) sow(1);
  if (numeric_io) return execute_image(argv[2], warm, keyed, argv + start);
  if (argc >= 3 && (!strcmp(cmd, "run") || !strcmp(cmd, "text"))) {
    char saved[PATH_MAX] = ""; reading = 1;               /* a start saves the longest part of it at rest, the part it entered with */
    after_seen = USED(A_CELLS, E(AFTER)) ? held[E(AFTER)] : 0;
    for (int i = 3 + warm; i < argc; i++) { run(i == argc - 1 && program_lead ? program_node(argv[2], program_skip, program_lead) : file_node(argv[i])); if (W->outcome != 'n') { say("not bound: ", argv[i]); show(W->outcome == '0' ? "nothing " : "fault ", W->reason); return 1; } after_join();
      if (W->handeds) { if (W->handed >= fb->me.rested) fb->me.rested = (uint32_t)W->handed + 1; W->handed = 0; W->handeds = 0; }   /* a file of the start is at rest: the handles it gave lie under rested */
      settle(); if (keyed) image_rest(i - 2); }
    snprintf(start_image, sizeof start_image, "%s", warm ? entered : "");   /* what walked is chosen from over a start run from its */
    int again = warm && warm == starts && walked_claim(); fb->me.claimed += (uint32_t)again; int64_t t0 = host.clock(); uint64_t per = 0; if (!(keyed && (warm < starts || again) && walked_choose(&per, starts))) again = 0;   /* files, and over one entered that is due */
    reading = 0; if (keyed && image_save(starts, argv + 3, warm ? entered : 0, saved)) { fb->me.imaged++; snprintf(start_image, sizeof start_image, "%s", saved); }
    walked_cost(again ? (uint64_t)(host.clock() - t0) : 0, per);
    if (!reborn()) { say("not bound: ", "after"); return 1; }
    walked_begin();
    fb->me.started = 1; hand_e = catalogue(HANDS);   /* a call is handed from here on, not in the start */
    if (getenv("CK_LIVE")) live_every = (uint32_t)atoi(getenv("CK_LIVE")); live_floor = live_every ? (H)nn : 0; live_next = next_collection();   /* the start is over, saved or not; a file stepped from here is the program's, and member.started tells it from a start (form/keep.ck) */
    run(program_node(argv[2], program_lead ? program_lead : program_skip, 0)); live_floor = 0; if (USED(A_CELLS, E(LANE))) held[E(LANE)] = 0;   /* the answer line is the bootstrap's: it holds handles of its own, and no bell of the program's is answered in it */
    if (cmd[0] == 't' && W->outcome == 'n' && !nd[W->v].comp) {      /* a leaf answer leaves as its own bytes */
      return send_fd(1, bytes + nd[W->v].off, nd[W->v].n) ? 0 : 2;
    }
    char o = W->outcome; show(o == 'n' ? "node " : o == '0' ? "nothing " : "fault ", o == 'n' ? W->v : W->reason);
    return o == 'f' || cmd[0] == 't';
  }
  put(2, "usage: ck execute IMAGE | run F [B..] | text F [B..]\n");
  return 2;
}
/* A member leaves: the node adopt was given runs once, last, on the walker's thread, whether the run came to its end or the
 * bootstrap ends the process from inside it; the machine then shows the run's own end again. */
static void ending(int sig) {             /* outside a run nothing is half done, and the process ends here; inside one, the walker ends it between two steps */
  if (!pthread_equal(pthread_self(), walker)) { pthread_kill(walker, sig); return; }
  if (!walking) exit(128 + sig); ended = sig;   /* not in the word of an ask: an answer clears that, and one left answered hides it */
}
static void leaving(void) {
  H l = fb->me.leave; Machine m = *W; if (!l || !pthread_equal(pthread_self(), walker)) return;
  fb->me.leave = 0; parting = 1; ntk = ntb = 0; run(l); m.ncode = W->ncode; *W = m;
}
/* The process starts on the host's stack only long enough to move onto the region's. */
typedef struct { int argc; char **argv; int rc; } Start;
static void *on_region(void *p) {
  Start *s = p; walker = pthread_self(); room(A_TEXT, ntext + (1u << 17)); host.guard(crashed, text + ntext, 1u << 17); ntext += 1u << 17;   /* pages the host gives as zero */
  s->rc = command(s->argc, s->argv); finishing = 1;
  walked_over();
  kept_trimmed(); if (!ported) walked_noted(s->argc > 2 ? s->argv[2] : ""); leaving(); W->mode = M_DONE; return NULL;   /* the tally makes nodes: in its lane before a member leaves it */
}
int main(int argc, char **argv) {
  Start s = { argc, argv, 2 }; parent = getppid(); pthread_t t; pthread_attr_t at; char raw[PATH_MAX], real[PATH_MAX];   /* the executable's folder, as */
#ifdef __APPLE__                                                                                   /* the host has it, links followed */
  uint32_t size = sizeof raw; int got = !_NSGetExecutablePath(raw, &size);
#else
  ssize_t size = readlink("/proc/self/exe", raw, sizeof raw - 1); int got = size > 0; if (got) raw[size] = 0;
#endif
  const char *exe = (got || strchr(argv[0], '/')) && realpath(got ? raw : argv[0], real) ? real : argv[0], *slash = strrchr(exe, '/');
  if (slash && (size_t)(slash - exe) + 16 < sizeof home) { snprintf(home, sizeof home, "%.*s", (int)(slash - exe) + 1, exe);
    snprintf(rest_buf, sizeof rest_buf, "%sregion/rest.ck", home); rest_path = access(rest_buf, R_OK) ? 0 : rest_buf; }
  fb_open();
  pthread_attr_init(&at);
#ifdef __CYGWIN__
  if (sparse_base && !VirtualAlloc((uint8_t *)fb + off[A_STACK], cap[A_STACK], MEM_COMMIT, PAGE_READWRITE)) die("cannot commit stack");
#endif
  if (pthread_attr_setstack(&at, (uint8_t *)fb + fb->a[A_STACK].off, fb->a[A_STACK].cap)
      || pthread_create(&t, &at, on_region, &s) || pthread_join(t, NULL)) die("cannot run on the framebuffer's stack");
  return s.rc;
}

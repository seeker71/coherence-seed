# The bootstrap's build. Its lines are counted at each build (graph node 5.9.2): the count is to fall
# as parts leave C for Form, and no fixed number holds work back.
# Nothing here needs more than a C compiler: no part of the old kernel builds or runs this repository.
CC ?= cc
CFLAGS = -std=c99 -O2 -Wall -Wextra -Werror
ifneq (,$(filter MSYS% CYGWIN% MINGW%,$(shell uname -s)))
CFLAGS += -Wno-misleading-indentation -Wno-format-truncation
LDLIBS ?= -fno-use-linker-plugin
# MSYS copies the target by default. The image checks need a real link
# and a temporary directory whose mount preserves Unix permissions.
export MSYS := $(filter-out winsymlinks:%,$(MSYS)) winsymlinks:sys
IMAGE_ROOT = $${TMPDIR:-/tmp}
private_images = setfacl -k "$$d" && chmod 700 "$$d" || exit 1; umask 077;
# Windows charges commit for the page tables of each sparse framebuffer.
endif
ifeq ($(shell uname -s),Linux)
LDLIBS ?= -pthread -ldl -lrt
# gcc warns of three habits clang takes as meant; the first word keeps a clang that does not know their names quiet.
CFLAGS += -Wno-unknown-warning-option -Wno-misleading-indentation -Wno-format-truncation -Wno-unused-value
endif
BOOT = bootstrap/ck.c bootstrap/fb.h
# A recipe under set -e ends at the first command that fails, and when that is x=$(./ck run ...) what the program answered
# is in x and nowhere else. Each recipe that sets -e then sets SAID: where the shell is bash (sh on macOS), the line that
# ended it is said with the target and the status, and for an assignment what the variable holds, up to 800 bytes. It speaks
# only while -e holds. Inherit it in functions. An assignment reports a failed substitution once.
# Use Bash when available on hosts whose default sh lacks the ERR trap.
ifeq ($(origin SHELL),default)
ifeq ($(shell printf %s "$${BASH_VERSION:-}"),)
ifneq ($(wildcard /bin/bash),)
SHELL := /bin/bash
endif
endif
endif
SAID = case "$${BASH_VERSION:-}" in ?*) set -E; trap 'ck_end=$$?; case "$${BASH_SUBSHELL:-0}:$$-" in 0:*e*) printf "%s: ended with %s at: %s\n" "$@" "$$ck_end" "$$BASH_COMMAND" >&2; case "$$BASH_COMMAND" in [A-Za-z_]*=*) ck_var=$${BASH_COMMAND%%=*}; case "$$ck_var" in *[!A-Za-z0-9_]*) ;; *) eval "ck_said=\$${$$ck_var-}"; printf "%s: %s answered: %.800s\n" "$@" "$$ck_var" "$$ck_said" >&2;; esac;; esac;; esac' ERR;; esac;
# What the host reads of its memory, said beside a failure that may follow it: a run is stopped for the host's pressure level
# (bootstrap/ck.c), whatever the program asked; the GPU works in the region's own pages and is not asked apart. Of a run kept under the name in
# host_region the line is what its own region says: the lane's count of growths the host stopped (`make fb`).
HOST_SAID = if [ "$$(uname -s)" = Darwin ]; then printf 'the host says: memory pressure level %s (1 normal, 2 warning, 4 critical), %s free pages, %s%% of memory available\n' "$$(sysctl -n kern.memorystatus_vm_pressure_level)" "$$(sysctl -n vm.page_free_count)" "$$(sysctl -n kern.memorystatus_level)" >&2; fi; [ -z "$${host_region:-}" ] || { echo show $$host_region | $(FB) 2>/dev/null | grep -o 'the host stopped growth.*' | sed 's/^/the run: /' >&2; :; }
LONG = ground/long-recursion.ck
# The run check-live asks: the same recursion, then an addition each 20 ms until the check notes ground.live-done, so it outlives every ask.
HELD = ground/long-held.ck
STORE = ground/region-describes-itself.ck
# Each check removes its own private image folder. MSYS uses the ACL-enabled temporary mount.
# Darwin's mktemp defaults to the user's folder even with TMPDIR set.
# A target's scratch and its private images belong to the run that can stop it.
scratch_file = $$(mktemp "$${TMPDIR:-/tmp}/ck.XXXXXX")
IMAGE_ROOT ?= $${CK_RUN_TMP:-$$PWD}
# The bootstrap locates its own stage by physical path. Use the same paths for explicit starts.
IMAGES = "$$(image_dir=$$(mktemp -d "$(IMAGE_ROOT)/.ck-images.XXXXXX") && CDPATH= cd "$$image_dir" && pwd -P)"
# A running check can remove its private tree while another caller enumerates source.
FIND_NODES = find . \( -path './.*' -o -path ./scratchpad \) -prune -o -name '*.ck'
# A start saves its images in the user's cache unless CK_IMAGES says where, and what make runs shares that folder with every
# checkout and with ./ck run directly. The default keeps 256 MiB for peers and up to 256 MiB for the largest image.
# CK_IMAGES_BYTES sets a total instead. Both policies trim least recently used images against a sixteenth of free disk.
# A check that must start cold makes a folder of its own ($(IMAGES)).
# Builds inherit the caller's scheduling class. On Darwin, CK_APPLICATION=1 requests interactive priority for a booted walker.
# A run with no image of its start compiles the walker's leaves and the digest again before it walks, about a second of a core, and saves
# the start at rest. The full run makes that image once, in $(START_IMAGES), where it stays until the compiler or the seed changes, and
# names the folder in CK_START_IMAGES; a target that makes an image folder of its own begins it with them. $(call begun,FOLDER) does
# that, and nothing when no folder is named, so a target run by itself starts cold as before.
START_IMAGES := $(CURDIR)/.ck-start-images
STAGE_IMAGES := $(CURDIR)/.ck-stage-images
# A target begins its folder with the stage's image and the kept code beside the start's when Form's estimator says emit:
# shape from keep.ck, heat from walked steps, from the steps the stage saved or from uses code answered, whichever is more
# (form/estimate.ck estim.stage; a run begun in the stage walks little, and is begun there again while that is much fewer
# than the target walked begun plain, or its code answers much). A start that is not entered from an image pays the stage's
# reading and the kept code's checks, which a cool or shapeless run does not earn back. The run leaves what it walked beside
# its verdict (w.TARGET.KEY.LINES: steps, 1 when keep.ck was read, uses by code, the steps of the last run begun plain), so
# the first run on a machine begins with the start's alone and the next asks estim.stage of those rows.
# STAGE_DECIDE steps keep coded plain → emit when the Form estimator agrees (else walk). Prints the node answer; grep for emit.
STAGE_DECIDE = printf '(seq (note "stage.steps" %s) (note "stage.keep" %s) (note "stage.coded" %s) (note "stage.plain" %s))' $(1) $(2) $(3) $(4) | ./ck text lens/to-nodes.ck lens/all.ck | CK_NO_BOOT=1 ./ck run ground/stage-decide.ck /dev/stdin
begun = { [ -z "$${CK_START_IMAGES:-}" ] || cp -Rp "$$CK_START_IMAGES/." $(1)/; }

all: ck seed-run

ck: $(BOOT)
	@echo "bootstrap: $$(cat $(BOOT) | wc -l | tr -d ' ') lines of C" >&2
	$(CC) $(CFLAGS) -o ck bootstrap/ck.c $(LDLIBS)

# The numeric port is the bootstrap called with an image alone (`ck IMAGE`, as `ck execute IMAGE` with its start keyed apart):
# seed-run is the same executable under the port's name, a file of its own that can be copied without ck beside it.
seed-run: ck
	cp -f ck $@

# GCC keys the counters by the output name. Keep both passes beside the seed
# and install only after the trained executable repeats the comparison.
.PHONY: profile
profile:
	@set -eu; p=.ck-profile.$$$$; trap 'rm -f "$$p" "$$p.exe" "$$p-ck.gcda" "$$p.exe-ck.gcda"' EXIT; \
	  for pass in generate use; do \
	    $(CC) $(CFLAGS) -fprofile-$$pass -fno-profile-values -o "$$p" bootstrap/ck.c $(LDLIBS); \
	    got=$$(./"$$p" run ground/lens-round-trip.ck); \
	    test "$$got" = 'node (#16)' || { echo "profile: $$pass returned $$got" >&2; exit 1; }; \
	  done; cp -f "$$p" ck; cp -f ck seed-run

# The observer is a program in Form, tools/fb.ck: a second process that lists the bootstrap's processes, shows one frame of a
# region (or one node of it), lists what a run cost, records frames as page differences, replays a recording and drops a region.
# It reads what to do as words: $(call fb,show NAME) in a recipe, make -s fb DO='show NAME' by hand. It runs apart from the
# caller's region, substrate and image folder, so a recipe that names its own never makes it one of theirs, and each call
# enters one saved start.
FB = env -u CK_FB -u CK_SHARE -u CK_IMAGES -u CK_DIGESTS ./ck text tools/fb.ck region/all.ck
fb = $(if $(filter drop,$(firstword $(1))),{ $(call declined,$(wordlist 2,$(words $(1)),$(1))) echo $(1) | $(FB); },echo $(1) | $(FB))
# Before a region is dropped, what its code declined is kept for the run that watches the flows, when one does: flows_run
# names a folder in CK_DECLINES, and each region leaves there the rows of saved("declined"), its recipe, kind and reason
# with how many calls (nums/queries.ck), in a file named by the region's name without its digits.
declined = { [ -z "$${CK_DECLINES:-}" ] || { ck_declined=$$(printf "region(\"%s\") saved(\"declined\")\n" $(1) | ./ck text nums/ask.ck 2> /dev/null) && [ -n "$$ck_declined" ] && printf "%s\n" "$$ck_declined" >> "$$CK_DECLINES/$$(printf %s $(1) | tr -d 0-9 | tr / :)"; } || :; };
# The numeric projection needs no compiler image. Keep the observer outside the measured substrate.
tallies = echo tallies $(1) | CK_NO_BOOT=1 $(FB)
fb: ck
	@echo "$${DO:?what the observer does: list, show NAME|PID [H|reason|refusals|waited], account [NAME], tallies NAME|PID FIELD..., cost NAME|PID, record NAME|PID FILE [MS], play FILE [N [H]] or drop NAME}" | $(FB)

# The claim graph's checker is a program in Form, tools/kg.ck, over the graph's text: make kg checks graph/ against the rules
# of hub 8 and exits 1 when one is broken; DO names what else it does (index, brief, disputed, 'link N', release) and GRAPH
# another folder. The portable graph reader takes the folder's entries in host order.
kg: ck
	@{ printf '%s\n%s\n' "$${DO:-check}" "$${GRAPH:-graph}"; ls -f "$${GRAPH:-graph}" 2> /dev/null; } | ./ck text tools/kg.ck

# Coherence Network's graph routes and the Form playground, at NETWORK_PORT (spec/network.md names the settings).
.PHONY: network
network: ck
	@./ck run network/serve.ck

# Node files are stored as records (spec/node-encoding.md, section 8); git shows them through the lens, and meets two changes
# of the lexicon by its words (merge-nodes), so a rebase keeps the new rows from each side. Run once per clone.
views: ck
	git config diff.ck.textconv "sh -c './ck text lens/to-words.ck lens/all.ck < \"\$$0\"'"
	git config merge.words.name "the lexicon met by its words (lens/merge-words.ck)"
	git config merge.words.driver "make -s merge-nodes BASE=%O OURS=%A THEIRS=%B"

# bootstrap/fb.h is made from nodes: the catalogue's words and the layout of the region's records. So is
# region/places.ck, the places of the head that machine code reads, as numbers, so code made from it holds no words.
# Each program answers its records, written by bin.write, and 'ck text' writes them: no print is read back.
PLACES = printf '(seq (step (read (file "form/nodes.ck"))) (step (read (file "region/layout.ck"))) (bin.write (fb.places)))' | ./ck text lens/to-nodes.ck lens/all.ck | ./ck text /dev/stdin
# form/print.ck, the printer of the answer line, is made by form/printer.ck: the walked printer and, beside it, the leaf
# the emitter compiles of the printer for AArch64 and the leaf x64.floor writes for x86-64, each run where the layout
# version is the one it was made for.
PRINTER = printf '(seq (step (read (file "form/nodes.ck"))) (bin.write (step (read (file "form/printer.ck")))))' | ./ck text lens/to-nodes.ck lens/all.ck | ./ck text /dev/stdin
# ice/port.ck, the numeric port, is made by form/port.ck: the recipe that reads a request and writes a reply, and beside it the
# leaves the emitter made for the reads, the writes and the call of the bootstrap's reply, for AArch64.
PORT = printf '(seq (step (read (file "form/nodes.ck"))) (bin.write (step (read (file "form/port.ck")))))' | ./ck text lens/to-nodes.ck lens/all.ck | CK_MEMORY_BYTES=2147483648 ./ck text /dev/stdin
# ice/ledger.ck, the leaf that reads and writes the walked ledger, is made by form/ledger.ck from form/walked-ledger.ck: the emitter compiles
# it for AArch64 with the doors open, flock, lseek, read, write and close (form/doors.ck) and raw loads and stores (fb.memory-area). A process
# reads it when it asks the ledger whether its start is due, as every run that enters a start does.
LEDGER = printf '(seq (step (read (file "form/nodes.ck"))) (bin.write (step (read (file "form/ledger.ck")))))' | ./ck text lens/to-nodes.ck lens/all.ck | ./ck text /dev/stdin
# ice/remake.ck, the leaf that makes a start's nodes again in a substrate's lane, is made by share/remake-leaf.ck from share/remake.ck: the emitter
# compiles it for AArch64 over raw loads, stores and swaps (fb.memory-area) at the places region/layout.ck gives. It asks the bootstrap nothing. A
# process holds it in the cell of `substrate` when it loads share/load.ck, and the door adopt calls it there.
REMAKE = printf '(seq (step (read (file "form/nodes.ck"))) (bin.write (step (read (file "share/remake-leaf.ck")))))' | ./ck text lens/to-nodes.ck lens/all.ck | ./ck text /dev/stdin
# ice/remake-x86.ck is the same leaf for x86_64, written by share/remake-leaf-x86.ck through nums/floor-x86.ck; share/load.ck holds it on amd64-sysv.
REMAKE_X86 = printf '(seq (step (read (file "form/nodes.ck"))) (bin.write (step (read (file "share/remake-leaf-x86.ck")))))' | ./ck text lens/to-nodes.ck lens/all.ck | ./ck text /dev/stdin
# ice/tally.ck, the leaf that adds a row of a process that ends to the area `tallies` of a region named by CK_WALKED, is made by form/tally.ck from
# the same form/walked-ledger.ck, with shm_open, mmap, getrusage and getpgrp beside the doors above. A process reads it only when CK_WALKED is set.
TALLY = printf '(seq (step (read (file "form/nodes.ck"))) (bin.write (step (read (file "form/tally.ck")))))' | ./ck text lens/to-nodes.ck lens/all.ck | ./ck text /dev/stdin
# form/stage.aarch64.ck is a start that, on AArch64, reads the writer, writes base.floor with itself, notes the leaf as base.stage
# and gives back the rest: what it read, bound and made. form/base.aarch64.ck attaches the leaf when a program reads it. Its image is kept
# by the content of what it read, so the leaf is written once per machine for each writer and entered after; elsewhere it
# writes nothing and base.floor walks. The seed is built through it; a writer changed on purpose, as the checks plant, is built
# without it. STAGE_FIXED answers whether that leaf writes itself. A start through the stage keeps its image in the shared folder
# whatever CK_IMAGES names, as make header does, so a target of the full run, whose folder is its own, enters the leaf the
# machine wrote for that writer and does not write it again (5 s of a core).
# A stage folder, the stage's leaves and the passes made in empty image and compiler folders, is made under STAGE_BYTES: check-header
# makes one under that bound, with the machine stack of the full run, which is charged with it, and builds the seed through it.
ifeq ($(shell uname -m),x86_64)
# The x64 baseline compiles return and restore directly. Run the optimizing
# walker and digest under those leaves and compare their code to a cold build.
STAGE = form/plain.ck
STAGE_PRELUDE = $(CURDIR)/$(STAGE)
STAGE_WARM = $(STAGE_PRELUDE) $(CURDIR)/form/walk.ck $(CURDIR)/form/digest.ck
STAGE_QUERY = (let abi (join code (tuple (host-target))) (tuple ((blueprint (held frame)) = abi) ((blueprint (held choice-point)) = abi)))
else
STAGE = form/stage.aarch64.ck
STAGE_PRELUDE = $(CURDIR)/$(STAGE) $(CURDIR)/form/passes.aarch64.ck
STAGE_WARM = $(STAGE_PRELUDE)
# Exercise a writer chosen through its instruction row. A correct answer through
# fallback alone would hide a missing value entry in the staged compiler.
STAGE_QUERY = (seq (step (read (file "region/all.ck"))) (let \
  op0 (form.op form.k-const 0 65536 0 0 0 0) wanted (form.num 1 65536) \
  ran (fb.cost-of form.words "ran") fell (fb.cost-of form.words "fell") \
  got (form.words op0 1 0 0 0 no -1) \
  (if (got = wanted) (if (ran < (fb.cost-of form.words "ran")) (if ((fb.cost-of form.words "fell") = fell) (0 < (count (held form.passes))) no) no) no)))
endif
STAGE_BYTES := 134217728
# Each host reads only its own keyed walker and digest leaves. Build from a private
# cold start, ignoring repository leaves and forbidding a saved image. On Darwin
# the same bootstrap can produce and check both files when both CPUs run here.
start_cpus = case "$$(uname -s)" in Darwin) cpus="arm64 x86_64";; *) cpus="$$(uname -m)";; esac
start_runner = runner=./ck; case "$$cpu" in arm64|aarch64) ice=ice/start.ck; cipher_ice=ice/cipher.ck;; x86_64|amd64) ice=ice/start-x86.ck; cipher_ice=ice/cipher-x86.ck;; *) continue;; esac; if [ "$$(uname -s)" = Darwin ]; then if ! arch -$$cpu /usr/bin/true 2>/dev/null; then continue; fi; $(darwin_test_runner); fi
PACK_ICE = cat "$$d"/digests-code/*-start > "$$d/leaves" && \
  printf '(seq (step (read (file "form/nodes.ck"))) (step (read (file "lens/all.ck"))) (nums.load-search (read (file "form/start-keep.ck")) (child (bound nums.search-function) 1 binding)) (bin.write (all (start.archive (file "%s") 0))))' "$$d/leaves" | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/run" && ./ck text "$$d/run"
START_ICE = ( d=$(scratch_dir) || exit 1; trap 'rm -rf "$$d"' EXIT; mkdir -m 700 "$$d/digests" "$$d/digests-code" "$$d/images" && mkdir -m 500 "$$d/images/coherence-seed-images" && printf x > "$$d/digests-code/ice-off" && \
  env -u CK_FB -u CK_SHARE -u CK_NO_BOOT CK_DIGESTS="$$d/digests" CK_IMAGES="$$d/images" "$$runner" run ground/add.ck > /dev/null && \
  $(PACK_ICE) )
# The service uses the same archive format as the walker. Rebuild it without
# consulting its own archive or requiring CPU support to execute the emitted code.
CIPHER_ICE = ( d=$(scratch_dir) || exit 1; trap 'rm -rf "$$d"' EXIT; mkdir -m 700 "$$d/digests" "$$d/digests-code" "$$d/images" && \
  result=$$(env -u CK_FB -u CK_SHARE -u CK_NO_BOOT CK_DIGESTS="$$d/digests" CK_IMAGES="$$d/images" "$$runner" run ice/ciphers.ck </dev/null) && \
  { test "$$result" = 'node \#33' || { echo "cipher archive: $$result" >&2; exit 1; }; } && $(PACK_ICE) )

.PHONY: cipher-ice
cipher-ice: ck
	@set -eu; work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; $(start_cpus); \
	  for cpu in $$cpus; do $(start_runner); $(CIPHER_ICE) > "$$work/cipher.ck"; mv "$$work/cipher.ck" "$$cipher_ice"; done
STAGED = env -u CK_IMAGES ./ck text
# Fold unsigned constants even with NUMS installed. Its binding of ult must leave the compiler at its fixed point.
STAGE_FIXED = printf '(seq (step (read (file "form/ult.ck"))) (step (read (file "form/nodes.ck"))) (step (read (file "region/layout.ck"))) (step (read (file "form/baseline.aarch64.ck"))) (step (read (file "form/base.aarch64.ck"))) (let held-leaf (held base.stage) (if held-leaf (let written (first (child held-leaf (range 0 (count held-leaf)))) (if (leaf written) "it has no code for base.floor" (let again (outcome (native written (base.staged))) (if (again = (tuple "node" held-leaf)) "fixed point" ((child again 0) = "fault") "it faults" "moved")))) "walked")))' | ./ck text lens/to-nodes.ck lens/all.ck | $(STAGED) /dev/stdin $(STAGE)
# The leaves the seed holds quote their constants by node, counted in the seed loaded when they were made: a seed that
# moved is the one they are made on again, until it stands.
# make runs a recipe line that names MAKE even in a dry run (-n), and in one no seed was copied aside: the line that asks
# for header again names it through HEADER_AGAIN, so a dry run prints it and ends.
HEADER_AGAIN = $(MAKE)
header: ck
	cp ice/seed.ck .ck-seed-was
	./ck text form/template-bindings.ck > .ck-templates && mv .ck-templates nums/templates.ck
	./ck text region/header.ck > .ck-header && mv .ck-header bootstrap/fb.h
	$(PLACES) > .ck-places && mv .ck-places region/places.ck
	$(PRINTER) > .ck-print && mv .ck-print form/print.ck
	$(LEDGER) > .ck-ledger && mv .ck-ledger ice/ledger.ck
	$(REMAKE) > .ck-remake && mv .ck-remake ice/remake.ck
	$(REMAKE_X86) > .ck-remake-x86 && mv .ck-remake-x86 ice/remake-x86.ck
	$(TALLY) > .ck-tally && mv .ck-tally ice/tally.ck
	$(STAGED) form/seed.ck $(STAGE) > .ck-seed && mv .ck-seed ice/seed.ck
	@$(HEADER_AGAIN) --no-print-directory ck
	$(PORT) > .ck-port && mv .ck-port ice/port.ck
	@set -eu; work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; $(start_cpus); \
	  for cpu in $$cpus; do $(start_runner); $(START_ICE) > "$$work/start.ck"; mv "$$work/start.ck" "$$ice"; done
	@set -e; next=cipher-ice; \
	  if ! cmp -s .ck-seed-was ice/seed.ck; then echo "header: the seed moved; its leaves are made again on it"; next=header; fi; \
	  rm -f .ck-seed-was; $(HEADER_AGAIN) --no-print-directory "$$next"

# nums/kinds.ck is what nums/kind-check.ck infers from the component packages of the tree (spec/kinds.md): the packages it
# was asked over, the kind rows, the conflicts, every field that has no proof with its reason, and the fields of each
# package by reason. It is an answer and not a stored file: git does not hold it, and it is made again when a node file
# is newer than it, by the targets that read it (those that write a package in a language or check the kinds); `make kinds`
# asks for it by name. Its scope is asked too: every component package among the node files under the tree, but those
# under a prefix that a row of nums/scope.ck sets apart, each with its reason. The solver reads every stored node file of
# the tree as the callers (KIND_FILES, ground/checks/packages.mk), and nothing else: ck and the node files are all it reads.
# So the answer is kept in the user's cache under the digest of ck and of every node file but itself (KINDS_KEY, beside
# KIND_FILES), one file a version beside the others, shared by every checkout: a branch switched to and back, or a second checkout at the same
# content, copies it (0.1 s) where the solver takes 4 s of a core. A kept answer is marked when used, and the folder is held to
# $(KINDS_KEPT_BYTES) bytes by taking away those used longest ago; the packages check asks the solver again and holds that
# nums/kinds.ck is its answer, and that the key moves with a node file and with ck.
KINDS := nums/kinds.ck
kinds: $(KINDS)
.PHONY: profile-kinds
profile-kinds: ck
	@set -eu; work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; ulimit -s 65520; \
	  $(KIND_FILES) >"$$work/files"; \
	  printf 'rounds\n%s/files\n' "$$work" | CK_MEMORY_BYTES=1073741824 ./ck text nums/kind-check.ck

$(KINDS): ck $(filter-out ./nums/kinds.ck,$(shell $(FIND_NODES) -print))
	@set -eu; $(SAID) ulimit -s 65520; export CK_MEMORY_BYTES=1073741824; \
	  work=$$(mktemp -d .ck-kinds.XXXXXXXX); trap 'rm -rf "$$work"' EXIT; \
	  mkdir -p "$(KINDS_KEPT)"; \
	  while :; do \
	    kept="$(KINDS_KEPT)/$$($(KINDS_KEY))"; solved=no; \
	    if cp "$$kept" "$$work/answer" 2>/dev/null && [ -s "$$work/answer" ]; then touch -c "$$kept"; else \
	      $(KIND_FILES) >"$$work/files"; \
	      printf 'write\n%s/files\n' "$$work" | ./ck text nums/kind-check.ck >"$$work/answer"; solved=yes; \
	    fi; \
	    if [ "$$kept" = "$(KINDS_KEPT)/$$($(KINDS_KEY))" ]; then break; fi; \
	    echo "kinds: inputs changed while resolving, discarding the unpublished answer" >&2; \
	  done; \
	  if [ "$$solved" = yes ]; then \
	  cp "$$work/answer" "$$kept.$$$$" && mv "$$kept.$$$$" "$$kept"; \
	  LC_ALL=C ls -lnt "$(KINDS_KEPT)" | awk -v cap=$(KINDS_KEPT_BYTES) 'length($$NF)==64 && $$NF ~ /^[0-9a-f]+$$/ { bytes+=$$5; if (bytes>cap) print $$NF }' | \
	    while IFS= read -r f; do rm -f "$(KINDS_KEPT)/$$f"; done; fi; \
	  mv "$$work/answer" "$@"

# Classes and typed tables for a database (spec/types.md). FROM names the setting of the environment that holds
# its URL or the path of a SQLite file; what the setting holds is not printed.
.PHONY: types types-check
types: ck
	@[ -n "$$FROM" ] && [ -n "$$NAME" ] && [ -n "$$INTO" ] || { echo "make types FROM=<setting> NAME=<name> INTO=<file> [WITH=<table>,... or '*'] [NAMED=<table>=<word>,<table.column>=<word>,...] [KEPT=<table.column>=<seconds, milliseconds, microseconds or days>,...]"; exit 1; }
	@printf 'do make\nfrom %s\nname %s\ninto %s\nwith %s\nnamed %s\nkept %s\n' "$$FROM" "$$NAME" "$$INTO" "$$WITH" "$$NAMED" "$$KEPT" | ./ck text data/make-types.ck
types-check: ck
	@[ -n "$$FROM" ] && [ -n "$$FILE" ] || { echo "make types-check FROM=<setting> FILE=<file that make types wrote>"; exit 1; }
	@printf 'do check\nfrom %s\ninto %s\n' "$$FROM" "$$FILE" | ./ck text data/make-types.ck

# The lexicon and the stored files are kept by programs in Form; what Form cannot do yet is a line here, never a script.
# make mint NAMES="a.b c.d" gives each name lens/words.ck lacks the number its spelling derives, the first six bytes of its id
# added to 2^48. The source keeps that number across edits and renames.
# If another word holds the number, mint refuses the collision.
# It takes away the second row of a word written twice; with no names it only takes those away.
# Check new spellings against local names before publishing the lexicon.
# The zero byte separates requested names from the tracked node paths.
mint: ck
	@set -eu; work=$$(mktemp -d "$$PWD/.ck-mint.XXXXXX"); trap 'rm -rf "$$work"' EXIT; \
	  printf 'lens/words.ck\n%s\000' "$(NAMES)" > "$$work/input"; git ls-files '*.ck' >> "$$work/input"; \
	  ./ck text lens/mint.ck < "$$work/input" > "$$work/next" || { sed 's/^fault //' "$$work/next" | ./ck text lens/show-canonical.ck lens/all.ck; exit 1; }; \
	  mv "$$work/next" lens/words.ck

# The definition closure used to reconstruct the binding environment.
SETTLED = translation/json.ck nums/slots.ck nums/antt.ck nums/core-terms.ck nums/evidence.ck form/verified-wadd.ck \
  form/async.ck form/batches.ck form/built.ck form/compile.aarch64.ck form/compile.ck form/decode.ck form/digest.aarch64.ck \
  form/heat.ck form/hot.ck form/interchange.ck form/lean.ck form/matvec.aarch64.ck form/opt.ck form/read.ck form/sha256.ck \
  form/store.ck form/walked-layout.ck form/walked-ledger.ck form/word-binary.ck ice/ice.ck region/asking.ck region/header.ck region/index.ck \
  region/profiling.ck region/region.ck region/rest.ck \
  circle/local.ck circle/peers.ck continuation/local.ck host/metrics.ck host/thread.ck host/wait-kqueue.ck \
  learning/assessment.ck learning/authority.ck learning/intent-dual.ck learning/intent-lex.ck \
  learning/intent-network.ck learning/intent-program.ck learning/intent-rules.ck learning/network.ck \
  learning/rank-network.ck mesh/broker.ck mesh/evidence-port.ck mesh/port.ck mesh/witness.ck model/computed.ck \
  model/step.ck nums/block.ck nums/bml-reader.ck nums/catalogue.ck nums/coordinate.ck nums/f32.ck nums/float.ck \
  nums/genetics.ck nums/kind-infer.ck nums/kind-observe.ck nums/lenses.ck nums/link.ck nums/magnitude.ck \
  nums/numbers.ck nums/objects.ck nums/port.ck nums/quantized.ck nums/plan-reports.ck nums/revisions.ck nums/run.ck nums/history.ck nums/checkpoint.ck nums/render.ck nums/rows-read.ck nums/scalar-x86.ck objects/objects.ck \
  participant/enrollment.ck participant/local.ck participant/signing-key.ck provider/broker.ck \
  recovery/local.ck resident/port.ck share/account.ck share/choice.ck share/remake.ck share/wait-events.ck \
  tone/lines.ck tone/prose.ck tone/relational.ck translation/assist-form.ck translation/base64.ck \
  translation/gguf-local.ck translation/http.ck translation/live.ck translation/local.ck \
  translation/mlx-local.ck translation/receipt-rx.ck translation/route.ck translation/sanskrit-local.ck \
  translation/sanskrit-scan-local.ck translation/sanskrit-turn-local.ck translation/semantic-reader-local.ck \
  translation/turn-judge.ck translation/unicode-classes.ck translation/wire.ck value/local.ck voice/local.ck \
  world/local.ck \
  form/base.aarch64.ck form/baseline.aarch64.ck form/content-name.ck form/directory.ck form/digest-recipes.ck form/doors.ck form/keep.ck form/reach.ck \
  form/nodes.ck form/once.ck form/operations.ck form/spread.ck form/walk-eval.ck form/walk-recipes.ck lens/lens.ck lens/rows.ck \
  nums/access.ck nums/search.ck nums/templates.ck region/layout.ck region/places.ck \
  host/matvec.ck host/matvec-choose.ck host/metal-all.ck host/metal-batch.ck host/metal-bind.ck host/metal.ck \
  provider/resume.ck region/warm.ck share/inbox.ck tone/relational-axes.ck tone/relational-say.ck \
  tone/relational-scores.ck
PACKAGES ?= $(SETTLED)
# Write a complete numeric binding snapshot atomically. The words are only a view.
settle: ck
	@set -eu; $(SAID) work=$$(mktemp -d "$$PWD/.ck-settle.XXXXXX"); trap 'rm -rf "$$work"' EXIT; \
	  printf '%s\n' $(SETTLED) $(PACKAGES) | awk '!seen[$$0]++' > "$$work/asked"; \
	  CK_MEMORY_BYTES=2147483648 ./ck text lens/derive.ck < "$$work/asked" > "$$work/bindings" || { head -c 300 "$$work/bindings"; exit 1; }; \
	  numbered=$$(./ck text lens/binding-rows.ck < "$$work/bindings"); $(BINDINGS_VALID); $(WORDS_DERIVE); \
	  mv "$$work/bindings" .ck-bindings; \
	  echo "settle: $$(printf '%s\n' "$$numbered" | wc -l | tr -d ' ') stable definitions in .ck-bindings"

binding-rows: settle
	@./ck text lens/binding-rows.ck < .ck-bindings

.PHONY: binding-rows binding-delta identity-replay settle
.PHONY: identity-restart
identity-restart: ck
	@set -eu; work=$(scratch_dir); writer=; reader=; \
	  trap 'for pid in $$writer $$reader; do kill "$$pid" 2>/dev/null || :; done; rm -rf "$$work"' EXIT; \
	  export CK_NO_BOOT=1 CK_IMAGES=; owner="$$work/owner"; mkdir -m 700 "$$owner"; checkpoint="$$owner/HEAD"; \
	  program() { printf '(seq (step (read (file "nums/%s.ck"))) (let directory "%s" %s))' "$${2:-checkpoint}" "$$owner" "$$1" | ./ck text lens/to-nodes.ck lens/all.ck; }; \
	  program '(fault e.image)' > "$$work/fault"; if ./ck run "$$work/fault" > "$$work/expected"; then exit 1; fi; \
	  program '(nums.initialize-search directory)' history > "$$work/init"; \
	  program '(seq (nums.resume-search (read (file "/dev/stdin"))) (jit.word-bits))' > "$$work/read"; \
	  program '(seq (hold (quote (nums.search-op r.literal)) {tree layout | (fault "lowered before approval")}) (nums.resume-search (read (file "/dev/stdin"))))' > "$$work/watch"; \
	  program '(nums.history-path directory (nums.history-head directory))' > "$$work/path"; \
	  receipt="$$work/accepted"; \
	  request() { printf '(list "%s" (list no %s) %s %s)' "$$owner" "$$1" "$$2" "$${2:+\"$$receipt\"}" | ./ck text lens/to-nodes.ck lens/all.ck; }; \
	  reject() { if ./ck run "$$1" > "$$work/refusal"; then echo "unexpected acceptance of $$1"; exit 1; fi; grep -q '^fault ' "$$work/refusal"; }; \
	  publish() { ./ck run ground/nums-publish.ck < "$$work/$$1"; }; \
	  stale() { reject ground/nums-publish.ck < "$$work/$$1"; cmp "$$work/expected" "$$work/refusal"; }; \
	  request '' yes > "$$work/base"; \
	  for side in 31 32; do expr="(r.function (b.function int) (list) (r.block (r.return (r.plus (r.literal $$side) $$((64-side))))))"; \
	    (owner="$$work/branch"; receipt="$$work/branch-receipt"; request "$$expr" yes) > "$$work/branch.$$side"; \
	    request "$$expr" "" > "$$work/slot.$$side"; \
	    request "$$expr" yes > "$$work/$$side"; request "$$expr no" yes > "$$work/undo.$$side"; done; \
	  request '(r.function (b.function int) (list) (r.block (r.return 32)))' no > "$$work/wrong"; \
	  program '(let fd (form.open-directory directory) locked (host "flock" fd 6) (seq (host "close" fd) (if (locked = 0) (fault e.image) yes)))' history > "$$work/busy"; \
	  sh -c 'mkfifo "$$1.$$$$.part"; exec ./ck run "$$2"' init "$$checkpoint.init" "$$work/init" > "$$work/init-output" 2>&1 & writer=$$!; \
	  part="$$checkpoint.init.$$writer.part"; spins=0; \
	  until [ -p "$$part" ] && ./ck run "$$work/busy" > "$$work/lock"; do kill -0 "$$writer"; spins=$$((spins+1)); test "$$spins" -lt 1000; sleep .02; done; \
	  kill -KILL "$$writer"; wait "$$writer" 2>/dev/null && exit 1; writer=; rm "$$part"; test ! -e "$$checkpoint"; \
	  : > "$$checkpoint"; reject "$$work/init"; test -f "$$checkpoint" && test ! -s "$$checkpoint" || exit 1; rm "$$checkpoint"; \
	  mkdir -p "$$work/empty/ice" "$$work/empty/form" "$$work/empty/nums"; cp ck "$$work/empty/"; \
	  cp ice/seed.ck "$$work/empty/ice/"; cp form/nodes.ck form/directory.ck form/print.ck "$$work/empty/form/"; cp nums/history.ck "$$work/empty/nums/"; \
	  printf 'partial' > "$$checkpoint.init"; (cd "$$work/empty" && ./ck run ../init) > "$$work/genesis"; \
	  ln "$$checkpoint" "$$checkpoint.init"; cp "$$checkpoint" "$$work/initial"; reject "$$work/init"; cmp "$$checkpoint" "$$work/initial"; \
	  test ! -e "$$checkpoint.init"; \
	  printf '(list "%s" no)' "$$owner" | ./ck text lens/to-nodes.ck lens/all.ck > "$$receipt"; reject "$$work/read" < "$$receipt"; \
	  publish base > "$$work/key"; cp "$$checkpoint" "$$work/good"; original=$$(./ck text "$$work/path"); \
	  reject "$$work/init"; stale wrong; \
	  staging=$$(./ck text ground/nums-publish.ck < "$$work/slot.31"); \
	  sh -c 'mkfifo "$$1.$$$$.part"; exec ./ck run ground/nums-publish.ck < "$$2"' write "$$staging" "$$work/31" > "$$work/output" 2>&1 & writer=$$!; \
	  part="$$staging.$$writer.part"; spins=0; \
	  until [ -p "$$part" ]; do kill -0 "$$writer"; spins=$$((spins+1)); test "$$spins" -lt 1000; sleep .02; done; \
	  exec 3<>"$$part"; dd bs=64 count=1 <&3 > "$$work/prefix" 2>/dev/null & reader=$$!; \
	  until [ -s "$$work/prefix" ]; do kill -0 "$$writer"; spins=$$((spins+1)); test "$$spins" -lt 3000; sleep .02; done; \
	  wait "$$reader"; reader=; kill -KILL "$$writer"; wait "$$writer" 2>/dev/null && exit 1; writer=; exec 3>&-; rm "$$part"; \
	  cmp "$$checkpoint" "$$work/good"; \
	  expect_restart() { label=$$1; want=$$2; shift 2; status=0; got=$$("$$@" < "$$receipt") || status=$$?; \
	    if [ "$$status" -ne 0 ] || [ "$$got" != "$$want" ]; then \
	      printf 'identity-restart %s with %s exited %s, expected %s, received <%s>\n' "$$label" "$$runner" "$$status" "$$want" "$$got" >&2; exit 1; fi; }; \
	  restored() { expect_restart restore 'node [#4 40]' "$$runner" run "$$work/read"; }; \
	  runner=./ck; restored; \
	  mkdir "$$work/cold"; git ls-files '*.ck' | grep -v -x 'nums/compile.ck' > "$$work/nodes"; \
	  tar -cf "$$work/tree.tar" -T "$$work/nodes"; tar -xf "$$work/tree.tar" -C "$$work/cold"; \
	  cold() { cp "$$runner" "$$work/cold/next"; mv "$$work/cold/next" "$$work/cold/ck"; \
	    (region=/ck.cold.$$$$; trap '$(call fb,drop '$$region') >/dev/null 2>&1 || :' EXIT; \
	      (cd "$$work/cold"; test ! -e nums/compile.ck; export CK_FB=$$region; expect_restart cold 'node (#16 [#4 40] [#4 2a])' ./ck run ground/nums-cold.ck); \
	      printf 'region("%s") cell("restart native") {.who, .where .edition, .when .ordinal, .how .selection .head-id, .what .value, .why .agreement}\n' "$$region" | ./ck text nums/ask.ck >"$$work/native"; \
	      printf 'jit.word-bits\t[bytes %s]\t%s\t[bytes %s]\t64\tyes\n' "$${1##*/}" "$$2" "$${1##*/}" | cmp - "$$work/native"; \
	      printf 'region("%s") cell("restart alignment") {.who, .how .arguments, .what .value, .why .expected, .why .agreement}\n' "$$region" | ./ck text nums/ask.ck >"$$work/alignment"; \
	      printf 'jit.align\t(list 33 8)\t40\t41\tno\n' | cmp - "$$work/alignment"; \
	      if test "$$1" = "$$current"; then \
	        printf 'region("%s") cell("restart native") .how .selection .replay inspect-plan {.when .step, .how .begin, .who, .how .operands, .why .basis blueprint, .how .emitted}\n' "$$region" | ./ck text nums/ask.ck | cmp - "$$work/replay"; \
	      fi); }; \
	  observed() { expect_restart history "node (#16 $$1 [#4 40])" "$$runner" run ground/nums-restart.ck; }; \
	  cp -R "$$owner" "$$work/prior"; cp "$$receipt" "$$work/prior-receipt"; \
	  publish 31 > "$$work/out.31" & one=$$!; publish 32 > "$$work/out.32" & two=$$!; \
	  if wait $$one; then winner=31; loser=32; ! wait $$two || exit 1; else winner=32; loser=31; wait $$two; fi; \
	  cmp "$$work/expected" "$$work/out.$$loser"; stale "$$loser"; stale base; restored; \
	  current=$$(./ck text "$$work/path"); test "$$current" != "$$original"; \
	  test "$$current" = "$$(./ck text ground/nums-publish.ck < "$$work/slot.$$winner")"; \
	  lineage() { printf '"%s" inspect-history("%s") [.where .position # = 1] {.when .ordinal, .when .parent, .when .revision, .what .content}\n' "$$1" "$${1##*/}" | ./ck text nums/ask.ck; }; \
	  lineage "$$current" > "$$work/chain"; \
	  (region=/ck.plan.$$$$; trap '$(call fb,drop '$$region') >/dev/null 2>&1 || :' EXIT; \
	    export CK_FB=$$region; observed '#33'; unset CK_FB; \
	    printf 'region("%s") cell("restart plan") inspect-plan {.when .step, .how .begin, .who, .how .operands, .why .basis blueprint, .how .emitted}\n' "$$region" | ./ck text nums/ask.ck >"$$work/replay"; \
	    printf '0\t0\t(nums.search-op r.literal)\t(list)\tb.missing\t%s\n1\t1\t(nums.search-op r.plus wadd)\t(list %s %s)\tnums.nat-rule\t64\n2\t0\t(nums.search-op r.plus)\t(list)\tb.missing\t64\n3\t0\tnums.search-plan\t(list)\tb.missing\t{| 64}\n' "$$winner" "$$winner" "$$((64-winner))" | cmp - "$$work/replay"); \
	  cold "$$current" 1; lineage "$$current" | cmp - "$$work/chain"; \
	  program '(fault (tuple e.image (quote (nums.search-op r.literal))))' > "$$work/lower"; reject "$$work/lower"; cp "$$work/refusal" "$$work/lowered"; \
	  reject "$$work/watch" < "$$receipt"; cmp "$$work/refusal" "$$work/lowered"; \
	  refuse_prior() { reject "$$work/watch" < "$$1"; cmp "$$work/expected" "$$work/refusal"; }; \
	  mv "$$receipt" "$$work/approved"; cp "$$work/prior-receipt" "$$receipt"; refuse_prior "$$receipt"; \
	  publish "$$winner" > "$$work/repeated"; cmp "$$receipt" "$$work/approved"; cmp "$$work/repeated" "$$work/out.$$winner"; \
	  mv "$$owner" "$$work/latest"; mv "$$work/prior" "$$owner"; refuse_prior "$$receipt"; \
	  reject ground/nums-cold.ck < "$$receipt"; cmp "$$work/expected" "$$work/refusal"; \
	  mv "$$owner" "$$work/prior"; mv "$$work/latest" "$$owner"; restored; \
	  cp "$$current" "$$work/object"; cp "$$original" "$$current"; lineage "$$current" > "$$work/stale"; test ! -s "$$work/stale"; reject "$$work/read" < "$$receipt"; \
	  head -c 48 "$$work/object" > "$$current"; reject "$$work/read" < "$$receipt"; cp "$$work/object" "$$current"; \
	  cp "$$checkpoint" "$$work/won"; head -c 48 "$$work/won" > "$$checkpoint"; reject "$$work/read" < "$$receipt"; cp "$$work/won" "$$checkpoint"; \
	  publish "undo.$$winner" > "$$work/rollback"; stale "$$winner"; restored; \
	  rolled=$$(./ck text "$$work/path"); test "$$rolled" != "$$original"; test "$$rolled" != "$$current"; \
	  observed '#32'; cold "$$rolled" 2; lineage "$$rolled" > "$$work/rolled-chain"; \
	  head -2 "$$work/rolled-chain" | cmp - "$$work/chain"; \
	  cp -R "$$work/prior" "$$work/branch"; publish "branch.$$loser" > "$$work/second"; \
	  alternate=$$(./ck text ground/nums-publish.ck < "$$work/slot.$$loser"); alternate="$$work/branch/$${alternate##*/}"; \
	  compare_history() { printf '"%s" compare-history("%s","%s","%s") %s\n' "$$1" "$${1##*/}" "$$2" "$${2##*/}" "$$3" | ./ck text nums/ask.ck; }; \
	  (receipt="$$work/branch-receipt"; cold "$$alternate" 1); \
	  if [ "$$(uname -s)" = Darwin ]; then case "$$(uname -m)" in arm64) cpu=x86_64;; *) cpu=arm64;; esac; $(darwin_test_runner); restored; cold "$$rolled" 2; (receipt="$$work/branch-receipt"; cold "$$alternate" 1); fi; \
	  compare_history "$$rolled" "$$alternate" '{.relation, .common .depth, .common .revision, .left .next .revision, .right .next .revision}' > "$$work/fork"; \
	  printf 'diverged\t1\t[bytes %s]\t[bytes %s]\t[bytes %s]\n' "$${original##*/}" "$${current##*/}" "$${alternate##*/}" | cmp - "$$work/fork"; \
	  for pair in "$$original $$rolled" "$$rolled $$current" "$$rolled $$rolled"; do \
	    set -- $$pair; compare_history "$$1" "$$2" '{.relation, .common .depth, .left .next blueprint, .right .next blueprint}'; \
	  done > "$$work/orders"; \
	  printf 'before\t1\tb.missing\treflect.version\nafter\t2\treflect.version\tb.missing\nsame\t3\tb.missing\tb.missing\n' | cmp - "$$work/orders"; \
	  printf '"%s" compare-history("%s","%s","%s")\n' "$$rolled" "$${rolled##*/}" "$$alternate" "$${current##*/}" | ./ck text nums/ask.ck > "$$work/stale"; test ! -s "$$work/stale"; \
	  cat "$$original" >> "$$alternate"; compare_history "$$alternate" "$$current" '.relation' > "$$work/extra"; test ! -s "$$work/extra"; \
	  awk -F'\t' -v start="$${original##*/}" -v edit="$${current##*/}" -v undo="$${rolled##*/}" ' \
	    BEGIN {want[1]=start; want[2]=edit; want[3]=undo} \
	    NF!=4 || $$1!=NR-1 || $$3!="[bytes " want[NR] "]" || (NR>1 && $$2!=last) {exit 1} \
	    {last=$$3; content[NR]=$$4} END {if (NR!=3 || content[1]==content[2] || content[1]!=content[3]) exit 1}' "$$work/rolled-chain"; \
	  echo "checkpoint: interrupted initialization retried, a restored older directory failed before lowering, interrupted publication kept the old compiler, one competing edit won, stale and damaged histories refused, rollback skipped the superseded body and native addition returned 42 without nums/compile.ck"

# Record independent checks for a single revision. A failed command keeps its log.
.PHONY: identity-audit
identity-audit: ck
	@set -eu; d=$$(mktemp -d "$$PWD/.ck-identity.XXXXXX"); echo "identity evidence in $$d"; \
	  head=$$(git rev-parse HEAD); printf '%s\n' "$$head" > "$$d/revision"; \
	  unchanged() { test "$$head" = "$$(git rev-parse HEAD)" && git diff --quiet HEAD --; }; \
	  unchanged || { echo "identity audit needs an unchanged tracked revision"; exit 1; }; \
	  observe() { item=$$1; shift; echo "running $$item" >> "$$d/status"; echo "$$item"; \
	    if "$$@" > "$$d/$$item" 2>&1 && unchanged; then echo "ok $$item" >> "$$d/status"; \
	    else echo "failed $$item" >> "$$d/status"; tail -c 500 "$$d/$$item"; exit 1; fi; }; \
	  observe replay $(MAKE) -s identity-replay; \
	  observe continuity $(MAKE) -s binding-continuity; \
	  observe restart $(MAKE) -s identity-restart; \
	  observe bounded env CK_NO_BOOT=1 CK_IMAGES= CK_MEMORY_BYTES=67108864 ./ck run ground/store-bounded.ck; \
	  observe bounded-check grep -Fx '$(STORE_BOUNDED_WANT)' "$$d/bounded"; \
	  hosts() { $(MAKE) -s settled-hosts > "$$d/processors" && cat "$$d/processors" && grep -q 'reconstruct matching' "$$d/processors"; }; \
	  observe environments hosts; \
	  packages() { { printf '%s\n' 'lines {., open ^}'; git ls-files '*.ck'; } | ./ck text nums/ask.ck > "$$d/roots" && \
	    awk -F'\t' '$$2=="(b.instance b.package r.search)" {print $$1}' "$$d/roots"; }; \
	  observe registry packages; \
	  occurrences() { test -s "$$d/registry" && while IFS= read -r unit; do \
	    printf '%s\n' "$$unit" | CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/inspect-occurrences.ck > "$$d/result" || \
	      { echo "$$unit"; cat "$$d/result"; return 1; }; \
	    ./ck text lens/to-words.ck lens/all.ck < "$$d/result" || return 1; \
	  done < "$$d/registry"; }; \
	  observe occurrences occurrences; \
	  observe incremental.csv $(MAKE) -s bench-incremental; \
	  observe installs.csv $(MAKE) -s bench-installations; \
	  observe reuse awk -F, 'FNR==1 {next} NR==FNR {b[$$1]=$$2; next} {if (!($$1 in b) || b[$$1]!=$$2 || NF!=6 || $$4!=0) exit 1; delete b[$$1]; n++; total+=$$2; made+=$$3} END {print n,total,made; if (!n || length(b)) exit 1}' "$$d/incremental.csv" "$$d/installs.csv"; \
	  observe runtime.csv $(MAKE) -s bench-revision-runtime NUMS_ARCHIVE="$$d/runtime-reports.ck"; \
	  observe runtime-archive test -s "$$d/runtime-reports.ck"; \
	  snapshot_id() { printf '"%s" open id\n' "$$d/runtime-reports.ck" | ./ck text nums/ask.ck; }; \
	  observe runtime.pin snapshot_id; \
	  reproduce() { { printf '!%s\n%s\n' "$$(cat "$$d/runtime.pin")" "$$d/runtime-reports.ck"; cat "$$d/registry"; } | \
	    CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-package-measure.ck > "$$d/reproduced.ck" || \
	      { head -c 300 "$$d/reproduced.ck"; return 1; }; \
	    cmp "$$d/runtime-reports.ck" "$$d/reproduced.ck"; }; \
	  observe runtime-replay reproduce; \
	  stages() { printf '"%s" open * at(1) * * {.where .source, .who, .when .ordinal, .how .body-index, .why .agreement}\n' "$$d/runtime-reports.ck" | ./ck text nums/ask.ck; }; \
	  observe runtime-stages stages; \
	  observe runtime-coverage awk 'NR==FNR {if (FNR>1) {split($$0,r,","); remaining[r[1]]=3*r[10]} next} \
	    BEGIN {FS="\t"} {if (NF!=5 || !($$1 in remaining) || --remaining[$$1]<0 || $$3!=(FNR-1)%3 || $$5!="yes") exit 1; n++} \
	    END {for (p in remaining) if (remaining[p]) exit 1; if (!n) exit 1; print n}' "$$d/runtime.csv" "$$d/runtime-stages"; \
	  observe fixtures awk -F, 'FNR==1 {next} NR==FNR {b[$$1]=$$2; next} \
	    {if (!($$1 in b) || b[$$1]!=$$2 || NF!=11 || ($$2>0)!=($$10>0)) exit 1; delete b[$$1]; total+=$$10; n++} \
	    $$1=="data/json-class.ck" || $$1=="data/json-marks.ck" || $$1=="data/marks.ck" || $$1=="ground/json-package.ck" || $$1=="ground/marked-package.ck" || $$1=="data/table-class.ck" || $$1=="data/columns.ck" || $$1=="ground/formats-package.ck" || $$1=="data/xml-class.ck" {if ($$10!=2) exit 1; annotations++; next} \
	    $$1=="crypto/certificate.ck" || $$1=="crypto/cipher.ck" || $$1=="crypto/curve.ck" {if ($$10!=2) exit 1; added++; next} \
	    $$1=="network/tls.ck" {tlsCases=$$10; next} \
	    $$1=="nums/git.ck" {gitCases=$$10; next} $$1=="nums/doclens.ck" {docCases=$$10; next} $$1=="nums/edit.ck" {editCases=$$10; next} $$1=="nums/view-edit.ck" {viewCases=$$10; next} $$1=="nums/query-step.ck" {if ($$2!=0 || $$10!=0) exit 1; interfaces++; next} {prior++; cases+=$$10} \
	    END {print n, total; if (annotations!=9 || added!=3 || tlsCases!=3 || interfaces!=1 || prior<174 || cases<341 || length(b) || gitCases!=5 || docCases!=4 || editCases!=2 || viewCases!=2) exit 1}' "$$d/incremental.csv" "$$d/runtime.csv"; \
	  observe packages awk -F, 'NR==FNR {expected[$$1]=1; next} FNR==1 {next} \
	    {if (!($$1 in expected) || NF!=8 || $$8!=($$2>0)) exit 1; delete expected[$$1]; n++; bodies+=$$2; edits+=$$8} \
	    END {print n, bodies, edits; if (!n || length(expected)) exit 1}' "$$d/registry" "$$d/incremental.csv"; \
	  observe edits.csv $(MAKE) -s bench-revision-edits; \
	  observe rollback awk -F, 'FNR==1 {next} NR==FNR {b[$$1]=$$2; next} {if (NF!=3 || !($$1 in b) || $$2!=b[$$1] || $$3!=$$2) exit 1; delete b[$$1]; n++; total+=$$3} END {print n,total; if (length(b) || !total) exit 1}' "$$d/incremental.csv" "$$d/edits.csv"; \
	  observe installation env CK_NO_BOOT=1 CK_IMAGES= ./ck run ground/nums-compiled-agrees.ck; \
	  observe installation-check grep -Fx 'node (#16 (#16) #33 #33 #33)' "$$d/installation"; \
	  observe numeric-image env CK_NO_BOOT=1 CK_IMAGES= ./ck run ground/nums-resolved.ck; \
	  observe image-check grep -Fx 'node (#16 #33 #33)' "$$d/numeric-image"; \
	  observe native $(MAKE) -s check-native; \
	  word_proofs() { for cpu in arm64 x86_64; do grep -F "word programs on $$cpu passed" "$$d/native" || return 1; done; }; \
	  observe word-proofs word_proofs; \
	  (cd "$$d" && shasum -a 256 * > .digests && mv .digests SHA256); cat "$$d/status"

# Pass file names as data to the lens. The delta contains the two environment ids.
binding-delta: ck
	@set -eu; d=$(scratch_dir); trap 'rm -rf "$$d"' EXIT; \
	  printf '(list "%s" "%s")' "$${BEFORE:?previous binding snapshot}" "$${AFTER:-.ck-bindings}" | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/paths"; \
	  ./ck text nums/binding-delta.ck < "$$d/paths" > "$$d/delta" || { head -c 300 "$$d/delta"; exit 1; }; \
	  ./ck text lens/to-words.ck lens/all.ck < "$$d/delta"

# Exercise the original argument-slot optimization in a private source tree.
identity-replay: ck
	@set -eu; d=$(scratch_dir); trap 'rm -rf "$$d"' EXIT; \
	  git ls-files > "$$d/tracked"; tar -cf "$$d/tree.tar" -T "$$d/tracked"; \
	  mkdir "$$d/tree"; tar -xf "$$d/tree.tar" -C "$$d/tree"; cp ck "$$d/tree/"; cd "$$d/tree"; \
	  grep -v '^nums/search.ck$$' "$$d/tracked" > "$$d/callers"; \
	  manifest() { xargs shasum -a 256 < "$$d/callers"; }; manifest > "$$d/before"; \
	  cp nums/search.ck "$$d/optimized"; ./ck text lens/to-words.ck lens/all.ck < nums/search.ck > "$$d/search"; \
	  awk '/\(bind nums.search-child$$/ {inside=1} /\(bind nums.search-step$$/ {inside=0} inside && /\(if \(tree = \(quote \(r.parameter 0/ {skip=1} !skip {print} skip && /\(quote layout\)/ {skip=0; edits++; print "                        (if (tree = (quote (r.parameter 0))) (0 < (child layout 0 list)) (tree = (quote (r.parameter 1))) (1 < (child layout 0 list)) no) (nums.search-place (child tree 0 kind))"} END {if (edits!=1) exit 1}' "$$d/search" > "$$d/original-source"; \
	  ./ck text lens/to-nodes.ck lens/all.ck < "$$d/original-source" > "$$d/previous.ck" || { head -c 250 "$$d/previous.ck"; exit 1; }; mv "$$d/previous.ck" nums/search.ck; \
	  $(MAKE) -s settle; cp .ck-bindings "$$d/previous"; ./ck text lens/binding-rows.ck < .ck-bindings > "$$d/original"; \
	  cp "$$d/optimized" nums/search.ck; \
	  $(MAKE) -s settle; manifest > "$$d/after"; cmp "$$d/before" "$$d/after"; \
	  ./ck text lens/binding-rows.ck < .ck-bindings > "$$d/edited"; \
	  $(MAKE) -s binding-delta BEFORE="$$d/previous" > "$$d/changes"; \
	  awk -F'\t' 'NR==FNR { key[$$1]="e" $$2; body[$$1]=$$3; closure[$$1]=$$4; next } \
	    { if (key[$$1]!="e" $$2 || (body[$$1]!=$$3)!=($$1=="nums.search-child")) exit 1; delete key[$$1]; \
	      if (body[$$1]!=$$3) print $$1, "nums.binding-body"; else if (closure[$$1]!=$$4) print $$1, "nums.binding-closure" } \
	    END {for(k in key) exit 1}' "$$d/original" "$$d/edited" > "$$d/expected"; \
	  sed -n 's/.*(nums.binding-change \([^ ]*\) \([^)]*\)).*/\1 \2/p' "$$d/changes" > "$$d/observed"; \
	  grep -qx 'nums.search-child nums.binding-body' "$$d/observed"; grep -q ' nums.binding-closure$$' "$$d/observed"; cmp "$$d/expected" "$$d/observed"; \
	  echo "identity replay: $$(wc -l < "$$d/original") stable references, $$(wc -l < "$$d/observed") changed bindings, $$(wc -l < "$$d/before") untouched files"

# printf '%s\n%s\n%s' FILE OLD NEW | make replace changes one text of a stored file through its words view (lens/replace.ck):
# OLD must stand in exactly one place. With a fourth line, the first OLD after that text is changed instead, so
# '(r.type NAME' retypes one function of a package. The request comes on the input, since make would read a $ in it.
replace: ck
	@cat > .ck-request; path=$$(head -1 .ck-request); ./ck text lens/replace.ck lens/all.ck < .ck-request > .ck-replaced || { cat .ck-replaced; rm -f .ck-request .ck-replaced; exit 1; }; \
	  mv .ck-replaced "$$path"; rm -f .ck-request

# make unicode-rows UCD=folder writes the rows of a character's class from the Unicode character database in that folder
# (translation/unicode-rows.ck): the general category of every code point from UnicodeData.txt, the gaps Cn, and White_Space
# from PropList.txt. They move with the Unicode version, by a change someone makes and reviews, never by a check.
unicode-rows: ck
	@: "$${UCD:?the folder of UnicodeData.txt and PropList.txt}"; \
	  printf General_Category > .ck-property; ./ck text translation/unicode-rows.ck 3<.ck-property <"$$UCD/UnicodeData.txt" > .ck-rows; mv .ck-rows translation/unicode-categories.ck; \
	  printf White_Space > .ck-property; ./ck text translation/unicode-rows.ck 3<.ck-property <"$$UCD/PropList.txt" > .ck-rows; mv .ck-rows translation/unicode-space.ck; rm -f .ck-property

# make ask Q='lines open ** :child | count' asks the nodes (spec/query.md). The query is the first line nums/ask.ck reads,
# in the text form of nums/query.ck; the lines after it are what `lines` answers: every stored node file under the tree,
# or the lines of IN when it is given (IN=/dev/stdin takes them from a pipe). A region is asked by its name:
# make ask Q='region("/ck.name") area("bindings") | count'.
NODE_FILES = $(FIND_NODES) -print | sed 's|^\./||' | LC_ALL=C sort
.PHONY: compiler-falls
compiler-falls: ck
	@set -e; d=$(scratch_dir); trap 'rm -rf "$$d"' EXIT; \
	  printf '%s' '(note "compiles.falls" yes)' | ./ck text lens/to-nodes.ck lens/all.ck >"$$d/falls"; \
	  CK_NO_BOOT=1 CK_IMAGES= ./ck run ground/compiles-its-own.ck "$$d/falls" >"$$d/rows" || { cat "$$d/rows"; exit 1; }; \
	  sed 's/^node //' "$$d/rows" | ./ck text lens/show-canonical.ck lens/all.ck

ask: ck
	@set -e; answer=$(scratch_file); trap 'rm -f "$$answer"' EXIT; \
	  { printf '%s\n' "$$Q"; if [ -n "$${IN:-}" ]; then cat "$$IN"; else $(NODE_FILES); fi; } | ./ck text nums/ask.ck > "$$answer" || \
	  { printf 'not asked: '; sed 's/^fault //' "$$answer" | ./ck text lens/show-canonical.ck lens/all.ck; echo; exit 1; }; cat "$$answer"

# The field of this host is one published region at the address every session agrees on, FIELD (/ck.field), held by
# field/hold.ck: every resource that does work tells it an event and every cell tells it what it wants to hear (spec/field.md).
# make field opens it, or names the one that stands, and keeps it speaking in the host roster /fg-roster; field-say, field-want
# and field-hear ask it; field-roster lists every name that roster holds, with when it last spoke; field-who names every cell
# it has heard from; field-close ends it. WRITER, KIND, TOPIC, CELL and REACH lose their quotes, backslashes and controls;
# GIVES and COSTS are Form words. All are read from the environment, never written into the recipe's shell text, so a quote
# in them is a byte of the value. Sessions that open the field at once take turns by a lock, so one holder stands.
FIELD = /ck.field
FIELD_ASK = field_ask() { printf '%s\n%s' "$$name" "$$1" | ./ck text region/ask.ck region/all.ck 2> /dev/null; }; \
  field_text() { printf %s "$$1" | LC_ALL=C tr -d '"\\\000-\037'; }; \
  name=$(FIELD); $(call fb,list) 2> /dev/null | grep -q "^$$name  pid "
.PHONY: field field-say field-want field-withdraw field-ack field-hear field-who field-roster field-close
field: ck
	@$(FIELD_ASK) && { echo "$$name"; exit 0; }; lock=/tmp/ck.field.lock.$$(id -u); n=0; \
	  until mkdir "$$lock" 2> /dev/null; do n=$$((n+1)); [ $$n -lt 400 ] || { echo "field: $$lock stands for 20 s; a make field that was stopped left it"; exit 1; }; sleep 0.05; done; \
	  trap 'rmdir "$$lock"' EXIT; $(call fb,list) 2> /dev/null | grep -q "^$$name  pid " && { echo "$$name"; exit 0; }; \
	  $(call fb,drop $$name) > /dev/null 2>&1 || :; (CK_FB=$$name CK_MEMORY_BYTES=268435456 nohup ./ck run field/hold.ck > /dev/null 2>&1 &); \
	  n=0; until field_ask '(held "field.interest")' | grep -q '^(list "node"' || [ $$n -gt 200 ]; do n=$$((n+1)); sleep 0.05; done; \
	  [ $$n -le 200 ] || { echo "field: $$name did not open"; exit 1; }; echo $$name
field-say: ck
	@$(FIELD_ASK) || { echo "field-say: no field stands at $$name; make field opens one"; exit 1; }; \
	  field_ask "$$(printf '(field.say "%s" "%s" "%s" %s %s)' "$$(field_text "$${WRITER:-}")" "$$(field_text "$${KIND:-gave}")" "$$(field_text "$${TOPIC:-}")" "$${GIVES:-no}" "$${COSTS:-(list)}")"
field-want field-withdraw: ck
	@$(FIELD_ASK) || { echo "$@: no field stands at $$name; make field opens one"; exit 1; }; \
	  reach=$$(printf '"%s"' "$$(field_text "$${REACH:-local}")"); \
	  if test -n "$${GIVES_KIND:-}$${RESOURCE:-}"; then \
	    resource=no; if test -n "$${RESOURCE:-}"; then resource=$$(printf '"%s"' "$$(field_text "$$RESOURCE")"); fi; \
	    reach=$$(printf '(join field.filter (tuple %s %s %s))' "$$reach" "$${GIVES_KIND:-no}" "$$resource"); \
	  fi; \
	  field_ask "$$(printf '($(subst -,.,$@) "%s" "%s" %s)' "$$(field_text "$${CELL:-}")" "$$(field_text "$${TOPIC:-}")" "$$reach")"
field-ack: ck
	@$(FIELD_ASK) || { echo "$@: no field stands at $$name; make field opens one"; exit 1; }; \
	  event=$$(printf '%s' "$${EVENT:?supply the event returned by field-say}" | tr '\n' ' '); \
	  case "$$event" in '(list "node"'*) event=$${event#'(list "node"'}; event=$${event%')'*};; esac; \
	  field_ask "$$(printf '(field.ack "%s" (quote %s))' "$$(field_text "$${CELL:-}")" "$$event")"
field-hear: ck
	@$(FIELD_ASK) || { echo "field-hear: no field stands at $$name; make field opens one"; exit 1; }; \
	  field_ask "$$(printf '(field.heard "%s")' "$$(field_text "$${CELL:-}")")"
field-who: ck
	@$(FIELD_ASK) || { echo "field-who: no field stands at $$name; make field opens one"; exit 1; }; \
	  $(MAKE) -s ask Q="(region(\"$$name\") cell(\"field.interest\") * {.cell, \"wants\", .topic, .reach}, region(\"$$name\") cell(\"field\") * {.writer, \"said\", .topic, .kind})"
field-roster: ck
	@printf '(seq (step (read (file "field/roster.ck"))) (field.roster))' | ./ck text lens/to-nodes.ck lens/all.ck | ./ck run /dev/stdin | \
	  sed 's/^node //' | ./ck text lens/show-canonical.ck lens/all.ck; echo
field-close: ck
	@$(FIELD_ASK) || exit 0; field_ask '(note "field.end" yes)' > /dev/null; sleep 0.1; $(call fb,drop $$name) > /dev/null 2>&1 || :

# make account shows what is claimed on the shared resource account (ACCOUNT, default /ck.account): bytes held,
# GPU places held, and one row per claim (slot, owner pid, resource, amount, instant of the lease, 0 for standing).
# It is read by a program in Form (ground/account-show.ck); fb account [NAME] reads the mapped rows without sweeping them.
account: ck
	@where=$(scratch_file); trap 'rm -f "$$where"' EXIT; printf '(seq (note "account" "%s") (note "rows" yes) (note "drop" %s))' "$${ACCOUNT:-/ck.account}" "$${DROP:-no}" | ./ck text lens/to-nodes.ck lens/all.ck > "$$where"; ./ck run ground/account-show.ck "$$where"

# make save NAME=bare-reads Q='...' keeps a query under a name, as a row of nums/queries.ck; saved("bare-reads") asks it.
save: ck
	@: "$${NAME:?the name the query is kept under}"; printf '%s\n%s\n' "$$NAME" "$$Q" | ./ck text nums/save.ck > .ck-queries || { cat .ck-queries; rm -f .ck-queries; exit 1; }; \
	  mv .ck-queries nums/queries.ck

# make merge-nodes BASE=old OURS=mine THEIRS=other merges two changes of one stored file and stores the result in OURS. In a git
# merge the three are `git show :1:F`, `:2:F` and `:3:F`. The lexicon (lens/words.ck) is merged by its words (lens/merge-words.ck),
# preserving existing numbers and ordering additions by number. Incompatible edits leave the original
# file in place and report the conflicting words. Any other file is shown through the lens, the lens shows and reads and the joining of three texts by lines is git's; where
# the two changes meet, OURS.view is left with both for a person to settle. A side written before a word's number moved still
# holds the number it had, which no word names now: merge the lexicon first, and a result holding such a number is not stored
#  STALE_NUMBERS reads saved("words-lacking") for numbers only a word held: minted from a
# word, between 2^48 and 2^49 (or between 2^19 and 2^20, where an older word holds one), or derived from content, from 2^62
# up to the largest int.
STALE_NUMBERS = awk -F'\t' '{ n = substr($$2, 2) } (length(n) == 6 || length(n) == 7) && n + 0 >= 524288 && n + 0 < 1048576 || length(n) == 15 && n >= "281474976710656" && n < "562949953421312" || length(n) == 19 && n >= "4611686018427387904" && n < "9223372036854775807" { print $$1 " " $$2 }'
merge-nodes: ck
	@set -e; $(SAID) : "$${BASE:?the file both began from}" "$${OURS:?our file, which takes the result}" "$${THEIRS:?their file}"; \
	  d=$$(mktemp -d "$$PWD/.ck-merge.XXXXXX"); trap 'rm -rf "$$d"' EXIT; \
	  lexicon=no; for side in theirs base ours; do \
	    case "$$side" in theirs) input=$$THEIRS;; base) input=$$BASE;; ours) input=$$OURS;; esac; \
	    ./ck text lens/to-words.ck lens/all.ck < "$$input" > "$$d/$$side"; \
	    if head -1 "$$d/$$side" | grep -q '^(bind lens.words$$'; then lexicon=yes; break; fi; \
	  done; \
	  if [ "$$lexicon" = yes ]; then \
	    printf '%s\n%s\n%s\n' "$$BASE" "$$OURS" "$$THEIRS" | ./ck text lens/merge-words.ck > "$$d/merged" || { echo "merge-nodes: the words are not merged; these rows cannot both stand, so change one side and merge again:"; \
	      sed -n 's/^fault //p' "$$d/merged" | ./ck text lens/show-canonical.ck lens/all.ck; echo; exit 1; }; \
	    mv "$$d/merged" "$$OURS"; echo "merge-nodes: the lexicons met; each side's words stand in $$OURS"; \
	  else \
	    git merge-file -L ours -L base -L theirs "$$d/ours" "$$d/base" "$$d/theirs" || { cp "$$d/ours" "$$OURS.view"; echo "merge-nodes: the two changes meet; settle $$OURS.view, then read it back with lens/to-nodes.ck into a new file"; exit 1; }; \
	    ./ck text lens/to-nodes.ck lens/all.ck < "$$d/ours" > "$$d/merged" || { cat "$$d/merged"; echo "merge-nodes: the joined view is not read back"; exit 1; }; \
	    stale=$$(printf '%s\n%s\n' 'saved("words-lacking")' "$$d/merged" | ./ck text nums/ask.ck | $(STALE_NUMBERS) | cut -d' ' -f2 | tr '\n' ' '); \
	    test -z "$$stale" || { cp "$$d/ours" "$$OURS.view"; echo "merge-nodes: the joined file holds numbers no word names, which a word held before it moved: $$stale(left in $$OURS.view)"; exit 1; }; \
	    mv "$$d/merged" "$$OURS"; echo "merge-nodes: merged into $$OURS"; fi

# A run whose targets are process groups of their own is ended from outside them all. $(call guard,DIR), said by the run's shell,
# starts a process in a group of its own, no job of that shell's, so its waits are not for it, that waits until the shell is
# gone, however it went, a kill -9 of its whole group among the ways, then ends every group DIR/groups names that no line "done PID" follows (a number a group had is another process's within
# minutes, another run's group among them, and is not killed), and the run's own
# region process (DIR/run.pid), and takes DIR away. It looks twice, since a shell killed alone leaves lanes that may be starting
# a target. $(call grouped,DIR) before a command makes it one of those groups: it names itself while still in the run's group,
# so no kill finds it in neither, and a run already gone starts nothing.
# A job beside a long check leaves a mark when it passes, its last act. A shell forgets how a child ended once a later child is given the
# same number, and macOS gives numbers out again after some 90,000 processes: wait then answers 127 for a job that passed.
# ended waits for job 1, whose mark is file 2, and says so where the job did not pass; passes, at the end of a job, marks it in folder 1 under its own number.
ended = { wait "$(1)" 2> /dev/null || { gone=$$?; [ $$gone = 127 ] && [ -e "$(2)" ]; } || { echo "job $(1) ended with $$gone and left no mark"; false; }; }
passes = : > "$(1)/passed.$$(exec sh -c 'echo $$PPID')"
guard = (perl -e 'setpgrp;my ($$run, $$dir) = @ARGV; select(undef, undef, undef, 0.2) while kill 0, $$run; for my $$look (1, 2) { for my $$list (["groups", -1], ["run.pid", 1]) { open my $$in, "<", "$$dir/$$list->[0]" or next; my (@p, %d); while (<$$in>) { if (/^done (\d+)/) { $$d{$$1} = 1 } elsif (/^(\d+)/) { push @p, $$1 } } kill "KILL", $$list->[1] * $$_ for grep { !$$d{$$_} } @p } select(undef, undef, undef, 0.3) } system "rm", "-rf", $$dir' $$$$ "$(1)" < /dev/null > /dev/null 2>&1 &);
grouped = env TMPDIR="$(1)" CK_RUN_TMP="$(1)" perl -e 'my $$run = shift; my $$list = shift; kill(0, $$run) or exit 1; open my $$out, ">>", $$list or exit 1; print $$out "$$$$\n"; close $$out; setpgrp; exec @ARGV' $$$$ "$(1)/groups"

# A run's shell with one grouped target, a shell waiting HOLD seconds on a child of its own, which it then waits for as the run's
# lanes are waited for; PID gets the shell, the run's folder and, from the target, the child.
HOLD ?= 45
planted-run:
	@t=$$(mktemp -d "$(DIR)/run.XXXXXX"); $(call guard,$$t) echo "$$$$ $$t" > "$(PID).run"; $(call grouped,$$t) sh -c 'scratch=$(scratch_dir) || exit 1; case "$$scratch" in "$$TMPDIR"/*) echo "$$scratch" > "$$0.scratch";; *) rmdir "$$scratch"; exit 1;; esac; sleep $(HOLD) & echo $$! > "$$0"; wait' "$(PID)" & wait

# A check's shell that leaves WAY while a run of its own waits for a signal; its pid is written to PID.
planted-ends: ck
	@$(ends_started); name=/ck.planted.$$$$; echo $$$$ > "$(PID).shell"; trap 'ends $$$$; $(leaves)' EXIT; CK_FB=$$name CK_MEMORY_BYTES=134217728 ./ck run $(HELD) > /dev/null 2>&1 & echo $$! > "$(PID)"; $(up); \
	  case "$(WAY)" in fails) exit 1;; stopped) kill -TERM $$$$; sleep 5;; killed) kill -9 $$$$;; esac

# Wait until the region named $name stands, for at most ten seconds.
up = n=0; until $(call fb,show $$name) > /dev/null 2>&1; do n=$$((n+1)); [ $$n -gt 2400 ] && break; sleep 0.025; done

# One real run, watched live: the long recursion runs while a second process records its
# memory every 5 ms; then the recording is replayed and the answer is asked who wrote it.
watch: ck
	@$(ends_started); name=/ck.watch.$$$$; trap 'ends $$$$; $(leaves)' EXIT; CK_FB=$$name ./ck run $(LONG) & $(up); $(call fb,record $$name .ck-watch.rec 5); \
	  $(call fb,play .ck-watch.rec) | head -3; $(call fb,play .ck-watch.rec) | tail -1; $(call fb,play .ck-watch.rec -1) | grep '^outcome'; \
	  $(call fb,drop $$name); rm -f .ck-watch.rec

# What the walker costs, by one method; FLOOR.md states these numbers. A round of the counting loop, a call of fib and a
# cold start, as instructions retired (/usr/bin/time -l) and as steps of the machine (CK_FB, fb show). Why each part:
# one image folder made here, which the cold start saves the start in and every measured run enters, so no run pays for
# a start (a run that finds a part of the start missing compiles it, 16 G instructions that are not the loop's); a
# difference of two runs divided by the rounds between, so what a run costs beside its rounds falls out; 400,000 rounds
# between the two, since one run's count moves by up to 3 million from one time to the next (the host's work for the
# process is counted with it), which is 150 a round at 20,000 rounds and 8 at 400,000; the loop 10,000 deep run 40 times
# against 80, so both runs use the same memory, used again each time; every answer compared with the one expected, so a
# run that ended early stops the bench; each difference taken twice, from four runs, and both printed. CK_NO_BOOT=1
# measures the seed's own leaves.
# The four end-to-end workloads use separate image folders. Keep compilation in the measurement.
START_FLOWS ?= java kinds reader delivery query
START_CPU ?= $(shell uname -m)
.PHONY: bench-starts
bench-starts: ck seed-run $(KINDS)
	@set -eu; $(SAID) work=$(scratch_dir); name=/ck.starts.$$$$; \
	  trap '$(call fb,drop $$name) >/dev/null 2>&1 || :; rm -rf "$$work"' EXIT; \
	  case "$$(uname)" in Darwin) timing=-lp;; *) timing=-p;; esac; \
	  cpu="$(START_CPU)"; runner=./ck; if [ "$$(uname)" = Darwin ]; then $(darwin_test_runner); elif [ "$$cpu" != "$$(uname -m)" ]; then echo "No runner for $$cpu" >&2; exit 1; fi; \
	  printf 'flow\tround\treal_s\tcpu_s\tmax_rss_bytes\tinstructions\tfolder_KiB\tsteps\truns\tfallbacks\tCPU\tresolves\tid_hits\tbirths\tbirth_hits\n'; \
	  for flow in $(START_FLOWS); do \
	    dir="$$work/$$flow"; mkdir -p "$$dir/images" "$$dir/digests" "$$dir/once"; input=/dev/null; \
	    case "$$flow" in \
	      query) { echo 'saved("bare-reads")'; $(NODE_FILES); } >"$$dir/input"; input="$$dir/input"; set -- "$$runner" text nums/ask.ck;; \
	      java) printf 'nums/write.ck\nnums/lang-java.ck\n' >"$$dir/input"; input="$$dir/input"; set -- "$$runner" text nums/write-text.ck;; \
	      kinds) $(KIND_FILES) >"$$dir/files"; printf 'check\n%s/files\n' "$$dir" >"$$dir/input"; input="$$dir/input"; set -- "$$runner" text nums/kind-check.ck;; \
	      reader) printf 'nums/write.ck\nnums/lang-bml.ck\n' | CK_NO_BOOT=1 CK_IMAGES= ./ck text nums/write-text.ck >"$$dir/input"; input="$$dir/input"; set -- "$$runner" run ground/writer-reads-back.ck;; \
	      delivery) if [ "$$cpu" != "$$(uname -m)" ]; then echo "delivery uses the build host" >&2; continue; fi; set -- $(MAKE) -s --no-print-directory flow-translation-delivery;; \
	      *) echo "unknown flow $$flow" >&2; exit 1;; \
	    esac; \
	    for i in 1 2 3; do \
	      if [ "$$flow" = delivery ]; then CK_NO_BOOT=1 CK_IMAGES= CK_FB=$$name ./ck run ground/add.ck >/dev/null; watch="CK_WALKED=$$name"; else watch="CK_FB=$$name"; fi; \
	      env $$watch CK_IMAGES="$$dir/images" CK_DIGESTS="$$dir/digests" CK_CODE="$$dir/once" /usr/bin/time $$timing "$$@" <"$$input" >"$$dir/$$i.out" 2>"$$dir/time" || \
	        { tail -5 "$$dir/$$i.out" >&2; cat "$$dir/time" >&2; exit 1; }; \
	      stats=$$(awk 'BEGIN { rss=ins="-" } $$1=="real"{s=$$2} $$1=="user"||$$1=="sys"{c+=$$2} /maximum resident set size/{rss=$$1} /instructions retired/{ins=$$1} END {printf "%s\t%.3f\t%s\t%s", s,c,rss,ins}' "$$dir/time"); \
	      kb=$$(du -sk "$$dir/images" "$$dir"/digests* "$$dir/once" | awk '{k+=$$1} END {print k}'); \
	      if [ "$$flow" != delivery ]; then \
	        cmp "$$dir/1.out" "$$dir/$$i.out"; \
	        lookups=$$(printf 'region("%s") member {.resolves,.hits,.births,.recent}\n' "$$name" | CK_NO_BOOT=1 CK_IMAGES= ./ck text nums/ask.ck); \
	        counters=$$(printf 'region("%s") saved("walked-share")\n' "$$name" | CK_NO_BOOT=1 CK_IMAGES= ./ck text nums/ask.ck | cut -f1,3,4); \
	      else \
	        printf 'region("%s") area("tallies") {.steps,.ran,.fell}\n' "$$name" | CK_NO_BOOT=1 CK_IMAGES= ./ck text nums/ask.ck >"$$dir/tallies"; \
	        counters=$$(awk '{s+=$$1; r+=$$2; f+=$$3} END {if (!NR) exit 1; printf "%.0f\t%.0f\t%.0f",s,r,f}' "$$dir/tallies"); \
	        lookups=$$(printf -- '-\t-\t-\t-'); stats=$$(printf '%s\n' "$$stats" | awk -F'\t' 'BEGIN {OFS="\t"} {$$3=$$4="-";print}'); \
	      fi; \
	      $(call fb,drop $$name) >/dev/null; \
	      printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$$flow" "$$i" "$$stats" "$$kb" "$$counters" "$$cpu" "$$lookups"; \
	    done; \
	  done


BENCH_LOOP = {n | (if (n = 0) 0 (call (self) (n - 1)))}
BENCH_FIB = {n | (if (n < 2) n ((call (self) (n - 1)) + (call (self) (n - 2))))}
bench: ck
	@set -eu; $(SAID) work=$$(mktemp -d "$$PWD/.ck-bench.XXXXXX"); name=/ck.bench.$$$$; trap '$(call fb,drop $$name) > /dev/null 2>&1 || true; rm -rf "$$work"' EXIT; \
	  export CK_IMAGES="$$work/images" CK_MEMORY_BYTES=$${CK_MEMORY_BYTES:-2147483648}; mkdir "$$CK_IMAGES"; ulimit -s 65520 2> /dev/null || true; \
	  run() { got=$$( { /usr/bin/time -l ./ck run "$$1" 2> "$$work/time"; } 2>&1 ) || true; \
	    [ "$$got" = "$$2" ] || { echo "bench: $$1 answered '$$got', expected '$$2'" >&2; exit 1; }; awk '/instructions retired/ { print $$1 }' "$$work/time"; }; \
	  steps() { CK_FB=$$name ./ck run "$$1" > /dev/null 2>&1 || true; \
	    $(call fb,show $$name) | awk '/^frame/ { for (i = 1; i < NF; i++) if ($$i == "step") print $$(i + 1) }'; $(call fb,drop $$name) > /dev/null 2>&1; }; \
	  words() { printf '%s' "$$2" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/$$1.ck"; }; \
	  twice() { a1=$$(run "$$work/$$1.ck" "$$3"); b1=$$(run "$$work/$$2.ck" "$$4"); a2=$$(run "$$work/$$1.ck" "$$3"); b2=$$(run "$$work/$$2.ck" "$$4"); \
	    sa=$$(steps "$$work/$$1.ck"); sb=$$(steps "$$work/$$2.ck"); \
	    echo "$$(( (b1 - a1) / $$5 )) and $$(( (b2 - a2) / $$5 )) instructions, $$(( (sb - sa) / $$5 )) steps"; }; \
	  cold=$$(run ground/add.ck 'node [#4 2a]'); echo "bench: a cold start, $$cold instructions"; \
	  [ -n "$$(ls "$$CK_IMAGES")" ] || [ -n "$${CK_NO_BOOT:-}" ] || { echo "bench: the start was not saved" >&2; exit 1; }; \
	  words loop1 '(call {m | (if (m = 0) 0 (seq (call $(BENCH_LOOP) 10000) (call (self) (m - 1))))} 40)'; \
	  words loop2 '(call {m | (if (m = 0) 0 (seq (call $(BENCH_LOOP) 10000) (call (self) (m - 1))))} 80)'; \
	  echo "bench: a round of the counting loop, $$(twice loop1 loop2 'node [#4]' 'node [#4]' 400000) (10,000 deep, 40 times against 80)"; \
	  words fib1 '(call $(BENCH_FIB) 26)'; words fib2 '(call $(BENCH_FIB) 27)'; \
	  echo "bench: a call of fib, $$(twice fib1 fib2 'node [#4 31da01]' 'node [#4 42ff02]' 242786) (fib 26 against fib 27, 2 f(26) calls between)"

# Three end-to-end flows at most. The ground catalogue is exercised by check-full.
CHECK_FLOWS := check-bml check-image check-live
FULL_ONLY := check-header check-ice check-native check-replay check-held-back check-bare
TEST_LIMIT := 86
ifneq ($(word 4,$(CHECK_FLOWS)),)
$(error make check has room for three flows)
endif
# The flows run one after another under the full run's watch (flows_run), so a flow that hangs is stopped at its $(LIMIT) s counted
# at the pace of a quiet run, and one only slowed by other work is not; the binding environment is reconstructed beside them (settled-held,
# ground/checks/packages.mk).
check: ck seed-run test-inventory
	@$(SAID) $(call flows_run,check,$(CHECK_FLOWS),.ck-run,$(MAKE) --no-print-directory settled-held > "$$t/settled" 2>&1 & settled=$$!,wait $$settled || failed="$$failed settled-held"; cat "$$t/settled")

# One slot per ground expectation or named Makefile check, including host-specific checks. With them, what the repository
# holds: two queries of nums/queries.ck ask the tracked files against the rows of ground/repository.ck, which file has no
# row and which node file is not stored records, so a new kind of file is a row someone writes, and a script or a tool in
# another language is not kept. `git ls-files | make ask Q='saved("inventory")' IN=/dev/stdin` counts them by kind.
# Each addition beside the retirements of this change, three for each as guidance: a shortfall is shown, not failed. The Form
# comparison skips done groups and ignores changes of owner, order and grouping.
gap-balance: ck
	@set -eu; $(SAID) work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
	  base=$$(git merge-base HEAD "$(BASE)" 2>/dev/null || git rev-parse --verify HEAD); \
	  if [ "$$base" = "$$(git rev-parse HEAD)" ] && git diff --quiet --no-textconv HEAD -- floor/records.ck && git cat-file -e HEAD^:floor/records.ck 2>/dev/null; then base=HEAD^; fi; \
	  git show "$$base:floor/records.ck" > "$$work/base"; \
	  if ./ck run floor/balance.ck < "$$work/base" > "$$work/result"; then \
	    echo "gaps: additions beside closures against $$base (three for each is guidance; a shortfall shows its counts)"; \
	  else echo 'gaps: comparison failed'; cat "$$work/result"; sed 's/^fault //' "$$work/result" | ./ck text lens/show-canonical.ck lens/all.ck; exit 1; fi; \
	  sed 's/^node //' "$$work/result" | ./ck text lens/show-canonical.ck lens/all.ck; echo

test-inventory: ck gap-balance
	@set -e; $(SAID) paths=$$(./ck text ground/paths.ck); ground=$$(printf '%s' "$$paths" | awk 'END {print NR}'); \
	  flows=$(words $(sort $(CHECK_FLOWS) $(FULL_ONLY))); total=$$((ground + flows)); \
	  echo "maintained tests: $$total/$(TEST_LIMIT) ($$ground ground, $$flows Makefile)"; \
	  [ "$$total" -le "$(TEST_LIMIT)" ] || { echo "replace or consolidate an existing test"; exit 1; }
	@set -e; $(SAID) if tracked=$$(git ls-files 2>/dev/null) && [ -n "$$tracked" ]; then \
	  asked() { { printf '%s\n' "$$1"; cat "$$work/asked"; } | { ./ck text nums/ask.ck || echo "query failed $$1"; } | sed "s/\$$/ $$2/"; }; \
	  both() { asked 'saved("files-without-a-row")' 'has no row'; asked 'saved("node-files-not-stored")' 'is not stored records'; }; \
	  work=$$(mktemp -d "$$PWD/.ck-repository.XXXXXX"); trap 'rm -rf "$$work"' EXIT; printf '%s\n' "$$tracked" > "$$work/asked"; other=$$(both); \
	  [ -z "$$other" ] || { echo "the repository holds nodes, the bootstrap's C, the Makefile and pages; a file of another kind is transmuted into nodes or given a row in ground/repository.ck:"; echo "$$other"; exit 1; }; \
	  printf '(add 1 2)' > "$$work/text.ck"; \
	  printf '%s\n' tools/helper.sh Makefile "$$work/text.ck" ground/add.ck tools/helper.c notes.md > "$$work/asked"; planted=$$(both | tr '\n' ';'); \
	  [ "$$planted" = "tools/helper.sh has no row;tools/helper.c has no row;$$work/text.ck is not stored records;" ] || { echo "repository: a script, a C tool and a node file kept as text were not the three named: $$planted"; exit 1; }; \
	  cp ground/add.ck "$$work/trail.ck"; printf '@form env 0 12 0 12\n' >> "$$work/trail.ck"; trail=$$(./ck run "$$work/trail.ck" 2>&1) && trail="read: $$trail"; \
	  [ "$$trail" = "refused trailing" ] || { echo "repository: a stored file with a line of text after its records was not refused as trailing: $$trail"; exit 1; }; \
	  away=$$(cd "$$work" && "$(CURDIR)/ck" run "$(CURDIR)/ground/add.ck" 2>&1) || true; [ "$$away" = "node [#4 2a]" ] || { echo "repository: a run started in another folder did not find the tree's files beside its executable: $$away"; exit 1; }; \
	  printf '%s\n' 'saved("open-parts")' | CK_NO_BOOT=1 ./ck text nums/ask.ck > "$$work/reference"; \
	  printf '%s\n' 'saved("open-parts")' | ./ck text nums/ask.ck > "$$work/loaded"; \
	  cmp "$$work/reference" "$$work/loaded" || { echo "query: package loading changed the answer"; exit 1; }; \
	  scoped=$$(printf '%s\n' 'let("v",5,plus(let("v",2,var("v")),var("v")))' | ./ck text nums/ask.ck); \
	  [ "$$scoped" = 7 ] || { echo "query variable shadowing differed $$scoped"; exit 1; }; \
	  printf '{n a | (join list (tuple n (child a 0)))}' | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/refused" && { echo "lens accepted a missing record field"; exit 1; }; \
	  grep -q 7265636f7264 "$$work/refused" || exit 1; \
	  for expr in '(join seq (tuple yes (held #1002)))' '(let o (held #1002) (join seq (tuple o)))'; do \
	    printf "%s" "$$expr" | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/refused" && { echo "lens let a missing cell remove a part of a record"; exit 1; }; \
	    grep -q 7265636f7264 "$$work/refused" || exit 1; done; \
	  printf "%s" '(let o (first (choice (need (held #1002)) no)) (join seq (tuple o)))' | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/checked" || exit 1; \
	  printf '{n a | (join list (tuple n (child a 0 list)))}' | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/checked" || exit 1; \
	  root=$$(printf '%s\n' 'by-id("7f9c9e31ac8256ca2f258583df262dbc7d6f68f2a03043d5c99a4ae5a7396ce9")' | ./ck text nums/ask.ck); [ "$$root" = root ] || { echo "query: by-id of the root's id answered '$$root'"; exit 1; }; \
	  if printf '%s\n' 'by-id("7f9c9e31ac8256ca2f258583df262dbc7d6f68f2a03043d5c99a4ae5a7396ce8")' | ./ck text nums/ask.ck > /dev/null 2>&1; then echo "query: an id no node has was answered"; exit 1; fi; \
	  printf '%s' '(seq (bind json.peek {| 42}) (bind json.digit? {| 42}) (quote 42))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/origins"; \
	  printf '"%s" inspect-tree [.what .value = 42] {.where .position, .who, .when, .why}\n' "$$work/origins" | ./ck text nums/ask.ck > "$$work/found"; \
	  printf '%s\t(b.missing)\t(b.missing)\n' "$$(printf '(list 0 1 0)\tjson.peek')" "$$(printf '(list 1 1 0)\tjson.digit?')" "$$(printf '(list 2 0)\t(b.missing)')" | cmp - "$$work/found"; \
	  printf '%s' '(list (r.type json.peek (r.call json.peek 42 (r.make list 42))) (r.type json.digit? (r.literal (r.call json.peek 42))) (quote (r.make list (r.call json.digit? 42))) (r.call) 42)' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/uses"; \
	  printf '"%s" inspect-tree [.what .value = 42] {.where .position, .who, .why .enclosing .where .position, .why .enclosing .operator, .why .enclosing .target, .why .enclosing .argument-count, .why .child-index, .why .enclosing .quoted}\n' "$$work/uses" | ./ck text nums/ask.ck > "$$work/arguments"; \
	  printf '(list 0 1 1)\tjson.peek\t(list 0 1)\tr.call\tjson.peek\t2\t1\tno\n(list 0 1 2 1)\tjson.peek\t(list 0 1 2)\tr.make\tlist\t1\t1\tno\n(list 1 1 0 1)\tjson.digit?\t(list 1 1 0)\tr.call\tjson.peek\t1\t1\tyes\n(list 2 0 1 1)\t(b.missing)\t(list 2 0 1)\tr.call\tjson.digit?\t1\t1\tyes\n' | cmp - "$$work/arguments"; \
	  printf '"%s" inspect-tree {.where .position, .how .target, .how .quoted}\n' "$$work/uses" | ./ck text nums/ask.ck > "$$work/sites"; \
	  printf '(list 0 1)\tjson.peek\tno\n(list 0 1 2)\tlist\tno\n(list 1 1 0)\tjson.peek\tyes\n(list 2 0)\tlist\tyes\n(list 2 0 1)\tjson.digit?\tyes\n' | cmp - "$$work/sites"; \
	  printf '"%s" inspect-tree [.what .value = 42] ancestors("%s") {.where .position, .how .target, .how .quoted}\n' "$$work/uses" "$$work/uses" | ./ck text nums/ask.ck > "$$work/parents"; \
	  printf '(list 0 1)\tjson.peek\tno\n(list 0 1 2)\tlist\tno\n(list 0 1)\tjson.peek\tno\n(list 1 1 0)\tjson.peek\tyes\n(list 2 0 1)\tjson.digit?\tyes\n(list 2 0)\tlist\tyes\n' | cmp - "$$work/parents"; \
	  test "$$(printf '%s\n' '42 inspect inspect .what .form' | ./ck text nums/ask.ck)" = reflect.report; \
	  printf '%s' '(list (eval.trace-edge 2 3 eval.return-link) (eval.trace-edge 1 3 eval.read-link))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/edges"; \
	  printf '"%s" open * [.link-kind = eval.read-link] {.from-step, .to-step}\n' "$$work/edges" | ./ck text nums/ask.ck > "$$work/suppliers"; \
	  printf '1\t3\n' | cmp - "$$work/suppliers"; \
	  printf '%s' '(list (r.type arm.field (b.object (b.method arm.fits? (b.function int)) (r.literal (b.method arm.fits? (b.function int))))) (r.type math.add-bits (r.literal (r.type json.peek (r.call json.peek 43)))) (r.type math.add-bits (r.call math.add-bits 42)) (quote 42) (bind json.digit? (quote (bind json.peek (r.make list 42)))))' | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/documented"; \
	  printf '%s\n' "$$work/documented" | ./ck text ground/inspect-occurrences.ck >"$$work/occurrences"; \
	  printf '"%s" inspect-tree intent .why .statements * [.target at(1) = arm.fits?] .message\n' "$$work/documented" | ./ck text nums/ask.ck >"$$work/read-docs"; \
	  printf '"%s" inspect-tree [.what .value = 42] intent [.why .basis .child-index = 1] .why .statements * .message\n' "$$work/documented" | ./ck text nums/ask.ck >>"$$work/read-docs"; \
	  printf '"%s" inspect-tree [.what .value = 43] intent [.why .basis .child-index = 1] [.why .basis .enclosing .quoted = yes] .why .statements * .message\n' "$$work/documented" | ./ck text nums/ask.ck >>"$$work/read-docs"; \
	  printf '%s\n' '"nums/antt.ck" inspect-file intent .why .statements * .message' | ./ck text nums/ask.ck >>"$$work/read-docs"; \
	  printf '%s\n' '"nums/names.ck" open * :write.row [at(0) at(0) = arm.field] [at(0) at(1) = arm.fits?] at(1)' | ./ck text nums/ask.ck >"$$work/docs"; \
	  printf '%s\n' '"nums/names.ck" open * :write.row [at(0) at(0) = math.add-bits] at(1)' | ./ck text nums/ask.ck >"$$work/owner-message"; \
	  cat "$$work/owner-message" "$$work/owner-message" >>"$$work/docs"; \
	  printf '%s\n' '"nums/packages.ck" open * [at(0) = "nums/antt.ck"] at(3)' | ./ck text nums/ask.ck >>"$$work/docs"; \
	  test "$$(wc -l <"$$work/docs")" -eq 4 && cmp "$$work/docs" "$$work/read-docs" || { echo "intent: declared statements differ from writer inputs"; exit 1; }; \
	  printf '%s' 'malformed' > "$$work/broken"; \
	  edition=$$(printf '"%s" open id\n' "$$work/origins" | ./ck text nums/ask.ck); \
	  other=$$(printf '"ground/recursion.ck" open id\n' | ./ck text nums/ask.ck); \
	  digest="[bytes $$edition]"; artifact="(nums.artifact verified.wadd $$digest $$digest $$digest"; \
	  report="(eval.event $$digest $$digest 2 42 eval.mode-eval eval.mode-return 42 (b.missing))"; \
	  printf '(list (eval.located %s %s (list 0 1 0) %s) (eval.located %s %s (list 1 1 0) %s) (eval.located %s %s (list 2 0) %s))' "$$digest" "$$digest" "$$report" "$$digest" "$$digest" "$$report" "$$digest" "$$digest" "$$report" | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/located"; \
	  printf '"%s" open * source-event("%s") {.where .position, .who, .when, .why}\n' "$$work/located" "$$work/origins" | ./ck text nums/ask.ck | cmp - "$$work/found"; \
	  printf '(list (eval.located %s %s (list 2) %s) (eval.located [bytes %s] %s (list 2 0) %s) (eval.located %s %s (list 9) %s) (eval.located %s %s (b.missing) %s) (eval.located %s %s (list 2 0) (eval.event)) root)' "$$digest" "$$digest" "$$report" "$$other" "$$digest" "$$report" "$$digest" "$$digest" "$$report" "$$digest" "$$digest" "$$report" "$$digest" "$$digest" | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/wrong-site"; \
	  printf '"%s" open * source-event("%s")\n' "$$work/wrong-site" "$$work/origins" | ./ck text nums/ask.ck >"$$work/unresolved"; test ! -s "$$work/unresolved"; \
	  computation="(nums.uses-computation wadd $$digest)"; specialization="(nums.uses-specialization wadd $$digest)"; \
	  printf '%s (list %s %s %s))' "$$artifact" "$$computation" "$$specialization" "$$computation" | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/artifact"; \
	  printf '"%s" open inspect-inputs {.where .position, .who, .how .role, .why .consumer}\n' "$$work/artifact" | ./ck text nums/ask.ck >"$$work/inputs"; \
	  printf '0\twadd\tnums.uses-computation\tverified.wadd\n1\twadd\tnums.uses-specialization\tverified.wadd\n2\twadd\tnums.uses-computation\tverified.wadd\n' | cmp - "$$work/inputs"; \
	  for invalid in root "(nums.artifact wadd $$digest)" '(nums.uses-proof wadd [bytes 00])' '(nums.uses-proof wadd)'; do \
	    printf '%s (list %s %s))' "$$artifact" "$$computation" "$$invalid" | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/bad-input"; \
	    printf '"%s" open inspect-inputs\n' "$$work/bad-input" | ./ck text nums/ask.ck >"$$work/invalid" && test ! -s "$$work/invalid" || exit 1; \
	  done; \
	  for pair in "origins $$edition" "origins $$other" "broken $$edition" "absent $$edition" "origins /$${edition#?}"; do \
	    set -- $$pair; printf '"%s/%s" check-source("%s") {.verdict, .observed}\n' "$$work" "$$1" "$$2" | ./ck text nums/ask.ck; \
	  done > "$$work/comparisons"; \
	  printf 'match\t%s\nconflict\t%s\nunreadable\t(b.missing)\nunavailable\t(b.missing)\ninvalid\t(b.missing)\n' "$$edition" "$$edition" | cmp - "$$work/comparisons"; \
	  printf '42 find-value("%s/origins","%s") .why .reports * {.where .position, .who, .when, .why}\n' "$$work" "$$edition" | ./ck text nums/ask.ck | cmp - "$$work/found"; \
	  useID=$$(printf '"%s" open id\n' "$$work/uses" | ./ck text nums/ask.ck); \
	  printf '42 find-value("%s/uses","%s") .why .reports * {.where .position, .who, .why .enclosing .where .position, .why .enclosing .operator, .why .enclosing .target, .why .enclosing .argument-count, .why .child-index, .why .enclosing .quoted}\n' "$$work" "$$useID" | ./ck text nums/ask.ck | cmp - "$$work/arguments"; \
	  printf '42 find-value("%s/uses","%s") .why .reports * ancestors("%s/uses") {.where .position, .how .target, .how .quoted}\n' "$$work" "$$useID" "$$work" | ./ck text nums/ask.ck | cmp - "$$work/parents"; \
	  for pair in "43 origins $$edition" "42 origins $$other" "42 broken $$edition" "42 absent $$edition" "42 origins /$${edition#?}"; do \
	    set -- $$pair; printf '%s find-value("%s/%s","%s") {.why .comparison .verdict, .why .comparison .observed, .why .reports}\n' "$$1" "$$work" "$$2" "$$3" | ./ck text nums/ask.ck; \
	  done >"$$work/searches"; \
	  awk '{print $$0 "\t(list)"}' "$$work/comparisons" | cmp - "$$work/searches"; \
	  for path in broken absent; do printf '"%s/%s" inspect-file\n' "$$work" "$$path" | ./ck text nums/ask.ck > "$$work/invalid" && test ! -s "$$work/invalid" || exit 1; done; \
	  test "$$(printf '%s\n' 'no inspect .what .value' | ./ck text nums/ask.ck)" = no; \
	  staged=$$(printf '%s\n' 'node("** :child | count")' 'node("* | sum")' 'node("* | tally(.0)")' 'node("* | group(.0)")' 'node("* | distinct")' | while read -r q; do printf '%s\n' "$$q" | ./ck text nums/ask.ck 2>&1; done | tr '\n' ';'); \
	  [ "$$staged" = '(q.count (q.then (q.deep) (q.is child)));(q.sum (q.each));(q.tally (q.each) (q.at 0));(q.group (q.each) (q.at 0));(q.distinct (q.each));' ] || { echo "query: a stage whose answer is a number or a list was not read as a stage: $$staged"; exit 1; }; \
	  kind=$$(printf '%s\n' 'lines open ^' nums/query.ck | ./ck text nums/ask.ck 2>&1); [ "$$kind" = '(b.instance b.package r.search)' ] || { echo "query: the blueprint of a package, which is a node and not an entry, answered '$$kind'"; exit 1; }; \
	  printf 'query: integer folds, groups rebuilt from templates and pattern checks '; ./ck text ground/patterns.ck; echo; \
	  echo "repository: $$(printf '%s\n' "$$tracked" | awk 'END {print NR}') tracked files are nodes, the bootstrap's C, the Makefile and its parts, pages, or have a row in ground/repository.ck; a script, a C tool and a node file kept as text are named"; fi
	@set -e; $(SAID) work=$$(mktemp -d "$$PWD/.ck-graph.XXXXXX"); trap 'rm -rf "$$work"' EXIT; \
	  real=$$({ printf 'check\ngraph\n'; ls -f graph; } | ./ck text tools/kg.ck 2>&1) || { echo "graph: a rule of hub 8 is broken:"; echo "$$real"; exit 1; }; \
	  mkdir "$$work/g"; long=$$(printf '%0601d' 0 | tr 0 a); \
	  printf 'n: 0\nname: root\nkind: hub\nis: r\nat: 2026-12-11\n\nn: 1\nname: h\nkind: hub\nis: h\nstatus: open\nat: 2026-12-11\n\nn: 1.1\nname: a\nkind: gadget\nis: x\nat: 2026-12-11\n\nn: 1.2\nname: b\nkind: finding\nstatus: given\nat: 2026-12-11\n\nn: 1.3\nname: c\nkind: finding\nstatus: given\nis: x\nsee: 1.9\nat: 2026-12-11\n\nn: 1.4\nname: d\nkind: finding\nstatus: given\nis: %s\nat: 2026-12-11\n' "$$long" > "$$work/g/0.kg"; \
	  if planted=$$(cd "$$work" && { printf 'check\ng\n'; ls -f g; } | "$(CURDIR)/ck" text "$(CURDIR)/tools/kg.ck" 2>&1); then echo "graph: a graph with planted faults was passed: $$planted"; exit 1; fi; \
	  [ "$$(printf '%s' "$$planted" | tr '\n' ';')" = "g/0.kg:7: 1: a hub carries no status;g/0.kg:14: 1.1: unknown kind: gadget;g/0.kg:20: 1.2: needs an 'is' statement;g/0.kg:26: 1.3: reference does not resolve: '1.9' in see;g/0.kg:34: 1.4: statement is over 600 bytes: split it (warning);kg: 6 nodes in 1 files; 4 errors, 1 warnings; of 4 claims: 0 confirmed, 0 disputed, 0 stale, 4 unreviewed" ] || { echo "graph: the planted faults were not the five named:"; echo "$$planted"; exit 1; }; \
	  echo "graph: $$(printf '%s' "$$real" | sed 's/^kg: //'); a hub with a status, an unknown kind, a missing statement, a reference to no node and a statement over 600 bytes are named (make kg, tools/kg.ck)"
	@set -e; $(SAID) gaps=$$(printf "0\n1\n2\n3\n" | xargs -P4 -I{} sh -c "git ls-files | awk 'NR%4=={}' | ./ck run ground/floor-gaps.ck 2>&1" | sort -u); \
	  [ "$$gaps" = 'node (#16 (#16 (#16) ^2 ^2 #33 #33 #33) ^2 ^2 ^2 #33 #33 #33)' ] || { echo "gaps: a record of floor/records.ck names a FLOOR heading, a ground program or saved query, or a group that is not there (its floor, seen-by and needs); a page quotes a saved query or a group that is not there; a tracked file says an open item in the words of a part of floor/records.ck (file and part), read in four parts at once; or a planted reference, quote or page was not seen: $$gaps"; exit 1; }; \
	  echo "gaps: what is open is said only in floor/records.ck: every group's FLOOR heading, ground program or saved query and needs are there, every saved query and group a page quotes is there, no tracked file but the tracker says an open item in a part's words, and planted ones of each are seen (make ask Q='saved(\"open-gaps\")', 'saved(\"open-parts\")', 'saved(\"ready-gaps\")')"

check-bml: ck
	@got=$$(printf 'nums/bml.ck\n10 - 3 - 2\n' | ./ck text nums/read.ck | ./ck run /dev/stdin nums/run.ck) && \
	  [ "$$got" = 'node [#4 09]' ] || { echo "BML expression returned '$$got', expected 9"; exit 1; }; \
	  echo "BML: the source expression 10 - 3 - 2 ran as numeric nodes and returned 9"

# Build-time lens and Apple toolchain. The resulting image runs on its own.
export METAL_RECIPE METAL_INPUTS METAL_APPLICATION METAL_IMAGE METAL_LIBRARY
define GPU_QUEUE_BACKEND
	  case "$$(uname -s)" in \
	    Darwin) ./ck text host/metal-queue-source.ck > "$$work/queue.metal"; \
	      xcrun -sdk macosx metal -std=macos-metal2.4 -c "$$work/queue.metal" -o "$$work/queue.air"; \
	      xcrun -sdk macosx metallib "$$work/queue.air" -o "$$work/queue.metallib"; \
	      run_queue() { ./ck run ground/cuda-dispatch.ck host/metal-queue-start.ck "$$@" < "$$work/queue.metallib"; }; \
	      plan() { ./ck text model/queue-order.ck host/metal-queue-start.ck 3<"$$1" <"$$work/queue.metallib"; }; \
	      serve_plans() { exec ./ck text model/queue-worker.ck host/metal-queue-start.ck <"$$work/queue.metallib"; };; \
	    MSYS*|MINGW*|CYGWIN*) run_queue() { ./ck run ground/cuda-dispatch.ck "$$@"; }; \
	      plan() { ./ck text model/queue-order.ck 3<"$$1" </dev/null; }; \
	      serve_plans() { exec ./ck text model/queue-worker.ck </dev/null; };; \
	    *) echo "gpu-queue requires macOS Metal or Windows CUDA" >&2; exit 1;; esac
endef
.PHONY: gpu-queue
gpu-queue: ck
	@set -eu; work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; export CK_NO_BOOT=1; \
	  $(GPU_QUEUE_BACKEND); \
	  host_region=/ck.queue.$$$$; trap 'echo drop '$$host_region' | $(FB) > /dev/null 2>&1; rm -rf "$$work"' EXIT; got=$$(CK_FB=$$host_region run_queue) || :; test "$$got" = 'node #33' || { echo "GPU queue comparison failed: $$(printf '%s' "$$got" | sed 's/^fault //' | ./ck text lens/show-canonical.ck lens/all.ck)"; $(HOST_SAID); exit 1; }; \
	  : >"$$work/groups"; if plan "$$work/groups" >/dev/null 2>&1; then echo 'empty GPU queue accepted'; exit 1; fi; \
	  printf '\377' >"$$work/groups"; test "$$(plan "$$work/groups")" = '01 ' || { echo 'single GPU key differs'; exit 1; }; \
	  printf '\377A\000A\377' >"$$work/groups"; \
	  test "$$(plan "$$work/groups")" = '03 02 04 01 05 ' || { echo 'GPU prefix order differs'; exit 1; }; \
	  printf '%032d' 0 >"$$work/groups"; \
	  test "$$(plan "$$work/groups")" = '01 02 03 04 05 06 07 08 09 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30 31 32 ' || exit 1; \
	  printf X >>"$$work/groups"; if plan "$$work/groups" >/dev/null 2>&1; then echo 'GPU queue overflow accepted'; exit 1; fi; \
	  printf '\005\377A\000A\377\002BA' >"$$work/requests"; \
	  printf '03 02 04 01 05 \n02 01 \n' >"$$work/expected"; \
	  (serve_plans 3<"$$work/requests") >"$$work/orders"; cmp "$$work/orders" "$$work/expected"; \
	  printf '\003AB' >"$$work/requests"; if (serve_plans 3<"$$work/requests") >/dev/null 2>&1; then echo 'truncated GPU request accepted'; exit 1; fi; \
	  echo "GPU: prefix order, ties and capacity match the reference"; \
	  echo "GPU: separate and batched queues match Form"; \
	  if test "$${QUEUE_TIMING:-0}" = 1; then \
	    printf '(note "queue timing" yes)' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/timing"; \
	    run_queue "$$work/timing"; \
	  fi

# The parser and emitter share a device buffer within one Metal batch.
define METAL_EXPRESSIONS
  ./ck text host/metal-expression-source.ck > "$$work/expressions.metal"; \
  xcrun -sdk macosx metal -std=macos-metal2.4 -c "$$work/expressions.metal" -o "$$work/expressions.air"; \
  xcrun -sdk macosx metallib "$$work/expressions.air" -o "$$work/expressions.metallib"
endef
.PHONY: metal-expressions
metal-expressions: ck
	@set -eu; work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; export CK_NO_BOOT=1; \
	  $(METAL_EXPRESSIONS); \
	  ./ck text nums/metal-read.ck 3<"$$work/expressions.metallib"

define metal_word_library
./ck text nums/metal-source.ck < "$(1)" > "$(2).metal" || { sed 's/^[a-z]* //' "$(2).metal" | ./ck text lens/show-canonical.ck lens/all.ck >&2; exit 1; }; \
  xcrun -sdk macosx metal -std=macos-metal2.4 -c "$(2).metal" -o "$(2).air"; \
  xcrun -sdk macosx metallib "$(2).air" -o "$(2).metallib"
endef

.PHONY: bench-nums
bench-nums: ck
	@CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-natural-measure.ck

.PHONY: bench-packages bench-revision-runtime
bench-packages bench-revision-runtime: ck
	@set -eu; umask 077; target="$${NUMS_ARCHIVE:-}"; \
	  if [ -z "$$target" ]; then \
	    { printf '%s' '$(if $(filter bench-revision-runtime,$@),+)'; git ls-files '*.ck'; } | \
	      CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-package-measure.ck; exit $$?; \
	  fi; \
	  if [ -e "$$target" ] || [ -L "$$target" ]; then echo "archive already exists: $$target" >&2; exit 1; fi; \
	  stage=$$(mktemp -d "$$(dirname "$$target")/.nums.XXXXXX"); \
	  trap 'rm -f "$$stage/plans.ck"; rmdir "$$stage"' EXIT; \
	  { printf '%s%s\n' '$(if $(filter bench-packages,$@),~,@)' "$$stage/plans.ck"; git ls-files '*.ck'; } | \
	    CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-package-measure.ck; \
	  test -s "$$stage/plans.ck" && ln "$$stage/plans.ck" "$$target" && test -f "$$target"
.PHONY: bench-incremental bench-revision-edits
bench-revision-edits: ck
	@{ printf '*'; git ls-files '*.ck'; } | CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-incremental-measure.ck
.PHONY: bench-plan-replay
bench-plan-replay: ck
	@{ printf '!'; git ls-files '*.ck'; } | CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-incremental-measure.ck
.PHONY: bench-installations
bench-installations: ck
	@{ printf '+'; git ls-files '*.ck'; } | CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-incremental-measure.ck
.PHONY: bench-provenance bench-revision-control
.PHONY: bench-invocations bench-route-coverage bench-recording bench-body-execution
.PHONY: identity-postgres
identity-postgres: ck
	@set -eu; umask 077; work=$$(mktemp -d /tmp/nums-pg.XXXXXX); watcher=; \
	  cleanup() { if test -n "$${watcher:-}"; then printf stop >"$$work/stop"; fi; if test -f "$$work/db/postmaster.pid"; then pg_ctl -D "$$work/db" -m fast -w stop || exit 1; fi; if test -n "$${watcher:-}"; then wait "$$watcher" || :; fi; rm -rf "$$work"; }; \
	  trap cleanup EXIT; trap 'exit 1' INT TERM HUP; \
	  export CK_NO_BOOT=1 CK_IMAGES=; unset PGHOSTADDR PGSERVICE PGOPTIONS; \
	  mkdir "$$work/artifacts" "$$work/receipts" "$$work/second-client"; \
	  for phase in 0 1; do { printf "_%s%s\n" "$$phase" "$$work"; git ls-files '*.ck'; } | ./ck run ground/nums-package-measure.ck >"$$work/$$phase" || { head -c 512 "$$work/$$phase"; exit 1; }; done; \
	  uuidgen >"$$work/pw"; secret=$$(uuidgen); port=$$((49000 + $$$$ % 14000)); \
	  initdb -D "$$work/db" --no-locale -E UTF8 -U caretaker --auth-local=trust --auth-host=scram-sha-256 --pwfile="$$work/pw" >/dev/null; \
	  pg_ctl -D "$$work/db" -o "-h 127.0.0.1 -k $$work -p $$port" -l "$$work/log" -w start; \
	  db() { psql -X -qAt -v ON_ERROR_STOP=1 -h "$$work" -p "$$port" -U caretaker -d postgres "$$@"; }; \
	  printf s | ./ck text ground/nums-live.ck >"$$work/schema"; db -f "$$work/schema"; \
	  printf "CREATE ROLE nums_case LOGIN PASSWORD '%s';\n" "$$secret" | db; \
	  instance=$$(uuidgen); printf '%s' "$$instance" >"$$work/instance"; db -c "INSERT INTO public.nums_target VALUES ('$$instance')"; \
	  db -c 'GRANT SELECT ON public.nums_target TO nums_case; GRANT UPDATE(comment) ON public.reactions TO nums_case; GRANT SELECT, INSERT, UPDATE ON public.nums_effects TO nums_case; GRANT SELECT, INSERT, DELETE ON public.reactions TO nums_case'; \
	  printf 'postgresql://nums_case:%s@127.0.0.1:%s/postgres' "$$secret" "$$port" >"$$work/url"; \
	  run_effect() { printf '%s%s' "$$1" "$$work" | ./ck run ground/nums-live.ck >"$$work/$$2.raw" || { head -c 512 "$$work/$$2.raw"; return 1; }; \
	    sed 's/^node //' "$$work/$$2.raw" | ./ck text lens/show-canonical.ck lens/all.ck >"$$work/$$2.view"; cat "$$work/$$2.view"; }; \
	  observe() { actual=$$(db -c "SELECT coalesce(string_agg(state,',' ORDER BY state),'none'), (SELECT count(*) FROM public.reactions) FROM public.nums_effects"); echo "$$actual"; test "$$actual" = "$$1"; }; \
	  restart() { pg_ctl -D "$$work/db" -m immediate -l "$$work/log" -w restart; }; \
	  run_effect b destination; observe 'none|0'; run_effect f fail; observe 'none|0'; mv "$$work/first" "$$work/offline"; mv "$$work/instance" "$$work/instance.offline"; \
	  run_effect l lost; observe 'applied|1'; restart; observe 'applied|1'; \
	  before=$$(db -c 'SELECT xmin,comment FROM public.reactions'); run_effect d recover; original=$$(ls -i "$$work/artifacts"); test -n "$$original"; run_effect d repeat; test "$$original" = "$$(ls -i "$$work/artifacts")"; mv "$$work/offline" "$$work/first"; mv "$$work/instance.offline" "$$work/instance"; \
	  run_effect x conflict; observe 'applied|1'; \
	  test "$$before" = "$$(db -c 'SELECT xmin,comment FROM public.reactions')"; \
	  run_effect v failUndo; observe 'applied|1'; test "$$before" = "$$(db -c 'SELECT xmin,comment FROM public.reactions')"; \
	  run_effect u undo; observe 'reversed|0'; restart; observe 'reversed|0'; run_effect a late; withdrawn=$$(ls -i "$$work/artifacts"); test "$$original" != "$$withdrawn"; run_effect r resume; test "$$withdrawn" = "$$(ls -i "$$work/artifacts")"; observe 'reversed|0'; \
	  wait_locks() { tries=0; while test "$$(db -c "SELECT count(*) FROM pg_locks WHERE relation='public.nums_effects'::regclass AND $$1")" != "$$2"; do \
	    tries=$$((tries+1)); test "$$tries" -lt 180 || { echo "waiting for $$2 ledger locks ($$1) timed out"; return 1; }; sleep 1; done; }; \
	  mkfifo "$$work/control"; db <"$$work/control" & blocker=$$!; exec 3>"$$work/control"; \
	  echo 'BEGIN; LOCK TABLE public.nums_effects IN SHARE MODE;' >&3; wait_locks "granted AND mode='ShareLock'" 1; \
	  run_effect q firstWriter 3>&- & writer=$$!; run_effect w secondWriter 3>&- & peer=$$!; \
	  wait_locks "NOT granted AND mode='RowExclusiveLock'" 2; echo "Both independent writers are waiting to claim the command."; \
	  echo 'COMMIT;' >&3; exec 3>&-; wait "$$blocker"; wait "$$writer"; wait "$$peer"; observe 'applied,reversed|1'; \
	  test "$$(cat "$$work/firstWriter.view" "$$work/secondWriter.view" | grep -c '"apply"')" = 1; \
	  db -c "UPDATE public.reactions SET comment='later edit'"; run_effect e edited; run_effect z protect; observe 'applied,reversed|1'; \
	  test "$$(db -c 'SELECT comment FROM public.reactions')" = 'later edit'; \
	  run_effect i interrupted; observe 'applied,applied,reversed|2'; test "$$withdrawn" = "$$(ls -i "$$work/artifacts")"; \
	  run_effect o delayed; observe 'applied,applied,applied,reversed|3'; test "$$withdrawn" = "$$(ls -i "$$work/artifacts")"; \
	  restart; mv "$$work/first" "$$work/offline"; mv "$$work/instance" "$$work/instance.offline"; \
	  printf '(fault e.image)' | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/error"; \
	  ./ck run "$$work/error" >"$$work/expected" && exit 1; \
	  reject_ticket() { if run_effect "$$1" mismatch >"$$work/refusal"; then exit 1; fi; cmp "$$work/expected" "$$work/mismatch.raw"; }; \
	  reject_ticket m; mv "$$work/post-4" "$$work/original"; cp "$$work/post-5" "$$work/post-4"; reject_ticket j; mv "$$work/original" "$$work/post-4"; \
	  echo "Changed pin and another command's valid ticket refused before compensation."; observe 'applied,applied,applied,reversed|3'; \
	  run_effect j cancel; observe 'applied,applied,reversed,reversed|2'; \
	  pending() { db -c 'SELECT count(*) FROM public.nums_effects WHERE pending IS NOT NULL'; }; \
	  test "$$(pending)" = 2; restart; mv "$$work/post-4" "$$work/away4"; mv "$$work/post-5" "$$work/away5"; \
	  db -c "INSERT INTO public.nums_effects(command_id,fingerprint,state,pending) SELECT '/'||lpad(to_hex(i),64,'0'),'orphan','applied','/'||repeat('0',64) FROM generate_series(1,65) AS i"; \
	  db -c 'ALTER TABLE public.nums_effects ADD CONSTRAINT interrupt_ack CHECK (pending IS NOT NULL) NOT VALID'; \
	  if db -c "INSERT INTO public.nums_effects VALUES ('bad','bad','applied',NULL,'bad')" >"$$work/invalid" 2>&1; then exit 1; fi; \
	  db -c "UPDATE public.nums_effects SET state='applied' WHERE pending IS NOT NULL AND state='reversed'"; \
	  run_effect '!' stale >"$$work/stale-start" || { tail -c 512 "$$work/stale-start"; exit 1; }; \
	  grep -q 'stale reversal' "$$work/stale.view"; test "$$(grep -c '"apply"' "$$work/stale.view")" = 1; test "$$(pending)" = 67; \
	  echo "Local withdrawal blocked a stale applied ledger state."; \
	  db -c "UPDATE public.nums_effects SET state='reversed' WHERE pending IS NOT NULL AND fingerprint <> 'orphan' AND NOT EXISTS (SELECT 1 FROM public.reactions WHERE id=command_id)"; \
	  run_effect '!' unconfirmed >"$$work/first-start" || { tail -c 512 "$$work/first-start"; exit 1; }; test "$$(pending)" = 67; \
	  test "$$(grep -c 'unavailable intent' "$$work/unconfirmed.view")" = 65; test "$$(grep -c '"withdraw"' "$$work/unconfirmed.view")" = 1; \
	  test "$$(grep -c '"acknowledge"' "$$work/unconfirmed.view")" = 2; markers=$$(ls -i "$$work/artifacts"); test "$$markers" != "$$withdrawn"; \
	  echo "Two files recorded beyond a page of unavailable intents. Both acknowledgements interrupted."; \
	  db -c "ALTER TABLE public.nums_effects DROP CONSTRAINT interrupt_ack; DELETE FROM public.nums_effects WHERE fingerprint='orphan'"; \
	  restart; run_effect '!' startup >"$$work/startup.log" & recovering=$$!; run_effect '!' concurrent; wait "$$recovering"; cat "$$work/startup.log"; \
	  test "$$(pending)" = 0; test "$$markers" = "$$(ls -i "$$work/artifacts")"; \
	  run_effect '!' idle; grep -q '(list "startup" (list))' "$$work/idle.view"; test "$$markers" = "$$(ls -i "$$work/artifacts")"; \
	  mv "$$work/away4" "$$work/post-4"; mv "$$work/away5" "$$work/post-5"; run_effect k replay; observe 'applied,applied,reversed,reversed|2'; test "$$markers" = "$$(ls -i "$$work/artifacts")"; \
	  rows=$$(db -c 'SELECT id,xmin,comment FROM public.reactions ORDER BY id'); run_effect p finish; \
	  complete=$$(ls -i "$$work/artifacts"); test "$$complete" = "$$markers"; run_effect p repeated; test "$$complete" = "$$(ls -i "$$work/artifacts")"; \
	  test "$$rows" = "$$(db -c 'SELECT id,xmin,comment FROM public.reactions ORDER BY id')"; observe 'applied,applied,reversed,reversed|2'; \
	  test "$$(db -c "SELECT count(*) FROM public.reactions WHERE comment='later edit'")" = 1; \
	  owner_key=$$(uuidgen); printf "CREATE ROLE nums_watch LOGIN PASSWORD '%s';\n" "$$owner_key" | db; \
	  db -c 'GRANT SELECT ON public.nums_target, public.reactions, public.nums_effects TO nums_watch; GRANT UPDATE(comment) ON public.reactions TO nums_watch; GRANT UPDATE(row_stamp) ON public.nums_effects TO nums_watch'; \
	  printf 'postgresql://nums_watch:%s@127.0.0.1:%s/postgres' "$$owner_key" "$$port" >"$$work/owner-url"; \
	  mv "$$work/offline" "$$work/first"; mv "$$work/instance.offline" "$$work/instance"; \
	  printf '%s' "$$work" | ./ck run ground/nums-watch.ck >"$$work/watcher.raw" & watcher=$$!; \
	  await_marker() { tries=0; while ! test -s "$$work/$$1"; do tries=$$((tries+1)); \
	    if ! kill -0 "$$watcher" 2>/dev/null || test "$$tries" -gt 1200; then echo "missing event $$1"; head -c 256 "$$work/watcher.raw"; exit 1; fi; sleep 0.1; done; }; \
	  owner_pid() { db -c "SELECT pid FROM pg_stat_activity WHERE usename='nums_watch' AND query LIKE 'SELECT command_id%'"; }; \
	  listener_pid() { db -c "SELECT pid FROM pg_stat_activity WHERE usename='nums_watch' AND query='LISTEN nums_effects'"; }; \
	  await_marker listening; owner=$$(owner_pid); listener=$$(listener_pid); test -n "$$owner"; test -n "$$listener"; \
	  activity() { db -c "SELECT query_start FROM pg_stat_activity WHERE pid=$$owner"; }; last_query=$$(activity); \
	  db -c 'BEGIN; NOTIFY nums_effects; ROLLBACK'; sleep 1; test ! -f "$$work/notification"; test "$$last_query" = "$$(activity)"; \
	  echo "Idle waits and a rolled-back notification left the work session idle."; \
	  run_effect n interrupted_live; await_marker pending; test "$$(pending)" = 1; current=$$(ls -i "$$work/artifacts"); test "$$current" != "$$markers"; \
	  snapshot() { db -c 'SELECT e.command_id,e.fingerprint,e.state,e.row_stamp,e.pending,r.xmin,r.comment FROM public.nums_effects e JOIN public.reactions r ON r.id=e.command_id WHERE e.pending IS NOT NULL'; }; \
	  pinned=$$(snapshot); test -n "$$pinned"; \
	  reset_markers() { for marker in disconnected unavailable listening pending lost; do if test -f "$$work/$$marker"; then mv "$$work/$$marker" "$$work/$$marker.previous"; fi; done; }; \
	  recovered() { await_marker listening; await_marker pending; next_owner=$$(owner_pid); test -n "$$next_owner"; test "$$next_owner" != "$$owner"; owner=$$next_owner; \
	    listener=$$(listener_pid); test -n "$$listener"; test "$$pinned" = "$$(snapshot)"; test "$$current" = "$$(ls -i "$$work/artifacts")"; }; \
	  break_owner() { test "$$(db -c "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE usename='nums_watch' AND pid=$$owner")" = t; }; \
	  reset_markers; break_owner; await_marker disconnected; recovered; cp "$$work/pending" "$$work/replayed"; \
	  echo "The same NUMS process replaced an idle work connection. The pending command, row version and publication survived."; \
	  interrupt_locked() { reset_markers; db <"$$work/control" >"$$work/locks" & blocker=$$!; exec 3>"$$work/control"; \
	    printf 'BEGIN; %s;\n' "$$1" >&3; wait_locks "granted AND mode='$$2'" 1; db -c 'NOTIFY nums_effects'; \
	    tries=0; while test "$$(db -c "SELECT count(*) FROM pg_locks WHERE pid=$$owner AND NOT granted")" = 0; do \
	      tries=$$((tries+1)); test "$$tries" -lt 100 || exit 1; sleep 0.02; done; \
	    break_owner; echo 'ROLLBACK;' >&3; exec 3>&-; wait "$$blocker"; await_marker disconnected; recovered; cmp "$$work/replayed" "$$work/pending"; }; \
	  interrupt_locked 'LOCK TABLE public.nums_effects IN ACCESS EXCLUSIVE MODE' AccessExclusiveLock; \
	  interrupt_locked 'SELECT command_id FROM public.nums_effects FOR UPDATE' RowShareLock; test -s "$$work/partial"; \
	  echo "A blocked ledger scan and a blocked delivery both recovered the original receipt."; \
	  reset_markers; pg_ctl -D "$$work/db" -m immediate -w stop; await_marker unavailable; \
	  pg_ctl -D "$$work/db" -o "-h 127.0.0.1 -k $$work -p $$port" -l "$$work/log" -w start; recovered; cmp "$$work/replayed" "$$work/pending"; \
	  echo "PostgreSQL restarted with an outstanding acknowledgement. Command, fingerprint, request, row version, file and receipt agree."; \
	  db -c 'GRANT UPDATE(pending) ON public.nums_effects TO nums_watch; NOTIFY nums_effects'; await_marker applied; \
	  test "$$(pending)" = 0; test "$$current" = "$$(ls -i "$$work/artifacts")"; test "$$(owner_pid)" = "$$owner"; \
	  echo "The open owner recovered an interrupted publication and retried its acknowledgement without rewriting."; \
	  reset_markers; test "$$(db -c "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE usename='nums_watch' AND pid=$$listener")" = t; \
	  await_marker lost; await_marker listening; next=$$(listener_pid); test -n "$$next"; test "$$next" != "$$listener"; test "$$(owner_pid)" = "$$owner"; \
	  run_effect y reversed_live; await_marker reversed; test "$$(pending)" = 0; retired=$$(ls -i "$$work/artifacts"); test "$$retired" != "$$current"; \
	  mv "$$work/notification" "$$work/prior-wake"; db -c "SELECT pg_notify('nums_effects',i::text) FROM generate_series(1,4096) AS i" >/dev/null; \
	  await_marker notification; printf stop >"$$work/stop"; wait "$$watcher"; watcher=; \
	  sed 's/^node //' "$$work/watcher.raw" | ./ck text lens/show-canonical.ck lens/all.ck; \
	  test "$$retired" = "$$(ls -i "$$work/artifacts")"; test "$$rows" = "$$(db -c 'SELECT id,xmin,comment FROM public.reactions ORDER BY id')"; \
	  observe 'applied,applied,reversed,reversed,reversed|2'; echo "Listener restored on the existing work session. Duplicate wakeups preserved files and business rows."; \
	  mv "$$work/stop" "$$work/earlier-stop"; \
	  negative_watch() { reset_markers; printf '%s' "$$work" | ./ck run ground/nums-watch.ck >"$$work/$$1.raw" & watcher=$$!; \
	    await_marker listening; owner=$$(owner_pid); test -n "$$owner"; \
	    if test "$$1" = changed; then db -c "UPDATE public.nums_target SET instance='different'"; else printf stop >"$$work/cancel"; fi; \
	    break_owner; wait "$$watcher"; watcher=; \
	    sed 's/^node //' "$$work/$$1.raw" | ./ck text lens/show-canonical.ck lens/all.ck >"$$work/$$1.view"; cat "$$work/$$1.view"; \
	    grep -Fqx "(list \"$$2\" no)" "$$work/$$1.view"; test "$$retired" = "$$(ls -i "$$work/artifacts")"; }; \
	  negative_watch changed 'wrong destination'; db -c "UPDATE public.nums_target SET instance='$$instance'"; \
	  negative_watch cancel stopped; test "$$(pending)" = 0; test "$$rows" = "$$(db -c 'SELECT id,xmin,comment FROM public.reactions ORDER BY id')"; \
	  echo "NUMS recovered both lost replies, serialized writers and preserved the later edit."
.PHONY: identity-execution
identity-execution: ck
	@set -eu; work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; export CK_NO_BOOT=1 CK_IMAGES=; \
	  run_phase() { { printf "_%s%s\n" "$$1" "$$work"; if [ "$$1" = 0 ] || [ "$$1" = 1 ]; then git ls-files '*.ck'; fi; } | ./ck run ground/nums-package-measure.ck; }; \
	  refuse() { if run_phase "$$1" >"$$work/rejected"; then echo "unexpected execution acceptance $$1"; exit 1; fi; \
	    cmp "$$work/expected" "$$work/rejected"; cmp "$$work/approved" "$$work/HEAD"; }; \
	  for phase in 0 1 2 3 4 5 6 7; do \
	    run_phase "$$phase" >"$$work/$$phase" || { head -c 512 "$$work/$$phase"; exit 1; }; \
	    sed 's/^node //' "$$work/$$phase" | ./ck text lens/show-canonical.ck lens/all.ck; \
	  done; \
	  cp "$$work/HEAD" "$$work/approved"; printf '(fault e.image)' | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/error"; \
	  ./ck run "$$work/error" >"$$work/expected" && exit 1; \
	  refuse 8; refuse 9; \
	  digest=$$(sed -n 's/^node \[#1 \([0-9a-f]*\)\]$$/\1/p' "$$work/6"); test "$${#digest}" = 64; \
	  printf x >>"$$work/$$digest"; refuse 7; \
	  echo "execution identity: cold query, nested edit, restart and rollback agree. Stale owner, wrong result and corrupt history refused."
.PHONY: profile-proofs profile-proofs-installed
profile-proofs: ck
	@{ printf '('; git ls-files '*.ck'; } | CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-package-measure.ck
profile-proofs-installed: ck
	@{ printf ')'; git ls-files '*.ck'; } | CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-package-measure.ck

.PHONY: profile-lowering profile-compiler profile-compiler-calls
profile-lowering: ck
	@{ printf '?'; git ls-files '*.ck'; } | CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-package-measure.ck
profile-compiler: ck
	@CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-compiler-profile.ck </dev/null
profile-compiler-calls: ck
	@printf '!' | CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-compiler-profile.ck

.PHONY: bench-shared plan-bindings expression-bindings profile-shared
profile-shared: ck
	@{ printf ']'; git ls-files '*.ck'; } | CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-package-measure.ck

bench-shared plan-bindings expression-bindings: ck
	@{ printf "%s" "$(if $(filter plan-bindings,$@),|,$(if $(filter expression-bindings,$@),[,;))"; git ls-files "*.ck"; } | CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-package-measure.ck
.PHONY: bench-receipts plan-census plan-sharing
bench-receipts plan-census plan-sharing: ck
	@{ printf '%s' '$(if $(filter plan-census,$@),#,$(if $(filter plan-sharing,$@),^,:))'; git ls-files '*.ck'; } | CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-package-measure.ck
bench-body-execution: ck
	@set -eu; ulimit -t $(LIMIT); { printf '$$'; git ls-files '*.ck'; } | CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-package-measure.ck
bench-route-coverage: ck
	@{ printf '*'; git ls-files '*.ck'; } | CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-package-measure.ck
bench-invocations bench-recording: ck
	@{ printf '%s' '$(if $(filter bench-recording,$@),$(if $(NORMAL_FIRST),},{),$(if $(NORMAL_FIRST),&,%))'; git ls-files '*.ck'; } | CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-package-measure.ck
bench-provenance: ck
	@{ printf '%s' '$(if $(NORMAL_FIRST),<,>)'; git ls-files '*.ck'; } | CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-package-measure.ck
bench-revision-control: ck
	@{ printf '%s' '$(if $(RECORDED_FIRST),=,-)'; git ls-files '*.ck'; } | CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-package-measure.ck
bench-incremental: ck
	@git ls-files '*.ck' | CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-incremental-measure.ck


.PHONY: bench-package-compare
BENCH_RUNS ?= 6
bench-package-compare: ck
	@set -eu; work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; root=$$PWD; \
	  export CK_NO_BOOT=1 CK_IMAGES=; \
	  unpack() { git rev-parse --verify "$$2^{commit}" >/dev/null; mkdir "$$work/$$1"; \
	    git archive "$$2" >"$$work/tree.tar"; tar xf "$$work/tree.tar" -C "$$work/$$1"; \
	    (cd "$$work/$$1" && $(CC) $(CFLAGS) -o ck bootstrap/ck.c $(LDLIBS)); \
	    git ls-tree -r --name-only "$$2" | grep '\.ck$$' >"$$work/$$1.files"; }; \
	  unpack base "$(BENCH_BASE)"; unpack prior "$(BENCH_PRIOR)"; git ls-files '*.ck' >"$$work/current.files"; \
	  for test in nums-package-measure nums-startup-measure; do \
	    ./ck text lens/to-words.ck lens/all.ck < "ground/$$test.ck" > "$$work/source"; \
	    cp "ground/$$test.ck" "$$work/current.$$test"; \
	    for v in base prior; do \
	      (cd "$$work/$$v" && ./ck text lens/to-nodes.ck lens/all.ck < "$$work/source") > "$$work/$$v.$$test"; \
	      (cd "$$work/$$v" && ./ck text lens/to-words.ck lens/all.ck < "$$work/$$v.$$test") | cmp - "$$work/source"; \
	    done; \
	  done; \
	  echo 'run,version,startup_ns,package,bodies,compile_ns,resolve_ns,direct_ns,eager_ns,answers,plans,named,fixtures,direct_setup_ns'; \
	  i=0; while [ "$$i" -lt "$(BENCH_RUNS)" ]; do \
	    case $$((i % 6)) in 0) order='base prior current';; 1) order='current prior base';; \
	      2) order='prior current base';; 3) order='base current prior';; \
	      4) order='current base prior';; 5) order='prior base current';; esac; i=$$((i+1)); \
	    for v in $$order; do \
	      if [ "$$v" = current ]; then dir=$$root; else dir="$$work/$$v"; fi; \
	      start=$$(cd "$$dir" && ./ck text "$$work/$$v.nums-startup-measure"); \
	      case "$$start" in ''|*[!0-9]*) echo "$$start" >&2; exit 1;; esac; \
	      (cd "$$dir" && ./ck text "$$work/$$v.nums-package-measure" <"$$work/$$v.files") >"$$work/data" || { cat "$$work/data" >&2; exit 1; }; \
	      grep -q '^package,bodies,' "$$work/data" && test "$$(wc -l <"$$work/data")" -gt 1 || { cat "$$work/data" >&2; exit 1; }; \
	      tail -n +2 "$$work/data" >"$$work/rows"; cut -d, -f1,9,10 "$$work/rows" >"$$work/results"; \
	      if [ -f "$$work/expected" ]; then cmp "$$work/expected" "$$work/results"; else cp "$$work/results" "$$work/expected"; fi; \
	      sed "s/^/$$i,$$v,$$start,/" "$$work/rows"; \
	    done; done

.PHONY: bench-metal bench-metal-chain
bench-metal-chain: export METAL_CHAIN = yes
bench-metal-chain: bench-metal
bench-metal: ck
	@set -eu; work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; export CK_NO_BOOT=1 CK_IMAGES=; \
	  recipe=$${METAL_RECIPE:-ground/metal-polynomial.ck}; example=$${METAL_CASE:-}; expr=no; samples=no; \
	  case "$$example" in \
	    expressions) expr=yes; defaults='1 16 128';; \
	    '') defaults='1 128 4096 65536';; \
	    *) defaults='1 128 4096'; recipe="$$work/example.ck"; \
	       printf %s "$$example" | ./ck text ground/metal-programs.ck 3</dev/null > "$$recipe" || { cat "$$recipe" >&2; exit 1; };; \
	  esac; chain=$${METAL_CHAIN:-no}; lanes=$${METAL_LANES:-$$defaults}; \
	  case "$$chain" in yes) test "$$expr" = no || { echo "the expression compiler uses a text batch" >&2; exit 1; }; \
	    ./ck text ground/metal-chain-input.ck < "$$recipe" > "$$work/chain.ck"; recipe="$$work/chain.ck";; no) ;; *) exit 1;; esac; \
	  rounds=$${METAL_ROUNDS:-6}; mounted=$${METAL_RESIDENT:-yes}; \
	  case "$$mounted" in yes|no) ;; *) echo "METAL_RESIDENT takes yes or no" >&2; exit 1;; esac; \
	  for n in $$lanes "$$rounds"; do case "$$n" in ''|*[!0-9]*) exit 1;; esac; test "$$n" -gt 0; done; \
	  case "$$example" in lens|lens.hexval|emit.*) samples=yes;; esac; \
	  printf '(seq (note "chain" %s) (note "expressions" %s) (note "samples" %s) (note "resident" %s) (note "rounds" %s) (note "sizes" (tuple %s)))' "$$chain" "$$expr" "$$samples" "$$mounted" "$$rounds" "$$lanes" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/config"; \
	  if [ "$$expr" = yes ]; then \
	    $(METAL_EXPRESSIONS); \
	    ./ck text ground/metal-measure.ck "$$work/config" 3<"$$work/expressions.metallib"; \
	  else \
	    $(call metal_word_library,$$recipe,$$work/kernel); \
	    inputs=/dev/null; if [ "$$samples" = yes ]; then inputs="$$work/inputs"; \
	      printf %s "$$example" | ./ck text ground/metal-programs.ck "$$work/config" 3</dev/null > "$$inputs"; fi; \
	    ./ck text ground/metal-measure.ck "$$work/config" < "$$recipe" 3<"$$work/kernel.metallib" 4<"$$inputs"; \
	  fi

metal-image: ck
	@set -eu; $(SAID) : "$${METAL_RECIPE:?set METAL_RECIPE to a NUMS function or Form recipe}" "$${METAL_INPUTS:?set METAL_INPUTS to a list of byte leaves}" "$${METAL_IMAGE:?set METAL_IMAGE to the output path}"; \
	  work=$(scratch_dir); out=; trap 'rm -rf "$$work"; if [ -n "$$out" ]; then rm -f "$$out"; fi' EXIT; \
	  library=$${METAL_LIBRARY:-}; \
	  if [ -z "$$library" ]; then \
	    $(call metal_word_library,$$METAL_RECIPE,$$work/kernel); \
	    library="$$work/kernel.metallib"; \
	  fi; \
	  out=$$(mktemp "$$METAL_IMAGE.XXXXXX"); \
	  set -- "$$METAL_RECIPE" "$$METAL_INPUTS" "$$library"; \
	  if [ -n "$$METAL_APPLICATION" ]; then set -- "$$@" "$$METAL_APPLICATION"; fi; \
	  printf '%s\n' "$$@" | ./ck text nums/metal-pack.ck > "$$out" || { cat "$$out" >&2; exit 1; }; \
	  mv -f "$$out" "$$METAL_IMAGE"

# The image flow runs cold, as the reference, then saves its start at rest and is entered from that image: the replies are the same bytes.
# Select the native executable or build the other runnable macOS ABI from the same bootstrap.
define darwin_test_runner
runner=./ck; if [ "$$cpu" != "$$(uname -m)" ]; then \
  runner="$$work/$$cpu/ck"; mkdir -p "$$work/$$cpu"; \
  for part in form ice region; do ln -s "$$PWD/$$part" "$$work/$$cpu/$$part"; done; \
  $(CC) -arch $$cpu $(CFLAGS) -Wl,-adhoc_codesign -o "$$runner" bootstrap/ck.c || exit 1; fi
endef

check-image: seed-run
	@set -e; $(SAID) $(ends_started); root=$$PWD; work=$(scratch_dir); images=$(IMAGES); trap 'ends $$$$; $(leaves); rm -rf "$$work" "$$images"' EXIT; mkdir "$$work/run"; \
	  ./ck text nums/pack.ck < ground/nums-image.ck > "$$work/run/image"; \
	  ./ck text ground/nums-requests.ck > "$$work/requests"; test -s "$$work/requests"; \
	  ./ck text ground/nums-native-requests.ck >> "$$work/requests"; export CK_IMAGES="$$images"; mkdir -p "$$images"; \
	  (cd "$$work/run" && CK_IMAGES= "$$root/seed-run" image) < "$$work/requests" > "$$work/cold"; \
	  (cd "$$work/run" && "$$root/seed-run" image) < "$$work/requests" > "$$work/replies"; saved=$$(ls -i "$$images"); test -n "$$saved"; \
	  (cd "$$work/run" && "$$root/seed-run" image) < "$$work/requests" > "$$work/warm"; \
	  cmp -s "$$work/cold" "$$work/replies" && cmp -s "$$work/cold" "$$work/warm" && [ "$$saved" = "$$(ls -i "$$images")" ] || { echo "image: the replies of a start entered from its image differ from a cold start's, or it was not entered"; exit 1; }; \
	  mkdir -p "$$work/two/run" "$$work/two/ice" "$$work/two/region" "$$work/two/form"; cp seed-run "$$work/two/"; cp ice/port.ck ice/seed.ck "$$work/two/ice/"; cp region/rest.ck region/save.ck region/index.ck region/places.ck "$$work/two/region/"; cp form/nodes.ck "$$work/two/form/"; cp "$$work/run/image" "$$work/two/run/"; \
	  (cd "$$work/two/run" && "$$work/two/seed-run" image) < "$$work/requests" > "$$work/two/warm"; \
	  cmp -s "$$work/cold" "$$work/two/warm" && [ "$$saved" = "$$(ls -i "$$images")" ] || { echo "image: a second checkout of the same content did not enter the first one's image, or replied other bytes"; exit 1; }; \
	  got=$$(./ck run ground/nums-replies.ck < "$$work/replies"); \
	  [ "$$got" = 'node #33' ] || { echo "image replies differed: $$got"; exit 1; }; \
	  [ "$$(./ck run ground/resident-owners.ck)" = 'node #33' ]; \
	  tail -c 97 "$$work/run/image" | ./ck text translation/digest-stdin.ck > "$$work/root"; [ "$$(./ck text translation/hex-stdin.ck < "$$work/root")" = "$$(tail -c 97 "$$work/run/image" | shasum -a 256 | cut -c1-64)" ] || { echo "image: Form's digest of the image's root differs from shasum's"; exit 1; }; test "$$(wc -c < "$$work/root" | tr -d ' ')" = 32; \
	  { printf '\000'; cat "$$work/root"; } | (cd "$$work/run" && CK_IMAGES= "$$root/seed-run" image) > "$$work/big"; \
	  [ "$$(head -c 1 "$$work/big" | od -An -tu1 | tr -d ' ')" = 1 ] && head -c 33 "$$work/big" | tail -c 32 | cmp -s - "$$work/root" && tail -c +38 "$$work/big" | cmp -s - "$$work/run/image" || { echo "image: the reply naming the image's own root is not the image, as the reference freezes it"; exit 1; }; \
	  { printf '\000'; head -c 32 /dev/zero; } | (cd "$$work/run" && CK_IMAGES= "$$root/seed-run" image) > "$$work/missing"; \
	  [ "$$(head -c 1 "$$work/missing" | od -An -tu1 | tr -d ' ')" = 2 ] && [ "$$(wc -c < "$$work/missing" | tr -d ' ')" = 90 ] || { echo "image: an id no node has is not answered by a refusal, and the next request waited for"; exit 1; }; \
	  printf 'not an image' > "$$work/run/refused"; rc=0; (cd "$$work/run" && CK_IMAGES= "$$root/seed-run" refused) < /dev/null > "$$work/refusal" || rc=$$?; \
	  [ "$$rc" = 1 ] && [ "$$(head -c 1 "$$work/refusal" | od -An -tu1 | tr -d ' ')" = 2 ] && [ "$$(wc -c < "$$work/refusal" | tr -d ' ')" = 90 ] || { echo "image: a file that is no image is not answered once by a refusal, and left with 1"; exit 1; }; \
	  rc=0; { printf '\001'; head -c 5 /dev/zero; } | (cd "$$work/run" && CK_IMAGES= "$$root/seed-run" image) > "$$work/short" || rc=$$?; \
	  [ "$$rc" = 1 ] && [ "$$(head -c 1 "$$work/short" | od -An -tu1 | tr -d ' ')" = 2 ] && [ "$$(wc -c < "$$work/short" | tr -d ' ')" = 90 ] || { echo "image: a request cut short is not refused, and the port left with 1"; exit 1; }; \
	  for part in policy first second; do printf %s "$$part" | ./ck text ground/resident-case.ck > "$$work/$$part"; done; \
	  mkfifo "$$work/turns" "$$work/returns"; asked=/ck.asked.$$$$; trap '$(call fb,drop '$$asked') > /dev/null 2>&1; $(call fb,drop '$$asked'.plant) > /dev/null 2>&1; ends $$$$; rm -rf "$$work" "$$images"' EXIT; \
	  (cd "$$work/run" && CK_FB=$$asked exec "$$root/seed-run" image) <"$$work/turns" >"$$work/returns" & worker=$$!; \
	  exec 5>"$$work/turns" 6<"$$work/returns"; \
	  for part in first second; do ./ck text resident/call.ck 3<"$$work/policy" 4<"$$work/$$part" <&6 >"$$work/$$part.out"; \
	    [ $$part = second ] || between=$$(printf '%s\nbetween' $$asked | ./ck run ground/asked-worker.ck 5>&- 6<&-); done; \
	  exec 5>&- 6<&-; wait "$$worker"; \
	  [ "$$(printf verify | ./ck text ground/resident-case.ck 3<"$$work/first.out" 4<"$$work/second.out")" = '#33' ]; \
	  [ "$$between" = 'node (#16 #33 #33 #33)' ] || { echo "image: the worker waiting between its turns, asked through its region, did not answer what it holds: $$between"; exit 1; }; \
	  mkfifo "$$work/parked"; \
	  printf '%s\nplant' $$asked.plant > "$$work/plant"; \
	  CK_FB=$$asked.plant ./ck run ground/asked-worker.ck < "$$work/plant" > /dev/null 7>"$$work/parked" & plant=$$!; \
	  [ "$$(dd bs=1 count=1 < "$$work/parked" 2>/dev/null)" = p ] || { echo "image: worker did not signal readiness"; exit 1; }; \
	  planted=$$(printf '%s\nplanted' $$asked.plant | ./ck run ground/asked-worker.ck); kill $$plant; wait $$plant 2> /dev/null || :; \
	  [ "$$planted" = 'node (#16 #33 #33)' ] || { echo "image: a run that takes no step, asked, did not leave a note that its ask was not taken, the request taken back: $$planted"; exit 1; }; \
	  $(call fb,drop $$asked) > /dev/null 2>&1; $(call fb,drop $$asked.plant) > /dev/null 2>&1; \
	  echo "image: the standalone runtime answered by content id from a directory containing only the image, cold and entered from its start saved at rest, the same bytes; a second checkout, its own executable folder and directory, entered that image and replied the same bytes; the reply naming the image's own root is the image file, an id no node has is refused and the next request read, and a request cut short is refused and the port leaves with 1"; \
	  if ./ck text ground/paths.ck ground/for-host.ck | grep -Fxq ground/host-refused.ck; then \
	    name=/ck.image.$$$$; trap 'rc=$$?; set +e; ends '$$$$'; $(call fb,drop '$$name') 2>/dev/null; rm -rf "$$work" "$$images"; exit $$rc' EXIT; idof() { printf '(#78 #%s)' $$1 | $(NODES) | ./ck text /dev/stdin; }; \
	    ./ck text share/pack.ck < ground/nums-image.ck > "$$work/member"; \
	    { printf '\003'; idof 16; idof 77; idof 78; idof 79; } > "$$work/part"; ./seed-run "$$work/member" < "$$work/part" > "$$work/part.reply"; \
	    { printf '\001'; idof 16; dd if="$$work/part.reply" bs=1 skip=1 count=32 2>/dev/null; } > "$$work/holder"; \
	    cat "$$work/requests" "$$work/part" "$$work/holder" | ./seed-run "$$work/member" > "$$work/alone"; \
	    { $(call joined,$$name); cat "$$work/requests" "$$work/part" | CK_SHARE=$$name CK_SHARE_BYTES=67108864 ./seed-run "$$work/member" > "$$work/second"; cat "$$work/holder"; } | \
	      CK_SHARE=$$name CK_SHARE_BYTES=67108864 ./seed-run "$$work/member" > "$$work/first"; \
	    cat "$$work/second" "$$work/first" | cmp -s - "$$work/alone" || { echo "image: two members of one substrate did not reply what the port alone replies"; exit 1; }; \
	    ! $(call shown,$$name) > /dev/null 2>&1 || { echo "image: the substrate outlived its members"; exit 1; }; \
	    echo "image: two ports that are members of one substrate replied, between them, byte for byte what one alone replies, also where a node lies in a lower lane than its part"; \
	  fi; \
	  got=$$(./ck run ground/account-claims.ck); \
	  case "$$got" in 'node (#16 #33 [#4] '*) ;; *) echo "account: the claims of every kind of owner on every slot (empty, live, standing, expired, dead, recycled), answered by the real account, differ from a plain reference, or a planted wrong reference went unseen: $$got"; exit 1;; esac; \
	  echo "account: every combination of claims, as held by the account and as counted by a plain reference, agree; each of two planted wrong references differs; every order of two claimants' steps, a slot freed between them, gave the free places exactly once, and two planted wrong rules did not; beside a claimant of the earlier build no order granted more than there is; askers of unlike sizes are given places as first fit in slot order gives them; an asker that died or outlived its lease is passed over; empty, lifecycle, renewal, failure, expiry and capacity are pinned: $$got"; \
	  account=/ck.account.$$$$; holder=0; trap 'if [ "$$holder" != 0 ]; then kill -9 $$holder 2>/dev/null || true; fi; $(call fb,drop $$account) > /dev/null 2>&1 || true; ends $$$$; $(leaves); rm -rf "$$work" "$$images"' EXIT; \
	  arow() { printf '(seq (note "account" "%s") (note "marker" "%s/held") %s)' "$$account" "$$work" "$$2" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/where-$$1"; }; \
	  marked() { ticks=0; while [ ! -s "$$work/held" ] && [ "$$ticks" -lt 100 ]; do sleep 0.1; ticks=$$((ticks + 1)); done; test -s "$$work/held"; }; \
	  little() { h=$$1; case "$$h" in ''|*[!0-9a-f]*) return 1;; esac; [ $$(($${#h} % 2)) -eq 0 ] || return 1; \
	    r=; while [ -n "$$h" ]; do p=$${h%$${h#??}}; r=$$p$$r; h=$${h#??}; done; printf %s "$$r"; }; \
	  number() { case "$$1" in 'node [#4]') echo 0;; 'node [#4 '*']') n=$${1#*'#4 '}; n=$$(little "$${n%]}") || return 1; echo $$((0x$$n));; \
	    *) echo "account: expected an integer, got $$1" >&2; return 1;; esac; }; \
	  arow see '(note "lease" 300000000)'; \
	  arow weights '(seq (note "role" "weights") (note "bytes" 4096) (note "renew" yes) (note "lease" 300000000))'; \
	  arow sleeper '(seq (note "role" "weights") (note "bytes" 4096) (note "renew" no) (note "lease" 300000000))'; \
	  arow fill '(note "role" "fill")'; \
	  seen() { ./ck run ground/account-show.ck "$$work/where-see"; }; \
	  got=$$(seen); test "$$got" = 'node (#16 [#4] ^1 ^1)' || { echo "account: an account nobody has claimed from answers $$got"; exit 1; }; \
	  ./ck run ground/account-worker.ck "$$work/where-weights" > "$$work/worker.out" 2>&1 & holder=$$!; marked; \
	  got=$$(seen); test "$$got" = 'node (#16 [#4 0010] [#4 01] [#4 02])' || { echo "account: a worker alive does not hold its memory and the GPU of its turn, another process sees $$got"; exit 1; }; \
	  claims=$$($(call fb,account $$account)); \
	  for row in "2 amount 4096" "3 amount 1"; do printf '%s\n' "$$claims" | grep -q " pid $$holder resource $$row lease " || { echo "fb account: missing $$row for $$holder in $$claims"; exit 1; }; done; \
	  sleep 1; got=$$(seen); test "$$got" = 'node (#16 [#4 0010] [#4 01] [#4 02])' || { echo "account: a worker that renews lost a claim after the lease ran out: $$got"; exit 1; }; \
	  kill -9 $$holder; wait $$holder 2>/dev/null || true; holder=0; \
	  got=$$(seen); test "$$got" = 'node (#16 [#4] ^1 ^1)' || { echo "account: a worker killed left claims behind: $$got"; exit 1; }; \
	  rm -f "$$work/held"; ./ck run ground/account-worker.ck "$$work/where-sleeper" > "$$work/worker.out" 2>&1 & holder=$$!; marked; sleep 1; \
	  got=$$(seen); test "$$got" = 'node (#16 [#4 0010] [#4] [#4 01])' || { echo "account: a lease that is not renewed neither ran out for the GPU nor left the memory standing: $$got"; exit 1; }; \
	  kill -9 $$holder; wait $$holder 2>/dev/null || true; holder=0; rm -f "$$work/held"; \
	  echo "account: another process sees a worker's memory and the GPU of its turn while it lives and renews, sees the GPU claim go when its lease runs out and everything go when it is killed, and an account nobody claimed from empty"; \
	  mkfifo "$$work/a-to-b" "$$work/b-to-a"; \
	  race() { arow race$$1 "(seq (note \"role\" \"race\") (note \"rounds\" 16) (note \"old\" $$1))"; \
	    ./ck run ground/account-worker.ck "$$work/where-race$$1" 3>"$$work/a-to-b" 4<"$$work/b-to-a" > "$$work/race.a" 2>&1 & first=$$!; \
	    ./ck run ground/account-worker.ck "$$work/where-$${2:-race$$1}" 4<"$$work/a-to-b" 3>"$$work/b-to-a" > "$$work/race.b" 2>&1 & second=$$!; \
	    rc=0; wait $$first || rc=$$?; wait $$second || rc=$$?; if [ $$rc -ne 0 ]; then cat "$$work/race.a" "$$work/race.b" >&2; exit $$rc; fi; a=$$(number "$$(cat "$$work/race.a")"); b=$$(number "$$(cat "$$work/race.b")"); won=$$(( (a ^ b) == 65535 && (a & b) == 0 )); none=$$(( (a | b) == 0 )); }; \
	  rm -f "$$work/held"; ./ck run ground/account-worker.ck "$$work/where-fill" > "$$work/worker.out" 2>&1 & holder=$$!; marked; \
	  race no; test "$$won" = 1 || { echo "account: with one place left on the GPU two processes asking at once, in 16 rounds, did not each round give it to exactly one: $$a $$b"; exit 1; }; \
	  arow stall '(seq (note "role" "race") (note "rounds" 16) (note "old" no) (note "stall" 20))'; \
	  race no stall; test "$$won" = 1 || { echo "account: with one place left and one process not scheduled for 20 ms between asking and deciding, 16 rounds did not each go to exactly one: $$a $$b"; exit 1; }; \
	  race yes; test "$$none" = 1 ||{ echo "account: the old rule (both take, both look, both give back) did not leave every round without a winner: $$a $$b"; exit 1; }; \
	  kill -9 $$holder; wait $$holder 2>/dev/null || true; holder=0; \
	  echo "account: with one place left, two processes synchronizing their requests in 16 rounds were given it, each round, to exactly one, also with one of them not scheduled for 20 ms after asking; the old rule (both take, both look, both give back) left every round without one"; \
	  if [ "$$(uname -s)" = Darwin ] && xcrun -sdk macosx metal -v >/dev/null 2>&1; then \
	    printf '(has-target metal-map64)' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/target"; \
	    gpu=$$(./ck run "$$work/target" host/metal-all.ck); case "$$gpu" in 'node #32') exit 0;; 'node #33') ;; *) echo "$$gpu"; exit 1;; esac; \
	    $(MAKE) --no-print-directory gpu-queue; \
	    $(MAKE) --no-print-directory metal-image METAL_RECIPE=ground/metal-polynomial.ck METAL_INPUTS=ground/metal-vectors.ck METAL_APPLICATION=ground/metal-application.ck METAL_IMAGE="$$work/run/image"; \
	    ./ck text nums/matvec-source.ck > "$$work/matvec.metal"; ./ck text nums/decoder-source.ck > "$$work/decoder.metal"; \
	    xcrun -sdk macosx metal -std=macos-metal2.4 -fno-fast-math -ffp-contract=off -c "$$work/matvec.metal" -o "$$work/matvec.air"; \
	    xcrun -sdk macosx metal -std=macos-metal2.4 -fno-fast-math -ffp-contract=off -c "$$work/decoder.metal" -o "$$work/decoder.air"; \
	    xcrun -sdk macosx metallib "$$work/matvec.air" "$$work/decoder.air" -o "$$work/matvec.metallib"; \
	    outside=; if [ -f "$(DECODER_OUTSIDE)" ]; then $(DECODER_KERNELS); \
	      printf '%s' '(seq (step (read (file "nums/access.ck"))) (nums.member-access metal.model 0 (nums.member-access list 3 (nums.member-access nums.image 1 (read (file "/dev/stdin"))))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/library-of"; \
	      ./ck text "$$work/library-of" < "$(DECODER_OUTSIDE)" > "$$work/given.metallib"; printf %s "$$work/given.metallib" > "$$work/given-path"; \
	      printf '(list yes %s)' "$$names" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/only"; \
	      ./ck text model/library-modules.ck 3<"$$work/given-path" 4<"$$work/only" > "$$work/outside.a"; xcrun -sdk macosx metallib "$$work/outside.a" -o "$$work/outside.metallib"; \
	      outside="(note \"outside\" \"$$work/outside.metallib\")"; fi; \
	    ln "$$work/matvec.metallib" "$$work/run/matvec.metallib"; \
	    ./ck text ground/metal-requests.ck > "$$work/requests"; \
	    metal_run() { (cd "$$work/run" && { if [ -n "$$3" ]; then export CK_FB="$$3"; else unset CK_FB; fi; } && CK_IMAGES="$$2" "$$root/seed-run" image) < "$$work/requests" > "$$work/$$1"; }; \
	    mkdir -m 700 "$$work/metal-cache"; metal_run cold "" ""; metal_run replies "$$work/metal-cache" ""; \
	    ( reg=/ck.enter.$$$$; trap '$(call fb,drop $$reg) >/dev/null 2>&1 || :' EXIT; \
	      metal_run warm "$$work/metal-cache" "$$reg"; \
	      entered=$$(printf 'region("%s") saved("start-counts")\n' "$$reg" | ./ck text nums/ask.ck | cut -f1); \
	      [ "$$entered" = 1 ] || { echo "Metal: expected one image entry, got $$entered"; exit 1; }; \
	      declined=$$(printf 'region("%s") saved("declined")\n' "$$reg" | ./ck text nums/ask.ck); \
	      coded=$$(printf 'region("%s") area("bindings") [.entry word = "stream.word"] {.uses, .ran}\n' "$$reg" | ./ck text nums/ask.ck); \
	      [ -z "$$declined" ] && printf '%s\n' "$$coded" | awk -F'\t' '$$1 > 0 && $$1 == $$2 { n++ } END { exit n != 1 }' || { \
	        echo "Metal: the code the image carries, its checks written again where it was entered, did not answer stream.word at each call there (calls, by code: $$coded; declined: $$declined)"; exit 1; } ); \
	    for response in replies warm; do cmp "$$work/cold" "$$work/$$response" || { \
	      echo "Metal: $$response differed from cold"; for sample in cold "$$response"; do ./ck run ground/metal-replies.ck < "$$work/$$sample" | head -c 320; echo; done; exit 1; }; done; \
	    got=$$(./ck run ground/metal-replies.ck < "$$work/replies"); test "$$got" = 'node #33' || { echo "Metal replies differed: $$got"; exit 1; }; \
	    echo "Metal: direct, attached and batched calls by ID agree with NUMS frames, cold and entered from the image of the start that loads them, the device opened after"; \
	    printf '(note "rounds" %s)' "$(METAL_ROUNDS)" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/rounds"; \
	    ./ck text ground/metal-operators.ck </dev/null > "$$work/operators.metal" || { cat "$$work/operators.metal"; exit 1; }; \
	    $(METAL_EXPRESSIONS); \
	    export CK_METAL_CACHE="$$work/placements"; \
	    programs='lens lens.hexval emit.jump-kind emit.disp emit.fits loops arguments tail checked recursive control guard constant predicate mixed identity recurrence chain'; \
	    ! printf unclosed | ./ck text ground/metal-programs.ck 3</dev/null > "$$work/unclosed" || { echo "Metal: a program that holds a name no row closes was not refused"; exit 1; }; \
	    why=$$(sed 's/^[a-z]* //' "$$work/unclosed" | ./ck text lens/show-canonical.ck lens/all.ck); case "$$why" in *"no row given to it closes"*"(held lens.separator)"*) ;; *) echo "Metal: the refusal of a program that holds a name no row closes does not name it: $$why"; exit 1;; esac; \
	    for program in $$programs; do \
	      printf %s "$$program" | ./ck text ground/metal-programs.ck 3</dev/null > "$$work/$$program.ck" || { echo "Metal: the program $$program was not made: $$(sed 's/^[a-z]* //' "$$work/$$program.ck" | ./ck text lens/show-canonical.ck lens/all.ck)"; exit 1; }; \
	      $(call metal_word_library,$$work/$$program.ck,$$work/$$program); \
	    done; \
	    xcrun -sdk macosx metal -std=macos-metal2.4 -c "$$work/operators.metal" -o "$$work/operators.air"; xcrun -sdk macosx metallib "$$work/operators.air" -o "$$work/operators.metallib"; \
	    xcrun -sdk macosx metal -std=macos-metal2.4 -ffast-math -ffp-contract=fast -c "$$work/matvec.metal" -o "$$work/fused.air"; xcrun -sdk macosx metallib "$$work/fused.air" -o "$$work/fused.metallib"; \
	    printf '(seq (note "dir" "%s/") (note "fused" "%s") %s)' "$$work" "$$work/fused.metallib" "$$outside" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/matvec-where"; \
	    peer=./ck; for cpu in arm64 x86_64; do \
	      if ! arch -$$cpu /usr/bin/true 2>/dev/null; then echo "matvec: $$cpu unavailable"; continue; fi; \
	      $(darwin_test_runner); if [ "$$runner" != ./ck ]; then peer="$$runner"; fi; \
	      case "$$runner" in /*) image_runner=$$runner;; *) image_runner="$$root/$$runner";; esac; \
	      (cd "$$work/run" && CK_IMAGES= "$$image_runner" execute image) < "$$work/requests" > "$$work/reply-$$cpu"; \
	      cmp "$$work/replies" "$$work/reply-$$cpu" || { echo "Metal: $$cpu image replies differ from seed-run"; exit 1; }; \
	      holds=/ck.holds.$$cpu.$$$$; got=$$(CK_NO_BOOT=1 CK_FB=$$holds "$$runner" run ground/metal-holds.ck "$$work/rounds" < "$$work/run/image"); test "$$got" = 'node (#16)' || { echo "Metal: $$cpu maps or release after a fault differed: $$got"; $(call fb,show $$holds) | sed '/^areas/,/^activation /{/^activation /!d;}' | head -60 | cut -c1-240; echo "kept: make -s fb DO='show $$holds'"; exit 1; }; $(call fb,drop $$holds) > /dev/null; \
	      echo "Metal: $$cpu by-ID replies, live CPU/GPU switches, A/B mismatch, fallback records and release after a fault agree"; \
	      got=$$(CK_NO_BOOT=1 "$$runner" run ground/metal-operators.ck < "$$work/operators.metallib") || { echo "Metal: $$cpu word map failed: $$got"; exit 1; }; \
	      case "$$got" in 'node (#16 [#4 '*'] (#16))') ;; *) echo "Metal: $$cpu word map, checked errors or dispatch differed: $$got"; exit 1;; esac; \
	      echo "Metal: $$cpu native and GPU word operators agree with frames without a fallback on valid lanes (coverage, differences: $$got)"; \
	      got=$$(CK_NO_BOOT=1 "$$runner" run ground/metal-expressions.ck < "$$work/expressions.metallib") || { echo "Metal: $$cpu expression batch failed: $$got"; exit 1; }; \
	      case "$$got" in 'node (#16 [#4 '*'] (#16))') ;; *) echo "Metal: $$cpu language or compiler differences: $$got"; exit 1;; esac; \
	      echo "Metal: $$cpu expression trees, machine code and results agree (coverage, differences: $$got)"; \
	      for program in $$programs; do \
	        got=$$(printf %s "$$program" | "$$runner" run ground/metal-programs.ck 3<"$$work/$$program.metallib") || { echo "Metal: $$cpu $$program failed: $$got"; exit 1; }; \
	        case "$$got" in 'node (#16 [#4 '*'] (#16))') ;; *) echo "Metal: $$cpu $$program differences or unexpected events: $$got"; exit 1;; esac; \
	      done; \
	      got=$$(printf chain-restore | "$$runner" run ground/metal-programs.ck 3<"$$work/chain.metallib") || { echo "Metal: $$cpu restore failed: $$got"; exit 1; }; \
	      case "$$got" in 'node (#16 [#4 '*'] (#16))') ;; *) echo "Metal: $$cpu restored scheduling differences: $$got"; exit 1;; esac; \
	      echo "Metal: $$cpu NUMS procedures and Form recipes agree across live switches and a restart, including lens and compiler inputs"; \
	      got=$$(CK_NO_BOOT=1 "$$runner" run ground/matvec-pair.ck "$$work/matvec-where" < "$$work/matvec.metallib"); \
	      case "$$got" in 'node (#16 #33 '*) ;; *) echo "matvec: $$cpu CPU, Metal, admission or planted error differed: $$got"; exit 1;; esac; \
	      echo "matvec: $$cpu CPU and Metal match the reference, detect planted errors and respect admission; a resident turn past its deadline is not committed and its CPU form answers, a turn held behind an uncommitted command is said late and keeps its GPU claim until it returns, and the turn and its CPU form answer the same over the edges of its inputs while a planted form differs; the mask, Float16 and Q8_0 kernels and their CPU forms answer the same over the edges of their inputs, subnormals flushed, while planted forms differ, and a decoder turn made late answers through them with the device's token: $$got"; \
	    done; \
	    account=/ck.matvec.$$$$; holder=0; trap 'if [ "$$holder" != 0 ]; then kill -9 $$holder 2>/dev/null || true; fi; ends $$$$; $(leaves); rm -rf "$$work" "$$images"' EXIT; \
	    row() { printf '(seq (note "shared fixture" yes) (note "dir" "%s/") (note "fused" "%s") (note "account" "%s") (note "marker" "%s/held") %s)' "$$work" "$$work/fused.metallib" "$$account" "$$work" "$$2" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/where-$$1"; }; \
	    row hold '(note "role" "holder")'; row cpu '(note "expect" "cpu")'; row gpu '(note "expect" "gpu")'; row any '(note "expect" "any")'; row refuse '(seq (note "expect" "any") (note "refuse" yes))'; row last '(seq (note "expect" "late") (note "patience" 1) (note "learn" yes))'; \
	    row before '(seq (note "measure" 2) (note "expect" "none"))'; row after '(seq (note "measure" 2) (note "expect" "slower") (note "drop" yes))'; \
	    ./ck run ground/account-hold.ck "$$work/where-hold" > "$$work/hold.out" 2>&1 & holder=$$!; ticks=0; \
	    while [ ! -s "$$work/held" ] && [ "$$ticks" -lt 100 ]; do sleep 0.1; ticks=$$((ticks + 1)); done; test -s "$$work/held"; \
	    got=$$(CK_NO_BOOT=1 "$$peer" run ground/matvec-pair.ck "$$work/where-cpu" < "$$work/matvec.metallib") || { echo "matvec: the run with the GPU held by another process faulted: $$(printf '%s' "$$got" | sed 's/^fault //' | ./ck text lens/show-canonical.ck lens/all.ck)"; exit 1; }; \
	    case "$$got" in 'node (#16 #33 '*) ;; *) echo "matvec: with four live claims on the GPU held by another process the chooser did not leave every call to the CPU, or an answer differed: $$got"; $(HOST_SAID); exit 1;; esac; \
	    kill -9 $$holder; wait $$holder 2>/dev/null || true; holder=0; \
	    got=$$(CK_NO_BOOT=1 "$$peer" run ground/matvec-pair.ck "$$work/where-gpu" < "$$work/matvec.metallib") || { echo "matvec: the run after the holder was killed faulted: $$(printf '%s' "$$got" | sed 's/^fault //' | ./ck text lens/show-canonical.ck lens/all.ck)"; exit 1; }; \
	    case "$$got" in 'node (#16 #33 '*) ;; *) echo "matvec: after the holder was killed its claims were not dropped and the GPU was not used, or an answer differed: $$got"; $(HOST_SAID); exit 1;; esac; \
	    ./ck run ground/matvec-pair.ck "$$work/where-any" < "$$work/matvec.metallib" > "$$work/two.a" & first=$$!; \
	    CK_NO_BOOT=1 "$$peer" run ground/matvec-pair.ck "$$work/where-refuse" < "$$work/matvec.metallib" > "$$work/two.b" & second=$$!; \
	    wait $$first; wait $$second; \
	    for two in a b; do got=$$(cat "$$work/two.$$two"); case "$$got" in 'node (#16 #33 '*) ;; *) echo "matvec: two processes at once on one account, answers differed: $$got"; exit 1;; esac; done; \
	    got=$$(./ck run ground/account-show.ck "$$work/where-before"); \
	    case "$$got" in 'node (#16 #33 '*) ;; *) echo "matvec: before any process learned, the account already held a measure of the GPU (yes or no, scale, calls): $$got"; exit 1;; esac; \
	    got=$$(./ck run ground/matvec-pair.ck "$$work/where-last" < "$$work/matvec.metallib"); \
	    case "$$got" in 'node (#16 #33 '*) ;; *) echo "matvec: with a patience of 1 ns (the row matvec.patience) a call the device had not finished was not answered by the CPU with the reference's bytes, or the account was not left empty, or its region did not say each late call and give back what a late command held (yes or no, calls that needed no device, calls the CPU answered, dropped, calls that waited out the bound, late on the device, refused before the device ran, returned, given back): $$got"; exit 1;; esac; late=$$got; \
	    got=$$(./ck run ground/account-show.ck "$$work/where-after"); \
	    case "$$got" in 'node (#16 #33 '*) ;; *) echo "matvec: after another process's calls waited out their bound, a third process did not read the GPU's scale risen above as predicted in the account, or it was not dropped (yes or no, scale, calls): $$got"; exit 1;; esac; slower=$$got; \
	    printf '\000\064\000\000\000\070\000\000\000\074\000\000\000\100\000\000' > "$$work/metal-decode-matrix.bin"; \
	    printf '(seq (note "matrix" "%s"))' "$$work/metal-decode-matrix.bin" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/metal-decode-where"; \
	    got=$$(CK_FB=/ck.metaldecode.$$$$ ./ck run ground/model-metal-live.ck "$$work/metal-decode-where" < "$$work/matvec.metallib"); \
	    out=$$($(call fb,show /ck.metaldecode.$$$$) 2>/dev/null | grep '^outcome'); $(call fb,drop /ck.metaldecode.$$$$) >/dev/null 2>&1 || true; \
	    case "$$got" in 'node (#16 [#2 66656174757265] [#2 6d6574616c2d686f73742d6465636f64652d68656c64] [#4 03] #33 [#2 6d6574616c2d6c6976652d64657074682d68656c64])') ;; *) echo "metal-live-depth live: $$got"; exit 1;; esac; \
	    echo "$$out" | grep -q 'feature' || { echo "metal-live-depth live: FB outcome missing feature ($$out)"; exit 1; }; \
	    echo "$$out" | grep -q 'metal-live-depth-held' || { echo "metal-live-depth live: FB outcome missing depth ($$out)"; exit 1; }; \
	    echo "matvec: chosen by the live account across processes: with the GPU held by another process every call went to the CPU, with its claimant killed every call was given to the GPU (one that waited out its bound answered by the CPU), two processes at once on one account gave the reference bytes, the second with the device's memory refused (e.declined) answering every call that needed the device by the CPU with the reference bytes and no call waited out, with a patience of 1 ns every call the device had not finished by its bound was answered by the CPU with the reference bytes ($$late), and a third process read the GPU's scale in the account risen from none to above as predicted by those late calls ($$slower) and dropped it; Metal 4x2 fill→host-decode selected feature with fuse-before-dispatch and framebuffer depth: $$got"; \
	  fi

# The door to a local peer, (file path request), is held against a peer nc stands on a unix socket.
# Bound each counter sample at the offered limit. Listing processes or costs may take
# time; a delayed observer must never allocate a new counter value for every addition.
# A plain run fills the folders first, so the run to ask starts from its files with the kept leaves there while the asker enters its
# image: the order in which an ask reached the run inside its start. The asker's start is saved before the run to ask begins, so each
# ask enters it. The run ends only when the last ask notes ground.live-done, so it is going whatever the load, and it sleeps between its additions
# while it waits. It may end before that last ask has read its answer, so there a run that ended counts as one, and its outcome, read next, says
# whether it was whole. fb show sees the region the moment it is born; the asker writes nothing into it until its start is over
# (region/asking.ck waits for member.started), so the start stays at rest and is saved. Sixteen asks are sent at once the moment the
# region is born; each takes a ticket in the run's asks area and waits its turn, and each notes its number, so the run's cell "asks"
# holds the order it took them in, which must be the order of their tickets, each once. Each ask is sent once: an ask waits for the
# run's start, its turn and its answer while the run lives. Before it installs the counter the check asks for 3; where images are kept
# (macOS, CK_IMAGES not empty) the region must then say the run entered an image of its start or saved one, which a start an ask
# reached does not. Beside them ground/head-stands.ck looks at the region's size and pid from its birth until past its start: they
# stand at every look, while the start enters an image or saves one. An ask that is not taken is said at once, and so is a run to ask that ended, with where the check stood.
# The first countdown crosses the periodic observation interval. Each of its 4096 recursive calls costs two steps,
# with one final test. Neither taking a question nor sampling the run belongs to the interrupted recipe.
# The recipes the run is running are read once it has said, inside its loop, that it is there (ground.live-in-loop): before, it walks an
# unnamed recursion, and a read lands in a named one or not by when the host lets the asker in. Then region/lend.ck asks it to
# load region/all.ck, with the lens, and show the steps and words of its own bindings of ground.live-countdown, twice: what that ask binds from
# outside is taken away when it ends, its notes are held and put back, and each of the run's own binding records whose counts
# it moved is written back as it was (ask.lent), so the run's own bindings count as before, but for the one it waits in, and
# the run still prints its answer. Then ground/lent-cost.ck lends it the same load three times and a small ask between, asks
# (1 + 2) plainly and asks one that holds 20,000 cells under a choice and fails: each ask's row says the steps it walked and the
# most the cells came to while it ran, the asker writes the level it left, the level and the pages charged are back within a
# page of where they started, and the give record says a give-back returned pages to the host. It asks the same of a run that
# is a member of a named substrate, started beside it.
# Beside it ground/ab-live.ck calls three entries in a loop, and ground.paired, which it compiles itself and which calls its sibling
# ground.parity, so its region says whether code compiled in the run calls a sibling (make check names what it declined); a second process loads form/ab.ck into it, offers each a new recipe and
# reads saved("ab") from its region while it runs. The run is a member of a named substrate, and a watcher in another lane of it
# asks to hear the topic ab.verdict through its lane (field.lane): it sleeps on its bell and is rung by each verdict
# (field.ring, share.channel-put), and the check waits for the watcher, not for the rows. The run is first given work of some 1,200 steps to do between its steps every
# 4,096 (walked.during), which lands inside one side's call or another by where the run stands: a side is judged by the steps of
# its binding and named callees, which exclude that work, so the verdicts do not move with it. The check asks the run until it has decided all three, then reads the region
# once: a far read takes a cell only below the lane's settled count, with no collection begun or ended across it, so it is whole.
# The counts of the run's own bindings are compared across two loans without ground.waits, its waiting loop, and without
# walked.look, the look it takes every 4,096 steps of that loop: both go on by themselves, visitor or not.
# The retry counter and the faulting argument in ground/events.ck share a home slot
# in the content index through 2^20 slots. Read both and an absent key with the event rows.
check-live: ck
	@$(ends_started); name=/ck.ask.$$$$; work=$(scratch_dir); trap 'kill $$(cat "$$work/watch/busy" 2> /dev/null) 2> /dev/null; [ -z "$${watcher:-}" ] || kill $$watcher 2> /dev/null; ends $$$$; $(call fb,drop $$name) > /dev/null 2>&1; $(call fb,drop $$name.ab) > /dev/null 2>&1; $(call fb,drop $$name.warm) > /dev/null 2>&1; [ -z "$${warmrun:-}" ] || kill $$warmrun 2> /dev/null; $(call fb,drop $$name.ab.share) > /dev/null 2>&1; $(call fb,drop $$name.lane) > /dev/null 2>&1; $(call fb,drop $$name.share) > /dev/null 2>&1; $(leaves); rm -rf "$$work"' EXIT; budget=134217728; \
	  ./ck run ground/add.ck > /dev/null 2>&1 || true; printf '%s\n0' "$$name" | ./ck text region/ask.ck region/all.ck > /dev/null 2>&1 || true; \
	  (printf '%s\n' "$$name" | exec ./ck run ground/head-stands.ck > "$$work/stands" 2>&1) & stands=$$!; \
	  late=$${CK_DEEP:+11}; (sleep $${late:-0}; CK_MEMORY_BYTES=$$budget CK_FB=$$name exec ./ck run $(HELD) > /dev/null) & held=$$!; $(up); \
	  (CK_MEMORY_BYTES=$$budget CK_SHARE=$$name.share CK_SHARE_BYTES=268435456 CK_FB=$$name.lane exec ./ck run $(HELD) $(MEMBER) > /dev/null) & lane=$$!; \
	  (k=0; until [ "$$(printf '%s\n(held ground.live-in-loop)' "$$name.lane" | ./ck text region/ask.ck region/all.ck 2> /dev/null | tr -d '()\n')" = 'list "node" yes' ] || [ $$k -ge 1200 ]; do k=$$((k+1)); sleep 0.05; done; \
	    printf %s "$$name.lane" | ./ck run ground/lent-cost.ck > "$$work/laned" 2>&1; kill $$lane) & \
	  abname=$$name.ab; (CK_FB=$$abname CK_SHARE=$$abname.share CK_SHARE_BYTES=268435456 exec ./ck run ground/ab-live.ck $(MEMBER) > "$$work/ab" 2>&1) & abrun=$$!; \
	  for i in $$(seq 1 16); do printf '%s\n(seq (note "asks" (all (choice (let rows (held "asks") (child rows (range 0 (count rows)))) %s))) %s)' "$$name" $$i $$i > "$$work/q.$$i"; \
	    ./ck text region/ask.ck region/all.ck < "$$work/q.$$i" > "$$work/a.$$i" 2>&1 & echo "$$! $$i" >> "$$work/askers"; done; \
	  glass=$$(./ck run ground/glass.ck); [ "$$glass" = 'node (#16 [#4 05] [#4 09] [#2 402b2b2b2b2b2b40] [#4 04] #33 #33 #33)' ] || { echo "glance comparison: $$glass"; exit 1; }; \
	  ask() { printf '%s\n%s' "$$name" "$$1" | ./ck text region/ask.ck region/all.ck | tr -d '()\n'; }; \
	  goes() { kill -0 $$held 2> /dev/null || { echo "live: the run to ask ended $$1, and nothing more is waited for"; exit 1; }; }; \
	  told() { case "$$(ask "$$1")" in 'list "node"'*) ;; *) goes "before it took $$1"; echo "live: $$1 was not taken"; exit 1;; esac; }; \
	  counted() { k=0; while v=$$(ask '(held ground.live-added)'); [ "$${v##* }" != "$$1" ] && [ $$k -lt 1200 ] && kill -0 $$held 2> /dev/null; do k=$$((k+1)); sleep 0.05; done; printf %s "$$v"; }; \
	  first=$$(ask '(add 1 2)'); goes "before it answered its first ask"; [ "$$first" = 'list "node" 3' ] || { echo "live: the first ask answered '$$first'"; exit 1; }; \
	  wait $$stands || :; [ "$$(cat "$$work/stands")" = 'node (#16 #33 #33)' ] || { echo "live: while the run took its start its region's head did not stand (ground/head-stands.ck: looks, and those that found another size or pid): $$(head -c 300 "$$work/stands")"; exit 1; }; \
	  single=$$(printf '%s\n' "region(\"$$name\") saved(\"start-counts\")" | ./ck text nums/ask.ck); \
	  same=$$(printf '%s\n' "minus(from(\"$$name\",0 record(\"children\") .value),from(\"$$name\",area(\"children\") .value | take(1)))" | ./ck text nums/ask.ck); \
	  [ "$$same" = 0 ] || { echo "foreign word table reads differed $$same"; exit 1; }; \
	  allstarts=$$(printf '%s\n' 'saved("flow-starts")' "$$name" "$$name" | ./ck text nums/ask.ck); \
	  set -- $$single; expected="1 $$([ "$$1" = 0 ] && echo 1 || echo 0) $$3 $$4 $$5 $$6 $$7"; \
	  set -- $$allstarts; [ "$$*" = "$$expected" ] || { echo "flow counts $$* differ from the single run $$expected"; exit 1; }; \
	  set -- $$single; \
	  [ "$$(uname -s)" != Darwin ] || [ -z "$${CK_IMAGES-x}" ] || [ "$${1:-0}" -gt 0 ] || [ "$${6:-0}" = 1 ] || { echo "live: the run to ask neither entered an image of its start nor saved one (entered, taken, chosen, choosing, claimed, imaged, unchosen: $$*), so an ask reached it inside its start"; exit 1; }; \
	  on=$$(ask '(seq (need ((recover (seq (take u8 '"$$((budget - 4096))"') no) {reason | reason}) = (list "full" "rooms"))) (note ground.live-added 0) (note ground.live-limit 1) (bind add (lazy (seq (let n (held ground.live-added) (if (n < (held ground.live-limit)) (note ground.live-added (add 1 n)) yes)) (base $$0)))) (held ground.live-added))'); \
	  [ "$$on" = 'list "node" 0' ] || { echo "live: the ask that installs the counter answered '$$on', so nothing counts and nothing is waited for"; exit 1; }; \
	  one=$$(counted 1); goes "after the counter was installed, at '$$one'"; told '(note ground.live-limit 2)'; two=$$(counted 2); goes "while it counted, at '$$two'"; seen=$$($(call fb,list) 2> /dev/null | grep -c "^$$name  pid "); cost=$$($(call fb,cost $$name) 2> /dev/null | grep -c '^cost .* steps in bound recipes'); \
	  shapes() { printf '%s\n' "$$1 (0 record(\"activations\"), 0 record(\"bindings\")) parts {.place, .name, .kind}" | ./ck text nums/ask.ck | tr '\n' ' '; }; \
	  agrees() { for q in "area(\"bindings\") | take(1) {.entry, .2, ^}" "machine {.bp, .0, ^}"; do printf "%s\n" "$$1 $$q" | ./ck text nums/ask.ck; done | tr "\n" " "; }; \
	  stored=$$(printf '%s\n' "('activation, \"binding\") parts {.place, .name, .kind}" | ./ck text nums/ask.ck | tr '\n' ' '); own=$$(shapes ''); bypid=$$(shapes "region(\"$$held\")"); \
	  agreed=$$(agrees "region(\"$$held\")"); k=0; until [ "$$(ask '(held ground.live-in-loop)')" = 'list "node" yes' ]; do goes "before it entered its loop"; k=$$((k+1)); [ $$k -lt 1200 ] || { echo "live: the run did not say it entered its loop"; exit 1; }; sleep 0.05; done; running=$$(printf '%s\n' "region(\"$$held\") saved(\"running\") [word] | count" | ./ck text nums/ask.ck); \
	  outside() { $(call fb,show $$name) 2> /dev/null | awk '$$1 == "outside" && $$2 == "binding" { print $$3 }'; }; was=$$(outside); \
	  own() { printf '%s\n' "region(\"$$name\") area(\"bindings\") {.entry, .steps, .uses, .made, .under, .ran, .fell, .coded}" | ./ck text nums/ask.ck | grep -v -e '^ground\.waits	' -e '^walked\.look	'; }; mine=$$(own); \
	  lendhot() { printf '%s\n%s' "$$name" '(seq (note ground.live-lent yes) (step (read (file "region/all.ck"))) (let a (fb.area (fb.named (fb.areas) "bindings")) off (fb.get "area" "off" a) sz (fb.size "binding") (all (let rec (off + ((range 0 (fb.get "area" "n" a)) * sz)) (when ((fb.node (fb.get "binding" "entry" rec)) = (quote ground.live-countdown)) (tuple (fb.get "binding" "steps" rec) (lens.show (lens.raise (fb.node (fb.get "binding" "impl" rec))))))))))' | ./ck text region/lend.ck region/all.ck | tr -d '\n' | tr -s ' '; }; \
	  hot=$$(lendhot); again=$$(lendhot); [ "$$(own)" = "$$mine" ] && [ "$$again" = "$$hot" ] && [ -n "$$mine" ] || hot="own counts or answers moved: $$again"; \
	  costed=$$(printf %s "$$name" | ./ck run ground/lent-cost.ck 2>&1); while kill -0 $$lane 2> /dev/null; do sleep 0.2; done; laned=$$(cat "$$work/laned"); \
	  for c in "$$costed" "$$laned"; do [ "$$c" = 'node (#16 #33 #33 #33 [#4] ^1 ^1 #33 [#4 03] #33 #33 #33 #33 #33)' ] || hot="ground/lent-cost.ck answered $$costed alone and $$laned as a member (loaded, small, small walked, answers that differ, loads not counted, levels not back, back at the end, asks, a plain ask walked, a crest seen, back after it, pages back, pages given back): $$($(call fb,show $$name) 2> /dev/null | grep '^  cells ')"; done; \
	  lent=$$(outside)/$$(ask '(bound fb.area)')/$$(ask '(held ground.live-lent)'); off=$$(ask '(unbind add)'); told '(note ground.live-limit 3)'; three=$$(ask '(held ground.live-added)'); four=$$(ask '(held ground.live-added)'); \
	  printf '(seq (step (read (file "region/all.ck"))) (let named (file "/dev/stdin") watched (fb.watch (pack text (all (let c (lens.bytes-of named) (when (32 < c) c))))) m (held fb.mapped) size (far.size m) (tuple ((far.bytes m 0 8) = [bytes 434b4642310a0000]) ((count (far.bytes m (size - 8) 8)) = 8) ((fb.num (fb.offset (fb.kind "head") "bytes") 8) = size) (count (far.bytes m 0 0)) (outcome (far.bytes m (size - 7) 8)) (outcome (far.bytes m -1 1)) (outcome (far.bytes m 0 -1)))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/edges"; \
	  edges=$$(printf %s $$name | ./ck run "$$work/edges"); none=$$(printf %s $$name.none | ./ck run "$$work/edges"); \
	  wrong=; for p in $$(cut -d' ' -f1 "$$work/askers"); do wait $$p || wrong="$$wrong; asker $$p left $$?"; done; right=0; for i in $$(seq 1 16); do a="$$(tr -d '\n' < "$$work/a.$$i")"; if [ "$$a" = "(list \"node\" $$i)" ]; then right=$$((right+1)); else wrong="$$wrong; ask $$i was answered '$$(printf %s "$$a" | head -c 300)'"; fi; done; taken=$$(ask '(held "asks")'); \
	  tickets=$$(printf '%s\n' "region(\"$$name\") area(\"asks\") {.ticket, .pid, .state}" | ./ck text nums/ask.ck 2> /dev/null | awk 'NR == FNR { i[$$1] = $$2; next } ($$2 in i) { print $$1, i[$$2] }' "$$work/askers" - | sort -n | awk '{ printf " %s", $$2 }'); \
	  [ $$right = 16 ] && [ "$$taken" = "list \"node\" list$$tickets" ] || { echo "live: of 16 asks sent at once as the run started, $$right were answered as asked; the run took '$$taken', their tickets say '$$tickets'$$wrong"; printf '%s\n' "region(\"$$name\") area(\"asks\") {.ticket, .pid, .state}" | ./ck text nums/ask.ck 2> /dev/null; cut -d' ' -f1,2 "$$work/askers" | tr '\n' ';'; echo; exit 1; }; \
	  k=0; until [ "$$(ask '(held ground.live-counted)')" = 'list "node" yes' ]; do goes "before it made the calls to be counted"; k=$$((k+1)); [ $$k -lt 1200 ] || { echo "live: the run did not say it made the calls to be counted"; exit 1; }; sleep 0.05; done; \
	  sample() { printf '%s\n%s\nground.live-countdown' "$$name" "$$1" | ./ck text region/swap.ck region/all.ck; }; \
	  counts=$$(sample cost); case "$$counts" in '(list "node" (list 4101 '*) ;; *) echo "live: both bindings and their recursive calls must be counted, and the sample answered '$$counts'"; exit 1;; esac; \
	  [ "$$(sample count)" = '(list "node" yes)' ] && [ "$$(sample read)" = '(list "node" 0)' ] && [ "$$(sample release)" = '(list "node" yes)' ] || { echo "live: counter baseline or release failed"; exit 1; }; \
	  abask() { printf '%s\n%s' "$$abname" "$$1" | ./ck text region/ask.ck region/all.ck | tr -d '\n'; }; \
	  abq() { printf '%s\n' "region(\"$$abname\") $$1" | ./ck text nums/ask.ck; }; \
	  abgoes() { kill -0 $$abrun 2> /dev/null || { echo "ab: the run to try ended $$1, saying: $$(tr '\n' ' ' < "$$work/ab" | cut -c1-300)"; exit 1; }; }; \
	  k=0; until case "$$(abask '(held ground.live-calls)')" in '(list "node" '[1-9]*) true;; *) false;; esac; do abgoes "before it called its entries"; k=$$((k+1)); [ $$k -lt 1200 ] || { echo "ab: the run did not call its entries"; exit 1; }; sleep 0.05; done; \
	  aside=$$(abask '(note "walked.during" (quote (count (all (range 0 600)))))'); [ "$$aside" = '(list "node" (count (all (range 0 600))))' ] || { echo "ab: the run did not take the work it does between steps: '$$aside'"; exit 1; }; \
	  printf '(note "role" "watcher")' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/watcher"; mkfifo "$$work/lane"; (CK_SHARE=$$abname.share CK_SHARE_BYTES=268435456 exec ./ck run ground/ab-live.ck "$$work/watcher" $(MEMBER) 7>"$$work/lane" > "$$work/watched" 2>&1) & watcher=$$!; read -r ablane < "$$work/lane" || :; \
	  offered=$$(abask '(seq (step (read (file "form/ab.ck"))) (field.want (join field.lane (tuple '"$${ablane:-0}"')) "ab.verdict" "local") (tuple (ab.offer (quote ground.live-sum) {n | ((n * (n + 1)) / 2)} 8) (ab.offer (quote ground.live-sum-b) {n | (if (n < 1) 0 (((n * 2) + (call (self) (n - 1))) - n))} 8) (ab.offer (quote ground.live-sum-c) {n | (if ((n - ((n / 3) * 3)) = 0) 0 ((n * (n + 1)) / 2))} 8)))'); \
	  [ "$$offered" = '(list "node" (list yes yes yes))' ] || { echo "ab: the three offers from outside answered '$$offered'"; exit 1; }; \
	  wait $$watcher || :; watched=$$(sed 's/^node //' "$$work/watched" | ./ck text lens/show-canonical.ck lens/all.ck 2> /dev/null | tr -d '\n' | tr -s ' '); \
	  case "$$watched" in '(list 3 (list "kept" 8) (list "dropped" 8) (list "dropped" '[123]'))') ;; *) abgoes "while its entries were tried"; echo "ab: a watcher in lane '"$$ablane"' of its substrate, to be rung through the field by each of the three verdicts, heard '"$$watched"': $$(head -c 300 "$$work/watched")"; exit 1;; esac; \
	  abrows=$$(abq 'saved("ab") {.0, .11, .4, .5, .6, .7, .8, .9, .10}'); \
	  abafter=$$(abask '(tuple (ground.live-sum 40) (ground.live-sum-b 40) (ground.live-sum-c 24))'); \
	  printf '%s\n' "$$abrows" | awk -F'\t' '$$1 == "ground.live-sum" && $$2 == "kept" && $$3 == 8 && $$4 == 0 && $$5 == "(list)" && $$7 < $$6 { a++ } $$1 == "ground.live-sum-b" && $$2 == "dropped" && $$3 == 8 && $$4 == 0 && $$5 == "(list)" && $$6 < $$7 { b++ } $$1 == "ground.live-sum-c" && $$2 == "dropped" && $$3 == $$4 && $$4 >= 1 && $$4 <= 3 && $$5 ~ /^\(list [0-9]+\)$$/ { split($$5, g, /[ )]/); if (g[2] % 3 == 0) c++ } END { exit !(NR == 3 && a == 1 && b == 1 && c == 1) }' \
	    && [ "$$abafter" = '(list "node" (list 820 820 300))' ] || { echo "ab: the rows read from the region while it ran were"; printf '%s\n' "$$abrows"; echo "ab: and the entries answered '$$abafter'"; exit 1; }; \
	  abask '(note ground.live-stop yes)' > /dev/null; wait $$abrun || abgoes "with $$? once asked to stop"; \
	  case "$$(ask '(note ground.live-done yes)')" in 'list "node"'*) ;; *) k=0; while kill -0 $$held 2> /dev/null; do k=$$((k+1)); [ $$k -lt 200 ] || { echo "live: the run to ask was told to end and goes on"; exit 1; }; sleep 0.05; done;; esac; wait $$held || :; \
	  kept=$$(shapes "region(\"$$name\")"); keptagreed=$$(agrees "region(\"$$name\")"); \
	  last=$$($(call fb,show $$name) | grep '^outcome'); $(call fb,drop $$name); n1=$${one##* }; n2=$${two##* }; \
	  case "$$last" in "outcome  node 2178309 "*) ok=1;; *) ok=0;; esac; \
	  if [ $$ok = 1 ] && [ "$$on" = 'list "node" 0' ] && [ "$$off" = 'list "node" yes' ] && [ "$${n1:-0}" -gt 0 ] && [ "$${n2:-0}" -gt "$$n1" ] && [ "$$three" = "$$two" ] && [ "$$three" = "$$four" ] && [ "$$seen" = 1 ] && [ "$$cost" = 1 ] && case "$$stored" in '0	bp	node 1	by	node '*) true;; *) false;; esac && [ "$$own" = "$$stored" ] && [ "$$bypid" = "$$stored" ] && [ "$$kept" = "$$stored" ] && [ "$$keptagreed" = "$$agreed" ] && [ "$${running:-0}" -gt 0 ] && [ "$$hot" = '(list "node" (list (list 8193 "{| (if ($$0 < 1) 0 (call (self) ($$0 - 1)))}") (list 7 "{| (if ($$0 < 1) 10 (call (self) ($$0 - 2)))}")))' ] && [ "$$was" = 1 ] && [ "$$lent" = '1/list "nothing" "unbound"/list "nothing" "empty"' ] && set -- $$agreed && [ "$$1 $$3 $$4 $$5 $$6" = "$$2 binding machine machine machine" ] && [ "$$edges" = 'node (#16 #33 #33 #33 [#4] (#16 [#2 6e6f7468696e67] [#2 72616e6765]) ^2 ^2)' ] && case "$$none" in 'fault (#16 [#2 6e6f2d726567696f6e] '*) true;; *) false;; esac; \
	  then echo "live: sixteen asks sent at once while the run started waited for its start and their turns, and the run took each once, in the order of their tickets in its asks area; a room beyond the shared allowance recovered; a second process installed an addition counter, read none in the ask that installed it and then waited for $$n1 and $$n2, removed it, and observed the final answer 2178309; fb list showed it among the processes seen and fb cost its cost rows while it ran; asked by its pid while it ran, and by name once kept, its rows were read through reflect: an activation's parts by place, name and kind were the stored layout's and the asking run's own, a part by name was the part at its place, and the recipes it was running were named; two asks lent it region/all.ck and the lens, some thousand bindings from outside, each noted a cell and showed the steps and words of its own recipe ground.live-countdown, and gave every binding and note back, its own bindings' counts as they were; three more lent loads and a small ask each wrote in their own rows of its asks area the steps they walked and the cells level they raised, and the asker the level left, back within a page of cells of where it started; read from outside through host rows, its bytes end where its head says, and a name that is no region is refused"; \
	  else echo "live: on '$$on', counts '$$one' '$$two', off '$$off', after '$$three' '$$four', listed '$$seen', cost '$$cost', shapes '$$stored' own '$$own' by pid '$$bypid' kept '$$kept', agreed '$$agreed' kept '$$keptagreed', running '$$running', lent '$$hot' outside '$$was' then '$$lent', final '$$last', edges '$$edges', none '$$none'"; exit 1; fi; \
	  events=/ck.events.$$$$; mkdir -m 700 "$$work/ev" "$$work/ev-images" "$$work/ev-plant"; \
	  printf '(seq (note account.name "/ck.evacct.%s") (step (read (file "share/account.ck"))) (step (read (file "ground/events.ck"))))' "$$$$" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/ev/run.ck"; \
	  evgot=$$(CK_IMAGES="$$work/ev-images" CK_MEMORY_BYTES=268435456 CK_FB=$$events ./ck run "$$work/ev/run.ck" 2>&1); \
	  evall=$$(printf '%s\n' "region(\"$$events\") [cell(2402) = 1] [cell(32823) = 4] [! cell(592000)] saved(\"events\")" | ./ck text nums/ask.ck 2>&1); $(call fb,drop $$events) > /dev/null 2>&1; \
	  evrows=$$(printf '%s\n' "$$evall" | cut -f1-3 | uniq | tr '\t\n' ' ;'); evsteps=$$(printf '%s\n' "$$evall" | awk -F'\t' '$$1 == "ev.hot" { print $$4 }'); \
	  printf '(seq (step (read (file "form/ab.ck"))) (bind ev.hot {e s t a | (seq (ab.offer (quote ev.sample) {n | 1} 16) (tuple "offered" {n | 1}))}) (step (read (file "form/events.ck"))) (layer (bind ev.sample {n | (if (n < 1) 0 (ev.sample (n - 1)))})) (note "walked.during-at" (shl 1 50)) (ev.watch 50 8) (ev.sample 300000) (call {k | (if (k < 1) 0 (seq (ev.sample 2000) (call (self) (k - 1))))} 20) (call {k | (if (k < 1) 0 (call (self) (k - 1)))} 3000) (let row (child (held "events") 0 list) (tuple (child row 2 ev.row) (child (child row 3 ev.row) 1 list))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/ev/plant.ck"; \
	  evplant=$$(CK_IMAGES="$$work/ev-plant" ./ck text "$$work/ev/plant.ck" 2>&1); \
	  rwgot=$$(CK_IMAGES="$$work/ev-plant" CK_FB=$$events.rw ./ck run ground/rewrites.ck 2>&1); \
	  rwall=$$(printf '%s\n' "region(\"$$events.rw\") saved(\"events\")" | ./ck text nums/ask.ck 2>&1); $(call fb,drop $$events.rw) > /dev/null 2>&1; \
	  rwrows=$$(printf '%s\n' "$$rwall" | cut -f1-3 | tr '\t\n' ' ;'); rwsteps=$$(printf '%s\n' "$$rwall" | awk -F'\t' '$$3 == "kept" { print $$4; exit }' | sed 's/^(list (list \([0-9]*\) \([0-9]*\)).*/\1 steps of the window walked, \2 under the memo/'); \
	  printf '(seq (step (read (file "form/events.ck"))) (layer (bind ev.sample {n | (if (n < 1) (n + "a") (tuple n (ev.sample (n - 1))))})) (bind ev.fault {entry why args place | (seq (bind ev.sample {n | 0}) (tuple "bound the base" 0))}) (ev.heals) (ev.sample 3))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/ev/deep.ck"; \
	  evdeep=$$(CK_IMAGES="$$work/ev-plant" ./ck run "$$work/ev/deep.ck" 2>&1); \
	  printf '(seq (step (read (file "form/ab.ck"))) (step (read (file "form/events.ck"))) (bind ev.sample {n | (n + 2)}) (ev.heals) (ev.watch 100 65) (ab.offer (quote ev.sample) {n | (n + 2)} 5) (ev.sample 7) (take u8 (shl 1 33)))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/ev/alone.ck"; \
	  evalone=$$(CK_IMAGES="$$work/ev-plant" CK_MEMORY_BYTES=268435456 CK_FB=$$events ./ck run "$$work/ev/alone.ck" 2>&1); \
	  evalonerows=$$(printf '%s\n' "region(\"$$events\") saved(\"events\")" | ./ck text nums/ask.ck 2>&1 | cut -f1-3 | tr '\t\n' ' ;'); \
	  evend=$$(printf '%s\n' "region(\"$$events\") cell(\"ab\") | each | {.compared, .verdict}" | ./ck text nums/ask.ck 2>&1); evrefused=$$($(call fb,show $$events) | grep -o 'growth refused [0-9]* times'); $(call fb,drop $$events) > /dev/null 2>&1; \
	  if [ "$$evgot" = 'node (#16 #33 #33 [#4 05] [#4 06] [#2 6b696e64] #33 #33 #33 [#4] ^4 #33 [#2 6b657074] [#2 6665776572207374657073])' ] && [ "$$evrows" = 'ev.fault answered bound the one beneath;ev.fault unanswered no;ev.full unanswered no;ev.full answered halved;ev.hot answered kept;' ] && [ "$$evdeep" = 'node (#16 [#4 03] (#16 [#4 02] (#16 [#4 01] [#4])))' ] && [ "$$evalone" = 'fault (#16 [#2 66756c6c] [#2 726f6f6d73] [#4 20])' ] && [ "$$evalonerows" = 'ev.full unanswered no;' ] && [ "$$evend" = "$$(printf '1\tunseen')" ] && [ "$$evrefused" = 'growth refused 1 times' ] && [ "$$evplant" = 'node (#16 [#2 64726f70706564] [#2 616e737765727320646966666572])' ] && [ "$$rwgot" = 'node #33' ] && [ "$$rwrows" = 'rw.twice unanswered 1;ev.hot answered dropped;ev.hot answered kept;ev.hot answered no idea;ev.hot answered dropped;ev.hot answered kept;ev.hot answered no idea;ev.hot answered dropped;ev.hot answered kept;ev.hot answered unseen;ev.hot answered no idea;ev.hot answered no idea;' ]; \
	  then echo "events: recovery used the original arguments, including across a retry. A refused claim and a smaller plan reached the same event queue. A bad candidate lost on its first difference. The memo and the shortcut kept their answers and notes. Both waiting recipes ran before shutdown after an idle trial released its turn. Two trials of different recipes ran side by side, one calling the other, and both were kept. A handler with two answers was answered once and left no choice open. A kept winner was stored as nodes beside the recipe it replaced; read back at a start, a right one was kept again after its first calls, a wrong one dropped with its row saying so, and one whose recipe had changed was left alone."; \
	  else echo "events: the run answered '$$evgot', its rows '$$evrows', the plant '$$evplant', deep '$$evdeep', alone '$$evalone' rows '$$evalonerows' trial '$$evend' '$$evrefused', rewrites '$$rwgot' rows '$$rwrows'"; exit 1; fi; \
	  echo "ab: a second process loaded form/ab.ck into a running program that did not hold it and offered a new recipe for each of three of its entries; each call ran both on its live arguments, the candidate under an outcome, and saved(\"ab\") read from the region while it ran: the cheaper one kept after 8 calls, the dearer one dropped, the wrong one dropped at the call that differed, $$(printf '%s\n' "$$abrows" | awk -F'\t' '$$1 == "#1202" { print "call " $$4 " " $$5 }'); a watcher in another lane of its substrate slept until the field rang it with each verdict, and heard the three: $$watched; steps and clock ns of each side are in the rows, which no expectation holds ($$(printf '%s\n' "$$abrows" | awk -F'\t' '$$1 == "#1200" { print $$6 " against " $$7 " steps" }'))"; \
	  wname=$$name.warm; (CK_IMAGES= CK_FB=$$wname exec ./ck run ground/warm-live.ck > "$$work/warm" 2>&1) & warmrun=$$!; \
	  wask() { printf '%s\n%s' "$$wname" "$$1" | ./ck text region/ask.ck region/all.ck | tr -d '()\n'; }; wq() { printf '%s\n' "region(\"$$wname\") $$1" | ./ck text nums/ask.ck; }; \
	  wrounds() { v=$$(wask '(held ground.warm-rounds)'); case "$$v" in 'list "node" '[0-9]*) printf %s "$${v##* }";; *) printf 0;; esac; }; \
	  wgoes() { kill -0 $$warmrun 2> /dev/null || { echo "warm: the run to warm ended $$1, saying: $$(head -c 300 "$$work/warm")"; exit 1; }; }; \
	  k=0; until [ "$$(wrounds)" -ge 2 ]; do wgoes "before its second round"; k=$$((k+1)); [ $$k -lt 1200 ] || { echo "warm: the run did not round twice"; exit 1; }; sleep 0.05; done; \
	  wcoded=$$(wq 'saved("hot")' | grep -c '^ground\.warm-' || :); wheavy=$$(wq 'saved("heaviest") | take(1)' | cut -f1); w0=$$(wrounds); \
	  warmed=$$(printf %s "$$wname" | ./ck text region/warm.ck 2>&1); wgoes "while it was warmed"; w1=$$(wrounds); \
	  k=0; until [ "$$(wrounds)" -ge $$((w1 + 3)) ]; do wgoes "after it was warmed"; k=$$((k+1)); [ $$k -lt 1200 ] || { echo "warm: the run did not round after it was warmed"; exit 1; }; sleep 0.05; done; \
	  set -- $$(wq 'saved("hot")' | awk -F'\t' '$$1 ~ /^ground\.warm-/ { ran += $$3; fell += $$4 } END { print ran + 0, fell + 0 }'); wran=$$1; wfell=$$2; \
	  wask '(note ground.warm-done yes)' > /dev/null; wait $$warmrun || { echo "warm: the run ended with $$? once asked to stop: $$(head -c 300 "$$work/warm")"; exit 1; }; \
	  wgot=$$(sed 's/^node //' "$$work/warm" | ./ck text lens/show-canonical.ck lens/all.ck 2>&1 | tr -d '\n' | tr -s ' '); set -- $$wgot; wall=$${2:-0}; \
	  wwant="(list $$wall 0 $$(awk 'BEGIN { a = 0; b = 1; for (n = 0; n < 25; n++) { printf "(list %d ", a; t = a + b; a = b; b = t } printf "(list)"; for (n = 0; n < 25; n++) printf ")"; printf ")" }')"; \
	  if [ "$$wheavy" = ground.warm-fib ] && [ "$$wcoded" = 0 ] && [ "$$(printf '%s\n' "$$warmed" | sed -n 2p | sed 's/^[0-9]*  //')" = 'compiled  ground.warm-fib' ] && [ "$$wran" -gt 0 ] && [ "$$wfell" = 0 ] && [ "$$wgot" = "$$wwant" ] && [ "$$wall" -ge $$((w1 + 3)) ]; \
	  then echo "warm: a running program was asked from outside for the bound recipes it spent the most steps in (saved(\"heaviest\") named ground.warm-fib, with no code yet), and region/warm.ck asked it to compile them while it ran: $$(printf '%s\n' "$$warmed" | sed -n 2p | tr -s ' '); its later calls were answered by code ($$wran uses as code, $$wfell declined) with the answers it walked: $$((wall - w1)) of its $$wall rounds after it was warmed, $$w0 before, each the 25 answers of n from 0 to 24 and none of them differing"; \
	  else echo "warm: heaviest '$$wheavy', coded before '$$wcoded', rounds $$w0 then $$w1, warm said '$$(printf '%s' "$$warmed" | tr '\n' ';' | head -c 400)', as code $$wran declined $$wfell, the run answered '$$(printf %s "$$wgot" | head -c 300)'"; exit 1; fi; \
	  printf 'GET /health HTTP/1.1\r\nHost: localhost\r\nConnection: close\r\n\r\n' >"$$work/request"; printf 'HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nok' >"$$work/reply"; \
	  mkfifo "$$work/listening"; perl -MIO::Socket::UNIX -MIO::Select -e 'my $$parent=getppid; my ($$path,$$reply,$$sent)=@ARGV; unlink $$path if -e $$path; my $$listener=IO::Socket::UNIX->new(Type=>SOCK_STREAM,Local=>$$path,Listen=>1) or die $$!; print STDOUT "listening\n"; close STDOUT; my $$ready=IO::Select->new($$listener); until ($$ready->can_read(1)) { exit 1 if getppid != $$parent } my $$peer=$$listener->accept or die $$!; my ($$got,$$chunk)=("",""); while (1) { my $$n=sysread($$peer,$$chunk,65536); last if !defined $$n || $$n==0; $$got.=$$chunk; } open my $$out, ">", $$sent or die $$!; binmode $$out; print {$$out} $$got; close $$out; open my $$in, "<", $$reply or die $$!; binmode $$in; local $$/; print {$$peer} <$$in>; close $$peer;' "$$work/door" "$$work/reply" "$$work/sent" >"$$work/listening" & \
	  read -r said <"$$work/listening" && [ "$$said" = listening ] || { echo "door: the peer did not listen"; exit 1; }; \
	  printf '(file "%s" (file "%s"))' "$$work/door" "$$work/request" | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/door.ck"; ./ck text "$$work/door.ck" >"$$work/answer"; \
	  printf '(file "%s" "x")' "$$work/none" | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/none.ck"; ./ck text "$$work/none.ck" >"$$work/absent" || :; \
	  if cmp -s "$$work/answer" "$$work/reply" && cmp -s "$$work/sent" "$$work/request" && grep -q '^nothing' "$$work/absent"; \
	  then echo "door: (file path request) wrote a request whole to a peer on a unix socket and answered the peer's reply to its end, byte for byte; a path with no peer answered nothing"; \
	  else echo "door: answered '$$(cat "$$work/answer")', the peer was sent '$$(cat "$$work/sent")', with no peer '$$(cat "$$work/absent")'"; exit 1; fi; \
	  export CK_DIGESTS="$$work/digests"; \
	  for n in 0 55 56 63 64 65 1048575 1048576 1048577 1048640; do if [ $$n -gt 0 ]; then head -c $$n /dev/urandom; fi >"$$work/piece"; \
	    printf '(tuple (id "%s" file) (id (file "%s") bytes))' "$$work/piece" "$$work/piece" | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/piece.ck"; \
	    got=$$(./ck run "$$work/piece.ck" 2>&1); want=$$(shasum -a 256 "$$work/piece" | cut -c1-64); \
	    [ "$$got" = "node (#16 [#1 $$want] ^1)" ] || { echo "digest: a file of $$n bytes read in pieces answered '$$got', shasum $$want"; exit 1; }; done; \
	  printf '(id "%s" file)' "$$work/piece" | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/kept.ck"; ask() { ./ck run "$$work/kept.ck" 2>&1; }; \
	  rm -f "$$work/digests"/*; ask >/dev/null; set -- "$$work/digests"/*; [ "$$#" = 1 ] && [ -f "$$1" ] || { echo "digest: one process asking one file kept $$# files in the folder: $$*"; exit 1; }; head -c 32 /dev/zero >"$$1"; \
	  [ "$$(ask)" = "node [#1 $$(printf '%064d' 0)]" ] || { echo "digest: a later process did not answer the digest a file of the folder keeps"; exit 1; }; \
	  cp -p "$$work/piece" "$$work/before"; head -c 1048640 /dev/urandom >"$$work/piece"; touch -r "$$work/before" "$$work/piece"; \
	  [ "$$(ask)" = "node [#1 $$(shasum -a 256 "$$work/piece" | cut -c1-64)]" ] || { echo "digest: a file changed in place with its size and time put back kept its old digest"; exit 1; }; \
	  ln -s ../piece "$$work/digests/link"; head -c 409600 /dev/zero > "$$work/digests/.private"; \
	  for k in 1 2 3; do head -c 409600 /dev/zero >"$$work/digests/$$k"; touch -t 20260101000$$k "$$work/digests/$$k"; done; touch "$$work/digests/1"; head -c 4096 /dev/zero >>"$$work/digests/3"; touch -r "$$work/digests/2" "$$work/digests/3"; mkdir -p "$$work/digests/.ck-trim-due"; (CK_MEMORY_BYTES=67108864 ask >"$$work/trim"); test -L "$$work/digests/link" && test -f "$$work/digests/.private" && ! grep -q "fault" "$$work/trim" || { cat "$$work/trim"; exit 1; }; \
	  [ -e "$$work/digests/1" ] && [ -e "$$work/digests/2" ] && [ ! -e "$$work/digests/3" ] || { echo "digest: recovery did not reclaim the larger of two equally old files"; exit 1; }; \
	  mkfifo "$$work/channel"; printf '(file "%s" "delivered" store)' "$$work/channel" | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/stream.ck"; \
	  (exec 8<>"$$work/channel"; ./ck run "$$work/stream.ck" | grep -qx 'node #33' && test -p "$$work/channel" && test "$$(head -c 9 <&8)" = delivered) || { echo "a write replaced the FIFO or lost its bytes"; exit 1; }; \
	  mkdir -m 700 "$$work/many"; head -c 8192 /dev/zero >"$$work/eight"; for k in $$(seq 1 200); do cp "$$work/eight" "$$work/many/f$$k"; done; pids=; \
	  for i in $$(seq 1 8); do printf 'trimmer %s' $$i >"$$work/own$$i"; printf '(id "%s" file)' "$$work/own$$i" | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/own$$i.ck"; done; \
	  for i in $$(seq 1 8); do CK_DIGESTS="$$work/many" ./ck run "$$work/own$$i.ck" >/dev/null & pids="$$pids $$!"; done; for p in $$pids; do wait $$p; done; \
	  left=$$(ls "$$work/many" | grep -c '^f'); [ $$left -ge 95 ] && [ $$left -le 127 ] || { echo "trim: eight processes holding one folder of 200 files of 8 KiB to its bound at once left $$left of them"; exit 1; }; \
	  for i in 1 2; do CK_DIGESTS="$$work/many" ./ck run "$$work/own1.ck" >/dev/null; printf 'more %s' $$i >"$$work/own1"; done; \
	  [ ! -e "$$work/many/.ck-trim-due" ] && [ "$$(ls "$$work/many" | grep -c '^f')" = $$left ] && [ -s "$$work/many/.ck-written" ] || { echo "trim: a digest written after a trim asked for another look at the folder"; exit 1; }; \
	  shaped() { t="$$work/ref-$$1"; mkdir -m 700 "$$t"; [ $$2 = 0 ] || head -c $$(($$2 * 4096)) /dev/zero | split -a 3 -b 4096 - "$$t/x"; head -c $$(($$3 * 8192)) /dev/zero | split -a 3 -b 8192 - "$$t/y"; \
	    ls "$$t" | awk -v g=$$4 '{ print NR % g, (/^x/ ? 4096 : 8192), $$0 }' >"$$t.plan"; k=0; while [ $$k -lt $$4 ]; do (cd "$$t"; touch -t "$$(printf '2026010112%02d' $$k)" $$(awk -v k=$$k '$$1 == k { print $$3 }' "$$t.plan")); k=$$((k + 1)); done; \
	    mkdir "$$t/.ck-trim-due"; CK_DIGESTS="$$t" ./ck run "$$work/own1.ck" >/dev/null; \
	    ls "$$t" | awk -v least=$$5 -v shape="$$1" 'NR == FNR { left[$$1] = 1; next } { n++ } $$3 in left { sum += $$2; if (!kept++ || $$1 < min) min = $$1; next } { if (!gone++ || $$1 > max) max = $$1 } END { bad = !gone || !kept || max > min || sum > 1048576 || sum < least; printf "%s %d of %d taken, %d octets left%s\n", shape, gone, n, sum, bad ? ", differs from the oldest first" : ""; exit bad }' - "$$t.plan" >>"$$work/shapes" || { echo "trim: $$(tail -1 "$$work/shapes")"; exit 1; }; }; \
	  shaped mixed 120 120 40 778240; shaped bursts 100 110 4 778240; shaped same-age 60 120 1 778240; shaped above-the-cut 0 150 50 778240; shaped below-the-cut 0 140 50 1036288; \
	  echo "trim: folders past the budget kept what the oldest first by age keeps: $$(paste -sd ';' "$$work/shapes")"; \
	  echo 'add(1,2)' >"$$work/little"; seq -f %.0f 4000000 200000 20000000 | xargs -P 8 -I{} sh -c 'CK_MEMORY_BYTES=$$1 perl -e "alarm 60; exec @ARGV" ./ck text nums/ask.ck <"$$0" >"$$0.$$1" 2>&1; echo "status $$?" >>"$$0.$$1"' "$$work/little" {}; \
	  stopped=$$(grep -l '^status 142$$' "$$work"/little.* | sed 's/.*little[.]//' | tr '\n' ' '); [ -z "$$stopped" ] || { echo "memory: at the budgets $$stopped(bytes) a run of add(1,2) still walked after 60 s, where each alone ends within seconds"; exit 1; }; \
	  crashed=$$(grep -l -e 'processor faulted' -e '^status [4-9]' -e '^status [0-9][0-9]' "$$work"/little.* | wc -l); unnamed=$$(cat "$$work"/little.* | grep '^region/rest.ck faulted' | grep -c -v '\[#2 '); \
	  [ $$crashed = 0 ] && [ $$unnamed = 0 ] || { echo "memory: of the budgets from 4 MB to 20 MB, $$crashed ended in a processor fault or a signal and $$unnamed said the saver faulted without a reason"; exit 1; }; \
	  echo "memory: at $$(ls "$$work"/little.* | wc -l) budgets from 4 MB to 20 MB no run ended in a processor fault, and each of $$(cat "$$work"/little.* | grep -c '^region/rest.ck faulted') faults of the saver named the full area; eight trimmers of one folder left $$left of 200 files"; \
	  mkdir -m 700 "$$work/first"; { printf '%s\n' 'saved("words-lacking")'; $(NODE_FILES) | grep -v '^nums/kinds.ck$$' | head -200; } | CK_IMAGES="$$work/first" ./ck text nums/ask.ck > /dev/null 2>&1; \
	  none=$$(printf '%s\n' 'region("/ck.none") area("asks") {.ticket}' | CK_IMAGES="$$work/first" ./ck text nums/ask.ck 2>&1); \
	  case "$$none" in *'[#2 6e6f2d726567696f6e]'*) echo "query: after a long query saved its image, a query of a region that is not there named no-region";; *) echo "query: after a long query saved its image, a query of a region that is not there answered '$$none'"; exit 1;; esac; \
	  if [ "$$(uname -m)" = arm64 ] || [ "$$(uname -m)" = x86_64 ]; then \
	    printf '%s' '(let recipes (step (read (file "form/digest-recipes.ck"))) sizes (list 0 1 55 56 63 64 65 119 120 127 128 129 1000 4159) messages (all (let n (child sizes (range 0 (count sizes))) (pack bytes (all (band ((range 0 n) * 7) 255))))) vector-ids (all (id (child messages (range 0 (count messages))) bytes)) form-leaf (if ((host-target) = amd64-sysv) (seq (step (read (file "form/floor-x86.ck"))) (note emit.walker-behind (tuple)) (x64.floor digest.main 5)) (emit.floor (op.spread {entry body sees | body} (bound digest.main)))) placed (hold id form-leaf) form-ids (all (id (child messages (range 0 (count messages))) bytes)) (tuple (all (let k (range 0 (count sizes)) (when (not ((child vector-ids k) = (child form-ids k))) (child sizes k)))) (count sizes)))' | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/agree.ck"; \
	    got=$$(./ck run "$$work/agree.ck" 2>&1); [ "$$got" = 'node (#16 (#16) [#4 0e])' ] || { echo "digest: the leaf of the SHA-256 instructions and the form compiler's leaf of digest.main differ at the sizes '$$got'"; exit 1; }; \
	    head -c 16777216 /dev/urandom >"$$work/large"; printf '(id "%s" file)' "$$work/large" | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/large.ck"; \
	    [ "$$(./ck run "$$work/large.ck")" = "node [#1 $$(shasum -a 256 "$$work/large" | cut -c1-64)]" ] || { echo "digest: a file of 16 MiB answered other than shasum"; exit 1; }; fi; \
	  printf '(id "%s" file)' "$$work/none" | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/piece.ck"; ./ck run "$$work/piece.ck" | grep -q '^nothing' || { echo "digest: a path with no file did not answer nothing"; exit 1; }; unset CK_DIGESTS; \
	  for n in 0 1 2 3 4 5 31 32 33 47 48 55 64 100 1048577; do if [ $$n -gt 0 ]; then head -c $$n /dev/urandom; fi >"$$work/piece"; printf %s "$$work/piece" >"$$work/piece-path"; want=$$(shasum -a 256 "$$work/piece" | cut -c1-64); \
	    [ "$$(./ck text translation/digest-stdin.ck <"$$work/piece" | ./ck text translation/hex-stdin.ck)" = "$$want" ] && [ "$$(./ck text translation/hex-digest-stdin.ck <"$$work/piece")" = "$$want" ] && [ "$$(./ck text translation/digest-path.ck 3<"$$work/piece-path" | ./ck text translation/hex-stdin.ck)" = "$$want" ] && [ "$$(./ck text translation/hex-digest-path.ck 3<"$$work/piece-path")" = "$$want" ] || { echo "digest: a stored digest program answered other than shasum $$want for $$n bytes"; exit 1; }; \
	    [ $$n -gt 100 ] || [ "$$(./ck text translation/hex-stdin.ck <"$$work/piece")" = "$$(od -An -tx1 -v "$$work/piece" | tr -d ' \n')" ] || { echo "digest: the hex of $$n bytes differs from od's"; exit 1; }; \
	    [ $$n -gt 100 ] || { base64 <"$$work/piece" | tr -d '\n' | ./ck text translation/base64-decode.ck >"$$work/decoded" && cmp -s "$$work/decoded" "$$work/piece" || { echo "digest: the base64 of $$n bytes was not decoded to them"; exit 1; } }; done; \
	  head -c 16411 /dev/urandom >"$$work/stream"; printf '%s' '(let pieces {from | (let piece (file "/dev/stdin" (tuple from 37)) (choice piece (if ((count piece) = 37) (call (self) (from + 37)) (fail))))} got (all (call pieces 0)) (pack bytes (all (let block (child got (range 0 (count got))) (byte block (range 0 (count block)))))))' | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/pieces.ck"; \
	  readers=; for i in 1 2 3 4 5 6 7 8; do { cat "$$work/stream" | ./ck text "$$work/pieces.ck" >"$$work/pieces.$$i"; } & readers="$$readers $$!"; done; wait $$readers; \
	  for i in 1 2 3 4 5 6 7 8; do cmp -s "$$work/stream" "$$work/pieces.$$i" || { echo "digest: of eight readers at once, each taking a pipe in pieces of 37 bytes, reader $$i gave back other bytes, $$(wc -c <"$$work/pieces.$$i" | tr -d ' ') of 16411"; exit 1; }; done; \
	  if [ "$$(uname -s)" = Darwin ]; then \
	    printf '%s' '(let signal (file "/dev/fd/3" (tuple 0 1)) (if ((count signal) = 1) (count (all (range 0 200000))) (fault e.short)))' | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/wait.ck"; \
	    allowance() { for t in $$(seq 1 100); do a=$$($(call fb,show $$1) 2>/dev/null | sed -n 's/^memory allowance \([0-9]*\) bytes$$/\1/p'); [ -n "$$a" ] && { echo "$$a"; return; }; sleep 0.1; done; }; \
	    held=$$(( $$(sysctl -n vm.page_free_count) * $$(sysctl -n hw.pagesize) / 10 * 9 )); [ $$held -le 4294967296 ] || held=4294967296; \
	    mkfifo "$$work/held" "$$work/release" "$$work/go"; \
	    perl -e 'my $$x = "\1" x $$ARGV[0]; open(my $$h, ">", $$ARGV[1]) or die; print $$h "held\n"; close $$h; open(my $$r, "<", $$ARGV[2]) or die; my $$l = <$$r>; exit(length($$x) == $$ARGV[0] ? 0 : 1);' $$held "$$work/held" "$$work/release" & neighbour=$$!; \
	    read -r said <"$$work/held"; CK_FB=/ck.held.$$$$ ./ck run "$$work/wait.ck" 3<>"$$work/go" >"$$work/beside" & run=$$!; \
	    beside=$$(allowance /ck.held.$$$$); echo released >"$$work/release"; wait $$neighbour; printf g >"$$work/go"; wait $$run; \
	    printf g >"$$work/g"; CK_FB=/ck.rest.$$$$ ./ck run "$$work/wait.ck" 3<"$$work/g" >"$$work/rest"; rest=$$(allowance /ck.rest.$$$$); \
	    $(call fb,drop /ck.held.$$$$) >/dev/null; $(call fb,drop /ck.rest.$$$$) >/dev/null; \
	    [ "$$said" = held ] && [ -n "$$beside" ] && [ "$$beside" = "$$rest" ] && [ "$$(cat "$$work/beside")" = 'node [#4 400d03]' ] && [ "$$(cat "$$work/rest")" = 'node [#4 400d03]' ] || { echo "allowance: a start beside a neighbour holding $$held bytes of the free pages was given '$$beside' bytes and answered '$$(cat "$$work/beside")'; at rest '$$rest' and '$$(cat "$$work/rest")'"; exit 1; }; \
	    echo "allowance: a start made while a neighbour held $$held bytes of the free pages was given the allowance a start at rest is given, the machine's share and not the free pages of that moment, and answered once they were given back"; \
	    acct=/ck.acct.$$$$; waits=/ck.waits.$$$$; mkfifo "$$work/give"; \
	    printf '%s' "(seq (step (read (file \"share/account.ck\"))) (note account.name \"$$acct\") (account.ready) (let slot (account.hold 2 ((account.capacity 2) - 33554432)) marked (file \"$$work/claimed\" \"held\" store) given (file \"/dev/fd/3\" (tuple 0 1)) (account.give slot)))" | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/neighbour.ck"; \
	    printf '%s' '(let size (68 * 1048576) last (size - 8) slot (take "account" size) (seq (store slot last 8 size) (load slot last 8)))' | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/grows.ck"; \
	    ./ck run "$$work/neighbour.ck" 3<>"$$work/give" >"$$work/neighbour" 2>&1 & neighbour=$$!; \
	    for t in $$(seq 1 200); do [ -s "$$work/claimed" ] && break; sleep 0.05; done; \
	    CK_ACCOUNT=$$acct CK_FB=$$waits ./ck run "$$work/grows.ck" >"$$work/grown" 2>&1 & run=$$!; \
	    waited() { echo show $$waits waited | $(FB) 2>/dev/null | grep -E "^[0-9]+$$" || :; }; \
	    for t in $$(seq 1 100); do seen=$$(waited); [ -n "$$seen" ] && [ "$$seen" -gt 0 ] && break; sleep 0.1; done; \
	    kill -0 $$run 2>/dev/null && live=yes || live=no; printf g >"$$work/give"; wait $$neighbour; wait $$run; ended=$$?; all=$$(waited); $(call fb,drop $$waits) >/dev/null; \
	    [ -n "$$seen" ] && [ "$$seen" -gt 0 ] && [ $$live = yes ] && [ $$ended = 0 ] && [ "$$(cat "$$work/grown")" = 'node [#4 00004004]' ] && [ "$$(cat "$$work/neighbour")" = 'node [#4 01]' ] && [ "$$all" -ge "$$seen" ] || { echo "account: a run beside a neighbour holding all of the machine's account but 32 MiB was seen waiting '$$seen' ns, running $$live, ended $$ended with '$$(cat "$$work/grown")', the neighbour '$$(cat "$$work/neighbour")', waited in all '$$all' ns"; exit 1; }; \
	    echo "account: a run whose growth past 64 MiB met a neighbour holding all of the machine's account but 32 MiB waited on it, its wait seen growing in its region ($$seen ns), and answered once the neighbour gave its claim back, having waited $$all ns"; fi; \
	  head -c 40 /dev/urandom >"$$work/w"; head -c 32 /dev/urandom >"$$work/r"; printf 'a request\n' >"$$work/q"; \
	  [ "$$(./ck text translation/answer-key.ck 3<"$$work/w" 4<"$$work/r" 5<"$$work/q")" = "$$(cat "$$work/w" "$$work/r" "$$work/q" | shasum -a 256 | cut -c1-64)" ] || { echo "digest: the key of an answer is not the SHA-256 of the three files laid end to end"; exit 1; }; \
	  for s in 'A' 'AAA' 'AA=A' 'A=AA' 'AAAA=AAA' 'AA==AAAA' 'A===' 'AA!A' 'AAAA ' 'A.AA' '@@@@'; do printf %s "$$s" | ./ck text translation/base64-decode.ck >/dev/null && { echo "digest: base64-decode took '$$s'"; exit 1; }; done; \
	  echo "digest: (id path file), read in pieces of 1 MiB, answered what the whole digest and shasum answer at 0, 55, 56, 63, 64 and 65 bytes and across a piece, and nothing for a path with no file; a later process answered the digest its folder keeps, a file changed in place with its size and time put back was hashed again, and of three kept files and a use the bound kept the two used last; on AArch64 the leaf of the SHA-256 instructions answered what the form compiler's leaf of digest.main answers at 14 sizes from 0 to 4159 bytes, and what shasum answers for 16 MiB; the stored programs that digest stdin or a path, hex it, join three files into a key answered what shasum and od answer, and base64-decode what base64 encodes and nothing for eleven forms it must refuse; eight readers at once, each taking a pipe of 16411 bytes in pieces of 37 through (file \"/dev/stdin\" (list at n)), gave back every byte"; \
	  printf 'POST /v1/chat/completions HTTP/1.1\r\nHost: localhost\r\nContent-Type: application/json\r\nContent-Length: 2\r\nConnection: close\r\n\r\n{}' >"$$work/post"; \
	  printf 'HTTP/1.1 200 OK\r\nServer: peer\r\ncontent-length: 7\r\n\r\n{"a":1}after' >"$$work/answered"; rm -f "$$work/door"; \
	  perl -MIO::Socket::UNIX -MIO::Select -e 'my $$parent=getppid; my ($$path,$$need,$$ans,$$posted)=@ARGV; unlink $$path if -e $$path; my $$listener=IO::Socket::UNIX->new(Type=>SOCK_STREAM,Local=>$$path,Listen=>1) or die $$!; print STDOUT "listening\n"; close STDOUT; my $$ready=IO::Select->new($$listener); until ($$ready->can_read(1)) { exit 1 if getppid != $$parent } my $$peer=$$listener->accept or die $$!; my ($$got,$$chunk)=("",""); while (length($$got)<$$need) { my $$n=sysread($$peer,$$chunk,$$need-length($$got)); die "short request" unless $$n; $$got.=$$chunk; } open my $$out, ">", $$posted or die $$!; binmode $$out; print {$$out} $$got; close $$out; die "request stream closed before the response" if IO::Select->new($$peer)->can_read(0.1); open my $$in, "<", $$ans or die $$!; binmode $$in; local $$/; print {$$peer} <$$in>; close $$peer or die $$!;' "$$work/door" "$$(wc -c <"$$work/post")" "$$work/answered" "$$work/posted" >"$$work/listening" & \
	  read -r said <"$$work/listening" && [ "$$said" = listening ] || { echo "http: the peer did not listen"; exit 1; }; \
	  printf '(seq (step (read (file "translation/json.ck"))) (step (read (file "translation/http.ck"))) (let reply (http.exchange "%s" "POST" "/v1/chat/completions" "{}" 10) (if ((http.status reply) = 200) (http.body reply) "no")))' "$$work/door" | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/http.ck"; \
	  ./ck text "$$work/http.ck" >"$$work/body" || :; if test "$$(cat "$$work/body")" = '{"a":1}' && cmp -s "$$work/posted" "$$work/post"; \
	  then echo "http: translation/http.ck posted a request through the door, the bytes the check expects, and read the status and a body of the length a header of any case gave"; \
	  else echo "http: answered '$$(cat "$$work/body")', the peer was posted '$$(cat "$$work/posted")'"; exit 1; fi; \
	  printf '%s' '(seq (host "write" 1 "x" 1) (call {| (call (self))}))' | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/unowned"; mkfifo "$$work/ready"; \
	  (CK_NO_BOOT=1 ./ck run "$$work/unowned" >"$$work/ready" & echo $$! >"$$work/walker"; wait) & owner=$$!; \
	  ready=$$(dd if="$$work/ready" bs=1 count=1 2>/dev/null); child=$$(cat "$$work/walker"); kill -9 $$owner; wait $$owner 2>/dev/null || :; \
	  n=0; while kill -0 $$child 2>/dev/null && [ $$n -lt 200 ]; do n=$$((n+1)); sleep .05; done; \
	  if kill -0 $$child 2>/dev/null; then kill -9 $$child; echo "live: a private walker outlived its owner"; exit 1; fi; test "$$ready" = x; \
	  printf '%s' '(seq (host "write" 1 "x" 1) (call {| (seq (host "usleep" 20000) (call (self)))}))' | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/sleeper"; \
	  CK_NO_BOOT=1 ./ck run "$$work/sleeper" >"$$work/nameless.ready" & nameless=$$!; CK_FB=$$name.ref CK_NO_BOOT=1 ./ck run "$$work/sleeper" >"$$work/named.ready" & named=$$!; \
	  n=0; until [ -s "$$work/nameless.ready" ] && [ -s "$$work/named.ready" ] || [ $$n -gt 200 ]; do n=$$((n+1)); sleep 0.05; done; \
	  bypid=$$($(call fb,show $$nameless) 2>&1 | sed 1,5d); byname=$$($(call fb,show $$name.ref) 2>&1 | sed 1,5d); listed=$$($(call fb,list) 2>/dev/null | grep -c "^/ck.pid.$$nameless  pid $$nameless "); \
	  kill -9 $$nameless $$named; wait $$nameless $$named 2>/dev/null || :; $(call fb,drop /ck.pid.$$nameless) >/dev/null 2>&1; $(call fb,drop $$name.ref) >/dev/null 2>&1; \
	  [ -n "$$byname" ] && [ "$$bypid" = "$$byname" ] && [ "$$listed" = 1 ] || { echo "asked: a run with no name, asked by its pid, was listed $$listed times as /ck.pid.$$nameless, and its reading differs from the same run named from its start:"; printf '%s\n' "$$byname" > "$$work/byname"; printf '%s\n' "$$bypid" | diff "$$work/byname" - | head -20; exit 1; }; \
	  ways=; for way in fails stopped killed; do $(MAKE) --no-print-directory planted-ends WAY=$$way PID="$$work/planted.$$way" > /dev/null 2>&1 & ways="$$ways $$!"; done; wait $$ways 2> /dev/null; \
	  for way in fails stopped killed; do p=$$(cat "$$work/planted.$$way"); n=0; while kill -0 $$p 2> /dev/null && [ $$n -lt 600 ]; do n=$$((n+1)); sleep 0.05; done; \
	    ! kill -0 $$p 2> /dev/null || { kill -9 $$p; echo "live: the run of a check that $$way midway was still going 30 s after"; exit 1; }; \
	    shell=$$(cat "$$work/planted.$$way.shell"); stays=no; ! $(call fb,drop /ck.planted.$$shell) > /dev/null 2>&1 || stays=yes; \
	    case $$way:$$stays in fails:no|stopped:no|killed:yes) ;; *) echo "live: the region of a check that $$way midway: stayed $$stays, where only a shell killed outright leaves one"; exit 1;; esac; done; \
	  gone=$$(./ck run ground/ended-regions.ck); [ "$$gone" = 'node (#16 [#2 797979797979797979797979797979797979] [#2 6e6e6e797979797979797979797979797979] #33 #33 [#2 6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e] #32 #32)' ] || { echo "live: the regions of ended runs, y for each of 18 made, oldest first (all y), and once a table of them is swept (three n, fifteen y); whether one run again stays and a run of targets stays (yes); each of the 18 once their shell lets go (all n), and those two (no): $$gone"; exit 1; }; \
	  p="$$work/run.ends"; perl -e 'alarm 20; exec @ARGV' $(MAKE) --no-print-directory planted-run HOLD=0 DIR="$$work" PID="$$p" > /dev/null 2>&1 || { echo "live: a run whose target ended did not itself end"; exit 1; }; \
	  read shell dir < "$$p.run"; n=0; while [ -e "$$dir" ] && [ $$n -lt 200 ]; do n=$$((n+1)); sleep 0.05; done; [ ! -e "$$dir" ] || { echo "live: a run that ended left its folder 10 s after"; exit 1; }; \
	  for way in group shell; do p="$$work/run.$$way";perl -e 'setpgrp; exec @ARGV' $(MAKE) --no-print-directory planted-run DIR="$$work" PID="$$p" > /dev/null 2>&1 & outer=$$!; \
	    n=0; until [ -s "$$p" ]; do n=$$((n+1)); [ $$n -le 600 ] || { echo "live: a planted run did not start its target"; exit 1; }; sleep 0.05; done; read shell dir < "$$p.run"; scratch=$$(cat "$$p.scratch"); test -d "$$scratch" || exit 1; child=$$(cat "$$p"); \
	    if [ $$way = group ]; then kill -9 -- -$$outer; else kill -9 $$shell; fi; wait $$outer 2> /dev/null || :; \
	    n=0; while { kill -0 $$child 2> /dev/null || [ -e "$$dir" ]; } && [ $$n -lt 200 ]; do n=$$((n+1)); sleep 0.05; done; \
	    ! kill -0 $$child 2> /dev/null && [ ! -e "$$scratch" ] && [ ! -e "$$dir" ] || { kill -9 $$child 2> /dev/null; echo "live: a run killed outright, its $$way, left a target's process or its folder 10 s after"; exit 1; }; done; \
	  if [ -n "$${CK_DEEP:-}" ]; then w="$$work/watch"; mkdir "$$w"; busy=$$((4 * $$(sysctl -n hw.ncpu 2> /dev/null || nproc))); \
	    ! $(MAKE) --no-print-directory watched-flows FLOWS="planted-slowed planted-hangs" LIMIT=8 SLOWED=16 BUSY=$$busy DIR="$$w" RUN_FILE="$$w/run" > "$$w/out" 2>&1 || { echo "watch: a run whose flow hung passed"; cat "$$w/out"; exit 1; }; \
	    rows=$$($(call fb,show $$(cat "$$w/run")) 2>&1 | grep '^outcome' | tr -d '()'); $(call fb,drop $$(cat "$$w/run")) > /dev/null 2>&1; \
	    for p in $$(cat "$$w/busy" "$$w/hangs.child" 2> /dev/null); do ! kill -0 $$p 2> /dev/null || { kill -9 $$p; echo "watch: a planted process, $$p, was left"; exit 1; }; done; \
	    case "$$rows" in *'list "planted-slowed" "ok" '*'list "planted-hangs" "STOPPED-AT-8-S" '*'list "machine" "paced" '*) ;; *) echo "watch: its rows: $$rows"; cat "$$w/out"; exit 1;; esac; \
	    [ -e "$$w/slowed.done" ] && [ ! -e "$$w/hangs.done" ] && grep -Eq '^watched: its flows took [0-9]+ s by the clock, [0-9]+ s at the pace of a quiet run; failed: planted-hangs$$' "$$w/out" || { echo "watch: what the plants left: $$(ls "$$w" | tr '\n' ' ')"; cat "$$w/out"; exit 1; }; \
	    echo "watch: a flow slowed to 16 s by the clock by $$busy busy loops of its own ended within its 8 s at the pace of a quiet run, and one that waited past them was stopped with its child"; fi; \
	  echo "asked: a run with no name, asked by its pid, took the name /ck.pid.PID, was listed under it and read, all but its step, pid and allowance, as the same run named from its start"; \
	  echo "ends: a shell of a check that failed, one that was stopped by a signal and one that was killed outright, each with a run waiting for a signal that never came, left no process of it; a run with a target in a group of its own ended with its target and took its folder, and one whose whole group was killed outright and one whose shell alone was left no process of the target and no folder"


# How many maps ground/metal-holds.ck compares with twice as many: few under make check, more here.
METAL_ROUNDS ?= 2
# The full run and the deep run. Both run the catalogue's targets beside each other, each in a lane of its own, and how many
# run at once is the run's own choice, made in its region by ground/run.ck: the targets are planned longest first by the
# seconds they last took (beside each verdict, of the processor and by the clock), at least as many run as that plan needs to
# end with its longest target, and more while what each took of the processors fits in what stood idle: the run reads the
# processors' idle ticks each second (host_statistics or the CPU rows in /proc/stat) and counts what it admitted since as taken. Each choice is a row of
# the region with what it was made from, and at the end the run's rows are held against them. Each target's output is printed whole when it ends. Each target
# runs in a process group of its own. One still running after $(LIMIT) seconds is stopped, its whole group, and counts as failed:
# a plant that makes code loop ends with its check. When a target ends, whatever is left of its group is listed, stopped and
# counts as failed too, so the run leaves no process behind; a run killed from outside leaves none either (the guard, above
# planted-run). A target that fails fails the run.
#
# The full run, `make check-full`, has $(BUDGET) seconds. It keeps them in two ways.
# A verdict is kept. A target that ended as expected leaves in $(VERDICTS) an entry of the files it read, each with its digest, and the
# files it asked for that were not there. The bootstrap notes them (CK_READS): every file a process read, by the path the host
# has for it, so a file given as the input is named as itself, and a file of a copy of the tree is the file it was copied
# from. A file can reach a target by other hands than the bootstrap's: cat into a pipe, cmp, cc, codesign, or a process killed
# before it wrote its notes. So beside them stand the files the target's recipe names, read from make's own database
# ($(RECIPE_NAMES)): its lines, the values of the variables they call, and the recipes of the targets they make in turn, every
# word of them that is a file of the checkout. Beside them stands one digest of what every target stands on: the executables,
# the Makefiles, the files the start of every run reads, and the versions of the tools found on this host. While all of that is as it was the target is not run again: its verdict is still true, and the run says
# so. An entry is named by the target, that digest and the digest of its own lines (v.TARGET.KEY.LINES), so each version stands
# beside the others and none is written over: main and a branch, or two checkouts, keep their verdicts side by side, and one that
# holds is marked used. A target that runs again at a content whose verdict holds, as the deep run does, ends that one first.
# The folder is held to $(VERDICTS_BYTES) bytes by taking away the entries used longest ago. A target that runs gets an image
# folder of its own, begun with the start's two images only, so every other start is made
# once in it and its files are noted. Its walked ledger (.walked) is then its own too: a ledger many targets walk sums their heat,
# and every start made in it compiles again what that heat pays for, seconds each, which the run does not win back; a target
# whose processes read a start made in another target's folder of the run fails (SHARED-IMAGES). What a verdict does not see: a file a program opens through the host's own rows by name
# (the flows that do so read and write folders their check makes), a file another hand reads by a name the recipe computes as
# it runs and the bootstrap never opens, and the time; each run plants a changed file, a file that appears, a file a recipe
# hands a process through a pipe from a target it makes by a variable, a changed key and a second content kept beside the
# first, and each must end, or keep, the verdict it should; and it plants three entries and a use, of which the bound must keep
# the two used last.
# What does not fit is left to the deep run. The targets are rows of the node ground/units.ck, which answers a line for each:
# whether the full run runs it (full) or leaves it (deep), its name and what it covers. A row marked deep is not run by the full run: its verdict is used while it holds, and when it does
# not the run says the target is left to `make check-deep`. The deep run has no budget and reuses nothing: it runs every
# target, and each leaves its verdict. It is run on demand and before a release. No row holds a time: a target that ends
# as expected leaves the seconds of the processor and of the clock it took beside its verdict entry (s.TARGET.KEY.LINES), and each run
# says what the rows marked full and deep took when they last ran on this machine, at whatever content. Which rows are marked deep is chosen
# by a person from that line, so that what is marked full fits the budget when nothing is kept.
# At its end a run prints its seconds against the budget, what it ran with each target's seconds by the clock and of the
# processor, what it reused and what it left. A target's time is printed and judged by whoever reads it, since a time moves without
# a defect; the run's own total is the budget someone decided, so a full run whose total, at the pace of a quiet run, is over it fails.
# The budget's seconds are those of a quiet run, since the clock and the processor's seconds both grow when other work has the
# machine (the same tree, the same target: 182 s of the processor at a load of 8 and 233 s at 63). So a run measures the machine
# beside itself: every few seconds it starts a process that does one fixed piece of work, $(PACE_WORK) additions, which no file of
# the tree can change. Each sample measures both elapsed and child CPU time. Even a busy first
# run can discount time spent waiting for a processor. A faster reference from a whole run
# also catches stretches where the processor itself is slow. No stretch counts above its clock.
# A target's $(LIMIT) s are counted the same way, so one that only waited for the machine is not stopped as if it
# hung; when the sampler says nothing for a minute its watch counts the clock again. The sampler is started anew each time because
# a process that slept is handed the processor first and does not feel the others (measured: asleep between samples it read 48
# busy processes as none). It is a line of the Makefile and not Form on purpose: a measure made of the tree would move with it.
# The run's state is rows in a named region that ground/run.ck holds for its length (AGENTS.md says how to watch it): the lanes, and make check's
# flows, tell it what happens to each target and the summary is printed from what it answers.
BUDGET := 213
PACE_WORK := 30000000
LIMIT ?= 600
PROCESS_GROUP = $$(perl -e 'print getpgrp')
RENDERS ?= 6
SHARDS := 6
# A verdict is judged by content: the key of the executables, tools and start, and the bytes of each file a target read, named
# from the root of its checkout. So every checkout on this machine keeps them in one place and takes what another judged at the same
# content, as it shares the turn. An entry is a few kilobytes; 16 MB hold the verdicts of more than fifteen contents of every target.
VERDICTS_BYTES := 16777216
VERDICTS = $(if $(TURN),$(TURN_DIR)/verdicts,$(CURDIR)/.ck-verdicts)
# The files each target's recipe names: awk reads make's database (make -pq) and, for each target of goals, takes its lines, the
# values of the variables they call and the recipes of the targets they make or stand on as phony ones, and writes every word of
# them that names a file under root, or a planted one under V, to t/TARGET.named.
define RECIPE_NAMES
/^# (makefile|environment|automatic|default|command line)/ { vsec = 1; next } vsec && /^[A-Za-z_.][A-Za-z0-9_.-]* :?= / { v = $$0; sub(/^[^=]*= ?/, "", v); val[$$1] = v; vsec = 0; next } { vsec = 0 } /^\.PHONY:/ { for (i = 2; i <= NF; i++) phony[$$i] = 1; next } /^[^#\t ][^=]*:([^=]|$$)/ && !/^[^:]*:=/ { cur = $$0; sub(/:.*/, "", cur); p = $$0; sub(/^[^:]*:+ */, "", p); pre[cur] = pre[cur] " " p; recipe[cur] = recipe[cur] ""; next } /^\t/ && cur != "" { recipe[cur] = recipe[cur] "\n" $$0; next } /^$$/ { cur = "" } function refs(s,   r) { gsub(/\$$\$$/, "", s); while (match(s, /\$$[({](call )?[A-Za-z_][A-Za-z0-9_.-]*/)) { r = substr(s, RSTART + 2, RLENGTH - 2); sub(/^call /, "", r); s = substr(s, RSTART + RLENGTH); if (!(r in seen) && (r in val)) { seen[r] = 1; text = text "\n" val[r]; refs(val[r]) } } } function closure(g,   n, l, i, k, w, j) { if (g in done) return; done[g] = 1; text = text "\n" recipe[g]; refs(recipe[g]); n = split(text, l, /\$$[({]MAKE[)}]/); for (i = 2; i <= n; i++) { sub(/[;|&<>].*/, "", l[i]); k = split(l[i], w, /[ \t"\\]+/); for (j = 1; j <= k; j++) if (w[j] !~ /^-|=/ && (w[j] in recipe)) closure(w[j]) } k = split(pre[g], w, / +/); for (j = 1; j <= k; j++) if (w[j] in phony) closure(w[j]) } END { n = split(goals, gs, / +/); for (i = 1; i <= n; i++) { if (gs[i] == "") continue; split("", done); split("", seen); split("", out); text = ""; closure(gs[i]); gsub(/\$$\$$/, "", text); k = split(text, w, /[^A-Za-z0-9_.\/+-]+/); for (j = 1; j <= k; j++) { f = w[j]; sub(/^\.\//, "", f); if (f ~ /^[A-Za-z0-9_+-][A-Za-z0-9_.\/+-]*\.[A-Za-z0-9]+$$/) out[root "/" f] = 1; else if (index(f, V "/") == 1) out[f] = 1 } file = t "/" gs[i] ".named"; for (f in out) print f > file; close(file) } }
endef
FLOWS := flow-walker flow-held flow-rows flow-exchange flow-signed-controls flow-derivative flow-stewardship flow-resume flow-dispatch flow-projection \
         flow-reconnection flow-render flow-translation-delivery flow-participant-account flow-translation-reference flow-key-recovery
UNITS := $(sort recheck ground-isolated ground-isolated-slow ground-files ground-files-form ground-together held-back-packages settled-hosts store-past-reservation $(FLOWS) $(CHECK_FLOWS) $(filter-out check-held-back,$(FULL_ONLY)))
# The run's watch, shared by the full and deep runs and by make check. $(run_dir) makes the run's folder $$t, which the guard
# ends with every group it names; $(pace_sampler) starts the sampler, which measures the machine beside the run into $$t/pace;
# $(call run_open,NAME,FILE) starts the region ground/run.ck holds, names it in FILE, and gives the shell ask and tell, a row
# with the key $$short; $(call watched,ENV,COMMAND) runs COMMAND for $$target as a group of its own under its $(LIMIT) s, counted
# at the pace of a quiet run, and leaves r, group and cpu; $(told) tells its row; $(run_close) ends the run with its row machine.
run_dir = t=$$(if [ "$$(uname -s)" = Darwin ]; then mktemp -d /tmp/ck.XXXXXX; else mktemp -d; fi) || exit 1; live() { awk '/^done /{d[$$2]=1;next} /^[0-9]/{p[NR]=$$1} END{for(i in p) if(!(p[i] in d)) print p[i]}' "$$1"; }; $(call guard,$$t) trap 'for g in $$(live "$$t/groups" 2>/dev/null); do kill -KILL -- -$$g 2>/dev/null; done; kill $$(cat "$$t/run.pid" 2>/dev/null) 2>/dev/null; rm -rf "$$t"' EXIT; trap 'exit 1' INT TERM;
pace_sampler = ref=$$(cat "$(VERDICTS)/pace" 2> /dev/null); (perl -MTime::HiRes=time,sleep -e '($$f, $$p, $$ref) = @ARGV; $$s = $$last = time; $$paced = 0; while (kill 0, $$p) { $$a = time; system $$^X, "-e", q{$$x = 0; $$x += $$_ for 1 .. $(PACE_WORK)}; last if $$?; $$now = time; $$d = $$now - $$a; (undef,undef,$$u,$$k) = times; $$cpu = $$u + $$k - $$prior; $$prior = $$u + $$k; $$cpu = $$d if $$cpu <= 0 || $$cpu > $$d; $$base = $$ref > 0 && $$ref < $$cpu ? $$ref : $$cpu; $$paced += ($$now - $$last) * $$base / $$d; $$last = $$now; open F, ">>", $$f or exit; printf F "%.3f %.3f %.4f\n", $$now - $$s, $$paced, $$cpu; close F; sleep 2.4 }' "$$t/pace" $$$$ "$${ref:-0}" > /dev/null 2>&1 &);
define run_open
run=/ck.run.$$$$; prev=$$(cat $(2) 2> /dev/null); [ -z "$$prev" ] || $(call fb,list) 2> /dev/null | grep -q "^$$prev  pid " || $(call fb,drop "$$prev") 2> /dev/null; opened=$$(date +%s); \
  ( { CK_FB=$$run CK_MEMORY_BYTES=268435456 ./ck run ground/run.ck > "$$t/run.out" 2>&1 & echo $$! > "$$t/run.pid"; status=0; wait $$! || status=$$?; echo $$status > "$$t/run.status"; } > /dev/null 2>&1 & ); \
  until [ -s "$$t/run.pid" ]; do sleep 0.01; done; echo $$run > $(2); \
  how() { sleep 0.2; echo "status $$(cat "$$t/run.status" 2> /dev/null || echo unknown) (over 128: the signal that ended it), $$(( $$(date +%s) - opened )) s after its start and $$n looks for its region"; }; \
  ask() { printf '%s\n%s' $$run "$$1" | ./ck text region/ask.ck region/all.ck 2> /dev/null; }; \
  n=0; until $(call fb,show $$run) > /dev/null 2>&1 || [ $$n -gt 200 ]; do \
    if ! kill -0 "$$(cat "$$t/run.pid")" 2>/dev/null; then echo "$(1): the run $$run ended before its region was seen, with $$(how); it said:" >&2; cat "$$t/run.out" >&2; exit 1; fi; \
    n=$$((n+1)); sleep 0.05; done; \
  begun=$$(ask yes | tr -d '\n'); case "$$begun" in '(list "node"'*) ;; *) ended="ended with $$(how)"; ! kill -KILL $$(cat "$$t/run.pid") 2> /dev/null || ended="did not start in $$(( $$(date +%s) - opened )) s"; $(call fb,drop $$run) 2> /dev/null; \
    echo "$(1): the run $$run ($$(cat "$$t/run.pid")) $$ended, so it takes no row (region/asking.ck, ask.started): $$begun; it said: $$(head -c 600 "$$t/run.out" | tr '\n' ' ')"; exit 1;; esac; \
  tell() { ! kill -0 $$$$ 2> /dev/null && exit 1; [ ! -s "$$t/untold" ] || return 0; ask "(note \"run\" (all (choice (let rows (held \"run\") (child rows (range 0 (count rows)))) (quote (list \"$$1\" \"$$2\" $$3 $$4 \"$$short\")))))" > "$$t/told.$$1" || :; \
    grep -q '^(list "node"' "$$t/told.$$1" || echo "$$1 $$2: $$(tr -d '\n' < "$$t/told.$$1")" >> "$$t/untold"; rm -f "$$t/told.$$1"; };
endef
define watched
$(1) /usr/bin/time -p $(call grouped,$$t) sh -c 'echo $$$$ > "$$0"; exec "$$@"' "$$t/$$target.group" $(2) > "$$t/$$target.log" 2>&1 & timer=$$!; \
  perl -MTime::HiRes=time,sleep -e '($$lim, $$pid, $$late, $$f) = @ARGV; sub paced { open F, "<", $$f or return; seek F, -80, 2; local $$/; $$_ = <F>; close F; /(\S+) \S+\n\z/ ? $$1 : undef } $$prev = paced; $$at = time; $$e = 0; while ($$e < $$lim) { sleep 1; $$n = paced; $$now = time; $$prev //= $$n; if (defined $$n && $$n != $$prev) { $$e += $$n - $$prev; $$prev = $$n; $$at = $$now } elsif ($$now - $$at > 60) { $$e += $$now - $$at; $$at = $$now; $$prev = $$n } } open F, "<", $$pid or exit 1; my $$g = <F>; close F; $$g =~ /^[1-9][0-9]*$$/ or exit 1; chomp $$g; open F, ">", $$late; for (qx{ps -axo pgid,time}) { print F $$_ if /^\s*$$g\s/ } close F; my @members = grep { /^[1-9][0-9]*$$/ && $$_ != $$g } split /\s+/, qx{pgrep -g $$g}; if (@members) { kill "TERM", @members } else { kill "TERM", $$g } sleep 2; kill "KILL", -$$g if kill 0, -$$g' $(LIMIT) "$$t/$$target.group" "$$t/$$target.late" "$$t/pace" & watch=$$!; \
  wait $$timer || r=FAILED; [ -e "$$t/$$target.late" ] || kill $$watch 2>/dev/null; wait $$watch 2>/dev/null; group=$$(cat "$$t/$$target.group" 2>/dev/null); kill -0 $$$$ 2> /dev/null || exit 1; \
  if [ -e "$$t/$$target.late" ]; then r=STOPPED-AT-$(LIMIT)-S; fi; \
  n=0; while [ -n "$$group" ] && pgrep -g $$group > /dev/null && [ $$n -lt 20 ]; do sleep 0.1; n=$$((n + 1)); done; \
  if [ -n "$$group" ] && pgrep -g $$group > /dev/null; then r=LEFT-PROCESSES; echo "$$target left behind: $$(pgrep -g $$group -l | tr '\n' ' ')" >> "$$t/$$target.log"; kill -KILL -- -$$group 2>/dev/null; fi; [ -z "$$group" ] || echo "done $$group" >> "$$t/groups"; \
  [ $$r != ok ] || ! grep -q '^ck: the rule that chooses for a start ended in a fault' "$$t/$$target.log" || r=FAULTED-CHOICE; \
  cpu=$$(tail -5 "$$t/$$target.log" | awk '$$1 == "user" || $$1 == "sys" { c += $$2 } END { printf "%d", c + 0.5 }'); if [ -s "$$t/$$target.late" ]; then cpu=$$(awk -v cpu=$$cpu '{ n=split($$2,a,":"); c+=a[n]+60*a[n-1]+(n>2?3600*a[n-2]:0) } END { n=int(c+0.5); print (n>cpu ? n : cpu) }' "$$t/$$target.late"); fi; \
  awk '{ line[NR] = $$0 } END { n = NR; if (n >= 3 && line[n-2] ~ /^real / && line[n-1] ~ /^user / && line[n] ~ /^sys /) n -= 3; for (i = 1; i <= n; i++) print line[i] }' "$$t/$$target.log"
endef
told = [ $$r = ok ] || tell $$target "said: $$(grep -v -e '^real ' -e '^user ' -e '^sys ' -e '^make[^ ]*: \*\*\*' "$$t/$$target.log" | tail -4 | LC_ALL=C tr -d '"\\\000-\011\013-\037' | tr '\n' ' ' | tr -s ' ' | cut -c1-900)" 0 0; tell $$target $$r $$(( $$(date +%s) - s )) $$cpu;
run_close = total=$$(( $$(date +%s) - start )); paced=$$(tail -1 "$$t/pace" 2> /dev/null | awk -v total=$$total '{ p = $$1 > 0 ? total * $$2 / $$1 : total; if (p > total) p = total; printf "%d", p + 0.5 }'); paced=$${paced:-$$total}; tell machine paced $$total $$paced; ask '(note "run.end" yes)' > /dev/null; n=0; while kill -0 $$(cat "$$t/run.pid") 2> /dev/null && [ $$n -lt 200 ]; do n=$$((n+1)); sleep 0.05; done;
# What the flows' code declined, held against what the tree keeps: each record of ground/kept-declines.ck is a recipe, a
# kind and a reason (as saved("declined") answers them) and why that decline stays. $(call declines_new,DIR,KEPT) sums the rows
# a run's regions left in DIR by recipe, kind and reason, and says each that KEPT does not keep, with its calls and regions.
declines_new = kept=$$(printf '%s\n' "file(\"$(2)\") * {.0, .1, .2}" | ./ck text nums/ask.ck 2> /dev/null) || kept=; \
  for f in $(1)/*; do [ -f "$$f" ] && awk -F'\t' -v at="$$(basename "$$f" | tr : / | sed 's/\.\.*/./g; s/\.$$//')" '{ print $$0 "\t" at }' "$$f"; done | \
  awk -F'\t' -v kept="$$kept" 'BEGIN { n = split(kept, k, "\n"); for (i = 1; i <= n; i++) K[k[i]] = 1 } { key = $$1 "\t" $$2 "\t" $$3; if (key in K) next; if (!(key in c)) o[++m] = key; c[key] += $$4; if (index(w[key] " ", " " $$5 " ") == 0) w[key] = w[key] " " $$5 } \
    END { for (i = 1; i <= m; i++) { split(o[i], p, "\t"); printf "%s kind %s reason %s, %d calls in%s\n", p[1], p[2], p[3], c[o[i]], w[o[i]] } }'
# After the flows: each decline no record keeps is named, as guidance, not failed; so are the records this tree keeps and the
# tree it came from (BASE, as check-bare asks it) did not. A planted row a planted record keeps and one it does not are read the same way first.
declines_said = mkdir "$$t/planted"; printf 'stream.word\t3\t0\t10\nground.paired\t3\t0\t2\n' > "$$t/planted/:ck.enter."; printf 'ground.paired\t3\t0\t1\n' > "$$t/planted/:ck.ask..ab"; \
  printf '(list (list stream.word 3 0 "planted"))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$t/planted-kept"; \
  planted=$$($(call declines_new,$$t/planted,$$t/planted-kept)); [ "$$planted" = 'ground.paired kind 3 reason 0, 3 calls in /ck.ask.ab /ck.enter' ] || { failed="$$failed declines"; echo "declines: of a planted kept decline and a planted new one in two regions, the new one alone was not named with its calls and regions: '$$planted'"; }; \
  new=$$($(call declines_new,$$CK_DECLINES,ground/kept-declines.ck)); calls=$$(cat "$$CK_DECLINES"/* 2> /dev/null | awk -F'\t' '{ s += $$4 } END { print s + 0 }'); \
  $(comparison_base) since=; before=; if [ -n "$$base" ] && git show "$$base:ground/kept-declines.ck" > "$$t/kept-before" 2> /dev/null; then before=$$(printf '%s\n' "file(\"$$t/kept-before\") * {.0, .1, .2}" | ./ck text nums/ask.ck 2> /dev/null); fi; \
    [ -z "$$base" ] || since=$$(printf '%s\n' 'file("ground/kept-declines.ck") * {.0, .1, .2, .3}' | ./ck text nums/ask.ck | awk -F'\t' -v before="$$before" 'BEGIN { n = split(before, b, "\n"); for (i = 1; i <= n; i++) B[b[i]] = 1 } !(($$1 "\t" $$2 "\t" $$3) in B) { printf "%s kind %s reason %s, %s; ", $$1, $$2, $$3, $$4 }'); \
  if [ -n "$$new" ]; then echo "declines: as guidance, the flows' code declined where no record of ground/kept-declines.ck keeps it: $$(printf %s "$$new" | tr '\n' ';'); make ask Q='region(\"/ck.name\") saved(\"declined\")' says it of a kept region"; \
  else echo "declines: the flows' code declined $$calls times, each a decline ground/kept-declines.ck keeps with its reason"; fi; \
  [ -z "$$since" ] || echo "declines: kept here and not in the tree this came from ($(BASE)): $$since";
# $(call flows_run,NAME,TARGETS,FILE,FIRST,LAST): targets one after another under the run's watch, each a group of its own, the
# state the rows of a region named in FILE. FIRST is said once the run's folder $$t stands, LAST before the line of the seconds.
define flows_run
$(run_dir) start=$$(date +%s); failed=; $(pace_sampler) short=none; $(4); $(call run_open,$(1),$(3)) \
  echo "$(1): its state is the region $$run, a row for each thing that happens to a flow; while it runs,  printf '%s\\\\n(held \"run\")' $$run | ./ck text region/ask.ck region/all.ck"; \
  export CK_DECLINES="$$t/declines"; mkdir "$$CK_DECLINES"; \
  for target in $(2); do s=$$(date +%s); r=ok; tell $$target running 0 0; \
    $(call watched,,$(MAKE) --no-print-directory $$target); \
    case $$r in ok) ;; STOPPED*) failed="$$failed $$target"; echo "$(1): $$target still ran after $(LIMIT) s, counted at the pace of a quiet run; it was stopped, with every process it started";; *) failed="$$failed $$target";; esac; \
    $(told) done; \
  $(run_close) $(5); $(declines_said) \
  [ ! -s "$$t/untold" ] || { failed="$$failed rows"; echo "$(1): the run $$run took no row it was told, and its process ended with $$(how): $$(tr '\n' ';' < "$$t/untold")"; }; \
  echo "$(1): its flows took $$total s by the clock, $$paced s at the pace of a quiet run$$([ -n "$$failed" ] && echo "; failed:$$failed" || echo ", each within its $(LIMIT) s")"; [ -z "$$failed" ]
endef
# The plants of the watch, which check-live runs in the deep run: a flow that waits on a child of its own past its limit, and one
# that works for SLOWED s by the clock while BUSY loops of its own have the machine. Each leaves in DIR the pids it started.
planted-hangs:
	@sleep 600 & echo $$! > "$(DIR)/hangs.child"; wait; : > "$(DIR)/hangs.done"
planted-slowed:
	@for i in $$(seq $(BUSY)); do perl -e 'alarm 300; 1 while 1' & echo $$! >> "$(DIR)/busy"; done; \
	  perl -e '$$e = time + shift; 1 while time < $$e' $(SLOWED); kill $$(cat "$(DIR)/busy"); : > "$(DIR)/slowed.done"
watched-flows:
	@$(call flows_run,watched,$(FLOWS),"$(RUN_FILE)",:,:)

# $(call lanes_run,DEEP): DEEP is 1 for the deep run and empty for the full run.
define lanes_run
@$(run_dir) start=$$(date +%s); ulimit -s 65520 2>/dev/null; export CK_MEMORY_BYTES=$${CK_MEMORY_BYTES:-2147483648}; \
  deep=$(1); export CK_DEEP="$$deep"; root=$$(pwd -P); mkdir -p "$(START_IMAGES)" "$(VERDICTS)" "$$t/cold"; CK_IMAGES="$(START_IMAGES)" ./ck run ground/add.ck > /dev/null; export CK_START_IMAGES="$(START_IMAGES)"; \
  export CK_FIXTURE_IMAGES="$$t/fixture-images"; ( d="$$CK_FIXTURE_IMAGES"; mkdir -m 700 "$$d" && { $(private_images) :; }; ) || exit 1; \
  case "$$(uname -m)" in arm64|aarch64) mkdir -p "$(STAGE_IMAGES)"; $(call stage_folder,"$(STAGE_IMAGES)"); CK_IMAGES="$(STAGE_IMAGES)" ./ck text lens/to-words.ck lens/all.ck < lens/rows.ck > /dev/null; export CK_STAGE_IMAGES="$(STAGE_IMAGES)";; esac; \
  CK_IMAGES="$$t/cold" CK_READS="$$t/start.reads" ./ck run ground/add.ck > /dev/null; \
  cold=$$(cd "$$t/cold" && pwd -P); tp=$$(cd "$$t" && pwd -P); \
  key() { { awk -v generated="$$cold/" '!/^\?/ && index($$0, generated) != 1' "$$t/start.reads" | sed "s|^$$root/||" | sort -u | tr '\n' '\0' | xargs -0 shasum -a 256; shasum -a 256 ck seed-run tools/fb.ck ice/port.ck ice/ledger.ck ice/tally.ck form/print.ck $(MAKEFILE_LIST); \
      for tool in "javac -version" "deno --version" "go version" "rustc --version" "dotnet --version" "python3 --version" "cc --version"; do $$tool 2>&1 || echo "no $$tool"; done; uname -sm; echo "$$1"; } | shasum -a 256 | cut -c1-64; }; \
  global=$$(key); [ $${#global} = 64 ] || { echo "full run: the key of the verdicts could not be made"; exit 1; }; \
  ./ck text ground/units.ck > "$$t/units"; [ "$$(cut -d' ' -f2 "$$t/units" | sort | tr '\n' ' ')" = "$(UNITS) " ] || { echo "full run: the rows of ground/units.ck are not the targets of the catalogue"; exit 1; }; \
  V="$(VERDICTS)"; latest() { ls -t "$$V"/s.$$1.* 2> /dev/null | head -1; }; \
  names() { awk -v t="$$t" -v root="$$root" -v V="$$V" -v goals="$$1" '$(RECIPE_NAMES)' "$$2"; }; \
  ($(MAKE) -pq --no-print-directory .ck-no-such-target > "$$t/db" 2> /dev/null; grep -q '^lanes-full:' "$$t/db" && names "$$(cut -d' ' -f2 "$$t/units" | tr '\n' ' ')" "$$t/db" && : > "$$t/names.done") & \
  $(pace_sampler) \
  took() { c=0; for u in $$(awk -v m=$$1 '$$1 == m { print $$2 }' "$$t/units"); do s=$$(latest $$u); [ -z "$$s" ] || c=$$((c + $$(awk '{ print $$1 + 0; exit }' "$$s"))); done; echo $$c; }; \
  spent() { for u in "$$@"; do s=$$(latest $$u); [ -z "$$s" ] || awk '{ print (NF > 1 ? $$2 : $$1) + 0, $$1 + 0; exit }' "$$s"; done | awk '{ k += $$1; c += $$2 } END { print k + 0, c + 0 }'; }; \
  unmeasured=$$(for u in $$(cut -d' ' -f2 "$$t/units"); do [ -n "$$(latest $$u)" ] || printf '%s ' $$u; done); \
  echo "full run: by the seconds of the processor each target took when it last ended as expected on this machine, what is marked full takes $$(took full) s when no verdict is kept, and what is marked deep $$(took deep) s more; not yet run here: $${unmeasured:-none}"; \
  holds() { [ -z "$$(sed -n 's/^absent //p' "$$1" | while IFS= read -r p; do [ ! -e "$$p" ] || echo "$$p"; done)" ] && sed '/^absent /d' "$$1" | shasum -a 256 -c --status - 2> /dev/null; }; \
  kept() { for v in $$(ls -t "$$V"/v.$$1.$$global.* 2> /dev/null); do if holds "$$v"; then touch "$$v"; return 0; fi; done; return 1; }; \
  keep() { n=0; until [ -e "$$t/names.done" ] || [ $$n -gt 600 ]; do n=$$((n+1)); sleep 0.05; done; [ -e "$$t/names.done" ] || return 1; \
      { cat "$$t/$$1.reads" "$$t/$$1.named" 2> /dev/null | sort -u | while IFS= read -r line; do case "$$line" in "?"*) q=1; p="$${line#?}";; *) q=0; p="$$line";; esac; \
        case "$$p" in "$$root"/*) r="$${p#$$root/}";; "$$V"/*) r="$$p";; *) r="$$p"; while :; do case "$$r" in */*) r="$${r#*/}";; *) r=; break;; esac; [ ! -f "$$r" ] || break; done;; esac; \
        case "$$r" in "") continue;; "$$V"/*) ;; .ck-*|*/.ck-*) continue;; esac; \
        if [ -f "$$r" ]; then echo "have $$r"; elif [ $$q = 1 ]; then echo "absent $$r"; fi; done | sort -u | (set --; while IFS= read -r line; do \
        case "$$line" in "have "*) set -- "$$@" "$${line#have }"; if [ "$$#" -ge 64 ]; then shasum -a 256 -- "$$@" || exit 1; set --; fi;; *) printf '%s\n' "$$line";; esac; done; \
        [ "$$#" -eq 0 ] || shasum -a 256 -- "$$@"); } > "$$t/$$1.verdict" && d=$$(shasum -a 256 < "$$t/$$1.verdict" | cut -c1-64) && \
        entry=$$1.$$global.$$d && mv "$$t/$$1.verdict" "$$V/v.$$entry"; }; \
  evict() { b=0; ls -t "$$1" | grep '^v\.' | while IFS= read -r v; do b=$$((b + $$(wc -c < "$$1/$$v"))); [ $$b -le $$2 ] || rm -f "$$1/$$v" "$$1/s.$${v#v.}" "$$1/w.$${v#v.}"; done; }; \
  plant="$$V/plant.$$$$"; echo p > "$$plant.piped"; printf '# makefile (from a plant)\nPIPED = %s\n\n%s: ck\n\t@$$(MAKE) --no-print-directory planted-pipe | ./ck run /dev/stdin\n\nplanted-pipe:\n\t@cat $$(PIPED)\n\n' "$$plant.piped" plant.$$$$ > "$$t/plant.db"; \
  names plant.$$$$ "$$t/plant.db"; echo a > "$$plant.input"; printf '%s\n?%s\n' "$$plant.input" "$$plant.absent" > "$$t/plant.$$$$.reads"; keep plant.$$$$; first=$$entry; said=; \
  kept plant.$$$$ || said="a verdict just kept does not hold"; echo b > "$$plant.input"; ! kept plant.$$$$ || said="$$said; a changed file kept its verdict"; \
  keep plant.$$$$; kept plant.$$$$ || said="$$said; the verdict kept at a second content does not hold"; echo a > "$$plant.input"; kept plant.$$$$ || said="$$said; the verdict of the first content did not stand beside the second"; \
  [ "$$(ls -t "$$V"/v.plant.$$$$.* | head -1)" = "$$V/v.$$first" ] || said="$$said; a verdict that held was not marked used"; \
  mkdir "$$t/aged"; for k in 1 2 3; do echo $$k > "$$t/aged/v.a.k.$$k"; echo 9 > "$$t/aged/s.a.k.$$k"; touch -t 20260101000$$k "$$t/aged/v.a.k.$$k"; done; touch "$$t/aged/v.a.k.1"; evict "$$t/aged" 4; \
  [ "$$(ls "$$t/aged" | tr '\n' ' ')" = "s.a.k.1 s.a.k.3 v.a.k.1 v.a.k.3 " ] || said="$$said; what the bound kept is not the two entries used last"; \
  : > "$$plant.absent"; ! kept plant.$$$$ || said="$$said; a file that appeared kept its verdict"; rm -f "$$plant.absent"; was=$$global; global=$$(key planted); ! kept plant.$$$$ || said="$$said; a changed key kept its verdict"; global=$$was; \
  echo q > "$$plant.piped"; ! kept plant.$$$$ || said="$$said; a file a recipe pipes into a process, from a target it makes, by a variable, changed and kept its verdict"; \
  echo p > "$$plant.piped"; kept plant.$$$$ || said="$$said; the verdict did not hold again once the piped file was as it was"; \
  rm -f "$$V"/v.plant.$$$$.* "$$plant.input" "$$plant.piped";[ -z "$$said" ] || { echo "full run: the verdicts: $$said"; exit 1; }; \
  short=$$(printf %s $$global | cut -c1-12); $(call run_open,full run,.ck-run) \
  echo "full run: its state is the region $$run, a row for each thing that happens to a target: its name, what became of it, its seconds by the clock and of the processor, and the key it was judged under"; \
  echo "full run: while it runs,  printf '%s\\\\n(held \"run\")' $$run | ./ck text region/ask.ck region/all.ck   and when it is over,  make -s fb DO=\"show $$run\" | grep '^outcome'"; \
  lane() { for target in "$$@"; do s=$$(date +%s); r=ok; \
      if [ "$(COLD)" != 1 ] && [ -z "$$deep" ] && kept $$target; then tell $$target kept 0 0; continue; fi; \
      if [ -z "$$deep" ] && grep -q "^deep $$target " "$$t/units"; then tell $$target left 0 0; continue; fi; \
      tell $$target running 0 0; \
      src="$(START_IMAGES)"; plain=; w=$$(ls -t "$$V"/w.$$target.* 2> /dev/null | head -1); if [ -n "$$w" ] && [ -d "$(STAGE_IMAGES)" ]; then steps=$$(awk '{ print $$1+0; exit }' "$$w"); keep=$$(awk '{ print $$2+0; exit }' "$$w"); coded=$$(awk '{ print (NF >= 3 ? $$3+0 : 0); exit }' "$$w"); before=$$(awk '{ print (NF >= 4 ? $$4+0 : $$1+0); exit }' "$$w"); case "$$($(call STAGE_DECIDE,$$steps,$$keep,$$coded,$$before) 2>/dev/null)" in *656d6974*) src="$(STAGE_IMAGES)"; plain=$$before;; esac; fi; \
      images="$$t/$$target.images"; mkdir "$$images" && cp -Rp "$$src/." "$$images/" || exit 1; \
      for v in $$(ls "$$V"/v.$$target.$$global.* 2> /dev/null); do ! holds "$$v" || rm -f "$$v" "$$V/s.$${v##*/v.}"; done; \
      $(call watched,CK_READS="$$t/$$target.reads" CK_WALKED="$$run" CK_IMAGES="$$images",$(MAKE) --no-print-directory METAL_ROUNDS=25 $$target); \
      [ $$r != ok ] || { other=$$(grep -E "^$$tp/[^/]*images/" "$$t/$$target.reads" 2> /dev/null | grep -v -F -e "$$tp/$$target.images/" -e "$$tp/fixture-images/" | head -1); [ -z "$$other" ] || { r=SHARED-IMAGES; echo "$$target read a start made in a folder another target walks, whose ledger pays its compiles with their heat: $$other" >> "$$t/$$target.log"; }; }; \
      [ $$r != ok ] || keep $$target || r=NO-VERDICT; [ $$r != ok ] || echo "$$cpu $$(( $$(date +%s) - s ))" > "$$V/s.$$entry"; echo "$$group $$target $$entry $$r $$(grep -q 'form/keep[.]ck$$' "$$t/$$target.reads" 2> /dev/null && echo 1 || echo 0) $${plain:--}" >> "$$t/ended"; rm -rf "$$t/$$target.images"; \
      $(told) done; }; \
  n=0; for g in $$(cut -d' ' -f2 "$$t/units"); do n=$$((n + 1)); if [ -n "$$deep" ] || grep -q "^full $$g " "$$t/units"; then echo "$$n $$(spent $$g) $$g"; else echo "$$n 0 0 $$g"; fi; done > "$$t/lanes"; \
  sort -k2,2nr -k1,1n "$$t/lanes" > "$$t/order"; mkfifo "$$t/slots"; exec 8<> "$$t/slots"; \
  least=$$(ask "(run.plan (quote (list $$(awk '{ printf "(list %d %d %d)", $$1, $$2, $$3 }' "$$t/order"))))" | tr -d '\n'); \
  case "$$least" in '(list "node" '[0-9]*) ;; *) echo "lanes: the run made no plan of its lanes (ground/run.ck, run.plan): $$least"; exit 1;; esac; \
  (while read -r id k c target <&9; do \
    until a=$$(ask "(run.admit $$id)" | tr -d '\n'); [ "$$a" = '(list "node" yes)' ]; do \
      [ "$$a" = '(list "node" no)' ] || { echo "lanes: the run answered $$a when lane $$id asked for room (ground/run.ck, run.admit)"; exit 1; }; read -t 5 -u 8 _ || :; done; \
    (exec 9<&-; lane $$target; ask "(run.ended $$id)" > /dev/null; echo $$id >&8) & \
  done 9< "$$t/order"; wait); wait; exec 8>&-; \
  held=$$(ask '(run.lanes-held)' | tr -d '\n'); widest=$$(ask '(held "run")' | tr -d '\n' | grep -o '"lanes" "admitted" [0-9]* (list [0-9]*' | awk '{ if ($$5 > m) m = $$5 } END { print m + 0 }'); \
  if [ -s "$$t/ended" ]; then printf '%s\n' "region(\"$$run\") saved(\"run-processes\")" | ./ck text nums/ask.ck 2> /dev/null > "$$t/rows"; \
    awk -F'\t' -v t="$$t" 'function text(h, s, i, c) { sub(/^\[bytes /, "", h); sub(/\]$$/, "", h); for (i = 1; i < length(h); i += 2) { c = index("0123456789abcdef", substr(h, i, 1)) * 16 + index("0123456789abcdef", substr(h, i + 1, 1)) - 17; if (c < 1) break; s = s sprintf("%c", c) } return s } NR == FNR { split($$0, e, " "); to[e[1]] = e[2]; next } ($$1 in to) { print $$3, $$4, $$5, $$6, $$7, $$8, $$9, $$10, text($$11), $$14, $$15, $$16, $$17 >> (t "/" to[$$1] ".walked") }' "$$t/ended" "$$t/rows"; \
    while read group target entry r keep plain; do [ "$$r" = ok ] || continue; f="$$t/$$target.walked"; steps=$$(awk '{ s += $$1 } END { printf "%d", s }' "$$f" 2> /dev/null); [ "$$plain" != - ] || plain=$$steps; echo "$$steps $$keep $$(awk '{ c += $$3 } END { printf "%d", c+0 }' "$$f" 2> /dev/null) $$plain" > "$$V/w.$$entry"; done < "$$t/ended"; fi; \
  evict "$$V" $(VERDICTS_BYTES); \
  ask '(held "run")' | tr -d '\n' | tr -s ' ' | awk '{ gsub(/\(list "/, "\n"); print }' | sed -n 's/^\([a-z-]*\)" "\([^"]*\)" \([0-9]*\) \([0-9]*\) "[^"]*").*/\3 \4 \1 \2/p' | awk '{ last[$$3] = $$0 } END { for (k in last) print last[k] }' > "$$t/times"; \
  $(run_close) \
  name=$$([ -n "$$deep" ] && echo "deep run" || echo "full run"); \
  ran=$$(awk '$$4 != "kept" && $$4 != "left"' "$$t/times" | wc -l | tr -d ' '); \
  if [ -n "$$deep" ]; then echo "$$name: $$total s by the clock, $$(awk '{ c += $$2 } END { print c + 0 }' "$$t/times") s of the processor; it has no budget and reuses no verdict"; \
  else echo "$$name: $$paced s of the $(BUDGET) s it has, $$total s by the clock $$([ -n "$$ref" ] && echo "on a machine that gave it $$((100 * paced / (total > 0 ? total : 1))) % of the pace a quiet run gets" || echo "with no quiet run measured on this machine yet, so the clock stands as it is"), $$(awk '{ c += $$2 } END { print c + 0 }' "$$t/times") s of the processor"; fi; \
  least=$${least#*node\" }; echo "  lanes: at least $${least%)} targets at once of $$(wc -l < "$$t/order" | tr -d ' '), as many as the seconds they last took need to end with the longest, more while the machine had room; at most $$widest ran at once (the rows \"lanes\" of $$run say each choice: how many then ran, the limit, the target's processors, those admitted in the last second, the hundredths of a processor that stood idle, the processors)"; \
  echo "  ran $$ran, each with its seconds by the clock and of the processor, slowest first:"; \
  awk '$$4 != "kept" && $$4 != "left"' "$$t/times" | sort -rn | awk '{ printf "  %4d s  %5d s  %s%s\n", $$1, $$2, $$3, ($$4 == "ok" ? "" : "  " $$4) }'; \
  if [ -s "$$t/ended" ]; then \
    echo "  Form processes with counters, disk bytes read and written, largest process footprint in bytes, retired instructions"; \
    for f in "$$t"/*.walked; do [ -s "$$f" ] || continue; n=$${f##*/}; \
      awk -v n=$${n%.walked} 'NF>=13 && $$10>=0 && $$11>=0 && $$12>0 && $$13>=0 {p++; r+=$$10; w+=$$11; if ($$12>m) m=$$12; i+=$$13} END {if(p) printf "  %-34s %d/%d %.0f %.0f %.0f %.0f\n",n,p,NR,r,w,m,i; else printf "  %-34s 0/%d unavailable\n",n,NR}' "$$f"; done; \
    awk -F'\t' '$$19 > 0 { n += $$19; p++ } END { if (n) printf "  the rule that chooses for a start ended in a fault %d times, in %d processes; each said the word of it on its error output\n", n, p }' "$$t/rows"; fi; \
  if [ -z "$$deep" ]; then reused=$$(awk '$$4 == "kept" { printf "%s ", $$3 }' "$$t/times"); left=$$(awk '$$4 == "left" { printf "%s ", $$3 }' "$$t/times"); \
    echo "  reused, the verdict kept while what the target read is as it was: $${reused:-none}"; \
    echo "  left to make check-deep, whose verdict is none or of other files: $${left:-none}"; \
    [ $$paced -le $(BUDGET) ] || echo "$$name: OVER its $(BUDGET) s by $$((paced - $(BUDGET))) s"; fi; \
  [ $$((paced * 4)) -ge $$((total * 3)) ] || echo "  other work had the machine: each target's seconds by the clock and of the processor are as the machine gave them, and say less of the tree than the run's own seconds do"; \
  if [ -n "$$deep" ]; then echo "  how much each target's processes walked (CK_WALKED, what saved(\"walked-share\") asks of a region): steps walked in runs after their starts, every step walked (starts among them), uses of a binding and those answered by code, the time in code of the time in runs, the time in runs of the processor, by target and then by program; a number to read, not a budget"; \
    for f in "$$t"/*.walked; do [ -s "$$f" ] || continue; n=$${f##*/}; awk -v n=$${n%.walked} '{ p++; s += $$1; u += $$2; r += $$3; c += $$5; m += $$6; q += $$7; a += $$8 } END { printf "%s %d %d %d %d %d %d %d %d\n", n, p, s, u, r, c, m, q, a }' "$$f"; done | sort -k9 -rn | \
      awk 'BEGIN { printf "  %-34s %6s %10s %10s %9s %9s %6s %8s %8s\n", "target", "starts", "M steps", "M all", "k uses", "k by code", "code%", "runs%", "cpu s" } { printf "  %-34s %6d %10.1f %10.1f %9.0f %9.0f %6.1f %8.1f %8.1f\n", $$1, $$2, $$3 / 1e6, $$9 / 1e6, $$4 / 1e3, $$5 / 1e3, ($$7 ? 100 * $$6 / $$7 : 0), ($$8 ? 100 * $$7 / $$8 : 0), $$8 / 1e3; p += $$2; s += $$3; a += $$9; u += $$4; r += $$5; c += $$6; m += $$7; q += $$8 } END { printf "  %-34s %6d %10.1f %10.1f %9.0f %9.0f %6.1f %8.1f %8.1f\n", "all", p, s / 1e6, a / 1e6, u / 1e3, r / 1e3, (m ? 100 * c / m : 0), (q ? 100 * m / q : 0), q / 1e3 }'; \
    cat "$$t"/*.walked 2> /dev/null | awk '{ s[$$9] += $$1; u[$$9] += $$2; r[$$9] += $$3; a[$$9] += $$8; p[$$9]++ } END { for (k in s) printf "%s %d %d %d %d %d\n", k, p[k], s[k], u[k], r[k], a[k] }' | sort -k6 -rn | head -12 | \
      awk 'BEGIN { printf "  %-44s %6s %10s %10s %9s %9s\n", "program", "starts", "M steps", "M all", "k uses", "k by code" } { printf "  %-44s %6d %10.1f %10.1f %9.0f %9.0f\n", $$1, $$2, $$3 / 1e6, $$6 / 1e6, $$4 / 1e3, $$5 / 1e3 }'; fi; \
  [ ! -s "$$t/untold" ] || { echo "$$name: the run $$run ($$(cat "$$t/run.pid")) took no row it was told, so an ask of it answered nothing (region/asking.ck, ask.start-patience), and its process ended with $$(how): $$(tr '\n' ';' < "$$t/untold")"; exit 1; }; \
  [ "$$(awk '$$4 == "ok" || $$4 == "kept" || $$4 == "left"' "$$t/times" | wc -l | tr -d ' ')" = $(words $(UNITS)) ] || { echo "$$name: failed, stopped, left processes or not run: $$(for target in $(UNITS); do grep -Eq "^[0-9]+ [0-9]+ $$target (ok|kept|left)$$" "$$t/times" || printf '%s ' $$target; done)"; exit 1; }; \
  if [ -z "$$deep" ] && [ -z "$$reused" ]; then mean=$$(awk '{ s += $$3 } END { if (NR) printf "%.4f", s / NR }' "$$t/pace" 2> /dev/null); if [ -n "$$mean" ] && awk -v m=$$mean -v r="$${ref:-0}" 'BEGIN { exit !(r == 0 || m < r) }'; then echo $$mean > "$$V/pace"; fi; fi; \
  [ "$$held" = '(list "node" yes)' ] || { echo "$$name: the lanes it ran at once differ from the limit it chose, or the choice differs from its reference over a quiet and a loaded machine (ground/run.ck, run.lanes-held): $$held"; exit 1; }; \
  echo "$$name: every target that ran ended within its $(LIMIT) s, counted at the pace of a quiet run, and left no process of its group behind"; \
  [ -n "$$deep" ] || [ $$paced -le $(BUDGET) ] || { echo "$$name: failed: $$paced s at the pace of a quiet run is over its $(BUDGET) s"; exit 1; }
endef
# Share one turn across checkouts. A deadline on the wait never cancels the holder.
TURN_WAIT ?= $(LIMIT)
TURN := $(shell if command -v lockf >/dev/null 2>&1; then echo 'lockf -k'; elif command -v flock >/dev/null 2>&1; then echo flock; fi)
ifeq ($(firstword $(TURN)),lockf)
TURN_DIR := $(HOME)/Library/Caches/coherence-seed
TURN_TRY := -s -t 0
TURN_BOUND = -t $(TURN_WAIT)
else
TURN_DIR := $(or $(XDG_CACHE_HOME),$(HOME)/.cache)/coherence-seed
TURN_TRY := -n
TURN_BOUND = -w $(TURN_WAIT)
endif
ifneq ($(TURN),)
turn = @mkdir -p "$(TURN_DIR)" && { if ! $(TURN) $(TURN_TRY) "$(TURN_DIR)/turn" true; then echo "full run: another heavy run has the machine, and this one waits up to $(TURN_WAIT) s for its turn"; fi; $(TURN) $(TURN_BOUND) "$(TURN_DIR)/turn" $(MAKE) --no-print-directory $(1); }
else
turn = @$(MAKE) --no-print-directory $(1)
endif

check-full: ck seed-run test-inventory $(KINDS) settled-held
	$(call turn,lanes-full)

check-deep: ck seed-run test-inventory $(KINDS) settled-held
	$(call turn,lanes-deep)

lanes-full:
	$(call lanes_run,)

lanes-deep:
	$(call lanes_run,1)

# A field planted at the head of form.values and form.places, the records the compiler's allocator keeps in rooms, is read
# through the lens into compile.planted.ck: the program answers whether fib and a function of fourteen live values compile to
# the same code under both (the allocator reads its rooms by part name and stride by the blueprint), and that each record grew.
LAYOUT_PLANT = (seq (step (read (file "form/compile.aarch64.ck"))) (let fib {n | (if (n < 2) n ((call (self) (n - 1)) + (call (self) (n - 2))))} crowd {a b | (let p0 (a + b) p1 (p0 + a) p2 (p1 + b) p3 (p2 + p0) p4 (p3 + p1) p5 (p4 + p2) p6 (p5 + p3) p7 (p6 + p4) p8 (p7 + p5) p9 (p8 + p6) p10 (p9 + p7) p11 (p10 + p8) p12 (p11 + p9) p13 (p12 + p10) (((((p0 + p1) + (p2 + p3)) + ((p4 + p5) + (p6 + p7))) + (((p8 + p9) + (p10 + p11)) + (p12 + p13))) + (if (p13 < p0) p3 p5)))} values {| (count (form.parts form.value-parts))} places {| (count (form.parts form.place-parts))} before (tuple (emit.floor fib) (emit.floor crowd)) nv (call values) np (call places) (seq (step (read (file "compile.planted.ck"))) (let moved (tuple (emit.floor fib) (emit.floor crowd)) (tuple (before = moved) (blueprint (child moved 0 list)) (blueprint (child moved 1 list)) ((nv + 1) = (call values)) ((np + 1) = (call places)))))))
LAYOUT_SED = -e '/^      (bind form.values$$/,/})$$/s/(tuple$$/(tuple planted/' -e 's/{same-as last-use /{planted same-as last-use /' \
  -e '/^      (bind form.places$$/,/})$$/s/(tuple$$/(tuple planted/' -e 's/{bounds-moved source /{planted bounds-moved source /'

# The change planted in the baseline writes a checked add as adds with LSR #0 for LSL #0: other bytes with the same meaning, so the walker's leaf it makes still runs.
# A stage folder is made first, in a folder of its own under STAGE_BYTES, and what the line asks through the stage is asked of it.
check-header: STAGED = env CK_IMAGES="$$staged" ./ck text
check-header: ck
	@set -eu; $(SAID) work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
	  { printf 'index\ngraph\n'; ls -f graph; } | ./ck text tools/kg.ck > "$$work/index"; cut -f1 "$$work/index" > "$$work/ids"; \
	  cut -f1,3,4,6 "$$work/index" > "$$work/expected"; \
	  awk -v OFS='\t' 'function emit(   i,dest,k) { for (i=1;i<=n;i++) { \
	    dest=token[i]; sub(/#.*/,"",dest); k=addr SUBSEP rel[i]; \
	    print addr,rel[i],position[k]+0,token[i],dest; position[k]++ }; n=0; addr="" } \
	    FNR==1 || /^[[:space:]]*$$/ { emit() } /^n: / { addr=substr($$0,4); sub(/[[:space:]]+$$/,"",addr) } \
	    /^(from|src|see|open|ans|re): / { key=$$1; sub(/:$$/,"",key); \
	      for (j=2;j<=NF;j++) { rel[++n]=key; token[n]=$$j } } END { emit() }' \
	    graph/*.kg >> "$$work/expected"; \
	  ./ck text ground/claim-lookup.ck graph/load.ck < "$$work/ids" > "$$work/observed"; \
	  LC_ALL=C sort "$$work/expected" > "$$work/reference"; LC_ALL=C sort "$$work/observed" > "$$work/actual"; \
	  diff -u "$$work/reference" "$$work/actual"; \
	  echo "graph: Form found every indexed claim and resolved every reference with its original locator and position"
	@./ck text form/template-bindings.ck | cmp - nums/templates.ck
	@set -eu; $(SAID) work=$(scratch_dir); trap '$(leaves); rm -rf "$$work"' EXIT; \
	  for words in yes no '0' '(list yes no 0)' '(let seed-value 4 seed-value)'; do \
	    printf %s "$$words" | ./ck text lens/to-canonical.ck lens/all.ck >"$$work/protocol"; \
	    printf '%s\n' "$$words" >"$$work/want"; ./ck text lens/show-canonical.ck lens/all.ck <"$$work/protocol" | cmp - "$$work/want"; \
	  done; \
	  printf '%s\n' '(layer (seq (bind bmf.octet {input position | -1}) (step (read (file "form/read.ck"))) ((outcome (read "#33")) = (outcome (fail "syntax")))))' | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/cursor.ck"; \
	  test "$$(./ck run "$$work/cursor.ck" lens/all.ck)" = 'node #33'; \
	  printf 'junk' >"$$work/invalid"; printf '#33\n(#16)\nextra' >"$$work/trailing"; \
	  for input in invalid trailing; do rc=0; ./ck text lens/show-canonical.ck lens/all.ck <"$$work/$$input" >"$$work/refusal" || rc=$$?; \
	    test "$$rc" = 1; case "$$input" in invalid) expected='fault [#2 73796e746178]';; trailing) expected='fault [#2 747261696c696e67]';; esac; \
	    test "$$(cat "$$work/refusal")" = "$$expected"; done
	@set -eu; $(SAID) work=$(scratch_dir); trap '$(leaves); rm -rf "$$work"' EXIT; \
	  cp -R form region lens ice nums bmf "$$work"/; cp ck "$$work/ck"; \
	  ./ck text lens/to-words.ck lens/all.ck <form/baseline.aarch64.ck >"$$work/baseline.txt"; \
	  ./ck text lens/to-words.ck lens/all.ck <form/compile.aarch64.ck >"$$work/emitter.txt"; \
	  sed 's/(a64.word 0xab000000 /(a64.word 0xab400000 /' "$$work/baseline.txt" >"$$work/baseline.planted"; \
	  sed 's/(a64.slot 1 49)/(a64.slot 1 48)/' "$$work/emitter.txt" >"$$work/emitter.planted"; \
	  if cmp -s "$$work/baseline.txt" "$$work/baseline.planted" || cmp -s "$$work/emitter.txt" "$$work/emitter.planted"; then echo "header: a planted change is not a change"; exit 1; fi; \
	  printf '(held frame)' | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/leaf.ck"; \
	  sed $(LAYOUT_SED) "$$work/emitter.txt" >"$$work/layout.planted"; \
	  [ "$$(diff "$$work/emitter.txt" "$$work/layout.planted" | grep -c '^>')" = 4 ] || { echo "header: the field planted in form.values and form.places did not land on their four lines"; exit 1; }; \
	  printf '%s' '$(LAYOUT_PLANT)' | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/layout.ck"; \
	  cd "$$work"; mkdir -m 700 digests; export CK_DIGESTS="$$PWD/digests"; cp form/compile.aarch64.ck compile.kept; cp form/baseline.aarch64.ck baseline.kept; \
	  ./ck text lens/to-nodes.ck lens/all.ck <layout.planted >compile.planted.ck; \
	  laid=$$(./ck run layout.ck 2>&1) || { echo "header: layout.ck, the compiler under a planted field, failed: $$laid" | head -c 600; echo; exit 1; }; \
	  [ "$$laid" = 'node (#16 #33 #52 #52 #33 #33)' ] || { echo "header: a field planted at the head of form.values and form.places changed the code the compiler writes, or did not grow them: $$laid" | head -c 600; echo; exit 1; }; \
	  case "$$(uname -m)" in arm64|aarch64) \
	    laid=$$(CK_NO_BOOT=1 ./ck run layout.ck form/stage.aarch64.ck form/passes.aarch64.ck 2>&1) || { echo "header: layout.ck under the stage and its passes failed: $$laid" | head -c 600; echo; exit 1; }; \
	    [ "$$laid" = 'node (#16 #33 #52 #52 #33 #33)' ] || { echo "header: the compiled passes were put on a compiler whose rows they were not made from, and read its records by the old places: $$laid" | head -c 600; echo; exit 1; };; esac; \
	  ./ck text lens/to-nodes.ck lens/all.ck <emitter.planted >planted.ck && mv planted.ck form/compile.aarch64.ck && ./ck text form/seed.ck >seed.emitter; \
	  rows() { printf '(seq (step (read (file "form/nodes.ck"))) (bin.write (let s (read (file "%s")) (join (blueprint s) (all (let k (range 0 (count s)) r (child s k) (if (if (leaf r) no ((child r 0) = (quote file))) (fail) r)))))))' "$$1" | CK_NO_BOOT=1 ./ck text lens/to-nodes.ck lens/all.ck >rows.ck && CK_NO_BOOT=1 ./ck text rows.ck; }; \
	  ! cmp -s seed.emitter ice/seed.ck || { echo "header: the seed did not move with a change of the emitter, whose rows it vouches for by the id of its file"; exit 1; }; \
	  rows seed.emitter >rows.emitter; rows ice/seed.ck | cmp -s - rows.emitter || { echo "header: the seed moved with a change of the emitter past the row of its file"; exit 1; }; \
	  cp compile.kept form/compile.aarch64.ck; unset CK_DIGESTS; \
	  ./ck text lens/to-nodes.ck lens/all.ck <baseline.planted >planted.ck && mv planted.ck form/baseline.aarch64.ck && ./ck text form/seed.ck >seed.baseline; \
	  if cmp -s seed.baseline ice/seed.ck; then echo "header: a seed built under a changed baseline is the seed it was"; exit 1; fi; \
	  mkdir images; export CK_IMAGES="$$PWD/images"; \
	  cp baseline.kept form/baseline.aarch64.ck; \
	  case "$$(uname -m)" in x86_64) \
	    cp nums/floor-x86.ck x86.kept; ./ck text lens/to-words.ck lens/all.ck <x86.kept >x86.txt; \
	    sed 's/\[bytes 524d89fb\]/[bytes 90524d89fb]/' x86.txt >x86.planted; \
	    cmp -s x86.txt x86.planted && { echo "header: the x86 routine did not gain a nop"; exit 1; }; \
	    ./ck text lens/to-nodes.ck lens/all.ck <x86.planted >x86.changed;; esac; \
	  was=$$(./ck text leaf.ck | shasum -a 256); [ "$$(./ck text leaf.ck | shasum -a 256)" = "$$was" ]; \
	  ./ck text lens/to-nodes.ck lens/all.ck <baseline.planted >planted.ck && mv planted.ck form/baseline.aarch64.ck; \
	  if test -f x86.kept; then cp x86.changed nums/floor-x86.ck; fi; \
	  [ "$$(./ck text leaf.ck | shasum -a 256)" != "$$was" ] || { echo "header: the walker's leaf is the one an image of the compiler before its change holds"; exit 1; }; \
	  if test -f x86.kept; then cp x86.kept nums/floor-x86.ck; fi; \
	  cp baseline.kept form/baseline.aarch64.ck; \
	  [ "$$(./ck text leaf.ck | shasum -a 256)" = "$$was" ] || { echo "header: the compiler put back does not make the leaf it made"; exit 1; }
	@staged=$(scratch_dir); trap 'rm -rf "$$staged"' EXIT; ulimit -s 65520 2>/dev/null; \
	  made=$$(CK_NO_BOOT=1 CK_CODE="$$staged/compiler" CK_IMAGES="$$staged" CK_MEMORY_BYTES=$(STAGE_BYTES) ./ck run ground/add.ck $(STAGE_WARM) 2>&1 | tail -n 1); \
	  [ "$$made" = 'node [#4 2a]' ] || { echo "header: a stage folder was not made under $(STAGE_BYTES) bytes: $$(printf %s "$$made" | head -c 200)"; exit 1; }; \
	  rm -rf .ck-header-stage; cp -R "$$staged" .ck-header-stage; \
	  ./ck text region/header.ck | cmp -s - bootstrap/fb.h && $(PLACES) | cmp -s - region/places.ck && $(PRINTER) | cmp -s - form/print.ck && $(STAGED) form/seed.ck $(STAGE) | cmp -s - ice/seed.ck && $(PORT) | cmp -s - ice/port.ck && $(LEDGER) | cmp -s - ice/ledger.ck && $(REMAKE) | cmp -s - ice/remake.ck && $(REMAKE_X86) | cmp -s - ice/remake-x86.ck && $(TALLY) | cmp -s - ice/tally.ck || \
	  { echo "header: bootstrap/fb.h, region/places.ck, form/print.ck, ice/seed.ck, ice/port.ck, ice/ledger.ck, ice/remake.ck, ice/remake-x86.ck or ice/tally.ck is not what the nodes write; run make header"; exit 1; }; \
	  ends=$$($(STAGE_FIXED) 2>/dev/null | head -c 200); case "$$ends" in "fixed point") ;; walked) case "$$(uname -m)" in arm64|aarch64) false;; esac;; *) false;; esac || { echo "header: each file is what the nodes write, and the writer the stage made does not write itself again: $$ends"; exit 1; }; echo "header: bootstrap/fb.h, region/places.ck, form/print.ck, the seed ice/seed.ck and the port ice/port.ck, the leaves ice/ledger.ck and ice/tally.ck are what the nodes generate, the seed built again on itself the same bytes through the stage, whose leaf of base.floor writes itself on AArch64"
	@printf '(tuple (held frame) (held choice-point) (held id))\n' | ./ck text lens/to-nodes.ck lens/all.ck > .ck-leaves.run; \
	  printf '%s\n' '$(STAGE_QUERY)' | ./ck text lens/to-nodes.ck lens/all.ck > .ck-passes.run; \
	  printf '(seq (step (read (file "region/places.ck"))) (0 < (load (fb.head-area) (fb.entered-at) 4)))' | ./ck text lens/to-nodes.ck lens/all.ck > .ck-entered.run; \
	  walked=$$(CK_NO_BOOT=1 env -u CK_IMAGES ./ck run .ck-leaves.run form/walk.ck form/digest.ck); \
	  n=$$(CK_NO_BOOT=1 env -u CK_IMAGES ./ck run .ck-passes.run $(STAGE_PRELUDE)); \
	  passed=$$(CK_NO_BOOT=1 env -u CK_IMAGES ./ck run .ck-leaves.run $(STAGE_PRELUDE) $(CURDIR)/form/walk.ck $(CURDIR)/form/digest.ck); \
	  printf '(seq (step (read (file "region/places.ck"))) (load (fb.head-area) (fb.started-at) 4))' | ./ck text lens/to-nodes.ck lens/all.ck > .ck-started.run; \
	  env -u CK_IMAGES ./ck run .ck-entered.run > /dev/null; entered=$$(env -u CK_IMAGES ./ck run .ck-entered.run); started=$$(env -u CK_IMAGES ./ck run .ck-started.run); rm -f .ck-leaves.run .ck-passes.run .ck-entered.run .ck-started.run; \
	  [ "$$started" = 'node [#4 01]' ] || { echo "header: a program does not see member.started set ($$started)"; exit 1; }; \
	  case "$$(uname -m)" in arm64|aarch64) [ "$$n" = 'node #33' ];; x86_64) [ "$$n" = 'node (#16 #33 #33)' ];; *) true;; esac && [ "$$entered" = 'node #33' ] && [ -n "$$walked" ] && [ "$$passed" = "$$walked" ] && \
	  echo "header: the staged walker and digest match the walked bytes and the bootstrap entered the saved start" || \
	  { echo "header: stage probe $$n, saved start $$entered, or walker and digest bytes differ from the reference"; exit 1; }
	@case "$$(uname -m)" in arm64|aarch64) ;; *) exit 0;; esac; set -eu; $(SAID) d=$(scratch_dir); trap 'rm -rf "$$d" 2>/dev/null; $(call fb,drop /ck.kept.$$$$) > /dev/null 2>&1 || true; $(call fb,drop /ck.steps.$$$$) > /dev/null 2>&1 || true' EXIT; \
	  want=$$(CK_NO_BOOT=1 env -u CK_IMAGES ./ck text lens/to-words.ck lens/all.ck <lens/rows.ck | shasum -a 256); \
	  cp -R .ck-header-stage "$$d/images"; for n in 2 3 4; do printf '(seq)' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/lib$$n.ck"; done; \
	  run() { env CK_MEMORY_BYTES=$(STAGE_BYTES) CK_IMAGES="$$d/images" CK_DIGESTS="$$d/digests" CK_FB=/ck.kept.$$$$ ./ck text lens/to-words.ck lens/all.ck "$$@" <lens/rows.ck | shasum -a 256; }; \
	  share() { $(MAKE) -s ask Q="region(\"/ck.kept.$$$$\") saved(\"walked-share\")" | awk -F'\t' '{print $$1, ($$7 >= $$1 ? $$3 : 0)}'; $(call fb,drop /ck.kept.$$$$) > /dev/null 2>&1 || true; }; \
	  r1=$$(run); s1=$$(share); f=$$(ls "$$d"/digests-code/*-lens 2> /dev/null || true); as=as; [ "$$r1" = "$$want" ] || as="otherwise than"; \
	  [ "$$(printf '%s\n' "$$f" | grep -c .)" = 1 ] || { echo "header: the lens's code was not kept as one file by what it was made from: the run answered $$as the walker, steps walked and uses by code $$s1; its code folder and starts: $$(ls "$$d/digests-code" "$$d/images/coherence-seed-images" 2>&1 | tr '\n' ' ')"; exit 1; }; \
	  cp "$$f" "$$d/kept"; touch -t 202001010000 "$$f"; touch -t 202001010001 "$$d/then"; \
	  r2=$$(run "$$d/lib2.ck"); s2=$$(share); r2b=$$(run "$$d/lib2.ck"); s2b=$$(share); \
	  hit=1; [ "$$f" -nt "$$d/then" ] && cmp -s "$$f" "$$d/kept" || hit=0; \
	  printf '\377' | dd of="$$f" bs=1 seek=5000 conv=notrunc 2> /dev/null; r3=$$(run "$$d/lib3.ck"); s3=$$(share); again=1; cmp -s "$$f" "$$d/kept" || again=0; \
	  head -c 3000 "$$d/kept" > "$$f"; r4=$$(run "$$d/lib4.ck"); s4=$$(share); cut=1; cmp -s "$$f" "$$d/kept" || cut=0; \
	  [ "$$r1" = "$$want" ] && [ "$$r2" = "$$want" ] && [ "$$r2b" = "$$want" ] && [ "$$r3" = "$$want" ] && [ "$$r4" = "$$want" ] && [ "$$hit" = 1 ] && [ "$$again" = 1 ] && [ "$$cut" = 1 ] && \
	  [ "$${s1#* }" -gt 0 ] && [ "$${s2#* }" -gt 0 ] && [ "$${s3#* }" -gt 0 ] && [ "$${s4#* }" -gt 0 ] && [ "$${s2b% *}" -lt "$${s2% *}" ] && \
	  echo "header: the lens's code is kept in a file named by what it was made from: a second start list entered it ($${s2#* } uses of it by code) and left the file as it was, a changed byte and a cut file were refused and written again as they were, and a start that read it was saved and entered ($${s2% *} steps walked, then $${s2b% *})" || \
	  { echo "header: the kept code of the lens was not read by a second start list, or a damaged file was not refused and written again, or the start that read it was not saved and entered ($$s1; $$s2; $$s2b; $$s3; $$s4; hit $$hit again $$again cut $$cut)"; exit 1; }; \
	  printf '(all (let k (range 0 40) (id (read (file "%s/case")))))' "$$d" | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/reads.ck"; \
	  ./ck text lens/to-words.ck lens/all.ck <form/keep.ck | ./ck text lens/to-canonical.ck lens/all.ck > "$$d/good"; \
	  printf 'junk' > "$$d/junk"; printf '#33\n(#16)\nextra' > "$$d/trailing"; : > "$$d/empty"; printf '(#16 (#' > "$$d/open"; \
	  asked() { cp "$$d/$$1" "$$d/case"; shift; rc=0; out=$$(env "$$@" ./ck run "$$d/reads.ck" lens/all.ck form/interchange.ck 2> "$$d/said") || rc=$$?; printf '%s %s' "$$rc" "$$out"; }; \
	  walker() { asked "$$1" -u CK_IMAGES CK_NO_BOOT=1; }; staged() { asked "$$1" CK_MEMORY_BYTES=$(STAGE_BYTES) CK_IMAGES="$$d/images" CK_DIGESTS="$$d/seen" CK_WALKED=/ck.steps.$$$$; }; \
	  env -u CK_IMAGES CK_FB=/ck.steps.$$$$ ./ck run ground/add.ck > /dev/null; for case in junk trailing empty open good; do walker $$case > "$$d/walker.$$case"; done; answer=$$(cat "$$d/walker.good"); case "$$answer" in "0 node (#16 [#1 "*) ;; *) echo "header: the walker did not read the canonical print ($$answer)"; exit 1;; esac; \
	  loop=; for n in 1 2 3 4; do [ "$$(staged good)" = "$$answer" ] || loop="$$loop differs-at-$$n"; done; \
	  ls "$$d/images" > "$$d/before"; [ "$$(staged good)" = "$$answer" ] || loop="$$loop differs-at-5"; ls "$$d/images" | cmp -s - "$$d/before" || loop="$$loop unsettled"; \
	  for case in junk trailing empty open good; do [ "$$(staged $$case)" = "$$(cat "$$d/walker.$$case")" ] || loop="$$loop differs-on-$$case"; done; \
	  mkdir -m 700 "$$d/own" "$$d/usual"; usual() { asked "$$1" CK_IMAGES="$$d/own" CK_DIGESTS="$$d/usual" CK_WALKED=/ck.steps.$$$$; }; \
	  own=; for n in 1 2 3 4 5 6 7; do [ "$$(usual good)" = "$$answer" ] || own="$$own differs-at-$$n"; done; \
	  ls "$$d/own/coherence-seed-images" > "$$d/before"; [ "$$(usual good)" = "$$answer" ] || own="$$own differs-at-8"; ls "$$d/own/coherence-seed-images" | cmp -s - "$$d/before" || own="$$own unsettled"; \
	  for case in junk trailing empty open good; do [ "$$(usual $$case)" = "$$(cat "$$d/walker.$$case")" ] || own="$$own differs-on-$$case"; done; \
	  set -- $$(printf '%s\n' "region(\"/ck.steps.$$$$\") area(\"tallies\") .steps" | ./ck text nums/ask.ck 2> /dev/null); loop="$$loop $$1 $$2 $$3 $$4"; own="$$own $${11} $${12} $${13} $${14} $${15} $${16} $${17}"; \
	  set -- $$loop; [ $$# = 4 ] && [ "$$4" -lt "$$1" ] && [ -s "$$d/images/coherence-seed-images/.walked" ] && first=$$1 later=$$4 && \
	  set -- $$own && [ $$# = 7 ] && [ "$$7" -lt "$$1" ] && [ -s "$$d/own/coherence-seed-images/.walked" ] && \
	  { fell=0; i=0; for v in "$$@"; do i=$$((i + 1)); if [ "$$fell" = 0 ] && [ "$$(( v * 5 ))" -lt "$$1" ]; then fell=$$i; fi; done; } && \
	  echo "header: what walked is compiled: the canonical reader's recipes, walked by a first run and handed over beside the images, were chosen, compiled and entered by later runs without a name given, which walked $$later steps where the first walked $$first, left the saved starts as they were once chosen, and answered what the walker answers, also for four prints it refuses; in an ordinary folder, which holds no stage, with a ledger of its own, the compiler walked made the same, the seventh run walking $$7 steps where the first walked $$1 (run $$fell was the first to walk a fifth or less: a start is taken up when what its runs handed over, at the rule's nanoseconds a step, passes what saving it and compiling each fresh recipe are taken to cost)" || \
	  { echo "header: what walked was not compiled for a later run, or the compiled reader answered what the walker does not (stage folder:$$loop; ordinary folder:$$own)"; exit 1; }
	@case "$$(uname -m)" in arm64|aarch64) ;; *) exit 0;; esac; set -eu; $(SAID) d=$(scratch_dir); trap 'rm -rf "$$d" .ck-header-stage' EXIT; \
	  printf '0' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/zero.run"; printf '(seq)' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/lib.ck"; \
	  printf '(seq (step (read (file "region/places.ck"))) (load (fb.head-area) (fb.entered-at) 4))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/entered.run"; \
	  cp -R .ck-header-stage "$$d/images"; export CK_MEMORY_BYTES=$(STAGE_BYTES) CK_IMAGES="$$d/images"; export CK_DIGESTS="$$d/digests"; ./ck run "$$d/zero.run" > /dev/null; ./ck run "$$d/zero.run" > /dev/null; got=$$(./ck run "$$d/entered.run" "$$d/lib.ck"); alone=$$(./ck run "$$d/entered.run"); \
	  [ "$$got" = "$$alone" ] && [ "$$got" != 'node [#4]' ] && echo "header: a start through the stage whose list no saved start has, a library more, is entered from the longest saved start it begins with, the stage, its passes, the walker's files and the digest, and steps only what follows (in a digests folder of its own, where the first default start writes the walker's kept leaves and the second is the one saved)" || \
	  { echo "header: a start through the stage with a library the saved starts do not hold was not entered from the saved start it begins with ($$got files, where that start alone entered $$alone)"; exit 1; }


# A process is a member of the substrate CK_SHARE names when it runs after the prelude $(MEMBER), which loads the host's and
# the substrate's packages, a start that is saved at rest, and leaves the opening of the door and the joining to run after
# it. $(call shown,NAME) lists a substrate and its lanes by the same rows, after the start share/load.ck, and fails when none stands.
MEMBER = share/all.ck
# Every process returns by the leaf the seed, ice/seed.ck, holds in the cell of frame, and restores a fail by the one in the
# cell of choice-point. $(FLOOR) compiles both again in the run that reads it, and the leaves it makes must do as the seed's.
FLOOR = form/walk.ck
# form/plain.ck compiles both again with the baseline writer, and the leaves it makes must do as the seed's.
PLAIN = form/plain.ck
# A canonical print written here is read by the reader in form and stored as the records ck reads.
NODES = ./ck text form/from-print.ck
# Signed feature protocols retain the canonical print; stored Form programs use records.
CANONICAL_WORDS = ./ck text lens/to-canonical.ck lens/all.ck
# Each sequential flow owns its lens, JIT bindings and buffers. Only a newline crosses each pipe.
define fixture_worker
fixture_root=$(1)/fixtures; mkdir "$$fixture_root"; \
  printf %s "$$fixture_root/input" >"$$fixture_root/in"; printf %s "$$fixture_root/output" >"$$fixture_root/out"; \
  mkfifo "$$fixture_root/ask" "$$fixture_root/done"; \
  CK_IMAGES="$${CK_FIXTURE_IMAGES:-$${CK_IMAGES:-}}" ./ck text ground/fixture-worker.ck ground/fixture-start.ck 3<"$$fixture_root/in" 4<"$$fixture_root/out" <"$$fixture_root/ask" >"$$fixture_root/done" & fixture_pid=$$!; \
  exec 9>"$$fixture_root/ask" 6<"$$fixture_root/done"; \
  stored() { printf %s "$$2" >"$$fixture_root/output" && fixture n "$$1"; }; \
  fixture() { printf '%s%s' "$$1" "$$2" >"$$fixture_root/input" || return 1; \
    printf '\n' >&9 && IFS= read -r fixture_ack <&6 && test -z "$$fixture_ack" || return 1; \
    if [ "$$1" = n ]; then return 0; fi; \
    { while IFS= read -r fixture_line; do printf '%s\n' "$$fixture_line"; done; printf %s "$$fixture_line"; } <"$$fixture_root/output"; }; \
  word() { fixture w "$$1"; }; \
  trap 'exec 9>&-; wait "$$fixture_pid" || { rm -rf "$(1)"; exit 1; }; rm -rf "$(1)"' EXIT
endef
shown = printf %s $(1) | ./ck text share/show.ck share/load.ck
# Wait until the substrate named $(1) has a member, for at most ten seconds.
joined = n=0; until $(call shown,$(1)) > /dev/null 2>&1; do n=$$((n+1)); [ $$n -gt 400 ] && break; sleep 0.025; done
G = .ck-ground

# Every ground program in its own process, all of them members of one substrate: sharing changes no outcome. One
# more member, a call of itself with no base, is killed once it is seen running beside them. The member that held the substrate open then
# makes every settled node again from its parts and must be answered its handle. A second substrate loses every
# member to kill -9, after ground/substrate-recycled.ck wrote its burying and a lane in the name of a process that
# runs but was started at another instant, as a process id the host gave again would leave them; the next to open it
# buries it and makes a new one. Then ground/substrate-stale.ck keeps a third substrate mapped while its last member
# leaves and another process makes one of the same name, and buries through that stale mapping: the live one's name
# must stand; each step waits for the one before it (the program leaves a mark when it has mapped, each member reads its program when told). Every name is dropped at the end, and each substrate has a small allowance, so nothing here can hold
# the machine's memory. Every member tallies its run as a full run's lanes do (CK_WALKED, the maker's named region when no run
# names one), so the tally's nodes, made as a process ends, lie in a lane later members take again and the makers then find.
# A failure names its member and what it met: each member's pid and path are kept, and a failing run says each lane with
# its nodes and the member that held it last, the members that walked the most as they tallied, and then the cause.
# A member starts as every run does, with the leaves the walker's compiler makes, entered from the image of that start, and joins
# after: what its start made lies in the first lane as the maker's start made it, so the handles its compiling gave still hold.
# The growing catalogue and its final observer share the runtime's host-sized allowance.
# A caller can still set CK_SHARE_BYTES to exercise a specific limit.
# The rows of $(SLOW) make the most nodes, and a member makes a node through the substrate's index: as members they take
# more of the processor than the other 74 together. ground-isolated-slow runs them, members of a substrate of their own
# whose maker then makes every settled node again; ground-isolated runs every other row.
# Beside them two makers of substrates of their own, with members, start from folders of kept code and images of their own:
# a maker that compiles the walker's leaves, with a member that compiles them and then one that enters them kept, and a maker
# that enters them kept, with a member that compiles them. Each member joins on its first start: every handle a start gives
# names a node below where its start and the maker's part. The kept folders of those that compile say ice-off, so their
# starts compile the leaves where a cold start would take them from ice/start.ck.
# ground/compiles-its-own.ck walks the compiler over every definition it holds, much the slowest of the grounds. Here its
# definitions are dealt into $(words $(DEALT_WHOLE)) members that run beside each other, so that every definition is still compiled walked and as
# code once; ground-together, which asks of it what moving nodes and a warm start do to the answer, gives it one of $(DEALT_SLICE) deals.
SLOW := ground/compiles-its-own.ck ground/bmf-agrees.ck ground/nums-compiled-agrees.ck
DEALT := ground/compiles-its-own.ck
DEALT_WHOLE := 0 1 2 3
DEALT_SLICE := 8
# $(call DEAL,K,N): the note ground/compiles-its-own.ck reads, the definitions whose place is K of N.
DEAL = printf '(note "compiles.part" (quote (list %s %s)))' $(1) $(2) | ./ck text lens/to-nodes.ck lens/all.ck
ground-isolated-slow: ck $(KINDS)
	@set -e; $(SAID) paths=$$(./ck text ground/paths.ck ground/for-host.ck | grep -x -F $(foreach s,$(SLOW),-e $(s))); name=/ck.slow.$$$$; images=$(IMAGES); export CK_IMAGES="$$images"; $(call begun,"$$images"); $(FEW) > $(G).slow.few; $(call FENCE,64) > "$$images/fence"; \
	  trap 'rc=$$?; set +e; rm -rf "$$images"; $(call fb,drop '$$name') 2>/dev/null; $(call fb,drop '$$name'.pair) 2>/dev/null; $(call fb,drop '$$name'.kept) 2>/dev/null; rm -f $(G).slow.differences $(G).slow.held $(G).slow.few $(G).slow.cold; exit $$rc' EXIT; export CK_SHARE=$$name; \
	  mkdir -m 700 "$$images/m" "$$images/j" "$$images/b" "$$images/n" "$$images/k"; printf '(#33)' | $(NODES) > "$$images/yes.ck"; \
	  for made in m j k; do mkdir -m 700 "$$images/$$made/kept-code"; printf x > "$$images/$$made/kept-code/ice-off"; done; \
	  member() { got=$$(CK_SHARE=$$1 CK_DIGESTS="$$images/$$2/kept" CK_IMAGES="$$images/$$3" ./ck run "$$images/yes.ck" $(MEMBER) 2>&1) || :; [ "$$got" = 'node (#33)' ] || echo "  $$4: $$got" >&3; }; \
	  ( { $(call joined,$$name.pair); member $$name.pair j j "a member that compiled beside a maker that compiled"; \
	      ls "$$images/j/kept-code" | grep -q -- '-start$$' || echo "  a member that compiled beside a maker that compiled kept no leaf" >&3; \
	      member $$name.pair j b "a member that entered the leaves kept beside a maker that compiled"; cat region/one-handle.ck; } | \
	    CK_SHARE=$$name.pair CK_DIGESTS="$$images/m/kept" CK_IMAGES="$$images/m" ./ck text /dev/stdin $(MEMBER) > /dev/null 2>&1 || :; \
	    { $(call joined,$$name.kept); member $$name.kept k k "a member that compiled beside a maker that entered the leaves kept"; cat region/one-handle.ck; } | \
	    CK_SHARE=$$name.kept CK_DIGESTS="$$images/m/kept" CK_IMAGES="$$images/n" ./ck text /dev/stdin $(MEMBER) > /dev/null 2>&1 || : ) 3> $(G).slow.cold & pair=$$!; \
	  { $(call joined,$$name); \
	    for k in $(DEALT_WHOLE); do $(call DEAL,$$k,$(words $(DEALT_WHOLE))) > "$$images/deal.$$k"; done; \
	    for path in $$paths; do case " $(DEALT) " in *" $$path "*) for k in $(DEALT_WHOLE); do printf '%s\0%s\0' "$$path" "$$images/deal.$$k"; done;; *) printf '%s\0-\0' "$$path";; esac; done | xargs -0 -n 2 -P 8 sh -c 'got=$$(printf %s "$$0" | ./ck run ground/check-one.ck $(MEMBER) $(G).slow.few "$$CK_IMAGES/fence" $${1#-} 2>&1); [ "$$got" = "node #33" ] || echo "  $$0 $${1##*/}: $$got"' > $(G).slow.differences; \
	    cat region/one-handle.ck; } | ./ck text /dev/stdin $(MEMBER) > $(G).slow.held || { cat $(G).slow.held $(G).slow.differences >&2; exit 1; }; \
	  wait $$pair || :; cat $(G).slow.cold >> $(G).slow.differences; differences=$$(cat $(G).slow.differences); held=$$(cat $(G).slow.held); \
	  if [ -n "$$differences" ]; then printf 'ground differences:\n%s\n' "$$differences"; exit 1; fi; \
	  case "$$held" in *" settled nodes, 0 not found as themselves, "*) ;; *) echo "ground: over what the members left: $$held"; exit 1;; esac; \
	  echo "ground: the $$(printf '%s\n' "$$paths" | wc -l | tr -d ' ') programs that make the most nodes ($$(echo $$paths)) passed as members under the first-64-call fence, and a member joined on its first start beside a maker in each order of compiling the walker's leaves and entering them kept; over what they left: $$held"

# More members than a substrate has lanes come and go through one, six at a time, after one more was killed with working
# nodes in its lane: each (ground/substrate-lane.ck) sees the settled nodes, settles its own in the lane it took and charges a
# sixty-fourth of the allowance with working nodes, so that without the lanes used again and the charge given back neither the
# lanes nor the allowance would reach. One more member, below lanes others settled, joins their lists through store.joined
# walked and as code (ground/substrate-far.ck), and each leaves them to the C, which reads every lane. The maker then
# (ground/substrate-lanes.ck) finds every member's node, every lane at rest with the counts a scan of it finds, and no byte charged beside what the lanes hold. Two members meant to stay are asked to
# end: one by a signal after an ask from outside was answered, one by its parent killed outright; each ends within 10 s and
# leaves its lane at rest.
MANY := 300
# Two more of them then run a loop whose nodes, kept as they are made, do not fit the allowance: a member walking collects what it
# made before it settles it, and takes a number out (handle) and in (at) on the way, every 100 rounds, which past an eighth of the
# allowance collects first however few nodes work; each answers the sum, with no number wrong.
KEEPS := (call {n sum wrong | (if (n < 800000) (call (self) (n + 1) (sum + n) (if ((n % 100) = 0) (let made (tuple "kept" n sum) there (at (handle made)) (if (there = made) wrong (wrong + 1))) wrong)) (tuple sum wrong))} 0 0 0)
# A member also makes a node whose content another member settles before it settles its own: as it settles, its later working
# nodes move down, and the handle it takes (LATE_HANDLE) and the values it hands to a native call (LATE_NATIVE, a compare and
# swap that only reads a word of the substrate) must name what they named before. The first member reads its pipe only after it
# has made its nodes, and the pipe is written to after the second member has ended.
LATE_HANDLE = (let both (tuple "made by both" "handle") c (tuple "only mine") go (file "$(G).o.handle.go") h (handle c) (tuple ((at h) = c)))
LATE_NATIVE = (let lf (host.code share.swap-leaf) both (tuple "made by both" "native") n ((held share.base-word) + 4104) go (file "$(G).o.native.go") m (native lf n 0 0) later (native lf n 0 0) (tuple (m = later)))
# Each member runs under the fence, form/fence.ck, the last file of its start: the first call of each binding as code is handed to
# a recipe with what the code answered first and, when the code kept a choice for more, the code itself; the recipe walks the call and
# holds each answer of the walk to the code's answer in the same place, and the walk's end to the code's, unless the walk read the
# machine through a definition that says it does (observes); the deep run fences the first 64. FENCE_PLANT gives a binding the code of
# another recipe, one more that says it observes, one whose recipe faults, one that calls itself 8000 deep, one whose recipe answers
# twice where its code answers once, one whose code answers twice where its
# recipe answers once and one whose second answer differs; it answers yes when the fence names each that differs with the place of
# the answer, and the one that calls itself is answered. Two more bindings take the first one's wrong code: one called before the fence
# answers wrong, and one called after the run notes "fence heals" answers right twice, its code taken away and one row in "healed";
# the code of a caller that gathers it is taken with it and named in the row. Last, a walk past
# its share is fenced 64 times, each after a pad of another length, so the walker's look (every 4096th step) lands at each place
# around the walk's end. The inner outcome and recover must finish, then the comparison must stop the remaining walk.
FENCE = printf '(seq (note "fence heals" no) (hold hands (tuple (bound fence.compare) %s)))' $(1) | ./ck text lens/to-nodes.ck lens/all.ck
FENCE_PLANT = (seq (note "fence heals" no) (hold hands no) (step (read (file "region/all.ck"))) (step (read (file "form/compile.aarch64.ck"))) (step (read (file "form/base.aarch64.ck"))) (layer (seq (bind \#7860 {a | (a + 1)}) (bind \#7861 {a | (a + 2)}) (bind \#7862 {a | (a + 2)}) (bind \#7863 {a | (fault "planted")}) (bind \#7864 {n | (if (n < 1) 0 (1 + (call (self) (n - 1))))}) (bind \#7865 {a | (choice (a + 1) a)}) (bind \#7866 {a | (a + 1)}) (bind \#7867 {a | (choice (a + 1) a)}) (bind \#7868 {a | (choice a (a + 1))}) (bind \#7869 {a | (choice a (a + 2))}) (bind \#7870 {a | (a + 2)}) (bind \#7871 {a | (a + 2)}) (bind \#7872 {a | ((\#7871 a) * 2)}) (bind \#7873 {n | (if (n < 1) 0 (1 + (call (self) (n - 1))))}) (bind \#7875 {n | (if (n < 1) (seq (note "trial cell" 3) (hold "trial cell" 5) 0) (1 + (call (self) (n - 1))))}) (bind \#7876 {n | (if (n < 1) (seq (note "trial cell" 3) (hold "trial cell" 5) 0) (1 + (call (self) (n - 1))))}) (bind \#7874 {n | (let spin {k | (if (k < 1) 0 (1 + (call (self) (k - 1))))} caught (outcome (call spin n)) marked (if (caught = (outcome n)) no (note "nested comparison error" caught)) secondCount (recover (call spin n) {reason | (seq (note "nested comparison error" reason) 0)}) (if ((child caught 1 list) = secondCount) (call spin n) 0))}) (step (read (file "nums/ask-libs.ck"))) (note (join observes (tuple \#7862)) yes) (let build {entry | (compile entry)} many {entry | (child (base.floor (tuple entry)) 0)} alternative (call build \#7861) made (call build \#7860) f1 (fast \#7861 made) f2 (fast \#7862 made) f3 (fast \#7863 made) f4 (fast \#7864 (call build \#7864)) f5 (fast \#7865 made) f6 (fast \#7866 (call many \#7867)) f7 (fast \#7868 (call many \#7869)) f8 (fast \#7870 made) f9 (fast \#7871 made) f10 (call build \#7872) f11 (fast \#7873 (call build \#7873)) f12 (fast \#7874 (call build \#7873)) clearMatch (note fence.matched no) watchBare (hold fence.watch \#7870) bare (\#7870 1) silent (held fence.matched) nextSerial (1 + (first (choice (need (held "fence calls")) 0))) armWindow (note fence.window (join fence.window (tuple 2 0 (list)))) watchMatch (hold fence.watch \#7860) fenced (hold hands (join hands (all (choice (bound fence.compare) 3)))) named (outcome (tuple (\#7862 1) (\#7860 5) (\#7861 1))) matched (held fence.matched) firstDispatch (held fence.dispatch) replaced (fast \#7860 alternative) refused (outcome (\#7860 5)) lastDispatch (held fence.dispatch) restored (fast \#7860 made) beforeReturn (held fence.window) returnedValue (\#7860 5) returnedRow (held fence.dispatch) afterReturn (held fence.window) closeWindow (note fence.window no) unwatch (hold fence.watch no) originalHands (hold hands (tuple (bound fence.compare) 1)) faulted (outcome (\#7863 1)) later (outcome (all (\#7865 1))) more (outcome (all (\#7866 1))) other (outcome (all (\#7868 1))) heals (note "fence heals" yes) healed (outcome (tuple (\#7871 1) (\#7871 5))) rows (let r (held "healed") (if r r (list))) asked (child (child rows 0 list) 2 fence.healed) withdrawn (fast \#7871) through (\#7872 1) caller (fast \#7872) poor (note "fence share" 1000000) long (\#7873 20000) skipped (let r (held fence.skipped) (if r r (list))) pad {n | (if (n < 1) 0 (call (self) (n - 1)))} nestedClear (note "nested comparison error" no) swept (seq (hold hands (tuple (bound fence.compare) 64)) (all (let p (range 0 64) o (seq (call pad p) (outcome (\#7874 1500))) (when (not (o = (outcome 1500))) (tuple p o))))) writes (let linked (fast \#7875 (base.floor \#7876)) init (note "trial cell" 1) beforeWrites (held fence.skipped) answers (all (let total (\#7875 20000) (tuple total (held "trial cell")))) finalValue (held "trial cell") actual (tuple answers finalValue ((held fence.skipped) = beforeWrites)) (if (actual = (tuple (tuple (tuple 20000 5)) 3 yes)) yes (fault (tuple "fenced writes" actual)))) broke (child (outcome (fault 0)) 0) failed (outcome (fail)) resumeTest (let origin (join fence.segment (all (choice \#7860 (id (list)) (id "earlier") afterReturn))) rawOrigin (bin.write origin) approved (id origin) runKey (id "later") resumed (nums.watch-segment rawOrigin approved \#7860 runKey 1 128 {| (\#7860 5)}) nextSegment (child resumed 1 list) nextRows (child (child nextSegment 3 fence.segment) 2 fence.window) mark (note "watch invocation" no) invalid (all (let ordinal (range 0 6) supplied (if (ordinal = 0) no (ordinal = 4) no (ordinal = 5) (pack bytes (all (choice (byte rawOrigin (range 0 (count rawOrigin))) 0))) rawOrigin) expected (if (ordinal = 1) (id (list)) (ordinal = 4) (id (list)) approved) entry (if (ordinal = 2) \#7861 (ordinal = 4) no \#7860) key (if (ordinal = 3) (id "earlier") runKey) (outcome (nums.watch-segment supplied expected entry key 1 128 {| (note "watch invocation" yes)})))) actual (tuple (child resumed 0 list) (child nextSegment 0 fence.segment) (child nextSegment 1 fence.segment) (child nextSegment 2 fence.segment) (count nextRows) (child (child nextRows 0 list) 0 fence.dispatch) (held fence.window) (held fence.watch) (held "watch invocation") invalid) desired (tuple (outcome 6) \#7860 approved runKey 1 (id made) no no no (all (let ordinal (range 0 6) (outcome (fault e.image))))) (if (actual = desired) yes (fault (tuple "native restart" actual)))) dispatchCheck (let firstWanted (join fence.dispatch (all (choice (id made) nextSerial matched))) laterOrdinal (child lastDispatch 1 fence.dispatch) disagreement (join fence.rejected (all (choice \#7860 (child matched 1 fence.matched) (outcome 7) (outcome 6) 1 laterOrdinal))) otherWanted (join fence.dispatch (all (choice (id alternative) laterOrdinal disagreement))) (if (if (firstDispatch = firstWanted) (if (nextSerial < laterOrdinal) (if (refused = (tuple broke (tuple fence.differs \#7860 (outcome 7) (outcome 6) 1))) (if (lastDispatch = otherWanted) (if (beforeReturn = (join fence.window (tuple 2 0 (tuple firstWanted otherWanted)))) (if (returnedValue = 6) (if ((child returnedRow 0 fence.dispatch) = (id made)) (if (laterOrdinal < (child returnedRow 1 fence.dispatch)) (afterReturn = (join fence.window (tuple 2 1 (tuple otherWanted returnedRow)))) no) no) no) no) no) no) no) no) yes (fault (tuple "native dispatch" firstDispatch lastDispatch refused)))) (if (named = (tuple broke (tuple fence.differs \#7861 (outcome 2) (outcome 3) 1))) (if (faulted = (tuple broke (tuple fence.differs \#7863 (outcome 2) (outcome (fault "planted")) 1))) (if (later = (tuple broke (tuple fence.differs \#7865 failed (outcome 1) 2))) (if (more = (tuple broke (tuple fence.differs \#7866 (outcome 1) failed 2))) (if (other = (tuple broke (tuple fence.differs \#7868 (outcome 3) (outcome 2) 2))) (if ((\#7864 8000) = 8000) (if (if (bare = 2) (if silent no (matched = (join fence.matched (tuple \#7860 (join closed (tuple (form.part1 (bound \#7860)) 5)) (outcome 6) (outcome 6) 1 nextSerial)))) no) (if (healed = (outcome (tuple 3 7))) (if (rows = (tuple (join fence.healed (tuple \#7871 made asked (outcome 2) (outcome 3) 1 (tuple \#7872))))) (if (asked = (join closed (tuple (form.part1 (bound \#7871)) 1))) (if (withdrawn = no) (if (through = 6) (if (caller = no) (if (long = 20000)  (if (skipped = (tuple (join fence.skipped (tuple \#7873 (join closed (tuple (form.part1 (bound \#7873)) 20000)) (child (child skipped 0 list) 2 fence.skipped) 1)))) (if ((blueprint (child (child skipped 0 list) 2 fence.skipped)) = fence.over) (if (held "nested comparison error") (tuple "comparison escaped" (held "nested comparison error")) (let stopped (held fence.skipped) (if ((count stopped) < 2) no (let row (child stopped 1 list) (if ((child row 0 fence.skipped) = \#7874) ((blueprint (child row 2 fence.skipped)) = fence.over) no)))) (if ((count swept) = 0) yes (tuple "swept" swept)) (tuple "swept" swept)) no) (tuple "skipped" skipped)) (tuple "long" long)) (tuple "caller" caller)) (tuple "through" through)) "withdrawn") (tuple "asked" asked)) "rows") (tuple "healed" healed)) (tuple "bare" bare silent matched)) no) (tuple "other" other)) (tuple "more" more)) (tuple "later" later)) (tuple "faulted" faulted)) (tuple "named" named))))))
# Only the relay writes to the observer. A child that inherits a descriptor
# during the lane tests can no longer delay the observer's end of input.
# Each shell starts a fresh member per number and compares every answer.
# Let the first member publish the shared start with the fence before the
# parallel members open it. Its answer and image counters go into the same rows.
# The compiler compares two reads of live lane and substrate fields. Keep its
# member on this substrate and run it after the parallel writers have exited.
GROUND_LIVE_READS := ground/code-on-nodes.ck
# The framebuffer shows two longer walks. Start each in its own batch after the shared start is warm.
ground-isolated: ck $(KINDS)
	@set -e; $(SAID) $(ends_started); paths=$$(./ck text ground/paths.ck ground/for-host.ck | grep -v -x -F $(foreach s,$(SLOW),-e $(s))); name=/ck.ground.$$$$; dead=/ck.ground.$$$$.k; stale=/ck.ground.$$$$.s; images=$(IMAGES); export CK_IMAGES="$$images"; $(call begun,"$$images"); $(FEW) > $(G).few; $(ENDLESS) > $(G).endless; \
	  trap 'rc=$$?; set +e; ends '$$$$'; rm -rf "$$images"; $(call fb,drop '$$name') 2>/dev/null; $(call fb,drop '$$dead') 2>/dev/null; $(call fb,drop '$$stale') 2>/dev/null; $(call fb,drop '$$name'.d) 2>/dev/null; $(call fb,drop '$$name'.l) 2>/dev/null; $(call fb,drop '$$name'.a) 2>/dev/null; $(call fb,drop '$$name'.o) 2>/dev/null; $(call fb,drop '$$name'.w) 2>/dev/null; rm -f $(G).orphan $(G).plant $(G).planted $(G).fence $(G).many $(G).hold $(G).ready $(G).go $(G).writer $(G).rested $(G).stale $(G).staled $(G).mapped $(G).first $(G).second $(G).differences $(G).held $(G).lanes $(G).killed $(G).new $(G).victim $(G).victim1 $(G).victim2 $(G).few $(G).endless $(G).commits $(G).who $(G).missed $(G).stats $(G).o.*; exit $$rc' EXIT; \
	  fence=1; [ -z "$$CK_DEEP" ] || fence=64; $(call FENCE,$$fence) > $(G).fence; printf '%s' '$(FENCE_PLANT)' | ./ck text lens/to-nodes.ck lens/all.ck > $(G).plant; \
	  { ./ck run $(G).plant > $(G).planted 2>&1 || :; } & planting=$$!; \
	  export CK_SHARE=$$name CK_WALKED="$${CK_WALKED:-$$name.w}"; \
	  lanes() { awk 'NR == FNR { who[$$1] = $$2; next } { p = ""; for (f = 1; f < NF; f++) if ($$f == "pid") p = $$(f + 1); print $$0 ((p in who) ? "  last " who[p] : "") }' $(G).who $(G).lanes 2> /dev/null; \
	    echo "the members that walked the most, as they tallied in $$CK_WALKED: every step walked, ms of the processor, the member"; \
	    awk -F'\t' 'NR == FNR { split($$0, w, " "); who[w[1]] = w[2]; next } ($$1 in who) { print $$3, $$4, who[$$1] }' $(G).who $(G).stats | sort -rn | head -5; }; : > $(G).who; \
	  { $(SAID) $(call joined,$$name); (CK_MEMORY_BYTES=67108864 ./ck run $(G).endless $(MEMBER) > /dev/null 2>&1 & echo $$! > $(G).victim; \
	    n=0; until $(call shown,$$name) 2> /dev/null | grep -q " pid $$(cat $(G).victim) " || [ $$n -gt 400 ]; do n=$$((n+1)); sleep 0.025; done; kill -9 $$(cat $(G).victim) && echo killed > $(G).killed; wait) 2> /dev/null & \
	    check_one='set -e; in="$$CK_IMAGES/in.$$$$"; out="$$CK_IMAGES/out.$$$$"; for path do printf %s "$$path" >"$$in"; ./ck run ground/check-one.ck $(MEMBER) ground/for-host.ck $(G).few $(G).fence <"$$in" >"$$out" 2>&1 & p=$$!; status=0; wait $$p || status=$$?; echo "$$p $$path" >> $(G).who; if [ -n "$${BASH_VERSION:-}" ]; then got=$$(<"$$out"); else got=$$(cat "$$out"); fi; [ "$$status" = 0 ] && [ "$$got" = "node #33" ] || echo "  $$path (pid $$p) (exit $$status): $$got"; done'; \
	    printf '%s\n' "$$paths" | { IFS= read -r first && $(SHELL) -c "$$check_one" checks "$$first" && \
	      awk '$$0 == "$(GROUND_LIVE_READS)" { next } /^ground\/(encoding-in-form|nums-lenses)\.ck$$/ { heavy[++h]=$$0; next } { rest[++n]=$$0 } END { j=1; for(i=1;i<=h;i++) { print heavy[i]; for(k=0;k<2 && j<=n;k++) print rest[j++] } while(j<=n) print rest[j++] }' | \
	      tr '\n' '\0' | xargs -0 -n 3 -P 6 $(SHELL) -c "$$check_one" checks && \
	      { if [ "$$first" != "$(GROUND_LIVE_READS)" ] && printf '%s\n' "$$paths" | grep -qxF "$(GROUND_LIVE_READS)"; then \
	          $(SHELL) -c "$$check_one" checks "$(GROUND_LIVE_READS)"; fi; } && \
	      { if printf '%s\n' "$$paths" | grep -qxF ground/region-describes-itself.ck; then \
	          CK_LIVE=32 $(SHELL) -c "$$check_one" checks ground/region-describes-itself.ck; fi; }; } > $(G).differences; \
	    wait; $(call shown,$$name) > $(G).lanes; $(call tallies,$$CK_WALKED pid missed trodden cpu group faulted) > $(G).stats; cat region/one-handle.ck; } | CK_FB=$$name.w ./ck text /dev/stdin $(MEMBER) > $(G).held || { made=$$?; printf 'ground: the lanes of the substrate, each with the member that held it last:\n%s\n%s\nground: the maker of the substrate ended with %s and answered: %s\n' "$$(lanes)" "$$(cat $(G).differences)" $$made "$$(cat $(G).held)"; exit 1; }; \
	  differences=$$(cat $(G).differences); held=$$(cat $(G).held); victim=$$(cat $(G).victim); \
	  group=$(PROCESS_GROUP); \
	  awk -F'\t' -v group="$$group" 'NR == FNR { split($$0, w, " "); who[w[1]] = w[2]; expected[w[1]]++; next } $$5 == group+0 && ($$1 in who) { rows[$$1]++; if ($$2 != 0) print "  " who[$$1] " (pid " $$1 "): its miss " $$2; if ($$6 != 0) print "  " who[$$1] " (pid " $$1 "): the rule that chooses for its start ended in a fault, " $$6 " times" } END { for (p in who) if (rows[p] != expected[p]) print "  pid " p " in group " group+0 ": expected " expected[p] " tallies, found " rows[p]+0 }' $(G).who $(G).stats > $(G).missed; \
	  [ ! -s $(G).missed ] || { printf 'ground: members of one start whose rule for choosing faulted, or that went without its image, by the miss their start kept (region/rest.ck rest.gate: 1 not intact, 2 no base, 3 stale):\n%s\n' "$$(cat $(G).missed)"; exit 1; }; \
	  if [ -n "$$differences" ]; then printf 'ground: the lanes of the substrate when its members had ended, each with the member that held it last:\n%s\nground differences:\n%s\n' "$$(lanes)" "$$differences"; exit 1; fi; \
	  wait $$planting; [ "$$(cat $(G).planted)" = 'node #33' ] || { echo "ground: the fence, given bindings whose code answers otherwise than their recipe at the first answer or a later one, or ends sooner or later, and one whose recipe faults where its code answers, did not name each with the place of its answer, or did not answer the one that calls itself, or a planted code answered right unfenced or wrong where the run heals:$$(cat $(G).planted)"; exit 1; }; \
	  [ -f $(G).killed ] && ! grep -q " pid $$victim  *runs" $(G).lanes || { echo "ground: the member to kill had ended, or a lane still runs in its name"; exit 1; }; \
	  case "$$held" in *" settled nodes, 0 not found as themselves, "*) ;; *) printf 'ground: the lanes of the substrate, each with the member that held it last:\n%s\nground: over what the members left: %s\n' "$$(lanes)" "$$held"; exit 1;; esac; \
	  ! $(call shown,$$name) > /dev/null 2>&1 || { echo "ground: the substrate outlived its last member"; exit 1; }; \
	  export CK_SHARE=$$name.l; printf '(note "members" $(MANY))' | ./ck text lens/to-nodes.ck lens/all.ck > $(G).many; rm -f $(G).hold; $(COMMITS) > $(G).commits; capture_start=$$(date +%s); \
	  while :; do mkfifo $(G).hold $(G).ready $(G).go; \
	  { IFS= read -r action < $(G).hold && [ "$$action" = scan ] && cat ground/substrate-lanes.ck; } | \
	    CK_SHARE_BYTES=67108864 ./ck text /dev/stdin $(MEMBER) $(G).many > $(G).rested 2>&1 & maker=$$!; $(call joined,$$name.l); \
	  ./ck run $(G).commits $(MEMBER) 7>$(G).ready 6<$(G).go >$(G).writer 2>&1 & c=$$!; \
	  published=$$(printf %s $$c | ./ck text ground/substrate-published.ck $(MEMBER) 7<$(G).ready 6>$(G).go 2>&1) || :; kill -9 $$c 2>/dev/null || :; wait $$c 2>/dev/null || :; rm -f $(G).ready $(G).go; \
	  case "$$published" in "lane "*" nodes marked settled above its settled mark when it was killed, and the next marked so by hand") break;; \
	    "publication completed before the stop") echo retry > $(G).hold; wait $$maker || :; rm -f $(G).hold; \
	      [ $$(( $$(date +%s) - capture_start )) -lt $(LIMIT) ] || { echo "ground: the observer missed publication within $(LIMIT) seconds"; exit 1; };; \
	    *) cat $(G).writer; echo "ground: a member stopped between publishing and settling: $$published"; exit 1;; esac; done; \
	  printf stay | ./ck run ground/substrate-lane.ck $(MEMBER) > /dev/null 2>&1 & v=$$!; \
	  n=0; until $(call shown,$$name.l) 2> /dev/null | awk -v p=$$v '$$5 == p && $$8 - $$10 > 9999 { f = 1 } END { exit !f }' || [ $$n -gt 400 ]; do n=$$((n+1)); sleep 0.025; done; \
	  kill -9 $$v; wait $$v 2> /dev/null || :; [ $$n -le 400 ] || { echo "ground: the member to kill was not seen with working nodes in its lane"; exit 1; }; \
	  bounded() { ( sleep 10; kill -9 $$1 2> /dev/null ) & b=$$!; rc=0; wait $$1 2> /dev/null || rc=$$?; kill $$b 2> /dev/null || :; wait $$b 2> /dev/null || :; [ $$rc != 137 ] && rested $$1 && ended=$$((ended + 1)) || :; }; rested() { $(call shown,$$name.l) 2> /dev/null | grep " pid $$1 " | grep -q " rested "; }; ended=0; asked() { n=0; until $(call fb,show $$1) > /dev/null 2>&1 || [ $$n -gt 400 ]; do n=$$((n+1)); sleep 0.025; done; printf '%s\n(add 1 2)' $$1 | ./ck text region/ask.ck region/all.ck > /dev/null 2>&1 || :; }; \
	  printf stay | CK_FB=$$name.a ./ck run ground/substrate-lane.ck $(MEMBER) > /dev/null 2>&1 & a=$$!; asked $$name.a; kill -TERM $$a; bounded $$a; \
	  CK_FB=$$name.o sh -c 'printf stay | ./ck run ground/substrate-lane.ck $(MEMBER) > /dev/null 2>&1 & echo $$! > $(G).orphan; wait' & p=$$!; asked $$name.o; \
	  o=$$(cat $(G).orphan); kill -9 $$p; wait $$p 2> /dev/null || :; n=0; while kill -0 $$o 2> /dev/null && [ $$n -lt 200 ]; do n=$$((n+1)); sleep 0.05; done; kill -9 $$o 2> /dev/null || ! rested $$o || ended=$$((ended + 1)); \
	  [ $$ended = 2 ] || { echo "ground: of 2 members asked to end (by a signal after an ask from outside was answered, by its parent killed outright), $$ended ended within 10 s and left their lanes at rest"; exit 1; }; \
	  seq 1 $(MANY) | xargs -n 10 -P 6 $(SHELL) -c 'set -e; in="$$CK_IMAGES/in.$$$$"; out="$$CK_IMAGES/out.$$$$"; for member do printf %s "$$member" >"$$in"; status=0; ./ck run ground/substrate-lane.ck $(MEMBER) <"$$in" >"$$out" 2>&1 || status=$$?; if [ -n "$${BASH_VERSION:-}" ]; then got=$$(<"$$out"); else got=$$(cat "$$out"); fi; [ "$$status" = 0 ] && [ "$$got" = "node (#16)" ] || echo "  $$member (exit $$status): $$got"; done' lanes > $(G).differences; \
	  far=$$(./ck run ground/substrate-far.ck $(MEMBER) $(G).many 2>&1) || :; [ "$$far" = 'node (#16 #33 [#4])' ] || echo "  joined, walked and as code, over the lists members of higher lanes settled (ground/substrate-far.ck): $$(printf %s "$$far" | cut -c1-300)" >> $(G).differences; \
	  printf '%s' '$(KEEPS)' | ./ck text lens/to-nodes.ck lens/all.ck > $(G).o.keeps; ./ck run $(G).o.keeps $(MEMBER) > $(G).o.keeps1 2>&1 & k=$$!; got=$$(./ck run $(G).o.keeps $(MEMBER) 2>&1) || :; wait $$k || :; \
	  [ "$$got|$$(cat $(G).o.keeps1)" = 'node (#16 [#4 806576814a] [#4])|node (#16 [#4 806576814a] [#4])' ] || echo "  two members whose loop does not fit the allowance unless collected: $$got; $$(cat $(G).o.keeps1)" >> $(G).differences; \
	  late() { rm -f $(G).o.$$1.go $(G).o.$$1.open $(G).o.$$1.settled; \
	    mkfifo $(G).o.$$1.go; printf '%s' "$$2" | ./ck text lens/to-nodes.ck lens/all.ck > $(G).o.$$1.late; \
	    ( exec 9> $(G).o.$$1.go; : > $(G).o.$$1.open; n=0; until [ -e $(G).o.$$1.settled ] || [ $$n -gt 400 ]; do n=$$((n+1)); sleep 0.025; done; printf go >&9 ) & w=$$!; \
	    ./ck run $(G).o.$$1.late $(MEMBER) > $(G).o.$$1.got 2>&1 & b=$$!; n=0; until [ -e $(G).o.$$1.open ] || ! kill -0 $$b 2> /dev/null || [ $$n -gt 400 ]; do n=$$((n+1)); sleep 0.025; done; \
	    printf '(at (handle (tuple "made by both" "%s")))' $$1 | ./ck text lens/to-nodes.ck lens/all.ck > $(G).o.$$1.first; ./ck run $(G).o.$$1.first $(MEMBER) > /dev/null 2>&1 || echo "  the member that settles first ($$1) did not end" >> $(G).differences; : > $(G).o.$$1.settled; \
	    wait $$b || :; kill $$w 2> /dev/null || :; wait $$w 2> /dev/null || :; got=$$(cat $(G).o.$$1.got); [ "$$got" = 'node (#16 #33)' ] || echo "  a member that settles after another settled a node it also made ($$1): $$got" >> $(G).differences; }; \
	  late handle '$(LATE_HANDLE)'; late native '$(LATE_NATIVE)'; \
	  echo scan > $(G).hold; wait $$maker || :;differences=$$(cat $(G).differences); rested=$$(cat $(G).rested); \
	  if [ -n "$$differences" ]; then printf 'ground: members through the lanes of one substrate:\n%s\n' "$$differences" | head -9; exit 1; fi; \
	  case "$$rested" in *" settled nodes, 0 not found as themselves, "*"members not seen: 0; lanes not at rest as a scan finds them: 0; bytes charged beside what the lanes hold: 0; fewer lanes than members: yes; "*) ;; *) echo "ground: after $(MANY) members came and went through one substrate: $$rested"; exit 1;; esac; \
	  ! $(call shown,$$name.l) > /dev/null 2>&1 || { echo "ground: the substrate of the many outlived its last member"; exit 1; }; \
	  export CK_SHARE=$$dead CK_SHARE_BYTES=67108864 CK_MEMORY_BYTES=67108864; \
	  for k in 1 2; do ./ck run $(G).endless $(MEMBER) > /dev/null 2>&1 & echo $$! > $(G).victim$$k; done; $(call joined,$$dead); \
	  n=0; until { $(call shown,$$dead) 2> /dev/null | grep -q " pid $$(cat $(G).victim1) " && $(call shown,$$dead) 2> /dev/null | grep -q " pid $$(cat $(G).victim2) "; } || [ $$n -gt 400 ]; do n=$$((n+1)); sleep 0.025; done; \
	  again=$$(printf %s $$dead | ./ck run ground/substrate-recycled.ck 2>&1) || :; [ "$$again" = 'node (#16)' ] || { echo "ground: a process id with another start: $$again"; exit 1; }; \
	  kill -9 $$(cat $(G).victim1 $(G).victim2); wait $$(cat $(G).victim1 $(G).victim2) 2> /dev/null || :; sleep 0.1; old=$$($(call shown,$$dead) | head -1); \
	  got=$$({ n=0; until [ "$$($(call shown,$$dead) 2> /dev/null | head -1)" != "$$old" ]; do n=$$((n+1)); [ $$n -gt 400 ] && break; sleep 0.025; done; \
	    $(call shown,$$dead) | head -1 > $(G).new; cat ground/add.ck; } | ./ck run /dev/stdin $(MEMBER)) || :; new=$$(cat $(G).new); \
	  [ "$$got" = 'node [#4 2a]' ] && [ -n "$$old" ] && [ -n "$$new" ] && [ "$$new" != "$$old" ] && ! $(call shown,$$dead) > /dev/null 2>&1 || \
	    { echo "ground: after every member was killed the next answered '$$got'; the substrate before: '$$old', after: '$$new'"; exit 1; }; \
	  export CK_SHARE=$$stale; rm -f $(G).mapped $(G).staled $(G).first $(G).second; mkfifo $(G).first $(G).second; \
	  ./ck run /dev/stdin $(MEMBER) < $(G).first > /dev/null 2>&1 & exec 8> $(G).first; $(call joined,$$stale); \
	  (printf %s $$stale | env -u CK_SHARE CK_NO_BOOT=1 ./ck run ground/substrate-stale.ck > $(G).stale 2>&1; : > $(G).staled) 8>&- & \
	  n=0; until [ -e $(G).mapped ] || [ -e $(G).staled ] || [ $$n -gt 1200 ]; do n=$$((n+1)); sleep 0.025; done; \
	  cat ground/add.ck >&8; exec 8>&-; n=0; while $(call shown,$$stale) > /dev/null 2>&1 && [ $$n -lt 400 ]; do n=$$((n+1)); sleep 0.025; done; \
	  ./ck run /dev/stdin $(MEMBER) < $(G).second > /dev/null 2>&1 & exec 8> $(G).second; \
	  n=0; until [ -e $(G).staled ] || [ $$n -gt 2400 ]; do n=$$((n+1)); sleep 0.025; done; \
	  cat ground/add.ck >&8; exec 8>&-; n=0; while $(call shown,$$stale) > /dev/null 2>&1 && [ $$n -lt 400 ]; do n=$$((n+1)); sleep 0.025; done; \
	  [ "$$(cat $(G).stale)" = 'node (#16)' ] && ! $(call shown,$$stale) > /dev/null 2>&1 || { echo "ground: burying through a stale mapping: $$(cat $(G).stale)"; exit 1; }; \
	  for store in $(STORE) ground/store-bounded.ck; do printf '%s\n' "$$paths" | grep -Fxq "$$store" || continue; \
	    direct=$$(CK_SHARE=$$name.d CK_SHARE_BYTES=67108864 CK_MEMORY_BYTES=268435456 ./ck run "$$store" $(MEMBER) 2>&1) && alone=$$(env -u CK_SHARE CK_MEMORY_BYTES=268435456 ./ck run "$$store" 2>&1) && [ "$$direct" = "$$alone" ] || { echo "ground: $$store as a member: $$(printf %s "$$direct" | cut -c1-300); alone: $$(printf %s "$${alone:-}" | cut -c1-300)"; exit 1; }; \
	    if [ "$$store" = "$(STORE)" ] && [ "$$(uname -s)" = Darwin ]; then \
	      work="$$images/compare"; for cpu in arm64 x86_64; do [ "$$cpu" != "$$(uname -m)" ] || continue; arch -$$cpu /usr/bin/true 2>/dev/null || continue; $(darwin_test_runner); \
	        other=$$(CK_NO_BOOT=1 CK_IMAGES= CK_SHARE=$$name.d CK_SHARE_BYTES=67108864 CK_MEMORY_BYTES=268435456 "$$runner" run "$$store" $(MEMBER) 2>&1) && [ "$$other" = "$$alone" ] || { echo "ground: $$cpu maker $$store returned $$(printf %s "$$other" | cut -c1-300)"; exit 1; }; \
	      done; fi; done; \
	  echo "ground: $$(printf '%s\n' "$$paths" | wc -l | tr -d ' ') applicable programs, all but the $(words $(SLOW)) that ground-isolated-slow runs, passed as members of one substrate under the fence of the first $$fence calls of each binding, each walking with the leaves its start compiled before it joined, while one more member was killed in mid-run; over what they left: $$held; a member stopped and killed between publishing a commit and raising its settled mark ($$published) had its lane taken again; a member that settled after another had settled a node it also made took a handle naming the same node and handed a native call the same values; a member asked to end by a signal after an ask from outside was answered, and one whose parent was killed outright, each ended within 10 s and left its lane at rest; after every member of a second substrate was killed, its burying and a lane left in the name of a process that runs but was started at another instant, the next to open it buried it and made a new one; a process that buried through its mapping of a substrate already ended left the live one of that name alone; and a member running $(STORE) with no choice open, whose leaf publishes what it makes, answered what a process alone answers"

# Many of them in one process. The rows are dealt into $(TOGETHER) parts by their place, the parts run beside each other, and
# each part runs its rows one after another in one process, which is entered from the image of its start, saved at rest by
# the process before it; the image must be the one that process saved, not one made again: so each expectation is held cold,
# as a member, above, and warm, here. ground/check.ck runs every row when no start notes a part.
# Before any answer it refuses two of the programs it loads that bind one name nothing else gives a meaning, with both named.
# A ground's names are words the lexicon numbers (make mint): a program and a scratch one that both bind ground.square are refused,
# and MET, which met on numbers chosen by hand, run together as each does alone. No ground program binds such a number, asked of them all.
TOGETHER := 5
MET := invented invented-control loop-in-place closes-over from-outside new-kind cut-through user-kept code-without-search
# Each also runs alone, twice: giving back what is not live at every sixteenth of growth, and never (CK_LIVE; spec/core-operations.md, What is
# live). The nodes move many times in the first and not at all in the second, so a holder the forwarding misses answers otherwise.
# A pair that differs is run once more in its own folders, which says whether their state brings it back, and its two answers and
# both settings' folders (the start images, the ledger .walked and the digests) are kept where the last line names, to be read by hand.
# The groups and both collection settings share six workers. Start the known slow programs first.
# Each setting has its own working directory for files the witness creates.
# The substrate witness waits for a peer. Its bounded-store variant checks that collection is active.
# Then ground/patterns.ck runs again and again in one folder, past the run whose start is due and chooses code (27 here):
# its pattern keys count answers that can be absent, which code once counted and the walker does not (62cf4cf1). The run that
# takes the due start on is held from the processor a third of the time, as a busy machine holds it: what the start keeps for saving
# it and choosing is the process's processor time, within what the whole run had, not the clock, which a held run's grows past it.
# Its place of shared compilers (CK_CODE) is empty, so that claim compiles the compiler inside the start and must still keep it.
# At the due run the folder is copied twice: one copy claims beside this tree's compiler, the other beside another tree's, kept
# under that tree's key, and a lie under this tree's (a lens naming another key). The run after each claim walks as many steps.
CHOSEN_RUNS := 40
LIVE_APART := $(STORE) ground/store-bounded.ck
# Give each collection pair the same seed. A previous program can install different compiler passes in its image.
# ground/proof-lenses.ck, through nums/write-load.ck, reads nums/kinds.ck, so each target that runs the grounds asks for it.
ground-together: ck $(KINDS)
	@set -eu; $(SAID) $(ends_started); d=$(IMAGES); export LIVE_D="$$d"; trap 'ends $$$$; $(leaves); rm -rf "$$d"' EXIT; \
	  ./ck text ground/paths.ck ground/for-host.ck > "$$d/paths"; \
	  awk -v apart="$(LIVE_APART)" -v slow="$(SLOW)" 'BEGIN {split(apart,a); for(i in a) skip[a[i]]=1; split(slow,s); for(i in s) early[s[i]]=1} !skip[$$0] {if(early[$$0]) print; else rest[++n]=$$0} END {for(i=1;i<=n;i++) print rest[i]}' "$$d/paths" > "$$d/live"; \
	  test -s "$$d/live"; mkdir "$$d/seed"; CK_IMAGES="$$d/seed" ./ck run ground/add.ck >/dev/null; \
	  for v in 0 16; do mkdir "$$d/k$$v" "$$d/cwd$$v"; for entry in "$$PWD"/*; do ln -s "$$entry" "$$d/cwd$$v/"; done; done; \
	  $(call DEAL,0,$(DEALT_SLICE)) > "$$d/slice"; \
	  { while IFS= read -r path; do case " $(DEALT) " in *" $$path "*) printf '%s\0%s\0' 0 "$$path" 16 "$$path";; esac; done < "$$d/live"; \
	    k=$(TOGETHER); while [ $$k -gt 0 ]; do k=$$((k-1)); printf 'part\0%s\0' "$$k"; done; \
	    while IFS= read -r path; do case " $(DEALT) " in *" $$path "*) continue;; esac; printf 'pair\0%s\0' "$$path"; done < "$$d/live"; } > "$$d/jobs"; \
	  xargs -0 -n 2 -P 6 sh -ec 'd=$$LIVE_D; mode=$$1; path=$$2; \
	    if [ "$$mode" = part ]; then start="$$d/$$path.ck"; export CK_IMAGES="$$d/$$path"; mkdir "$$CK_IMAGES"; $(call begun,"$$CK_IMAGES"); \
	      printf "(seq (note \"files\" (quote (list \"lens/lens.ck\" \"lens/rows.ck\" \"ground/units.ck\"))) (note \"part\" (quote (list %s $(TOGETHER)))) (note \"compiles.part\" (quote (list 0 $(DEALT_SLICE)))))" "$$path" | ./ck text lens/to-nodes.ck lens/all.ck > "$$start"; \
	      ./ck run ground/add.ck region/all.ck "$$start" >/dev/null; saved=$$(ls -i "$$CK_IMAGES"); got=$$(./ck run ground/check.ck region/all.ck "$$start" 2>&1) || { rc=$$?; printf "ground-together part %s exited %s\n%s\n" "$$path" "$$rc" "$$got" >&2; exit "$$rc"; }; \
	      if [ "$$got" != "node (#16)" ] || [ -z "$$saved" ] || [ "$$saved" != "$$(ls -i "$$CK_IMAGES")" ]; then echo "one run: part $$path of $(TOGETHER): $$got; image before $$saved, after $$(ls -i "$$CK_IMAGES")"; exit 1; fi; \
	    else out="$$d/$${path##*/}"; slice=; settings="0 16"; if [ "$$mode" != pair ]; then settings=$$mode; slice="$$d/slice"; fi; \
	      for v in $$settings; do cd "$$d/cwd$$v"; images="$$out.$$v.images"; \
	        case "$$(uname -s)" in Darwin) cp -cRp "$$d/seed" "$$images";; *) cp -Rp "$$d/seed" "$$images";; esac; \
	        CK_LIVE=$$v CK_IMAGES="$$images" CK_DIGESTS="$$d/k$$v" ./ck run "$$path" $$slice </dev/null > "$$out.$$v" 2>&1 || echo "exit $$?" >> "$$out.$$v"; \
	      done; if [ "$$mode" = pair ] && cmp -s "$$out.0" "$$out.16"; then rm -r "$$out.0.images" "$$out.16.images"; fi; fi' sh < "$$d/jobs"; \
	  while IFS= read -r path; do n=$${path##*/}; cmp -s "$$d/$$n.0" "$$d/$$n.16" && continue; \
	    at=$$(cmp "$$d/$$n.0" "$$d/$$n.16" | sed -n 's/.*differ: [a-z]* \([0-9]*\),.*/\1/p'); from=$$(( $${at:-1} > 100 ? $${at:-1} - 100 : 1 )); again=; \
	    for v in 0 16; do slice=; case " $(DEALT) " in *" $$path "*) slice="$$d/slice";; esac; \
	      (cd "$$d/cwd$$v"; CK_LIVE=$$v CK_IMAGES="$$d/$$n.$$v.images" CK_DIGESTS="$$d/k$$v" ./ck run "$$path" $$slice </dev/null > "$$d/$$n.$$v.again" 2>&1 || echo "exit $$?" >> "$$d/$$n.$$v.again"); \
	      cmp -s "$$d/$$n.$$v" "$$d/$$n.$$v.again" && again="$$again $$v:same" || again="$$again $$v:other"; \
	      printf 'at %s from byte %s: ' $$v $$from; tail -c +$$from "$$d/$$n.$$v" | head -c 240; echo; done; \
	    kept=$$(mktemp -d "$${TMPDIR:-/tmp/}ck.together.XXXXXX"); mv "$$d/$$n".* "$$d/k0" "$$d/k16" "$$kept/"; \
	    echo "live: $$path differs between CK_LIVE=0 and CK_LIVE=16 from byte $$at; run again in its folders as they stood:$$again; both answers and folders are kept in $$kept"; exit 1; done < "$$d/live"; \
	  printf '(seq (bind ground.square {x | (x + x)}) (ground.square 7))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/twice.ck"; \
	  printf '(note "grounds" (quote (list "ground/invented.ck" (list "%s" (list "node" 14)))))' "$$d/twice.ck" | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/twice.start"; \
	  printf '(note "grounds" (quote (list $(foreach g,$(MET),"ground/$(g).ck"))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/met.start"; \
	  refused=$$(./ck run ground/check.ck region/all.ck "$$d/twice.start" 2>&1 </dev/null) && refused="answered $$refused"; \
	  refused=$$(printf '%s' "$${refused#fault }" | ./ck text lens/show-canonical.ck lens/all.ck | tr -s ' \n' ' ' | sed 's/ $$//'); \
	  [ "$$refused" = "(list \"one name bound by two programs\" ground.square \"ground/invented.ck\" \"$$d/twice.ck\")" ] || { echo "one name: two programs that bind ground.square were loaded together and not refused with both named: $$refused"; exit 1; }; \
	  met=$$(./ck run ground/check.ck region/all.ck "$$d/met.start" 2>&1 </dev/null) || true; [ "$$met" = "node (#16)" ] || { echo "one name: $(MET), did not answer together as each does alone: $$met"; exit 1; }; \
	  given=$$({ echo 'saved("bare-names-by-file") | count'; echo 'file("ground/expect.ck") * .0' | ./ck text nums/ask.ck; } | ./ck text nums/ask.ck); \
	  outside=$$({ echo 'saved("bare-names-by-file")'; ls ground/*.ck; } | ./ck text nums/ask.ck | tr '\n' ' '); \
	  [ "$$given" = 0 ] && [ -z "$$outside" ] || { echo "one name: programs bind numbers chosen by hand where the lexicon gives words (saved(\"bare-names-by-file\")): $$given run together; $$outside"; exit 1; }; \
	  echo "one name: two programs binding one name are refused at load with both named; the $(words $(MET)) of MET answer together as each does alone; none of the $$(echo 'file("ground/expect.ck") * .0 | count' | ./ck text nums/ask.ck) programs run together, nor any of the $$(ls ground/*.ck | wc -l | tr -d ' ') ground programs, binds a number chosen by hand (saved(\"bare-names-by-file\"))"; \
	  echo "one run: each of $(TOGETHER) parts entered its image and answered as expected; all $$(wc -l < "$$d/live" | tr -d ' ') individual programs agreed byte for byte at both collection settings"
	@case "$$(uname -m)" in arm64|aarch64) ;; *) exit 0;; esac; set -eu; $(SAID) d=$(scratch_dir); trap 'rm -rf "$$d" 2>/dev/null; for r in chosen chosen.own chosen.other; do $(call fb,drop /ck.$$r.$$$$) > /dev/null 2>&1 || true; done' EXIT; mkdir -m 700 "$$d/images" "$$d/digests" "$$d/compiler"; \
	  want=$$(CK_NO_BOOT=1 env -u CK_IMAGES ./ck text ground/patterns.ck); first=; i=1; \
	  run() { env CK_CODE="$$d/compiler" CK_IMAGES="$$d/images" CK_DIGESTS="$$d/digests" CK_FB=/ck.chosen.$$$$ ./ck text ground/patterns.ck; }; \
	  beside() { env CK_CODE="$$d/$$1/code" CK_IMAGES="$$d/$$1/images" CK_DIGESTS="$$d/$$1/digests" CK_FB=/ck.chosen.$$1.$$$$ ./ck text ground/patterns.ck; }; \
	  seen() { printf 'region("/ck.chosen%s.%s") {saved("walked-share") .0, saved("walked-share") .1}\n' "$${1:+.$$1}" $$$$ | env -u CK_IMAGES ./ck text nums/ask.ck | tr '\t' ' '; }; \
	  bad() { echo "chosen: ground/patterns.ck, run again in a folder of its own until its start was due and code was chosen for it, answered what the walker does not or walked as much ($$1; want $$want)"; exit 1; }; \
	  start() { od -A n -v -t u4 -j 24 "$$d/images/coherence-seed-images/.walked" 2> /dev/null | awk -v want=$$1 '{ for (f = 1; f <= NF; f++) { w[n++ % 32] = $$f; if (n % 32 == 0 && w[13] == 2 && (want == "due" ? w[12] == 1 : w[10] + w[11] > 0)) { printf "%.0f\n", w[10] + 4294967296 * w[11]; exit } } }'; }; \
	  held() { perl -e '$$p = fork; if (!$$p) { exec @ARGV[1 .. $$#ARGV]; exit 127 } while (waitpid($$p, 1) == 0) { kill "STOP", $$p; select undef, undef, undef, 0.1; kill "CONT", $$p; select undef, undef, undef, 0.2 } $$r = $$?; @t = times; open F, ">", $$ARGV[0]; printf F "%.0f\n", ($$t[2] + $$t[3]) * 1e9; exit($$r ? 1 : 0)' "$$d/processor" env CK_CODE="$$d/compiler" CK_IMAGES="$$d/images" CK_DIGESTS="$$d/digests" CK_FB=/ck.chosen.$$$$ ./ck text ground/patterns.ck; }; \
	  at=; while [ $$i -le $(CHOSEN_RUNS) ]; do if [ -z "$$at" ] && [ -n "$$(start due)" ]; then at=$$i; for w in own other; do mkdir -m 700 "$$d/$$w" "$$d/$$w/code"; cp -Rp "$$d/images" "$$d/digests" "$$d/$$w"/; done; got=$$(held); else got=$$(run); fi; [ "$$got" = "$$want" ] || bad "run $$i: $$(printf %s "$$got" | head -c 300)"; [ $$i != 2 ] || first=$$(seen | cut -d' ' -f1); [ -z "$$at" ] || [ $$i != $$((at + 1)) ] || after=$$(seen); i=$$((i + 1)); done; \
	  set -- $$(seen); [ "$$1" -lt "$$first" ] && [ "$$2" -gt 0 ] || bad "the first warm run walked $$first steps, the last $$1 with $$2 uses by code"; \
	  cost=$$(start kept); used=$$(cat "$$d/processor" 2> /dev/null || true); [ -n "$$at" ] && [ -n "$$cost" ] && [ -n "$$used" ] && [ "$$cost" -le "$$used" ] || bad "run $${at:-none} took its due start on while it was held from the processor a third of the time: the start keeps $${cost:-no} ns for saving it and choosing code, where the whole run had $${used:-no} ns of the processor, so what it kept is the clock's"; \
	  for f in "$$d"/compiler/compiler-*; do n=$${f##*/}; cp -p "$$f" "$$d/own/code/$$n"; cp -p "$$f" "$$d/other/code/$$n"; cp -p "$$f" "$$d/other/code/compiler-00000000000000000000000000000000-$${n##*-}"; done; \
	  for f in "$$d"/other/code/*-lens; do dd if=/dev/zero of="$$f" bs=1 seek=8 count=32 conv=notrunc 2> /dev/null; done; \
	  for w in own other; do for k in 1 2; do if [ "$$w" = own ] && [ "$$k" = 2 ]; then mkdir -p "$$d/own/code/.ck-trim-due"; fi; got=$$(beside $$w); [ "$$got" = "$$want" ] || bad "beside the $$w compiler, run $$k from the due start: $$(printf %s "$$got" | head -c 300)"; done; done; \
	  own=$$(seen own); other=$$(seen other); [ -n "$$after" ] && [ "$$after" = "$$own" ] && [ "$$other" = "$$own" ] || bad "the run after the claim walked $${after:-nothing} (steps, uses by code) with an empty place of shared compilers, $$own beside this tree's compiler and $$other beside another tree's"; \
	  echo "chosen: ground/patterns.ck answered the walker in each of $(CHOSEN_RUNS) runs in a folder of its own, past the run where its start was due and code was chosen for it: the first warm run walked $$first steps, the last $$1 with $$2 uses by code; run $$at took the start on while it was held from the processor a third of the time, with no compiler shared, compiled the compiler and kept $$cost ns for saving it and choosing, within the $$used ns of the processor the whole run had; the run after it walked $$after (steps, uses by code), as copies of the due folder did after their claims beside this tree's compiler ($$own) and beside another tree's ($$other)"

# ground/lens-round-trip.ck shows, reads and stores again the files a start noted, or the lens's own two when none did.
# Beside the others, above, it reads the few $(FEW) notes. Here every stored node file under the tree is read, as the tree
# holds them when the target runs ($(NODE_FILES), the paths `make ask` gives a query as its lines): they are dealt into
# $(SHARDS) parts, each part a start that notes its files. Deal the largest files first to the lightest part by
# stored bytes, keeping the independent check of the full path list. ground-files runs each part as it stands, where the reader is the
# bootstrap's, and ground-files-form runs each after form/read.ck, where the reader is the one in form. A part that names a path whose file does not read back
# answers that path, as it does one whose file is not stored records (lens.raise and lens.lower refuse a nothing, which they once walked without end), and
# the parts hold every path once.
# The member a check kills cannot end by itself: a call of itself with no base, which runs in the room of one round and makes
# no node. So the kill finds it running on a quiet machine and on a loaded one, and the check's own end stops it if no kill did.
# Taking a handle publishes the result even when collection is not due yet.
# The first pipe announces that the first commit is visible. The second releases
# the publisher after the observer has read its baseline. A missed window gets
# a fresh substrate so completed publications cannot fill later members' space.
COMMITS = printf '(let buffer (child (held share.seat) 1 share.seat) publish {round | (handle (outcome (call {n acc | (if (n < 20000) (call (self) (n + 1) (tuple acc round n)) acc)} 0 0)))} first-round (call publish 0) ready (host "write" 7 buffer 1) start (host "read" 6 buffer 1) (if (if (ready = 1) (start = 1) no) (seq (call publish 1) (host "read" 6 buffer 1)) (fault "publisher handshake")))' | ./ck text lens/to-nodes.ck lens/all.ck
ENDLESS = printf '(call {| (call (self))})' | ./ck text lens/to-nodes.ck lens/all.ck
FEW = printf '(note "files" (quote (list "lens/lens.ck" "lens/rows.ck" "ground/units.ck")))' | ./ck text lens/to-nodes.ck lens/all.ck
ground-files-form: READER = form
ground-files ground-files-form: ck
	@set -e; $(SAID) work=$(scratch_dir); own=; trap 'rm -rf "$$work"; [ -z "$$own" ] || $(call fb,drop "$$own") > /dev/null 2>&1' EXIT; export FILES_WORK="$$work"; [ -n "$${CK_WALKED:-}" ] || { own=/ck.files.$$$$; CK_FB=$$own ./ck run ground/add.ck > /dev/null; export CK_WALKED=$$own; }; note() { printf '(note "files" (quote (list%s)))' "$$1" | ./ck text lens/to-nodes.ck lens/all.ck; }; \
	  $(NODE_FILES) > "$$work/paths"; n=$$(wc -l < "$$work/paths" | tr -d ' '); [ "$$n" -gt 100 ]; \
	  perl -ne 'chomp; print -s $$_, " ", $$_, "\n"' "$$work/paths" | LC_ALL=C sort -rn | \
	    awk -v n=$(SHARDS) -v dir="$$work" '{ k=0; for (i=1;i<n;i++) if (load[i]+0 < load[k]+0) k=i; load[k]+=$$1; sub(/^[0-9]+ /,""); print > (dir "/files" k) }'; \
	  k=0; while [ $$k -lt $(SHARDS) ]; do note "$$(awk '{ printf " \"%s\"", $$0 }' "$$work/files$$k")" > "$$work/part$$k.ck"; \
	    cat "$$work/files$$k" >> "$$work/dealt"; echo "ground/fixture-start.ck $(if $(filter form,$(READER)),form/nodes.ck form/read.ck )$$work/part$$k.ck"; k=$$((k + 1)); done > "$$work/runs"; \
	  sort "$$work/paths" > "$$work/sorted"; sort "$$work/dealt" | cmp -s - "$$work/sorted" || { echo "files: the parts are not the files of the tree"; exit 1; }; \
	  printf %s '(seq (note "judge inputs" yes) (note "files" (quote (list "ground/no-such-file.ck" "AGENTS.md"))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/planted.ck"; got=$$(./ck run ground/lens-round-trip.ck ground/fixture-start.ck "$$work/planted.ck" 2>&1 || true); \
	  [ "$$got" = "node (#16 [#2 67726f756e642f6e6f2d737563682d66696c652e636b] [#2 4147454e54532e6d64])" ] || { echo "files: a path with no file and a file that is not stored records were not both answered: $$got"; exit 1; }; \
	  xargs -P $(RENDERS) -L 1 sh -c 'status=0; ./ck run ground/lens-round-trip.ck "$$@" > "$$FILES_WORK/out.$$$$" & p=$$!; wait $$p || status=$$?; echo "$$p $$*" >> "$$FILES_WORK/pids"; got=$$(cat "$$FILES_WORK/out.$$$$"); [ "$$status" = 0 ] && [ "$$got" = "node (#16)" ] || echo "  $$* (exit $$status): $$(printf %s "$$got" | head -c 300)"' sh < "$$work/runs" > "$$work/differences"; \
	  if [ -s "$$work/differences" ]; then echo "files: parts that differ:"; cat "$$work/differences"; exit 1; fi; \
	  group=$(PROCESS_GROUP); \
	  $(call tallies,$$CK_WALKED pid missed group faulted) | awk -F'\t' -v group="$$group" 'NR == FNR { split($$0, w, " "); who[w[1]] = w[2]; next } \
	    $$3 == group+0 && ($$1 in who) { rows[$$1]++; if ($$2 != 0) print "  " who[$$1] " (pid " $$1 "): its miss " $$2; if ($$4 != 0) print "  " who[$$1] " (pid " $$1 "): the rule that chooses for its start ended in a fault, " $$4 " times" } \
	    END { for (p in who) if (rows[p] != 1) print "  pid " p " in group " group+0 ": expected one tally, found " rows[p]+0 }' "$$work/pids" - > "$$work/missed"; \
	  [ ! -s "$$work/missed" ] || { printf 'files: parts of one start whose rule for choosing faulted, or that went without its image, by the miss their start kept (region/rest.ck rest.gate: 1 not intact, 2 no base, 3 stale):\n%s\n' "$$(cat "$$work/missed")"; exit 1; }; \
	  printf '(seq (step (read (file "lens/lens.ck"))) (lens.argk (quote (list 5n))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/wrong.ck"; \
	  got=$$(./ck run "$$work/wrong.ck" 2>&1 || true); [ "$$got" = 'fault (#16 #1153484467445170461 #35 #16)' ] \
	    || { echo "files: a list handed to the lens where it reads the number of an arg was not refused (e.member-shape, arg, list): $$got"; exit 1; }; \
	  deep=$$(printf '%.0s(not ' $$(seq 1 60)); shut=$$(printf '%.0s)' $$(seq 1 60)); \
	  got=$$(printf '{a | %sa%s}' "$$deep" "$$shut" | ./ck text lens/to-nodes.ck lens/all.ck | ./ck text lens/to-words.ck lens/all.ck | tr -d ' \n'); \
	  [ "$$got" = "{a|$$(printf '%s' "$$deep" | tr -d ' ')a$$shut}" ] || { echo "files: a named argument 60 deep was not shown by its name: $$got"; exit 1; }; \
	  printf %s '{a | (let outcomf (a + 1) {c | (outcomf + c)})}' | ./ck text lens/to-nodes.ck lens/all.ck | LC_ALL=C sed 's/outcomf/outcome/' > "$$work/unshown.ck"; \
	  got=$$(./ck text lens/to-words.ck lens/all.ck < "$$work/unshown.ck" 2>&1 || true); \
	  [ "$$got" = "fault (#16 [#2 756e73686f776e] (#16 [#2 6f7574636f6d65]))" ] || { echo "files: a stored local named outcome, now a word, was not refused unshown but shown as $$got"; exit 1; }; \
	  faults() { printf %s "$$1" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/called.ck"; got=$$(./ck run "$$work/called.ck" 2>&1 || true); [ "$$got" = "fault $$2" ] || { echo "files: $$1 did not fault with $$2 but $$got"; exit 1; }; }; \
	  faults '(bmf.each 1)' '(#16 [#2 756e626f756e64] #1297599646931091460)'; \
	  faults '(seq (bind #1100 {f | (call f 1)}) (bind #1101 {x | x}) (#1100 {x | (#1101 x)}))' '(#16 [#2 756e626f756e64] #1101)'; \
	  echo "files: the lens showed, read and stored again each of the $$n stored node files under the tree, the same bytes, in $(SHARDS) parts, with $(if $(filter form,$(READER)),the reader in form,the bootstrap's reader); a path with no file and a file that is not stored records are each answered; a recipe whose own name hides an outer one it then needs is refused at that name, a misspelt word inside a recipe at the word, a part of a record that can answer nothing at the part, also through a name bound to it or a call of a recipe the text binds later, a part that can answer more than once (a range, a count of each part of a spread, a let, an if or a when over a choice, a call of a recipe that does), and not a committed choice, a first or a count of an all or a spread written as the part, a call of an entry the text binds twice judged by both bodies and of a recipe read closed by its own, a name with a shape that gives it a part that reads as a word (q.value) at the name, a part through a shape learned after the name as an unknown word, a read whose answer a seq throws away at the read, an argument written (arg 0n) where its place has a name at the arg, an argument past a hundred columns shown by its name, a stored name that has become a word is refused when shown rather than shown as a place that an edit could move, and a word with no binding called, by hand or from a recipe handed to a definition that cannot see it, faults and names the word; the lens reads its own records by their blueprint, so a list handed to it where an arg is read faults (e.member-shape) where it once answered a part of the list"

include qwen/server.mk
include hearing/hearing.mk
include interpret/interpret.mk
include participant/commands.mk participant/enrollment.mk mesh/cells.mk
include ground/checks/circle.mk ground/checks/components.mk ground/checks/continuation.mk \
        ground/checks/learning.mk ground/checks/mesh.mk ground/checks/packages.mk ground/checks/participant.mk \
        ground/checks/provider.mk ground/checks/recovery.mk translation/mlx.mk translation/document.mk translation/embedding.mk translation/sanskrit.mk \
        translation/meaning.mk translation/semantic-model.mk tone/tone.mk translation/discovery.mk translation/assistance.mk translation/route.mk ground/checks/translation.mk \
        ground/checks/value.mk ground/checks/voice.mk ground/checks/world.mk

# A region saved at rest by one process is entered by the next, and each case where it must not be is not, pinned by
# what a cold start answers there: a start file binds entry 4096 to a recipe and the program answers it. Two builds of
# one start are the same bytes, and an image replaced after a case is the one a build makes.
# A node is frozen by one process and thawed by a member of a substrate, which answers the node's handle; a second
# member, the one that made the substrate, names the node by that handle alone and prints it.
.PHONY: mesh-showcase mesh-replay
export EVIDENCE EXPECTED_ID
mesh-showcase: ck
	@$(owned_model_workspace); $(mesh_grammar_round); \
	  if test -n "$${EVIDENCE:-}"; then (set -eu; $(SAID) staged=$$(mktemp "$$(dirname "$$EVIDENCE")/.mesh-evidence.XXXXXX"); trap 'rm -f "$$staged"' EXIT; \
	    cp "$$work/mesh/evidence" "$$staged"; perl -e 'link($$ARGV[0], $$ARGV[1]) or die "publish $$ARGV[1]: $$!\n"' "$$staged" "$$EVIDENCE"); fi

mesh-replay: ck
	@$(owned_model_workspace); evidence=$${EVIDENCE:?set EVIDENCE to the saved public rehearsal}; mesh_expected=$${EXPECTED_ID:-}; $(mesh_replay)

# $(call area_whole,BYTES,ALLOWANCE,SHA256): a file of BYTES, mostly a hole, read whole by ground/area-grows.ck under ALLOWANCE, less
# than twice its size: it lies once, where its leaf takes it. Its count, its digest read whole against the one read in pieces and
# the fixture SHA-256; a second process sees the leaf bytes past its size; under 512 MiB the fault full with leaf-bytes.
define area_whole
@d=$(scratch_dir); name=/ck.area.$$$$; trap '$(call fb,drop '$$name') 2>/dev/null; rm -rf "$$d"' EXIT; n=$(1); \
	  dd if=/dev/zero of="$$d/big" bs=1 count=0 seek=$$n 2>/dev/null; for at in 0 1073741822 4294967294 $$((n - 4)); do [ $$at -gt $$((n - 4)) ] || printf seed | dd of="$$d/big" bs=1 seek=$$at conv=notrunc 2>/dev/null; done; \
	  printf '(seq (note "file" "%s") (note "bytes" %s) (note "digest" [bytes %s]))' "$$d/big" $$n "$(3)" | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/asked.ck"; \
	  held=$$(CK_MEMORY_BYTES=$(2) CK_FB=$$name ./ck run ground/area-grows.ck "$$d/asked.ck" 2>&1) || true; $(call fb,show $$name) > "$$d/seen" 2>&1 || true; \
	  [ "$$held" = 'node (#16 #33 #33 #33 #33)' ] || { echo "area: a file of $$n bytes under an allowance of $(2) bytes, its count, its digest read whole against the one read in pieces and against the fixture SHA-256: '$$held'; $$(grep '^memory allowance' "$$d/seen")"; exit 1; }; \
	  [ "$$(awk -v n=$$n '$$1 == "leaf-bytes" { print ($$8 >= n) }' "$$d/seen")" = 1 ] || { echo "area: a second process did not see the leaf bytes past the file's $$n bytes: $$(grep '^  leaf-bytes' "$$d/seen")"; exit 1; }; \
	  short=$$(CK_MEMORY_BYTES=536870912 ./ck run ground/area-grows.ck "$$d/asked.ck" 2>&1) || true; \
	  case "$$short" in 'fault (#16 [#2 66756c6c] [#2 6c6561662d6279746573] [#4 '*) ;; *) echo "area: the same file under an allowance of 512 MiB, which is to fault full with leaf-bytes and how many it held: '$$short'"; exit 1;; esac; \
	  echo "area: a file of $$n bytes read whole under an allowance of $(2) bytes, less than twice its size, as one leaf: its count, its digest the one read in pieces and the fixture SHA-256, its leaf bytes seen past its size by a second process; under 512 MiB the fault full with leaf-bytes"
endef
# The large file has its own region and temporary directory. It can be
# hashed while the independent image fixtures run under the same watch.
check-ice: ck
	@$(MAKE) --no-print-directory -j3 ice-starts ice-area

.PHONY: ice-starts ice-area ice-owned ice-replay ice-image
ice-owned: ck
	$(verify_owned_model)

ice-replay: ck
	$(verify_fit_replay)

ice-starts: ice-owned ice-replay ice-image

ice-image: ck
	@set -eu; $(SAID) work=$(scratch_dir); trap '$(leaves); rm -rf "$$work"' EXIT; \
	  word() { printf %s "$$1" | $(CANONICAL_WORDS); }; \
	  word '(trial.template "Read: " ".")' >"$$work/template"; word '"B"' >"$$work/other"; \
	  word '(trial.scene "room" "A" (list (trial.statement "A" "Both statements") (trial.statement "B" "Both statements")))' >"$$work/scene"; \
	  rc=0; ./ck text learning/pair.ck 3<"$$work/template" 4<"$$work/other" <"$$work/scene" >"$$work/out" || rc=$$?; test "$$rc" = 1; test "$$(cat "$$work/out")" = "fault $$(word trial.indistinguishable)"
	@name=/ck.ice.$$$$; export CK_SHARE_BYTES=67108864 CK_MEMORY_BYTES=268435456; trap '$(call fb,drop '$$name') 2>/dev/null; rm -f .ck-check.ice .ck-check.named' EXIT; \
	  ./ck text ice/freeze.ck lens/all.ck ice/ice.ck < ground/recursion.ck > .ck-check.ice && \
	  b=$$({ $(call joined,$$name); CK_SHARE=$$name ./ck text ice/named.ck $(MEMBER) lens/all.ck ice/ice.ck < .ck-check.ice > .ck-check.named; cat .ck-check.named; } | CK_SHARE=$$name ./ck run /dev/stdin $(MEMBER)); \
	  if [ "$$b" = "node $$(./ck text lens/to-print.ck < ground/recursion.ck)" ]; then echo "ice: frozen by a program in form, thawed by a member of a substrate, and named by its handle alone, $$(./ck text lens/to-print.ck < .ck-check.named), by a second member: the same node"; \
	  else echo "ice: named '$$(./ck text lens/to-print.ck < .ck-check.named)', which is '$$b'"; exit 1; fi
	@d=$(IMAGES) || exit 1; $(private_images) mkdir -p "$$d/images"; export CK_IMAGES="$$d/images" CK_NO_BOOT=1; I="$$CK_IMAGES/coherence-seed-images"; trap 'rm -rf "$$d"' EXIT; \
	  ( set -e; mkdir "$$d/writer"; CK_IMAGES=; $(call fixture_worker,$$d/writer); \
	    for v in 1 2 3 4 5 6 7 8 9; do stored "(bind #4096 {| $$v})" "$$d/bind.$$v" || exit 1; done ) || exit 1; \
	  bind() { cat "$$d/bind.$$1" > "$$d/start.ck"; }; \
	  printf '(#4096)' | $(NODES) > "$$d/program.ck"; \
	  ask() { ./ck run "$$d/program.ck" "$$d/start.ck" 2>&1; }; \
	  image() { ls "$$I"/*.image 2>/dev/null; }; missed() { CK_FB=/ck.miss.$$$$ ./ck run "$$d/program.ck" "$$d/start.ck" > "$$d/answer"; printf 'region("%s") saved("start-counts")\n' /ck.miss.$$$$ | ./ck text nums/ask.ck | cut -f8; $(call fb,drop /ck.miss.$$$$) > /dev/null; }; \
	  fail=0; is() { [ "$$1" = "$$2" ] || { echo "  $$3: '$$1', not '$$2'"; fail=1; }; }; \
	  bind 1; is "$$(ask)" 'node [#4 01]' 'built'; one=$$(image); [ -n "$$one" ] || { echo "  no image was saved"; exit 1; }; \
	  case "$$(uname -s)" in Darwin) uuid=$$(otool -l ck | awk '/LC_UUID/ {f=1} f && /uuid/ {print $$2; exit}' | tr -d - | tr A-F a-f);; \
	    *) uuid=$$(printf %.16s no-uuid-absent--- | ./ck text translation/hex-stdin.ck);; esac; \
	  is "$$(head -c 32 "$$one" | tail -c 16 | ./ck text translation/hex-stdin.ck)" "$$uuid" 'the identity an image is saved under'; \
	  cp "$$one" "$$d/first"; is "$$(ask)" 'node [#4 01]' 'entered'; cmp -s "$$one" "$$d/first" || { echo "  an entered image changed"; fail=1; }; \
	  rm -f "$$one"; is "$$(ask)" 'node [#4 01]' 'built again'; cmp -s "$$one" "$$d/first" || { echo "  two builds of one start differ"; fail=1; }; \
	  entries=$$(od -An -tu4 -j 12 -N 4 "$$one"); header=$$((88 + entries * 24)); \
	  digest=$$({ head -c "$$header" /dev/zero; tail -c "+$$((header + 1))" "$$one"; } | shasum -a 256 | cut -c1-32); \
	  is "$$(od -An -tx1 -j 48 -N 16 "$$one" | tr -d ' \n')" "$$digest" 'the digest of the bytes this save can supply to a layer'; \
	  damage() { at=$$(od -An -tu8 -j 104 -N 8 "$$1" | tr -d " "); byte=$$(od -An -tu1 -j "$$at" -N 1 "$$1" | tr -d " "); \
	    printf '%b' "$$(printf '\\%03o' "$$((byte ^ 1))")" | dd of="$$1" bs=1 seek="$$at" conv=notrunc 2>/dev/null; touch -r "$$2" "$$1"; }; \
	  damage "$$one" "$$d/first"; is "$$(missed)" 1 'a damaged region page, kept in the member as the miss not intact (1)'; is "$$(cat "$$d/answer")" 'node [#4 01]' 'a damaged region page'; \
	  cmp -s "$$one" "$$d/first" || { echo '  an image with a damaged page was not rebuilt'; fail=1; }; \
	  CK_READS="$$d/reads" ask > /dev/null; is "$$(grep -c '/start.ck$$' "$$d/reads")" 1 'the file an entered start stands on, among what it read'; cmp -s "$$one" "$$d/first" || { echo "  the image entered to read its files changed"; fail=1; }; \
	  is "$$(CK_MEMORY_BYTES=67108864 ask)" 'node [#4 01]' 'a smaller layout'; small=$$(image | grep -Fxv "$$one"); \
	  [ -f "$$small" ] && cmp -s "$$one" "$$d/first" || { echo "  distinct layouts did not keep separate images"; exit 1; }; \
	  cp "$$small" "$$d/small"; rm -f "$$small"; is "$$(CK_MEMORY_BYTES=67108864 ask)" 'node [#4 01]' 'rebuilt smaller layout'; \
	  cmp -s "$$small" "$$d/small" || { echo "  two builds of the smaller layout differ"; fail=1; }; \
	  before=$$(ls -i "$$I"); ask > /dev/null; (CK_MEMORY_BYTES=67108864 ask) > /dev/null; \
	  is "$$(ls -i "$$I")" "$$before" 'alternating layouts keep both images'; rm -f "$$small"; \
	  bind 2; is "$$(ask)" 'node [#4 02]' 'a start file changed'; \
	  cp -p "$$d/start.ck" "$$d/before"; bind 3; touch -r "$$d/before" "$$d/start.ck"; is "$$(ask)" 'node [#4 03]' 'changed with its size and times put back'; \
	  bind 1; ask > /dev/null; cp "$$one" "$$d/first"; \
	  printf '\377\377\377\377' | dd of="$$one" bs=1 seek=16 conv=notrunc 2>/dev/null; is "$$(ask)" 'node [#4 01]' 'another executable'; cmp -s "$$one" "$$d/first" || { echo "  the image of another executable was not replaced"; fail=1; }; \
	  printf '\000\000\000\000' | dd of="$$one" bs=1 seek=8 conv=notrunc 2>/dev/null; is "$$(ask)" 'node [#4 01]' 'another layout'; cmp -s "$$one" "$$d/first" || { echo "  the image of another layout was not replaced"; fail=1; }; \
	  cold=$$(CK_IMAGES= CK_MEMORY_BYTES=262144 ./ck run "$$d/program.ck" "$$d/start.ck" 2>&1); is "$$(CK_MEMORY_BYTES=262144 ./ck run "$$d/program.ck" "$$d/start.ck" 2>&1)" "$$cold" 'an allowance smaller than the image charges'; \
	  is "$$(CK_SHARE=/ck.stale.$$$$ ask)" 'node [#4 01]' 'another layout by the setting CK_SHARE'; \
	  shared=$$(image | grep -Fxv "$$one"); if [ -n "$$shared" ]; then rm -f "$$shared"; fi; \
	  dd if="$$d/first" of="$$one" bs=16384 count=2 2>/dev/null; is "$$(ask)" 'node [#4 01]' 'an image cut short'; cmp -s "$$one" "$$d/first" || { echo "  an image cut short was not replaced"; fail=1; }; \
	  rm -f "$$one"; dd if="$$d/first" of="$$one.ab12cd" bs=16384 count=2 2>/dev/null; is "$$(ask)" 'node [#4 01]' 'a builder killed mid-save'; cmp -s "$$one" "$$d/first" && [ -e "$$one.ab12cd" ] || { echo "  a young builder's file was taken for an image, or removed"; fail=1; }; \
	  rm -f "$$one"; touch -t 202001010000 "$$one.ab12cd"; is "$$(ask)" 'node [#4 01]' 'a builder killed long ago'; cmp -s "$$one" "$$d/first" && [ ! -e "$$one.ab12cd" ] || { echo "  an old builder's file was not removed"; fail=1; }; \
	  mkdir -p "$$d/saver/region" "$$d/saver/form" "$$d/saver/ice" "$$d/saver/images" && cp region/rest.ck region/save.ck region/index.ck region/places.ck "$$d/saver/region/" && cp form/nodes.ck form/print.ck "$$d/saver/form/" && cp ice/seed.ck "$$d/saver/ice/" && cp ck "$$d/saver/ck"; \
	  sv() { CK_IMAGES="$$d/saver/images" "$$d/saver/ck" run "$$d/program.ck" "$$d/start.ck" 2>&1; }; is "$$(sv)" 'node [#4 01]' 'a start beside its own saver'; saver=$$(ls -i "$$d/saver/images"/*/*.image 2>/dev/null); \
	  export CK_IMAGES="$$d/saver/lens"; ./ck text lens/to-words.ck lens/all.ck < region/save.ck | sed 's/^    shared-recipe {/    probe (seq (outside (note "during-save" yes)) (if (held "during-save") yes (fault "unseen"))) shared-recipe {/' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/saver.ck"; export CK_IMAGES="$$d/images" && cp "$$d/saver.ck" "$$d/saver/region/save.ck"; \
	  is "$$(sv)" 'node [#4 01]' 'a start after its saver changed'; [ -n "$$saver" ] && [ "$$(ls -i "$$d/saver/images"/*/*.image 2>/dev/null)" != "$$saver" ] || { echo "  an image was entered after the saver that wrote it changed"; fail=1; }; \
	  printf '(tuple (#4096) (if (held "during-save") yes no))' | CK_IMAGES="$$d/saver/lens" ./ck text lens/to-nodes.ck lens/all.ck > "$$d/probe.ck"; \
	  saved=$$(ls -i "$$d/saver/images"/*/*.image); is "$$(CK_IMAGES="$$d/saver/images" "$$d/saver/ck" run "$$d/probe.ck" "$$d/start.ck")" 'node (#16 [#4 01] #32)' 'an outside note in the saver stays out of the image'; is "$$(ls -i "$$d/saver/images"/*/*.image)" "$$saved" 'the image with the outside note was entered'; \
	  printf '(#39 (#80) (#71 #4096 (#36 [#4 05])))' | $(NODES) > "$$d/impure.ck"; ./ck run "$$d/program.ck" "$$d/impure.ck" > /dev/null; is "$$(ls "$$I" | wc -l | tr -d ' ')" 1 'a start that read the clock'; \
	  printf '(#100 (#35 [#3]) (#36 (#40 (#39 (#42 (#44 (#49 (#35 [#3 01]) (#65 ^1)))) [#4]) (#108 (#67 ^1 ^9) (#110 (#37 (#38) ^1 (#46 ^9 [#4 01])) [#4 08])))) (#100 ^9 (#37 ^1 (#94 [#4 d004] ^20) ^12) (#100 (#35 [#3 02]) (#37 ^1 (#94 [#4 d804] ^20) ^12) (#70 #89 (#70 #16 (#43 (#40 [#2 73] (#70 #94 (#70 #16 (#43 (#40 (#47 (#46 ^9 ^26) [#4 0040]) ^42)))))))))))' | $(NODES) > "$$d/top.ck"; ./ck run "$$d/top.ck" | sed 's/^node //' | $(NODES) > "$$d/stack.ck"; printf '(#90 [#2 73])' | $(NODES) > "$$d/held.ck"; one1=$$(./ck run "$$d/held.ck" "$$d/stack.ck"); \
	  is "$$(ls "$$I" | wc -l | tr -d ' ')" 1 'a start that read the stack'; [ "$$one1" != "$$(./ck run "$$d/held.ck" "$$d/stack.ck")" ] || { echo "  two starts read the same bytes of the stack: one was entered"; fail=1; }; \
	  if [ "$$(uname -m)" = arm64 ]; then printf '(#89 [#2 74] (#51 [#52 40e03bd5010080d2c0035fd6]))' | $(NODES) > "$$d/code.ck"; printf '(#90 [#2 74])' | $(NODES) > "$$d/counter.ck"; one1=$$(./ck run "$$d/counter.ck" "$$d/code.ck"); \
	    is "$$(ls "$$I" | wc -l | tr -d ' ')" 1 'a start that ran code'; [ "$$one1" != "$$(./ck run "$$d/counter.ck" "$$d/code.ck")" ] || { echo "  two starts read one count of the clock in code: one was entered"; fail=1; }; \
	    printf '(#89 [#2 74] (#51 (#69 #52 (#16 [#4 40] [#4 e000] [#4 3b] [#4 d500] [#4 01] [#4] [#4 8000] [#4 d200] [#4 c000] [#4 03] [#4 5f] [#4 d600]))))' | $(NODES) > "$$d/packed.ck"; one1=$$(./ck run "$$d/counter.ck" "$$d/packed.ck"); \
	    is "$$(ls "$$I" | wc -l | tr -d ' ')" 1 'a start that packed bytes it holds'; [ "$$one1" != "$$(./ck run "$$d/counter.ck" "$$d/packed.ck")" ] || { echo "  two starts read one count of the clock in code they packed: one was entered"; fail=1; }; \
	    printf '(seq (step (read (file "form/compile.aarch64.ck"))) (bind emit.word {| (choice 0xd53be040 0xd2800001 0xd65f03c0)}) (hold "t" (native (call (child (child (child (read (file "form/step.leaf.aarch64.ck")) 1) 1) 0)) 1)))' | env CK_IMAGES= ./ck text lens/to-nodes.ck lens/all.ck > "$$d/rebound.ck"; one1=$$(./ck run "$$d/counter.ck" "$$d/rebound.ck"); \
	    is "$$(ls "$$I" | wc -l | tr -d ' ')" 1 'a start that bound a name a writer calls'; [ "$$one1" != "$$(./ck run "$$d/counter.ck" "$$d/rebound.ck")" ] || { echo "  two starts read one count of the clock in code the stepper's row packed after the start bound emit.word: one was entered"; fail=1; }; \
	    printf '[#52 40e03bd5010080d2c0035fd6]' | $(NODES) > "$$d/leaf.ck"; \
	    printf '(seq (step (read (file "form/nodes.ck"))) (hold "t" (native (bin.read (file "%s")))))' "$$d/leaf.ck" | env CK_IMAGES= ./ck text lens/to-nodes.ck lens/all.ck > "$$d/reader.ck"; one1=$$(./ck run "$$d/counter.ck" "$$d/reader.ck"); \
	    is "$$(ls "$$I" | wc -l | tr -d ' ')" 1 'a start that read code through the Form reader'; [ "$$one1" != "$$(./ck run "$$d/counter.ck" "$$d/reader.ck")" ] || { echo "  two starts read one count of the clock in code the Form reader read: one was entered"; fail=1; }; \
	    printf '(seq\n  (step (read (file "form/compile.aarch64.ck")))\n  (bind #4096 {| ($$0 + 5)})\n  (let\n    $$0 #4096\n    $$1 (bound $$0)\n    $$2 (child $$1 1)\n    $$3 (emit.gather (tuple (emit.row $$0 $$2 (quote (list 0 1 2 3 4 5)) no (list) (list) no)) 0)\n    $$4 (emit.settle (emit.ungive (emit.settle $$3 8)) 8)\n    $$5 (seq (note emit.under yes) (let $$5 (form.row $$4 0) (seq (note emit.under no) $$5)))\n    $$6 (child $$5 0)\n    $$7 (tuple\n         (tuple (child $$6 0) 0xd53be053 0xd2800010 (child $$6 3))\n         (child $$5 1)\n         (child $$5 2)\n         (child $$5 3))\n    (seq (hold (form.rowc $$4 0) (tuple $$7)) (hold "t" (tuple (compile $$0) (#4096 1))))))' | env CK_IMAGES= ./ck text lens/to-nodes.ck lens/all.ck > "$$d/cell.ck"; one1=$$(./ck run "$$d/counter.ck" "$$d/cell.ck"); \
	    is "$$(ls "$$I" | wc -l | tr -d ' ')" 1 'a start that held a cell a writer reads'; [ "$$one1" != "$$(./ck run "$$d/counter.ck" "$$d/cell.ck")" ] || { echo "  two starts read one count of the clock in code compile wrote from the row the start held in form.rowc: one was entered"; fail=1; }; \
	    printf '(seq\n  (step (read (file "form/compile.aarch64.ck")))\n  (bind #4096 {| ($$0 + 5)})\n  (bind #4097 {| (hold (form.rowc $$0 $$1) (if $$4 (tuple $$4) (tuple)))})\n  (let\n    $$0 #4096\n    $$1 (bound $$0)\n    $$2 (child $$1 1)\n    $$3 (emit.gather (tuple (emit.row $$0 $$2 (quote (list 0 1 2 3 4 5)) no (list) (list) no)) 0)\n    $$4 (emit.settle (emit.ungive (emit.settle $$3 8)) 8)\n    $$5 (quote\n         (list (list 0xf94033b3 0xd53be053 0xd2800010 0xaa10075a) (list 0xb27f035a 0x17ffffec) 0 0))\n    (seq (#4097 $$4 0 no no $$5) (hold "t" (tuple (compile $$0) (#4096 1))))))' | env CK_IMAGES= ./ck text lens/to-nodes.ck lens/all.ck > "$$d/same.ck"; one1=$$(./ck run "$$d/counter.ck" "$$d/same.ck"); \
	    is "$$(ls "$$I" | wc -l | tr -d ' ')" 1 'a start that held a cell through a node the writer holds'; [ "$$one1" != "$$(./ck run "$$d/counter.ck" "$$d/same.ck")" ] || { echo "  two starts read one count of the clock in code compile wrote from a row held by the writer's own hold node in a recipe of the start: one was entered"; fail=1; }; \
	    printf '(#89 [#2 6d] (#51 (#81 (#76 (#79 [#2 666f726d2f737465702e6c6561662e616172636836342e636b]))) [#4 01]))' | $(NODES) > "$$d/made.ck"; printf '(#90 [#2 6d])' | $(NODES) > "$$d/m.ck"; \
	    is "$$(CK_IMAGES="$$d/made" ./ck run "$$d/m.ck" "$$d/made.ck")" 'node #0' 'a start that ran code a writer wrote'; made=$$(ls -i "$$d/made"/*/*.image 2>/dev/null); [ -n "$$made" ] || { echo "  a start that ran code a writer wrote was not saved"; fail=1; }; \
	    is "$$(CK_IMAGES="$$d/made" ./ck run "$$d/m.ck" "$$d/made.ck")" 'node #0' 'a start entered after code a writer wrote'; is "$$(ls -i "$$d/made"/*/*.image 2>/dev/null)" "$$made" 'the image of a start that ran code a writer wrote, entered'; fi; \
	  rm -f "$$one"; is "$$(./ck run "$$d/program.ck" "$$d/start.ck" "$$d/impure.ck" 2>&1)" 'node [#4 05]' 'a start whose last file read the clock'; \
	  is "$$(ls "$$I" | wc -l | tr -d ' ')" 1 'the part of a start before a file that read the clock'; cmp -s "$$one" "$$d/first" || { echo "  the part of a start at rest was not saved as that part alone is"; fail=1; }; \
	  saved=$$(ls -i "$$one"); is "$$(./ck run "$$d/program.ck" "$$d/start.ck" "$$d/impure.ck" 2>&1)" 'node [#4 05]' 'a start entered at its part at rest'; is "$$(ls -i "$$one")" "$$saved" 'the image of the part entered'; \
	  cat "$$d/bind.6" > "$$d/impure.ck"; is "$$(./ck run "$$d/program.ck" "$$d/start.ck" "$$d/impure.ck" 2>&1)" 'node [#4 06]' 'the rest of a start made pure'; \
	  is "$$(ls "$$I" | wc -l | tr -d ' ')" 2 'the whole start saved after its part was entered'; whole=$$(ls -i "$$I"); \
	  cat "$$d/bind.7" > "$$d/start.ck"; is "$$(./ck run "$$d/program.ck" "$$d/start.ck" "$$d/impure.ck" 2>&1)" 'node [#4 06]' 'the first file of a whole start changed'; \
	  is "$$(./ck run "$$d/program.ck" "$$d/start.ck" "$$d/impure.ck" 2>&1)" 'node [#4 06]' 'the whole start entered'; [ "$$(ls -i "$$I")" != "$$whole" ] || { echo "  a whole start saved from an entered part does not check that part's files"; fail=1; }; \
	  rm -f "$$I"/*.image; printf '(#89 [#2 76] (#45 (#39 (#115 #5 [#4 80f0fa02]) [#2 626967]) (#36 [#2 736d616c6c])))' | $(NODES) > "$$d/big.ck"; printf '(#90 [#2 76])' | $(NODES) > "$$d/v.ck"; \
	  is "$$(CK_MEMORY_BYTES=41943040 ./ck run "$$d/v.ck" "$$d/big.ck")" 'node [#2 736d616c6c]' 'a start that caught full at 40 MiB'; is "$$(ls "$$I" | wc -l | tr -d ' ')" 0 'a start that met the end of its allowance'; \
	  is "$$(CK_MEMORY_BYTES=62914560 ./ck run "$$d/v.ck" "$$d/big.ck")" "$$(CK_IMAGES= CK_MEMORY_BYTES=62914560 ./ck run "$$d/v.ck" "$$d/big.ck")" 'the same start at 60 MiB, as a cold start answers there'; is "$$(CK_MEMORY_BYTES=41943040 ./ck run "$$d/v.ck" "$$d/big.ck")" 'node [#2 736d616c6c]' 'its image offered at 40 MiB'; \
	  if [ "$$(uname -m)" = arm64 ]; then rm -f "$$I"/*.image; printf '(#89 [#2 64] (#45 (#51 [#52 fd7bbfa9ffffff97]) (#36 (#35 [#3]))))' | $(NODES) > "$$d/deep.ck"; printf '(#90 [#2 64])' | $(NODES) > "$$d/d.ck"; \
	    is "$$(./ck run "$$d/d.ck" "$$d/deep.ck")" 'node [#2 6372617368]' 'a start that caught code falling off the stack'; is "$$(ls "$$I" | wc -l | tr -d ' ')" 0 'a start that met the depth of its stack'; fi; \
	  rm -f "$$I"/*.image; cap=67108864; for k in 1 2 3; do cat "$$d/bind.$$k" > "$$d/e$$k.ck"; CK_IMAGES_BYTES=$$cap ./ck run "$$d/program.ck" "$$d/e$$k.ck" > /dev/null; [ $$k != 1 ] || cap=$$(($$(cat "$$I"/*.image | wc -c) * 3 / 2)); done; \
	  last=$$(ls -t "$$I"/*.image | head -1); kept=$$(ls -i "$$last"); is "$$(cat "$$I"/*.image | wc -c | awk -v c=$$cap '{print ($$1 <= c)}')" 1 'a directory of images over its cap after a save'; \
	  is "$$(CK_IMAGES_BYTES=$$cap ./ck run "$$d/program.ck" "$$d/e3.ck")" 'node [#4 03]' 'the start whose image was saved last'; is "$$(ls -i "$$last")" "$$kept" 'the image saved last, kept and entered'; \
	  cat "$$d/bind.6" > "$$d/e6.ck"; for k in 1 2; do ./ck run "$$d/program.ck" "$$d/e$$k.ck" > /dev/null; eval "i$$k=\"\$$(ls -t \"\$$I\"/*.image | head -1)\""; done; touch -t 202001010000 "$$I"/*.image; touch -t 202001010001 "$$d/used"; \
	  is "$$(./ck run "$$d/program.ck" "$$d/e1.ck")" 'node [#4 01]' 'the start saved first, entered after both were saved'; is "$$(find "$$i1" -newer "$$d/used")" "$$i1" 'its image, its last use moved by the entry'; \
	  cat "$$i2" > /dev/null; CK_IMAGES_BYTES=$$(($$(cat "$$i1" "$$i2" | wc -c) + 16384)) ./ck run "$$d/program.ck" "$$d/e6.ck" > /dev/null; \
	  is "$$([ -e "$$i1" ] && echo kept)$$([ -e "$$i2" ] || echo ' gone')" 'kept gone' 'over its cap, the image entered last kept and the one used longest ago gone'; \
	  s="$$d/shared"; mkdir -p "$$s/sub.image"; dd if=/dev/zero of="$$s/Pharo.image" bs=16384 count=128 2>/dev/null; printf 'tiny!' > "$$s/tiny.image"; printf 'notes' > "$$s/notes.txt"; ln -s "$$s/notes.txt" "$$s/link.image"; \
	  mkdir -p "$$s/coherence-seed-images"; printf 'not an image' > "$$s/coherence-seed-images/0123456789abcdef0123456789abcdef.image"; ln -s "$$s/notes.txt" "$$s/coherence-seed-images/fedcba9876543210fedcba9876543210.image"; \
	  for k in 4 5; do cat "$$d/bind.$$k" > "$$d/e$$k.ck"; CK_IMAGES="$$s" CK_IMAGES_BYTES=1 ./ck run "$$d/program.ck" "$$d/e$$k.ck" > /dev/null; done; \
	  for f in Pharo.image tiny.image notes.txt link.image sub.image coherence-seed-images/0123456789abcdef0123456789abcdef.image coherence-seed-images/fedcba9876543210fedcba9876543210.image; do [ -e "$$s/$$f" ] || [ -L "$$s/$$f" ] || { echo "  eviction removed $$f, which is not its image"; fail=1; }; done; \
	  [ "$$(cat "$$s/notes.txt")" = notes ] && [ "$$(ls "$$s/coherence-seed-images" | wc -l | tr -d ' ')" = 3 ] || { echo "  eviction under a shared folder: $$(ls "$$s/coherence-seed-images" | tr '\n' ' ')"; fail=1; }; \
	  mkdir -m 777 "$$d/open" "$$d/open/coherence-seed-images"; chmod 777 "$$d/open/coherence-seed-images"; is "$$(CK_IMAGES="$$d/open" ask)" "$$(CK_IMAGES= ask)" 'a folder others may write'; is "$$(ls "$$d/open/coherence-seed-images" | wc -l | tr -d ' ')" 0 'images kept in a folder others may write'; \
	  mkdir -m 777 "$$d/pub"; chmod 777 "$$d/pub"; is "$$(CK_IMAGES="$$d/pub" ask)" "$$(CK_IMAGES= ask)" 'a folder of images under one others may write'; is "$$(ls -A "$$d/pub" | wc -l | tr -d ' ')" 0 'images kept under a folder others may write'; \
	  printf '(#70 #16 (#43 (#40 (#79 [#2 636b3a6b6570742f6b] [#2 78] #117) (#79 ^4))))' | $(NODES) > "$$d/kept.ck"; kept() { mkdir -p -m 700 "$$d/$$1/d"; env -u CK_NO_BOOT CK_IMAGES="$$d/$$1" CK_DIGESTS="$$d/$$1/d" ./ck run "$$d/kept.ck" 2>&1; }; is "$$(kept ko)" 'node (#16 #33 [#1 78])' 'code kept and read back in the folder region/rest.ck made beside the digests'; \
	  mkdir -p -m 700 "$$d/kw/d-code" "$$d/kl/real"; chmod 777 "$$d/kw/d-code"; ln -s "$$d/kl/real" "$$d/kl/d-code"; test -L "$$d/kl/d-code" || exit 1; is "$$(kept kw)$$(ls -A "$$d/kw/d-code")" 'node (#16)' 'code kept in a folder others may write'; is "$$(kept kl)$$(ls -A "$$d/kl/real")" 'node (#16)' 'code kept through a link'; \
	  shared=$$(ls -R /Library/Caches/coherence-seed 2>/dev/null | wc -l); is "$$(env -u CK_IMAGES HOME= ./ck run "$$d/program.ck" "$$d/start.ck")" "$$(CK_IMAGES= ask)" 'a start with no HOME'; is "$$(ls -R /Library/Caches/coherence-seed 2>/dev/null | wc -l)" "$$shared" 'images kept without a HOME'; \
	  mkdir -m 700 "$$d/fresh"; for k in first second; do is "$$(env -u CK_IMAGES -u CK_DIGESTS -u CK_CODE -u XDG_CACHE_HOME HOME="$$d/fresh" ./ck run "$$d/program.ck" "$$d/start.ck")" "$$(CK_IMAGES= ask)" "a start in a home without a cache folder, the $$k"; done; is "$$(find "$$d/fresh" -name '*.image' | wc -l | tr -d ' ')" 1 'images kept in a home that had no cache folder'; \
	  printf '(#89 #103 (#34 (#89 [#2 61] [#4 01])))' | $(NODES) > "$$d/a.ck"; printf '(#89 #103 (#34 (#89 [#2 62] [#4 02])))' | $(NODES) > "$$d/b.ck"; printf '(#70 #16 (#43 (#40 (#90 [#2 61]) (#90 [#2 62]))))' | $(NODES) > "$$d/ab.ck"; \
	  is "$$(./ck run "$$d/ab.ck" "$$d/a.ck" "$$d/b.ck")" 'node (#16 [#4 01] [#4 02])' 'two files each leaving what runs after'; is "$$(./ck run "$$d/ab.ck" "$$d/a.ck" "$$d/b.ck")" 'node (#16 [#4 01] [#4 02])' 'the same start entered'; \
	  words() { printf %s "$$1" | ./ck text lens/to-nodes.ck lens/all.ck; }; words '(first (choice (seq (all (range 0 200000)) (fail)) yes))' > "$$d/give.ck"; words "(first (choice (fail) yes))" > "$$d/none.ck"; \
	  words '(let big (pack bytes (all (let i (range 0 1500000) 7))) small (pack bytes (all (let i (range 0 120) 9))) wrote (all (let k (range 0 30) name (pack text (all (choice (byte "ck:kept/e" (range 0 9)) (48 + (k / 10)) (48 + (k % 10))))) (tuple (file (pack text (all (choice (byte name (range 0 (count name))) (byte "-code" (range 0 5))))) big store) (file (pack text (all (choice (byte name (range 0 (count name))) (byte "-lens" (range 0 5))))) small store)))) (count wrote))' > "$$d/pairs.ck"; mkdir -p -m 700 "$$d/held/d"; env -u CK_NO_BOOT CK_IMAGES="$$d/held" CK_DIGESTS="$$d/held/d" ./ck run "$$d/pairs.ck" > /dev/null; \
	  halves() { ls "$$d/held/d-code" | sed -n "s/$$1\$$//p"; }; is "$$(halves -code)" "$$(halves -lens)" 'kept code over its cap: every entry left has both its halves'; [ -n "$$(halves -code)" ] && [ ! -e "$$d/held/d-code/e00-lens" ] || { echo "  kept code over its cap: the entry written first was not taken away, or all were"; fail=1; }; \
	  words '(seq (step (read (file "region/places.ck"))) (let p (fb.area-at) c (p + ((fb.children-area) * (fb.area-record))) k {a | (load (fb.head-area) ((p + (a * (fb.area-record))) + (fb.area-peak)) 8)} (tuple (load (fb.head-area) (p + (fb.area-peak)) 8) (load (fb.head-area) (c + (fb.area-peak)) 8) (call k (fb.by-content-area)) (call k (fb.trail-area)))))' > "$$d/peaks.ck"; \
	  for k in run entered; do is "$$(./ck run "$$d/peaks.ck" "$$d/give.ck")" "$$(./ck run "$$d/peaks.ck" "$$d/none.ck")" "the pages a start's nodes, children, working index and trail are charged for, $$k, after it gave back what it made"; done; \
	  packs=/ck.packs.$$$$; env -u CK_NO_BOOT CK_IMAGES= CK_FB=$$packs ./ck run "$$d/none.ck" data/all.ck sqlite/all.ck network/server.ck network/port.ck > /dev/null; \
	  is "$$(printf 'region("%s") saved("start-counts")\n' $$packs | ./ck text nums/ask.ck | cut -f2)" 0 'what loading the packages for typed queries, SQLite and the network takes from the host, where a start that takes anything is not kept'; $(call fb,drop $$packs) > /dev/null; \
	  rm -f "$$I"/*.image; for c in one two; do mkdir -p "$$d/$$c/region" "$$d/$$c/form" "$$d/$$c/ice"; cp ck "$$d/$$c/"; cp region/rest.ck region/save.ck region/index.ck region/places.ck "$$d/$$c/region/"; cp form/nodes.ck form/print.ck "$$d/$$c/form/"; cp ice/seed.ck "$$d/$$c/ice/"; \
	    cp "$$d/program.ck" "$$d/$$c/"; cat "$$d/bind.1" > "$$d/$$c/start.ck"; done; \
	  inside() { (cd "$$d/$$1" && ./ck run program.ck start.ck 2>&1); }; inodes() { ls -i "$$I" | awk '/\.image$$/ {print $$1, $$2}'; }; witnesses() { ls -i "$$I" | awk '/\.seen$$/ {print $$1, $$2}'; }; \
	  is "$$(inside one)" 'node [#4 01]' 'a start in one checkout'; first=$$(inodes); \
	  is "$$(inside two)" 'node [#4 01]' 'the same start in a second checkout'; is "$$(inodes)" "$$first" 'the image of the first checkout, entered by the second and not made again'; seen=$$(witnesses); is "$$(printf '%s\n' "$$seen" | grep -c '\.seen$$')" 1 'the witness the second checkout keeps of its files'; touch -t 202001010000 "$$I"/*; touch -t 202001010001 "$$d/then"; \
	  is "$$(inside two)" 'node [#4 01]' 'the second checkout, entered by its witness'; is "$$(witnesses)" "$$seen" 'the witness, kept as it was'; \
	  is "$$(find "$$I" -newer "$$d/then" \( -name '*.seen' -o -name "$${first#* }" \) | wc -l | tr -d ' ')" 2 'the image and the witness an entry used, their last use moved'; \
	  orphan="$$I/$$(printf '%064d.%032d.seen' 0 0)"; foreign="$$I/$$(printf '%064d.%032d.seen' 0 1)"; \
	  live="$$I/$${first#* }"; live="$${live%.image}.$$(printf %032d 2).seen"; cp "$$I/$${seen#* }" "$$live"; \
	  cp "$$live" "$$orphan"; printf 'unrelated' > "$$foreign"; touch -t 202001010000 "$$orphan" "$$foreign" "$$live"; \
	  cat "$$d/bind.2" > "$$d/two/start.ck"; is "$$(inside two)" 'node [#4 02]' 'a start file of the second checkout changed, at its size'; \
	  [ ! -e "$$orphan" ] && [ -f "$$live" ] && [ "$$(cat "$$foreign")" = unrelated ] || { echo "  saving a start did not distinguish orphan, live and unrelated witnesses"; exit 1; }; rm -f "$$foreign" "$$live"; \
	  is "$$(inodes | wc -l | tr -d ' ')" 2 'the images of two checkouts that differ'; is "$$(inodes | grep -cxF "$$first")" 1 'the image of the first checkout, kept'; second=$$(inodes | grep -vxF "$$first"); \
	  is "$$(inside one)" 'node [#4 01]' 'the first checkout after the second changed'; is "$$(inside two)" 'node [#4 02]' 'the second checkout entered again'; is "$$(inodes | sort)" "$$(printf '%s\n%s' "$$first" "$$second" | sort)" 'the two images, each entered'; \
	  cat "$$d/bind.3" > "$$d/one/start.ck"; is "$$(inside one)" 'node [#4 03]' 'a start file of the first checkout changed'; \
	  is "$$(inodes | grep -cxF "$$first")" 0 'the image a checkout made, once its own file no longer holds'; is "$$(inodes | grep -cxF "$$second")" 1 'the image of the other checkout, kept'; is "$$(inodes | wc -l | tr -d ' ')" 2 'the images after the first checkout changed'; \
	  cat "$$d/bind.5" > "$$d/two/start.ck"; cat "$$d/bind.4" > "$$d/one/start.ck"; is "$$(inside one)" 'node [#4 04]' 'the first checkout changed again, the second moved on'; \
	  is "$$(inodes | grep -cxF "$$second")" 0 'the image whose maker no longer holds it, replaced by a new one under its start name'; is "$$(inodes | wc -l | tr -d ' ')" 1 'the images after a replacement'; \
	  is "$$(inside two)" 'node [#4 05]' 'the second checkout at its new content'; \
	  rm -f "$$I"/*.image "$$I"/*.seen; is "$$(inside two)" 'node [#4 05]' 'new image by the second checkout'; first=$$(inodes); \
	  cat "$$d/bind.5" > "$$d/one/start.ck"; is "$$(inside one)" 'node [#4 05]' 'one borrows the second image'; seen=$$(witnesses); \
	  is "$$(printf '%s\n' "$$seen" | grep -c '\.seen$$')" 1 'one holds a witness'; \
	  cat "$$d/bind.6" > "$$d/two/start.ck"; is "$$(inside two)" 'node [#4 06]' 'the maker moved while a witness still uses the image'; \
	  is "$$(inodes | grep -cxF "$$first")" 1 'a witness keeps its image when the maker moves'; is "$$(inside one)" 'node [#4 05]' 'the witness after its maker moved'; \
	  is "$$(inodes | grep -cxF "$$first")" 1 'the witness entered the same image'; is "$$(witnesses)" "$$seen" 'the matching witness kept its identity'; \
	  b="$$d/boot"; B="$$d/booted"; mkdir -p "$$b/region" "$$b/form" "$$b/ice" "$$B"; cp ck "$$b/"; cp region/rest.ck region/save.ck region/index.ck region/places.ck "$$b/region/"; cp form/nodes.ck form/print.ck "$$b/form/"; cp ice/seed.ck "$$b/ice/"; \
	    v=6; for f in stage.aarch64 passes.aarch64 walk digest; do cat "$$d/bind.$$v" > "$$b/form/$$f.ck"; v=$$((v + 1)); done; \
	  booted() { CK_IMAGES="$$B" env -u CK_NO_BOOT "$$b/ck" run "$$d/program.ck" 2>&1; }; kept() { ls -i "$$B/coherence-seed-images" | awk '/\.image$$/ {print $$1, $$2}'; }; \
	  is "$$(booted)" 'node [#4 09]' 'the bootstrap offered the stage with no image of it'; is "$$(kept | wc -l | tr -d ' ')" 1 'the start without the stage, saved alone'; \
	  is "$$(CK_IMAGES="$$B" "$$b/ck" run "$$d/program.ck" "$$b/form/stage.aarch64.ck" "$$b/form/passes.aarch64.ck")" 'node [#4 07]' 'the stage and its passes alone'; stage=$$(ls -t "$$B/coherence-seed-images"/*.image | head -1); \
	  is "$$(booted)" 'node [#4 09]' 'the bootstrap with an image of the stage'; is "$$(kept | wc -l | tr -d ' ')" 3 'the start through the stage, saved'; staged=$$(kept); whole=$$(ls -t "$$B/coherence-seed-images"/*.image | head -1); \
	  is "$$(booted)" 'node [#4 09]' 'the bootstrap through the stage again'; is "$$(kept)" "$$staged" 'the start through the stage, entered'; \
	  is "$$(LC_ALL=C grep -ac "$$(basename "$$stage")" "$$whole")" 1 'the start through the stage, saved over the image of the stage'; \
	  cp -p "$$stage" "$$d/base"; cp -p "$$whole" "$$d/first-layer"; damage "$$stage" "$$d/base"; \
	  observe() { CK_IMAGES="$$B" CK_FB=/ck.layer.$$$$ env -u CK_NO_BOOT "$$b/ck" run "$$d/program.ck" >"$$d/answer"; \
	    printf 'region("%s") saved("start-counts")\n' /ck.layer.$$$$ | ./ck text nums/ask.ck | cut -f1,8 | tr "\t" " "; $(call fb,drop /ck.layer.$$$$) >/dev/null; }; \
	  is "$$(observe)" '2 1' 'a layer with a damaged base page falls back to the two-file start, its miss not intact (1)'; is "$$(cat "$$d/answer")" 'node [#4 09]' 'after a base page changed'; \
	  cp -p "$$d/base" "$$stage"; printf 'other base pages' | dd of="$$stage" bs=1 seek=48 conv=notrunc 2>/dev/null; \
	  is "$$(observe)" '2 1' 'a layer whose base stamp changed falls back, its last miss the stage image itself, whose stamp is its digest, not intact (1)'; cp -p "$$d/base" "$$stage"; \
	  is "$$(observe)" '4 0' 'the layer enters over an identical base, and misses nothing'; cmp -s "$$d/first-layer" "$$whole" || { echo '  the identical base lost its layer'; fail=1; }; \
	  rm -f "$$whole"; is "$$(CK_IMAGES_BYTES=1 booted)" 'node [#4 09]' 'the start through the stage, saved over a cap of one byte'; \
	  [ -e "$$stage" ] || { echo "  eviction removed the image another image is saved over"; fail=1; }; is "$$(kept | wc -l | tr -d ' ')" 2 'over a cap of one byte, the image saved and the image it is saved over'; staged=$$(kept); \
	  is "$$(booted)" 'node [#4 09]' 'the start entered through the image it is saved over'; is "$$(kept)" "$$staged" 'the image saved over the stage, entered'; \
	  rm -f "$$stage"; is "$$(booted)" 'node [#4 09]' 'the start whose image is saved over one now gone'; \
	  m="$$d/many"; mkdir -p "$$m/files" "$$m/images"; w='(seq'; for i in $$(seq 1 80); do echo $$i > "$$m/files/$$i"; w="$$w (need (file \"$$m/files/$$i\"))"; done; \
	  printf '%s (bind #4096 {| 7}))' "$$w" | ./ck text lens/to-nodes.ck lens/all.ck > "$$m/start.ck"; \
	  many() { CK_IMAGES="$$m/images" ./ck run "$$d/program.ck" "$$m/start.ck" 2>&1; }; \
	  is "$$(many)" 'node [#4 07]' 'a start that read 80 files'; is "$$(ls "$$m/images"/*/*.image 2>/dev/null | wc -l | tr -d ' ')" 1 'images saved of a start that read 80 files'; \
	  cp "$$m/images"/*/*.image "$$m/first" 2>/dev/null || true; is "$$(many)" 'node [#4 07]' 'a start that read 80 files, entered'; \
	  cmp -s "$$m/images"/*/*.image "$$m/first" || { echo "  the image of a start that read 80 files was not entered as it was"; fail=1; }; \
	  printf '(seq (step (read (file "form/compile.aarch64.ck"))) (form.env-put 5 7 9))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/plant.ck"; \
	  printf '(seq (step (read (file "region/layout.ck"))) (load (fb.number-of "foreign-cells") ((handle (form.scope 5 7)) * 4) 4))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/marked.ck"; \
	  is "$$(./ck run "$$d/marked.ck" "$$d/plant.ck" 2>&1)" 'node [#4 01]' 'the cell a recipe of a writer wrote, called by a start no writer took, marked'; \
	  o="$$d/odd"; mkdir -p "$$o/form"; cp form/print.ck "$$o/form/doors.ck"; \
	  printf '(seq (step (read (file "form/doors.ck"))) (step (read (file "form/doors.ck"))) 7)' | ./ck text lens/to-nodes.ck lens/all.ck > "$$o/start.ck"; \
	  is "$$(CK_IMAGES= ./ck run "$$o/start.ck" 2>&1)" 'node [#4 07]' 'a start that read the file the seed vouches for, said nothing'; \
	  is "$$(cd "$$o" && CK_IMAGES= "$(CURDIR)/ck" run start.ck 2>&1 >/dev/null)" 'ck: form/doors.ck is not the file the seed vouches for: its rows run untrusted and slower until make header writes the seed for it' 'a start that read other bytes by the name of a file the seed vouches for, said once'; \
	  f="$$d/faults"; mkdir -m 700 "$$f" "$$f/images" "$$f/digests" "$$f/code"; region=/ck.faults.$$$$; \
	  printf '%s' '(seq (note "walked.rule" (tuple 4000 40 15000000 40000000 {packed estimate handoffs saved | (fault (tuple "planted" 1))})) (layer (bind #4096 {n acc | (if (n < 1) acc (call (self) (n - 1) (acc + (n % 7))))})))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$f/start.ck"; \
	  printf '(#4096 600000 0)' | ./ck text lens/to-nodes.ck lens/all.ck > "$$f/program.ck"; want=$$(CK_NO_BOOT=1 CK_IMAGES= ./ck run "$$f/program.ck" "$$f/start.ck"); faulted=0; \
	  for i in 1 2 3 4; do is "$$(CK_FB=$$region CK_IMAGES="$$f/images" CK_DIGESTS="$$f/digests" CK_CODE="$$f/code" ./ck run "$$f/program.ck" "$$f/start.ck" 2>> "$$f/said")" "$$want" 'a start whose rule for choosing faults'; \
	    faulted=$$((faulted + $$(printf 'region("%s") member .faulted\n' $$region | env -u CK_IMAGES ./ck text nums/ask.ck))); done; $(call fb,drop $$region) > /dev/null; \
	  [ "$$faulted" -gt 0 ] || { echo "  no start counts a rule for choosing that ends in a fault"; fail=1; }; is "$$(sort -u "$$f/said")" 'ck: the rule that chooses for a start ended in a fault: planted' 'what a start says whose rule for choosing faults'; \
	  [ $$fail = 0 ] && echo "stale: every case answered as a cold start, and no image it must not enter was entered; a start that ran code one of our writers wrote from nodes was saved and entered, and one that ran code given as bytes, read through the Form reader, packed from bytes it holds or packed by a writer's row after the start bound a name that row calls or held a cell that row reads, also through a node of the writer's own in a recipe of the start, was not; a start saved at another allowance saved the same pages, and the executable built for x86-64, where it runs, answered the same cold start and content-identity vectors; a start entered the image of its part at rest and ran the rest; a directory over its cap after a save was under it, the image just saved kept, and nothing not its own touched; code was kept and read back in the folder region/rest.ck made beside the digests, and not in one others may write or one reached through a link; a second checkout at the same content entered the first one's image, a file changed in one made that one's image apart while the other's was kept, and a checkout's own image went once its file no longer held; an entry moved the last use of the image and the witness it used, eviction took the image used longest ago, and a new image under a start name replaced the one whose maker no longer held it; a change of the saver alone set apart the images it wrote; the bootstrap's start went without the stage and its passes until an image of them was kept, then through them, saved as the pages that differ from the stage's image and entered through it, which eviction kept while that image needed it, and started again when it was gone; a start that gave back what it made was charged, run and entered, as one that made nothing; and an entered start named the files it stands on among what it read (CK_READS); a start that read 80 files was saved and entered; a cell a writer's recipe wrote, called by a start no writer took, is marked; a start that read other bytes by the name of a file the seed vouches for said so once on stderr, naming the file, and one that read the file it vouches for said nothing; while the stage, the passes and the seed's entry points stay their writers' own"; \
	  [ $$fail = 0 ]

ice-area: ck
	$(call area_whole,1074790401,1610612736,5947995f6f02933a3d962be627d98f1ea65368c138445bee88d8a813975a8af8)

# A file past the 4 GiB the store's leaf bytes reserved until layout version 49, read whole in a process alone: deep, for the
# 4 GiB it takes for about 20 s of a core. Then the store a program begins with when its start was due and compiled in that
# run, against the one it begins with entered. It keeps its images in a folder of its own, since a stage image kept by any run
# in a shared folder is entered by every start there, and a start through the stage takes another cost for saving, so it is due
# at other runs. A start of its own (a note lowers the heat that leans a recipe, so what is
# compiled is code no image holds), a ledger of its own, a run that walks the lens enough to make the start due. Deep for the
# 9 s of a core its fresh ledger and compiling take.
store-past-reservation: ck
	$(call area_whole,4296015873,5368709120,b13779127f2616c37c9dc6f7121f65a7fe96ccaf10e666369415ab821912f010)
	@case "$$(uname -m)" in arm64|aarch64) ;; *) echo "store begun: the walked rule is code for AArch64, and this host is another: not run"; exit 0;; esac; \
	  set -eu; d=$(scratch_dir); trap 'rm -rf "$$d"' EXIT; mkdir -m 700 "$$d/d" "$$d/i"; export CK_IMAGES="$$d/i"; words() { printf %s "$$1" | ./ck text lens/to-nodes.ck lens/all.ck; }; \
	  words "(seq (note \"walked.lean-heat\" 1) (note \"store-begun.folder\" \"$$d\"))" > "$$d/lean.ck"; \
	  words '(seq (step (read (file "region/all.ck"))) (count (all (let k (range 0 30000) (lens.show (tuple k "a" (tuple k k)))))))' > "$$d/heat.ck"; \
	  words '(seq (step (read (file "region/all.ck"))) (let sz {name | (fb.get "area" "n" (fb.area (fb.named (fb.areas) name)))} mem ((fb.area (count (fb.areas))) + (fb.size "doors")) sizes (all (call sz (choice "nodes" "leaf-bytes" "children" "by-content" "by-id" "bindings" "cells" "ids"))) (tuple ((fb.get "member" "chosen" mem) = 1) sizes)))' > "$$d/begun.ck"; \
	  r() { CK_DIGESTS="$$d/d" ./ck run "$$1" "$$d/lean.ck" 2>&1; }; r "$$d/begun.ck" > /dev/null; r "$$d/begun.ck" > /dev/null; \
	  entered=$$(r "$$d/begun.ck"); r "$$d/heat.ck" > /dev/null; due=$$(r "$$d/begun.ck"); \
	  case "$$entered/$$due" in 'node (#16 #32 '*'/node (#16 #33 '*) ;; *) echo "store begun: the entered run chose, or the due one did not ($$entered; $$due)"; exit 1;; esac; \
	  [ "$${due#node (#16 #33 }" = "$${entered#node (#16 #32 }" ] || { echo "store begun: a start that was due and compiled code no image holds left its program another store than an entered start's (entered $$entered; due $$due)"; exit 1; }; \
	  echo "store begun: a start that was due, chose and compiled code no image can hold was put back as it was before the choice, and its program began with the nodes, leaf bytes, children, working indexes, bindings, cells and ids an entered start's program begins with"

# profile-clock leaves a fault armed in walked.during. Its answer and the final trim must run outside the program.
PROFILE_WANT := node (\#85 [\#4])
STORE_BOUNDED_WANT := node (\#16 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33 \#33)
# Optional differential run. The ordinary native gate also checks the NUMS judgments offline.
ANTT ?= antt
LEAN ?= lean
LEAN_EXPORT ?= lean-export-events
LEAN_OBSERVER ?= lean-observe
LEAN_SUITE_REV := 819816b2e0a3bf405af45ae5c7af2491d8f5bee6
.PHONY: compare-kernels
compare-kernels: ck
	@set -eu; $(SAID) work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
	  export CK_NO_BOOT=1 CK_IMAGES=; tab=$$(printf '\t'); \
	  ./ck text ground/kernel-cases.ck >"$$work/rows" || { cat "$$work/rows"; exit 1; }; \
	  "$(LEAN)" --version; ant=0; lean=0; atotal=0; ltotal=0; pending=; group=; trials=0; \
	  while IFS="$$tab" read -r lang name expected type term; do \
	    case "$$lang" in BaseA) echo "$$name" >>"$$work/base"; continue;; BaseL) printf '%s\n' "$$name" >>"$$work/Cases.lean"; continue;; AnTT|Lean) ;; *) exit 1;; esac; \
	    case "$$expected" in \
	      yes|unsupported) test -z "$$pending"; pending="$$lang/$$name"; group=$$pending; \
	        if [ "$$lang" = AnTT ]; then atotal=$$((atotal+1)); else ltotal=$$((ltotal+1)); fi; \
	        if [ "$$expected" = unsupported ]; then echo "$$pending unsupported"; pending=; continue; fi;; \
	      more-yes) test -z "$$pending"; test "$$group" = "$$lang/$$name"; pending=$$group;; \
	      no|more-no) test "$$pending" = "$$lang/$$name"; pending=;; *) exit 1;; esac; \
	    trials=$$((trials+1)); case "$$expected" in more-*) expected=$${expected#more-};; \
	      no) if [ "$$lang" = AnTT ]; then ant=$$((ant+1)); else lean=$$((lean+1)); fi;; esac; \
	    if [ "$$lang" = Lean ]; then \
	      printf '#eval verdict %s %s\n' "$$type" "$$term" >>"$$work/Cases.lean"; \
	      printf '%s\t%s\n' "$$name" "$$expected" >>"$$work/expected"; continue; fi; \
	    { cat "$$work/base"; printf '\ntrial : %s\ntrial = %s\n' "$$type" "$$term"; } >"$$work/trial.core.antt"; \
	    rc=0; "$(ANTT)" check --no-cache "$$work/trial.core.antt" >"$$work/answer" 2>&1 || rc=$$?; \
	    case "$$expected/$$rc/$$(tail -1 "$$work/answer")" in \
	      yes/0/*': ok, 1 definition(s),'*) ;; \
	      no/1/'rejected [TypeMismatch]'|no/1/'rejected [BoundaryMismatch]'|no/1/'rejected [IndexMismatch]'|no/1/'rejected [ExpectedType]'|no/1/'rejected [ExpectedFunction]'|no/1/'rejected [ExpectedPath]'|no/1/'rejected [ExpectedDataType]') ;; \
	      *) echo "AnTT/$$name expected $$expected"; cat "$$work/trial.core.antt" "$$work/answer"; exit 1;; esac; \
	  done <"$$work/rows"; test -z "$$pending"; \
	  "$(LEAN)" "$$work/Cases.lean" >"$$work/actual" || { cat "$$work/actual"; exit 1; }; \
	  exec 3<"$$work/actual"; while IFS="$$tab" read -r name expected; do \
	    IFS= read -r got <&3 || { echo "Lean/$$name missing answer"; exit 1; }; \
	    case "$$expected/$$got" in yes/'"yes"') ;; \
	      no/'"mismatch"'|no/'"let"'|no/'"app"'|no/'"incorrect number of universe levels parameters for '*|no/'"invalid reference to undefined universe level parameter '*) ;; \
	      *) echo "Lean/$$name expected $$expected, got $$got"; exit 1;; esac; \
	  done <"$$work/expected"; if read -r extra <&3; then echo "extra Lean output $$extra"; exit 1; fi; \
	  echo "$$trials judgments agree across AnTT $$ant/$$atotal and Lean $$lean/$$ltotal paired features"; \
	  test "$$atotal" -gt 0 && test "$$ltotal" -gt 0 && test $$((ant*5)) -ge $$((atotal*4)) && test $$((lean*5)) -ge $$((ltotal*4))

# The official run supplies the transcript and imported environment. The
# observer records attempts including temporary and rejected declarations.
define replay_lean_events
  trace="$$work/attempts/$$mod"; mkdir -p "$$trace" || return 1; \
  observed_rc=0; \
  (cd "$$l/$${f%/*}" || exit 1; unset LEAN_NAT_MAX_SIZE; \
   if test "$$mod" = nat_size_limit; then export LEAN_NAT_MAX_SIZE=16; fi; \
   set --; if test "$${f%/*}" = tests/elab; then set -- -o "$$work/observe/$$mod.olean"; fi; \
   LEAN_DECLARATIONS="$$trace" LEAN_PATH="$$sysroot/lib/lean" "$$observer" --root=.. \
     -DprintMessageEndPos=true -Dlinter.all=false -DElab.inServer=true -Dcompiler.postponeCompile=false \
     "$$@" "$$src") >"$$work/observed" 2>&1 || observed_rc=$$?; \
  case "$${f%/*}/$$observed_rc" in \
    tests/elab/0) test -s "$$out" || return 1;; \
    tests/elab_fail/1) perl -pi -e 's/(\?(\w|_\w+))\.[0-9]+/$$1/g' "$$work/observed" || return 1;; \
    *) return 1;; \
  esac; \
  cmp -s "$$work/oracle" "$$work/observed" || return 1; \
  n=0; set --; : >"$$work/expected"; for event in "$$trace"/*; do \
    case "$$event" in \
      *.check.ok|*.check.reject|*.unchecked.ok) n=$$((n+1));; \
      *.check.reason) test -s "$${event%.reason}.reject" || return 1;; \
      *.check.parent|*.unchecked.parent) \
        test -s "$${event%.parent}.ok" || test -s "$${event%.parent}.reject" || return 1;; \
      *) return 1;; \
    esac; \
  done; \
  i=1; while test "$$i" -le "$$n"; do \
    prefix="$$trace/$$i.check"; \
    if test -s "$$prefix.ok"; then \
      echo root >>"$$work/expected"; set -- "$$@" "$$prefix.ok"; \
    elif test -s "$$trace/$$i.unchecked.ok"; then \
      echo root >>"$$work/expected"; set -- "$$@" "$$trace/$$i.unchecked.ok"; \
    elif test -s "$$prefix.reject" && test -s "$$prefix.reason"; then \
      printf 'reject\t' >>"$$work/expected"; cat "$$prefix.reason" >>"$$work/expected"; \
      set -- "$$@" "$$prefix.reject"; \
    else return 1; fi; i=$$((i+1)); \
  done; \
  if test "$$observed_rc" = 1; then set -- --source "$$l/$$f" -- "$$@"; else set -- "$$mod" -- "$$@"; fi; \
  LEAN_PATH="$$work/modules:$$sysroot/lib/lean" "$(LEAN_EXPORT)" --export-unsafe "$$@" \
    >"$$work/module.ndjson" 2>"$$work/export.log" || return 1; \
  perl -e 'alarm 90; exec @ARGV or die $$!' ./ck text ground/lean-replay.ck \
    <"$$work/module.ndjson" >"$$work/replay" || return 1; \
  awk -F'\t' -v n="$$n" '$$1=="root" && NF==2 && length($$2){print $$1;next} \
    $$1=="reject" && NF==3{print;next} {bad=1} END{exit bad || NR!=n || !n}' "$$work/replay" | cmp -s - "$$work/expected"
endef

# One vote per upstream file, including absent translations.
.PHONY: kernel-suites
kernel-suites: ck
	@set -eu -o pipefail; $(SAID) work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
	  export LC_ALL=C CK_NO_BOOT=1 CK_IMAGES=; \
	  test -n "$(ANTT_ROOT)" && test -n "$(LEAN_ROOT)" || { echo 'Set ANTT_ROOT and LEAN_ROOT as in spec/nums.md'; exit 1; }; \
	  a=$$(cd "$(ANTT_ROOT)" && pwd); l=$$(cd "$(LEAN_ROOT)" && pwd); \
	  test "$$(git -C "$$a" rev-parse HEAD)" = 3237c1496bb7566637d2bacf51c67d8c984d4e56; \
	  rev=$(LEAN_SUITE_REV); test "$$(git -C "$$l" rev-parse HEAD)" = "$$rev"; \
	  "$(LEAN)" --version | grep -F "$$rev"; \
	  export PATH="$$(dirname "$$(command -v "$(LEAN)")"):$$PATH"; \
	  command -v "$(LEAN_EXPORT)" >/dev/null || { echo 'Set LEAN_EXPORT to the module exporter described in spec/nums.md'; exit 1; }; \
	  observer=$$(command -v "$(LEAN_OBSERVER)"); sysroot=$$("$(LEAN)" --print-prefix); \
	  "$$observer" --version | grep -F "$$rev"; \
	  git -C "$$a" diff --quiet HEAD -- .; git -C "$$l" diff --quiet HEAD -- tests; \
	  (cd "$$a" && cargo test --locked -p antt --test fixture_gate -- fixture_gate --exact --nocapture); \
	  (cd "$$a" && cargo test --locked -p antt-judge -p 'antt-proved*' -p antt-core -- --list) >"$$work/rust"; \
	  grep ': test$$' "$$work/rust" >"$$work/kernel-tests"; \
	  git -C "$$a" ls-files 'fixtures/accept/*.core.antt' 'fixtures/reject/*.core.antt' >"$$work/fixtures"; \
	  (cd "$$l"; git ls-files 'tests/*.lean' | grep -i kernel; \
	    git grep -il kernel HEAD -- 'tests/*.lean'; \
	    git grep -El '(^|[^[:alnum:]_])(addDecl|addDeclCore|addDeclWithoutChecking|ofExceptKernelException|toKernelEnv)([^[:alnum:]_]|$$)' HEAD -- 'tests/*.lean') | sed 's/^HEAD://' | sort -u >"$$work/lean"; \
	  { awk '{print "AnTT\t" $$0}' "$$work/fixtures"; awk '{print "AnTT\trust/" $$0}' "$$work/kernel-tests"; \
	    awk '{print "Lean\t" $$0}' "$$work/lean"; } | sort >"$$work/inventory"; \
	  key=$$(shasum -a 256 "$$work/inventory" | cut -c1-64); \
	  test "$$key" = f1fba1ca874ee4c2a65494c3aa56da07bdc82d4c7523aee09d4ac2013685e9ac || \
	    { echo "Upstream kernel cases changed ($$key). Refusing to change the denominators."; exit 1; }; \
	  while read -r f; do printf '%s\n' "$$a/$$f"; done <"$$work/fixtures" >"$$work/files"; \
	  split -l 24 "$$work/files" "$$work/batch"; ant=0; atotal=0; \
	  for batch in "$$work"/batch*; do \
	    if ! perl -e 'alarm 15; exec @ARGV or die $$!' ./ck text ground/antt-suite.ck <"$$batch" >"$$work/out" || \
	        ! cut -f1 "$$work/out" | cmp -s - "$$batch"; then \
	      while IFS= read -r file; do \
	        printf '%s\n' "$$file" >"$$work/one"; \
	        if perl -e 'alarm 5; exec @ARGV or die $$!' ./ck text ground/antt-suite.ck <"$$work/one" >"$$work/answer" && \
	            cut -f1 "$$work/answer" | cmp -s - "$$work/one"; then \
	          cat "$$work/answer"; \
	        else printf '%s\tfault\n' "$$file"; fi; \
	      done <"$$batch" >"$$work/out"; \
	    fi; \
	    exec 3<"$$work/out"; \
	    while IFS= read -r file; do \
	      atotal=$$((atotal+1)); IFS= read -r header <"$$file"; want=$${header#-- expect: }; \
	      IFS=$$'\t' read -r path got normal <&3 || got=fault; \
	      if test -f "$${file%.antt}.nf"; then \
	        if test "$$got" != accept || test -z "$$normal"; then got=unsupported-nf; \
	        elif test "$$normal" != "$$(cat "$${file%.antt}.nf")"; then got=nf-mismatch; fi; \
	      elif test -n "$$normal"; then got=unexpected-nf; fi; \
	      if test "$$got" = "$$want"; then ant=$$((ant+1)); verdict=pass; else verdict=fail; fi; \
	      printf 'AnTT\t%s\t%s\t%s\t%s\n' "$${file#"$$a"/}" "$$verdict" "$$want" "$$got"; \
	    done <"$$batch"; exec 3<&-; \
	  done; \
	  echo "AnTT core fixtures $$ant/$$atotal"; \
	  while IFS= read -r name; do \
	    atotal=$$((atotal+1)); printf 'AnTT\trust/%s\tuntranslated\n' "$$name"; \
	  done <"$$work/kernel-tests"; \
	  mkdir "$$work/modules" "$$work/observe"; \
	  replay_events() { $(replay_lean_events); }; \
	  ./ck text ground/lean-suite.ck >"$$work/translated" || exit 1; \
	  lean=0; ltotal=0; while IFS= read -r f; do \
	    ltotal=$$((ltotal+1)); verdict=untranslated; \
	    src=$${f##*/}; mod=$${src%.lean}; out="$$work/modules/$$mod.olean"; \
	    if test "$${f%/*}" = tests/elab || test "$${f%/*}" = tests/elab_fail || grep -Fxq "$$f" "$$work/translated"; then \
	      verdict=fail; \
	      if (cd "$$l/$${f%/*}" || exit 1; unset LEAN_NAT_MAX_SIZE; \
	        if test "$$f" = tests/elab/nat_size_limit.lean; then \
	          grep -Fxq 'export LEAN_NAT_MAX_SIZE=16' nat_size_limit.lean.init.sh || exit 1; \
	          export LEAN_NAT_MAX_SIZE=16; \
	        fi; \
	        case "$$f" in tests/elab_bench/cbv_*.lean) export TEST_BENCH=1 ;; esac; \
	        set --; case "$$f" in \
	          tests/bench/dag_hassorry_issue.lean) \
	            export PATH="$$(dirname "$$(command -v "$(LEAN)")"):$$PATH"; \
	            bench_arg=$$(cat "$${f##*/}.args"); test "$$bench_arg" = 8000 || exit 1; \
	            "$(LEAN)" --root=.. --run "$${f##*/}" "$$bench_arg" >"$$work/oracle" 2>&1 && \
	              cmp -s "$$work/oracle" "$$l/$$f.out.expected" || exit 1; exit 0 ;; \
	          tests/bench/vcgen/vcgen_get_throw_set_grind.lean) \
	            export LEAN_PATH="$$work/vcgen"; mkdir -p "$$LEAN_PATH/Cases" || exit 1; \
	            "$(LEAN)" --root=lib -o "$$LEAN_PATH/Driver.olean" lib/Driver.lean && \
	              "$(LEAN)" --root=cases -o "$$LEAN_PATH/Cases/GetThrowSet.olean" cases/Cases/GetThrowSet.lean || exit 1 ;; \
	          tests/pkg/leanchecker/LeanCheckerTests/*) \
	            bin=$$(dirname "$$(command -v "$(LEAN)")"); export PATH="$$bin:$$PATH"; \
	            test -x "$$bin/lake" && test -x "$$bin/leanchecker" || exit 1; \
	            test -d "$$work/leanchecker" || cp -R "$$l/tests/pkg/leanchecker" "$$work/" || exit 1; \
	            cd "$$work/leanchecker" || exit 1; src=$${f##*/}; module="LeanCheckerTests.$${src%.lean}"; \
	            lake build "$$module" >"$$work/oracle" 2>&1 || exit 1; \
	            if test -f "$$l/$$f.fresh"; then set -- --fresh; fi; \
	            rc=0; lake env leanchecker "$$@" "$$module" >"$$work/oracle" 2>&1 || rc=$$?; \
	            if test -f "$$l/$$f.out.expected"; then \
	              test "$$rc" = 1 && cmp -s "$$work/oracle" "$$l/$$f.out.expected" || exit 1; \
	            else test "$$rc" = 0 || exit 1; fi; exit 0 ;; \
	          tests/elab/*) set -- -o "$$out" ;; \
	          tests/pkg/module/Module/*) \
	            export LEAN_PATH="$$work/module"; mkdir -p "$$LEAN_PATH/Module" || exit 1; \
	            src=$${f##*/}; set -- -o "$$LEAN_PATH/Module/$${src%.lean}.olean" ;; \
	        esac; \
	        rc=0; "$(LEAN)" --root=.. -DprintMessageEndPos=true -Dlinter.all=false -DElab.inServer=true -Dcompiler.postponeCompile=false "$$@" "$${f##*/}" >"$$work/oracle" 2>&1 || rc=$$?; \
	        case "$$f" in \
	          tests/bench/vcgen/vcgen_get_throw_set_grind.lean) \
	            test "$$rc" = 0 && awk '{gsub(/[0-9]+ ms/,"TIME"); \
	              if($$0!="GetThrowSetGrind(" NR*100 "):  TIME, 0 VCs, kernel: TIME")bad=1} \
	              END{exit bad || NR!=3}' "$$work/oracle" ;; \
	          tests/elab_fail/*) test "$$rc" = 1 && \
	            perl -pi -e 's/(\?(\w|_\w+))\.[0-9]+/$$1/g' "$$work/oracle" && \
	            cmp -s "$$work/oracle" "$$l/$$f.out.expected" ;; \
	          tests/bench/sym/meta_simp_2.lean|tests/bench/sym/simp_2.lean|tests/bench/sym/meta_simp_4.lean|tests/bench/sym/simp_[134].lean) \
	            test "$$rc" = 0 && \
	              awk -v file="$$f" 'BEGIN{universal=file~/simp_4/; kind=universal?"forall":"lambda"; \
	                sym=file~/\/simp_2[.]/; chain=file~/simp_1/; have=file~/simp_3/; \
	                blocks=sym?2:(file~/\/simp_4[.]/?3:1); n=blocks>1?22:(universal?12:20); \
	                if(chain){blocks=split("trans_chain congr_arg_explosion many_rewrites term_tree",names);n=split("10 20 50 100 200 300 400 500 600 700 800 900 1000 2000 3000 4000 5000",sizes)} \
	                if(have){blocks=split("have_chain have_chain_unused have_parallel_simp_vals have_parallel_unsimp_vals have_chain1",names);n=19}} \
	              /(error|warning):|<no change>/{bad=1} \
	              /^--- Benchmark /{if(row!=0 || $$3!=block+1 ":")bad=1; block++; stage=1; next} \
	              /^Example:$$/ && stage==1{stage=2;next} \
	              /^====>$$/ && stage==2{stage=3;next} \
	              /^Proof:$$/ && stage==3{stage=4;next} \
	              /^(lambda|forall|trans_chain|congr_arg_explosion|many_rewrites|term_tree|have_.*)_/{row++; \
	                size=chain?sizes[row]:(have && row>15?100*(row-14):(row<=20?10*row:100*(row-18))); \
	                prefix=(chain || have?names[block]:kind) "_" size (chain && block==2?"x3":"") ":"; \
	                if(stage!=(have?3:4) || $$1!=prefix || $$0!~/^[a-z1_]+_[0-9]+(x3)?: [0-9]+[.][0-9]+ms, kernel: [0-9]+[.][0-9]+ms, proof_size=[1-9][0-9]*$$/)bad=1; \
	                if(row==n){row=0;stage=0;done++}next} \
	              block && !stage && NF{bad=1} \
	              END{exit bad || stage || block!=blocks || done!=blocks}' "$$work/oracle" ;; \
	          tests/bench/sym/add_sub_cancel.lean|tests/bench/sym/shallow_add_sub_cancel.lean|tests/bench/sym/shallow_add_sub_cancel_grind.lean) \
	            test "$$rc" = 0 && \
	              awk -v file="$$f" 'BEGIN{grind=file~/grind/; shallow=file~/shallow/; blocks=grind?1:(shallow?2:4); \
	                for(b=1;b<=blocks;b++){ \
	                  want[++n]="=== Symbolic Simulation Tests ==="; want[++n]=""; \
	                  for(i=10;i<=(grind?150:100);i+=10)want[++n]="goal_" i; \
	                  if(b==2 && shallow)want[++n]="goal_1000"; \
	                  if(b==3){want[++n]="goal_150";want[++n]="goal_200"} \
	                  if(b>=3)for(i=200;i<=700;i+=100)want[++n]="goal_" i}} \
	              {good=sub(/: [0-9]+[.][0-9]+ ms, kernel: [0-9]+[.][0-9]+ ms$$/,""); \
	               if($$0!=want[NR] || ($$0~/^goal_/ && !good))bad=1} \
	              END{exit bad || NR!=n}' "$$work/oracle" ;; \
	          tests/elab_bench/string_simp_ne.lean) \
	            test "$$rc" = 0 && test -f "$$l/$$f.out.ignored" && \
	              awk '!/^time: [0-9]+ms$$/{bad=1} END{exit bad || NR!=11}' "$$work/oracle" ;; \
	          tests/elab_bench/cbv_decide.lean|tests/elab_bench/cbv_divisors.lean|tests/elab_bench/cbv_merge_sort.lean|tests/elab_bench/cbv_leroy.lean) \
	            test "$$rc" = 0 && test -f "$$l/$$f.out.ignored" && \
	              awk -v file="$$f" 'BEGIN{merge=file~/merge_sort/; divs=file~/divisors/; \
	                if(file~/leroy/)n=split("10 20 30 40 50 60 70 80 90 100 150 200 250 300 350 400 450 500 600 700 800 900 1000",sizes); \
	                else n=split(merge?"10 25 50 75 100 125 175":"6 10 12 14 15 18 20",sizes); if(divs)n=200} \
	                NR==1{bad=($$0!=(merge?"=== Merge Sort CBV Benchmarks ===":"=== Call-By-Value Tactic Tests ===")); next} \
	                NR==2{if(length)bad=1;next} \
	                {i=divs?NR-3:sizes[NR-2]; gsub(/[0-9]+[.][0-9]+ ms/,"TIME"); \
	                 if($$0!=(merge?"mergeSort_" i ": cbv TIME, kernel TIME":"cbv: goal_" i ": TIME, kernel: TIME"))bad=1} \
	                END{exit bad || NR!=n+2}' "$$work/oracle" ;; \
	          tests/elab/*) test "$$rc" = 0 && \
	            if test -f "$$l/$$f.out.expected"; then cmp -s "$$work/oracle" "$$l/$$f.out.expected"; \
	            else test ! -s "$$work/oracle"; fi ;; \
	          *) test "$$rc" = 0 && test ! -s "$$work/oracle" ;; \
	        esac); then \
	        verdict=partial; \
	        if { test "$${f%/*}" = tests/elab || test "$${f%/*}" = tests/elab_fail; } && replay_events; then \
	          verdict=pass; lean=$$((lean+1)); \
	        fi; else cat "$$work/oracle" >&2; fi; \
	    fi; printf 'Lean\t%s\t%s\n' "$$f" "$$verdict"; \
	  done <"$$work/lean"; \
	  printf 'AnTT %d/%d, %d failed\nLean %d/%d, %d failed\n' "$$ant" "$$atotal" "$$((atotal-ant))" "$$lean" "$$ltotal" "$$((ltotal-lean))"; \
	  test "$$atotal" -gt 0 && test "$$ltotal" -gt 0 && test $$((ant*10)) -ge $$((atotal*9)) && test $$((lean*10)) -ge $$((ltotal*9))

# start-keep on each processor of $$cpus: check-native runs it on the host's, and on a Mac beside it on the other one.
define start_keep
  ( $(SAID) work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; for cpu in $$cpus; do $(start_runner); d="$$work/check-$$cpu"; mkdir -m 700 "$$d"; mkdir -m 700 "$$d/digests" "$$d/images" "$$d/digests-made" "$$d/digests-made-code" "$$d/images-made"; mkdir -m 500 "$$d/images-made/coherence-seed-images"; printf x > "$$d/digests-made-code/ice-off"; \
    taken() { env CK_DIGESTS="$$d/digests" CK_IMAGES="$$d/images" "$$runner" run "$$1" 2>&1; }; \
    made() { env CK_DIGESTS="$$d/digests-made" CK_IMAGES="$$d/images-made" "$$runner" run "$$1" 2>&1; }; \
    for p in ground/add.ck ground/recursion.ck ground/long-recursion.ck; do a=$$(taken $$p); b=$$(made $$p); \
      case "$$a" in "node "*) ;; *) echo "start-keep: $$p answered $$a"; exit 1;; esac; \
      [ "$$a" = "$$b" ] || { echo "start-keep: $$p answered $$a with the tree's start leaves and $$b with the ones compiled here"; exit 1; }; done; \
      n=$$(ls "$$d"/digests-code/*-start 2>/dev/null | wc -l | tr -d ' '); \
      [ "$$n" = 0 ] || { echo "start-keep: a cold start compiled $$n leaves $$ice should hold; run make header"; exit 1; }; \
      $(START_ICE) > "$$d/ice" && cmp -s "$$d/ice" $$ice || { echo "start-keep: $$ice is not what a cold start compiles; run make header"; exit 1; }; \
    $(CIPHER_ICE) > "$$d/cipher" && cmp -s "$$d/cipher" "$$cipher_ice" || { echo "start-keep: $$cipher_ice differs from a fresh build; run make cipher-ice"; exit 1; }; \
    for f in "$$d"/digests-made-code/*-start; do cp "$$f" "$$d/whole"; printf '\377' | dd of="$$f" bs=1 seek=100 conv=notrunc 2>/dev/null; \
      cmp -s "$$d/whole" "$$f" && { echo "start-keep: the plant changed nothing in $$f"; exit 1; }; cp "$$f" "$$d/$$(basename "$$f").planted"; cp "$$d/whole" "$$d/$$(basename "$$f").whole"; done; \
    a=$$(made ground/recursion.ck); [ "$$a" = "$$(taken ground/recursion.ck)" ] || { echo "start-keep: a damaged kept leaf changed the answer to $$a"; exit 1; }; \
    for f in "$$d"/digests-made-code/*-start; do cmp -s "$$d/$$(basename "$$f").whole" "$$f" || { echo "start-keep: a damaged kept leaf was not compiled again: $$f"; exit 1; }; done; \
    echo "start-keep: $$cpu cold starts answer the same with the tree's start leaves and with ones compiled here, $$ice is what a cold start compiles, and a damaged kept leaf is left and compiled again"; \
    done )
endef

# What check-native runs on each processor it is given, $$cpus: the host's own, and on a Mac at the same time, in a folder
# of its own, the other one, translated by Rosetta; each digests ground/digest-lengths.ck and a file read in pieces.
define native_cpus
  ( mkdir "$$work/writer"; $(call fixture_worker,$$work/writer); \
    stored "$$(printf '(seq (note "cpu only" yes) (note "dir" "%s/"))' "$$work")" "$$work/matrix-dir"; \
    printf '(#71 #4096 (#36 [#4 01]))' | $(NODES) > "$$work/start.ck"; printf '(#4096)' | $(NODES) > "$$work/program.ck"; \
    stored '(note "thread store only" yes)' "$$work/thread-store"; \
    stored '(seq (share.open-door) (let own ((host.region-address) + (share.get ((share.doors) + (share.bytes-of "doors")) "member" "share")) (seq (share.set own "substrate" "catalogue" (bxor (share.catalogue) 1)) (share.enter))))' "$$work/mismatch" ); \
  for cpu in $$cpus; do runner=./ck; if [ "$$host" = Darwin ]; then \
    if ! arch -$$cpu /usr/bin/true 2>/dev/null; then echo "native: $$cpu unavailable"; continue; fi; $(darwin_test_runner); fi; \
    expect() { wanted=$$1; shift; got=$$("$$runner" run "$$@" </dev/null) || :; [ "$$got" = "$$wanted" ] || { echo "native: $$cpu $$1 returned $$got"; exit 1; }; }; \
    asides=; judged() { bad=0; for p in $$asides; do $(call ended,$$p,$$work/passed.$$p) || bad=1; done; asides=; test "$$bad" = 0; }; \
    (unset CK_NO_BOOT; trap 'for p in $$asides; do wait "$$p" || :; done' EXIT; \
      d="$$work/ledger-$$cpu"; mkdir -p "$$d/one" "$$d/four"; \
      note() { printf '(seq (note "walked.folder" "%s/%s") %s)' "$$d" "$$1" "$$2" | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/$$3"; }; \
      note one 0 cases; note four '(note "walked.rounds" 2000)' rounds; note four '(note "walked.total" 128000)' total; \
      if [ "$$host" = Darwin ] || [ "$$host" = Linux ]; then \
      expect 'node (#16 (#16) #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ground/walked-ledger.ck "$$d/cases"; fi; \
      ( m="$$d/maker"; q=/ck.maker.$$cpu.$$$$; n=; mkdir -m 700 "$$m"; put() { ./ck text lens/to-nodes.ck lens/all.ck > "$$m/$$1.ck"; }; \
        with='(part.load (read (file "crypto/cipher.ck"))) (layer (bind ground.x64-digits {n acc | (if (n < 1) acc (call (self) (n - 1) (acc + (n % 7))))}))'; \
        printf '(seq (note "walked.compiler-repays" 1000) %s)' "$$with" | put begin; \
        printf '(seq %s (step (read (file "form/compile.aarch64.ck"))) (step (read (file "form/floor-x86.ck"))))' "$$with" | put own; \
        printf '(tuple (first (choice (if (need (bound (quote x64.floor))) yes no) no)) (ground.x64-digits 400000 0) (crypto.compiler) (0 < (count (first (choice (need (crypto.leaf-made ground.x64-digits)) "")))))' | put asked; \
        leaf() { got=$$(CK_FB=$$q CK_IMAGES="$$m" "$$runner" run "$$m/asked.ck" host/all.ck region/all.ck "$$m/$$1.ck" </dev/null 2>&1) || :; [ "$$got" = "node (#16 $$3 [#4 834f12] #33 #33)" ] || { echo "drop $$q" | $(FB) > /dev/null; echo "native: $$cpu whether x64.floor is bound, then the digits and crypto.leaf-made, $$2, answered $$got"; exit 1; }; }; \
        leaf own 'in a program that loaded the compiler after it' '#33'; \
        shown() { printf 'region("%s") saved("%s")\n' $$q "$$1" | CK_NO_BOOT=1 CK_IMAGES= ./ck text nums/ask.ck; }; \
        case "$$cpu" in x86_64|amd64) n=0; past=0; told=; while [ $$n -lt 10 ] && [ $$past -lt 3 ]; do n=$$((n + 1)); leaf begin "at start $$n of one program" '#32'; \
          told="$$told ($$(shown start-counts | tr '\t' ' '))"; if [ "$$(shown walked-share | cut -f 3)" -gt 0 ]; then past=$$((past + 1)); fi; done; \
          [ $$past = 3 ] || { echo "native: $$cpu $$past of $$n starts of the program that asks for a leaf ran code the chooser compiled (entered, taken, chosen, choosing, claimed, imaged, unchosen, missed:$$told)"; exit 1; };; esac; echo "drop $$q" | $(FB) > /dev/null; \
        echo "crypto.leaf-made on $$cpu makes its leaf where the program loaded the compiler after it$${n:+, and at each of $$n starts of one program: before one was chosen and compiled, in that one and after it, none of which left the compiler bound}"; $(call passes,$$work) ) & asides=$$!; \
      words() { ./ck text lens/to-nodes.ck lens/all.ck > "$$d/$$1.ck"; }; \
      printf '%s' '(layer (seq (bind ground.x64-digits {x | (x + 1)}) (bind ground.x64-digits {x | (x + 10)}) (bind ground.x64-pick {n total | (if (n = 0) total (call (self) (n - 1) (total + (ground.x64-digits n))))})))' | words bound; \
      printf '%s' '(let warm (ground.x64-pick 800000 0) coded (if (fast ground.x64-pick) yes no) gone (unbind ground.x64-digits) (tuple coded (ground.x64-pick 9 0)))' | words release; \
      mkdir "$$d/release"; ran=; for n in 1 2 3; do ran=$$(CK_IMAGES="$$d/release" "$$runner" run "$$d/release.ck" "$$d/bound.ck" </dev/null); \
        case "$$ran" in 'node (#16 #32 [#4 36])'|'node (#16 #33 [#4 36])') ;; *) echo "native: $$cpu start $$n answered $$ran for a loop whose callee the program had released, where the older binding beneath it makes 54"; exit 1;; esac; done; \
      [ "$$ran" = 'node (#16 #33 [#4 36])' ] || { echo "native: $$cpu no start gave code to the loop whose callee is released"; exit 1; }; \
      echo "released bindings on $$cpu: three starts of a loop answer alike once its callee is released, the last with code an earlier one wrote"; \
      expect 'node #33' ground/declined-rows.ck; echo "declined calls on $$cpu: the list keeps the newest 65,536, each in the place of the oldest, their count goes on, and code that gave back 33 calls was taken away, the walker answering each"; \
      case "$$cpu" in arm64|aarch64) expect 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ground/walked-choice.ck; \
        s="$$d/shared"; r=/ck.cache.$$cpu.$$$$; mkdir "$$s"; printf '(seq)' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/lib.ck"; \
        v="$$d/variant"; mkdir "$$v"; for part in form ice region; do ln -s "$$PWD/$$part" "$$v/$$part"; done; \
        sed 's/usage: ck execute/usage:  ck execute/' bootstrap/ck.c > "$$v/ck.c"; $(CC) $(CFLAGS) -Ibootstrap -o "$$v/ck" "$$v/ck.c" $(LDLIBS) || exit 1; \
        want=$$(CK_NO_BOOT=1 CK_IMAGES= "$$runner" text lens/to-words.ck lens/all.ck < floor/records.ck | shasum -a 256); \
        fail() { echo "drop $$r" | $(FB) > /dev/null; echo "native: $$cpu $$1 (choosing, chosen, unchosen, refused: $$asked)"; exit 1; }; \
        lens() { got=$$(CK_FB=$$r CK_IMAGES="$$s" "$$v/ck" text lens/to-words.ck lens/all.ck "$$@" < floor/records.ck | shasum -a 256); \
          asked=$$(printf 'region("%s") member {.choosing,.chosen,.unchosen,.unvouched}\n' $$r | CK_NO_BOOT=1 CK_IMAGES= ./ck text nums/ask.ck); \
          [ "$$got" = "$$want" ] || fail "a lens call over one shared cache answered otherwise than the walker"; \
          [ "$$(echo $$asked | cut -d ' ' -f 4)" = 0 ] || fail "a binding was given code no writer vouched for"; }; \
        chosen() { n=0; while [ $$n -lt 8 ]; do n=$$((n + 1)); lens "$$@"; set -- $$asked "$$@"; [ "$$2" = 1 ] && [ "$$3" = 0 ] && { steps="$$steps $$1"; return 0; }; shift 4; done; \
          fail "a start over one shared cache was not chosen and kept in 8 calls"; }; \
        steps=; asked=; chosen; chosen "$$d/lib.ck"; lens "$$d/lib.ck"; \
        set -- $$asked $$(printf 'region("%s") saved("walked-share") .2\n' $$r | CK_NO_BOOT=1 CK_IMAGES= ./ck text nums/ask.ck); asked="$$*"; \
        [ "$$1" = 0 ] && [ "$$5" -gt 0 ] || fail "the second start over one shared cache chose again or walked what the first compiled, uses by code last"; \
        words() { ./ck text lens/to-nodes.ck lens/all.ck > "$$d/$$1.ck"; }; by() { echo "(bind ground.x64-digits {n acc | (if (n < 1) acc (call (self) (n - 1) (acc + (n % $$1))))})"; }; \
        printf '%s' "(layer $$(by 7))" | words sevens; printf '%s' '(tuple (ground.x64-digits 3 0) (ground.x64-digits 9 0) (ground.x64-digits 400000 0))' | words digits; \
        printf '%s' "(layer (seq (note \"walked.compiler-repays\" 1000) (step (read (file \"form/nodes.ck\"))) (step (read (file \"region/layout.ck\"))) (step (read (file \"form/baseline.aarch64.ck\"))) (step (read (file \"form/base.aarch64.ck\"))) $$(by 5) (note form.kept-tag 0) (note form.kept-made (base.leaf (tuple ground.x64-digits))) (note form.kept (tuple ground.x64-digits)) (note form.kept-roots (tuple ground.x64-digits)) (note form.kept-names (tuple)) (note form.kept-stand (tuple))))" | words older; \
        digits() { ./ck run "$$d/digits.ck" "$$d/older.ck" "$$d/sevens.ck"; }; want=$$(CK_NO_BOOT=1 CK_IMAGES= digits); mkdir "$$d/pairs"; picked=0; \
        for n in 1 2 3 4; do got=$$(CK_FB=$$r CK_IMAGES="$$d/pairs" digits); asked=$$(printf 'region("%s") member {.choosing,.chosen,.unchosen,.unvouched}\n' $$r | CK_NO_BOOT=1 CK_IMAGES= ./ck text nums/ask.ck); \
          [ "$$got" = "$$want" ] || fail "a start gave a name code compiled for what it meant before: $$got, not $$want"; picked=$$((picked + $$(echo "$$asked" | cut -f 2))); done; \
        [ "$$picked" -gt 0 ] || fail "no start chose beside code compiled for an older meaning"; echo "drop $$r" | $(FB) > /dev/null; \
        echo "shared cache on $$cpu, by an executable no compiler is kept for: a start chose in$${steps% *} steps, a second start over the same cache chose in $${steps##* } steps what the first had compiled, read back, and kept it, and its next call answered $$5 uses by code, choosing nothing, as the walker answers; no binding was given code no writer vouched for; four starts of a program that had compiled a name before it bound it anew answered as the walker, one of them choosing"; judged;; \
      x86_64|amd64) printf '%s' '(let seen (outcome (step (read (file "ground/crossed.ck")))) rows (read (file "ground/expect.ck")) (first (let row (child rows (range 0 (count rows))) (when ((child row 0) = "ground/crossed.ck") ((child row 1) = seen)))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/crossed.ck"; \
        [ "$$("$$runner" run "$$work/crossed.ck" </dev/null)" = 'node #33' ] || { echo "native: $$cpu what form/cross.ck writes for arm64 words answers otherwise than the processor they were written for (ground/crossed.ck)"; exit 1; }; \
        ( g=/ck.gather.$$$$; got=$$(CK_FB=$$g CK_IMAGES= "$$runner" run ground/x64-gather.ck </dev/null) || :; \
        set -- $$(printf 'region("%s") saved("walked")\n' $$g | CK_NO_BOOT=1 CK_IMAGES= ./ck text nums/ask.ck | awk -F '\t' '$$1 ~ /^ground[.]x64-(gather|digits|pick|up|escaped|held|down|late)$$/ { if ($$4) n++; used += $$4; if ($$1 !~ /-(gather|pick)$$/) fell += $$5 } END { print (n == 8 ? used : 0), fell + 0 }'); echo "drop $$g" | $(FB) > /dev/null; \
        [ "$$got" = 'node (#16 [#4] [#4 0201])' ] && [ "$${1:-0}" -gt 0 ] && [ "$${2:-1}" = 0 ] || { echo "native: $$cpu ground/x64-gather.ck answered $$got, with $${1:-0} uses by code and $${2:-no count} given back to the walker"; exit 1; }; \
        echo "x64.floor and compiled code on $$cpu: generators inside code and called by the walker, ground/x64-gather.ck: its 258 cases answer as the walker does, and so do lets, conditions and alternatives around each maker of several answers, 96 drawn recipes, recipes whose arms are a number here and a node there, and reads past an end under each way to need them, a let around every call, $$1 uses by code of a gathering recipe and seven suspended after each answer, one of them past what 64 bits hold, none given back to the walker but where one text is read past its end"; $(call passes,$$work) ) & asides="$$asides $$!"; \
        s="$$d/shared"; r=/ck.cache.$$cpu.$$$$; mkdir -m 700 "$$s"; CK_NO_BOOT=1 CK_IMAGES= ./ck text lens/to-words.ck lens/all.ck < floor/records.ck > "$$d/records.w"; \
        want=$$(CK_NO_BOOT=1 CK_IMAGES= ./ck text lens/to-nodes.ck lens/all.ck < "$$d/records.w" | shasum -a 256); asked=; \
        fail() { echo "drop $$r" | $(FB) > /dev/null; echo "native: $$cpu $$1 (choosing, chosen, unchosen: $$asked)"; exit 1; }; \
        words() { got=$$(CK_FB=$$r CK_IMAGES="$$s" "$$runner" text lens/to-nodes.ck lens/all.ck < "$$d/records.w" | shasum -a 256); \
          asked=$$(printf 'region("%s") member {.choosing,.chosen,.unchosen,.unvouched}\n' $$r | CK_NO_BOOT=1 CK_IMAGES= ./ck text nums/ask.ck); \
          [ "$$got" = "$$want" ] || fail "a words read over one shared cache answered otherwise than the walker"; \
          [ "$$(echo $$asked | cut -d ' ' -f 4)" = 0 ] || fail "a binding was given code no writer vouched for"; }; \
        n=0; while [ $$n -lt 8 ]; do n=$$((n + 1)); words; set -- $$asked; [ "$$2" = 1 ] && break; done; [ "$$2" = 1 ] || fail "a start over one shared cache was given no compiled code in 8 calls"; words; \
        coded=$$(printf 'region("%s") saved("walked")\n' $$r | CK_NO_BOOT=1 CK_IMAGES= ./ck text nums/ask.ck | awk -F '\t' '$$1 ~ /^lens\./ && $$4 > 0' | wc -l | tr -d ' '); \
        set -- $$(printf 'region("%s") saved("walked-share") {.1,.2}\n' $$r | CK_NO_BOOT=1 CK_IMAGES= ./ck text nums/ask.ck); echo "drop $$r" | $(FB) > /dev/null; \
        [ "$$2" -gt 0 ] && [ "$$coded" -gt 0 ] || fail "the call after the choice answered $$2 of $$1 uses by code, from $$coded lens recipes"; \
        echo "compiled code on $$cpu: a start over one shared cache was chosen in call $$n, and the next call answered $$2 of $$1 uses by code from $$coded lens recipes, code its writer vouched for, as the walker answers"; judged;; esac; \
      if [ "$$host" = Darwin ] || [ "$$host" = Linux ]; then pids=; for n in 1 2 3 4; do expect 'node [#4 d007]' ground/walked-ledger.ck "$$d/rounds" & pids="$$pids $$!"; done; \
      failed=0; for p in $$pids; do wait "$$p" || failed=1; done; test "$$failed" = 0; \
      expect 'node #33' ground/walked-ledger.ck "$$d/total"; \
      readback=$$(printf '%s\n%s\n' 'lines raw ledger .2' "$$d/four/walked" | ./ck text nums/ask.ck | sort -n | tail -1); \
      [ "$$readback" = 128000 ] || { echo "walked ledger query read $$readback steps after four writers"; exit 1; }; \
      head -c 100 "$$d/four/walked" > "$$d/cut"; \
      if printf '%s\n%s\n' 'lines raw ledger' "$$d/cut" | ./ck text nums/ask.ck >/dev/null 2>&1; then echo "query accepted a truncated ledger"; exit 1; fi; \
      echo "walked ledger on $$cpu agrees with the reference and retains all steps from four concurrent writers"; fi); \
    case "$$cpu" in arm64|aarch64) printf '(seq (step (read (file "form/compile.aarch64.ck"))) (step (read (file "form/digest.aarch64.ck"))) ((held id) = (digest.vector)))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/seed-digest.ck"; \
      expect 'node #33' "$$work/seed-digest.ck";; esac; \
    expect 'node #33' ground/async.ck; expect 'node #33' ground/wait-protocol.ck; if [ "$$host" = Darwin ]; then expect 'node #33' ground/wait-events.ck; expect 'node #33' ground/host-metrics.ck; fi; \
    if [ "$$host" = Darwin ]; then got=$$("$$runner" run ground/threads.ck "$$work/thread-store"); printf '%s\n' "$$got" | grep -Eqx 'node \(#16( #33)+\)' || { echo "threads: $$cpu shared store: $$got"; exit 1; }; fi; \
    expect 'node [#4 01]' "$$work/program.ck" "$$work/start.ck"; \
    printf '(first (choice (0 < (handle (tuple 71 "taken under a choice" (clock)))) no))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/handle.ck"; \
    printf '(seq (step (read (file "region/all.ck"))) (let gives {| (fb.get "give" "count" (fb.get "area" "off" (fb.area-of "gives")))} turn {n | (if (n = 0) 0 (seq (tuple n "a row nobody keeps") (call (self) (n - 1))))} before (call gives) gone (call turn 30000) (tuple gone (((call gives) - before) < 4))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/rows.ck"; \
    CK_NO_BOOT=1 CK_IMAGES= expect 'node (#16 [#4] #33)' "$$work/rows.ck" "$$work/handle.ck"; \
    ( expect 'node #33' ground/matvec-pair.ck "$$work/matrix-dir"; expect 'node #33' ground/compiled-eval.ck; expect 'node (#16 (#16) ^1)' ground/area-edges.ck; \
      case "$$host" in Darwin|Linux) said=$$("$$runner" run ground/sqlite.ck </dev/null 2>&1) || :; [ "$$said" = 'node (#16 [#4 19] [#4 0a] [#4 a000] (#16))' ] || { echo "native: $$cpu: the SQLite files read, written and taken back in ground/sqlite.ck differ from what sqlite3 holds: $$said"; exit 1; }; \
      said=$$("$$runner" run ground/formats.ck </dev/null 2>&1) || :; case "$$said" in 'node (#16 #33 '*) ;; *) echo "native: $$cpu: the JSON, XML and tables of ground/formats.ck differ from what is expected: $$said"; exit 1;; esac; \
      said=$$("$$runner" run ground/queries.ck </dev/null 2>&1) || { echo "native: $$cpu: ground/queries.ck failed: $$said"; exit 1; }; \
      compared=$$(printf '%s\n' "$$said" | sed -n 's/^node //p' | ./ck text lens/show-canonical.ck lens/all.ck); \
      printf '%s\n' "$$compared" | grep -Eqx '\(list [1-9][0-9]* [1-9][0-9]* \(list\)\)' || { echo "native: $$cpu: query cases, checks and differences against PostgreSQL 14: $$compared"; exit 1; }; \
      echo "queries: $$cpu cases, checks and differences against PostgreSQL 14: $$compared";; esac; $(call passes,$$work) ) & asides="$$asides $$!"; \
    ( case "$$host" in Darwin|Linux) said=$$("$$runner" run ground/cipher.ck </dev/null 2>&1) || :; [ "$$said" = 'node (#16)' ] || { echo "native: $$cpu: crypto/cipher.ck does not hold in the parts ground/cipher.ck names: $$said"; exit 1; };; esac; $(call passes,$$work) ) & asides="$$asides $$!"; \
    ( said=$$("$$runner" run ground/curve.ck </dev/null 2>&1) || :; [ "$$said" = 'node (#16)' ] || { echo "native: $$cpu: crypto/curve.ck does not hold in the parts ground/curve.ck names: $$said"; exit 1; }; \
    said=$$("$$runner" run ground/certificate.ck </dev/null 2>&1) || :; [ "$$said" = 'node (#16)' ] || { echo "native: $$cpu: crypto/certificate.ck does not hold in the parts ground/certificate.ck names: $$said"; exit 1; }; \
      if [ "$$runner" != ./ck ]; then CK_NO_BOOT=1 CK_IMAGES= CK_MEMORY_BYTES=67108864 expect '$(STORE_BOUNDED_WANT)' ground/store-bounded.ck; CK_MEMORY_BYTES=67108864 expect '$(STORE_BOUNDED_WANT)' ground/store-bounded.ck; fi; $(call passes,$$work) ) & asides="$$asides $$!"; \
    expect 'node #33' ground/model-node-gap.ck; expect 'node #33' ground/model-host-decode.ck; \
    case "$$cpu" in arm64|aarch64) ( \
      d="$$work/wadd"; mkdir -m 700 "$$d" "$$d/images" "$$d/digests"; \
      unset CK_NO_BOOT CK_SHARE; export CK_IMAGES="$$d/images" CK_DIGESTS="$$d/digests"; \
      prior=; pin=; watchPrior=; \
      for phase in saved proof-refused restored refused; do \
        archive="$$d/$$phase.history"; \
        printf '(seq (note "wadd phase" "%s") (note "wadd archive" "%s") (note "watch target" "%s.watch") %s %s)' "$$phase" "$$archive" "$$archive" "$$prior" "$$watchPrior" | ./ck text lens/to-nodes.ck lens/all.ck >"$$d/$$phase"; \
        if [ "$$phase" = proof-refused ]; then ( \
          case "$$runner" in /*) ;; *) runner="$$PWD/$$runner";; esac; \
          mkdir "$$d/tree"; cp -R nums "$$d/tree/"; \
          for dir in */; do case "$$dir" in nums/) continue;; esac; ln -s "$$PWD/$$dir" "$$d/tree/$${dir%/}"; done; \
          printf '%s\n%s\n%s' nums/antt.ck '(list 0 1 1 2 1 2 2 3)' '(list 0 1 1 2 1 2 2 4)' | ./ck text lens/replace.ck lens/all.ck > "$$d/tree/nums/antt.ck"; \
          mkdir "$$d/peer-images"; cp -R "$$CK_DIGESTS-code" "$$d/peer-digests-code"; cp -R "$$CK_DIGESTS" "$$d/peer-digests"; \
          printf '(seq (note "wadd phase" "restored") (note "wadd archive" "%s/peer.history") (note "watch target" "%s/peer.history.watch") %s %s)' "$$d" "$$d" "$$prior" "$$watchPrior" | ./ck text lens/to-nodes.ck lens/all.ck >"$$d/peer"; \
          (export CK_IMAGES="$$d/peer-images" CK_DIGESTS="$$d/peer-digests"; expect 'node #33' ground/verified-wadd.ck "$$d/peer") & peer=$$!; \
          status=0; (cd "$$d/tree" && expect 'node #33' ground/verified-wadd.ck "$$d/$$phase") || status=$$?; \
          wait "$$peer"; test "$$status" = 0; \
          for side in proof-refused peer; do \
            path="$$d/$$side.history"; digest=$$(printf '"%s" open id\n' "$$path" | ./ck text nums/ask.ck); echo "$$digest" >"$$d/$$side.id"; \
            printf '"%s" inspect-attempts("%s") {.what .value id, .why .check-result}\n' "$$path" "$$digest" | ./ck text nums/ask.ck >"$$d/$$side.rows"; \
          done; \
          left=$$(cat "$$d/proof-refused.id"); right=$$(cat "$$d/peer.id"); \
          relation() { printf '"%s" compare-history("%s","%s","%s") %s\n' "$$1" "$$2" "$$3" "$$4" "$$5" | ./ck text nums/ask.ck; }; \
          relation "$$archive" "$$left" "$$d/peer.history" "$$right" '{.relation, .common .depth, .left .value id, .right .value id}' >"$$d/fork"; \
          paste "$$d/proof-refused.rows" "$$d/peer.rows" | awk -F'\t' 'NF==4 && $$1!=$$3 && !fork {fork=NR; printf "diverged\t%d\t%s\t%s\n", NR-1,$$1,$$3} NF==4 && $$2=="proof-refused" && $$4=="proved" {splitProof=1} END {if (!fork || !splitProof) exit 1}' >"$$d/expected"; \
          cmp "$$d/expected" "$$d/fork"; \
          calls() { printf '"%s" open audit-chain .how .reports * .how .reports * .what .value audit-journal("%s","%s") {.where .decision-id,.what .value .journal-tip,.why .verdict,.why .publication-index,.why .tip-index}\n' "$$d/peer.history.watch" "$$1" "$$2" | ./ck text nums/ask.ck; }; \
          calls "$$d/peer.history" "$$right" >"$$d/peer.calls"; calls "$$archive" "$$left" >"$$d/fork.calls"; \
          calls "$$archive" "$$right" >"$$d/unpinned"; test ! -s "$$d/unpinned"; \
          awk -F'\t' 'NR==FNR {row[FNR-1]="[bytes " $$1 "]"; next} NF!=5 || $$3!="current-at-call" || row[$$4]!=$$1 || row[$$5]!=$$2 {exit 1}' "$$d/peer.rows" "$$d/peer.calls"; \
          paste "$$d/peer.calls" "$$d/fork.calls" | awk -F'\t' 'NF!=10 || $$1!=$$6 || $$2!=$$7 {exit 1} $$8=="current-at-call" && $$4==$$9 && $$5==$$10 {shared++; next} $$8=="publication-absent" && $$9=="(b.missing)" && $$10=="(b.missing)" {only++; next} {exit 1} END {if (!shared || !only) exit 1}'; \
          relation "$$d/saved.history" "$$pin" "$$d/peer.history" "$$right" '.relation' | grep -qx before; \
          relation "$$archive" "$$left" "$$d/saved.history" "$$pin" '.relation' | grep -qx after; \
          relation "$$archive" "$$left" "$$archive" "$$left" '{.relation, .left .value blueprint, .right .value blueprint}' >"$$d/same"; \
          printf 'same\tb.missing\tb.missing\n' | cmp - "$$d/same"; \
          relation "$$archive" "$$left" "$$d/peer.history" "$$pin" '.relation' >"$$d/stale-peer"; test ! -s "$$d/stale-peer"; \
        ); elif [ "$$phase" = refused ]; then \
          region=/ck.wadd.$$$$; trap '$(call fb,drop '$$region') >/dev/null 2>&1 || :' EXIT; \
          (export CK_FB=$$region; expect 'node #33' ground/verified-wadd.ck "$$d/$$phase"); \
          printf 'region("%s") cell("verified.wadd.install") inspect {.who, .when .previous blueprint, .how .publication blueprint, .why .check-result, .why .goal}\n' "$$region" | ./ck text nums/ask.ck > "$$d/refusal"; \
          fields='{.what .content, .when .previous, .how .publication blueprint, .why .check-result}'; \
          printf 'region("%s") cell("wadd attempts") attempts %s\n' "$$region" "$$fields" | ./ck text nums/ask.ck >"$$d/live"; \
          latest=$$(printf '"%s" open id\n' "$$archive" | ./ck text nums/ask.ck); \
          printf '"%s" inspect-attempts("%s") %s\n' "$$archive" "$$latest" "$$fields" | ./ck text nums/ask.ck >"$$d/recorded"; \
          cmp "$$d/live" "$$d/recorded"; \
          awk -F'\t' 'BEGIN {parent="(b.missing)"} NF!=4 || $$2!=parent {exit 1} {parent=$$1; answer=answer ($$3=="nums.artifact" && $$4=="proved" ? "+" : ($$3=="b.missing" && $$4=="proof-refused" ? "-" : "?"))} END {if (answer!=("-++-+" "+++" "--" "-++-+" "++++" "--")) exit 1}' "$$d/recorded"; \
          printf '"%s" inspect-attempts("%s")\n' "$$archive" "$$pin" | ./ck text nums/ask.ck >"$$d/stale"; test ! -s "$$d/stale"; \
          printf 'verified.wadd\tbytes\tb.missing\tproof-refused\t(antt.equal (antt.sum 0 1) (antt.sum 0 0))\n' | cmp - "$$d/refusal" || { cat "$$d/refusal"; exit 1; }; \
        elif [ "$$phase" = restored ]; then \
          region=/ck.wadd.inputs.$$$$; trap '$(call fb,drop '$$region') >/dev/null 2>&1 || :' EXIT; \
          (export CK_FB=$$region; expect 'node #33' ground/verified-wadd.ck "$$d/$$phase"); \
          printf 'region("%s") cell(fence.window) inspect .how .reports * .where .decision inspect {.who, .why .check-result, .why .goal}\n' "$$region" | ./ck text nums/ask.ck >"$$d/dispatched"; \
          printf 'region("%s") cell("wadd audits") * audit-wadd {.why .verdict, .why .comparison .disposition}\n' "$$region" | ./ck text nums/ask.ck >"$$d/audits"; \
          printf 'region("%s") cell("watch path") audit-chain {.why .verdict, .why .position}\n' "$$region" | ./ck text nums/ask.ck >"$$d/watch-result"; \
          printf 'linked\t4\n' | cmp - "$$d/watch-result"; \
          for side in peer restored; do \
            printf '"%s/%s.history.watch" open audit-chain .how .reports * {.what .content, .when .context-id}\n' "$$d" "$$side" | ./ck text nums/ask.ck >"$$d/$$side.path"; \
          done; \
          paste "$$d/peer.path" "$$d/restored.path" | awk -F'\t' 'NF!=4 || (NR<=3 && ($$1!=$$3 || $$2!=$$4)) || (NR==4 && ($$1==$$3 || $$2==$$4)) {exit 1} END {if (NR!=4) exit 1}'; \
          for result in proved proof-refused goal-conflict receipt-conflict unmatched-image; do printf '%s\tfence.matched\n' "$$result"; done | cmp - "$$d/audits" || { cat "$$d/audits"; exit 1; }; \
          printf 'verified.wadd\tproved\t(antt.equal (antt.sum 0 1) (antt.sum 1 0))\nverified.wadd\tproved\t(antt.equal (antt.sum 0 1) (antt.sum 0 1))\n' | cmp - "$$d/dispatched" || { cat "$$d/dispatched"; exit 1; }; \
          sourceID=$$(printf '"form/verified-wadd.ck" open id\n' | ./ck text nums/ask.ck); \
          printf '"form/verified-wadd.ck" inspect-tree [.what .value = verified.wadd] {.who, .where .position}\n' | ./ck text nums/ask.ck >"$$d/source-sites"; \
          printf 'region("%s") cell("verified.wadd.install") inspect .who find-value("form/verified-wadd.ck","%s") .why .reports * {.who, .where .position}\n' "$$region" "$$sourceID" | ./ck text nums/ask.ck >"$$d/installed-sites"; \
          test -s "$$d/source-sites" && cmp "$$d/source-sites" "$$d/installed-sites"; \
          inputs="region(\"$$region\") cell(\"verified.wadd.install\") inspect .how .publication inspect-inputs"; \
          printf '%s {.where .position, .who, .how .role, .why .consumer}\n' "$$inputs" | ./ck text nums/ask.ck >"$$d/rows"; \
          i=0; for role in interface implementation runtime proof; do printf '%s\tverified.wadd\tnums.uses-%s\tverified.wadd\n' "$$i" "$$role"; i=$$((i+1)); done | cmp - "$$d/rows"; \
          printf '(b.function int int int)' | ./ck text lens/to-nodes.ck lens/all.ck >"$$d/interface"; \
          printf '%s .what .value check-input("%s") .verdict\n' "$$inputs" "$$d/interface" | ./ck text nums/ask.ck >"$$d/compared"; \
          printf 'match\nconflict\nconflict\nconflict\n' | cmp - "$$d/compared"; \
          printf 'region("%s") cell("wadd mixed review") inspect {.what .form, .how blueprint, .why blueprint}\n' "$$region" | ./ck text nums/ask.ck >"$$d/mixed"; \
          printf 'nums.install-decision\tb.missing\tb.missing\n' | cmp - "$$d/mixed"; \
          $(call fb,drop $$region) >/dev/null; trap - EXIT; \
        else expect 'node #33' ground/verified-wadd.ck "$$d/$$phase"; fi; \
        pin=$$(printf '"%s" open id\n' "$$archive" | ./ck text nums/ask.ck); \
        if [ "$$phase" = saved ]; then \
          watchPin=$$(printf '"%s.watch" open id\n' "$$archive" | ./ck text nums/ask.ck); \
          watchPrior="(note \"watch prior\" \"$$archive.watch\") (note \"watch pin\" [bytes $$watchPin])"; \
        fi; \
        if [ "$$phase" = proof-refused ]; then \
          peerPin=$$(printf '"%s/peer.history.watch" open id\n' "$$d" | ./ck text nums/ask.ck); \
          watchPrior="$$watchPrior (note \"watch sibling\" \"$$d/peer.history.watch\") (note \"sibling pin\" [bytes $$peerPin])"; \
        fi; \
        cat "$$archive" "$$archive" >"$$d/damaged"; \
        prior="(note \"wadd prior\" \"$$archive\") (note \"wadd pin\" [bytes $$pin]) (note \"wadd damaged\" \"$$d/damaged\")"; \
      done; echo "wadd: checked and entered on cold start and restart, refused a changed proof and intact code for x+x before entry" \
    );; esac; \
    if [ "$$host" = Darwin ] || [ "$$host" = Linux ]; then \
      tally=/ck.tally.$$cpu.$$$$; CK_FB=$$tally ./ck run ground/add.ck >/dev/null; \
      got=$$(CK_WALKED=$$tally "$$runner" run ground/profile-clock.ck 2>&1) || got=failed; \
      reported() { printf 'region("%s") saved("run-processes")\n' "$$tally" | ./ck text nums/ask.ck; }; \
      first=$$(reported); CK_WALKED=$$tally "$$runner" run ground/add.ck >/dev/null; row=$$(reported); \
      projection=$$(echo "tallies $$tally pid steps missed" | "$$runner" text tools/fb.ck region/all.ck); \
      test "$$projection" = "$$(printf "%s\n" "$$row" | cut -f2,3,13)" || { echo "tally fields differ on $$cpu"; exit 1; }; \
      $(call fb,drop $$tally) >/dev/null; \
      test "$$got" = '$(PROFILE_WANT)' && test "$$first" = "$$(printf '%s\n' "$$row" | head -1)" && printf '%s\n' "$$row" | awk -F'\t' -v os="$$host" 'os=="Darwin" && ($$16<=0 || $$14<0 || $$15<0 || $$17<0) {bad=1} NR == 1 && $$2 > 0 && $$3 > 0 && $$10 >= $$3 && $$11 ~ /^\[bytes 67726f756e642f70726f66696c652d636c6f636b2e636b/ { group=$$1; pid=$$2 } NR == 2 && group == $$1 && pid != $$2 && $$2 > 0 { hit=1 } END {exit !(NR==2 && hit && !bad)}' || { echo "native: $$cpu profile returned $$got and left tally $$row"; exit 1; }; \
    else expect '$(PROFILE_WANT)' ground/profile-clock.ck; fi; expect 'node (#16)' ground/vectors.ck; \
    echo "word programs on $$cpu passed operand swaps, emitter disagreement, matching wrong emitters and byte mutations"; \
    expect 'node (#16 [#14 000000000000f8bf] [#1 34322f312e352f6f6b] #33 #33 #33 #33)' ground/host-parameters.ck; \
    if [ "$$runner" != ./ck ]; then expect 'node (#16 #33 #33 (#16) ^1 ^1 ^1 ^1 ^1 ^1 ^1 ^1 (#16 [#4 fc] ^3 [#4 fd] [#4 ff] ^3 [#4 03] [#4 05] ^5 [#4 fa] #33 #32 #32) (#16 ^3 [#4 7c] [#4 07] ^4 [#4 f8] [#4 01]) (#16 [#2 6661756c74] (#16 #1153484467445170467 #144678189568884741)) (#16 ^15 #1153484467445170191))' ground/operations-as-described.ck; fi; \
    if [ -n "$${CK_DEEP:-}" ]; then printf pinned | ./ck text ground/independent-deep.ck > "$$work/recursion.expected"; \
      (ulimit -s 65520; printf walk | CK_MEMORY_BYTES=$(DEEP_MEMORY) "$$runner" text ground/independent-deep.ck > "$$work/recursion.$$cpu"); \
      cmp "$$work/recursion.expected" "$$work/recursion.$$cpu" || { echo "native: $$cpu deep recursion differs"; exit 1; }; fi; \
    if [ "$$host" = Darwin ]; then region=/ck.remake.$$cpu.$$$$; export CK_SHARE_BYTES=268435456; \
      alone=$$(CK_SHARE=$$region "$$runner" run ground/remake.ck 2>&1) || true; $(call fb,drop $$region) 2>/dev/null || :; \
      value='(tuple "settled peer payload" 746182)'; printf '(let b %s (tuple (handle (child b 0)) (handle b)))' "$$value" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/publish"; \
      printf '(seq (step (read (file "form/store.ck"))) (let published (note "lane-payload" %s) b (held "lane-payload") leaf-h (handle (child b 0 list)) h (handle b) (when ((store.nn) < leaf-h) (when ((store.nn) < h) (tuple (store.content-of leaf-h) (store.content-of h))))))' "$$value" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/resume"; \
      for mode in cold seed reverse; do maker="$$runner"; peer="$$runner"; boot=CK_NO_BOOT=1; \
          case "$$mode" in cold) boot="-u CK_NO_BOOT";; seed) maker=./ck;; reverse) [ "$$runner" != ./ck ] || break; peer=./ck;; esac; \
          mkfifo "$$work/held.$$cpu"; CK_SHARE=$$region.j env $$boot "$$maker" run /dev/stdin $(MEMBER) < "$$work/held.$$cpu" > "$$work/resumed" 2>&1 & holder=$$!; exec 7> "$$work/held.$$cpu"; $(call joined,$$region.j); \
        if [ "$$mode" = seed ]; then \
          refused=$$(CK_SHARE=$$region.j "$$peer" run "$$work/mismatch" share/load.ck 2>&1) && { echo "native: $$cpu joined despite a different catalogue"; exit 1; }; \
          printf '%s\n' "$$refused" | grep -Fxq 'ck: the substrate was made with another catalogue' || { echo "native: $$cpu wrong catalogue response: $$refused"; exit 1; }; fi; \
        beside=$$(CK_SHARE=$$region.j ./ck run ground/remake.ck 2>&1) || true; reused=$$(CK_SHARE=$$region.j "$$runner" run ground/remake.ck 2>&1) || true; \
        CK_SHARE=$$region.j env $$boot "$$peer" run "$$work/publish" $(MEMBER) > "$$work/published"; cat "$$work/resume" >&7; exec 7>&-; wait $$holder || { cat "$$work/resumed"; exit 1; }; cmp "$$work/published" "$$work/resumed" || { cat "$$work/published" "$$work/resumed"; exit 1; }; rm "$$work/held.$$cpu"; \
        for got in "$$alone" "$$beside" "$$reused"; do case "$$got" in 'node (#16 (#16) '*) ;; *) echo "native: $$cpu remake: a start made again differs: $$got"; exit 1;; esac; done; done; fi; \
    if [ "$$host" = Darwin ] || [ "$$host" = Linux ]; then ( \
      export CK_NO_BOOT=1 CK_SHARE=/ck.view.$$cpu.$$$$ CK_SHARE_BYTES=67108864; mkfifo "$$work/go" "$$work/one"; \
      printf '(note "snapshot-gate" "%s/go")' "$$work" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/gate"; \
      "$$runner" run ground/substrate-far.ck $(MEMBER) region/places.ck "$$work/gate" > "$$work/snapshot" 2>&1 & reader=$$!; \
      ( exec 9>"$$work/go"; "$$runner" run /dev/stdin $(MEMBER) < "$$work/one" > "$$work/p1" 2>&1 9>&- & pub=$$!; exec 8>"$$work/one"; \
        n=0; until $(call shown,$$CK_SHARE) 2>/dev/null | grep -q " pid $$pub "; do kill -0 $$pub && [ $$n -lt 400 ] || exit 1; n=$$((n+1)); sleep .025; done; \
        "$$runner" run ground/add.ck $(MEMBER) > "$$work/p2" 9>&- 8>&-; cat ground/add.ck >&8; exec 8>&-; wait $$pub; printf go >&9 ) & waker=$$!; \
      wait $$reader || { kill $$waker 2>/dev/null || :; cat "$$work/snapshot"; exit 1; }; wait $$waker; \
      grep -Fxq 'node #33' "$$work/snapshot" && cmp "$$work/p1" "$$work/p2" || { cat "$$work/snapshot"; exit 1; }; rm "$$work/go" "$$work/one"; \
    ); fi; \
    if [ "$$host" = Darwin ] || [ "$$host" = Linux ]; then \
      r0=/ck.turn.$$cpu.$$$$; mkfifo "$$work/turn"; \
      printf '(tuple (held share.lane-word) (handle "lane turn") (id "lane turn"))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/turn-read"; \
      turn() { CK_NO_BOOT=1 CK_SHARE_BYTES=67108864 CK_SHARE=$$r0 "$$runner" run "$$1" $(MEMBER); }; \
      printf stay | CK_NO_BOOT=1 CK_SHARE_BYTES=67108864 CK_SHARE=$$r0 "$$runner" run ground/substrate-lane.ck $(MEMBER) > "$$work/maker.log" 2>&1 & mp=$$!; \
      n=0; until $(call shown,$$r0) 2>/dev/null | awk -v p=$$mp '$$5==p && $$8-$$10>9999 {print $$(NF-1); seen=1} END {exit !seen}' > "$$work/before"; do kill -0 $$mp && [ $$n -lt 400 ] || { cat "$$work/maker.log"; exit 1; }; n=$$((n+1)); sleep .025; done; \
      CK_NO_BOOT=1 CK_SHARE_BYTES=67108864 CK_SHARE=$$r0 ./ck run /dev/stdin $(MEMBER) < "$$work/turn" > "$$work/turn-other" 2>&1 & pp=$$!; exec 7>"$$work/turn"; \
      n=0; until $(call shown,$$r0) 2>/dev/null | grep -q " pid $$pp "; do kill -0 $$pp && [ $$n -lt 400 ] || { cat "$$work/turn-other"; exit 1; }; n=$$((n+1)); sleep .025; done; \
      printf stay | CK_NO_BOOT=1 CK_SHARE_BYTES=67108864 CK_SHARE=$$r0 "$$runner" run ground/substrate-lane.ck $(MEMBER) 7>&- > "$$work/victim.log" 2>&1 & vp=$$!; \
      n=0; until $(call shown,$$r0) 2>/dev/null | awk -v p=$$vp '$$5==p && $$8-$$10>9999 {print $$(NF-1); seen=1} END {exit !seen}' > "$$work/excess"; do kill -0 $$vp && [ $$n -lt 400 ] || { cat "$$work/victim.log"; exit 1; }; n=$$((n+1)); sleep .025; done; \
      kill -KILL $$vp; wait $$vp 2>/dev/null || :; \
      kill -TERM $$mp; wait $$mp || :; $(call shown,$$r0) | awk -v b="$$(cat "$$work/before")" '$$2==0 && $$3=="rested" && $$(NF-1)<b && $$7==$$9 {ok=1} END {exit !ok}'; \
      $(call shown,$$r0) | awk -v p=$$vp -v b="$$(cat "$$work/excess")" '$$5==p && $$3=="rested" && $$(NF-1)<b && $$7==$$9 {ok=1} END {exit !ok}'; \
      turn "$$work/turn-read" > "$$work/first"; grep -Fq 'node (#16 [#4] ' "$$work/first"; turn "$$work/turn-read" > "$$work/second"; cmp "$$work/first" "$$work/second"; \
      cat "$$work/turn-read" >&7; exec 7>&-; wait $$pp; rm "$$work/turn"; sed 's/^node (#16 \[#4 01\]/node (#16 [#4]/' "$$work/turn-other" | cmp - "$$work/first"; \
    fi; \
    if [ "$$cpu" = x86_64 ]; then r86=/ck.remake.$$cpu.$$$$; sb=268435456; \
      mkfifo "$$work/lane.$$cpu"; printf '(tuple "lane read" 134 (tuple 1 2 3))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/lane-joiner.ck"; \
      CK_SHARE_BYTES=$$sb CK_SHARE=$$r86.l "$$runner" run /dev/stdin $(MEMBER) < "$$work/lane.$$cpu" > "$$work/lane-read.$$cpu" 2>&1 & l86=$$!; exec 7> "$$work/lane.$$cpu"; \
      n=0; until $(call shown,$$r86.l) > /dev/null 2>&1; do \
        if ! kill -0 $$l86 2>/dev/null; then cat "$$work/lane-read.$$cpu" >&2; exit 1; fi; \
        n=$$((n+1)); [ $$n -gt 400 ] && break; sleep 0.025; done; \
      CK_SHARE_BYTES=$$sb CK_SHARE=$$r86.l "$$runner" run "$$work/lane-joiner.ck" $(MEMBER) > /dev/null 2>&1 || true; cat ground/lane-read.ck >&7; exec 7>&-; wait $$l86 || true; $(call fb,drop $$r86.l) 2>/dev/null || :; \
      [ "$$(cat "$$work/lane-read.$$cpu")" = 'node (#16)' ] || { echo "native: $$cpu code x64.floor writes answers otherwise than the walker: $$(cat "$$work/lane-read.$$cpu")"; exit 1; }; fi; \
    judged; mkdir -m 700 "$$work/pieces-$$cpu"; CK_WALKED=$$steps "$$runner" run ground/digest-lengths.ck </dev/null > "$$top/lengths.$$cpu"; \
    CK_DIGESTS="$$work/pieces-$$cpu" "$$runner" run "$$top/pieces.ck" </dev/null > "$$top/pieces.$$cpu"; \
    echo "native: $$cpu matrix, compiled evaluation, clocks, content IDs and typed host calls agree, a start is made again in a lane by this processor's remake leaf, alone, with a cold maker and joiner and across seed members after refusing a different catalogue, and on x86_64 code x64.floor writes reads the nodes a later member settled and takes numbers, truths, node values, parameters and answers of calls by name and by (self), ult, mod, need and when as the walker does, declining what it cannot tell apart, failing and not faulting over what it has no code for, with an ask in it seen and none in its hash leaf"; done
endef

check-native: ck
	@$(MAKE) --no-print-directory -j2 native-engine native-host

# Independent host and engine fixtures share the target verdict and read trace.
.PHONY: native-engine native-host
native-engine: ck
	@set -eu; $(SAID) work=$(scratch_dir); top=$$work; steps=/ck.steps.$$$$; lean=; asides=; netform=; trap 'for p in $$asides $$netform; do wait "$$p" || :; done; if [ -n "$$lean" ]; then wait "$$lean" || :; fi; for n in '$$steps'; do $(call fb,drop $$n) >/dev/null 2>&1 || :; done; $(leaves); rm -rf "$$top"' EXIT; host=$$(uname -s); \
	  case "$$host/$$(uname -m)" in Darwin/*|Linux/aarch64|Linux/x86_64|MSYS*/x86_64|MINGW*/x86_64|CYGWIN*/x86_64) cpus=$$(uname -m);; *) exit 0;; esac; \
	  case "$$host/$$cpus" in Darwin/arm64) other=x86_64;; Darwin/x86_64) other=arm64;; *) other=;; esac; \
	  CK_FB=$$steps ./ck run ground/add.ck >/dev/null; \
	  for k in 1 2 3 4 5 6 7 8 9; do cat ice/seed.ck; done | head -c 2097451 > "$$top/pieces"; \
	  printf '(id "%s" file)' "$$top/pieces" | ./ck text lens/to-nodes.ck lens/all.ck > "$$top/pieces.ck"; \
	  if [ -n "$$other" ]; then ( work="$$top/other"; mkdir -m 700 "$$work"; cpus=$$other; ( export CK_NO_BOOT=1 CK_IMAGES=; asides=; trap 'for p in $$asides; do wait "$$p" || :; done' EXIT; $(native_cpus) ); $(start_keep); $(call passes,$$top) ) > "$$top/other.log" 2>&1 & half=$$!; fi; \
	  printf '%s' '(let seen (step (read (file "ground/network-form.ck"))) rows (read (file "ground/expect.ck")) (first (let row (child rows (range 0 (count rows))) (when ((child row 0) = "ground/network-form.ck") ((child (child row 1) 1) = seen)))))' \
	    | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/network.ck"; \
	  ( [ "$$(./ck run "$$work/network.ck" </dev/null)" = 'node #33' ] || { echo 'native: ground/network-form.ck run by itself, where JSON is escaped through the host, answers otherwise than expected'; exit 1; }; \
	    waits=$$(./ck run ground/network-waits.ck </dev/null 2>&1 | tail -1); [ "$$waits" = 'node (#16)' ] || { echo "native: questions a worker asks a database without waiting for them, over links that are socket pairs, answer otherwise than expected: $$waits"; exit 1; }; \
	    names=$$(./ck run ground/network-names.ck </dev/null 2>&1 | tail -1); [ "$$names" = 'node (#16)' ] || { echo "native: looking a host up, with name servers the program plays itself, went otherwise than expected: $$names"; exit 1; }; \
	    doors=$$(./ck run ground/network-doors.ck </dev/null 2>&1 | tail -1); [ "$$doors" = 'node (#16)' ] || { echo "native: looking at doors the program plays itself, and what is said of them on the mesh, went otherwise than expected: $$doors"; exit 1; }; \
	    bodies=$$(./ck run ground/network-bodies.ck </dev/null 2>&1 | tail -1); [ "$$bodies" = 'node (#16)' ] || { echo "native: bodies by their length and in chunks, cut and changed at every place, were read otherwise than expected: $$bodies"; exit 1; }; \
	    writes=$$(./ck run ground/network-writes.ck </dev/null 2>&1 | tail -1); [ "$$writes" = 'node (#16)' ] || { echo "native: requests that write, with the recorded answers of PostgreSQL, went otherwise than recorded: $$writes"; exit 1; }; \
	    deeds=$$(./ck run ground/network-deeds.ck </dev/null 2>&1 | tail -1); [ "$$deeds" = 'node (#16)' ] || { echo "native: who may ask for, see and take back what is kept, over a file of invented rows, went otherwise than expected: $$deeds"; exit 1; }; \
	    mkdir -m 700 "$$top/sparks"; sparks=$$(NETWORK_SPARK="$$top/sparks" ./ck run ground/network-sparks.ck </dev/null 2>&1 | tail -1); [ "$$sparks" = 'node (#16)' ] || { echo "native: wishes sent to a folder in place of a model, looked at, forgotten and grown old, went otherwise than expected: $$sparks"; exit 1; }; $(call passes,$$top) ) & netform=$$!; \
	  export CK_NO_BOOT=1 CK_IMAGES=; \
	  ./ck text ground/kernel-cases.ck > "$$work/kernel-cases" || { cat "$$work/kernel-cases"; exit 1; }; \
	  (./ck text ground/lean-suite.ck </dev/null > "$$work/lean-suite"; $(call passes,$$work)) & lean=$$!; \
	  printf '%s\n' '{"meta":{"lean":{"githash":"$(LEAN_SUITE_REV)"}}}' \
	    '{"in":1,"str":{"pre":0,"str":"T"}}' '{"il":1,"succ":0}' \
	    '{"ie":0,"sort":0}' '{"ie":1,"sort":1}' '{"roots":[1]}' \
	    '{"def":{"name":1,"levelParams":[],"safety":"safe","transient":false,"parent":0,"type":1,"value":0}}' >"$$work/replay"; \
	  ./ck text ground/lean-replay.ck <"$$work/replay" >"$$work/accepted"; \
	  printf 'root\tT\n' | cmp - "$$work/accepted"; \
	  sed 's/"value":0/"value":1/' "$$work/replay" | ./ck text ground/lean-replay.ck >"$$work/refused"; \
	  printf 'reject\ttype mismatch\tT\n' | cmp - "$$work/refused"; \
	  { head -6 "$$work/replay"; \
	    echo '{"axiom":{"name":1,"isUnsafe":false,"levelParams":[],"type":1,"parent":0,"cancelled":true}}'; } >"$$work/cancel"; \
	  ./ck text ground/lean-replay.ck <"$$work/cancel" >"$$work/refused"; \
	  printf 'reject\tinterrupted\tT\n' | cmp - "$$work/refused"; \
	  sed 's/"cancelled":true/"cancelled":false/' "$$work/cancel" | ./ck text ground/lean-replay.ck >"$$work/resumed"; \
	  cmp "$$work/accepted" "$$work/resumed"; \
	  sed 's/"roots":\[1\]/"roots":[1,1]/; /"def":/p' "$$work/replay" >"$$work/fork"; \
	  ./ck text ground/lean-replay.ck <"$$work/fork" >"$$work/accepted"; \
	  printf 'root\tT\nroot\tT\n' | cmp - "$$work/accepted"; \
	  sed '$$s/"parent":0/"parent":1/' "$$work/fork" >"$$work/chain"; \
	  ./ck text ground/lean-replay.ck <"$$work/chain" >"$$work/refused"; \
	  printf 'root\tT\nreject\talready declared\tT\n' | cmp - "$$work/refused"; \
	  sed '/"parent":0/s/"value":0/"value":1/' "$$work/chain" >"$$work/orphan"; \
	  if ./ck text ground/lean-replay.ck <"$$work/orphan" >"$$work/refused"; then \
	    echo 'Lean replay used a rejected parent'; exit 1; \
	  fi; \
	  for mutation in 's/"roots":\[1\]/"roots":[]/' '/"def":/d' 's/"parent":0/"parent":1/' 's/"parent":0,//'; do \
	    sed "$$mutation" "$$work/replay" >"$$work/mutated"; \
	    if ./ck text ground/lean-replay.ck <"$$work/mutated" >"$$work/refused"; then \
	      echo "Lean replay accepted a changed declaration or incomplete module: $$mutation"; exit 1; \
	    fi; \
	  done; \
	  { head -2 "$$work/replay"; printf '%s\n' \
	    '{"in":2,"str":{"pre":1,"str":"mk"}}' '{"in":3,"str":{"pre":0,"str":"witness"}}' \
	    '{"il":1,"succ":0}' '{"il":2,"imax":[1,0]}' '{"ie":0,"sort":2}' \
	    '{"ie":1,"const":{"name":1,"us":[]}}' '{"ie":2,"const":{"name":2,"us":[]}}' '{"roots":[1,3]}' \
	    '{"family":{"name":1,"levelParams":[],"params":0,"isUnsafe":false,"parent":0,"type":0,"ctors":[{"name":2,"type":1}]}}' \
	    '{"thm":{"name":3,"levelParams":[],"parent":1,"type":1,"value":2}}'; } >"$$work/family"; \
	  ./ck text ground/lean-replay.ck <"$$work/family" >"$$work/accepted"; \
	  printf 'root\tT\nroot\twitness\n' | cmp - "$$work/accepted"; \
	  sed 's/"parent":1/"parent":0/' "$$work/family" >"$$work/orphan"; \
	  if ./ck text ground/lean-replay.ck <"$$work/orphan" >"$$work/refused"; then \
	    echo 'Lean replay used a constructor outside its branch'; exit 1; \
	  fi; \
	  { head -4 "$$work/family"; printf '%s\n' '{"in":4,"str":{"pre":1,"str":"rec"}}' \
	    '{"il":1,"succ":0}' '{"il":2,"succ":1}' '{"ie":0,"sort":1}' \
	    '{"ie":1,"const":{"name":1,"us":[]}}' '{"ie":2,"const":{"name":2,"us":[]}}' \
	    '{"ie":3,"const":{"name":4,"us":[2]}}' '{"ie":4,"sort":1}' \
	    '{"ie":5,"lam":{"name":0,"type":1,"body":4,"binderInfo":"default"}}' \
	    '{"ie":6,"app":{"fn":3,"arg":5}}' '{"ie":7,"app":{"fn":6,"arg":1}}' \
	    '{"ie":8,"app":{"fn":7,"arg":2}}' '{"roots":[1,3]}'; \
	    grep '^{"family":' "$$work/family"; \
	    echo '{"def":{"name":3,"levelParams":[],"safety":"safe","parent":1,"type":8,"value":2}}'; } >"$$work/eliminate"; \
	  ./ck text ground/lean-replay.ck <"$$work/eliminate" >"$$work/reduced"; \
	  cmp "$$work/accepted" "$$work/reduced"; \
	  sed 's/"fn":7,"arg":2/"fn":7,"arg":1/' "$$work/eliminate" >"$$work/orphan"; \
	  if ./ck text ground/lean-replay.ck <"$$work/orphan" >"$$work/refused"; then \
	    echo 'Lean replay accepted the family itself as its inhabitant'; exit 1; \
	  fi; \
	  printf 'A : Type 1\nA = Type 0\n' >"$$work/good"; \
	  printf 'A : Type 0\nA = Type 0\n' >"$$work/bad"; \
	  printf 'A : Type 01\nA = Type 0\n' >"$$work/decimal"; \
	  printf '%s\n' "$$work/good" "$$work/bad" "$$work/decimal" | ./ck text ground/antt-suite.ck >"$$work/read"; \
	  printf '%s\t%s\n' "$$work/good" accept "$$work/bad" 'reject [TypeMismatch] A' "$$work/decimal" 'reject [Parse]' | diff -u - "$$work/read"; \
	  terms=$$(./ck run ground/core-terms.ck); \
	  case "$$terms" in 'node ('*) printf '%s\n' "$${terms#node }" | ./ck text lens/show-canonical.ck lens/all.ck;; \
	    *) echo "core terms: $$terms"; exit 1;; esac; \
	  if $(call ended,$$lean,$$work/passed.$$lean); then lean=; else lean=; cat "$$work/lean-suite"; exit 1; fi; \
	  if [ "$$host" = Linux ]; then \
	    mkdir -m 700 "$$work/images"; for area in ice region form; do ln -s "$$PWD/$$area" "$$work/$$area"; done; \
	    $(CC) $(CFLAGS) -c bootstrap/ck.c -o "$$work/ck.o"; \
	    for tail in 66 67; do \
	      $(CC) "$$work/ck.o" $(LDLIBS) -Wl,--build-id=0x00112233445566778899aabbccddeeff002244$$tail -o "$$work/linux"; \
	      for run in cold warm; do name=/ck.elf.$$$$; \
	        result=$$(env -u CK_NO_BOOT CK_MEMORY_BYTES=536870912 CK_FB="$$name" CK_IMAGES="$$work/images" "$$work/linux" run ground/add.ck); \
	        entered=$$(printf 'region("%s") saved("start-counts")\n' "$$name" | ./ck text nums/ask.ck | cut -f1); $(call fb,drop $$name) >/dev/null; \
	        test "$$result" = 'node [#4 2a]' && { if [ "$$run" = cold ]; then test "$$entered" = 0; else test "$$entered" -gt 0; fi; } || { echo "Linux $$run build $$tail returned $$result after $$entered image entries"; exit 1; }; \
	      done; \
	    done; \
	    limited=$$(ulimit -v 2147483648 && CK_MEMORY_BYTES=67108864 ./ck run ground/add.ck); test "$$limited" = "$$result"; \
	    echo "Linux entered the matching image, separated two ELF identities and ran with a constrained private mapping"; \
	  fi; \
	  if [ "$${CK_CUDA:-0}" = 1 ]; then \
	    printf '%s' '(seq (step (read (file "host/cuda.ck"))) ((host (cuda.at "cuInit") 0) = 0))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/cuda-init"; \
	    got=$$(./ck run "$$work/cuda-init"); test "$$got" = 'node #33' || { echo "CUDA initialization returned $$got"; exit 1; }; \
	    got=$$(./ck run ground/cuda-square.ck); test "$$got" = 'node #33' || { echo "CUDA squares returned $$got"; exit 1; }; \
	    got=$$(./ck run ground/cuda-dispatch.ck); test "$$got" = 'node #33' || { echo "CUDA dispatch returned $$got"; exit 1; }; \
	    echo "CUDA: squares and dependency queues match Form"; \
	  fi; \
	  $(native_cpus); \
	  $(call ended,$$netform,$$top/passed.$$netform) || exit 1; if [ -n "$$other" ]; then $(call ended,$$half,$$top/passed.$$half) || { cat "$$top/other.log"; exit 1; }; cat "$$top/other.log"; fi; \
	  want=$$(shasum -a 256 "$$top/pieces" | cut -c1-64); ran=0; \
	  for c in $$cpus $$other; do ran=$$((ran+1)); \
	    [ "$$(cat "$$top/pieces.$$c")" = "node [#1 $$want]" ] || { echo "native: $$c hashed a file read in pieces otherwise than shasum: $$(cat "$$top/pieces.$$c")"; exit 1; }; \
	    cmp -s "$$top/lengths.$$cpus" "$$top/lengths.$$c" || { echo "native: $$c digests messages of 0 to 320 bytes otherwise than $$cpus"; exit 1; }; done; \
	  printf 'region("%s") saved("run-processes")\n' "$$steps" | ./ck text nums/ask.ck | awk -F'\t' -v ran=$$ran '$$11 ~ /^\[bytes 67726f756e642f6469676573742d6c656e677468732e636b/ { n++; s[n] = $$3 } END { for (i = 2; i <= n; i++) if (s[i] != s[1]) exit 1; exit !(n == ran && s[1] > 0) }' || { echo "native: $$cpus $$other took other steps for ground/digest-lengths.ck"; exit 1; }; \
	  echo "native: $$cpus $$other digest messages of 0 to 320 bytes alike in the same steps, and a file read in pieces as shasum does"
	@case "$$(uname -m)" in arm64|aarch64|x86_64|amd64) ;; *) echo "born in the print: the leaf born after the print is ice/ledger.ck's, and none is written for this host: not run"; exit 0;; esac; set -eu; $(SAID) d=$(scratch_dir); trap 'rm -rf "$$d"' EXIT; \
	  printf '(bind #4097 {n | (if (0 < n) (call (self) (n - 1)) 0)})' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/start.ck"; \
	  printf '(seq (#4097 2000) (count (id "%s" file)))' "$$d/fresh" | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/program.ck"; \
	  mkdir -m 700 "$$d/digests" "$$d/images"; export CK_DIGESTS="$$d/digests" CK_IMAGES="$$d/images"; unset CK_NO_BOOT CK_SHARE; \
	  for k in 1 2 3; do echo "$$k" > "$$d/fresh"; got=$$(./ck run "$$d/program.ck" "$$d/start.ck" 2>&1) && [ "$$got" = 'node [#4 20]' ] || { echo "born in the print: run $$k of one start in one folder of images did not end with its answer alone: $$got"; exit 1; }; done; \
	  [ -s "$$d/images/coherence-seed-images/.walked" ] || { echo "born in the print: no run wrote the ledger of what it walked, so no leaf was born after a print"; exit 1; }; \
	  printf '(seq (step (read (file "form/base.aarch64.ck"))) (#4097 2000) (fast #4097 (base.floor #4097)) (if (fast #4097) (count (id "%s" file)) (fault "no code attached")))' "$$d/fresh" | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/attached.ck"; \
	  for folder in left right; do \
	    program="$$d/program.ck"; if [ "$$folder" = right ]; then program="$$d/attached.ck"; fi; \
	    export CK_IMAGES="$$d/$$folder"; mkdir -m 700 "$$CK_IMAGES"; key=/ck.cost.$$$$; \
	    got=$$(CK_FB="$$key" ./ck run "$$program" "$$d/start.ck"); [ "$$got" = 'node [#4 20]' ]; \
	    steps=$$(printf 'region("%s") saved("start-steps")\n' "$$key" | env -u CK_IMAGES -u CK_DIGESTS ./ck text nums/ask.ck); $(call fb,drop $$key) >/dev/null; \
	    ledger="$$CK_IMAGES/coherence-seed-images/.walked"; \
	    printf '%s\n' 'lines raw ledger' "$$ledger" | env -u CK_IMAGES -u CK_DIGESTS ./ck text nums/ask.ck >"$$d/rows"; \
	    printf '%s\n' 'saved("ledger-recipes")' "$$ledger" | env -u CK_IMAGES -u CK_DIGESTS ./ck text nums/ask.ck >"$$d/recipes"; \
	    awk -F'\t' '$$1=="#4097" && $$3>0 && $$4==0 {ok=1} END {exit !ok}' "$$d/recipes" || { cat "$$d/recipes"; exit 1; }; \
	    printf '%s\n' "$$steps" | awk 'NF==9 && $$2>0 && $$6<=$$9 && $$8>0 && $$1+$$2+$$3+$$4+$$5<=$$9 {good=1} END {exit !good}' || { echo "startup steps $$steps"; exit 1; }; \
	    set -- $$steps; awk -F'\t' -v handed="$$8" '$$1==2 {n++; if ($$8==1 && $$9==handed && $$3==handed && $$10==0) hit=1} END {exit !(n==1 && hit)}' "$$d/rows" || { echo "folder ledger differs from $$steps"; exit 1; }; \
	  done; \
	  echo "walked ledger: three starts preserve the digest answer and both folders retain the walked steps, including the run that attached code"
	@set -eu; $(SAID) work=$(scratch_dir); name=/ck.remake.$$$$; trap 'for n in '$$name' '$$name'.j '$$name'.c; do $(call fb,drop $$n) 2>/dev/null || true; done; rm -rf "$$work"' EXIT; \
	  export CK_NO_BOOT=1 CK_IMAGES= CK_SHARE_BYTES=268435456; same() { case "$$1" in 'node (#16 (#16) '*) ;; *) echo "remake: a start made again $$2 differs: $$1"; exit 1;; esac; }; \
	  same "$$(CK_SHARE=$$name ./ck run ground/remake.ck 2>&1)" "in a lane of its own"; \
	  mkfifo "$$work/held"; CK_SHARE=$$name.j ./ck run /dev/stdin $(MEMBER) < "$$work/held" > "$$work/holder" 2>&1 & holder=$$!; exec 8> "$$work/held"; $(call joined,$$name.j); \
	  for k in 1 2 3; do CK_SHARE=$$name.j ./ck run ground/remake.ck > "$$work/remade.$$k" 2>&1 & eval "p$$k=$$!"; done; wait $$p1 || true; wait $$p2 || true; wait $$p3 || true; \
	  printf '(#33)' | $(NODES) >&8; exec 8>&-; wait $$holder || true; \
	  for k in 1 2 3; do same "$$(cat "$$work/remade.$$k")" "beside a maker's lane"; done; \
	  unset CK_NO_BOOT; mkdir -m 700 "$$work/digests" "$$work/images"; export CK_DIGESTS="$$work/digests" CK_IMAGES="$$work/images" CK_SHARE=$$name.c; printf '(#33)' | $(NODES) > "$$work/yes.ck"; \
	  mkfifo "$$work/cold"; ./ck run /dev/stdin $(MEMBER) < "$$work/cold" > "$$work/holder" 2>&1 & holder=$$!; exec 8> "$$work/cold"; $(call joined,$$name.c); \
	  for k in 1 2; do beside=$$(./ck run "$$work/yes.ck" $(MEMBER) 2>&1) || true; [ "$$beside" = 'node (#33)' ] || { echo "remake: joiner $$k beside a maker whose start was cold, images on: $$beside"; exit 1; }; done; \
	  cat "$$work/yes.ck" >&8; exec 8>&-; wait $$holder || true; \
	  echo "remake: a start's nodes, made alone, are made again by the leaf in a lane of the maker's and in three joiners' at once; the bootstrap's make finds each by content and by id; the leaf's pointing of the tables, called on a room laid as a substrate and a head, leaves each field its reference says for one lane and for the first, second and last of four; each lane's charge is what its tables' peaks say; two members join a maker whose start was cold, the first from the walk and the second from its image"

# Compare the program's returned value with the room header visible to another process.
define observe_room_writes
( set -eu; name=/ck.room-writes.$$$$; work=$(scratch_dir); \
  writer=; trap 'if [ -n "$$writer" ]; then kill "$$writer" 2>/dev/null || :; wait "$$writer" || :; fi; $(call fb,drop '$$name') >/dev/null 2>&1 || :; rm -rf "$$work"' EXIT; \
  mkfifo "$$work/resume"; \
  printf '(let firstRoom (take list 5) block (take list 13) a (store block 0 4 41) b (cas block 0 4 41 42) c (cas block 0 4 41 43) shown (file "%s/key" (handle block) store) announced (file "%s/note" (handle firstRoom) store) trial (first (choice (seq (hold block 61) (hold firstRoom 40) (note firstRoom 97) (hold block 62) (hold firstRoom 98) (store block 0 4 43) (store firstRoom 0 4 97) (cas block 0 4 43 44) (cas block 0 4 43 45) (store block 5 8 26) (let expression (join (blueprint (quote (1 + 2))) (tuple 8273421 351642)) value (step expression) same (351642 + 8273421) (let checked (need (same = value)) postedExpression (file "%s/expression" (handle expression) store) postedResult (file "%s/value" (handle same) store) (need (file "%s/resume")))) (need no)) yes)) (tuple (handle firstRoom) (handle block) (load block 0 4) (handle [room 0800000000000000]) (handle [room ffffffffffffffff]) (first (choice (seq (need (held block)) 1) 0)) (held firstRoom)))' "$$work" "$$work" "$$work" "$$work" "$$work" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/write"; \
  CK_FB=$$name ./ck run "$$work/write" > "$$work/result" & writer=$$!; exec 8>"$$work/resume"; \
  handle=$$(od -An -tu8 "$$work/key" | tr -d '[:space:]'); \
  note_handle=$$(od -An -tu8 "$$work/note" | tr -d '[:space:]'); \
  inspect_cell() { printf 'region("%s") %s inspect-cell-writes %s\n' "$$name" "$$1" "$$2" | ./ck text nums/ask.ck; }; \
  inspect_cell "$$handle" '{.when .trail-index, .who .program blueprint, .how, .why .checkpoints .0 blueprint}' > "$$work/cells"; \
  inspect_cell "$$note_handle" '{.when .trail-index, .who .program blueprint, .how, .why blueprint}' >> "$$work/cells"; \
  printf '0\thold\t(reflect.was-empty)\tchoice\n3\thold\t(reflect.undo-hold 61)\tchoice\n1\thold\t(reflect.was-empty)\treflect.undo-context\n2\tnote\t(reflect.keep-note 97)\tb.missing\n4\thold\t(reflect.undo-hold 97)\treflect.undo-context\n' | cmp - "$$work/cells" || { cat "$$work/cells"; exit 1; }; \
  printf 'region("%s") %s inspect-writes {.when .previous-writes, .who .program blueprint, .how .first-word, .how .word-count, .why .checkpoints .0 blueprint}\n' "$$name" "$$handle" | ./ck text nums/ask.ck > "$$work/pending"; \
  printf '2\tstore\t0\t1\tchoice\n3\tcas\t0\t1\tchoice\n4\tstore\t4\t3\tchoice\n' | cmp - "$$work/pending" || { cat "$$work/pending"; exit 1; }; \
  produced=$$(od -An -tu8 "$$work/value" | tr -d '[:space:]'); \
  expression=$$(od -An -tu8 "$$work/expression" | tr -d '[:space:]'); \
  producer() { printf 'region("%s") %s inspect-node inspect-producer %s\n' "$$name" "$$produced" "$$1" | ./ck text nums/ask.ck; }; \
  producer '{.where .handle, .what .value}' > "$$work/producer"; \
  producer 'inspect-producer .what .value' >> "$$work/producer"; \
  printf '%s\t(8273421 + 351642)\n(join (blueprint (quote (1 + 2))) (tuple 8273421 351642))\n' "$$expression" | cmp - "$$work/producer" || { cat "$$work/producer"; exit 1; }; \
  printf 'region("%s") 42 inspect inspect-producer\n' "$$name" | ./ck text nums/ask.ck > "$$work/bare"; test ! -s "$$work/bare"; \
  printf '(seq (step (read (file "nums/ask-libs.ck"))) (step (read (file "region/all.ck"))) (part.load (read (file "nums/query.ck"))) (fb.watch "%s") (bin.write (q.go (quote (q.inspect-node)) %s)))' "$$name" "$$produced" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/save"; \
  ./ck text "$$work/save" > "$$work/report"; \
  from_report() { printf 'region("%s") "%s/report" open inspect-producer .where .handle\n' "$$name" "$$work" | ./ck text nums/ask.ck; }; \
  from_report > "$$work/active"; printf '%s\n' "$$expression" | cmp - "$$work/active"; \
  printf resume >&8; exec 8>&-; wait "$$writer"; writer=; \
  sed -n 's/^node //p' "$$work/result" | ./ck text lens/show-canonical.ck lens/all.ck > "$$work/answer"; \
  set -- $$(sed -n 's/^(list \(.*\))$$/\1/p' "$$work/answer"); test "$$#" = 7 && test "$$3" = 42 && test "$$6" = 0 && test "$$7" = 97 || exit 1; \
  printf 'region("%s") %s inspect-writes\n' "$$name" "$$2" | ./ck text nums/ask.ck > "$$work/rolled"; test ! -s "$$work/rolled"; \
  inspect_cell "$$2" "" > "$$work/restored"; test ! -s "$$work/restored"; \
  from_report > "$$work/expired"; test ! -s "$$work/expired"; \
  inspect_room() { printf 'region("%s") %s inspect-node %s\n' "$$name" "$$1" "$$2" | ./ck text nums/ask.ck; }; \
  inspect_room "$$1" '{.who .program, .when .writes, .how .layout, .how .capacity, .how .last-writer blueprint}' > "$$work/rooms"; \
  inspect_room "$$2" '{.who .program, .when .writes, .how .layout, .how .capacity, .how .last-writer blueprint, .how .last-writer .4}' >> "$$work/rooms"; \
  for invalid in "$$4" "$$5"; do inspect_room "$$invalid" '{.what .form, .when, .how}' >> "$$work/rooms"; done; \
  reference_writer=$$(printf 'region("%s") %s record("nodes") .by\n' "$$name" "$$2" | ./ck text nums/ask.ck); test -n "$$reference_writer"; \
  printf '(take list 5)\t0\tlist\t5\ttake\n%s\t2\tlist\t13\tcas\t%s\nroom\t(b.missing)\t(b.missing)\nroom\t(b.missing)\t(b.missing)\n' "$$reference_writer" "$$3" | cmp - "$$work/rooms" || { cat "$$work/rooms"; exit 1; }; \
  publish_key() { \
    $(call fb,drop $$name) >/dev/null; \
    printf '(tuple (handle "%s"))' "$$1" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/key.ck"; \
    CK_FB=$$name ./ck run "$$work/key.ck" > "$$work/posted" & publisher=$$!; wait "$$publisher"; \
    key=$$(sed -n 's/^node //p' "$$work/posted" | ./ck text lens/show-canonical.ck lens/all.ck | sed -n 's/^(list \([0-9]*\))$$/\1/p'); test -n "$$key"; \
    set -- $$(inspect_room "$$key" '{.where .collection, .where .process-id, .where .reclaims, .what .content}'); \
    test "$$#" = 5 && test "$$2" = "$$publisher" || exit 1; collection=$$1; reclaims=$$3; digest=$${5%\]}; \
  }; \
  guard_key() { inspect_room "$$key" "at-node(\"$$name\",$$key,$$collection,$$1,$$reclaims,\"$$2\") .what .value"; }; \
  publish_key six.left; original=$$key; old_collection=$$collection; old_pid=$$publisher; old_digest=$$digest; \
  printf '(seq (step (read (file "region/all.ck"))) (fb.watch "%s") (let beforeValue (fb.node %s) pauseHere (file "%s/resume") again (fb.watch "%s") (tuple beforeValue (fb.node %s))))' "$$name" "$$key" "$$work" "$$name" "$$key" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/remap"; \
  ./ck run "$$work/remap" > "$$work/seen" & writer=$$!; exec 8>"$$work/resume"; \
  publish_key six.next; test "$$original" = "$$key" && test "$$old_collection" = "$$collection" || exit 1; \
  printf resume >&8; exec 8>&-; wait "$$writer"; writer=; \
  sed -n 's/^node //p' "$$work/seen" | ./ck text lens/show-canonical.ck lens/all.ck > "$$work/sequence"; \
  printf '(list "six.left" "six.next")\n' | cmp - "$$work/sequence"; \
  guard_key "$$publisher" "$$digest" > "$$work/accepted"; printf 'six.next\n' | cmp - "$$work/accepted"; \
  guard_key "$$old_pid" "$$digest" > "$$work/stale"; guard_key "$$publisher" "$$old_digest" >> "$$work/stale"; test ! -s "$$work/stale"; \
  echo 'room and cell reflection: writes, notes, failed swap, rollback, invalid references and remapping agree with independent observations' )
endef

native-host: ck
	@$(observe_room_writes)
	@set -e; $(SAID) if [ -n "$$CK_IMAGES" ]; then export CK_IMAGES="$$CK_IMAGES/host"; mkdir -p "$$CK_IMAGES"; fi; if ./ck text ground/paths.ck ground/for-host.ck | grep -Fxq ground/host-refused.ck; then \
	    work=$(scratch_dir); name=/ck.channel.$$$$; over() { $(call fb,drop $$name) 2> /dev/null || :; rm -rf "$$work"; }; \
	    as="env CK_SHARE=$$name CK_SHARE_BYTES=67108864 CK_MEMORY_BYTES=268435456 ./ck run ground/member-channel.ck"; \
	    words() { printf %s "$${1#* }" | ./ck text lens/show-canonical.ck lens/all.ck; }; \
	    ( mkdir "$$work/writer"; $(call fixture_worker,$$work/writer); for role in receiver victim poster leaver sender answers asks tells heir; do stored "$$(printf '(seq (note "role" "%s") (note "left" "%s") (note "park" "%s") (note "after" "%s"))' $$role "$$work/left" "$$work/park" "$$work/after")" "$$work/$$role"; done ); mkfifo "$$work/left" "$$work/park" "$$work/after"; \
	    mkfifo "$$work/ready"; heard_event() { event=$$(dd bs=1 count=1 <&8 2>/dev/null); [ "$$event" = "$$1" ] || { echo "channel: expected $$1, received $$event"; exit 1; }; }; \
	    $$as "$$work/receiver" $(MEMBER) 7>"$$work/ready" > "$$work/heard" 2>&1 & receiver=$$!; exec 8<"$$work/ready"; heard_event r; \
	    $$as "$$work/victim" $(MEMBER) 7>"$$work/ready" > /dev/null 2>&1 & victim=$$!; heard_event v; \
	    for k in 1 2 3; do $$as "$$work/poster" $(MEMBER) 7>"$$work/ready" > "$$work/posted.$$k" 2>&1 & eval "q$$k=$$!"; done; \
	    heard_event p; heard_event p; heard_event p; printf posted > "$$work/after"; \
	    $$as "$$work/sender" $(MEMBER) 7>"$$work/ready" > "$$work/sent" 2>&1 & sender=$$!; heard_event s; exec 8<&-; \
	    wait $$q1 || :; wait $$q2 || :; wait $$q3 || :; \
	    left=$$($$as "$$work/leaver" $(MEMBER) 2>&1) || :; { printf left > "$$work/left"; } & told=$$!; wait $$sender || :; kill $$told 2> /dev/null || :; sent=$$(cat "$$work/sent"); kill -9 $$victim 2> /dev/null || :; wait $$victim 2> /dev/null || :; \
	    wait $$receiver || :; heard=$$(cat "$$work/heard"); posted=$$(cat "$$work/posted.1" "$$work/posted.2" "$$work/posted.3"); stands=no; ! $(call shown,$$name) > /dev/null 2>&1 || stands=yes; \
	    $$as "$$work/answers" $(MEMBER) 7>"$$work/ready" > "$$work/answered" 2>&1 & answers=$$!; exec 8<"$$work/ready"; heard_event a; \
	    $$as "$$work/asks" $(MEMBER) 7>"$$work/ready" > /dev/null 2>&1 & asks=$$!; heard_event q; printf posted > "$$work/left"; heard_event r; \
	    tells=$$($$as "$$work/tells" $(MEMBER) 2>&1) || :; kill -9 $$asks 2> /dev/null || :; wait $$asks 2> /dev/null || :; \
	    $$as "$$work/heir" $(MEMBER) 7>"$$work/ready" > "$$work/inherited" 2>&1 & heir=$$!; heard_event h; exec 8<&-; printf in > "$$work/left"; wait $$answers || :; \
	    { printf replied > "$$work/after"; } & told=$$!; wait $$heir || :; kill $$told 2> /dev/null || :; answered=$$(cat "$$work/answered"); inherited=$$(cat "$$work/inherited"); over; \
	    for got in "$$tells" "$$answered" "$$inherited"; do case "$$got" in 'node (#16 (#16) '*) ;; *) echo "channel: a member after a killed one found: $$(words "$$got")"; exit 1;; esac; done; \
	    [ "$$(printf '%s\n' "$$posted" | grep -c '^node (#16 (#16) ')" = 3 ] || { echo "channel: the three senders to one inbox found: $$posted"; exit 1; }; \
	    case "$$left" in "nothing "*) ;; *) echo "channel: a member that received from its empty inbox answered: $$left"; exit 1;; esac; \
	    case "$$sent" in 'node (#16 (#16) '*) ;; *) echo "channel: the sender found: $$(words "$$sent")"; exit 1;; esac; \
	    case "$$heard" in 'node (#16 (#16) '*) ;; *) echo "channel: the receiver found: $$(words "$$heard")"; exit 1;; esac; \
	    [ $$stands = no ] || { echo "channel: the substrate outlived its members"; exit 1; }; \
	    echo "channel: one member sent handles to another process, which was served them between the steps of a recursion it walked and read each node where its sender made it: every case made again from its parts answered the handle that was sent, a node of the receiver's own lane came back to it, and a recipe that was carried was called; a letter that waited while a choice was open was served when it closed, and receiving a wide node took the steps a small one takes; three members put a letter each before the receiver looked, none was told full, each was answered at the lane the channel named and woken by the bell it slept on; two posts for a killed member were returned on successive empty receives, and refilling an opened slot kept delivery in order; a fourth letter with the inbox and both posts occupied, an empty inbox, a member that left, one the host killed, a lane nobody claimed, a handle not settled and one the receiver may not see were each refused with their note or their fault; a member that took the lane of a killed one was given neither the letter left in its inbox nor the reply to it, and the replier was told it had left"; fi; \
	  roomi=$(scratch_dir); room1=$$(./ck run ground/door-room.ck 2>&1); room2=$$(CK_IMAGES="$$roomi" ./ck run ground/door-room.ck 2>&1); rm -rf "$$roomi"; \
	  case "$$room1" in 'node (#16 #33 #33 #33 #33 #33 #33 [#1 '*) ;; *) echo "door room: $$room1"; exit 1;; esac; \
	  [ "$$room1" = "$$room2" ] || { echo "door room: two processes opened the same doors, one from the start in use and one from a folder of no images, and made other nodes: $$room1 against $$room2"; exit 1; }; \
	  echo "door room: opening the host's doors makes nodes, none of them an address: the symbol door is called through its row of the head, the cells and the berth are noted as places; a note of the symbol word and an address resolved through the row are seen as addresses; two processes that open the same doors make the same nodes, one entering the start in use and one starting from no images"; \
	  case "$$(uname -m)" in arm64|aarch64|x86_64|amd64) deep=$$(sh -c 'ulimit -s 8192 2>/dev/null; exec ./ck run ground/deep-recursion.ck' 2>&1); \
	  [ "$$deep" = 'node (#16 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "deep recursion, started from a shell whose stack is 8 MiB: $$deep"; exit 1; }; \
	  echo "deep recursion: started from a shell whose stack is 8 MiB, forty recursions 25,000 deep have their binding looked at under the continuation within a quarter of the steps it counted, one 500,000 deep answers its depth, and one 150,000 deep answers its depth, asked again after it was given to the compiler, as the walker answered";; \
	  *) echo "deep recursion: no code is written for this host: not run";; esac; \
	  case "$$(uname -m)" in arm64|aarch64|x86_64|amd64) every=no; [ -z "$${CK_DEEP:-}" ] || every=yes; \
	  ( name=/ck.inspect.$$$$; observed=$(scratch_dir); trap '$(call fb,drop '$$name') >/dev/null 2>&1 || :; rm -rf "$$observed"' EXIT; \
	  rpath=$$(printf '(note "path-every" %s)' $$every | ./ck text lens/to-nodes.ck lens/all.ck | CK_FB=$$name ./ck run ground/running-path.ck /dev/stdin 2>&1); \
	  printf 'region("%s") saved("form-fallbacks") {.0, .1 listed, .2, .3, .4, .5}\n' "$$name" | ./ck text nums/ask.ck > "$$observed/events"; \
	  test -s "$$observed/events" || exit 1; \
	  awk -F'\t' 'BEGIN {OFS=FS} $$2=="0" {$$2="(b.missing)"} {print}' "$$observed/events" > "$$observed/want"; \
	  printf 'region("%s") inspect-declines {.when .step, .who, .where .offset, .how .told, .why .return-kind, .why .reason}\n' "$$name" | ./ck text nums/ask.ck > "$$observed/got"; \
	  cmp "$$observed/want" "$$observed/got" || exit 1; \
	  printf 'region("%s") 10000 record("nodes") {.bp, .by}\n' "$$name" | ./ck text nums/ask.ck > "$$observed/row"; \
	  printf 'region("%s") 10000 inspect-node {.what .form, .who .program}\n' "$$name" | ./ck text nums/ask.ck > "$$observed/report"; \
	  test -s "$$observed/row" && cmp "$$observed/row" "$$observed/report" || exit 1; \
	  printf 'region("%s") 0 inspect-node\n' "$$name" | ./ck text nums/ask.ck > "$$observed/zero" && test ! -s "$$observed/zero" || exit 1; \
	    [ "$$rpath" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	    || { echo "running path: $$rpath"; exit 1; }; \
	    echo "running path: a mark beneath a function that hands its answers on is put back between the answers as the walker does: six sets of cases (values that hold before, between and after their answers, generators that call themselves and computed values, static generators, roots that answer more than once and mark, called by the walker, and searches that call themselves, by number, by (self) or in turn with another, past a take, a bind, a note or a hold, and searches that answer at every level of a deep recursion, walked against flat ranges and compiled) under gathering, first, failing and holding consumers answered as walked with what they held, also under a choice of the walker; the consumers ran as code, the recipes that mark ran as code inside them and kept their marks across each answer without falling, while one that hands several answers to the walker itself and reads or writes a cell, by name, through a value it calls or by native, is refused and answers as walked, over 3000 rounds keeping no more nodes than the walker (within 8), and a search 200,000 calls deep declined to the walker instead of running off the stack, and a root whose answer stands on a note fell to the walker while a 3000-level marked chain stayed compiled; recursions 3,000 deep with an all or a note at every level answered as flat loops do, walked and compiled, holds put back and notes standing; and compiled leaves the same choices open as walked at every answer, over no answer, one, the last of several, a tail call, a cut, a recover, ranges, recursions and passed-on calls, with a host call after each; and a stored file was raised, printed and read back to its nodes with six recipes of the lens as code, none of which fell, while the four that write the print give several answers and note, and are refused; and a cut in a seq that is a body, in a let body, after a need that answers more than once, between the parts of a choice arm and in a first alternative beside others that answer more than once ran as code with the walker's answers, order and holds, under all, first and a counting consumer; and a recipe without code, walked hot inside an all over 400,000 values from -200,000, was given its code by the chooser the run asks while it runs (form/walked.ck, walked.during), its code answered in that run, and the run answered every value as the walker does; and 12 recipes drawn from six writes on two cells in three places (all 216 in the deep run) answered as walked, called from outside by readers that look or write a value of their own at each answer, and inside one code by readers that write a new value, the value already there and both cells, under all, first and count; and a byte past the end that an answer does not need changed no answer, and answers given before a decline were counted once; and a recipe that calls itself and holds on one choice, and a loop of 400 rows with a path inside a path begun at 18 places, left each cell as the walker does; and a recipe that notes at each of three answers is refused code of its own, and gathered inside the code of another it kept every note when the nodes made after them were given back, over five sizes; and code, a handle and a faster form made in the turns of a loop, and those of a path that failed, name afterwards what they name when walked, and rooms taken in the turns of a loop lie where they lie when walked; and loops that bind 88 to 95 names keep nothing of what a turn drops; and the cell of node makes with the leaf it holds after a fail gave another its handle, code that ends leaves its place to the next, and a room names who wrote it before the path that failed, and a room that a failed path noted stands with the note");; esac; \
	  case "$$(uname -m)" in arm64|aarch64) ndoor=$$(./ck run ground/node-door.ck 2>&1); \
	    [ "$$ndoor" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	    || { echo "node door: the tables put by the leaf of word-table, a planted leaf seen, the cell put back, then the flows: $$ndoor"; exit 1; }; \
	    nrest=$$(printf '(seq (note "ground.node-held-at-rest" yes) (hold node (pack code (tuple 225 0 128 210 192 3 95 214))) (first (choice (seq (tuple 9901 (tuple 9902 9903)) (fail)) (tuple 9904 9905))))' | ./ck text lens/to-nodes.ck lens/all.ck | CK_NO_BOOT=1 ./ck run ground/node-door.ck /dev/stdin 2>&1); \
	    [ "$$nrest" = 'node #33' ] || { echo "node door: a leaf a start file holds in the cell of node, after the start came to rest: $$nrest"; exit 1; }; \
	    echo "node door: a loop that calls past the depth it places in line answers, run as machine code, as the walker does, where the function there answers a number and where it hands back a parameter; 9,000 nodes made under choices, put in the table by content by the seed's leaf of word-table (store.table-op) as fails give back and the table grows, are each found again by the C's make and by store.content-of; the newest taken out of the settled table and put back leave it as it was, and none of them is left while out; a planted leaf that masks with half the table is seen, and the cell holds the seed's leaf again; loops whose values are yes and no, through arms, lets, negation and callees, are compiled by the loop path, ask nothing and answer as the walker, and a truth computed and handed to a callee that loops is compiled by the loop path and answers as the walker; planted leaves whose only ask is a load or a store on their normal path are seen, as the seed build and the remade lane leaf refuse (form/bare-leaf.ck), and the leaf of word-table as base.floor writes it asks a load or a store only on a cold path, and otherwise only to hand back; four flows answered alike with the C's make, with store.make held in the cell of node as the seed's compiler (base.floor) writes it, with the C again, and with a maker that asks the bootstrap to store into the working index before its last act (declined, nothing made by the asking), one of them swapping in the middle; a planted maker that skips the working index seen; a leaf that a start file holds in the cell of node is found again once the start has come to rest and its code was let go";; esac; \
	  vregs=$$(./ck run ground/vector-regs.ck 2>&1); \
	  case "$$vregs" in 'node #33') echo "vector registers: scalar SSE and half conversion match Form, and changed bindings decline";; 'node (#16 (#16) #33 #33 #33 #33 '*) echo "vector registers: f32.dot as emit.floor compiles it, its sum held in a saved vector register, answers as the walker and as the leaf written by hand over rows of 0, 1, 2, 5 and 9 columns; the sum over rows, held across the call, and eleven values alive at once, some in slots and some read as integers, answer as the walker; a callee that does not put the saved registers back is seen";; \
	    'node [#2 6e6f742d61617263683634]') echo "vector registers: no native backend for this target";; \
	    *) echo "vector registers: the cases that differ, then a saved vector register in the code, a value kept in a slot, a planted callee that is a change, and that it is seen: $$vregs"; exit 1;; esac; \
	  cname=$$(CK_NO_BOOT=1 CK_IMAGES= ./ck run ground/content-name.ck 2>&1); \
	  [ "$$cname" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] || { echo "content name: $$cname"; exit 1; }; \
	  named=$(scratch_dir); CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/content-store.ck > "$$named/store"; \
	  cindex=$$(CK_NO_BOOT=1 CK_IMAGES= ./ck run ground/content-found.ck < "$$named/store" 2>&1); \
	  case "$$(uname -m)" in x86_64) compiler=ground/compile-unary-x86.ck;; *) compiler=form/compile.aarch64.ck;; esac; \
	  ccode=$$(CK_NO_BOOT=1 CK_IMAGES= ./ck run ground/content-found.ck "$$compiler" < "$$named/store" 2>&1); rm -rf "$$named"; \
	  [ "$$cindex" = 'node (#16 (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33) #32)' ] \
	  || { echo "content index, its definitions found by their content: $$cindex"; exit 1; }; \
	  [ "$$ccode" = 'node (#16 (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33) #33)' ] \
	  || { echo "content index, its definitions found by their content and index.find compiled: $$ccode"; exit 1; }; \
	  echo "content name: a definition's identity is the id of its recipe with what it calls named by their identities and a group that calls itself named whatever its order (form/content-name.ck); the content index's definitions, stored by identity, are found by it in a fresh process and answer as read from their files, walked and with index.find compiled"; \
	  ci=$(scratch_dir); mkdir -m 700 "$$ci/d" "$$ci/i"; \
	  for k in 1 2 3; do cisaved=$$(CK_NO_BOOT=1 CK_DIGESTS="$$ci/d" CK_IMAGES="$$ci/i" ./ck run ground/index-start.ck region/places.ck region/index.ck 2>&1); done; rm -rf "$$ci"; \
	  [ "$$cisaved" = 'node (#16 [#4 02] [#4])' ] || { echo "content index: a whole start under the saver's refusal was not saved and entered: $$cisaved"; exit 1; }; \
	  echo "content index: region/index.ck finds every node of a run by its content as the bootstrap does, enters one, plants a wrong entry and names it; the bootstrap's make finds what Form entered; the saver refuses a start whose bindings' entries are not found as themselves, and a whole one is still saved and entered"; \
	  hchoosergap=$$(./ck run ground/hot-chooser-gap.ck 2>&1); \
	  [ "$$hchoosergap" = 'node (#16 (#16) #33 #33)' ] \
	  || { echo "hot-chooser: $$hchoosergap"; exit 1; }; \
	  echo "hot-chooser: the decision and the recorded choice agree with the reference below, at and above each heat. The lean-swap comparison exercises the selected code"; \
	  sbi=$(scratch_dir); $(call begun,"$$sbi"); sbound=$$(CK_IMAGES="$$sbi" CK_MEMORY_BYTES=67108864 ./ck run ground/store-bounded.ck 2>&1) || :; rm -rf "$$sbi"; \
	  [ "$$sbound" = '$(STORE_BOUNDED_WANT)' ] \
	  || { echo "store bounded: $$sbound"; exit 1; }; \
	  echo "store bounded: with 64 MiB a loop with no choice open counted 1,500,000 rounds and answered what the rule of its short count gives, the nodes in use within twice what stood before it; a loop of 150,000 rounds under each of three alternatives of an all kept the nodes within twice what stood when the alternative began, and what it bound before; a cell written under a choice and then failed had its earlier value back; a binding, the frames of a deep recursion, a cell and a note found again by their keys' content, a handle kept as a number, an id and a recovered fault held what they held through it"; \
	  clock=$$(./ck run ground/profile-clock.ck); test "$$clock" = '$(PROFILE_WANT)' || { echo "elapsed-time counters: $$clock"; exit 1; }; \
	  cpus=$$(uname -m); $(start_keep); \
	  ( $(SAID) name=/ck.askpin.$$$$; asker=/ck.askpin.asker.$$$$; \
	    CK_MEMORY_BYTES=134217728 CK_FB=$$name ./ck run $(HELD) > /dev/null 2>&1 & run=$$!; trap 'kill -9 $$run 2> /dev/null || :; $(call fb,drop '$$name') > /dev/null 2>&1 || :' EXIT; $(up); \
	    got=$$(printf '%s\n(add 1 2)\n' "$$name" | CK_FB=$$asker ./ck text region/ask.ck region/all.ck | tr -d '\n'); \
	    out=$$($(call fb,show $$asker) 2>/dev/null | grep '^outcome'); $(call fb,drop $$asker) >/dev/null 2>&1 || true; \
	    kill -9 $$run 2> /dev/null || true; wait $$run 2> /dev/null || true; $(call fb,drop $$name) >/dev/null 2>&1 || true; \
	    [ "$$got" = '(list "node" 3)' ] || { echo "live-fb-ask: expected (list \"node\" 3), got '$$got'"; exit 1; }; \
	    echo "$$out" | grep -q 'node' || { echo "live-fb-ask: asker FB outcome missing node ($$out)"; exit 1; }; \
	    echo "live-fb-ask: region/ask over region/all on Linux answered (list \"node\" 3) for (add 1 2); asker FB carries node (no *.image)"; ); \
	  ( $(SAID) name=/ck.estim.$$$$; \
	    estim=$$(CK_FB=$$name ./ck run ground/estimate-walk-or-emit.ck 2>&1); \
	    out=$$($(call fb,show $$name) 2>/dev/null | grep '^outcome'); estep=$$($(call fb,show $$name) 2>/dev/null | awk '/^frame/{print $$6; exit}'); \
	    declines=$$(printf 'region("%s") saved("form-fallbacks") | count\n' "$$name" | CK_NO_BOOT=1 ./ck text nums/ask.ck); \
	    $(call fb,drop $$name) >/dev/null 2>&1 || true; \
	    [ "$$declines" = 0 ] || { echo "estimate: watched recursion and answer printing recorded $$declines declines"; exit 1; }; \
	    [ "$$estim" = 'node (#16 [#2 77616c6b] ^1 ^1 [#2 656d6974] ^2 #33 [#4 6d1a] #33)' ] \
	      || { echo "estimate: walk-vs-emit pin moved ($$estim)"; exit 1; }; \
	    echo "$$out" | grep -q 'emit' || { echo "estimate: framebuffer outcome missing emit evidence ($$out)"; exit 1; }; \
	    [ "$${estep:-0}" -gt 0 ] || { echo "estimate: framebuffer left no step row"; exit 1; }; \
	    echo "estimate: shape+heat decides walk/walk/walk/emit/emit; fib 20 agrees under heat (6765); fib shape meets min; FB $$estep steps"; ); \
	  ( $(SAID) name=/ck.heatpol.$$$$; \
	    heatpol=$$(CK_FB=$$name ./ck run ground/heat-default-policy.ck 2>&1) || { echo "heat-policy: $$heatpol"; $(call fb,drop $$name) >/dev/null; exit 1; }; \
	    out=$$($(call fb,show $$name) 2>/dev/null | grep '^outcome'); hstep=$$($(call fb,show $$name) 2>/dev/null | awk '/^frame/{print $$6; exit}'); \
	    $(call fb,drop $$name) >/dev/null 2>&1 || true; \
	    [ "$$heatpol" = 'node (#16 [#4 06] #33 #33 #33 [#4 64] ^2 #33 [#2 77616c6b] ^3 #32 #33 (#16 [#4 01] ^2 ^3) [#2 6c616e65])' ] \
	      || { echo "heat-policy: default-lane pin moved ($$heatpol)"; exit 1; }; \
	    echo "$$out" | grep -q 'lane' || { echo "heat-policy: framebuffer outcome missing lane evidence ($$out)"; exit 1; }; \
	    echo "$$out" | grep -q 'walk' || { echo "heat-policy: framebuffer outcome missing walk evidence ($$out)"; exit 1; }; \
	    [ "$${hstep:-0}" -gt 0 ] || { echo "heat-policy: framebuffer left no step row"; exit 1; }; \
	    echo "heat-policy: lane crystallizes hot mid (answer 6); count stays 100 after; shape-1 stays walk/skip; FB $$hstep steps"; ); \
	  ( $(SAID) name=/ck.heatopt.$$$$; \
	    heatopt=$$(CK_FB=$$name ./ck run ground/heat-opt-fold.ck 2>&1); \
	    out=$$($(call fb,show $$name) 2>/dev/null | grep '^outcome'); ostep=$$($(call fb,show $$name) 2>/dev/null | awk '/^frame/{print $$6; exit}'); \
	    $(call fb,drop $$name) >/dev/null 2>&1 || true; \
	    [ "$$heatopt" = 'node (#16 [#4 0f] #33 #33 #33 (#16 [#2 636667] #33) [#2 6c616e65] [#4 03] #33 (#46 [#4 01] [#4 02]) #33 #33 [#2 756e626f78] #33 [#2 756e726f6c6c] #33 [#2 726567] #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 (#47 [#4] (#35 [#3])) #33 ^14 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 (#47 [#4 07] ^14) #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 (#47 [#4 04] ^14) #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 (#46 ^5 ^14) #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #32 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #32 #33 #32 #32 #33 #32 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #32 #33 #33 #32 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	      || { echo "heat-opt: fold pin moved ($$heatopt)"; exit 1; }; \
	    echo "$$out" | grep -q 'cfg' || { echo "heat-opt: framebuffer outcome missing cfg evidence ($$out)"; exit 1; }; \
	    [ "$${ostep:-0}" -gt 0 ] || { echo "heat-opt: framebuffer left no step row"; exit 1; }; \
	    echo "heat-opt: factor-base overflow domain keep; FB $$ostep steps"; ); \
	  ( $(SAID) name=/ck.heatcare.$$$$; asker=/ck.heatcare.asker.$$$$; \
	    answers=$$(mktemp "$$PWD/.ck-heatcare.XXXXXX"); CK_MEMORY_BYTES=268435456 CK_FB=$$name ./ck run ground/heat-care.ck > "$$answers" 2>&1 & run=$$!; \
	    trap 'kill -9 $$run 2> /dev/null || :; $(call fb,drop '$$name') > /dev/null 2>&1 || :; rm -f "'$$answers'"' EXIT; $(up); \
	    n=0; while :; do got=$$(printf '%s\n(held heat.board)\n' "$$name" | CK_FB=$$asker ./ck text region/ask.ck region/all.ck | tr -d '\n'); \
	      aout=$$($(call fb,show $$asker) 2>/dev/null | grep '^outcome'); $(call fb,drop $$asker) >/dev/null 2>&1 || true; \
	      case "$$got" in '(list "node" (list (list'*) break;; esac; n=$$((n+1)); [ $$n -gt 200 ] && break; sleep 0.05; done; \
	    care() { printf '%s\n%s\n' "$$name" "$$1" | ./ck text region/ask.ck region/all.ck | tr -d '\n'; }; \
	    report=$$(care '(held heat.report)'); printf '%s\n' "$$report" | grep -q '"decision" "optimized" "class" "cfg" "calls" .*"nodes" .*"retry-at" 0 "installed" 1' || { echo "heat-care: $$report"; exit 1; }; \
	    [ "$$(care '(host.named-call "getpid" (tuple))')" = "(list \"node\" $$run)" ] && [ "$$(care '(host.named-call "close" (tuple -1))')" = '(list "fault" "irreversible")' ] || { echo "heat-care: host row boundary"; exit 1; }; \
	    ended=$$(printf '%s\n(note "care-end" yes)\n' "$$name" | ./ck text region/ask.ck region/all.ck | tr -d '\n'); \
	    case "$$ended" in '(list "node"'*) ;; *) echo "heat-care: the run did not take care-end ($$ended)"; exit 1;; esac; \
	    wait $$run || :; \
	    final=$$(tr -d '\n' < "$$answers"); out=$$($(call fb,show $$name) 2>/dev/null | grep '^outcome'); cstep=$$($(call fb,show $$name) 2>/dev/null | awk '/^frame/{print $$6; exit}'); \
	    $(call fb,drop $$name) >/dev/null 2>&1 || true; rm -f "$$answers"; \
	    [ "$$got" = '(list "node" (list (list "crystallize" "cfg" yes)))' ] \
	      || { echo "heat-care: live board ask moved ($$got)"; exit 1; }; \
	    echo "$$aout" | grep -q 'node' || { echo "heat-care: asker FB outcome missing node ($$aout)"; exit 1; }; \
	    [ "$$final" = 'node (#16 [#4 0f] (#16 [#2 636667] #33) [#2 6c616e65] (#16 (#16 [#2 6372797374616c6c697a65] ^3 #33)))' ] \
	      || { echo "heat-care: parked crystallize pin moved ($$final)"; exit 1; }; \
	    echo "$$out" | grep -q 'crystallize' || { echo "heat-care: framebuffer outcome missing crystallize evidence ($$out)"; exit 1; }; \
	    [ "$${cstep:-0}" -gt 0 ] || { echo "heat-care: framebuffer left no step row"; exit 1; }; \
	    echo "heat-care: live ask of heat.board while crystallize parks returns crystallize/cfg/yes; care-end finishes; FB $$cstep steps"; ); \
	  ( $(SAID) name=/ck.lean.$$$$; said=$$(mktemp "$$PWD/.ck-lean.XXXXXX"); \
	    CK_MEMORY_BYTES=536870912 CK_FB=$$name ./ck run ground/lean-swap.ck > /dev/null 2> "$$said" & run=$$!; \
	    trap 'kill -9 $$run 2> /dev/null || :; $(call fb,drop '$$name') > /dev/null 2>&1 || :; rm -f "'$$said'"' EXIT; $(up); \
	    gone() { echo "lean-swap: the run ended $$1, saying: $$(tr '\n' ' ' < "$$said" | cut -c1-400)" >&2; exit 1; }; \
	    ask() { printf '%s\n%s\n' "$$name" "$$1" | ./ck text region/ask.ck region/all.ck 2> /dev/null | tr -d '\n'; }; \
	    got() { until a=$$(ask "$$1"); case "$$a" in '(list "nothing"'*) false;; *) true;; esac; do kill -0 $$run 2> /dev/null || gone "before $$1 held anything"; sleep 0.02; done; printf %s "$$a"; }; \
	    told() { a=$$(ask "$$1"); case "$$a" in '(list "node"'*) ;; *) kill -0 $$run 2> /dev/null || gone "before it took $$1"; echo "lean-swap: $$1 answered '$$a'"; exit 1;; esac; }; \
	    round() { r=$$(got "$$1"); r=$${r#'(list "node" '}; r=$${r%')'}; }; \
	    at() { ask '(held (join lean.at (tuple ground.lean-fold)))'; }; \
	    till() { local what=$$1 from= k=0; shift; until "$$@"; do kill -0 $$run 2> /dev/null || gone "while waiting: $$what"; k=$$((k+1)); \
	      if [ $$((k % 20)) = 0 ]; then round '(held "lean-i")'; [ -n "$$from" ] || from=$$r; [ "$$r" -le $$((from + 200)) ] || { echo "lean-swap: $$what, 200 rounds on"; exit 1; }; fi; sleep 0.02; done; }; \
	    phase() { [ "$$(ask '(held lean.phase)')" = "(list \"node\" \"$$1\")" ]; }; \
	    lean() { [ "$$(at)" = '(list "node" "lean")' ]; }; \
	    chosen() { chose=$$(ask '(held "lean-chose")'); case "$$chose" in '(list "node" (list))'|'(list "nothing"'*) false;; *) true;; esac; }; \
	    moved() { [ "$$(got '(held lean.looked)')" != "$$looked" ]; }; \
	    served() { local from=; until round '(if (if ((held "lean-busy") = 1) (if ((held "lean-at-start") = "lean") ((held "lean-turned") = "") no) no) (seq (note "lean-served" (held "lean-i")) (lean.off (quote (list ground.lean-fold))) yes) (held "lean-i"))'; [ "$$r" = yes ]; do \
	      [ -n "$$from" ] || from=$$r; [ "$$r" -le $$((from + 200)) ] || { echo "lean-swap: no call that began in the lean form was running when it was asked to swap back, 200 rounds on"; exit 1; }; sleep 0.02; done; \
	      round '(held "lean-served")'; j=$$r; until round '(held "lean-i")'; [ "$$r" != "$$j" ]; do sleep 0.02; done; \
	      [ "$$(got '(held (join lean.mode (all (held "lean-served"))))')" = '(list "node" (list "lean" "full"))' ] || { told '(lean.use (quote (list ground.lean-fold)) "lean")'; false; }; }; \
	    till "with no part named, the chooser gave the loop no lean form" lean; \
	    till "the chooser's choice was not noted" chosen; told '(lean.off (quote (list ground.lean-fold)))'; looked=$$(got '(held lean.looked)'); \
	    till "with the full form asked for, the chooser did not look again" moved; asked=$$(at); \
	    told '(note "lean-cmd" "on")'; \
	    till "the making did not end" phase made; \
	    told '(lean.off (quote (list ground.lean-fold)))'; told '(note "lean-cmd" "settle")'; \
	    till "a swap back asked between the making and the landing was not held" phase withdrawn; \
	    during_make=$$(at); \
	    told '(note "lean-cmd" "on")'; till "the second making did not end" phase made; told '(note "lean-cmd" "settle")'; \
	    till "landed again, the loop was not given its lean form" lean; \
	    till "no request met a call that began in the lean form between two of its loop heads" served; \
	    i=0; while [ $$i -lt 24 ]; do i=$$((i+1)); w=lean; [ $$((i % 2)) = 0 ] && w=full; \
	      printf '%s\n%s\n' "$$name" "(lean.use (quote (list ground.lean-fold)) \"$$w\")" | ./ck text region/ask.ck region/all.ck > /dev/null 2>&1 & pid=$$!; \
	      perl -e 'select(undef, undef, undef, 0.005 + rand(0.15))'; kill -9 $$pid 2> /dev/null || :; wait $$pid 2> /dev/null || :; done; \
	    told '(lean.off (quote (list ground.lean-fold)))'; held_full=$$(at); \
	    external=$$(ask '(seq (note "lean-external" yes) (lean.free (quote (list ground.lean-fold))) (note lean.looked 0) (lean.tend))'); \
	    [ "$$external" = '(list "node" (list ground.lean-fold))' ] || { echo "lean-swap: external chooser answered $$external"; exit 1; }; \
	    till "released to the chooser, the loop was not given its lean form again" lean; \
	    told '(lean.off (quote (list ground.lean-fold)))'; told '(note "lean-stop" yes)'; \
	    wait $$run || gone "with $$? once asked to stop"; \
	    out=$$($(call fb,show $$name) 2>/dev/null | grep '^outcome' | sed 's/   (node.*//'); lstep=$$($(call fb,show $$name) 2>/dev/null | awk '/^frame/{print $$6; exit}'); \
	    $(call fb,drop $$name) >/dev/null 2>&1 || true; \
	    [ "$$chose" = '(list "node" (list ground.lean-fold))' ] && [ "$$asked" = '(list "node" "full")' ] && [ "$$held_full" = '(list "node" "full")' ] \
	      || { echo "lean-swap: what the chooser chose before any request, or the full form asked of it, moved ($$chose, $$asked, $$held_full)"; exit 1; }; \
	    [ "$$during_make" = '(list "node" "full")' ] \
	      || { echo "lean-swap: a swap back asked between the making and the landing did not leave the full form bound ()"; exit 1; }; \
	    case "$$out" in 'outcome  node (list '*' 0 0 '*' yes yes '*' "full" (list "lean" "full") (list ground.lean-fold) (list yes no 0) (list '*' '*'))') ;; \
	      *) echo "lean-swap: answers, effects or the forms bound moved ($$out)"; exit 1;; esac; \
	    [ "$${lstep:-0}" -gt 0 ] || { echo "lean-swap: framebuffer left no step row"; exit 1; }; \
	    echo "lean-swap: with no part named, the chooser read each binding's time in code and gave the loop's root its lean form (ground.lean-fold alone), looked again and left the full form in place once it was asked for, and gave the lean one again when the root was released to it; a round took $$(echo "$$out" | sed 's/.*(list \([0-9]*\) \([0-9]*\)))$$/\1 \2/' | awk '{ printf "%.1f ms in the full form and %.1f in the lean one", $$1 / 1e6, $$2 / 1e6 }'), a measure of this run that no expectation holds"; \
	    echo "lean-swap: lean, swapped back, lean and swapped back again with the same answers and effects; a swap back asked between the making and the landing was held, met at that state; the call running at a request began in the lean form and went on in the full one from its next loop head, inside that call, answering the same; 24 requests from a process killed at random left the form bound as the one noted; FB $$lstep steps"; ); \
	  ( $(SAID) name=/ck.stageestim.$$$$; \
	    stage=$$(CK_FB=$$name ./ck run ground/stage-estim.ck 2>&1); \
	    out=$$($(call fb,show $$name) 2>/dev/null | grep '^outcome'); sstep=$$($(call fb,show $$name) 2>/dev/null | awk '/^frame/{print $$6; exit}'); \
	    $(call fb,drop $$name) >/dev/null 2>&1 || true; \
	    [ "$$stage" = 'node (#16 [#2 77616c6b] ^1 [#2 656d6974] ^1 ^2 ^2 #33 #33 ^1 ^2 ^1 ^2)' ] \
	      || { echo "stage-estim: Form stage-folder pin moved ($$stage)"; exit 1; }; \
	    echo "$$out" | grep -q 'emit' || { echo "stage-estim: framebuffer outcome missing emit evidence ($$out)"; exit 1; }; \
	    echo "$$out" | grep -q 'walk' || { echo "stage-estim: framebuffer outcome missing walk evidence ($$out)"; exit 1; }; \
	    [ "$${sstep:-0}" -gt 0 ] || { echo "stage-estim: framebuffer left no step row"; exit 1; }; \
	    lane=$$($(call STAGE_DECIDE,500000000,1,0,500000000) 2>/dev/null); \
	    case "$$lane" in *656d6974*) ;; *) echo "stage-estim: lane STAGE_DECIDE missed emit ($$lane)"; exit 1;; esac; \
	    echo "stage-estim: estim.stage walk/walk/emit/walk/emit/emit; decide agrees; unit=mark-steps/mark; a run cool by walked steps is emit when code answered 4,000,000 of its uses, walk one short of that, and emit when it walked 500,000,000 steps fewer than begun plain, walk one short of that; the lane helper emits for a hot run that read keep.ck and answered nothing by code, as a run begun without the stage leaves; FB $$sstep steps"; ); \
	  ( $(SAID) d=$(scratch_dir); mkdir -m 700 "$$d/digests" "$$d/images"; name=/ck.sealgate.$$$$; \
	    seal=$$(CK_DIGESTS="$$d/digests" CK_IMAGES="$$d/images" CK_FB=$$name ./ck run ground/seal-kept-write.ck 2>&1); \
	    out=$$($(call fb,show $$name) 2>/dev/null | grep '^outcome'); sstep=$$($(call fb,show $$name) 2>/dev/null | awk '/^frame/{print $$6; exit}'); \
	    $(call fb,drop $$name) >/dev/null 2>&1 || true; \
	    case "$$seal" in \
	      'node (#16 [#2 73746f7265] [#2 736b6970] ^1 ^2 #33 #33 #33 #33 ('*) ;; \
	      *) echo "seal-gate: kept-write seal pin moved ($$seal)"; rm -rf "$$d"; exit 1;; \
	    esac; \
	    echo "$$out" | grep -q 'store' || { echo "seal-gate: framebuffer outcome missing store evidence ($$out)"; rm -rf "$$d"; exit 1; }; \
	    echo "$$out" | grep -q 'skip' || { echo "seal-gate: framebuffer outcome missing skip evidence ($$out)"; rm -rf "$$d"; exit 1; }; \
	    echo "$$out" | grep -q 'list' || { echo "seal-gate: framebuffer outcome missing load/recompile comparison ($$out)"; rm -rf "$$d"; exit 1; }; \
	    [ "$${sstep:-0}" -gt 0 ] || { echo "seal-gate: framebuffer left no step row"; rm -rf "$$d"; exit 1; }; \
	    starts=$$(ls "$$d"/digests-code/*-start 2>/dev/null | wc -l | tr -d ' '); \
	    probes=$$(ls "$$d"/digests-code/*-probe 2>/dev/null | wc -l | tr -d ' '); \
	    [ "$${starts:-0}" -ge 1 ] || { echo "seal-gate: the store path left no *-start (the run's own start leaves are kept or not by the same measured gate, so their number is not held), got $${starts:-0}"; rm -rf "$$d"; exit 1; }; \
	    [ "$${probes:-0}" = 0 ] || { echo "seal-gate: expected probes removed after measure/seal, got $${probes:-0}"; rm -rf "$$d"; exit 1; }; \
	    echo "seal-gate: store when load<recompile, skip when not; probes dropped; seal-last carries both costs; FB $$sstep steps"; \
	    rm -rf "$$d" ); \
	  if [ "$$(uname -s)" = Darwin ] && ./ck text ground/paths.ck ground/for-host.ck | grep -Fxq ground/native-add.ck; then \
	  home=$(scratch_dir); binary="$$home/ck"; trap 'rm -rf "$$home"' EXIT; mkdir "$$home/form"; cp form/print.ck "$$home/form/"; mkdir "$$home/ice"; cp ice/seed.ck "$$home/ice/"; cp ck "$$binary"; chmod +x "$$binary"; \
	  codesign -f -s - --options runtime --entitlements bootstrap/jit.entitlements "$$binary" 2>/dev/null; \
	  test "$$("$$binary" run ground/native-add.ck)" = 'node [#4 2a]'; \
	  echo "native: generated code and frames agree under the hardened runtime"; \
	  if ./ck text ground/paths.ck ground/for-host.ck | grep -Fxq ground/host-refused.ck; then \
	    for run in ./ck "$$binary"; do got=$$("$$run" run ground/host-refused.ck 2>&1); \
	      [ "$$got" = 'node (#16)' ] || { echo "host: cases that differ under $$run: $$got"; exit 1; }; done; \
	    echo "host: a file written and read back, a host callback, float and varying values answer the same by name, by address, through the berth and through a door cell, also under the hardened runtime"; \
	    for run in ./ck "$$binary"; do got=$$("$$run" run ground/threads.ck 2>&1); \
	      printf '%s\n' "$$got" | grep -Eqx 'node \(#16( #33)+\)' || { echo "threads: a case answered other than yes under $$run: $$got"; exit 1; }; \
	      printf '(note "inside-host" yes)' | ./ck text lens/to-nodes.ck lens/all.ck > "$$home/inside-host.ck"; ended=0; got=$$("$$run" run ground/threads.ck "$$home/inside-host.ck" 2>&1) || ended=$$?; \
	      [ "$$ended $$got" = '3 ck: the processor faulted outside any code a program gave it' ] || { echo "threads: a thread that faulted inside a function of the host did not end the process as the bootstrap ends it, under $$run: $$ended $$got"; exit 1; }; done; \
	    echo "threads: compiled leaves on a second thread answered as on the walker's, two ran beside the walker, one met a word the walker stored after its start, workers read and constructed nodes through the owning walker, compiled code boxed numbers and gathered on threads of their own as the walker does, and a processor fault came back as crash and was recovered, a leaf that ran its stack out left its head as it was laid and one that wrote into its head was refused by name, twice as many threads as the rooms hold at once were started and joined, and a thread that faulted inside a function of the host ended the process with the bootstrap's message, also under the hardened runtime (ground/threads.ck)"; fi; \
	else echo "native: hardened signing applies to native Darwin targets"; fi

# The first recorded page starts at byte 44. Its layout version follows the 16-byte identity prefix. The run has an image
# folder of its own, so its start saves an image and ends its walk done before the program's walk begins: the recording
# goes on to the end of the process, not to the first walk that is done. The observer (tools/fb.ck) refuses by name a
# frame past the end, a recording cut inside its first page, a planted layout version and a region that was dropped.
check-replay: ck
	@set -eu; d=$(scratch_dir); key=/ck.refusal.$$$$; trap '$(call fb,drop $$key) >/dev/null 2>&1 || :; $(leaves); rm -rf "$$d"' EXIT; \
	  printf '%s' '(seq (step (read (file "nums/ask-libs.ck"))) (nums.surprise (tuple "arg" each.offered 0 int "first")) (nums.surprise (tuple "arg" each.offered 0 int "next")) (nums.surprise (tuple "return" each.offered 0 int "other")) yes)' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/seen"; \
	  CK_FB="$$key" ./ck run "$$d/seen" >/dev/null; $(call fb,show $$key refusals) > "$$d/report"; \
	  grep -E '^refusal .*"arg".*\(list 2 "first"\)' "$$d/report" >/dev/null && grep -E '^refusal .*"return".*\(list 1 "other"\)' "$$d/report" >/dev/null || { cat "$$d/report"; exit 1; }; \
	  printf '(let inner {x | (let v (fault (tuple "boom" x)) v)} outer {y | (let w (call inner y) w)} (let a (call outer 5) a))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/read"; \
	  got=$$(CK_MEMORY_BYTES=67108864 CK_FB="$$key" ./ck run "$$d/read") && { echo "fault region: a program that faults answered '$$got'"; exit 1; }; $(call fb,show $$key) > "$$d/at"; \
	  reserved() { awk '/bytes reserved$$/ {print $$(NF-2); exit}' "$$1"; }; \
	  grep -A1 '^activation .*(fault (join list (all (choice "boom"' "$$d/at" | grep -qx '  arguments  5' && grep -q '^  frame .* let .*(call (arg 1n) 5)' "$$d/at" || \
	    { echo "fault region: after the answer line, the activation and the calls above it are not the faulting program's"; sed -n '/^activation/,/^cost/p' "$$d/at" | cut -c1-200; exit 1; }; \
	  for grown in '(let build {n acc | (if (n = 0) acc (call (self) (n - 1) (tuple n acc)))} (let pick (choice 1 2) (call build 100000000 (tuple pick))))' '(let build {n | (if (n = 0) 0 ((call (self) (n - 1)) + 1))} (call build 100000000))'; do \
	    printf '%s' "$$grown" | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/grows"; \
	    got=$$(CK_MEMORY_BYTES=134217728 CK_FB="$$key" ./ck run "$$d/grows" 2>&1) && { echo "fault region: a run past its allowance answered"; exit 1; }; $(call fb,show $$key) > "$$d/full"; $(call fb,drop $$key) >/dev/null 2>&1 || :; \
	    case "$$got" in 'fault (#16 [#2 66756c6c] '*) ;; *) echo "fault region: a run that filled its region under 128 MB did not say so: '$$got'"; exit 1;; esac; \
	    grep -Eq '^  (frame .*|x +)[(]call [(]self[)] [(]sub [(]arg 0n[)] 1[)]' "$$d/full" || { echo "fault region: the full region does not hold the calls it was in"; sed -n '/^activation/,/^cost/p' "$$d/full" | cut -c1-200; exit 1; }; \
	  done; \
	  printf '%s' '(let r {x | x} e (tuple "wide") (count (all (let k (range 0 100000000) (outside (bind e r))))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/wide"; \
	  got=$$(CK_MEMORY_BYTES=16777216 CK_FB="$$key" ./ck run "$$d/wide" 2>&1) && { echo "fault region: bindings from outside past the allowance answered"; exit 1; }; $(call fb,show $$key reason) > "$$d/wide-at"; $(call fb,drop $$key) >/dev/null 2>&1 || :; \
	  case "$$got" in 'fault (#16 [#2 66756c6c] [#2 6f757473696465] [#4 '*) ;; *) echo "fault region: bindings from outside that filled the region did not print full, outside and how many it held: '$$got'"; exit 1;; esac; \
	  grep -q '^  reason .*"full" "outside"' "$$d/wide-at" || { echo "fault region: the region they filled does not say that outside is full"; grep '^  reason' "$$d/wide-at"; exit 1; }; \
	  small=$$(reserved "$$d/at"); test "$$((small + 67108864))" -lt "$$(reserved "$$d/full")" || { echo "fault region: halving the allowance did not reduce the mapping"; exit 1; }; \
	  echo "fault region: smaller allowances reserve less address space and both faults retain their calls and arguments; bindings from outside that fill the region print full, outside and how many it held, and the region says so"
	$(verify_instrument)
	$(verify_forecast)
	@$(ends_started); name=/ck.check.$$$$; $(call fb,list) > /dev/null || exit 1; images=$(IMAGES); gate=$(scratch_dir); trap 'ends $$$$; $(leaves); rm -rf "$$images" "$$gate"' EXIT; mkfifo "$$gate/go"; printf '(seq (note "gate" (file "%s")) (step (read (file "%s"))))' "$$gate/go" "$(LONG)" | ./ck text lens/to-nodes.ck lens/all.ck > "$$gate/run.ck"; \
	  CK_IMAGES=$$images CK_FB=$$name ./ck run "$$gate/run.ck" > /dev/null & run=$$!; $(up); $(call fb,record $$name .ck-check.rec 5) > /dev/null & rec=$$!; until [ -s .ck-check.rec ]; do kill -0 $$rec 2>/dev/null || exit 1; sleep 0.05; done; printf x > "$$gate/go"; wait $$rec; \
	  replayed=$$($(call fb,play .ck-check.rec)); recorded=$$(printf "%s\n" "$$replayed" | grep -c '^frame '); \
	  frames_read=$$(printf '%s\n' 'lines raw frames | count' .ck-check.rec | ./ck text nums/ask.ck); \
	  [ "$$frames_read" = "$$recorded" ] && [ "$$recorded" -gt 0 ] || { echo "recording query read $$frames_read frames, replay saw $$recorded"; exit 1; }; \
	  frames=$$(printf "%s\n" "$$replayed" | grep -c moving); last=$$($(call fb,play .ck-check.rec -1) | grep '^outcome'); \
	  beyond=$$($(call fb,play .ck-check.rec 999999) 2>&1); head -c 100 .ck-check.rec > .ck-check.cut; cut=$$($(call fb,play .ck-check.cut) 2>&1); \
	  if printf '%s\n' 'lines raw frames' .ck-check.cut | ./ck text nums/ask.ck >/dev/null 2>&1; then echo "query accepted a truncated frame"; exit 1; fi; \
	  printf '\000\000\000\000' | dd of=.ck-check.rec bs=1 seek=60 conv=notrunc 2>/dev/null || exit 1; \
	  refused=$$($(call fb,play .ck-check.rec) 2>&1); status=$$?; $(call fb,drop $$name); gone=$$($(call fb,show $$name) 2>&1); rm -f .ck-check.rec .ck-check.cut; \
	  [ $$status = 2 ] && [ "$$refused" = 'fb: incompatible framebuffer layout' ] || { echo "framebuffer replay: $$refused"; exit 1; }; \
	  [ "$$beyond" = 'fb: no such frame in .ck-check.rec' ] && [ "$$cut" = 'fb: the recording is cut short: .ck-check.cut' ] && [ "$$gone" = "fb: no framebuffer named $$name" ] || \
	    { printf 'framebuffer replay: a frame past the end said "%s", a cut recording "%s", a dropped region "%s"\n' "$$beyond" "$$cut" "$$gone"; exit 1; }; \
	  case "$$last" in "outcome  node 2178309 "*"written by (add (call (self)"*) ok=1;; *) ok=0;; esac; \
	  if [ $$ok = 1 ] && [ $$frames -ge 2 ]; then echo "framebuffer: a second process recorded $$frames frames of a run in motion; the last holds the answer and its writer"; \
	  else echo "framebuffer: $$frames frames in motion; last frame says '$$last'"; exit 1; fi
	@set -eu; d=$(scratch_dir); name=/ck.record.$$$$; sub=/ck.members.$$$$; \
	  trap 'exec 8>&-; $(call fb,drop $$name) >/dev/null 2>&1 || :; rm -rf "$$d"' EXIT; \
	  export CK_SHARE_BYTES=268435456; mkfifo "$$d/in"; \
	  printf '(tuple "member result" 123 456)' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/result"; \
	  CK_SHARE=$$sub CK_FB=$$name ./ck run /dev/stdin $(MEMBER) < "$$d/in" > "$$d/holder" & holder=$$!; exec 8>"$$d/in"; $(call joined,$$sub); \
	  CK_SHARE=$$sub ./ck run "$$d/result" $(MEMBER) 8>&- > "$$d/peer"; \
	  { $(call fb,record $$name $$d/member.rec 120); } 8>&- > "$$d/record" & rec=$$!; \
	  until [ -s "$$d/member.rec" ]; do kill -0 $$rec 2>/dev/null || { cat "$$d/record"; exit 1; }; sleep 0.05; done; \
	  cat "$$d/result" >&8; exec 8>&-; wait $$holder; wait $$rec; cmp "$$d/holder" "$$d/peer"; \
	  $(call fb,play $$d/member.rec -1) > "$$d/play"; grep -q '^substrate ' "$$d/play"; \
	  grep -q '^outcome  node (list "member result" 123 456).*written by' "$$d/play" || { cat "$$d/play"; exit 1; }; \
	  echo "framebuffer replay recovered the shared answer and its writer after both members exited"

# The check has five parts, which the full run puts in lanes of their own: four rows of flows, and the component packages in
# every language.
check-held-back: held-back-flows held-back-stewards held-back-delivery held-back-accounts held-back-packages

# Each flow of the four groups is a target of its own, which the full run judges, times and keeps the verdict of alone. A group
# is its flows, one after another.
held-back-flows: flow-walker flow-held flow-rows flow-exchange flow-signed-controls flow-derivative
held-back-stewards: flow-stewardship flow-resume flow-dispatch flow-projection
held-back-delivery: flow-reconnection flow-render flow-translation-delivery
held-back-accounts: flow-participant-account flow-translation-reference flow-key-recovery

held-back-packages: ck $(KINDS)
	$(verify_mesh_views)
	$(verify_packages)

# region/leaves.ck runs a program and, at each addition and each fail of it, copies the used region twice and walks both
# copies down with the walker's two leaves, the seed's on one and the held on the other, comparing every byte after each
# return and restore. At its first eight states it also keeps a copy before and after the held restore leaf, and once the
# program is done restores the first by the recipe walk.restore, walked, its loads and stores sent to that copy, and holds
# the leaf's copy to it byte for byte. Both Darwin targets use their own
# calling leaves and the host constant rows. Beside six programs a fail is taken under a choice that a hold, notes,
# a room's byte, an act held back and a binding were made under, so each part the restore puts back is compared. The
# planted restore is compiled from walk.restore with walk.uncell doing nothing and stands on both compiled sides: they agree,
# and the walked recipe names it.
flow-walker: ck seed-run $(KINDS)
	@set -eu; $(SAID) d=$(scratch_dir); trap '$(leaves); rm -rf "$$d"' EXIT; export CK_IMAGES="$$d/images"; mkdir -p "$$CK_IMAGES"; $(call begun,"$$CK_IMAGES"); \
	  if [ "$$(uname -s)" = Darwin ]; then work="$$d"; \
	  for cpu in arm64 x86_64; do if ! arch -$$cpu /usr/bin/true 2>/dev/null; then continue; fi; $(darwin_test_runner); \
	  printf '%s\n' '(let r (take u8 8) set (store r 0 1 5) kept (seq (hold "probe.h" 0) (note "probe.n" 0) yes) (first (choice (seq (hold "probe.h" 1) (note "probe.n" 1) (note "probe.n" 2) (store r 0 1 9) (after {x | (note "probe.a" x)} 3) (bind #134960 {x | (x + 1)}) (fail)) (tuple (held "probe.h") (held "probe.n") (load r 0 1)))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/restores.ck"; \
	  set -- ground/recursion.ck ground/cut-through.ck ground/recover-through-all.ck ground/choice-reentered.ck ground/exhausted.ck ground/need-moves-on.ck "$$d/restores.ck"; \
	  { printf '%s\nice/seed.ck\n' "$$1"; shift; printf '%s\n' "$$@"; } | "$$runner" text region/leaves.ck >"$$d/comparisons.$$cpu" || { cat "$$d/comparisons.$$cpu"; exit 1; }; \
	  for p in ground/recursion.ck "$$@"; do grep -F "$$p: " "$$d/comparisons.$$cpu" | grep -Eq ": [1-9][0-9]* states, [0-9]+ skipped, walk.ret [1-9][0-9]*, walk.restore [1-9][0-9]*, walked [1-9][0-9]*, none differing$$" || { cat "$$d/comparisons.$$cpu"; exit 1; }; done; \
	  printf '%s\n' '(seq (if ((host-target) = amd64-sysv) (step (read (file "form/floor-x86.ck"))) (step (read (file "form/compile.aarch64.ck")))) (step (read (file "form/walk-eval.ck"))) (layer (seq (bind walk.uncell {t m | 0}) (bind walk.restore (child (bound walk.restore) 1 binding)))) (note form.took 0) (note form.fell 0) (note emit.walker-behind (tuple)) (note "leaves.planted-restore" (if ((host-target) = amd64-sysv) (x64.floor walk.restore 1) (emit.floor (op.spread {entry body sees | body} (bound walk.restore))))) (step (read (file "region/leaves.ck"))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/restore-planted.ck"; \
	  rc=0; printf '%s\nice/seed.ck\n' "$$d/restores.ck" | "$$runner" text "$$d/restore-planted.ck" >"$$d/restore-planted.out" 2>&1 || rc=$$?; \
	  { [ "$$rc" != 0 ] && grep -q 77616c6b65642d726573746f7265 "$$d/restore-planted.out"; } || { echo "walker: a restore compiled with walk.uncell doing nothing, on both compiled sides, was not named by the walked walk.restore: $$(head -c 300 "$$d/restore-planted.out")"; exit 1; }; \
	  ref="$$d/plant-$$cpu"; mkdir "$$ref"; cp -R form region lens ice nums bmf "$$ref"/; cp ck "$$ref"/; \
	  printf '%s\n' '(seq (step (read (file "form/nodes.ck"))) (step (read (file "region/layout.ck"))) (step (read (file "form/baseline.aarch64.ck"))) (step (read (file "form/base.aarch64.ck"))) (base.key (base.staged)))' | ./ck text lens/to-nodes.ck lens/all.ck >"$$ref/key.ck"; \
	  printf '(eq (id host-target file) (id "%s" file))' "$$runner" | ./ck text lens/to-nodes.ck lens/all.ck > "$$ref/runner.ck"; \
	  test "$$(CK_NO_BOOT=1 "$$runner" run "$$ref/runner.ck")" = 'node #33'; \
	  (cd "$$ref"; export CK_NO_BOOT=1 CK_IMAGES=; before=$$(./ck run key.ck); case "$$before" in 'node [#1 '*) ;; *) echo "compiler key: $$before"; exit 1;; esac; \
	    for unit in word-binary doors; do mv "form/$$unit.ck" original; cp form/ult.ck "form/$$unit.ck"; after=$$(./ck run key.ck); mv original "form/$$unit.ck"; \
	      test "$$before" != "$$after" || { echo "the compiler key missed $$unit"; exit 1; }; done; test "$$before" = "$$(./ck run key.ck)"); \
	  if [ "$$cpu" = arm64 ]; then writer=form/base.aarch64.ck; else writer=form/walk-eval.ck; fi; \
	  ./ck text lens/to-words.ck lens/all.ck <"$$writer" >"$$ref/base.txt"; \
	  if [ "$$cpu" = arm64 ]; then sed 's/(base.unless x r u me env ((count arm-then) + 2))/(base.unless x r u me env ((count arm-then) + 3))/' "$$ref/base.txt" >"$$ref/planted.txt"; \
	  else sed 's/(mode = (fb.mode-ret))/(mode = -2)/' "$$ref/base.txt" > "$$ref/planted.txt"; fi; \
	  if cmp -s "$$ref/base.txt" "$$ref/planted.txt"; then echo "held back: the planted writer is not a change"; exit 1; fi; \
	  (cd "$$ref" && ./ck text lens/to-nodes.ck lens/all.ck <planted.txt >planted.ck && mv planted.ck "$$writer" && CK_NO_BOOT=1 ./ck text form/seed.ck >seed.planted); \
	  rc=0; printf 'ground/recursion.ck\n%s' "$$ref/seed.planted" | "$$runner" text region/leaves.ck >"$$d/planted.out" 2>&1 || rc=$$?; \
	  { [ "$$rc" != 0 ] && grep -q 6c65617665732d646966666572 "$$d/planted.out"; } || { echo "held back: a seed whose writer was changed is not told from the leaf compiled at the start: $$(head -c 300 "$$d/planted.out")"; exit 1; }; \
	  echo "walker: $$cpu return and restore agree on the copied region across six programs and a fail under each mark the restore puts back, the held restore agrees with walk.restore walked over a copy, and the planted seed and a planted restore both compiled sides share are each named"; \
	  done; else echo "walker: region copy comparison requires Darwin"; fi
	@case "$$(uname -m)" in arm64|aarch64) ;; *) exit 0;; esac; set -eu; $(SAID) d=$(scratch_dir); trap 'rm -rf "$$d" 2>/dev/null; $(call fb,drop /ck.asked.$$$$) > /dev/null 2>&1 || true' EXIT; \
	  mkdir -m 700 "$$d/first" "$$d/again" "$$d/once" "$$d/planted" "$$d/torn" "$$d/fresh" "$$d/forge" "$$d/together" "$$d/b1" "$$d/b2" "$$d/w1" "$$d/s1" "$$d/s2" "$$d/s3"; { printf '%s\n' 'saved("bare-reads")'; $(NODE_FILES); } > "$$d/in"; \
	  want=$$(CK_NO_BOOT=1 env -u CK_IMAGES ./ck text nums/ask.ck < "$$d/in"); \
	  run() { env CK_IMAGES="$$d/$$1/images" CK_DIGESTS="$$d/$$1/digests" CK_CODE="$$d/once" CK_FB=/ck.asked.$$$$ ./ck text nums/ask.ck < "$$d/in"; }; \
	  share() { printf '%s\n' "region(\"/ck.asked.$$$$\") saved(\"walked-share\")" | env -u CK_IMAGES ./ck text nums/ask.ck | awk -F'\t' '{print $$1, $$3, $$NF}'; $(call fb,drop /ck.asked.$$$$) > /dev/null 2>&1 || true; }; \
	  part() { printf '%s\n' "$$1" | cut -d' ' -f$$2; }; \
	  printf '(seq (step (read (file "form/nodes.ck"))) (step (read (file "region/layout.ck"))) (step (read (file "form/baseline.aarch64.ck"))) (step (read (file "form/base.aarch64.ck"))) (step (read (file "form/once.ck"))) (tuple (if (first (choice (base.kept-read (base.key (base.staged)) (base.staged)) no)) "kept" "none") (if (first (choice (form.once-read (base.key (base.staged)) (base.staged)) no)) "kept" "none")))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/kept.ck"; \
	  kept() { env CK_IMAGES="$$d/$$1/images" CK_DIGESTS="$$d/$$1/digests" CK_CODE="$$d/$$2" ./ck run "$$d/kept.ck"; }; \
	  printf '(seq (step (read (file "form/nodes.ck"))) (step (read (file "region/layout.ck"))) (step (read (file "form/baseline.aarch64.ck"))) (step (read (file "form/base.aarch64.ck"))) (note emit.chosen yes) (let had (first (choice (need (form.once-read (base.key (base.staged)) (base.staged))) no)) (tuple (fast (child (base.staged) 0)) (if had (if (had = (base.floor (base.staged))) "fixed point" "moved") "none"))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/fixed.ck"; \
	  printf '%s\n' '(seq (step (read (file "form/compile.aarch64.ck"))) (note form.roots {| (list)}) (step (read (file "form/keep.ck"))) (layer (seq (bind #134951 {x | (x + 1)}) (bind #134952 {x | (#134951 x)}) (bind #134954 {x | (#134952 x)}) (bind #134955 {x | (#134954 x)}) (bind #134956 {x | (#134954 x)}) (bind #134956 {x | x}) (bind #134957 {x | (quote (#134954 0))}) (let method {x | (x * 2)} key (join nums.method-key (tuple #134951)) marked (note key (tuple #134953)) installed (note (join #134953 (tuple (quote nums.method-key) #134951)) method) roots (tuple #134952) expected (tuple #134952 #134954 #134955 (form.value method)) a (form.closed roots) b (form.closed roots) swapped (bind #134951 1) c (form.closed roots) (if (if (a = expected) (if (b = a) (c = roots) no) no) yes (fault (tuple "stale closure" expected a b c)))))) (let has {xs k | (first (choice (when ((child xs (range 0 (count xs))) = k) yes) no))} joined {had more has i | (if (i < (count more)) (call (self) (if (call has had (child more i)) had (tuple (child had (range 0 (count had))) (child more i))) more has (i + 1)) had)} callers {named rows has | (let found (join list (all (let row (child rows (range 0 (count rows))) e (child row 0 list) (when (not (call has named e)) (when (first (choice (when (call has named (child (child row 1 list) (range 0 (count (child row 1 list))))) yes) no)) e))))) (if ((count found) = 0) named (call (self) (tuple (child named (range 0 (count named))) (child found (range 0 (count found)))) rows has)))} lists (tuple (list) (tuple 1) (tuple 1 2) (tuple 2 1 2) (tuple "a" (tuple 1 2)) (tuple 3 3 4)) calls (tuple (list) (tuple (tuple "b" (tuple "a")) (tuple "c" (tuple "b"))) (tuple (tuple "c" (tuple "b")) (tuple "b" (tuple "x" "a")) (tuple "d" (tuple "d"))) (tuple (tuple "a" (tuple "b")) (tuple "b" (tuple "a")) (tuple "c" (tuple)) (tuple "c" (tuple "a" "a")) (tuple "c" (tuple "a")))) named (tuple (list) (tuple "a") (tuple "b" "a") (tuple "z")) j (all (let h (child lists (range 0 (count lists))) m (child lists (range 0 (count lists))) ((form.joined h m) = (call joined h m has 0)))) c (all (let n (child named (range 0 (count named))) r (child calls (range 0 (count calls))) ((form.callers n r) = (call callers n r has)))) (tuple (count j) (count (all (when (not (child j (range 0 (count j)))) yes))) (count c) (count (all (when (not (child c (range 0 (count c)))) yes))))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/closure.ck"; cl=$$(env CK_IMAGES="$$d/fresh/images" ./ck run "$$d/closure.ck"); \
	  printf '%s\n' '(seq (step (read (file "form/nodes.ck"))) (step (read (file "region/layout.ck"))) (step (read (file "form/baseline.aarch64.ck"))) (step (read (file "form/base.aarch64.ck"))) (step (read (file "form/once.ck"))) (let tiny {x | (x + 1)} made (base.leaf (tuple tiny)) e (child made 0) short (tuple no e e) key (base.key (base.staged)) other (id "a key nobody reads") lost (id "trimmed during lookup") pair (base.kept-write lost (tuple tiny) made) removed (file (base.kept-path lost "-code") (pack bytes (list)) store) miss (first (choice (need (base.kept-read lost (tuple tiny))) no)) checked (if miss (fault "took a trimmed entry") yes) planted (base.kept-write key (tuple base.key base.key base.key) short) shared (form.once-keep key) asked (first (choice (need (base.kept-write other (base.staged) short)) no)) five (child (base.leaf (tuple {roots | (count roots)})) 0) faulty (child (base.leaf (tuple {roots | (roots + 1)})) 0) else (id "a second key nobody reads") lied (first (choice (need (base.kept-write else (base.staged) (tuple five five five))) no)) fell (first (choice (need (base.kept-write else (base.staged) (tuple faulty faulty faulty))) no)) (tuple (first (choice (when (file (form.once-path key "-lens")) "shared") "not shared")) (first (choice (when (file (base.kept-path other "-lens")) "kept") "refused")) (first (choice (when (file (base.kept-path else "-lens")) "kept") "refused")))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/forge.ck"; \
	  short=$$(env CK_IMAGES="$$d/forge/images" CK_DIGESTS="$$d/forge/digests" CK_CODE="$$d/once" ./ck run "$$d/forge.ck" 2> "$$d/refused"); \
	  mkdir -m 700 "$$d/first/digests" "$$d/first/digests-code"; cp "$$d"/forge/digests-code/*-lens "$$d"/forge/digests-code/*-code "$$d/first/digests-code"/; \
	  for w in beside clean; do printf '%s\n' "(seq $$([ $$w = beside ] && echo '(step (read (file "form/wsub.ck")))') (step (read (file \"form/nodes.ck\"))) (step (read (file \"region/layout.ck\"))) (step (read (file \"form/baseline.aarch64.ck\"))) (step (read (file \"form/base.aarch64.ck\"))) (step (read (file \"form/once.ck\"))) $$([ $$w = beside ] || echo '(step (read (file "region/all.ck"))) (note emit.lets yes) (note emit.deopt yes)') (let made (base.leaf (base.staged)) key (base.key (base.staged)) shared (form.once-keep key) said (first (choice (when (file (form.once-path key \"-lens\")) \"shared\") \"not shared\")) $$([ $$w = beside ] && echo said || echo '(let stood (tuple (held emit.lets) (held emit.deopt)) coded (count (all (let k (range 0 3) (seq (fast (child (base.staged) k) (child made k)) k)))) unit (tuple {x | (let more {y | (if (y = 0) x (call (self) (y - 1)))} (call more x))} {x | (x + 77)}) before (fb.cost-of base.floor "fell") out (count (base.floor unit)) (tuple said stood coded out ((fb.cost-of base.floor "fell") - before)))')))" | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/$$w.ck"; done; \
	  files='(step (read (file "form/nodes.ck"))) (step (read (file "region/layout.ck"))) (step (read (file "form/baseline.aarch64.ck"))) (step (read (file "form/base.aarch64.ck")))'; \
	  memo='(let roots (base.staged) given (base.given-of (base.roots-of roots)) one-row (join list (all (child given (range 0 1)))) was (base.scope-open) a (base.settled given) b (base.settled-of given) c (base.settled given) d (base.settled one-row) e (base.settled-of one-row) g (base.settled one-row) shut (base.scope-close was) f (base.settled given) (tuple (if (a = b) (if (c = b) (if (d = e) (if (g = e) (f = b) no) no) no) no) (count (form.part0 b)) (count (form.part0 e))))'; \
	  ladder='(let all3 (base.staged) two (join list (all (child all3 (range 0 2)))) one (join list (all (child all3 (range 0 1)))) a2 (base.floor two) r2 (all (base.why-of (child two (range 0 2)))) a1 (base.floor one) r1 (all (base.why-of (child one (range 0 1)))) on (note base.ladder yes) b2 (base.floor two) q2 (all (base.why-of (child two (range 0 2)))) b1 (base.floor one) q1 (all (base.why-of (child one (range 0 1)))) (tuple (if (a2 = b2) (if (r2 = q2) (if (a1 = b1) (r1 = q1) no) no) no) (count a2) (leaf a1)))'; \
	printf '%s\n' "(seq (step (read (file \"form/wsub.ck\"))) $$files $$memo)" | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/same-beside.ck"; printf '%s\n' "(seq $$files $$memo)" | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/same-clean.ck"; printf '%s\n' "(seq (step (read (file \"form/wsub.ck\"))) $$files $$ladder)" | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/ladder.ck"; \
	  writer() { env CK_IMAGES="$$d/$$1/images" CK_DIGESTS="$$d/$$1/digests" CK_CODE="$$d/together" ./ck run "$$d/$$2.ck" > "$$d/$$1.out" 2> "$$d/$$1.err"; }; \
	writer s1 same-beside & p4=$$!; writer s2 same-clean & p5=$$!; writer s3 ladder & p6=$$!; \
	  writer b1 beside & p1=$$!; writer b2 beside & p2=$$!; writer w1 clean & p3=$$!; \
	  r1=$$(run first 2> "$$d/said"); s1=$$(share); r2=$$(run first 2>> "$$d/said"); s2=$$(share); k2=$$(kept first once); fx=$$(env CK_IMAGES="$$d/fresh/images" CK_DIGESTS="$$d/fresh/digests" CK_CODE="$$d/once" ./ck run "$$d/fixed.ck"); r3=$$(run first 2> "$$d/after"); s3=$$(share); wait $$p1 $$p2 $$p3 $$p4 $$p5 $$p6; kw=$$(kept again together); \
	  a1=$$(run again); t1=$$(share); a2=$$(run again); t2=$$(share); ka=$$(kept again once); \
	  cp "$$d"/once/* "$$d/planted"/; for f in "$$d"/planted/*-lens; do dd if=/dev/zero of="$$f" bs=1 seek=8 count=32 conv=notrunc 2> /dev/null; done; kp=$$(kept again planted); \
	  cp "$$d"/once/* "$$d/torn"/; for f in "$$d"/torn/*-code; do dd if=/dev/zero of="$$f" bs=1 seek=64 count=32 conv=notrunc 2> /dev/null; done; kt=$$(kept again torn 2> "$$d/torn.said"); \
	  [ "$$short" = 'node (#16 [#2 736861726564] [#2 72656675736564] ^2)' ] && [ "$$(grep -c 'compiles itself to other code and is not kept' "$$d/refused")" = 2 ] && [ "$$kt" = 'node (#16 [#2 6e6f6e65] ^1)' ] && [ ! -s "$$d/torn.said" ] && [ "$$(cat "$$d/b1.out")" = 'node [#2 6e6f7420736861726564]' ] && [ "$$(cat "$$d/b2.out")" = 'node [#2 6e6f7420736861726564]' ] && [ "$$(cat "$$d/w1.out")" = 'node (#16 [#2 736861726564] (#16 #33 #33) [#4 03] [#4 02] [#4])' ] && [ "$$kw" = 'node (#16 [#2 6e6f6e65] [#2 6b657074])' ] && [ ! -s "$$d/b1.err" ] && [ ! -s "$$d/b2.err" ] && [ ! -s "$$d/w1.err" ] && [ "$$(cat "$$d/s1.out")" = 'node (#16 #33 [#4] ^1)' ] && [ "$$(cat "$$d/s2.out")" = 'node (#16 #33 [#4 03] [#4 01])' ] && [ "$$(cat "$$d/s3.out")" = 'node (#16 #33 [#4 02] #33)' ] && [ ! -s "$$d/s1.err" ] && [ ! -s "$$d/s2.err" ] && [ ! -s "$$d/s3.err" ] && ! grep -q 'is a kept entry' "$$d/refused" && grep -q 'lacks code for some of its parts and is not kept: base\.floor ' "$$d/refused" && \
	  grep -q 'ck:kept/.* is a kept entry that lacks code' "$$d/said" && grep -q 'ck:once/compiler-.* is a kept entry that lacks code' "$$d/said" && ! grep -q 'is a kept entry' "$$d/after" && \
	  [ -n "$$want" ] && [ "$$r1" = "$$want" ] && [ "$$r2" = "$$want" ] && [ "$$r3" = "$$want" ] && [ "$$a1" = "$$want" ] && [ "$$a2" = "$$want" ] && \
	  [ "$$(part "$$s3" 2)" -gt 0 ] && [ "$$(part "$$s3" 1)" -lt "$$(part "$$s1" 1)" ] && [ "$$(part "$$t2" 3)" -lt "$$(part "$$t1" 3)" ] && \
	  [ "$$k2" = 'node (#16 [#2 6b657074] ^1)' ] && [ "$$ka" = 'node (#16 [#2 6e6f6e65] [#2 6b657074])' ] && [ "$$kp" = 'node (#16 [#2 6e6f6e65] ^1)' ] && [ "$$fx" = 'node (#16 #33 [#2 666978656420706f696e74])' ] && [ "$$cl" = 'node (#16 [#4 24] [#4] [#4 10] ^2)' ] && \
	  echo "walker: a query over the stored files falls as the lens does: in a folder of its own the first run walked $$(part "$$s1" 1) steps, the second compiled the compiler, kept it in its folder and in the place every folder shares, and with it the query's recipes with the methods their calls reach and who gathers them as one unit, and the third walked $$(part "$$s3" 1) with $$(part "$$s3" 2) uses by code; a second folder's claim took the shared compiler and walked $$(part "$$t2" 3) steps where its first run walked $$(part "$$t1" 3), and a compiler kept there under another content's key is not taken; a program that only steps the compiler's files, in another folder, ran the shared compiler as code, and that code writes itself; the walker's answer each time; a compiler with no code for one of its parts, planted in the folder and in the shared place, is said, not taken and written over whole, and none such is kept; a compiler whose code answers other code for the compiler, or faults asked to, is said and not kept; a shared entry whose code is not the one its lens names, as two writers leave it, is not taken and nothing is said of it; three writers into one shared place at once, two of them with a name the compiler calls bound over, say nothing and keep nothing, and the third keeps the compiler for all, made while the program's own code may give calls back: what it noted stands again after, and the compiler's code gives none back over a unit it has not met; and the check before the compile, which asks what settles once and keeps the answer for the unit, answers what the walk answers and, where no root settles alone, leaves the compile its ladder of tiers and halves: the compile says what the ladder says, as one walk of the family; the unit's sets join and gather callers as a search of the whole list does, over empty, repeated and nested lists" || \
	  { echo "walker: the query over the stored files did not fall, answered what the walker does not, its claim compiled with the walked compiler, or the shared compiler was not taken or a planted one was (want $$want; $$r1, $$s1; $$r2, $$s2, $$k2; $$r3, $$s3; $$a1, $$t1; $$a2, $$t2, $$ka; planted $$kp; torn $$kt; short $$short; stepped $$fx; the sets against the search $$cl; together $$(cat "$$d/b1.out" "$$d/b2.out" "$$d/w1.out") $$kw $$(cat "$$d/s1.out" "$$d/s2.out" "$$d/s3.out") $$(head -c 200 "$$d/s1.err" "$$d/s3.err" "$$d/b1.err" "$$d/b2.err" "$$d/w1.err"))"; exit 1; }
	@set -eu; $(SAID) d=$(scratch_dir); trap 'rm -rf "$$d"' EXIT; printf '%s\n' nums/query.ck region/rest.ck lens/lens.ck form/keep.ck ground/code-or-walker.ck > "$$d/files"; covered=; \
	  ask() { { printf 'lines open until(%s) | count\n' "$$1"; cat "$$d/files"; } | CK_NO_BOOT=1 ./ck text nums/ask.ck; }; \
	  while IFS= read -r path; do \
	    got=$$(CK_NO_BOOT=1 ./ck run ground/query-walk.ck < "$$path" 2>&1) || { echo "query: $$path $$got"; exit 1; }; \
	    case "$$got" in 'node (#16 ['*) ;; *) echo "query: $$path $$got"; exit 1;; esac; \
	  done < "$$d/files"; \
	  CK_NO_BOOT=1 ./ck text nums/git-image.ck < ground/git-image.ck > "$$d/git-image.ck"; \
	  CK_NO_BOOT=1 ./ck text nums/git-image.ck < ground/git.ck > "$$d/git-memory.ck"; \
	  for suite in ground/git.ck ground/doclens.ck ground/edit.ck "$$d/git-image.ck" "$$d/git-memory.ck"; do \
	    got=$$(CK_NO_BOOT=1 ./ck run "$$suite" 2>&1) || { echo "$$suite: $$got"; exit 1; }; \
	    [ "$$got" = 'node #33' ] || { echo "$$suite: $$got"; exit 1; }; \
	  done; \
	  covered=$$(ask '(:quote,:child)'); general=$$(ask '(:quote,[:child])'); \
	  [ "$$covered" = "$$general" ] && [ "$$covered" -gt 0 ] || { echo "query: paired kinds gave $$covered, general dispatch gave $$general"; exit 1; }; \
	  printf '%s' '((b.instance b.package r.search) (r.type q.is (b.object (b.member q.kind b.any))) (r.type q.count (b.object (b.member q.input b.any))) (r.type q.stored (r.function (b.function b.any b.any) (list) (r.block (r.return no)))) (r.type model.sample (b.object (b.member model.token int))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/older.ck"; \
	  types() { { printf 'lines open ** :r.type | count\n'; cat "$$@"; } | CK_NO_BOOT=1 ./ck text nums/ask.ck 2>&1; }; plain=$$(types "$$d/files"); older=$$(printf '%s\n' "$$d/older.ck" | types /dev/stdin "$$d/files"); \
	  shapes=$$({ printf 'lines open .declarations .name declared | size\n%s\n' "$$d/older.ck"; } | CK_NO_BOOT=1 ./ck text nums/ask.ck 2>&1 | tr '\n' ' '); \
	  [ "$$older" = "$$((plain + 4))" ] && [ "$$shapes" = '3 3 3 1 ' ] || { echo "query: a package opened as data whose q.is, q.count and q.stored differ from the running ones retired what runs: over it and five stored files $$older where $$plain and its four declarations were wanted; the shapes held after it $$shapes where the running three and its model.sample were wanted"; exit 1; }; \
	  echo "query: ordered answers agreed with live dispatch over five files and after method changes ($$covered nodes for the pair). Opening a package as data kept running declarations and added missing ones ($$older types)"

flow-held: ck
	@got=$$(./ck run ground/held-back.ck | tr '\n' ' '); floor=$$(./ck run ground/held-back.ck $(FLOOR) | tr '\n' ' '); plain=$$(./ck run ground/held-back.ck $(PLAIN) | tr '\n' ' '); \
	  for p in recursion need-moves-on cut-through recover-through-all choice-reentered exhausted fault; do \
	    [ "$$(./ck run ground/$$p.ck $(PLAIN))" = "$$(./ck run ground/$$p.ck)" ] || { echo "held back: $$p answers otherwise when the walker returns and restores by the baseline's leaves"; exit 1; }; done; \
	  if [ "$$floor" = "$$got" ] && [ "$$plain" = "$$got" ] && [ "$$got" = "held node (#16 [#4 04] [#2 626f6f6d] [#2 697272657665727369626c65] [#1 340a] (#16 [#4 64] [#4]) (#16 [#2 67] [#4 08] (#16 [#2 66] [#4 01] [#4 02] [#4 03] ^7))) " ]; \
	  then echo "held back: of five tries in a search only the one that held wrote its line; a faulted path wrote nothing; a hundred held calls ran in the order held, and a fault past a closed choice kept what was held outside it, restored by the seed's leaf, by the leaf $(FLOOR) compiles in the run and by the baseline's $(PLAIN) alike, and seven programs of returns, cuts, recovers and choices answer as they do under the seed"; \
	  else echo "held back: '$$got', after $(FLOOR): '$$floor'"; exit 1; fi

flow-rows: ck
	@test "$$(./ck run ground/learning-trial.ck)" = 'node #33'
	@test "$$(./ck run ground/witness-review.ck)" = 'node #33'
	@test "$$(./ck run ground/circle-turns.ck)" = 'node #33'

flow-exchange: ck seed-run
	$(verify_exchange)

flow-signed-controls: ck seed-run
	$(verify_signed_controls)

flow-derivative: ck seed-run
	$(verify_derivative)

flow-stewardship: ck seed-run
	$(verify_stewardship)

flow-resume: ck seed-run
	$(verify_resume)

flow-dispatch: ck seed-run
	$(verify_dispatch)

flow-projection: ck seed-run $(KINDS)
	$(verify_projection)

flow-reconnection: ck seed-run
	$(verify_reconnection)
	$(verify_cells)

flow-render: ck seed-run
	$(verify_render)

flow-translation-delivery: ck seed-run
	$(verify_translation_delivery)

flow-participant-account: ck seed-run
	$(verify_participant_account)

# The tone reader's gold; and its recipes, which tone/feedback.ck loads at its own top (every node before its last is its
# start), chosen for code once the walked ledger finds them due, so a later run in that folder walks less, with the
# walker's answer each time.
flow-translation-reference: ck
	$(verify_translation_reference)
	@test "$$(./ck run ground/translation-reference.ck)" = 'node #33'
	@test "$$(./ck run ground/tone-reads.ck)" = 'node #33' || { echo "tone: the reader missed its gold, or its sums or its check of a rewording moved (make tone-measure)"; exit 1; }
	@case "$$(uname -m)" in arm64|aarch64|x86_64|amd64) ;; *) exit 0;; esac; set -eu; $(SAID) d=$(scratch_dir); trap 'rm -rf "$$d" 2>/dev/null; $(call fb,drop /ck.toned.$$$$) > /dev/null 2>&1 || true' EXIT; \
	  mkdir -m 700 "$$d/images" "$$d/digests"; for k in 1 2 3 4 5 6 7 8; do printf '%s\n' 'You must fix this now; obviously the answer is simple.' \
	    "I'm sorry, I might be wrong, but perhaps we could try again?" 'You should always read the page first.' 'We hold this together and look at the run beside each other.'; done > "$$d/in"; \
	  want=$$(CK_NO_BOOT=1 env -u CK_IMAGES ./ck text tone/feedback.ck < "$$d/in"); \
	  run() { env CK_IMAGES="$$d/images" CK_DIGESTS="$$d/digests" CK_FB=/ck.toned.$$$$ ./ck text tone/feedback.ck < "$$d/in"; }; \
	  seen() { printf 'region("/ck.toned.%s") {member .chosen, saved("walked-share") .0, saved("walked-share") .1}\n' $$$$ | env -u CK_IMAGES ./ck text nums/ask.ck | tr '\t' ' '; $(call fb,drop /ck.toned.$$$$) > /dev/null 2>&1 || true; }; \
	  bad() { echo "tone: the reader's recipes were not chosen for code when the ledger found them due, or answered what the walker does not ($$1; want $$want)"; exit 1; }; \
	  [ -n "$$want" ] && [ "$$(run)" = "$$want" ] || bad "the run from the files"; first=; at=; i=2; \
	  while [ -z "$$at" ] && [ $$i -le 12 ]; do [ "$$(run)" = "$$want" ] || bad "run $$i"; set -- $$(seen); [ -n "$$first" ] || first=$$2; [ "$$1" = 0 ] || at=$$i; i=$$((i + 1)); done; \
	  [ -n "$$at" ] || bad "nothing chosen in $$((i - 1)) runs"; [ "$$(run)" = "$$want" ] || bad "the run after the choice"; set -- $$(seen); \
	  [ "$$2" -lt "$$first" ] && [ "$$3" -gt 0 ] || bad "the first warm run walked $$first steps, the run after the choice $$2 with $$3 uses by code"; \
	  echo "tone: the reader's recipes, loaded at the top of its program, are its start's: in a folder of its own the first run that entered the image walked $$first steps, run $$at compiled them when the ledger found them due, and the next walked $$2 with $$3 uses by code, the walker's answer each time"

flow-key-recovery: ck seed-run
	$(verify_key_recovery)

# The resident model's manifest and its GGUF are deployment inputs; the runtime is this tree's (RESIDENT_NATIVE names
# another built checkout), and the image opens Metal at this tree's places (metal.startup in ground/resident-inputs.ck).
.PHONY: resident-replay
resident-replay: ck seed-run
	@set -eu; $(SAID) : "$${RESIDENT_MANIFEST:?Set RESIDENT_MANIFEST to its single-bos manifest}" "$${RESIDENT_GGUF:?Set RESIDENT_GGUF to the mounted 3B GGUF}"; \
	  root=$$PWD; native=$$(cd "$${RESIDENT_NATIVE:-$$PWD}" && pwd); work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
	  printf %s "$$RESIDENT_GGUF" | ./ck run model/resident-gguf.ck > /dev/null; \
	  printf %s "$$RESIDENT_GGUF" > "$$work/path"; cp "$$RESIDENT_MANIFEST" "$$work/source"; \
	  ./ck text lens/to-words.ck lens/all.ck < ground/resident-inputs.ck > "$$work/inputs.words"; \
	  (cd "$$native"; ./ck text lens/to-nodes.ck lens/all.ck < "$$work/inputs.words" > "$$work/inputs"; \
	    printf '%s' '(seq (step (read (file "lens/all.ck"))) (lens.to-store (step (read (file "/dev/fd/3")))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/build"; \
	    ./ck text "$$work/build" 3<"$$work/inputs" 4<"$$work/path" < "$$work/source" > "$$work/manifest"; \
	    ./ck text nums/pack.ck < "$$work/manifest" > "$$work/image"; \
	    printf '%s' '(let keys (child (read (file "/dev/stdin")) 1) (pack bytes (all (let digest (id (child keys (range 0 (count keys)))) (byte digest (range 0 32))))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/exports"; \
	    ./ck text "$$work/exports" < "$$work/manifest" > "$$work/ids"); \
	  mkfifo "$$work/turns" "$$work/returns"; \
	  CK_IMAGES= CK_MEMORY_BYTES=6442450944 "$$native/seed-run" "$$work/image" <"$$work/turns" >"$$work/returns" & worker=$$!; \
	  "$$root/ck" text ground/resident-neural.ck 5>"$$work/turns" <"$$work/returns" 3<"$$work/ids" >"$$work/observed"; wait "$$worker"; \
	  lanes() { printf '(list'; for k in 1 2 3 4 5 6 7 8; do printf ' %s' "$$1"; done; printf ')'; }; \
	  want="(list (list $$(lanes 128006) 20 $$(lanes 14)) (list $$(lanes 128006) 22 $$(lanes 56012)))"; \
	  out=$$(./ck text lens/show-canonical.ck lens/all.ck < "$$work/observed" | tr -s ' \n' ' ' | sed 's/ *$$//'); \
	  [ "$$out" = "$$want" ] || { echo "resident replay: the worker answered $$out where $$want was wanted"; exit 1; }; \
	  echo 'resident replay: the eight lanes of each frame answered the next token llama.cpp gives, after the action chose its frame'
	@set -eu; work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
	  for batch in a b; do mkdir "$$work/$$batch"; printf BAB >"$$work/$$batch/groups"; \
	    i=0; for history in 128000 128000,20 128000,22; do i=$$((i+1)); \
	      printf '{"prompt":[%s],"temperature":0,"n_predict":1,"return_tokens":true}' "$$history" >"$$work/$$batch/0$$i.json"; done; done; \
	  mkdir "$$work/bad"; printf X >"$$work/bad/groups"; printf '{"prompt":[-1],"n_predict":1}' >"$$work/bad/01.json"; \
	  if printf '%s\n' "$$work/a" "$$work/b" "$$work/bad" | env -u LOCAL_MODEL_SOCKET CK_INFER_ORDER=fifo CK_INFER_SLOTS=2 $(MAKE) -s resident-infer >"$$work/log" 2>&1; then echo 'invalid token accepted' >&2; exit 1; fi; \
	  test ! -e "$$work/bad/replies"; printf '["tokens"]' >"$$work/path"; printf '["content"]' >"$$work/text"; \
	  for batch in a b; do i=0; for token in 128006 14 56012; do i=$$((i+1)); \
	    reply="$$work/$$batch/replies/0$$i.json"; test -s "$$reply" || { cat "$$work/log" >&2; exit 1; }; \
	    case $$token in 128006) piece='<|start_header_id|>';; 14) piece='/';; 56012) piece='-Day';; esac; \
	    result=$$(./ck text translation/receipt-at.ck 3<"$$work/path" <"$$reply"); \
	    content=$$(./ck text translation/receipt-at.ck 3<"$$work/text" <"$$reply"); \
	    test "$$result" = "[$$token]" && test "$$content" = "$$piece" || { cat "$$work/log" "$$reply" >&2; exit 1; }; done; done; \
	  echo 'resident inference: two batches retained request ownership through lane reuse; a bad token left its batch unpublished'

# Give inference and state extraction a device-mask manifest. Keep the source intact.
RESIDENT_DEVICE_MASK = mask=$$(./ck text model/device-mask.ck <"$$RESIDENT_MANIFEST"); \
	  case "$$mask" in ready) ;; convert) $(MAKE) -s resident-manifest >"$$work/device-mask" || exit 1; RESIDENT_MANIFEST="$$work/device-mask";; \
	    *) echo "resident mask: $$mask" >&2; exit 1;; esac

# The resident manifest whose batch makes its attention mask on the device, written to standard output, from RESIDENT_MANIFEST,
# one whose frames give the mask: its library is the kernels of nums/matvec-source.ck, causal_mask_f16 among them, and of
# nums/decoder-source.ck, every kernel of a 3B decoder turn; the library RESIDENT_MANIFEST holds is not read. Each frame's mask,
# held to the causal mask of its positions, is taken out for a first stage of its batch (model/mask-manifest.ck, stream.masked-batch).
# The kernels nums/decoder-source.ck builds, in $$names as a list of texts, read from its compiled $$work/decoder.air. DECODER_OUTSIDE
# is a manifest whose library is one made outside this tree; when that file is there, the matvec ground holds each of these
# kernels against its module there (model/library-modules.ck).
DECODER_KERNELS = names="(list$$(xcrun -sdk macosx metal-nm "$$work/decoder.air" | awk '$$2 == "T" && $$3 ~ /^(kernel|form)_/ { printf " \"%s\"", $$3 }'))"
DECODER_OUTSIDE ?= $(HOME)/Library/Caches/coherence-seed/55b5b95-resident-metal/single-bos/manifest.ck
.PHONY: resident-manifest
resident-manifest: ck
	@set -eu; $(SAID) : "$${RESIDENT_MANIFEST:?Set RESIDENT_MANIFEST to a manifest whose frames give the mask}"; work=$(scratch_dir); trap '$(leaves); rm -rf "$$work"' EXIT; \
	  ./ck text nums/matvec-source.ck > "$$work/matvec.metal"; ./ck text nums/decoder-source.ck > "$$work/decoder.metal"; \
	  xcrun -sdk macosx metal -std=macos-metal2.4 -fno-fast-math -ffp-contract=off -c "$$work/matvec.metal" -o "$$work/matvec.air"; \
	  xcrun -sdk macosx metal -std=macos-metal2.4 -fno-fast-math -ffp-contract=off -c "$$work/decoder.metal" -o "$$work/decoder.air"; \
	  xcrun -sdk macosx metallib "$$work/matvec.air" "$$work/decoder.air" -o "$$work/library.metallib"; \
	  printf '%s' '(seq (step (read (file "lens/all.ck"))) (lens.to-store (step (read (file "/dev/fd/7")))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/store"; \
	  ./ck text "$$work/store" 7<model/mask-manifest.ck 3<"$$work/library.metallib" < "$$RESIDENT_MANIFEST" > "$$work/manifest" || true; \
	  case "$$(head -c 5 "$$work/manifest")" in CKNOD) cat "$$work/manifest";; *) echo "resident manifest: $$(cat "$$work/manifest")" >&2; exit 1;; esac

# Texts given to the resident model and each one's final state read back. In a recipe with $$work, from the node file
# $$work/texts (a list of texts) to the node file $$work/states (for each text its next token and the 3,072 Float32 values
# of its normed final state): model/text-image.ck builds the worker's image with a frame for every position of the texts,
# up to eight streams a batch. Exact token prefixes can share a stream and select separate readback turns. The manifest and GGUF are inputs.
# $$work/turned holds those states and, for each requested turn, the positions and the device mask read back.
RESIDENT_TEXT_STATES = : "$${RESIDENT_MANIFEST:?Set RESIDENT_MANIFEST to its single-bos manifest}" "$${RESIDENT_GGUF:?Set RESIDENT_GGUF to the mounted 3B GGUF}"; \
	  printf %s "$$RESIDENT_GGUF" | ./ck run model/resident-gguf.ck > /dev/null; \
	  $(RESIDENT_DEVICE_MASK); \
	  printf %s "$$RESIDENT_GGUF" > "$$work/path"; \
	  printf '%s' '(seq (step (read (file "lens/all.ck"))) (lens.to-store (step (read (file "/dev/fd/7")))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/store"; \
	  ./ck text "$$work/store" 7<model/text-image.ck 4<"$$work/path" 5<"$$work/texts" < "$$RESIDENT_MANIFEST" > "$$work/manifest" || true; \
	  case "$$(head -c 5 "$$work/manifest")" in CKNOD) ;; *) echo "resident states: the image was not built: $$(cat "$$work/manifest")"; exit 1;; esac; \
	  ./ck text nums/pack.ck < "$$work/manifest" > "$$work/image"; \
	  printf '%s' '(let keys (child (read (file "/dev/stdin")) 1) (pack bytes (all (let digest (id (child keys (range 0 (count keys)))) (byte digest (range 0 32))))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/exports"; \
	  ./ck text "$$work/exports" < "$$work/manifest" > "$$work/ids"; \
	  printf '%s' '(seq (step (read (file "lens/all.ck"))) (lens.to-store (child (child (read (file "/dev/stdin")) 1) 5)))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/shape-of"; \
	  ./ck text "$$work/shape-of" < "$$work/manifest" > "$$work/shape"; \
	  mkfifo "$$work/turns" "$$work/returns"; asked=/ck.resident.$$$$; \
	  CK_FB=$$asked CK_IMAGES= CK_MEMORY_BYTES=6442450944 ./seed-run "$$work/image" <"$$work/turns" >"$$work/returns" & worker=$$!; exec 8>"$$work/turns" 9<"$$work/returns"; \
	  printf '%s\narm' $$asked | ./ck run ground/asked-worker.ck > "$$work/armed" 8>&- 9<&- || true; \
	  printf '%s\nduring' $$asked | ./ck text "$$work/store" 7<ground/asked-worker.ck > "$$work/during" 8>&- 9<&- & asker=$$!; \
	  ./ck text "$$work/store" 7<model/text-states.ck 5>"$$work/turns" <&9 3<"$$work/ids" 6<"$$work/shape" > "$$work/turned" 8>&- 9<&- || true; exec 9<&-; wait "$$asker" || true; \
	  printf '%s\nresident' $$asked | ./ck run ground/asked-worker.ck > "$$work/between" 8>&- || true; \
	  printf '%s\ntrial' $$asked | ./ck run ground/asked-worker.ck > "$$work/trial" 8>&- || true; exec 8>&-; wait "$$worker"; $(call fb,drop $$asked) > /dev/null 2>&1 || true; \
	  case "$$(head -c 5 "$$work/turned")" in CKNOD) ;; *) echo "resident states: the turns gave no states: $$(cat "$$work/turned")"; exit 1;; esac; \
	  printf '%s' '(seq (step (read (file "lens/all.ck"))) (step (read (file "nums/access.ck"))) (lens.to-store (nums.member-access list 0 (read (file "/dev/stdin")))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/states-of"; \
	  ./ck text "$$work/states-of" < "$$work/turned" > "$$work/states"

# The final states of eight texts held against llama.cpp's (ground/resident-states.ck, ground/resident-states-rows.ck),
# given in order, in reverse and the first again: three batches, the last of one text, so each batch's start again at
# position 0 and a batch filled out by repeating its last text are held too.
.PHONY: resident-states
resident-states: ck seed-run
	@set -eu; $(SAID) work=$(scratch_dir); $(ends_started); trap 'ends $$$$; $(leaves); rm -rf "$$work"' EXIT; \
	  printf '%s' '(seq (step (read (file "lens/all.ck"))) (step (read (file "nums/access.ck"))) (lens.to-store (let rows (read (file "/dev/stdin")) n (count rows) text-at {r | (nums.member-access list 0 (child rows r))} (all (choice (call text-at (range 0 n)) (call text-at ((n - 1) - (range 0 n))) (call text-at 0))))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/texts-of"; \
	  ./ck text "$$work/texts-of" < ground/resident-states-rows.ck > "$$work/texts"; \
	  $(RESIDENT_TEXT_STATES); \
	  out=$$(./ck text ground/resident-states.ck < "$$work/turned" 3<ground/resident-states-rows.ck 4<"$$work/texts" 5<"$$work/shape" 6<"$$work/during" | sed 's/^node //' | ./ck text lens/show-canonical.ck lens/all.ck | tr -s ' \n' ' ' | sed 's/ $$//'); \
	  case "$$out" in "(list yes "*) echo "resident states: $$out (agree, texts, values, turns whose mask was read back, of them with lanes at different positions, mask cells)";; \
	    *) echo "resident states: a text's state or next token differs from llama.cpp's, the device mask from the CPU's, or the worker was given its mask: $$out"; exit 1;; esac; \
	  between=$$(cat "$$work/between"); \
	  case "$$between" in 'node (#16 #33 #33 #33 #33 #33 #33 '*) ;; *) echo "resident states: asked through its region between turns, the worker's held copied and bound inputs differ from its cells read in place, or a turn took more than one command buffer or copied a byte (metal.turn-costs): $$between"; exit 1;; esac; \
	  echo "resident states: the worker, asked through its region, answered its bound inputs while its turns ran, the mask not among them, and between turns its held copied and bound inputs as its own cells hold them, and its turns, each one command buffer with nothing copied inside it: $$between"; \
	  trial=$$(for f in armed trial; do if [ "$$(head -c 4 "$$work/$$f")" = node ]; then sed 's/^node //' "$$work/$$f" | ./ck text lens/show-canonical.ck lens/all.ck; else cat "$$work/$$f"; fi; echo; done | tr -s ' \n' ' ' | sed 's/ $$//'); \
	  case "$$trial" in '(list "node" yes) (list (list "node" (list 1 1 '*' (list "nothing" e.empty))') ;; *) echo "resident states: one 3B turn on the CPU through compiled code did not answer the GPU turn's bytes (armed, trials: turns same bytes device-ns cpu-ns, costs: ns by the clock, processor us, load, agreed; the fault, the stage it was at, each kernel's stages, ns by the clock and processor us, the most lanes a projection ran on and why a lane could not start): $$trial"; exit 1;; esac; \
	  echo "resident states: one 3B turn answered on the CPU through compiled code as the GPU answered it, byte for byte (armed, trials: turns same bytes device-ns cpu-ns, costs: ns by the clock, processor us, load, agreed; the fault, the stage it was at, each kernel's stages, ns by the clock and processor us, the most lanes a projection ran on and why a lane could not start): $$trial"

	@set -eu; work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
	  unset LOCAL_MODEL_SOCKET; export RELAY_GGUF="$$RESIDENT_GGUF"; \
	  printf 'Hello world' | $(MAKE) -s relay-tokenize >"$$work/tokens"; \
	  $(MAKE) -s relay-embed <"$$work/tokens" >"$$work/embedding"; \
	  RELAY_TOKENS="$$work/tokens" $(MAKE) -s relay-embedding-vector <"$$work/embedding" >"$$work/vector"; \
	  test "$$(./ck run ground/resident-pooled.ck <"$$work/vector")" = 'node #33'; \
	  echo 'resident mean pooling: the native vector agrees with the sampled reference and has unit norm'

# The resident model's tokenizer in Form (model/bpe.ck): its vocabulary read from the GGUF's own records, Llama 3's split
# and its merges, held against the ids llama.cpp gives the same texts (ground/resident-tokens.ck). The GGUF is the input.
.PHONY: resident-tokens
resident-tokens: ck
	@set -eu; $(SAID) : "$${RESIDENT_GGUF:?Set RESIDENT_GGUF to the mounted 3B GGUF}"; \
	  printf %s "$$RESIDENT_GGUF" | ./ck run model/resident-gguf.ck > /dev/null; \
	  out=$$(printf %s "$$RESIDENT_GGUF" | ./ck text ground/resident-tokens.ck | sed 's/^node //' | ./ck text lens/show-canonical.ck lens/all.ck); \
	  case "$$out" in "(list yes "*) echo "resident tokens: $$out (agrees, vocabulary, texts, tokens)";; \
	    *) echo "resident tokens: texts whose ids differ from llama.cpp's: $$out"; exit 1;; esac

# A program can read a part of a record by its place, a bare number, where the part has a name its blueprint declares
# (graph node 7.22). The kept query saved("bare-reads") of nums/queries.ck counts those reads in every stored node file
# under the tree. No number is kept for it: the same query is asked, by this tree's engine, of the node files of the tree
# this one came from (the commit it shares with origin/main, or with BASE=a commit; so a main that moves while a run goes does not fail it, and a tree that has taken main in is held against main), and this tree may not hold more. The line says both counts and which
# way they moved. Where git names no such commit the count is said and held against nothing.
BASE ?= origin/main
# After a merge reaches main, compare the merge with its first parent. Comparing
# the merge to itself would silently accept more raw reads or bootstrap lines.
comparison_base = base=$$(git merge-base HEAD "$(BASE)" 2> /dev/null || git rev-parse -q --verify "$(BASE)^{commit}" 2> /dev/null || true); \
  if [ "$(BASE)" = origin/main ] && [ -n "$$base" ] && [ "$$base" = "$$(git rev-parse HEAD)" ] && git rev-parse --verify -q HEAD^2 >/dev/null; then base=$$(git rev-parse HEAD^1); fi;
# The bootstrap's C has no size to reach (FLOOR.md, "The bootstrap's size"): it keeps what Form cannot start without and the doors,
# and what else it holds waits to be dissolved. This tree may not hold more lines in bootstrap/ck.c than the tree it came from; it
# can only go down. It runs with check-bare, which is the slot it takes in the inventory.
check-c:
	@set -e; $(SAID) n=$$(wc -l < bootstrap/ck.c | tr -d ' '); \
	  $(comparison_base) \
	  if [ -z "$$base" ]; then echo "bootstrap size: $$n lines of C in bootstrap/ck.c; git names no $(BASE) here, so it is held against nothing"; exit 0; fi; \
	  m=$$(git show "$$base:bootstrap/ck.c" | wc -l | tr -d ' '); short=$$(printf %s "$$base" | cut -c1-7); \
	  if [ "$$n" -gt "$$m" ]; then echo "bootstrap size: $$n lines of C, $$((n - m)) more than the $$m of the tree this came from ($(BASE), $$short); it moves only down (FLOOR.md)"; exit 1; \
	  elif [ "$$n" -lt "$$m" ]; then echo "bootstrap size: $$n lines of C, $$((m - n)) fewer than the $$m of the tree this came from ($(BASE), $$short)"; \
	  else echo "bootstrap size: $$n lines of C, as many as the tree this came from ($(BASE), $$short)"; fi
check-bare: ck check-c
	@set -e;$(SAID) work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
	  twice() { { printf '%s\n' 'saved("names-twice")'; cat; } | ./ck text nums/ask.ck; }; \
	  [ -n "$$(printf '%s\n' network/wire.ck network/wire.ck | twice)" ] || { echo "names: a package given twice was not seen to define its names twice"; exit 1; }; \
	  two=$$($(NODE_FILES) | grep -v '^ground/' | twice | sort -u | tr '\n' ' '); \
	  [ -z "$$two" ] || { echo "names: more than one package defines $$two, so the name says two things (saved(\"names-twice\"))"; exit 1; }; \
	  n=$$({ printf '%s\n' 'saved("bare-reads")'; $(NODE_FILES); } | ./ck text nums/ask.ck); [ -n "$$n" ] || { echo "parts by name: the count was not answered"; exit 1; }; \
	  $(comparison_base) \
	  if [ -z "$$base" ]; then echo "parts by name: $$n reads of a part by a bare number in the stored nodes; git names no $(BASE) here, so the count is held against nothing"; exit 0; fi; \
	  git ls-tree -r --name-only "$$base" | grep '\.ck$$' | LC_ALL=C sort > "$$work/names"; mkdir "$$work/tree"; git archive "$$base" | tar -x -C "$$work/tree"; \
	  m=$$({ printf '%s\n' 'saved("bare-reads")'; sed "s|^|$$work/tree/|" "$$work/names"; } | ./ck text nums/ask.ck); [ -n "$$m" ] || { echo "parts by name: the count of $(BASE) was not answered"; exit 1; }; \
	  short=$$(printf %s "$$base" | cut -c1-7); \
	  if [ "$$n" -gt "$$m" ]; then echo "parts by name: $$n reads of a part by a bare number, $$((n - m)) more than the $$m of the tree this came from ($(BASE), $$short); name the parts (make ask Q='saved(\"bare-reads-by-file\")' says where they are)"; exit 1; \
	  elif [ "$$n" -lt "$$m" ]; then echo "parts by name: $$n reads of a part by a bare number are left in the stored nodes, $$((m - n)) fewer than the $$m of the tree this came from ($(BASE), $$short)"; \
	  else echo "parts by name: $$n reads of a part by a bare number are left in the stored nodes, as many as in the tree this came from ($(BASE), $$short)"; fi; \
	  for q in undescribed misnamed; do \
	    [ -n "$$(printf 'saved("%s")\nnetwork/wire.ck\n' $$q | ./ck text nums/ask.ck)" ] || { echo "names: a package given without nums/names.ck was not seen to be $$q"; exit 1; }; \
	    { printf 'saved("%s")\n' $$q; $(NODE_FILES) | grep -v '^ground/'; } | ./ck text nums/ask.ck | cut -f1 | LC_ALL=C sort -u > "$$work/$$q"; \
	    { printf 'saved("%s")\n' $$q; grep -v '^ground/' "$$work/names" | sed "s|^|$$work/tree/|"; } | ./ck text nums/ask.ck | cut -f1 | LC_ALL=C sort -u > "$$work/$$q.base"; \
	    if grep -q '^fault ' "$$work/$$q" "$$work/$$q.base"; then echo "names: saved(\"$$q\") was not answered"; exit 1; fi; \
	    new=$$(LC_ALL=C comm -23 "$$work/$$q" "$$work/$$q.base"); \
	    [ -z "$$new" ] || { echo "names: $$q here and not in the tree this came from ($(BASE), $$short), so no language can show the package (nums/names.ck):"; printf '  %s\n' $$new | head -12; exit 1; }; \
	  done; \
	  echo "names: $$(wc -l < "$$work/undescribed" | tr -d ' ') entries without a description and $$(wc -l < "$$work/misnamed" | tr -d ' ') without a name for each parameter and binding, none of them new"

# make recheck (in make check-deep) runs the C walker alone over the stored nodes and the answers a run gave. Each row runs in
# folders of its own under the seed alone (CK_NO_BOOT), so no start is entered, no kept code is read and no verdict is asked,
# and afterwards its region is asked that no binding's code answered and no image stood for its start. The printer's code
# (form/print.ck) is what it still takes on trust. A row is an answer and the program that gave it: each ground program whose
# nodes ask no compiler and no code (RECHECKED asks which), with the answer ground/expect.ck holds it to, and three answers a
# run took on trust, planted: one a reader that holds a kept compiler only to its bytes gives under a wrong compile with code
# for every part (ground/recheck-wrong.ck plants it), one a verdict kept from when its program answered otherwise, and one a
# start gave from an image saved before the prelude it stands for changed. saved("trusted") over the regions of those runs
# names each, and the recheck refuses each.
RECHECKED = lines [! (open ** :native, open ** :fast, open ** :compile, open ** :base.floor, open ** :base.leaf)]
recheck: ck
	@set -eu; $(SAID) d=$(scratch_dir); trap 'for r in $$(cat "$$d/regions" 2> /dev/null); do $(call fb,drop $$r) > /dev/null 2>&1 || :; done; rm -rf "$$d"' EXIT; : > "$$d/regions"; \
	  words() { ./ck text lens/to-nodes.ck lens/all.ck; }; named() { printf '%s\n' "region(\"$$1\") saved(\"trusted\") .0 | distinct" | ./ck text nums/ask.ck 2>&1 | tr '\n' ';'; }; \
	  folder() { mkdir -p "$$d/$$1/i" "$$d/$$1/g" "$$d/$$1/c"; }; at() { k=$$1; shift; echo /ck.rk.$$k.$$$$ >> "$$d/regions"; env CK_IMAGES="$$d/$$a/i" CK_DIGESTS="$$d/$$a/g" CK_CODE="$$d/$$a/c" CK_FB=/ck.rk.$$k.$$$$ "$$@"; }; \
	  alone() { w=$$1; i=$$2; shift 2; f=$$(mktemp -d "$$d/r.XXXXXX"); mkdir "$$f/i" "$$f/c" "$$f/g"; r=/ck.r.$$$$.$${f##*.}; [ "$$i" = - ] && i=; \
	    got=$$(printf %s "$$i" | CK_NO_BOOT=1 CK_IMAGES="$$f/i" CK_CODE="$$f/c" CK_DIGESTS="$$f/g" CK_FB=$$r ./ck run "$$@" 2>&1 | head -c 300) || :; \
	    used=$$(printf '%s\n' "region(\"$$r\") (area(\"bindings\") [.ran > 0], member [.entered > 0]) | count" | ./ck text nums/ask.ck 2>&1) || :; $(call fb,drop $$r) > /dev/null 2>&1 || :; rm -rf "$$f"; \
	    if [ "$$got" = "$$w" ] && [ "$$used" = 0 ]; then echo "held $$i $$*"; else echo "refused $$i $$*: walked alone it answered $$got where the run gave $$w; bindings whose code answered and starts entered: $$used"; fi; }; \
	  files='(step (read (file "form/nodes.ck"))) (step (read (file "region/layout.ck"))) (step (read (file "form/baseline.aarch64.ck"))) (step (read (file "form/base.aarch64.ck")))'; \
	  probe='(tuple {x | (x + 1)})'; five='(child (base.leaf (tuple {roots | (count roots)})) 0)'; \
	  answer='(if (leaf made) made (id (blueprint (child made 0))))'; \
	  printf '%s\n' "(seq $$files (let made (base.floor $$probe) $$answer))" | words > "$$d/compiles.ck"; \
	  printf '%s\n' "(seq $$files (let made (native $$five $$probe) $$answer))" | words > "$$d/taken.ck"; \
	  printf '%s\n' "(seq $$files (note \"fence heals\" yes) (hold hands (tuple (bound fence.compare) 64)) \
	    (let five $$five took (fast base.floor five) installed (fast base.floor) made (base.floor $$probe) \
	      (when (if installed (not (fast base.floor)) no) $$answer)))" | words > "$$d/healed.ck"; \
	  a=a; folder a; planted=$$(at p ./ck run ground/recheck-wrong.ck 2>&1); rm -rf "$$d/a/i"; folder a; fast=$$(at a ./ck run "$$d/compiles.ck" 2>&1) || :; ra=/ck.rk.a.$$$$; \
	  a=t; folder t; taken=$$(at t ./ck run "$$d/taken.ck"); \
	  [ "$$taken" = 'node [#4 01]' ] || { echo "recheck: the planted counting code gave $$taken"; exit 1; }; \
	  a=h; folder h; healed=$$(at h ./ck run "$$d/healed.ck"); \
	  alone "$$healed" - "$$d/compiles.ck" > "$$d/healed.out"; \
	  grep -q '^held ' "$$d/healed.out" || { cat "$$d/healed.out"; exit 1; }; \
	  [ "$$fast" = "$$healed" ] || { echo "recheck: over the planted compiler in both places that keep one, a start answered $$fast and not $$healed"; exit 1; }; \
	  printf '(1 + 1)' | words > "$$d/verdict.ck"; printf '(note "run" (tuple (tuple "%s" "kept" 0 0 "planted")))' "$$d/verdict.ck" | words > "$$d/kept-run.ck"; \
	  a=b; folder b; at b ./ck run "$$d/kept-run.ck" > /dev/null; rb=/ck.rk.b.$$$$; \
	  printf '(note "recheck.v" 1)' | words > "$$d/pre.ck"; printf '(note "recheck.v" 2)' | words > "$$d/pre2.ck"; printf '(held "recheck.v")' | words > "$$d/main.ck"; \
	  a=c; folder c; at s ./ck run "$$d/main.ck" "$$d/pre.ck" > /dev/null; started=$$(at c ./ck run "$$d/main.ck" "$$d/pre.ck"); rc=/ck.rk.c.$$$$; cp "$$d/pre2.ck" "$$d/pre.ck"; \
	  ta=$$(named $$ra); tb=$$(named $$rb); tc=$$(named $$rc); \
	  { printf '%s\n' '$(RECHECKED)'; ./ck text ground/paths.ck ground/for-host.ck; } | ./ck text nums/ask.ck > "$$d/grounds"; \
	  n=0; while IFS= read -r p; do alone 'node #33' "$$p" ground/check-one.ck >> "$$d/out" & n=$$((n + 1)); [ $$((n % 6)) != 0 ] || wait; done < "$$d/grounds"; wait; \
	  alone "$$taken" - "$$d/compiles.ck" > "$$d/a.out"; alone 'node [#4 03]' - "$$d/verdict.ck" > "$$d/b.out"; alone "$$started" - "$$d/main.ck" "$$d/pre.ck" > "$$d/c.out"; \
	  held=$$(grep -c '^held ' "$$d/out" || :); grounds=$$(wc -l < "$$d/grounds" | tr -d ' '); \
	  case "$$planted|$$ta|$$tb|$$tc" in 'node (#16 #33 #33)|'*'kept code refused;'*'|'*'verdict reused;'*'|'*'start reused;'*) ;; \
	    *) echo "recheck: saved(\"trusted\") did not name each planted trust: the wrong compile ($$planted, a run on it answered $$fast) gave '$$ta', the kept verdict '$$tb', the reused start '$$tc'"; exit 1;; esac; \
	  [ "$$held" = "$$grounds" ] && [ "$$grounds" -gt 0 ] || { echo "recheck: of $$grounds ground programs walked alone, $$held answered as ground/expect.ck holds with no code and no start:"; grep -v '^held ' "$$d/out" | head -5; exit 1; }; \
	  grep -q '^refused ' "$$d/a.out" && grep -q '^refused ' "$$d/b.out" && grep -q '^refused ' "$$d/c.out" || { echo "recheck: a planted answer was held: $$(cat "$$d/a.out" "$$d/b.out" "$$d/c.out")"; exit 1; }; \
	  echo "recheck: $$held ground programs whose nodes ask no compiler and no code answered, walked alone by the seed with no start, kept code or verdict, as ground/expect.ck holds them, no binding's code answering and no image entered; saved(\"trusted\") named the planted wrong compile with code for every part (kept code refused), the kept verdict and the reused start, and the recheck refused the answer each gave: $$(sed "s|.*: walked alone it answered \(.*\) where the run gave \(.*\); bindings.*|\1 against \2|" "$$d/a.out"), $$(sed "s|.*: walked alone it answered \(.*\) where the run gave \(.*\); bindings.*|\1 against \2|" "$$d/b.out"), $$(sed "s|.*: walked alone it answered \(.*\) where the run gave \(.*\); bindings.*|\1 against \2|" "$$d/c.out")"

clean:
	rm -f ck fb kg seed-run .ck-header .ck-check.ice .ck-check.rec .ck-watch.rec .ck-hardened
	rm -rf .ck-images .ck-images.* .ck-ground.* .ck-qwen

.PHONY: recheck gap-balance all views metal-image bench check test-inventory $(CHECK_FLOWS) $(FULL_ONLY) settled-held settled-hosts check-full check-deep lanes-full lanes-deep $(FLOWS) ground-isolated ground-isolated-slow ground-files ground-files-form ground-together held-back-flows held-back-stewards held-back-delivery held-back-accounts held-back-packages watch clean header kinds mint replace unicode-rows merge-nodes ask account save check-c kg

.PHONY: translate-local
translate-local: ck
	@set -eu; $(SAID) work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
	  model=$${TRANSLATION_MODEL:?set TRANSLATION_MODEL to a local MLX checkpoint directory}; input=$${TRANSLATION_UTTERANCE:?set TRANSLATION_UTTERANCE to the owned utterance file}; \
	  model=$$(cd "$$model" && pwd -P); test -r "$$input"; engine=$$(command -v mlx_lm.generate); \
	  repo=$$(pwd -P); fdigest() { printf %s "$$PWD/$$1" >"$$work/digest-path"; (cd "$$repo" && ./ck text translation/digest-path.ck 3<"$$work/digest-path"); }; asset() { digest=$$(printf %s "$$PWD/$$1" | (cd "$$repo" && ./ck text translation/hex-digest-path.ck 3<&0)) || exit 1; printf "%s  %s\n" "$$digest" "$$1"; }; fingerprint() { root=$$1; mkdir "$$root"; (cd "$$model"; test -f model.safetensors; set -- *.safetensors; test "$$#" -eq 1; test -f tokenizer.json; fdigest model.safetensors >"$$root/weights"; fdigest tokenizer.json >"$$root/vocabulary"; for file in *.json *.model *.tiktoken *.jinja; do if test -f "$$file"; then asset "$$file"; fi; done) >"$$root/assets"; }; \
	  fingerprint "$$work/before"; printf '%s' "$${TRANSLATION_MODEL_NAME:-local MLX checkpoint}" >"$$work/name"; \
	  { (cd "$$(dirname "$$engine")" && asset "$$(basename "$$engine")"); interpreter=$$(sed -n '1s/^#!//p' "$$engine"); prefix=$$(dirname "$$(dirname "$$interpreter")"); for meta in "$$prefix"/lib/python*/site-packages/mlx_lm-*.dist-info/METADATA "$$prefix"/lib/python*/site-packages/mlx-*.dist-info/METADATA; do if test -f "$$meta"; then sed -n -e '/^Name: /p' -e '/^Version: /p' "$$meta"; fi; done; } >"$$work/engine"; \
	  ./ck text translation/model.ck 3<"$$work/name" 4<"$$work/before/weights" 5<"$$work/before/vocabulary" 6<"$$work/engine" <"$$work/before/assets" >"$$work/model"; \
	  { printf '@review\n'; cat "$$input"; } >"$$work/open"; ./ck text lens/translate.ck 3<"$$work/model" <"$$work/open" >"$$work/request"; \
	  ./ck text translation/prompt.ck <"$$work/request" >"$$work/prompt"; ./ck text translation/settings.ck <"$$work/request" >"$$work/settings"; \
	  if test -s "$$work/prompt"; then set -- --model "$$model" --prompt -; while IFS= read -r arg; do set -- "$$@" "$$arg"; done <"$$work/settings"; \
	    if HF_HUB_OFFLINE=1 TRANSFORMERS_OFFLINE=1 "$$engine" "$$@" <"$$work/prompt" >"$$work/answer" 2>"$$work/diagnostic"; then status=1; code=0; else code=$$?; status=2; fi; \
	    fingerprint "$$work/after"; for part in weights vocabulary assets; do cmp "$$work/before/$$part" "$$work/after/$$part" || { echo 'Model files changed during translation.' >&2; exit 1; }; done; \
	  else status=0; code=0; : >"$$work/answer"; : >"$$work/diagnostic"; fi; \
	  printf '%s' "$$code" | $(CANONICAL_WORDS) >"$$work/code"; printf '%s' "$$status" | $(CANONICAL_WORDS) >"$$work/status"; ./ck text translation/respond.ck 3<"$$work/request" 4<"$$work/status" 5<"$$work/code" 6<"$$work/diagnostic" <"$$work/answer" >"$$work/reply"; \
	  ./ck text translation/review.ck 3<"$$work/request" <"$$work/reply"

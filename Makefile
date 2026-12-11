# The bootstrap's build. Its lines are counted at each build (graph node 5.9.2): the count is to fall
# as parts leave C for Form, and no fixed number holds work back.
# Nothing here needs more than a C compiler: no part of the old kernel builds or runs this repository.
CC ?= cc
CFLAGS = -std=c99 -O2 -Wall -Wextra -Werror
ifeq ($(shell uname -s),Linux)
LDLIBS ?= -pthread -ldl -lrt
endif
BOOT = bootstrap/ck.c bootstrap/fb.h
# A recipe under set -e ends at the first command that fails, and when that is x=$(./ck run ...) what the program answered
# is in x and nowhere else. Each recipe that sets -e then sets SAID: where the shell is bash (sh on macOS), the line that
# ended it is said with the target and the status, and for an assignment what the variable holds, up to 800 bytes. It speaks
# only while -e holds, so a cleanup that sets +e (an EXIT trap) stays quiet and a passing run says nothing. A ( ... ) group
# does not inherit the trap, and one that stops under -e ends silently: such a group sets SAID again as it begins. A failure
# inside a shell function, or in a shell that is not bash, ends as it did, with no line.
SAID = case "$${BASH_VERSION:-}" in ?*) trap 'ck_end=$$?; case $$- in *e*) printf "%s: ended with %s at: %s\n" "$@" "$$ck_end" "$$BASH_COMMAND" >&2; case "$$BASH_COMMAND" in [A-Za-z_]*=*) ck_var=$${BASH_COMMAND%%=*}; case "$$ck_var" in *[!A-Za-z0-9_]*) ;; *) eval "ck_said=\$${$$ck_var-}"; printf "%s: %s answered: %.800s\n" "$@" "$$ck_var" "$$ck_said" >&2;; esac;; esac;; esac' ERR;; esac;
LONG = ground/long-recursion.ck
# The run check-live asks: the same recursion, then an addition each 20 ms until the check notes #1004, so it outlives every ask.
HELD = ground/long-held.ck
STORE = ground/region-describes-itself.ck
# Images of starts at rest that a check makes lie in a folder of its own in the tree, ignored by git, which it removes.
IMAGES = "$$(mktemp -d "$$PWD/.ck-images.XXXXXX")"
# A running check can remove its private tree while another caller enumerates source.
FIND_NODES = find . -path './.*' -prune -o -name '*.ck'
# A start saves its images in the user's cache unless CK_IMAGES says where, and what make runs shares that folder with every
# checkout and with ./ck run directly; a check that must start cold makes a folder of its own ($(IMAGES)). The folder is held to
# 256 MB (region/save.ck's `most`, or CK_IMAGES_BYTES) and a sixteenth of the free disk, removing the image used longest ago: one
# content's add start, codec starts and lens starts are 49 MB, so at 64 MB a second checkout at another content pushed every image of
# the first out and each start in turn ran cold (10.9 G instructions for the add start), while three contents in turn, 148 MB, stayed
# warm (86 to 170 M); 256 MB holds five, and a checkout's own stale images, and those whose maker no longer holds them, are replaced.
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

all: ck fb kg seed-run

ck: $(BOOT)
	@echo "bootstrap: $$(cat $(BOOT) | wc -l | tr -d ' ') lines of C" >&2
	$(CC) $(CFLAGS) -o ck bootstrap/ck.c $(LDLIBS)

# The numeric port is the bootstrap called with an image alone (`ck IMAGE`, as `ck execute IMAGE` with its start keyed apart):
# seed-run is the same executable under the port's name, a file of its own that can be copied without ck beside it.
seed-run: ck
	cp -f ck $@

# The observer: a second process that shows, records and replays a framebuffer.
fb: tools/fb.c bootstrap/fb.h
	$(CC) $(CFLAGS) -o fb tools/fb.c $(LDLIBS)

# The claim graph's checker.
kg: tools/kg.c
	$(CC) $(CFLAGS) -o kg tools/kg.c

# Node files are stored as records (spec/node-encoding.md, section 8); git shows them through the lens. Run once per clone.
views: ck
	git config diff.ck.textconv "sh -c './ck text lens/to-words.ck lens/all.ck < \"\$$0\"'"

# bootstrap/fb.h is made from nodes: the catalogue's words and the layout of the region's records. So is
# region/places.ck, the places of the head that machine code reads, as numbers, so code made from it holds no words.
# Each program answers its records, written by bin.write, and 'ck text' writes them: no print is read back.
PLACES = printf '(seq (step (read (file "form/nodes.ck"))) (step (read (file "region/layout.ck"))) (bin.write (fb.places)))' | ./ck text lens/to-nodes.ck lens/all.ck > .ck-places.run && ./ck text .ck-places.run
# form/print.ck, the printer of the answer line, is made by form/printer.ck: the walked printer and, beside it, the leaf
# the emitter compiles of the printer for AArch64, run where the layout version is the one it was made for.
PRINTER = printf '(seq (step (read (file "form/nodes.ck"))) (bin.write (step (read (file "form/printer.ck")))))' | ./ck text lens/to-nodes.ck lens/all.ck > .ck-printer.run && ./ck text .ck-printer.run
# ice/port.ck, the numeric port, is made by form/port.ck: the recipe that reads a request and writes a reply, and beside it the
# leaves the emitter made for the reads, the writes and the call of the bootstrap's reply, for AArch64.
PORT = printf '(seq (step (read (file "form/nodes.ck"))) (bin.write (step (read (file "form/port.ck")))))' | ./ck text lens/to-nodes.ck lens/all.ck > .ck-port.run && CK_MEMORY_BYTES=2147483648 ./ck text .ck-port.run
# ice/ledger.ck, the leaf that reads and writes the walked ledger, is made by form/ledger.ck from form/walked-ledger.ck: the emitter compiles
# it for AArch64 with the doors open, flock, lseek, read, write and close (form/doors.ck) and raw loads and stores (fb.memory-area). A process
# reads it when it asks the ledger whether its start is due, as every run that enters a start does.
LEDGER = printf '(seq (step (read (file "form/nodes.ck"))) (bin.write (step (read (file "form/ledger.ck")))))' | ./ck text lens/to-nodes.ck lens/all.ck > .ck-ledger.run && ./ck text .ck-ledger.run
# ice/remake.ck, the leaf that makes a start's nodes again in a substrate's lane, is made by share/remake-leaf.ck from share/remake.ck: the emitter
# compiles it for AArch64 over raw loads, stores and swaps (fb.memory-area) at the places region/layout.ck gives. It asks the bootstrap nothing. A
# process holds it in the cell of `substrate` when it loads share/load.ck, and the door adopt calls it there.
REMAKE = printf '(seq (step (read (file "form/nodes.ck"))) (bin.write (step (read (file "share/remake-leaf.ck")))))' | ./ck text lens/to-nodes.ck lens/all.ck > .ck-remake.run && ./ck text .ck-remake.run
# ice/remake-x86.ck is the same leaf for x86_64, written by share/remake-leaf-x86.ck through nums/floor-x86.ck; share/load.ck holds it on amd64-sysv.
REMAKE_X86 = printf '(seq (step (read (file "form/nodes.ck"))) (bin.write (step (read (file "share/remake-leaf-x86.ck")))))' | ./ck text lens/to-nodes.ck lens/all.ck > .ck-remake-x86.run && ./ck text .ck-remake-x86.run
# ice/tally.ck, the leaf that adds a row of a process that ends to the area `tallies` of a region named by CK_WALKED, is made by form/tally.ck from
# the same form/walked-ledger.ck, with shm_open, mmap, getrusage and getpgrp beside the doors above. A process reads it only when CK_WALKED is set.
TALLY = printf '(seq (step (read (file "form/nodes.ck"))) (bin.write (step (read (file "form/tally.ck")))))' | ./ck text lens/to-nodes.ck lens/all.ck > .ck-tally.run && ./ck text .ck-tally.run
# form/stage.aarch64.ck is a start that, on AArch64, reads the writer, writes base.floor with itself, notes the leaf as base.stage
# and gives back the rest: what it read, bound and made. form/base.aarch64.ck attaches the leaf when a program reads it. Its image is kept
# by the content of what it read, so the leaf is written once per machine for each writer and entered after; elsewhere it
# writes nothing and base.floor walks. The seed is built through it; a writer changed on purpose, as the checks plant, is built
# without it. STAGE_FIXED answers whether that leaf writes itself. A start through the stage keeps its image in the shared folder
# whatever CK_IMAGES names, as make header does, so a target of the full run, whose folder is its own, enters the leaf the
# machine wrote for that writer and does not write it again (5 s of a core).
# A stage folder, the stage's leaves and the passes made in an empty image folder, is made under STAGE_BYTES: check-header
# makes one under that bound, with the machine stack of the full run, which is charged with it, and builds the seed through it.
STAGE = form/stage.aarch64.ck
STAGE_BYTES := 134217728
STAGED = env -u CK_IMAGES ./ck text
STAGE_FIXED = printf '(seq (step (read (file "form/nodes.ck"))) (step (read (file "region/layout.ck"))) (step (read (file "form/baseline.aarch64.ck"))) (step (read (file "form/base.aarch64.ck"))) (let held-leaf (held base.stage) (if held-leaf (if ((outcome (native (first (child held-leaf (range 0 (count held-leaf)))) (base.staged))) = (tuple "node" held-leaf)) "fixed point" "moved") "walked")))' | ./ck text lens/to-nodes.ck lens/all.ck > .ck-fixed.run && $(STAGED) .ck-fixed.run $(STAGE)
header: ck
	./ck text form/template-bindings.ck > .ck-templates && mv .ck-templates nums/templates.ck
	./ck text region/header.ck > .ck-header && mv .ck-header bootstrap/fb.h
	$(PLACES) > .ck-places && mv .ck-places region/places.ck && rm -f .ck-places.run
	$(PRINTER) > .ck-print && mv .ck-print form/print.ck && rm -f .ck-printer.run
	$(LEDGER) > .ck-ledger && mv .ck-ledger ice/ledger.ck && rm -f .ck-ledger.run
	$(REMAKE) > .ck-remake && mv .ck-remake ice/remake.ck && rm -f .ck-remake.run
	$(REMAKE_X86) > .ck-remake-x86 && mv .ck-remake-x86 ice/remake-x86.ck && rm -f .ck-remake-x86.run
	$(TALLY) > .ck-tally && mv .ck-tally ice/tally.ck && rm -f .ck-tally.run
	$(STAGED) form/seed.ck $(STAGE) > .ck-seed && mv .ck-seed ice/seed.ck
	$(PORT) > .ck-port && mv .ck-port ice/port.ck && rm -f .ck-port.run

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
$(KINDS): ck $(filter-out ./nums/kinds.ck,$(shell $(FIND_NODES) -print))
	@set -eu; $(SAID) ulimit -s 65520; export CK_MEMORY_BYTES=1073741824; \
	  work=$$(mktemp -d .ck-kinds.XXXXXXXX); trap 'rm -rf "$$work"' EXIT; \
	  mkdir -p "$(KINDS_KEPT)"; kept="$(KINDS_KEPT)/$$($(KINDS_KEY))"; \
	  if [ -s "$$kept" ]; then touch "$$kept"; cp "$$kept" "$$work/answer"; else \
	  $(KIND_FILES) >"$$work/files"; \
	  printf 'write\n%s/files\n' "$$work" | ./ck text nums/kind-check.ck >"$$work/answer"; \
	  cp "$$work/answer" "$$kept.$$$$" && mv "$$kept.$$$$" "$$kept"; \
	  b=0; ls -t "$(KINDS_KEPT)" | while IFS= read -r f; do b=$$((b + $$(wc -c < "$(KINDS_KEPT)/$$f"))); [ $$b -le $(KINDS_KEPT_BYTES) ] || rm -f "$(KINDS_KEPT)/$$f"; done; fi; \
	  mv "$$work/answer" "$@"

# The lexicon and the stored files are kept by programs in Form; what Form cannot do yet is a line here, never a script.
# make mint NAMES="a.b c.d" gives each name lens/words.ck lacks a number derived from the name itself, between 2^19 and 2^20 (the
# first bytes of its id, and the next free one above where that is taken), so two branches that mint the same word agree,
# and takes away the second row of a word written twice (lens/mint.ck); with no names it only takes those away.
mint: ck
	@printf 'lens/words.ck\n%s\n' "$(NAMES)" | ./ck text lens/mint.ck > .ck-words || { cat .ck-words; rm -f .ck-words; exit 1; }; mv .ck-words lens/words.ck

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
ask: ck
	@{ printf '%s\n' "$$Q"; if [ -n "$${IN:-}" ]; then cat "$$IN"; else $(NODE_FILES); fi; } | ./ck text nums/ask.ck > .ck-asked || \
	  { printf 'not asked: '; sed 's/^fault //' .ck-asked | ./ck text lens/show-canonical.ck lens/all.ck; echo; rm -f .ck-asked; exit 1; }; cat .ck-asked; rm -f .ck-asked

# make account shows what is claimed on the shared resource account (ACCOUNT, default /ck.account): bytes held,
# GPU places held, and one row per claim (slot, owner pid, resource, amount, instant of the lease, 0 for standing).
# It is read by a program in Form (ground/account-show.ck); fb does not show these rows.
account: ck
	@where=$$(mktemp); trap 'rm -f "$$where"' EXIT; printf '(seq (note "account" "%s") (note "rows" yes) (note "drop" %s))' "$${ACCOUNT:-/ck.account}" "$${DROP:-no}" | ./ck text lens/to-nodes.ck lens/all.ck > "$$where"; ./ck run ground/account-show.ck "$$where"

# make save NAME=bare-reads Q='...' keeps a query under a name, as a row of nums/queries.ck; saved("bare-reads") asks it.
save: ck
	@: "$${NAME:?the name the query is kept under}"; printf '%s\n%s\n' "$$NAME" "$$Q" | ./ck text nums/save.ck > .ck-queries || { cat .ck-queries; rm -f .ck-queries; exit 1; }; \
	  mv .ck-queries nums/queries.ck

# make merge-nodes BASE=old OURS=mine THEIRS=other merges two changes of one stored file through their views and stores the
# result in OURS. The lens shows and reads; the joining of three texts by lines is git's, which Form has no program for yet.
# Where the two changes meet, OURS.view is left with both for a person to settle. In a git merge the three are
# `git show :1:F`, `:2:F` and `:3:F`. Where two lexicons meet, their rows stand and each word we added is minted on theirs:
# its number is derived from the word, so it is the one our files already hold, and a word that took another is named.
merge-nodes: ck
	@set -e; $(SAID) : "$${BASE:?the file both began from}" "$${OURS:?our file, which takes the result}" "$${THEIRS:?their file}"; \
	  d=$$(mktemp -d "$$PWD/.ck-merge.XXXXXX"); trap 'rm -rf "$$d"' EXIT; \
	  ./ck text lens/to-words.ck lens/all.ck < "$$BASE" > "$$d/base"; ./ck text lens/to-words.ck lens/all.ck < "$$OURS" > "$$d/ours"; ./ck text lens/to-words.ck lens/all.ck < "$$THEIRS" > "$$d/theirs"; \
	  if git merge-file -L ours -L base -L theirs "$$d/ours" "$$d/base" "$$d/theirs"; then \
	    ./ck text lens/to-nodes.ck lens/all.ck < "$$d/ours" > "$$d/merged" || { cat "$$d/merged"; echo "merge-nodes: the joined view is not read back"; exit 1; }; mv "$$d/merged" "$$OURS"; echo "merge-nodes: merged into $$OURS"; \
	  elif ./ck text lens/to-words.ck lens/all.ck < "$$THEIRS" | head -1 | grep -q '^(bind lens.words$$'; then \
	    sed -n 's/^ *(list "\([^"]*\)" .*/\1/p' "$$d/base" | sort > "$$d/had"; sed -n 's/^ *(list "\([^"]*\)" .*/\1/p' "$$d/theirs" | sort > "$$d/theirs-names"; \
	    ./ck text lens/to-words.ck lens/all.ck < "$$OURS" | sed -n 's/^ *(list "\([^"]*\)" .*/\1/p' | sort | comm -23 - "$$d/had" | comm -23 - "$$d/theirs-names" > "$$d/added"; \
	    { printf '%s\n' "$$THEIRS"; tr '\n' ' ' < "$$d/added"; printf '\n'; } | ./ck text lens/mint.ck > "$$d/merged" || { cat "$$d/merged"; exit 1; }; \
	    { printf '(let names (quote (list'; sed 's/.*/ "&"/' "$$d/added" | tr -d '\n'; printf '))'; \
	      printf ' ours (seq (step (read (file "%s"))) (lens.words)) merged (seq (step (read (file "%s"))) (lens.words))' "$$OURS" "$$d/merged"; \
	      printf ' row {rows w | (first (choice (let r (child rows (range 0 (count rows))) (when ((child r 0 list) = w) r)) no))}'; \
	      printf ' (all (let w (child names (range 0 (count names))) (when (not ((child (call row ours w) 1 list) = (child (call row merged w) 1 list))) w))))\n'; } \
	      | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/same.ck"; moved=$$(./ck run "$$d/same.ck"); \
	    [ "$$moved" = 'node (#16)' ] || { echo "merge-nodes: a word we added took another number on theirs ($$moved); store our files again through their words"; exit 1; }; \
	    mv "$$d/merged" "$$OURS"; echo "merge-nodes: the lexicons met; their rows stand and the $$(wc -l < "$$d/added" | tr -d ' ') words we added were minted on theirs with the numbers they had here"; \
	  else cp "$$d/ours" "$$OURS.view"; echo "merge-nodes: the two changes meet; settle $$OURS.view, then read it back with lens/to-nodes.ck into a new file"; exit 1; fi

# A run whose targets are process groups of their own is ended from outside them all. $(call guard,DIR), said by the run's shell,
# starts a process in a group of its own, no job of that shell's, so its waits are not for it, that waits until the shell is
# gone, however it went, a kill -9 of its whole group among the ways, then ends every group DIR/groups names, and the run's own
# region process (DIR/run.pid), and takes DIR away. It looks twice, since a shell killed alone leaves lanes that may be starting
# a target. $(call grouped,DIR) before a command makes it one of those groups: it names itself while still in the run's group,
# so no kill finds it in neither, and a run already gone starts nothing.
guard = (perl -e 'setpgrp;my ($$run, $$dir) = @ARGV; select(undef, undef, undef, 0.2) while kill 0, $$run; for my $$look (1, 2) { for my $$list (["groups", -1], ["run.pid", 1]) { open my $$in, "<", "$$dir/$$list->[0]" or next; while (<$$in>) { kill "KILL", $$list->[1] * $$1 if /^(\d+)/ } } select(undef, undef, undef, 0.3) } system "rm", "-rf", $$dir' $$$$ "$(1)" < /dev/null > /dev/null 2>&1 &);
grouped = perl -e 'my $$run = shift; my $$list = shift; kill(0, $$run) or exit 1; open my $$out, ">>", $$list or exit 1; print $$out "$$$$\n"; close $$out; setpgrp; exec @ARGV' $$$$ "$(1)/groups"

# A run's shell with one grouped target, a shell waiting HOLD seconds on a child of its own, which it then waits for as the run's
# lanes are waited for; PID gets the shell, the run's folder and, from the target, the child.
HOLD ?= 45
planted-run:
	@t=$$(mktemp -d "$(DIR)/run.XXXXXX"); $(call guard,$$t) echo "$$$$ $$t" > "$(PID).run"; $(call grouped,$$t) sh -c 'sleep $(HOLD) & echo $$! > "$$0"; wait' "$(PID)" & wait

# A check's shell that leaves WAY while a run of its own waits for a signal; its pid is written to PID.
planted-ends: ck
	@$(ends_started); trap 'ends $$$$' EXIT; CK_MEMORY_BYTES=134217728 ./ck run $(HELD) > /dev/null 2>&1 & echo $$! > "$(PID)"; sleep 0.5; \
	  case "$(WAY)" in fails) exit 1;; stopped) kill -TERM $$$$; sleep 5;; killed) kill -9 $$$$;; esac

# Wait until the region named $name stands, for at most ten seconds.
up = n=0; until ./fb show $$name > /dev/null 2>&1; do n=$$((n+1)); [ $$n -gt 2400 ] && break; sleep 0.025; done

# One real run, watched live: the long recursion runs while a second process records its
# memory every 5 ms; then the recording is replayed and the answer is asked who wrote it.
watch: ck fb
	@$(ends_started); name=/ck.watch.$$$$; trap 'ends $$$$' EXIT; CK_FB=$$name ./ck run $(LONG) & $(up); ./fb record $$name .ck-watch.rec 5; \
	  ./fb play .ck-watch.rec | head -3; ./fb play .ck-watch.rec | tail -1; ./fb play .ck-watch.rec -1 | grep '^outcome'; \
	  ./fb drop $$name; rm -f .ck-watch.rec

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
BENCH_LOOP = {n | (if (n = 0) 0 (call (self) (n - 1)))}
BENCH_FIB = {n | (if (n < 2) n ((call (self) (n - 1)) + (call (self) (n - 2))))}
bench: ck fb
	@set -eu; $(SAID) work=$$(mktemp -d "$$PWD/.ck-bench.XXXXXX"); name=/ck.bench.$$$$; trap './fb drop $$name > /dev/null 2>&1 || true; rm -rf "$$work"' EXIT; \
	  export CK_IMAGES="$$work/images" CK_MEMORY_BYTES=$${CK_MEMORY_BYTES:-2147483648}; mkdir "$$CK_IMAGES"; ulimit -s 65520 2> /dev/null || true; \
	  run() { got=$$( { /usr/bin/time -l ./ck run "$$1" 2> "$$work/time"; } 2>&1 ) || true; \
	    [ "$$got" = "$$2" ] || { echo "bench: $$1 answered '$$got', expected '$$2'" >&2; exit 1; }; awk '/instructions retired/ { print $$1 }' "$$work/time"; }; \
	  steps() { CK_FB=$$name ./ck run "$$1" > /dev/null 2>&1 || true; \
	    ./fb show $$name | awk '/^frame/ { for (i = 1; i < NF; i++) if ($$i == "step") print $$(i + 1) }'; ./fb drop $$name > /dev/null 2>&1; }; \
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
check: test-inventory $(CHECK_FLOWS)

# One slot per ground expectation or named Makefile check, including host-specific checks. With them, what the repository
# holds: two queries of nums/queries.ck ask the tracked files against the rows of ground/repository.ck, which file has no
# row and which node file is not stored records, so a new kind of file is a row someone writes, and a script or a tool in
# another language is not kept. `git ls-files | make ask Q='saved("inventory")' IN=/dev/stdin` counts them by kind.
test-inventory: ck
	@set -e; $(SAID) paths=$$(./ck text ground/paths.ck); ground=$$(printf '%s' "$$paths" | awk 'END {print NR}'); \
	  flows=$(words $(sort $(CHECK_FLOWS) $(FULL_ONLY))); total=$$((ground + flows)); \
	  echo "maintained tests: $$total/$(TEST_LIMIT) ($$ground ground, $$flows Makefile)"; \
	  [ "$$total" -le "$(TEST_LIMIT)" ] || { echo "replace or consolidate an existing test"; exit 1; }
	@set -e; $(SAID) if tracked=$$(git ls-files 2>/dev/null) && [ -n "$$tracked" ]; then \
	  asked() { { printf '%s\n' "$$1"; cat "$$work/asked"; } | ./ck text nums/ask.ck | sed "s/\$$/ $$2/"; }; \
	  both() { asked 'saved("files-without-a-row")' 'has no row'; asked 'saved("node-files-not-stored")' 'is not stored records'; }; \
	  work=$$(mktemp -d "$$PWD/.ck-repository.XXXXXX"); trap 'rm -rf "$$work"' EXIT; printf '%s\n' "$$tracked" > "$$work/asked"; other=$$(both); \
	  [ -z "$$other" ] || { echo "the repository holds nodes, the bootstrap's C, the Makefile and pages; a file of another kind is transmuted into nodes or given a row in ground/repository.ck:"; echo "$$other"; exit 1; }; \
	  printf '(add 1 2)' > "$$work/text.ck"; \
	  printf '%s\n' tools/helper.sh Makefile "$$work/text.ck" ground/add.ck tools/helper.c notes.md > "$$work/asked"; planted=$$(both | tr '\n' ';'); \
	  [ "$$planted" = "tools/helper.sh has no row;tools/helper.c has no row;$$work/text.ck is not stored records;" ] || { echo "repository: a script, a C tool and a node file kept as text were not the three named: $$planted"; exit 1; }; \
	  cp ground/add.ck "$$work/trail.ck"; printf '@form env 0 12 0 12\n' >> "$$work/trail.ck"; trail=$$(./ck run "$$work/trail.ck" 2>&1) && trail="read: $$trail"; \
	  [ "$$trail" = "refused trailing" ] || { echo "repository: a stored file with a line of text after its records was not refused as trailing: $$trail"; exit 1; }; \
	  away=$$(cd "$$work" && "$(CURDIR)/ck" run "$(CURDIR)/ground/add.ck" 2>&1) || true; [ "$$away" = "node [#4 2a]" ] || { echo "repository: a run started in another folder did not find the tree's files beside its executable: $$away"; exit 1; }; \
	  root=$$(printf '%s\n' 'by-id("7f9c9e31ac8256ca2f258583df262dbc7d6f68f2a03043d5c99a4ae5a7396ce9")' | ./ck text nums/ask.ck); [ "$$root" = root ] || { echo "query: by-id of the root's id answered '$$root'"; exit 1; }; \
	  if printf '%s\n' 'by-id("7f9c9e31ac8256ca2f258583df262dbc7d6f68f2a03043d5c99a4ae5a7396ce8")' | ./ck text nums/ask.ck > /dev/null 2>&1; then echo "query: an id no node has was answered"; exit 1; fi; \
	  staged=$$(printf '%s\n' 'node("** :child | count")' 'node("* | sum")' 'node("* | tally(.0)")' 'node("* | group(.0)")' 'node("* | distinct")' | while read -r q; do printf '%s\n' "$$q" | ./ck text nums/ask.ck 2>&1; done | tr '\n' ';'); \
	  [ "$$staged" = '(q.count (q.then (q.deep) (q.is child)));(q.sum (q.each));(q.tally (q.each) (q.at 0));(q.group (q.each) (q.at 0));(q.distinct (q.each));' ] || { echo "query: a stage whose answer is a number or a list was not read as a stage: $$staged"; exit 1; }; \
	  kind=$$(printf '%s\n' 'lines open ^' nums/query.ck | ./ck text nums/ask.ck 2>&1); [ "$$kind" = '(b.instance b.package r.search)' ] || { echo "query: the blueprint of a package, which is a node and not an entry, answered '$$kind'"; exit 1; }; \
	  echo "repository: $$(printf '%s\n' "$$tracked" | awk 'END {print NR}') tracked files are nodes, the bootstrap's C, the Makefile and its parts, pages, or have a row in ground/repository.ck; a script, a C tool and a node file kept as text are named"; fi

check-bml: ck
	@got=$$(printf 'nums/bml.ck\n10 - 3 - 2\n' | ./ck text nums/read.ck | ./ck run /dev/stdin nums/run.ck) && \
	  [ "$$got" = 'node [#4 09]' ] || { echo "BML expression returned '$$got', expected 9"; exit 1; }; \
	  echo "BML: the source expression 10 - 3 - 2 ran as numeric nodes and returned 9"

# Build-time lens and Apple toolchain. The resulting image runs on its own.
export METAL_RECIPE METAL_INPUTS METAL_APPLICATION METAL_IMAGE METAL_LIBRARY
metal-image: ck
	@set -eu; $(SAID) : "$${METAL_RECIPE:?set METAL_RECIPE to a NUMS declaration}" "$${METAL_INPUTS:?set METAL_INPUTS to a list of byte leaves}" "$${METAL_IMAGE:?set METAL_IMAGE to the output path}"; \
	  work=$$(mktemp -d); out=; trap 'rm -rf "$$work"; if [ -n "$$out" ]; then rm -f "$$out"; fi' EXIT; \
	  library=$${METAL_LIBRARY:-}; \
	  if [ -z "$$library" ]; then \
	    ./ck text nums/metal-source.ck < "$$METAL_RECIPE" > "$$work/kernel.metal" || { cat "$$work/kernel.metal" >&2; exit 1; }; \
	    xcrun -sdk macosx metal -std=macos-metal2.4 -c "$$work/kernel.metal" -o "$$work/kernel.air"; \
	    library="$$work/kernel.metallib"; xcrun -sdk macosx metallib "$$work/kernel.air" -o "$$library"; \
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
  $(CC) -arch $$cpu $(CFLAGS) -o "$$runner" bootstrap/ck.c || exit 1; fi
endef

check-image: seed-run
	@set -e; $(SAID) $(ends_started); root=$$PWD; work=$$(mktemp -d); images=$(IMAGES); trap 'ends $$$$; rm -rf "$$work" "$$images"' EXIT; mkdir "$$work/run"; \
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
	  mkfifo "$$work/turns" "$$work/returns"; \
	  (cd "$$work/run" && exec "$$root/seed-run" image) <"$$work/turns" >"$$work/returns" & worker=$$!; \
	  exec 5>"$$work/turns" 6<"$$work/returns"; \
	  for part in first second; do ./ck text resident/call.ck 3<"$$work/policy" 4<"$$work/$$part" <&6 >"$$work/$$part.out"; done; \
	  exec 5>&- 6<&-; wait "$$worker"; \
	  [ "$$(printf verify | ./ck text ground/resident-case.ck 3<"$$work/first.out" 4<"$$work/second.out")" = '#33' ]; \
	  echo "image: the standalone runtime answered by content id from a directory containing only the image, cold and entered from its start saved at rest, the same bytes; a second checkout, its own executable folder and directory, entered that image and replied the same bytes; the reply naming the image's own root is the image file, an id no node has is refused and the next request read, and a request cut short is refused and the port leaves with 1"; \
	  if ./ck text ground/paths.ck ground/for-host.ck | grep -Fxq ground/host-refused.ck; then \
	    name=/ck.image.$$$$; trap 'rc=$$?; set +e; ends '$$$$'; ./fb drop '$$name' 2>/dev/null; rm -rf "$$work" "$$images"; exit $$rc' EXIT; idof() { printf '(#78 #%s)' $$1 | $(NODES) | ./ck text /dev/stdin; }; \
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
	  echo "account: every combination of claims, as held by the account and as counted by a plain reference, agree; each of three planted wrong references differs; empty, lifecycle, renewal, failure, expiry and capacity are pinned: $$got"; \
	  account=/ck.account.$$$$; holder=0; trap 'if [ "$$holder" != 0 ]; then kill -9 $$holder 2>/dev/null || true; fi; ./fb drop $$account > /dev/null 2>&1 || true; ends $$$$; rm -rf "$$work" "$$images"' EXIT; \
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
	    ./ck run ground/account-worker.ck "$$work/where-race$$1" 4<"$$work/a-to-b" 3>"$$work/b-to-a" > "$$work/race.b" 2>&1 & second=$$!; \
	    wait $$first || true; wait $$second || true; a=$$(number "$$(cat "$$work/race.a")"); b=$$(number "$$(cat "$$work/race.b")"); won=$$(( (a ^ b) == 65535 && (a & b) == 0 )); none=$$(( (a | b) == 0 )); }; \
	  rm -f "$$work/held"; ./ck run ground/account-worker.ck "$$work/where-fill" > "$$work/worker.out" 2>&1 & holder=$$!; marked; \
	  race no; test "$$won" = 1 || { echo "account: with one place left on the GPU two processes asking at once, in 16 rounds, did not each round give it to exactly one: $$a $$b"; exit 1; }; \
	  race yes; test "$$none" = 1 || { echo "account: the old rule (both take, both look, both give back) did not leave every round without a winner: $$a $$b"; exit 1; }; \
	  kill -9 $$holder; wait $$holder 2>/dev/null || true; holder=0; \
	  echo "account: with one place left, two processes synchronizing their requests in 16 rounds were given it, each round, to exactly one; the old rule (both take, both look, both give back) left every round without one"; \
	  if [ "$$(uname -s)" = Darwin ] && xcrun -sdk macosx metal -v >/dev/null 2>&1; then \
	    printf '(has-target metal-map64)' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/target"; \
	    gpu=$$(./ck run "$$work/target" host/metal-all.ck); case "$$gpu" in 'node #32') exit 0;; 'node #33') ;; *) echo "$$gpu"; exit 1;; esac; \
	    $(MAKE) --no-print-directory metal-image METAL_RECIPE=ground/metal-polynomial.ck METAL_INPUTS=ground/metal-vectors.ck METAL_APPLICATION=ground/metal-application.ck METAL_IMAGE="$$work/run/image"; \
	    ./ck text ground/metal-requests.ck > "$$work/requests"; \
	    rm -f "$$images"/*.image; (cd "$$work/run" && CK_IMAGES= "$$root/seed-run" image) < "$$work/requests" > "$$work/cold"; \
	    (cd "$$work/run" && "$$root/seed-run" image) < "$$work/requests" > "$$work/replies"; saved=$$(ls -i "$$images"); test -n "$$saved"; \
	    (cd "$$work/run" && "$$root/seed-run" image) < "$$work/requests" > "$$work/warm"; \
	    cmp -s "$$work/cold" "$$work/replies" && cmp -s "$$work/cold" "$$work/warm" && [ "$$saved" = "$$(ls -i "$$images")" ] || { echo "Metal: the replies of a start entered from its image differ from a cold start's, or it was not entered"; exit 1; }; \
	    got=$$(./ck run ground/metal-replies.ck < "$$work/replies"); test "$$got" = 'node #33' || { echo "Metal replies differed: $$got"; exit 1; }; \
	    echo "Metal: direct, attached and batched calls by ID agree with NUMS frames, cold and entered from the image of the start that loads them, the device opened after"; \
	    printf '(note "rounds" %s)' "$(METAL_ROUNDS)" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/rounds"; \
	    ./ck text nums/matvec-source.ck > "$$work/matvec.metal"; \
	    xcrun -sdk macosx metal -std=macos-metal2.4 -fno-fast-math -ffp-contract=off -c "$$work/matvec.metal" -o "$$work/matvec.air"; xcrun -sdk macosx metallib "$$work/matvec.air" -o "$$work/matvec.metallib"; \
	    xcrun -sdk macosx metal -std=macos-metal2.4 -ffast-math -ffp-contract=fast -c "$$work/matvec.metal" -o "$$work/fused.air"; xcrun -sdk macosx metallib "$$work/fused.air" -o "$$work/fused.metallib"; \
	    printf '(seq (note "dir" "%s/") (note "fused" "%s"))' "$$work" "$$work/fused.metallib" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/matvec-where"; \
	    peer=./ck; for cpu in arm64 x86_64; do \
	      if ! arch -$$cpu /usr/bin/true 2>/dev/null; then echo "matvec: $$cpu unavailable"; continue; fi; \
	      $(darwin_test_runner); if [ "$$runner" != ./ck ]; then peer="$$runner"; fi; \
	      case "$$runner" in /*) image_runner=$$runner;; *) image_runner="$$root/$$runner";; esac; \
	      (cd "$$work/run" && CK_IMAGES= "$$image_runner" execute image) < "$$work/requests" > "$$work/reply-$$cpu"; \
	      cmp "$$work/replies" "$$work/reply-$$cpu" || { echo "Metal: $$cpu image replies differ from seed-run"; exit 1; }; \
	      got=$$(CK_NO_BOOT=1 "$$runner" run ground/metal-holds.ck "$$work/rounds" < "$$work/run/image"); test "$$got" = 'node (#16)' || { echo "Metal: $$cpu maps or release after a fault differed: $$got"; exit 1; }; \
	      echo "Metal: $$cpu by-ID image replies match NUMS frames and resources are released after a fault"; \
	      got=$$(CK_NO_BOOT=1 "$$runner" run ground/matvec-pair.ck "$$work/matvec-where" < "$$work/matvec.metallib"); \
	      case "$$got" in 'node (#16 #33 '*) ;; *) echo "matvec: $$cpu CPU, Metal, admission or planted error differed: $$got"; exit 1;; esac; \
	      echo "matvec: $$cpu CPU and Metal match the reference, detect planted errors and respect admission"; \
	    done; \
	    account=/ck.matvec.$$$$; holder=0; trap 'if [ "$$holder" != 0 ]; then kill -9 $$holder 2>/dev/null || true; fi; ends $$$$; rm -rf "$$work" "$$images"' EXIT; \
	    row() { printf '(seq (note "shared fixture" yes) (note "dir" "%s/") (note "fused" "%s") (note "account" "%s") (note "marker" "%s/held") %s)' "$$work" "$$work/fused.metallib" "$$account" "$$work" "$$2" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/where-$$1"; }; \
	    row hold '(note "role" "holder")'; row cpu '(note "expect" "cpu")'; row gpu '(note "expect" "gpu")'; row any '(note "expect" "any")'; row last '(seq (note "expect" "late") (note "patience" 1) (note "learn" yes))'; \
	    row before '(seq (note "measure" 2) (note "expect" "none"))'; row after '(seq (note "measure" 2) (note "expect" "slower") (note "drop" yes))'; \
	    ./ck run ground/account-hold.ck "$$work/where-hold" > "$$work/hold.out" 2>&1 & holder=$$!; ticks=0; \
	    while [ ! -s "$$work/held" ] && [ "$$ticks" -lt 100 ]; do sleep 0.1; ticks=$$((ticks + 1)); done; test -s "$$work/held"; \
	    got=$$(CK_NO_BOOT=1 "$$peer" run ground/matvec-pair.ck "$$work/where-cpu" < "$$work/matvec.metallib"); \
	    case "$$got" in 'node (#16 #33 '*) ;; *) echo "matvec: with four live claims on the GPU held by another process the chooser did not leave every call to the CPU, or an answer differed: $$got"; exit 1;; esac; \
	    kill -9 $$holder; wait $$holder 2>/dev/null || true; holder=0; \
	    got=$$(CK_NO_BOOT=1 "$$peer" run ground/matvec-pair.ck "$$work/where-gpu" < "$$work/matvec.metallib"); \
	    case "$$got" in 'node (#16 #33 '*) ;; *) echo "matvec: after the holder was killed its claims were not dropped and the GPU was not used, or an answer differed: $$got"; exit 1;; esac; \
	    ./ck run ground/matvec-pair.ck "$$work/where-any" < "$$work/matvec.metallib" > "$$work/two.a" & first=$$!; \
	    CK_NO_BOOT=1 "$$peer" run ground/matvec-pair.ck "$$work/where-any" < "$$work/matvec.metallib" > "$$work/two.b" & second=$$!; \
	    wait $$first; wait $$second; \
	    for two in a b; do got=$$(cat "$$work/two.$$two"); case "$$got" in 'node (#16 #33 '*) ;; *) echo "matvec: two processes at once on one account, answers differed: $$got"; exit 1;; esac; done; \
	    got=$$(./ck run ground/account-show.ck "$$work/where-before"); \
	    case "$$got" in 'node (#16 #33 '*) ;; *) echo "matvec: before any process learned, the account already held a measure of the GPU (yes or no, scale, calls): $$got"; exit 1;; esac; \
	    got=$$(./ck run ground/matvec-pair.ck "$$work/where-last" < "$$work/matvec.metallib"); \
	    case "$$got" in 'node (#16 #33 '*) ;; *) echo "matvec: with a patience of 1 ns (the row matvec.patience) a call the device had not finished was not answered by the CPU with the reference's bytes, or the account was not left empty (yes or no, calls that needed no device, calls the CPU answered, dropped, calls that waited out the bound): $$got"; exit 1;; esac; late=$$got; \
	    got=$$(./ck run ground/account-show.ck "$$work/where-after"); \
	    case "$$got" in 'node (#16 #33 '*) ;; *) echo "matvec: after another process's calls waited out their bound, a third process did not read the GPU's scale risen above as predicted in the account, or it was not dropped (yes or no, scale, calls): $$got"; exit 1;; esac; slower=$$got; \
	    printf '\000\064\000\000\000\070\000\000\000\074\000\000\000\100\000\000' > "$$work/metal-decode-matrix.bin"; \
	    printf '(seq (note "matrix" "%s"))' "$$work/metal-decode-matrix.bin" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/metal-decode-where"; \
	    got=$$(CK_FB=/ck.metaldecode.$$$$ ./ck run ground/model-metal-live.ck "$$work/metal-decode-where" < "$$work/matvec.metallib"); \
	    out=$$(./fb show /ck.metaldecode.$$$$ 2>/dev/null | grep '^outcome'); ./fb drop /ck.metaldecode.$$$$ >/dev/null 2>&1 || true; \
	    case "$$got" in 'node (#16 [#2 66656174757265] [#2 6d6574616c2d686f73742d6465636f64652d68656c64] [#4 03] #33 [#2 6d6574616c2d6c6976652d64657074682d68656c64])') ;; *) echo "metal-live-depth live: $$got"; exit 1;; esac; \
	    echo "$$out" | grep -q 'feature' || { echo "metal-live-depth live: FB outcome missing feature ($$out)"; exit 1; }; \
	    echo "$$out" | grep -q 'metal-live-depth-held' || { echo "metal-live-depth live: FB outcome missing depth ($$out)"; exit 1; }; \
	    echo "matvec: chosen by the live account across processes: with the GPU held by another process every call went to the CPU, with its claimant killed every call was given to the GPU (one that waited out its bound answered by the CPU), two processes at once on one account gave the reference bytes, with a patience of 1 ns every call the device had not finished by its bound was answered by the CPU with the reference bytes ($$late), and a third process read the GPU's scale in the account risen from none to above as predicted by those late calls ($$slower) and dropped it; Metal 4x2 fill→host-decode selected feature with fuse-before-dispatch and framebuffer depth: $$got"; \
	  fi

# The door to a local peer, (file path request), is held against a peer nc stands on a unix socket.
# Bound each counter sample at the offered limit. Listing processes or costs may take
# time; a delayed observer must never allocate a new counter value for every addition.
# A plain run fills the folders first, so the run to ask starts from its files with the kept leaves there while the asker enters its
# image: the order in which an ask reached the run inside its start. The asker's start is saved before the run to ask begins, so each
# ask enters it. The run ends only when the last ask notes #1004, so it is going whatever the load, and it sleeps between its additions
# while it waits. fb show sees the region the moment it is born; the asker writes nothing into it until its start is over
# (region/asking.ck waits for member.started), so the start stays at rest and is saved. Sixteen asks are sent at once the moment the
# region is born; each takes a ticket in the run's asks area and waits its turn, and each notes its number, so the run's cell "asks"
# holds the order it took them in, which must be the order of their tickets, each once. Each ask is sent once: an ask waits for the
# run's start, its turn and its answer while the run lives. Before it installs the counter the check asks for 3; where images are kept
# (macOS, CK_IMAGES not empty) the region must then say the run entered an image of its start or saved one, which a start an ask
# reached does not. An ask that is not taken is said at once, and so is a run to ask that ended, with where the check stood.
check-live: ck fb
	@$(ends_started); name=/ck.ask.$$$$; work=$$(mktemp -d); trap 'ends $$$$; ./fb drop $$name > /dev/null 2>&1; rm -rf "$$work"' EXIT; budget=134217728; \
	  ./ck run ground/add.ck > /dev/null 2>&1 || true; printf '%s\n0' "$$name" | ./ck text region/ask.ck region/all.ck > /dev/null 2>&1 || true; \
	  late=$${CK_DEEP:+11}; (sleep $${late:-0}; CK_MEMORY_BYTES=$$budget CK_FB=$$name exec ./ck run $(HELD) > /dev/null) & held=$$!; $(up); \
	  for i in $$(seq 1 16); do printf '%s\n(seq (note "asks" (all (choice (let rows (held "asks") (child rows (range 0 (count rows)))) %s))) %s)' "$$name" $$i $$i > "$$work/q.$$i"; \
	    ./ck text region/ask.ck region/all.ck < "$$work/q.$$i" > "$$work/a.$$i" 2>&1 & echo "$$! $$i" >> "$$work/askers"; done; \
	  glass=$$(./ck run ground/glass.ck); [ "$$glass" = 'node (#16 [#4 05] [#4 09] [#2 402b2b2b2b2b2b40] [#4 04] #33 #33)' ] || { echo "glance comparison: $$glass"; exit 1; }; \
	  ask() { printf '%s\n%s' "$$name" "$$1" | ./ck text region/ask.ck region/all.ck | tr -d '()\n'; }; \
	  goes() { kill -0 $$held 2> /dev/null || { echo "live: the run to ask ended $$1, and nothing more is waited for"; exit 1; }; }; \
	  told() { case "$$(ask "$$1")" in 'list "node"'*) ;; *) goes "before it took $$1"; echo "live: $$1 was not taken"; exit 1;; esac; }; \
	  counted() { k=0; while v=$$(ask '(held #1002)'); [ "$${v##* }" != "$$1" ] && [ $$k -lt 1200 ] && kill -0 $$held 2> /dev/null; do k=$$((k+1)); sleep 0.05; done; printf %s "$$v"; }; \
	  first=$$(ask '(add 1 2)'); goes "before it answered its first ask"; [ "$$first" = 'list "node" 3' ] || { echo "live: the first ask answered '$$first'"; exit 1; }; \
	  set -- $$(printf '%s\n' "region(\"$$name\") saved(\"start-counts\")" | ./ck text nums/ask.ck 2> /dev/null); \
	  [ "$$(uname -s)" != Darwin ] || [ -z "$${CK_IMAGES-x}" ] || [ "$${1:-0}" -gt 0 ] || [ "$${6:-0}" = 1 ] || { echo "live: the run to ask neither entered an image of its start nor saved one (entered, taken, chosen, choosing, claimed, imaged, unchosen: $$*), so an ask reached it inside its start"; exit 1; }; \
	  on=$$(ask '(seq (need ((recover (seq (take u8 '"$$((budget - 4096))"') no) {reason | reason}) = (list "full" "rooms"))) (note #1002 0) (note #1003 1) (bind add (lazy (seq (let n (held #1002) (if (n < (held #1003)) (note #1002 (add 1 n)) yes)) (base $$0)))) (held #1002))'); \
	  [ "$$on" = 'list "node" 0' ] || { echo "live: the ask that installs the counter answered '$$on', so nothing counts and nothing is waited for"; exit 1; }; \
	  one=$$(counted 1); goes "after the counter was installed, at '$$one'"; told '(note #1003 2)'; two=$$(counted 2); goes "while it counted, at '$$two'"; seen=$$(./fb list 2> /dev/null | grep -c "^$$name  pid "); cost=$$(./fb cost $$name 2> /dev/null | grep -c '^cost .* steps in bound recipes'); off=$$(ask '(unbind add)'); told '(note #1003 3)'; three=$$(ask '(held #1002)'); four=$$(ask '(held #1002)'); \
	  printf '(seq (step (read (file "region/all.ck"))) (let named (file "/dev/stdin") watched (fb.watch (pack text (all (let c (lens.bytes-of named) (when (32 < c) c))))) m (held fb.mapped) size (far.size m) (tuple ((far.bytes m 0 8) = [bytes 434b4642310a0000]) ((count (far.bytes m (size - 8) 8)) = 8) ((fb.num (fb.offset (fb.kind "head") "bytes") 8) = size) (count (far.bytes m 0 0)) (outcome (far.bytes m (size - 7) 8)) (outcome (far.bytes m -1 1)) (outcome (far.bytes m 0 -1)))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/edges"; \
	  edges=$$(printf %s $$name | ./ck run "$$work/edges"); none=$$(printf %s $$name.none | ./ck run "$$work/edges"); \
	  for p in $$(cut -d' ' -f1 "$$work/askers"); do wait $$p || :; done; right=0; for i in $$(seq 1 16); do [ "$$(tr -d '\n' < "$$work/a.$$i")" = "(list \"node\" $$i)" ] && right=$$((right+1)); done; taken=$$(ask '(held "asks")'); \
	  tickets=$$(printf '%s\n' "region(\"$$name\") area(\"asks\") {.ticket, .pid, .state}" | ./ck text nums/ask.ck 2> /dev/null | awk 'NR == FNR { i[$$1] = $$2; next } ($$2 in i) { print $$1, i[$$2] }' "$$work/askers" - | sort -n | awk '{ printf " %s", $$2 }'); \
	  [ $$right = 16 ] && [ "$$taken" = "list \"node\" list$$tickets" ] || { echo "live: of 16 asks sent at once as the run started, $$right were answered as asked; the run took '$$taken', their tickets say '$$tickets'"; exit 1; }; \
	  told '(note #1004 yes)'; wait $$held || :; \
	  last=$$(./fb show $$name | grep '^outcome'); ./fb drop $$name; n1=$${one##* }; n2=$${two##* }; \
	  case "$$last" in "outcome  node 2178309 "*) ok=1;; *) ok=0;; esac; \
	  if [ $$ok = 1 ] && [ "$$on" = 'list "node" 0' ] && [ "$$off" = 'list "node" yes' ] && [ "$${n1:-0}" -gt 0 ] && [ "$${n2:-0}" -gt "$$n1" ] && [ "$$three" = "$$two" ] && [ "$$three" = "$$four" ] && [ "$$seen" = 1 ] && [ "$$cost" = 1 ] && [ "$$edges" = 'node (#16 #33 #33 #33 [#4] (#16 [#2 6e6f7468696e67] [#2 72616e6765]) ^2 ^2)' ] && case "$$none" in 'fault (#16 [#2 6e6f2d726567696f6e] '*) true;; *) false;; esac; \
	  then echo "live: sixteen asks sent at once while the run started waited for its start and their turns, and the run took each once, in the order of their tickets in its asks area; a room beyond the shared allowance recovered; a second process installed an addition counter, read none in the ask that installed it and then waited for $$n1 and $$n2, removed it, and observed the final answer 2178309; fb list showed it among the processes seen and fb cost its cost rows while it ran; read from outside through host rows, its bytes end where its head says, and a name that is no region is refused"; \
	  else echo "live: on '$$on', counts '$$one' '$$two', off '$$off', after '$$three' '$$four', listed '$$seen', cost '$$cost', final '$$last', edges '$$edges', none '$$none'"; exit 1; fi; \
	  printf 'GET /health HTTP/1.1\r\nHost: localhost\r\nConnection: close\r\n\r\n' >"$$work/request"; printf 'HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nok' >"$$work/reply"; \
	  mkfifo "$$work/listening"; perl -MIO::Socket::UNIX -e 'alarm 10; my ($$path,$$reply,$$sent)=@ARGV; unlink $$path if -e $$path; my $$listener=IO::Socket::UNIX->new(Type=>SOCK_STREAM,Local=>$$path,Listen=>1) or die $$!; print STDOUT "listening\n"; close STDOUT; my $$peer=$$listener->accept or die $$!; my ($$got,$$chunk)=("",""); while (1) { my $$n=sysread($$peer,$$chunk,65536); last if !defined $$n || $$n==0; $$got.=$$chunk; } open my $$out, ">", $$sent or die $$!; binmode $$out; print {$$out} $$got; close $$out; open my $$in, "<", $$reply or die $$!; binmode $$in; local $$/; print {$$peer} <$$in>; close $$peer;' "$$work/door" "$$work/reply" "$$work/sent" >"$$work/listening" & \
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
	  head -c 32 /dev/zero >"$$work/digests/$$(ls -t "$$work/digests" | head -1)"; \
	  [ "$$(ask)" = "node [#1 $$(printf '%064d' 0)]" ] || { echo "digest: a later process did not answer the digest a file of the folder keeps"; exit 1; }; \
	  cp -p "$$work/piece" "$$work/before"; head -c 1048640 /dev/urandom >"$$work/piece"; touch -r "$$work/before" "$$work/piece"; \
	  [ "$$(ask)" = "node [#1 $$(shasum -a 256 "$$work/piece" | cut -c1-64)]" ] || { echo "digest: a file changed in place with its size and time put back kept its old digest"; exit 1; }; \
	  for k in 1 2 3; do head -c 409600 /dev/zero >"$$work/digests/$$k"; touch -t 20260101000$$k "$$work/digests/$$k"; done; touch "$$work/digests/1"; printf x >>"$$work/piece"; ask >/dev/null; \
	  [ -e "$$work/digests/1" ] && [ ! -e "$$work/digests/2" ] && [ -e "$$work/digests/3" ] || { echo "digest: of three kept files and a use the bound did not keep the two used last"; exit 1; }; \
	  if [ "$$(uname -m)" = arm64 ]; then \
	    printf '%s' '(let sizes (list 0 1 55 56 63 64 65 119 120 127 128 129 1000 4159) messages (all (let n (child sizes (range 0 (count sizes))) (pack bytes (all (band ((range 0 n) * 7) 255))))) vector-ids (all (id (child messages (range 0 (count messages))) bytes)) form-leaf (emit.floor (op.spread {entry body sees | body} (bound digest.main))) placed (hold id form-leaf) form-ids (all (id (child messages (range 0 (count messages))) bytes)) (tuple (all (let k (range 0 (count sizes)) (when (not ((child vector-ids k) = (child form-ids k))) (child sizes k)))) (count sizes)))' | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/agree.ck"; \
	    got=$$(./ck run "$$work/agree.ck" 2>&1); [ "$$got" = 'node (#16 (#16) [#4 0e])' ] || { echo "digest: the leaf of the SHA-256 instructions and the form compiler's leaf of digest.main differ at the sizes '$$got'"; exit 1; }; \
	    head -c 16777216 /dev/urandom >"$$work/large"; printf '(id "%s" file)' "$$work/large" | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/large.ck"; \
	    [ "$$(./ck run "$$work/large.ck")" = "node [#1 $$(shasum -a 256 "$$work/large" | cut -c1-64)]" ] || { echo "digest: a file of 16 MiB answered other than shasum"; exit 1; }; fi; \
	  printf '(id "%s" file)' "$$work/none" | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/piece.ck"; ./ck run "$$work/piece.ck" | grep -q '^nothing' || { echo "digest: a path with no file did not answer nothing"; exit 1; }; unset CK_DIGESTS; \
	  for n in 0 1 2 3 31 32 33 55 64 100 1048577; do if [ $$n -gt 0 ]; then head -c $$n /dev/urandom; fi >"$$work/piece"; printf %s "$$work/piece" >"$$work/piece-path"; want=$$(shasum -a 256 "$$work/piece" | cut -c1-64); \
	    [ "$$(./ck text translation/digest-stdin.ck <"$$work/piece" | ./ck text translation/hex-stdin.ck)" = "$$want" ] && [ "$$(./ck text translation/hex-digest-stdin.ck <"$$work/piece")" = "$$want" ] && [ "$$(./ck text translation/digest-path.ck 3<"$$work/piece-path" | ./ck text translation/hex-stdin.ck)" = "$$want" ] || { echo "digest: a stored digest program answered other than shasum $$want for $$n bytes"; exit 1; }; \
	    [ $$n -gt 100 ] || [ "$$(./ck text translation/hex-stdin.ck <"$$work/piece")" = "$$(od -An -tx1 -v "$$work/piece" | tr -d ' \n')" ] || { echo "digest: the hex of $$n bytes differs from od's"; exit 1; }; \
	    [ $$n -gt 100 ] || { base64 <"$$work/piece" | tr -d '\n' | ./ck text translation/base64-decode.ck >"$$work/decoded" && cmp -s "$$work/decoded" "$$work/piece" || { echo "digest: the base64 of $$n bytes was not decoded to them"; exit 1; } }; done; \
	  head -c 40 /dev/urandom >"$$work/w"; head -c 32 /dev/urandom >"$$work/r"; printf 'a request\n' >"$$work/q"; \
	  [ "$$(./ck text translation/answer-key.ck 3<"$$work/w" 4<"$$work/r" 5<"$$work/q")" = "$$(cat "$$work/w" "$$work/r" "$$work/q" | shasum -a 256 | cut -c1-64)" ] || { echo "digest: the key of an answer is not the SHA-256 of the three files laid end to end"; exit 1; }; \
	  head -c 32 /dev/urandom >"$$work/w"; \
	  [ "$$(./ck text translation/socket-name.ck 3<"$$work/w" 4<"$$work/r")" = "$$(od -An -tx1 -v "$$work/w" | tr -d ' \n' | cut -c1-16)-$$(od -An -tx1 -v "$$work/r" | tr -d ' \n' | cut -c1-16)" ] || { echo "digest: the name of a socket is not the first 16 hex digits of each of the two digests"; exit 1; }; \
	  for s in 'A' 'AAA' 'AA=A' 'A=AA' 'AAAA=AAA' 'AA==AAAA' 'A===' 'AA!A' 'AAAA ' 'A.AA' '@@@@'; do printf %s "$$s" | ./ck text translation/base64-decode.ck >/dev/null && { echo "digest: base64-decode took '$$s'"; exit 1; }; done; \
	  echo "digest: (id path file), read in pieces of 1 MiB, answered what the whole digest and shasum answer at 0, 55, 56, 63, 64 and 65 bytes and across a piece, and nothing for a path with no file; a later process answered the digest its folder keeps, a file changed in place with its size and time put back was hashed again, and of three kept files and a use the bound kept the two used last; on AArch64 the leaf of the SHA-256 instructions answered what the form compiler's leaf of digest.main answers at 14 sizes from 0 to 4159 bytes, and what shasum answers for 16 MiB; the stored programs that digest stdin or a path, hex it, join three files into a key and name a socket answered what shasum and od answer, and base64-decode what base64 encodes and nothing for eleven forms it must refuse"; \
	  printf 'POST /v1/chat/completions HTTP/1.1\r\nHost: localhost\r\nContent-Type: application/json\r\nContent-Length: 2\r\nConnection: close\r\n\r\n{}' >"$$work/post"; \
	  printf 'HTTP/1.1 200 OK\r\nServer: peer\r\ncontent-length: 7\r\n\r\n{"a":1}after' >"$$work/answered"; rm -f "$$work/door"; \
	  perl -MIO::Socket::UNIX -MIO::Select -e 'alarm 10; my ($$path,$$need,$$ans,$$posted)=@ARGV; unlink $$path if -e $$path; my $$listener=IO::Socket::UNIX->new(Type=>SOCK_STREAM,Local=>$$path,Listen=>1) or die $$!; print STDOUT "listening\n"; close STDOUT; my $$peer=$$listener->accept or die $$!; my ($$got,$$chunk)=("",""); while (length($$got)<$$need) { my $$n=sysread($$peer,$$chunk,$$need-length($$got)); die "short request" unless $$n; $$got.=$$chunk; } open my $$out, ">", $$posted or die $$!; binmode $$out; print {$$out} $$got; close $$out; die "request stream closed before the response" if IO::Select->new($$peer)->can_read(0.1); open my $$in, "<", $$ans or die $$!; binmode $$in; local $$/; print {$$peer} <$$in>; close $$peer or die $$!;' "$$work/door" "$$(wc -c <"$$work/post")" "$$work/answered" "$$work/posted" >"$$work/listening" & \
	  read -r said <"$$work/listening" && [ "$$said" = listening ] || { echo "http: the peer did not listen"; exit 1; }; \
	  printf '(seq (step (read (file "translation/json.ck"))) (step (read (file "translation/http.ck"))) (let reply (http.exchange "%s" "POST" "/v1/chat/completions" "{}" 10) (if ((http.status reply) = 200) (http.body reply) "no")))' "$$work/door" | ./ck text lens/to-nodes.ck lens/all.ck >"$$work/http.ck"; \
	  ./ck text "$$work/http.ck" >"$$work/body" || :; if test "$$(cat "$$work/body")" = '{"a":1}' && cmp -s "$$work/posted" "$$work/post"; \
	  then echo "http: translation/http.ck posted a request through the door, the bytes the check expects, and read the status and a body of the length a header of any case gave"; \
	  else echo "http: answered '$$(cat "$$work/body")', the peer was posted '$$(cat "$$work/posted")'"; exit 1; fi; \
	  ways=; for way in fails stopped killed; do $(MAKE) --no-print-directory planted-ends WAY=$$way PID="$$work/planted.$$way" > /dev/null 2>&1 & ways="$$ways $$!"; done; wait $$ways 2> /dev/null; \
	  for way in fails stopped killed; do p=$$(cat "$$work/planted.$$way"); n=0; while kill -0 $$p 2> /dev/null && [ $$n -lt 600 ]; do n=$$((n+1)); sleep 0.05; done; \
	    ! kill -0 $$p 2> /dev/null || { kill -9 $$p; echo "live: the run of a check that $$way midway was still going 30 s after"; exit 1; }; done; \
	  p="$$work/run.ends"; perl -e 'alarm 20; exec @ARGV' $(MAKE) --no-print-directory planted-run HOLD=0 DIR="$$work" PID="$$p" > /dev/null 2>&1 || { echo "live: a run whose target ended did not itself end"; exit 1; }; \
	  read shell dir < "$$p.run"; n=0; while [ -e "$$dir" ] && [ $$n -lt 200 ]; do n=$$((n+1)); sleep 0.05; done; [ ! -e "$$dir" ] || { echo "live: a run that ended left its folder 10 s after"; exit 1; }; \
	  for way in group shell; do p="$$work/run.$$way";perl -e 'setpgrp; exec @ARGV' $(MAKE) --no-print-directory planted-run DIR="$$work" PID="$$p" > /dev/null 2>&1 & outer=$$!; \
	    n=0; until [ -s "$$p" ]; do n=$$((n+1)); [ $$n -le 600 ] || { echo "live: a planted run did not start its target"; exit 1; }; sleep 0.05; done; read shell dir < "$$p.run"; child=$$(cat "$$p"); \
	    if [ $$way = group ]; then kill -9 -- -$$outer; else kill -9 $$shell; fi; wait $$outer 2> /dev/null || :; \
	    n=0; while { kill -0 $$child 2> /dev/null || [ -e "$$dir" ]; } && [ $$n -lt 200 ]; do n=$$((n+1)); sleep 0.05; done; \
	    ! kill -0 $$child 2> /dev/null && [ ! -e "$$dir" ] || { kill -9 $$child 2> /dev/null; echo "live: a run killed outright, its $$way, left a target's process or its folder 10 s after"; exit 1; }; done; \
	  echo "ends: a shell of a check that failed, one that was stopped by a signal and one that was killed outright, each with a run waiting for a signal that never came, left no process of it; a run with a target in a group of its own ended with its target and took its folder, and one whose whole group was killed outright and one whose shell alone was left no process of the target and no folder"


# How many maps ground/metal-holds.ck compares with twice as many: few under make check, more here.
METAL_ROUNDS ?= 2
# The full run and the deep run. Both run the catalogue's targets in lanes: one lane runs its targets one after another, and the
# lanes run beside each other, a handful of processes at a time. Each target's output is printed whole when it ends. Each target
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
# once in it and its files are noted. What a verdict does not see: a file a program opens through the host's own rows by name
# (the flows that do so read and write folders their check makes), a file another hand reads by a name the recipe computes as
# it runs and the bootstrap never opens, and the time; each run plants a changed file, a file that appears, a file a recipe
# hands a process through a pipe from a target it makes by a variable, a changed key and a second content kept beside the
# first, and each must end, or keep, the verdict it should; and it plants three entries and a use, of which the bound must keep
# the two used last.
# What does not fit is left to the deep run. The targets are rows of the node ground/units.ck, which answers a line for each:
# its lane, whether the full run runs it (full) or leaves it (deep), its name and what it covers. A row marked deep is not run by the full run: its verdict is used while it holds, and when it does
# not the run says the target is left to `make check-deep`. The deep run has no budget and reuses nothing: it runs every
# target, and each leaves its verdict. It is run on demand and before a release. No row holds a time: a target that ends
# as expected leaves the seconds of the processor it took beside its verdict entry (s.TARGET.KEY.LINES), and each run
# says what the rows marked full and deep took when they last ran on this machine, at whatever content. Which rows are marked deep is chosen
# by a person from that line, so that what is marked full fits the budget when nothing is kept.
# At its end a run prints its seconds against the budget, what it ran with each target's seconds by the clock and of the
# processor, what it reused and what it left. A time is printed and judged by whoever reads it, since a time moves without a
# defect.
# The budget's seconds are those of a quiet run, since the clock and the processor's seconds both grow when other work has the
# machine (the same tree, the same target: 182 s of the processor at a load of 8 and 233 s at 63). So a run measures the machine
# beside itself: every few seconds it starts a process that does one fixed piece of work, $(PACE_WORK) additions, which no file of
# the tree can change, and notes how long it took. A full run that reused nothing and ended as expected leaves the mean of those in
# $(VERDICTS)/pace when it is the least seen on this machine: the pace of the quietest whole run. Each stretch of a later run counts
# by that over what the work took then, so a run on a machine that gives it half the pace counts half its clock, and never more
# than its clock. A target's $(LIMIT) s are counted the same way, so one that only waited for the machine is not stopped as if it
# hung; when the sampler says nothing for a minute its watch counts the clock again. The sampler is started anew each time because
# a process that slept is handed the processor first and does not feel the others (measured: asleep between samples it read 48
# busy processes as none). It is a line of this recipe and not Form on purpose: a measure made of the tree would move with it.
# The run's state is rows in a named region that ground/run.ck holds for its length (AGENTS.md says how to watch it): the lanes
# tell it what happens to each target and the summary is printed from what it answers.
BUDGET := 213
PACE_WORK := 30000000
LIMIT ?= 600
RENDERS ?= 6
SHARDS := 8
# A verdict is judged by content: the key of the executables, tools and start, and the bytes of each file a target read, named
# from the root of its checkout. So every checkout on this machine keeps them in one place and takes what another judged at the same
# content, as it shares the turn. An entry is a few kilobytes; 16 MB hold the verdicts of more than fifteen contents of every target.
VERDICTS_BYTES := 16777216
VERDICTS = $(if $(TURN),$(TURN_DIR)/verdicts,$(CURDIR)/.ck-verdicts)
# The files each target's recipe names: awk reads make's database (make -pq) and, for each target of goals, takes its lines, the
# values of the variables they call and the recipes of the targets they make or stand on as phony ones, and writes every word of
# them that names a file under root, or a planted one under V, to t/TARGET.named. A recipe line: Form has no reader of make yet.
define RECIPE_NAMES
/^# (makefile|environment|automatic|default|command line)/ { vsec = 1; next } vsec && /^[A-Za-z_.][A-Za-z0-9_.-]* :?= / { v = $$0; sub(/^[^=]*= ?/, "", v); val[$$1] = v; vsec = 0; next } { vsec = 0 } /^\.PHONY:/ { for (i = 2; i <= NF; i++) phony[$$i] = 1; next } /^[^#\t ][^=]*:([^=]|$$)/ && !/^[^:]*:=/ { cur = $$0; sub(/:.*/, "", cur); p = $$0; sub(/^[^:]*:+ */, "", p); pre[cur] = pre[cur] " " p; recipe[cur] = recipe[cur] ""; next } /^\t/ && cur != "" { recipe[cur] = recipe[cur] "\n" $$0; next } /^$$/ { cur = "" } function refs(s,   r) { gsub(/\$$\$$/, "", s); while (match(s, /\$$[({](call )?[A-Za-z_][A-Za-z0-9_.-]*/)) { r = substr(s, RSTART + 2, RLENGTH - 2); sub(/^call /, "", r); s = substr(s, RSTART + RLENGTH); if (!(r in seen) && (r in val)) { seen[r] = 1; text = text "\n" val[r]; refs(val[r]) } } } function closure(g,   n, l, i, k, w, j) { if (g in done) return; done[g] = 1; text = text "\n" recipe[g]; refs(recipe[g]); n = split(text, l, /\$$[({]MAKE[)}]/); for (i = 2; i <= n; i++) { sub(/[;|&<>].*/, "", l[i]); k = split(l[i], w, /[ \t"\\]+/); for (j = 1; j <= k; j++) if (w[j] !~ /^-|=/ && (w[j] in recipe)) closure(w[j]) } k = split(pre[g], w, / +/); for (j = 1; j <= k; j++) if (w[j] in phony) closure(w[j]) } END { n = split(goals, gs, / +/); for (i = 1; i <= n; i++) { if (gs[i] == "") continue; split("", done); split("", seen); split("", out); text = ""; closure(gs[i]); gsub(/\$$\$$/, "", text); k = split(text, w, /[^A-Za-z0-9_.\/+-]+/); for (j = 1; j <= k; j++) { f = w[j]; sub(/^\.\//, "", f); if (f ~ /^[A-Za-z0-9_+-][A-Za-z0-9_.\/+-]*\.[A-Za-z0-9]+$$/) out[root "/" f] = 1; else if (index(f, V "/") == 1) out[f] = 1 } file = t "/" gs[i] ".named"; for (f in out) print f > file; close(file) } }
endef
FLOWS := flow-walker flow-held flow-rows flow-exchange flow-signed-controls flow-derivative flow-stewardship flow-resume flow-dispatch flow-projection \
         flow-reconnection flow-render flow-translation-delivery flow-participant-account flow-translation-reference flow-key-recovery
UNITS := $(sort ground-isolated ground-isolated-slow ground-files ground-files-form ground-together held-back-packages store-past-reservation $(FLOWS) $(CHECK_FLOWS) $(filter-out check-held-back,$(FULL_ONLY)))
# $(call lanes_run,DEEP): DEEP is 1 for the deep run and empty for the full run.
define lanes_run
@t=$$(mktemp -d); $(call guard,$$t) trap 'for g in $$(cat "$$t/groups" 2>/dev/null); do kill -KILL -- -$$g 2>/dev/null; done; kill $$(cat "$$t/run.pid" 2>/dev/null) 2>/dev/null; rm -rf "$$t"' EXIT; trap 'exit 1' INT TERM; start=$$(date +%s); ulimit -s 65520 2>/dev/null; export CK_MEMORY_BYTES=$${CK_MEMORY_BYTES:-2147483648}; \
  deep=$(1); export CK_DEEP="$$deep"; root=$$(pwd -P); mkdir -p "$(START_IMAGES)" "$(VERDICTS)" "$$t/cold"; CK_IMAGES="$(START_IMAGES)" ./ck run ground/add.ck > /dev/null; export CK_START_IMAGES="$(START_IMAGES)"; \
  case "$$(uname -m)" in arm64|aarch64) mkdir -p "$(STAGE_IMAGES)"; $(call stage_folder,"$(STAGE_IMAGES)"); CK_IMAGES="$(STAGE_IMAGES)" ./ck text lens/to-words.ck lens/all.ck < lens/rows.ck > /dev/null; export CK_STAGE_IMAGES="$(STAGE_IMAGES)";; esac; \
  CK_IMAGES="$$t/cold" CK_READS="$$t/start.reads" ./ck run ground/add.ck > /dev/null; \
  key() { { grep -v '^?' "$$t/start.reads" | sed "s|^$$root/||" | sort -u | tr '\n' '\0' | xargs -0 shasum -a 256; shasum -a 256 ck seed-run fb kg ice/port.ck ice/ledger.ck ice/tally.ck form/print.ck $(MAKEFILE_LIST); \
      for tool in "javac -version" "deno --version" "go version" "rustc --version" "dotnet --version" "python3 --version" "cc --version"; do $$tool 2>&1 || echo "no $$tool"; done; uname -sm; echo "$$1"; } | shasum -a 256 | cut -c1-64; }; \
  global=$$(key); [ $${#global} = 64 ] || { echo "full run: the key of the verdicts could not be made"; exit 1; }; \
  ./ck text ground/units.ck > "$$t/units"; [ "$$(cut -d' ' -f3 "$$t/units" | sort | tr '\n' ' ')" = "$(UNITS) " ] || { echo "full run: the rows of ground/units.ck are not the targets of the catalogue"; exit 1; }; \
  V="$(VERDICTS)"; latest() { ls -t "$$V"/s.$$1.* 2> /dev/null | head -1; }; \
  names() { awk -v t="$$t" -v root="$$root" -v V="$$V" -v goals="$$1" '$(RECIPE_NAMES)' "$$2"; }; \
  ($(MAKE) -pq --no-print-directory .ck-no-such-target > "$$t/db" 2> /dev/null; grep -q '^lanes-full:' "$$t/db" && names "$$(cut -d' ' -f3 "$$t/units" | tr '\n' ' ')" "$$t/db" && : > "$$t/names.done") & \
  ref=$$(cat "$$V/pace" 2> /dev/null); (perl -MTime::HiRes=time,sleep -e '($$f, $$p, $$ref) = @ARGV; $$s = $$last = time; $$paced = 0; while (kill 0, $$p) { $$a = time; system $$^X, "-e", q{$$x = 0; $$x += $$_ for 1 .. $(PACE_WORK)}; $$now = time; $$d = $$now - $$a; $$paced += ($$now - $$last) * ($$ref > 0 ? $$ref / $$d : 1); $$last = $$now; open F, ">>", $$f or exit; printf F "%.3f %.3f %.4f\n", $$now - $$s, $$paced, $$d; close F; sleep 2.4 }' "$$t/pace" $$$$ "$${ref:-0}" > /dev/null 2>&1 &); \
  took() { c=0; for u in $$(awk -v m=$$1 '$$2 == m { print $$3 }' "$$t/units"); do s=$$(latest $$u); [ -z "$$s" ] || c=$$((c + $$(cat "$$s"))); done; echo $$c; }; \
  unmeasured=$$(for u in $$(cut -d' ' -f3 "$$t/units"); do [ -n "$$(latest $$u)" ] || printf '%s ' $$u; done); \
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
  run=/ck.run.$$$$; [ ! -s .ck-run ] || ./fb drop "$$(cat .ck-run)" 2> /dev/null; (CK_FB=$$run CK_MEMORY_BYTES=268435456 ./ck run ground/run.ck > "$$t/run.out" 2>&1 & echo $$! > "$$t/run.pid"); echo $$run > .ck-run; short=$$(printf %s $$global | cut -c1-12); \
  ask() { printf '%s\n%s' $$run "$$1" | ./ck text region/ask.ck region/all.ck 2> /dev/null; }; \
  n=0; until ./fb show $$run > /dev/null 2>&1 || [ $$n -gt 200 ]; do n=$$((n+1)); sleep 0.05; done; \
  tell() { ! kill -0 $$$$ 2> /dev/null && exit 1; ask "(note \"run\" (all (choice (let rows (held \"run\") (child rows (range 0 (count rows)))) (quote (list \"$$1\" \"$$2\" $$3 $$4 \"$$short\")))))" > /dev/null; }; \
  echo "full run: its state is the region $$run, a row for each thing that happens to a target: its name, what became of it, its seconds by the clock and of the processor, and the key it was judged under"; \
  echo "full run: while it runs,  printf '%s\\\\n(held \"run\")' $$run | ./ck text region/ask.ck region/all.ck   and when it is over,  ./fb show $$run | grep '^outcome'"; \
  lane() { for target in "$$@"; do s=$$(date +%s); r=ok; \
      if [ -z "$$deep" ] && kept $$target; then tell $$target kept 0 0; continue; fi; \
      if [ -z "$$deep" ] && grep -q "^[0-9]* deep $$target " "$$t/units"; then tell $$target left 0 0; continue; fi; \
      tell $$target running 0 0; \
      mkdir "$$t/$$target.images"; src="$(START_IMAGES)"; plain=; w=$$(ls -t "$$V"/w.$$target.* 2> /dev/null | head -1); if [ -n "$$w" ] && [ -d "$(STAGE_IMAGES)" ]; then steps=$$(awk '{ print $$1+0; exit }' "$$w"); keep=$$(awk '{ print $$2+0; exit }' "$$w"); coded=$$(awk '{ print (NF >= 3 ? $$3+0 : 0); exit }' "$$w"); before=$$(awk '{ print (NF >= 4 ? $$4+0 : $$1+0); exit }' "$$w"); case "$$($(call STAGE_DECIDE,$$steps,$$keep,$$coded,$$before) 2>/dev/null)" in *656d6974*) src="$(STAGE_IMAGES)"; plain=$$before;; esac; fi; cp -Rp "$$src/." "$$t/$$target.images/"; \
      for v in $$(ls "$$V"/v.$$target.$$global.* 2> /dev/null); do ! holds "$$v" || rm -f "$$v" "$$V/s.$${v##*/v.}"; done; \
      CK_READS="$$t/$$target.reads" CK_WALKED="$$run" CK_IMAGES="$$t/$$target.images" $(call grouped,$$t) /usr/bin/time -p $(MAKE) --no-print-directory METAL_ROUNDS=25 $$target > "$$t/$$target.log" 2>&1 & group=$$!; \
      perl -MTime::HiRes=time,sleep -e '($$lim, $$g, $$late, $$f) = @ARGV; sub paced { open F, "<", $$f or return; seek F, -80, 2; local $$/; $$_ = <F>; close F; /(\S+) \S+\n\z/ ? $$1 : undef } $$prev = paced; $$at = time; $$e = 0; while ($$e < $$lim) { sleep 1; $$n = paced; $$now = time; $$prev //= $$n; if (defined $$n && $$n != $$prev) { $$e += $$n - $$prev; $$prev = $$n; $$at = $$now } elsif ($$now - $$at > 60) { $$e += $$now - $$at; $$at = $$now; $$prev = $$n } } open F, ">", $$late; close F; kill "KILL", -$$g' $(LIMIT) $$group "$$t/$$target.late" "$$t/pace" & watch=$$!; \
      wait $$group || r=FAILED; kill $$watch 2>/dev/null; wait $$watch 2>/dev/null; kill -0 $$$$ 2> /dev/null || exit 1; \
      if [ -e "$$t/$$target.late" ]; then r=STOPPED-AT-$(LIMIT)-S; fi; \
      n=0; while pgrep -g $$group > /dev/null && [ $$n -lt 20 ]; do sleep 0.1; n=$$((n + 1)); done; \
      if pgrep -g $$group > /dev/null; then r=LEFT-PROCESSES; echo "$$target left behind: $$(pgrep -g $$group -l | tr '\n' ' ')" >> "$$t/$$target.log"; kill -KILL -- -$$group 2>/dev/null; fi; \
      cpu=$$(tail -3 "$$t/$$target.log" | awk '$$1 == "user" || $$1 == "sys" { c += $$2 } END { printf "%d", c + 0.5 }'); \
      awk '{ line[NR] = $$0 } END { n = NR; if (n >= 3 && line[n-2] ~ /^real / && line[n-1] ~ /^user / && line[n] ~ /^sys /) n -= 3; for (i = 1; i <= n; i++) print line[i] }' "$$t/$$target.log"; \
      [ $$r != ok ] || keep $$target || r=NO-VERDICT; [ $$r != ok ] || echo $$cpu > "$$V/s.$$entry"; echo "$$group $$target $$entry $$r $$(grep -q 'form/keep[.]ck$$' "$$t/$$target.reads" 2> /dev/null && echo 1 || echo 0) $${plain:--}" >> "$$t/ended"; rm -rf "$$t/$$target.images"; \
      tell $$target $$r $$(( $$(date +%s) - s )) $$cpu; done; }; \
  for l in $$(cut -d' ' -f1 "$$t/units" | sort -un); do lane $$(awk -v l=$$l -v deep="$$deep" '$$1 == l && (!deep || $$2 == "full") { print $$3 }' "$$t/units") & done; wait; \
  if [ -n "$$deep" ]; then lane $$(awk '$$2 == "deep" { print $$3 }' "$$t/units"); fi; \
  if [ -s "$$t/ended" ]; then printf '%s\n' "region(\"$$run\") area(\"tallies\") {.group, .steps, .uses, .ran, .fell, .coded, .timed, .cpu, .trodden, .program}" | ./ck text nums/ask.ck 2> /dev/null > "$$t/rows"; \
    awk -F'\t' -v t="$$t" 'function text(h, s, i, c) { sub(/^\[bytes /, "", h); sub(/\]$$/, "", h); for (i = 1; i < length(h); i += 2) { c = index("0123456789abcdef", substr(h, i, 1)) * 16 + index("0123456789abcdef", substr(h, i + 1, 1)) - 17; if (c < 1) break; s = s sprintf("%c", c) } return s } NR == FNR { split($$0, e, " "); to[e[1]] = e[2]; next } ($$1 in to) { print $$2, $$3, $$4, $$5, $$6, $$7, $$8, $$9, text($$10) >> (t "/" to[$$1] ".walked") }' "$$t/ended" "$$t/rows"; \
    while read group target entry r keep plain; do [ "$$r" = ok ] || continue; f="$$t/$$target.walked"; steps=$$(awk '{ s += $$1 } END { printf "%d", s }' "$$f" 2> /dev/null); [ "$$plain" != - ] || plain=$$steps; echo "$$steps $$keep $$(awk '{ c += $$3 } END { printf "%d", c+0 }' "$$f" 2> /dev/null) $$plain" > "$$V/w.$$entry"; done < "$$t/ended"; fi; \
  evict "$$V" $(VERDICTS_BYTES); \
  ask '(held "run")' | tr -d '\n' | tr -s ' ' | awk '{ gsub(/\(list "/, "\n"); print }' | sed -n 's/^\([a-z-]*\)" "\([^"]*\)" \([0-9]*\) \([0-9]*\) "[^"]*").*/\3 \4 \1 \2/p' | awk '{ last[$$3] = $$0 } END { for (k in last) print last[k] }' > "$$t/times"; \
  total=$$(( $$(date +%s) - start )); paced=$$(tail -1 "$$t/pace" 2> /dev/null | awk -v total=$$total '{ p = $$1 > 0 ? total * $$2 / $$1 : total; if (p > total) p = total; printf "%d", p + 0.5 }'); paced=$${paced:-$$total}; tell machine paced $$total $$paced; \
  ask '(note "run.end" yes)' > /dev/null; n=0; while kill -0 $$(cat "$$t/run.pid") 2> /dev/null && [ $$n -lt 200 ]; do n=$$((n+1)); sleep 0.05; done; \
  name=$$([ -n "$$deep" ] && echo "deep run" || echo "full run"); \
  ran=$$(awk '$$4 != "kept" && $$4 != "left"' "$$t/times" | wc -l | tr -d ' '); \
  if [ -n "$$deep" ]; then echo "$$name: $$total s by the clock, $$(awk '{ c += $$2 } END { print c + 0 }' "$$t/times") s of the processor; it has no budget and reuses no verdict"; \
  else echo "$$name: $$paced s of the $(BUDGET) s it has, $$total s by the clock $$([ -n "$$ref" ] && echo "on a machine that gave it $$((100 * paced / (total > 0 ? total : 1))) % of the pace a quiet run gets" || echo "with no quiet run measured on this machine yet, so the clock stands as it is"), $$(awk '{ c += $$2 } END { print c + 0 }' "$$t/times") s of the processor"; fi; \
  echo "  ran $$ran, each with its seconds by the clock and of the processor, slowest first:"; \
  awk '$$4 != "kept" && $$4 != "left"' "$$t/times" | sort -rn | awk '{ printf "  %4d s  %5d s  %s%s\n", $$1, $$2, $$3, ($$4 == "ok" ? "" : "  " $$4) }'; \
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
  [ "$$(awk '$$4 == "ok" || $$4 == "kept" || $$4 == "left"' "$$t/times" | wc -l | tr -d ' ')" = $(words $(UNITS)) ] || { echo "$$name: failed, stopped, left processes or not run: $$(for target in $(UNITS); do grep -Eq "^[0-9]+ [0-9]+ $$target (ok|kept|left)$$" "$$t/times" || printf '%s ' $$target; done)"; exit 1; }; \
  if [ -z "$$deep" ] && [ -z "$$reused" ]; then mean=$$(awk '{ s += $$3 } END { if (NR) printf "%.4f", s / NR }' "$$t/pace" 2> /dev/null); if [ -n "$$mean" ] && awk -v m=$$mean -v r="$${ref:-0}" 'BEGIN { exit !(r == 0 || m < r) }'; then echo $$mean > "$$V/pace"; fi; fi; \
  echo "$$name: every target that ran ended within its $(LIMIT) s, counted at the pace of a quiet run, and left no process of its group behind"
endef
# Full and deep runs take one blocking host lock across checkouts. The probe only reports a wait.
TURN := $(shell if command -v lockf >/dev/null 2>&1; then echo 'lockf -k'; elif command -v flock >/dev/null 2>&1; then echo flock; fi)
ifeq ($(firstword $(TURN)),lockf)
TURN_DIR := $(HOME)/Library/Caches/coherence-seed
TURN_TRY := -s -t 0
else
TURN_DIR := $(or $(XDG_CACHE_HOME),$(HOME)/.cache)/coherence-seed
TURN_TRY := -n
endif
ifneq ($(TURN),)
turn = @mkdir -p "$(TURN_DIR)" && { if ! $(TURN) $(TURN_TRY) "$(TURN_DIR)/turn" true; then echo "full run: another heavy run has the machine, and this one waits its turn"; fi; $(TURN) "$(TURN_DIR)/turn" $(MAKE) --no-print-directory $(1); }
else
turn = @$(MAKE) --no-print-directory $(1)
endif

check-full: ck fb kg seed-run test-inventory $(KINDS)
	$(call turn,lanes-full)

check-deep: ck fb kg seed-run test-inventory $(KINDS)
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

# A stage folder is made first, in a folder of its own under STAGE_BYTES, and what the line asks through the stage is asked of it.
check-header: STAGED = env CK_IMAGES="$$staged" ./ck text
check-header: ck
	@./ck text form/template-bindings.ck | cmp - nums/templates.ck
	@set -eu; $(SAID) work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; \
	  for words in yes no '0' '(list yes no 0)' '(let seed-value 4 seed-value)'; do \
	    printf %s "$$words" | ./ck text lens/to-canonical.ck lens/all.ck >"$$work/protocol"; \
	    printf '%s\n' "$$words" >"$$work/want"; ./ck text lens/show-canonical.ck lens/all.ck <"$$work/protocol" | cmp - "$$work/want"; \
	  done; \
	  printf 'junk' >"$$work/invalid"; printf '#33\n(#16)\nextra' >"$$work/trailing"; \
	  for input in invalid trailing; do rc=0; ./ck text lens/show-canonical.ck lens/all.ck <"$$work/$$input" >"$$work/refusal" || rc=$$?; \
	    test "$$rc" = 1; case "$$input" in invalid) expected='fault [#2 73796e746178]';; trailing) expected='fault [#2 747261696c696e67]';; esac; \
	    test "$$(cat "$$work/refusal")" = "$$expected"; done
	@set -eu; $(SAID) work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; \
	  cp -R form region lens ice nums "$$work"/; cp ck "$$work/ck"; \
	  ./ck text lens/to-words.ck lens/all.ck <form/baseline.aarch64.ck >"$$work/baseline.txt"; \
	  ./ck text lens/to-words.ck lens/all.ck <form/compile.aarch64.ck >"$$work/emitter.txt"; \
	  sed 's/(a64.word 0x9b407c10 (list (a64.to 5 5 0) (a64.to 16 5 1)))/(a64.word 0x9b407c10 (list (a64.to 5 5 1) (a64.to 16 5 0)))/' "$$work/baseline.txt" >"$$work/baseline.planted"; \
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
	  ./ck text lens/to-nodes.ck lens/all.ck <emitter.planted >planted.ck && mv planted.ck form/compile.aarch64.ck && ./ck text form/seed.ck >seed.emitter; \
	  rows() { printf '(seq (step (read (file "form/nodes.ck"))) (bin.write (let s (read (file "%s")) (join (blueprint s) (all (let k (range 0 (count s)) r (child s k) (if (if (leaf r) no ((child r 0) = (quote file))) (fail) r)))))))' "$$1" | CK_NO_BOOT=1 ./ck text lens/to-nodes.ck lens/all.ck >rows.ck && CK_NO_BOOT=1 ./ck text rows.ck; }; \
	  ! cmp -s seed.emitter ice/seed.ck || { echo "header: the seed did not move with a change of the emitter, whose rows it vouches for by the id of its file"; exit 1; }; \
	  rows seed.emitter >rows.emitter; rows ice/seed.ck | cmp -s - rows.emitter || { echo "header: the seed moved with a change of the emitter past the row of its file"; exit 1; }; \
	  cp compile.kept form/compile.aarch64.ck; unset CK_DIGESTS; \
	  ./ck text lens/to-nodes.ck lens/all.ck <baseline.planted >planted.ck && mv planted.ck form/baseline.aarch64.ck && ./ck text form/seed.ck >seed.baseline; \
	  if cmp -s seed.baseline ice/seed.ck; then echo "header: a seed built under a changed baseline is the seed it was"; exit 1; fi; \
	  mkdir images; export CK_IMAGES="$$PWD/images"; \
	  cp baseline.kept form/baseline.aarch64.ck; \
	  was=$$(./ck text leaf.ck | shasum -a 256); [ "$$(./ck text leaf.ck | shasum -a 256)" = "$$was" ]; \
	  ./ck text lens/to-nodes.ck lens/all.ck <baseline.planted >planted.ck && mv planted.ck form/baseline.aarch64.ck; \
	  [ "$$(./ck text leaf.ck | shasum -a 256)" != "$$was" ] || { echo "header: the walker's leaf is the one an image of the compiler before its change holds"; exit 1; }; \
	  cp baseline.kept form/baseline.aarch64.ck; \
	  [ "$$(./ck text leaf.ck | shasum -a 256)" = "$$was" ] || { echo "header: the compiler put back does not make the leaf it made"; exit 1; }
	@staged=$$(mktemp -d); trap 'rm -rf "$$staged"' EXIT; ulimit -s 65520 2>/dev/null; \
	  made=$$(CK_NO_BOOT=1 CK_IMAGES="$$staged" CK_MEMORY_BYTES=$(STAGE_BYTES) ./ck run ground/add.ck $(CURDIR)/$(STAGE) $(CURDIR)/form/passes.aarch64.ck 2>&1 | tail -n 1); \
	  [ "$$made" = 'node [#4 2a]' ] || { echo "header: a stage folder was not made under $(STAGE_BYTES) bytes: $$(printf %s "$$made" | head -c 200)"; exit 1; }; \
	  rm -rf .ck-header-stage; cp -R "$$staged" .ck-header-stage; \
	  ./ck text region/header.ck | cmp -s - bootstrap/fb.h && $(PLACES) | cmp -s - region/places.ck && $(PRINTER) | cmp -s - form/print.ck && $(STAGED) form/seed.ck $(STAGE) | cmp -s - ice/seed.ck && $(PORT) | cmp -s - ice/port.ck && $(LEDGER) | cmp -s - ice/ledger.ck && $(REMAKE) | cmp -s - ice/remake.ck && $(REMAKE_X86) | cmp -s - ice/remake-x86.ck && $(TALLY) | cmp -s - ice/tally.ck && \
	  case "$$($(STAGE_FIXED))" in "fixed point") ;; walked) case "$$(uname -m)" in arm64|aarch64) false;; esac;; *) false;; esac && rm -f .ck-places.run .ck-printer.run .ck-port.run .ck-ledger.run .ck-tally.run .ck-fixed.run && echo "header: bootstrap/fb.h, region/places.ck, form/print.ck, the seed ice/seed.ck and the port ice/port.ck, the leaves ice/ledger.ck and ice/tally.ck are what the nodes generate, the seed built again on itself the same bytes through the stage, whose leaf of base.floor writes itself on AArch64" || \
	  { rm -f .ck-places.run .ck-printer.run .ck-port.run .ck-ledger.run .ck-remake.run .ck-remake-x86.run .ck-tally.run .ck-fixed.run; echo "header: bootstrap/fb.h, region/places.ck, form/print.ck, ice/seed.ck, ice/port.ck, ice/ledger.ck, ice/remake.ck, ice/remake-x86.ck or ice/tally.ck is not what the nodes write; run make header"; exit 1; }
	@printf '(tuple (held frame) (held choice-point) (held id))\n' | ./ck text lens/to-nodes.ck lens/all.ck > .ck-leaves.run; \
	  printf '(count (held form.passes))\n' | ./ck text lens/to-nodes.ck lens/all.ck > .ck-passes.run; \
	  printf '(seq (step (read (file "region/places.ck"))) (load (fb.head-area) (fb.entered-at) 4))' | ./ck text lens/to-nodes.ck lens/all.ck > .ck-entered.run; \
	  walked=$$(CK_NO_BOOT=1 env -u CK_IMAGES ./ck run .ck-leaves.run form/walk.ck form/digest.ck); \
	  n=$$(CK_NO_BOOT=1 env -u CK_IMAGES ./ck run .ck-passes.run $(CURDIR)/$(STAGE) $(CURDIR)/form/passes.aarch64.ck); \
	  passed=$$(CK_NO_BOOT=1 env -u CK_IMAGES ./ck run .ck-leaves.run $(CURDIR)/$(STAGE) $(CURDIR)/form/passes.aarch64.ck $(CURDIR)/form/walk.ck $(CURDIR)/form/digest.ck); \
	  printf '(seq (step (read (file "region/places.ck"))) (load (fb.head-area) (fb.started-at) 4))' | ./ck text lens/to-nodes.ck lens/all.ck > .ck-started.run; \
	  env -u CK_IMAGES ./ck run .ck-entered.run > /dev/null; entered=$$(env -u CK_IMAGES ./ck run .ck-entered.run); started=$$(env -u CK_IMAGES ./ck run .ck-started.run); rm -f .ck-leaves.run .ck-passes.run .ck-entered.run .ck-started.run; \
	  [ "$$started" = 'node [#4 01]' ] || { echo "header: a program does not see member.started set ($$started)"; exit 1; }; \
	  case "$$(uname -m)" in arm64|aarch64) [ "$$n" = 'node [#4 19]' ] && [ "$$entered" = 'node [#4 05]' ];; *) true;; esac && [ "$$passed" = "$$walked" ] && \
	  echo "header: the passes the stage writes, $$n, attached when the compiler is read again, write the walker's return and restore and the digest the same bytes as walked; the bootstrap's start through them is saved and entered, its four files and region/places.ck, the library the program begins with and its start holds" || \
	  { echo "header: with the stage's passes ($$n) the walker's and the digest's leaves are not the walked ones, or the start through them was not saved and entered ($$entered of its four files and the program's library)"; exit 1; }
	@case "$$(uname -m)" in arm64|aarch64) ;; *) exit 0;; esac; set -eu; $(SAID) \
	  want=$$(CK_NO_BOOT=1 env -u CK_IMAGES ./ck text lens/to-words.ck lens/all.ck <lens/rows.ck | shasum -a 256); \
	  got=$$(env -u CK_IMAGES CK_FB=/ck.keep.$$$$ ./ck text lens/to-words.ck lens/all.ck <lens/rows.ck | shasum -a 256); \
	  ran=$$($(MAKE) -s ask Q="region(\"/ck.keep.$$$$\") saved(\"walked-share\")" | awk -F'\t' '{ print ($$7 >= $$1 ? $$3 : 0) }'); ./fb drop /ck.keep.$$$$ > /dev/null 2>&1 || true; \
	  [ "$$want" = "$$got" ] && [ "$${ran:-0}" -gt 0 ] && echo "header: a start of lens/all.ck through the stage keeps the code of the lens's hot recipes, $$ran uses of it by code, no fewer steps walked in all (trodden) than the bindings hold, and prints what the walker prints" || \
	  { echo "header: the lens started through the stage ran no recipe as code ($${ran:-none} uses), or printed what the walker does not"; exit 1; }
	@case "$$(uname -m)" in arm64|aarch64) ;; *) exit 0;; esac; set -eu; $(SAID) d=$$(mktemp -d); trap 'rm -rf "$$d" 2>/dev/null; ./fb drop /ck.kept.$$$$ > /dev/null 2>&1 || true; ./fb drop /ck.steps.$$$$ > /dev/null 2>&1 || true' EXIT; \
	  want=$$(CK_NO_BOOT=1 env -u CK_IMAGES ./ck text lens/to-words.ck lens/all.ck <lens/rows.ck | shasum -a 256); \
	  cp -R .ck-header-stage "$$d/images"; for n in 1 2 3 4; do printf '(seq)' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/lib$$n.ck"; done; \
	  run() { env CK_IMAGES="$$d/images" CK_DIGESTS="$$d/digests" CK_FB=/ck.kept.$$$$ ./ck text lens/to-words.ck lens/all.ck "$$d/lib$$1.ck" <lens/rows.ck | shasum -a 256; }; \
	  share() { $(MAKE) -s ask Q="region(\"/ck.kept.$$$$\") saved(\"walked-share\")" | awk -F'\t' '{print $$1, $$3}'; ./fb drop /ck.kept.$$$$ > /dev/null 2>&1 || true; }; \
	  r1=$$(run 1); s1=$$(share); f=$$(ls "$$d"/digests-code/*-lens); [ "$$(ls "$$d"/digests-code/*-lens | wc -l | tr -d ' ')" = 1 ] || { echo "header: the lens's code was not kept as one file by what it was made from"; exit 1; }; \
	  cp "$$f" "$$d/kept"; touch -t 202001010000 "$$f"; touch -t 202001010001 "$$d/then"; \
	  r2=$$(run 2); s2=$$(share); r2b=$$(run 2); s2b=$$(share); \
	  hit=1; [ "$$f" -nt "$$d/then" ] && cmp -s "$$f" "$$d/kept" || hit=0; \
	  printf '\377' | dd of="$$f" bs=1 seek=5000 conv=notrunc 2> /dev/null; r3=$$(run 3); s3=$$(share); again=1; cmp -s "$$f" "$$d/kept" || again=0; \
	  head -c 3000 "$$d/kept" > "$$f"; r4=$$(run 4); s4=$$(share); cut=1; cmp -s "$$f" "$$d/kept" || cut=0; \
	  [ "$$r1" = "$$want" ] && [ "$$r2" = "$$want" ] && [ "$$r3" = "$$want" ] && [ "$$r4" = "$$want" ] && [ "$$hit" = 1 ] && [ "$$again" = 1 ] && [ "$$cut" = 1 ] && \
	  [ "$${s2#* }" -gt 0 ] && [ "$${s3#* }" -gt 0 ] && [ "$${s4#* }" -gt 0 ] && [ "$${s2b% *}" -lt "$${s2% *}" ] && \
	  echo "header: the lens's code is kept in a file named by what it was made from: a second start list entered it ($${s2#* } uses of it by code) and left the file as it was, a changed byte and a cut file were refused and written again as they were, and a start that read it was saved and entered ($${s2% *} steps walked, then $${s2b% *})" || \
	  { echo "header: the kept code of the lens was not read by a second start list, or a damaged file was not refused and written again, or the start that read it was not saved and entered ($$s1; $$s2; $$s2b; $$s3; $$s4; hit $$hit again $$again cut $$cut)"; exit 1; }; \
	  printf '(all (let k (range 0 40) (id (read (file "%s/case")))))' "$$d" | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/reads.ck"; \
	  ./ck text lens/to-words.ck lens/all.ck <form/keep.ck | ./ck text lens/to-canonical.ck lens/all.ck > "$$d/good"; \
	  printf 'junk' > "$$d/junk"; printf '#33\n(#16)\nextra' > "$$d/trailing"; : > "$$d/empty"; printf '(#16 (#' > "$$d/open"; \
	  asked() { cp "$$d/$$1" "$$d/case"; shift; rc=0; out=$$(env "$$@" ./ck run "$$d/reads.ck" lens/all.ck form/interchange.ck 2> "$$d/said") || rc=$$?; printf '%s %s' "$$rc" "$$out"; }; \
	  walker() { asked "$$1" -u CK_IMAGES CK_NO_BOOT=1; }; staged() { asked "$$1" CK_IMAGES="$$d/images" CK_DIGESTS="$$d/seen" CK_WALKED=/ck.steps.$$$$; }; \
	  env -u CK_IMAGES CK_FB=/ck.steps.$$$$ ./ck run ground/add.ck > /dev/null; for case in junk trailing empty open good; do walker $$case > "$$d/walker.$$case"; done; answer=$$(cat "$$d/walker.good"); case "$$answer" in "0 node (#16 [#1 "*) ;; *) echo "header: the walker did not read the canonical print ($$answer)"; exit 1;; esac; \
	  loop=; for n in 1 2 3 4; do [ "$$(staged good)" = "$$answer" ] || loop="$$loop differs-at-$$n"; done; \
	  ls "$$d/images" > "$$d/before"; [ "$$(staged good)" = "$$answer" ] || loop="$$loop differs-at-5"; ls "$$d/images" | cmp -s - "$$d/before" || loop="$$loop unsettled"; \
	  for case in junk trailing empty open good; do [ "$$(staged $$case)" = "$$(cat "$$d/walker.$$case")" ] || loop="$$loop differs-on-$$case"; done; \
	  mkdir -m 700 "$$d/own" "$$d/usual"; usual() { asked "$$1" CK_IMAGES="$$d/own" CK_DIGESTS="$$d/usual" CK_WALKED=/ck.steps.$$$$; }; \
	  own=; for n in 1 2 3 4 5 6 7; do [ "$$(usual good)" = "$$answer" ] || own="$$own differs-at-$$n"; done; \
	  ls "$$d/own/coherence-seed-images" > "$$d/before"; [ "$$(usual good)" = "$$answer" ] || own="$$own differs-at-8"; ls "$$d/own/coherence-seed-images" | cmp -s - "$$d/before" || own="$$own unsettled"; \
	  for case in junk trailing empty open good; do [ "$$(usual $$case)" = "$$(cat "$$d/walker.$$case")" ] || own="$$own differs-on-$$case"; done; \
	  set -- $$(printf '%s\n' "region(\"/ck.steps.$$$$\") area(\"tallies\") .steps" | ./ck text nums/ask.ck 2> /dev/null); loop="$$loop $$1 $$2 $$3 $$4"; own="$$own $${11} $${12} $${13} $${14} $${15} $${16} $${17}"; \
	  set -- $$loop; [ $$# = 4 ] && [ "$$4" -lt "$$1" ] && [ -s "$$d/seen-code/walked" ] && first=$$1 later=$$4 && \
	  set -- $$own && [ $$# = 7 ] && [ "$$7" -lt "$$1" ] && [ -s "$$d/usual-code/walked" ] && \
	  { fell=0; i=0; for v in "$$@"; do i=$$((i + 1)); if [ "$$fell" = 0 ] && [ "$$(( v * 5 ))" -lt "$$1" ]; then fell=$$i; fi; done; } && \
	  echo "header: what walked is compiled: the canonical reader's recipes, walked by a first run and handed over beside the kept code, were chosen, compiled and entered by later runs without a name given, which walked $$later steps where the first walked $$first, left the saved starts as they were once chosen, and answered what the walker answers, also for four prints it refuses; in an ordinary folder, which holds no stage, with a ledger of its own, the compiler walked made the same, the seventh run walking $$7 steps where the first walked $$1 (run $$fell was the first to walk a fifth or less: a start is taken up when what its runs handed over, at the rule's nanoseconds a step, passes what saving it and compiling each fresh recipe are taken to cost)" || \
	  { echo "header: what walked was not compiled for a later run, or the compiled reader answered what the walker does not (stage folder:$$loop; ordinary folder:$$own)"; exit 1; }
	@case "$$(uname -m)" in arm64|aarch64) ;; *) exit 0;; esac; set -eu; $(SAID) d=$$(mktemp -d); trap 'rm -rf "$$d" .ck-header-stage' EXIT; \
	  printf '0' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/zero.run"; printf '(seq)' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/lib.ck"; \
	  printf '(seq (step (read (file "region/places.ck"))) (load (fb.head-area) (fb.entered-at) 4))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/entered.run"; \
	  cp -R .ck-header-stage "$$d/images"; export CK_IMAGES="$$d/images"; export CK_DIGESTS="$$d/digests"; ./ck run "$$d/zero.run" > /dev/null; ./ck run "$$d/zero.run" > /dev/null; got=$$(./ck run "$$d/entered.run" "$$d/lib.ck"); \
	  [ "$$got" = 'node [#4 04]' ] && echo "header: a start through the stage whose list no saved start has, a library more, is entered from the longest saved start it begins with, the stage, its passes, the walker's files and the digest, and steps only what follows (in a digests folder of its own, where the first default start writes the walker's kept leaves and the second is the one saved)" || \
	  { echo "header: a start through the stage with a library the saved starts do not hold was not entered from the saved start it begins with ($$got files of four)"; exit 1; }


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
# names a node below where its start and the maker's part.
SLOW := ground/compiles-its-own.ck ground/bmf-agrees.ck ground/nums-compiled-agrees.ck
ground-isolated-slow: ck
	@set -e; $(SAID) paths=$$(./ck text ground/paths.ck ground/for-host.ck | grep -x -F $(foreach s,$(SLOW),-e $(s))); name=/ck.slow.$$$$; images=$(IMAGES); export CK_IMAGES="$$images"; $(call begun,"$$images"); $(FEW) > $(G).slow.few; \
	  trap 'rc=$$?; set +e; rm -rf "$$images"; ./fb drop '$$name' 2>/dev/null; ./fb drop '$$name'.pair 2>/dev/null; ./fb drop '$$name'.kept 2>/dev/null; rm -f $(G).slow.differences $(G).slow.held $(G).slow.few $(G).slow.cold; exit $$rc' EXIT; export CK_SHARE=$$name; \
	  mkdir -m 700 "$$images/m" "$$images/j" "$$images/b" "$$images/n" "$$images/k"; printf '(#33)' | $(NODES) > "$$images/yes.ck"; \
	  member() { got=$$(CK_SHARE=$$1 CK_DIGESTS="$$images/$$2/kept" CK_IMAGES="$$images/$$3" ./ck run "$$images/yes.ck" $(MEMBER) 2>&1) || :; [ "$$got" = 'node (#33)' ] || echo "  $$4: $$got" >&3; }; \
	  ( { $(call joined,$$name.pair); member $$name.pair j j "a member that compiled beside a maker that compiled"; \
	      ls "$$images/j/kept-code" | grep -q -- '-start$$' || echo "  a member that compiled beside a maker that compiled kept no leaf" >&3; \
	      member $$name.pair j b "a member that entered the leaves kept beside a maker that compiled"; cat region/one-handle.ck; } | \
	    CK_SHARE=$$name.pair CK_DIGESTS="$$images/m/kept" CK_IMAGES="$$images/m" ./ck text /dev/stdin $(MEMBER) > /dev/null 2>&1 || :; \
	    { $(call joined,$$name.kept); member $$name.kept k k "a member that compiled beside a maker that entered the leaves kept"; cat region/one-handle.ck; } | \
	    CK_SHARE=$$name.kept CK_DIGESTS="$$images/m/kept" CK_IMAGES="$$images/n" ./ck text /dev/stdin $(MEMBER) > /dev/null 2>&1 || : ) 3> $(G).slow.cold & pair=$$!; \
	  { $(call joined,$$name); \
	    printf '%s\n' "$$paths" | tr '\n' '\0' | xargs -0 -n 1 -P 6 sh -c 'got=$$(printf %s "$$0" | ./ck run ground/check-one.ck $(MEMBER) $(G).slow.few 2>&1); [ "$$got" = "node #33" ] || echo "  $$0: $$got"' > $(G).slow.differences; \
	    cat region/one-handle.ck; } | ./ck text /dev/stdin $(MEMBER) > $(G).slow.held || { cat $(G).slow.held $(G).slow.differences >&2; exit 1; }; \
	  wait $$pair || :; cat $(G).slow.cold >> $(G).slow.differences; differences=$$(cat $(G).slow.differences); held=$$(cat $(G).slow.held); \
	  if [ -n "$$differences" ]; then printf 'ground differences:\n%s\n' "$$differences"; exit 1; fi; \
	  case "$$held" in *" settled nodes, 0 not found as themselves, "*) ;; *) echo "ground: over what the members left: $$held"; exit 1;; esac; \
	  echo "ground: the $$(printf '%s\n' "$$paths" | wc -l | tr -d ' ') programs that make the most nodes ($$(echo $$paths)) passed as members of one substrate, and a member joined on its first start beside a maker in each order of compiling the walker's leaves and entering them kept; over what they left: $$held"

# More members than a substrate has lanes come and go through one, six at a time, after one more was killed with working
# nodes in its lane: each (ground/substrate-lane.ck) sees the settled nodes, settles its own in the lane it took and charges a
# sixty-fourth of the allowance with working nodes, so that without the lanes used again and the charge given back neither the
# lanes nor the allowance would reach. The maker then (ground/substrate-lanes.ck) finds every member's node, every lane at rest
# with the counts a scan of it finds, and no byte charged beside what the lanes hold. Two members meant to stay are asked to
# end: one by a signal after an ask from outside was answered, one by its parent killed outright; each ends within 10 s and
# leaves its lane at rest.
MANY := 300
# Each member runs under the fence (CK_FENCE): the first call of each binding as code is run by the walker too, and the two
# answers are held to agree unless the walk read the machine through a definition that says it does (observes); the deep run fences
# the first 64. FENCE_PLANT gives a binding the code of another recipe, one more that says it observes, and one whose recipe faults;
# it is run twice, ending in what $(1) asks.
FENCE_PLANT = (seq (step (read (file "region/all.ck"))) (step (read (file "form/compile.aarch64.ck"))) (layer (seq (bind \#7860 {a | (a + 1)}) (bind \#7861 {a | (a + 2)}) (bind \#7862 {a | (a + 2)}) (bind \#7863 {a | (fault "planted")}) (note (join observes (tuple \#7862)) yes) (let made (compile \#7860) f1 (fast \#7861 made) f2 (fast \#7862 made) f3 (fast \#7863 made) $(1)))))
ground-isolated: ck fb
	@set -e; $(SAID) $(ends_started); paths=$$(./ck text ground/paths.ck ground/for-host.ck | grep -v -x -F $(foreach s,$(SLOW),-e $(s))); name=/ck.ground.$$$$; dead=/ck.ground.$$$$.k; stale=/ck.ground.$$$$.s; images=$(IMAGES); export CK_IMAGES="$$images"; $(call begun,"$$images"); $(FEW) > $(G).few; $(ENDLESS) > $(G).endless; \
	  trap 'rc=$$?; set +e; ends '$$$$'; rm -rf "$$images"; ./fb drop '$$name' 2>/dev/null; ./fb drop '$$dead' 2>/dev/null; ./fb drop '$$stale' 2>/dev/null; ./fb drop '$$name'.d 2>/dev/null; ./fb drop '$$name'.l 2>/dev/null; ./fb drop '$$name'.a 2>/dev/null; ./fb drop '$$name'.o 2>/dev/null; ./fb drop '$$name'.w 2>/dev/null; rm -f $(G).orphan $(G).plant $(G).planted $(G).plantf $(G).plantedf $(G).many $(G).hold $(G).rested $(G).stale $(G).staled $(G).mapped $(G).first $(G).second $(G).differences $(G).held $(G).lanes $(G).killed $(G).new $(G).victim $(G).victim1 $(G).victim2 $(G).few $(G).endless $(G).commits; exit $$rc' EXIT; \
	  fence=1; [ -z "$$CK_DEEP" ] || fence=64; export CK_FENCE=$$fence; printf '%s' '$(call FENCE_PLANT,(tuple (#7862 1) (#7861 1)))' | ./ck text lens/to-nodes.ck lens/all.ck > $(G).plant; printf '%s' '$(call FENCE_PLANT,(outcome (#7863 1)))' | ./ck text lens/to-nodes.ck lens/all.ck > $(G).plantf; \
	  { CK_FENCE=1 ./ck run $(G).plant > $(G).planted 2>&1 || :; CK_FENCE=1 ./ck run $(G).plantf > $(G).plantedf 2>&1 || :; } & planting=$$!; \
	  export CK_SHARE=$$name CK_WALKED="$${CK_WALKED:-$$name.w}"; \
	  { $(call joined,$$name); (CK_MEMORY_BYTES=67108864 ./ck run $(G).endless $(MEMBER) > /dev/null 2>&1 & echo $$! > $(G).victim; \
	    n=0; until $(call shown,$$name) 2> /dev/null | grep -q " pid $$(cat $(G).victim) " || [ $$n -gt 400 ]; do n=$$((n+1)); sleep 0.025; done; kill -9 $$(cat $(G).victim) && echo killed > $(G).killed; wait) 2> /dev/null & \
	    printf '%s\n' "$$paths" | tr '\n' '\0' | xargs -0 -n 1 -P 6 sh -c 'got=$$(printf %s "$$0" | ./ck run ground/check-one.ck $(MEMBER) $(G).few 2>&1); [ "$$got" = "node #33" ] || echo "  $$0: $$got"' > $(G).differences; \
	    wait; $(call shown,$$name) > $(G).lanes; cat region/one-handle.ck; } | CK_FB=$$name.w ./ck text /dev/stdin $(MEMBER) > $(G).held || { cat $(G).held $(G).differences >&2; exit 1; }; \
	  differences=$$(cat $(G).differences); held=$$(cat $(G).held); victim=$$(cat $(G).victim); \
	  if [ -n "$$differences" ]; then printf 'ground differences:\n%s\n' "$$differences"; exit 1; fi; \
	  wait $$planting; grep -q 'otherwise in #7861: code answered' $(G).planted || { echo "ground: the fence, given a binding whose code answers otherwise than its recipe: $$(cat $(G).planted)"; exit 1; }; \
	  grep -q 'otherwise in #7863: code answered and the walker faulted' $(G).plantedf || { echo "ground: the fence, given a binding whose code answers where its recipe faults: $$(cat $(G).plantedf)"; exit 1; }; \
	  [ -f $(G).killed ] && ! grep -q " pid $$victim  *runs" $(G).lanes || { echo "ground: the member to kill had ended, or a lane still runs in its name"; exit 1; }; \
	  case "$$held" in *" settled nodes, 0 not found as themselves, "*) ;; *) echo "ground: over what the members left: $$held"; exit 1;; esac; \
	  ! $(call shown,$$name) > /dev/null 2>&1 || { echo "ground: the substrate outlived its last member"; exit 1; }; \
	  unset CK_FENCE; export CK_SHARE=$$name.l; printf '(note "members" $(MANY))' | ./ck text lens/to-nodes.ck lens/all.ck > $(G).many; rm -f $(G).hold; mkfifo $(G).hold; \
	  CK_SHARE_BYTES=67108864 ./ck text /dev/stdin $(MEMBER) $(G).many < $(G).hold > $(G).rested 2>&1 & maker=$$!; exec 8> $(G).hold; $(call joined,$$name.l); \
	  printf stay | ./ck run ground/substrate-lane.ck $(MEMBER) > /dev/null 2>&1 8>&- & v=$$!; \
	  n=0; until $(call shown,$$name.l) 2> /dev/null | awk -v p=$$v '$$5 == p && $$8 - $$10 > 9999 { f = 1 } END { exit !f }' || [ $$n -gt 400 ]; do n=$$((n+1)); sleep 0.025; done; \
	  kill -9 $$v; wait $$v 2> /dev/null || :; [ $$n -le 400 ] || { echo "ground: the member to kill was not seen with working nodes in its lane"; exit 1; }; \
	  bounded() { ( sleep 10; kill -9 $$1 2> /dev/null ) 8>&- & b=$$!; rc=0; wait $$1 2> /dev/null || rc=$$?; kill $$b 2> /dev/null || :; wait $$b 2> /dev/null || :; [ $$rc != 137 ] && rested $$1 && ended=$$((ended + 1)) || :; }; rested() { $(call shown,$$name.l) 2> /dev/null | grep " pid $$1 " | grep -q " rested "; }; ended=0; asked() { n=0; until ./fb show $$1 > /dev/null 2>&1 || [ $$n -gt 400 ]; do n=$$((n+1)); sleep 0.025; done; printf '%s\n(add 1 2)' $$1 | ./ck text region/ask.ck region/all.ck > /dev/null 2>&1 8>&- || :; }; \
	  printf stay | CK_FB=$$name.a ./ck run ground/substrate-lane.ck $(MEMBER) > /dev/null 2>&1 8>&- & a=$$!; asked $$name.a; kill -TERM $$a; bounded $$a; \
	  CK_FB=$$name.o sh -c 'printf stay | ./ck run ground/substrate-lane.ck $(MEMBER) > /dev/null 2>&1 & echo $$! > $(G).orphan; wait' 8>&- & p=$$!; asked $$name.o; \
	  o=$$(cat $(G).orphan); kill -9 $$p; wait $$p 2> /dev/null || :; n=0; while kill -0 $$o 2> /dev/null && [ $$n -lt 200 ]; do n=$$((n+1)); sleep 0.05; done; kill -9 $$o 2> /dev/null || ! rested $$o || ended=$$((ended + 1)); \
	  [ $$ended = 2 ] || { echo "ground: of 2 members asked to end (by a signal after an ask from outside was answered, by its parent killed outright), $$ended ended within 10 s and left their lanes at rest"; exit 1; }; \
	  $(COMMITS) > $(G).commits; ./ck run $(G).commits $(MEMBER) > /dev/null 2>&1 8>&- & c=$$!; n=0; until $(call shown,$$name.l) 2> /dev/null | grep -q " pid $$c " || [ $$n -gt 400 ]; do n=$$((n+1)); sleep 0.025; done; \
	  published=$$(printf %s $$c | ./ck text ground/substrate-published.ck $(MEMBER) 2>&1 8>&-) || :; kill -9 $$c 2> /dev/null || :; wait $$c 2> /dev/null || :; \
	  case "$$published" in "lane "*" nodes marked settled above its settled mark when it was killed, and the next marked so by hand") ;; *) echo "ground: a member stopped between publishing and settling: $$published"; exit 1;; esac; \
	  seq 1 $(MANY) | tr '\n' '\0' | xargs -0 -n 1 -P 6 sh -c 'got=$$(printf %s "$$0" | ./ck run ground/substrate-lane.ck $(MEMBER) 2>&1); [ "$$got" = "node (#16)" ] || echo "  $$0: $$got"' > $(G).differences 8>&-; \
	  cat ground/substrate-lanes.ck >&8; exec 8>&-; wait $$maker || :; differences=$$(cat $(G).differences); rested=$$(cat $(G).rested); \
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
	  direct=$$(CK_SHARE=$$name.d CK_SHARE_BYTES=67108864 CK_MEMORY_BYTES=268435456 ./ck run $(STORE) $(MEMBER) 2>&1) || :; alone=$$(env -u CK_SHARE CK_MEMORY_BYTES=268435456 ./ck run $(STORE) 2>&1) || :; \
	  [ "$$direct" = "$$alone" ] || { echo "ground: $(STORE), a member making with no choice open, answered: $$(printf %s "$$direct" | cut -c1-300); alone it answered: $$(printf %s "$$alone" | cut -c1-300)"; exit 1; }; \
	  echo "ground: $$(printf '%s\n' "$$paths" | wc -l | tr -d ' ') applicable programs, all but the $(words $(SLOW)) that ground-isolated-slow runs, passed as members of one substrate under the fence of the first $$fence calls of each binding, each walking with the leaves its start compiled before it joined, while one more member was killed in mid-run; over what they left: $$held; a member stopped and killed between publishing a commit and raising its settled mark ($$published) had its lane taken again; a member asked to end by a signal after an ask from outside was answered, and one whose parent was killed outright, each ended within 10 s and left its lane at rest; after every member of a second substrate was killed, its burying and a lane left in the name of a process that runs but was started at another instant, the next to open it buried it and made a new one; a process that buried through its mapping of a substrate already ended left the live one of that name alone; and a member running $(STORE) with no choice open, whose leaf publishes what it makes, answered what a process alone answers"

# Many of them in one process. The rows are dealt into $(TOGETHER) parts by their place, the parts run beside each other, and
# each part runs its rows one after another in one process, which is entered from the image of its start, saved at rest by
# the process before it; the image must be the one that process saved, not one made again: so each expectation is held cold,
# as a member, above, and warm, here. ground/check.ck runs every row when no start notes a part.
TOGETHER := 3
# Then each alone, twice: giving back what is not live at every sixteenth of growth, and never (CK_LIVE; spec/core-operations.md, What is
# live). The nodes move many times in the first and not at all in the second, so a holder the forwarding misses answers otherwise.
# ground/region-describes-itself.ck waits for a second process and is left apart.
LIVE_APART := ground/region-describes-itself.ck
ground-together: ck
	@$(ends_started); d=$(IMAGES); mkdir -p "$$d"; trap 'ends $$$$; rm -rf "$$d"' EXIT; \
	  part() { mkdir "$$d/$$1"; $(call begun,"$$d/$$1"); export CK_IMAGES="$$d/$$1"; start="$$d/$$1.ck"; \
	    printf '(seq (note "files" (quote (list "lens/lens.ck" "lens/rows.ck" "ground/units.ck"))) (note "part" (quote (list %s $(TOGETHER)))))' $$1 | ./ck text lens/to-nodes.ck lens/all.ck > "$$start"; \
	    ./ck run ground/add.ck region/all.ck "$$start" > /dev/null; saved=$$(ls -i "$$d/$$1"); got=$$(./ck run ground/check.ck region/all.ck "$$start" 2>&1); \
	    if [ "$$got" = "node (#16)" ] && [ -n "$$saved" ] && [ "$$saved" = "$$(ls -i "$$d/$$1")" ]; then : > "$$d/$$1.ok"; \
	    else echo "one run: part $$1 of $(TOGETHER): path and outcome of each program that ends otherwise in one process: $$got; the image before '$$saved', after '$$(ls -i "$$d/$$1")'"; fi; }; \
	  k=0; while [ $$k -lt $(TOGETHER) ]; do part $$k & k=$$((k + 1)); done; wait; \
	  [ "$$(ls "$$d"/*.ok 2>/dev/null | wc -l | tr -d ' ')" = $(TOGETHER) ] || exit 1; \
	  echo "one run: the rows dealt into $(TOGETHER) parts, each part's programs in one process, entered from the image of its start, end as expected, since a fail gives back what it returns past"
	@set -e; $(SAID) d=$(IMAGES); trap 'rm -rf "$$d"' EXIT; mkdir -m 700 "$$d/0" "$$d/16" "$$d/k0" "$$d/k16"; export LIVE_D="$$d"; \
	  ./ck text ground/paths.ck ground/for-host.ck | grep -v -x -F $(foreach s,$(LIVE_APART),-e $(s)) | tr '\n' '\0' \
	    | xargs -0 -n 1 -P 6 sh -c 'n=$$(basename "$$0" .ck); for v in 0 16; do CK_LIVE=$$v CK_IMAGES="$$LIVE_D/$$v" CK_DIGESTS="$$LIVE_D/k$$v" ./ck run "$$0" < /dev/null > "$$LIVE_D/$$n.$$v" 2>&1 || echo "exit $$?" >> "$$LIVE_D/$$n.$$v"; done; cmp -s "$$LIVE_D/$$n.0" "$$LIVE_D/$$n.16" || echo "  $$0: never $$(head -c 300 "$$LIVE_D/$$n.0" | tr "\n" " "), at every sixteenth $$(head -c 300 "$$LIVE_D/$$n.16" | tr "\n" " ")"' > "$$d/differ"; \
	  if [ -s "$$d/differ" ]; then echo "live: these answer otherwise when the run gives back at every sixteenth of growth (CK_LIVE=16) than when it never does (CK_LIVE=0):"; cat "$$d/differ"; exit 1; fi; \
	  echo "live: each of the $$(ls "$$d"/*.16 | wc -l | tr -d ' ') programs of the ground expectations, run alone, answers byte for byte the same when the run gives back what is not live at every sixteenth of growth as when it never does"

# ground/lens-round-trip.ck shows, reads and stores again the files a start noted, or the lens's own two when none did.
# Beside the others, above, it reads the few $(FEW) notes. Here every stored node file under the tree is read, as the tree
# holds them when the target runs ($(NODE_FILES), the paths `make ask` gives a query as its lines): they are dealt into
# $(SHARDS) parts, each part a start that notes its files. ground-files runs each part as it stands, where the reader is the
# bootstrap's, and ground-files-form runs each after form/read.ck, where the reader is the one in form. A part that names a path whose file does not read back
# answers that path, as it does one whose file is not stored records (lens.raise and lens.lower refuse a nothing, which they once walked without end), and
# the parts hold every path once.
# The member a check kills cannot end by itself: a call of itself with no base, which runs in the room of one round and makes
# no node. So the kill finds it running on a quiet machine and on a loaded one, and the check's own end stops it if no kill did.
# A member that commits rounds of nodes it keeps until it is killed: ground/substrate-published.ck stops it while a commit
# has published and not yet raised its settled mark, marks the next node settled by hand, and kills it.
COMMITS = printf '(call {round | (let kept (outcome (call {n acc | (if (n < 20000) (call (self) (n + 1) (tuple acc round n)) acc)} 0 0)) (call (self) (round + 1)))} 0)' | ./ck text lens/to-nodes.ck lens/all.ck
ENDLESS = printf '(let by (host "getppid") (call {n by | (if (n < 100) (call (self) (n + 1) by) (let now (host "getppid") (if (now = by) (call (self) 0 by) no)))} 0 by))' | ./ck text lens/to-nodes.ck lens/all.ck
FEW = printf '(note "files" (quote (list "lens/lens.ck" "lens/rows.ck" "ground/units.ck")))' | ./ck text lens/to-nodes.ck lens/all.ck
ground-files-form: READER = form
ground-files ground-files-form: ck
	@set -e; $(SAID) work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; note() { printf '(note "files" (quote (list%s)))' "$$1" | ./ck text lens/to-nodes.ck lens/all.ck; }; \
	  $(NODE_FILES) > "$$work/paths"; n=$$(wc -l < "$$work/paths" | tr -d ' '); [ "$$n" -gt 100 ]; \
	  k=0; while [ $$k -lt $(SHARDS) ]; do note "$$(awk -v n=$(SHARDS) -v k=$$k 'NR % n == k { printf " \"%s\"", $$0 }' "$$work/paths")" > "$$work/part$$k.ck"; \
	    awk -v n=$(SHARDS) -v k=$$k 'NR % n == k' "$$work/paths" >> "$$work/dealt"; echo "$(if $(filter form,$(READER)),form/nodes.ck form/read.ck )$$work/part$$k.ck"; k=$$((k + 1)); done > "$$work/runs"; \
	  sort "$$work/paths" > "$$work/sorted"; sort "$$work/dealt" | cmp -s - "$$work/sorted" || { echo "files: the parts are not the files of the tree"; exit 1; }; \
	  xargs -P $(RENDERS) -L 1 sh -c 'got=$$(./ck run ground/lens-round-trip.ck "$$@" 2>&1); [ "$$got" = "node (#16)" ] || echo "  $$*: $$(printf %s "$$got" | head -c 300)"' sh < "$$work/runs" > "$$work/differences"; \
	  if [ -s "$$work/differences" ]; then echo "files: parts that differ:"; cat "$$work/differences"; exit 1; fi; \
	  note ' "ground/no-such-file.ck" "AGENTS.md"' > "$$work/planted.ck"; got=$$(./ck run ground/lens-round-trip.ck "$$work/planted.ck" 2>&1 || true); \
	  [ "$$got" = "node (#16 [#2 67726f756e642f6e6f2d737563682d66696c652e636b] [#2 4147454e54532e6d64])" ] || { echo "files: a path with no file and a file that is not stored records were not both answered: $$got"; exit 1; }; \
	  refused() { got=$$(printf %s "$$1" | ./ck text lens/to-nodes.ck lens/all.ck 2>&1 || true); [ "$$got" = "fault $$2" ] || { echo "files: $$1 was not refused with $$2 but $$got"; exit 1; }; }; \
	  refused '{a b | {b | (a + b)}}' '(#16 [#2 736861646f77] (#16 [#4 08] [#2 62]))'; \
	  refused '{a b | {c | (a + {a | (a + c)})}}' '(#16 [#2 736861646f77] (#16 [#4 12] [#2 61]))'; \
	  refused '{a b | {x | (x + (mull a))}}' '(#16 [#2 756e6b6e6f776e2d776f7264] (#16 [#4 12] [#2 6d756c6c]))'; \
	  refused '{x | (join lens.pair (tuple x (if x (byte x 0) 0)))}' '(#16 [#2 7265636f7264] [#4 1e])'; \
	  refused '{x | (seq (child x 1) x)}' '(#16 [#2 646973636172646564] [#4 0a])'; \
	  refused '{x | (let v (child x 9) (join lens.pair (tuple v x)))}' '(#16 [#2 7265636f7264] [#4 2f])'; \
	  refused '(seq {y | (join lens.pair (tuple (#1100 y) y))} (bind #1100 {x | (child x 9)}))' '(#16 [#2 7265636f7264] [#4 21])'; \
	  refused '{x | (join lens.pair (tuple (choice x 1) x))}' '(#16 [#2 7265636f7264] [#4 1c])'; \
	  refused '{x | (join lens.pair (tuple (range 0 x) x))}' '(#16 [#2 7265636f7264] [#4 1c])'; \
	  refused '{x | (join lens.pair (tuple (count (child x (range 0 (count x)))) x))}' '(#16 [#2 7265636f7264] [#4 1c])'; \
	  refused '(seq {y | (join lens.pair (tuple (#1100 y) y))} (bind #1100 {x | (range 0 x)}))' '(#16 [#2 7265636f7264] [#4 21])'; \
	  refused '{x | (join lens.pair (tuple (let v (choice x 1) v) x))}' '(#16 [#2 7265636f7264] [#4 1c])'; \
	  refused '{x | (join lens.pair (tuple (if x (choice x 1) 0) x))}' '(#16 [#2 7265636f7264] [#4 1c])'; \
	  refused '{x | (join lens.pair (tuple (when (choice x 1) x) x))}' '(#16 [#2 7265636f7264] [#4 1c])'; \
	  refused '(seq {y | (join lens.pair (tuple (#1100 y) y))} (bind #1100 {x | x}) (bind #1100 {x | (child x 9)}))' '(#16 [#2 7265636f7264] [#4 21])'; \
	  refused '{a | (seq (bind #1100 {x | (child a x)}) (join lens.pair (tuple (#1100 1) a)))}' '(#16 [#2 7265636f7264] [#4 40])'; \
	  reads() { printf %s "$$1" | ./ck text lens/to-nodes.ck lens/all.ck > /dev/null || { echo "files: $$1 was refused"; exit 1; }; }; \
	  reads '{x | (join lens.pair (tuple (choice (seq (cut (need x)) 1) 2) (first (range 0 x))))}'; \
	  reads '{x | (join lens.pair (tuple (if (choice x 1) 1 2) (count (all (range 0 x)))))}'; \
	  reads '{x | (join lens.pair (tuple 1 (child x (range 1 (count x)))))}'; \
	  reads '(seq {y | (join lens.pair (tuple (#1100 y) y))} (bind #1100 {x | x}) (bind #1100 {x | (x + 1)}))'; \
	  reads '{a | (seq (bind #1100 {x | (a + x)}) (join lens.pair (tuple (#1100 1) a)))}'; \
	  refused '{q:let | q.body}' '(#16 [#2 6e616d65] [#4 01] [#2 713a6c6574])'; \
	  refused '{p:lens.pair | (seq (bind lens.pair {value end | (join lens.pair (tuple value end))}) p.end)}' '(#16 [#2 756e6b6e6f776e2d776f7264] (#16 [#4 56] [#2 702e656e64]))'; \
	  refused '{a | (arg 0n)}' '(#16 [#2 6e616d6564] [#4 05])'; \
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

include participant/commands.mk participant/enrollment.mk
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

# $(call area_whole,BYTES,ALLOWANCE): a file of BYTES, mostly a hole, read whole by ground/area-grows.ck under ALLOWANCE, less
# than twice its size: it lies once, where its leaf takes it. Its count, its digest read whole against the one read in pieces and
# openssl's; a second process sees the leaf bytes past its size; under 512 MiB the fault full with leaf-bytes.
define area_whole
@d=$$(mktemp -d); name=/ck.area.$$$$; trap './fb drop '$$name' 2>/dev/null; rm -rf "$$d"' EXIT; n=$(1); \
	  dd if=/dev/zero of="$$d/big" bs=1 count=0 seek=$$n 2>/dev/null; for at in 0 1073741822 4294967294 $$((n - 4)); do [ $$at -gt $$((n - 4)) ] || printf seed | dd of="$$d/big" bs=1 seek=$$at conv=notrunc 2>/dev/null; done; \
	  printf '(seq (note "file" "%s") (note "bytes" %s) (note "digest" [bytes %s]))' "$$d/big" $$n "$$(openssl dgst -sha256 < "$$d/big" | awk '{print $$NF}')" | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/asked.ck"; \
	  held=$$(CK_MEMORY_BYTES=$(2) CK_FB=$$name ./ck run ground/area-grows.ck "$$d/asked.ck" 2>&1) || true; ./fb show $$name > "$$d/seen" 2>&1 || true; \
	  [ "$$held" = 'node (#16 #33 #33 #33 #33)' ] || { echo "area: a file of $$n bytes under an allowance of $(2) bytes, its count, its digest read whole against the one read in pieces and against openssl's: '$$held'; $$(grep '^memory allowance' "$$d/seen")"; exit 1; }; \
	  [ "$$(awk -v n=$$n '$$1 == "leaf-bytes" { print ($$8 >= n) }' "$$d/seen")" = 1 ] || { echo "area: a second process did not see the leaf bytes past the file's $$n bytes: $$(grep '^  leaf-bytes' "$$d/seen")"; exit 1; }; \
	  short=$$(CK_MEMORY_BYTES=536870912 ./ck run ground/area-grows.ck "$$d/asked.ck" 2>&1) || true; \
	  [ "$$short" = 'fault (#16 [#2 66756c6c] [#2 6c6561662d6279746573])' ] || { echo "area: the same file under an allowance of 512 MiB, which is to fault full with leaf-bytes: '$$short'"; exit 1; }; \
	  echo "area: a file of $$n bytes read whole under an allowance of $(2) bytes, less than twice its size, as one leaf: its count, its digest the one read in pieces and openssl's, its leaf bytes seen past its size by a second process; under 512 MiB the fault full with leaf-bytes"
endef
check-ice: ck fb
	@set -eu; $(SAID) work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; \
	  word() { printf %s "$$1" | $(CANONICAL_WORDS); }; \
	  word '(trial.template "Read: " ".")' >"$$work/template"; word '"B"' >"$$work/other"; \
	  word '(trial.scene "room" "A" (list (trial.statement "A" "Both statements") (trial.statement "B" "Both statements")))' >"$$work/scene"; \
	  rc=0; ./ck text learning/pair.ck 3<"$$work/template" 4<"$$work/other" <"$$work/scene" >"$$work/out" || rc=$$?; test "$$rc" = 1; test "$$(cat "$$work/out")" = "fault $$(word trial.indistinguishable)"
	$(verify_owned_model)
	$(verify_fit_replay)
	@name=/ck.ice.$$$$; export CK_SHARE_BYTES=67108864 CK_MEMORY_BYTES=268435456; trap './fb drop '$$name' 2>/dev/null; rm -f .ck-check.ice .ck-check.named' EXIT; \
	  ./ck text ice/freeze.ck lens/all.ck ice/ice.ck < ground/recursion.ck > .ck-check.ice && \
	  b=$$({ $(call joined,$$name); CK_SHARE=$$name ./ck text ice/named.ck $(MEMBER) lens/all.ck ice/ice.ck < .ck-check.ice > .ck-check.named; cat .ck-check.named; } | CK_SHARE=$$name ./ck run /dev/stdin $(MEMBER)); \
	  if [ "$$b" = "node $$(./ck text lens/to-print.ck < ground/recursion.ck)" ]; then echo "ice: frozen by a program in form, thawed by a member of a substrate, and named by its handle alone, $$(./ck text lens/to-print.ck < .ck-check.named), by a second member: the same node"; \
	  else echo "ice: named '$$(./ck text lens/to-print.ck < .ck-check.named)', which is '$$b'"; exit 1; fi
	@d=$(IMAGES); mkdir -p "$$d/images"; export CK_IMAGES="$$d/images" CK_NO_BOOT=1; I="$$CK_IMAGES/coherence-seed-images"; trap 'rm -rf "$$d"' EXIT; \
	  bind() { printf '(#71 #4096 (#36 [#4 0%s]))' "$$1" | $(NODES) > "$$d/start.ck"; }; \
	  printf '(#4096)' | $(NODES) > "$$d/program.ck"; \
	  ask() { ./ck run "$$d/program.ck" "$$d/start.ck" 2>&1; }; \
	  image() { ls "$$I"/*.image 2>/dev/null; }; \
	  fail=0; is() { [ "$$1" = "$$2" ] || { echo "  $$3: '$$1', not '$$2'"; fail=1; }; }; \
	  bind 1; is "$$(ask)" 'node [#4 01]' 'built'; one=$$(image); [ -n "$$one" ] || { echo "  no image was saved"; fail=1; }; \
	  is "$$(head -c 32 "$$one" | tail -c 16 | ./ck text translation/hex-stdin.ck)" "$$(otool -l ck | awk '/LC_UUID/ {f=1} f && /uuid/ {print $$2; exit}' | tr -d - | tr A-F a-f)" 'the identity an image is saved under'; \
	  cp "$$one" "$$d/first"; is "$$(ask)" 'node [#4 01]' 'entered'; cmp -s "$$one" "$$d/first" || { echo "  an entered image changed"; fail=1; }; \
	  rm -f "$$one"; is "$$(ask)" 'node [#4 01]' 'built again'; cmp -s "$$one" "$$d/first" || { echo "  two builds of one start differ"; fail=1; }; \
	  CK_READS="$$d/reads" ask > /dev/null; is "$$(grep -c '/start.ck$$' "$$d/reads")" 1 'the file an entered start stands on, among what it read'; cmp -s "$$one" "$$d/first" || { echo "  the image entered to read its files changed"; fail=1; }; \
	  pages() { low=$$(od -A n -t u8 -j 104 -N 8 "$$1" | tr -d ' '); spot=$$(od -A n -t u8 -j 72 -N 8 "$$1" | tr -d ' '); n=$$(od -A n -t u4 -j 12 -N 4 "$$1" | tr -d ' '); \
	    od -A n -t u8 -j 88 -N $$((n * 24)) "$$1"; dd if="$$1" bs=16384 skip=$$((low / 16384)) count=$$(((spot - low + 16383) / 16384)) 2>/dev/null | head -c $$((spot - low)); }; \
	  pages "$$one" > "$$d/pages"; rm -f "$$one"; CK_MEMORY_BYTES=67108864 ./ck run "$$d/program.ck" "$$d/start.ck" > /dev/null; \
	  pages "$$one" | cmp -s - "$$d/pages" || { echo "  a start saved at another allowance saved other pages"; fail=1; }; \
	  rm -f "$$one"; ask > /dev/null; cmp -s "$$one" "$$d/first" || { echo "  a build after the others differs from the first"; fail=1; }; \
	  bind 2; is "$$(ask)" 'node [#4 02]' 'a start file changed'; \
	  cp -p "$$d/start.ck" "$$d/before"; bind 3; touch -r "$$d/before" "$$d/start.ck"; is "$$(ask)" 'node [#4 03]' 'changed with its size and times put back'; \
	  bind 1; ask > /dev/null; cp "$$one" "$$d/first"; \
	  printf '\377\377\377\377' | dd of="$$one" bs=1 seek=16 conv=notrunc 2>/dev/null; is "$$(ask)" 'node [#4 01]' 'another executable'; cmp -s "$$one" "$$d/first" || { echo "  the image of another executable was not replaced"; fail=1; }; \
	  printf '\000\000\000\000' | dd of="$$one" bs=1 seek=8 conv=notrunc 2>/dev/null; is "$$(ask)" 'node [#4 01]' 'another layout'; cmp -s "$$one" "$$d/first" || { echo "  the image of another layout was not replaced"; fail=1; }; \
	  cold=$$(CK_IMAGES= CK_MEMORY_BYTES=262144 ./ck run "$$d/program.ck" "$$d/start.ck" 2>&1); is "$$(CK_MEMORY_BYTES=262144 ./ck run "$$d/program.ck" "$$d/start.ck" 2>&1)" "$$cold" 'an allowance smaller than the image charges'; \
	  is "$$(CK_SHARE=/ck.stale.$$$$ ask)" 'node [#4 01]' 'another layout by the setting CK_SHARE'; \
	  dd if="$$d/first" of="$$one" bs=16384 count=2 2>/dev/null; is "$$(ask)" 'node [#4 01]' 'an image cut short'; cmp -s "$$one" "$$d/first" || { echo "  an image cut short was not replaced"; fail=1; }; \
	  rm -f "$$one"; dd if="$$d/first" of="$$one.ab12cd" bs=16384 count=2 2>/dev/null; is "$$(ask)" 'node [#4 01]' 'a builder killed mid-save'; cmp -s "$$one" "$$d/first" && [ -e "$$one.ab12cd" ] || { echo "  a young builder's file was taken for an image, or removed"; fail=1; }; \
	  rm -f "$$one"; touch -t 202001010000 "$$one.ab12cd"; is "$$(ask)" 'node [#4 01]' 'a builder killed long ago'; cmp -s "$$one" "$$d/first" && [ ! -e "$$one.ab12cd" ] || { echo "  an old builder's file was not removed"; fail=1; }; \
	  mkdir -p "$$d/saver/region" "$$d/saver/form" "$$d/saver/ice" "$$d/saver/images" && cp region/rest.ck region/save.ck region/index.ck region/places.ck "$$d/saver/region/" && cp form/nodes.ck form/print.ck "$$d/saver/form/" && cp ice/seed.ck "$$d/saver/ice/" && cp ck "$$d/saver/ck"; \
	  sv() { CK_IMAGES="$$d/saver/images" "$$d/saver/ck" run "$$d/program.ck" "$$d/start.ck" 2>&1; }; is "$$(sv)" 'node [#4 01]' 'a start beside its own saver'; saver=$$(ls -i "$$d/saver/images"/*/*.image 2>/dev/null); \
	  export CK_IMAGES="$$d/saver/lens"; ./ck text lens/to-words.ck lens/all.ck < region/save.ck | sed 's/"no-shared"/"no-shared-row"/' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/saver.ck"; export CK_IMAGES="$$d/images" && cp "$$d/saver.ck" "$$d/saver/region/save.ck"; \
	  is "$$(sv)" 'node [#4 01]' 'a start after its saver changed'; [ -n "$$saver" ] && [ "$$(ls -i "$$d/saver/images"/*/*.image 2>/dev/null)" != "$$saver" ] || { echo "  an image was entered after the saver that wrote it changed"; fail=1; }; \
	  printf '(#39 (#80) (#71 #4096 (#36 [#4 05])))' | $(NODES) > "$$d/impure.ck"; ./ck run "$$d/program.ck" "$$d/impure.ck" > /dev/null; is "$$(ls "$$I" | wc -l | tr -d ' ')" 1 'a start that read the clock'; \
	  printf '(#100 (#35 [#3]) (#36 (#40 (#39 (#42 (#44 (#49 (#35 [#3 01]) (#65 ^1)))) [#4]) (#108 (#67 ^1 ^9) (#110 (#37 (#38) ^1 (#46 ^9 [#4 01])) [#4 08])))) (#100 ^9 (#37 ^1 (#94 [#4 c804] ^20) ^12) (#100 (#35 [#3 02]) (#37 ^1 (#94 [#4 d004] ^20) ^12) (#70 #89 (#70 #16 (#43 (#40 [#2 73] (#70 #94 (#70 #16 (#43 (#40 (#47 (#46 ^9 ^26) [#4 0010]) ^42)))))))))))' | $(NODES) > "$$d/top.ck"; ./ck run "$$d/top.ck" | sed 's/^node //' | $(NODES) > "$$d/stack.ck"; printf '(#90 [#2 73])' | $(NODES) > "$$d/held.ck"; one1=$$(./ck run "$$d/held.ck" "$$d/stack.ck"); \
	  is "$$(ls "$$I" | wc -l | tr -d ' ')" 1 'a start that read the stack'; [ "$$one1" != "$$(./ck run "$$d/held.ck" "$$d/stack.ck")" ] || { echo "  two starts read the same bytes of the stack: one was entered"; fail=1; }; \
	  if [ "$$(uname -m)" = arm64 ]; then printf '(#89 [#2 74] (#51 [#52 40e03bd5010080d2c0035fd6]))' | $(NODES) > "$$d/code.ck"; printf '(#90 [#2 74])' | $(NODES) > "$$d/counter.ck"; one1=$$(./ck run "$$d/counter.ck" "$$d/code.ck"); \
	    is "$$(ls "$$I" | wc -l | tr -d ' ')" 1 'a start that ran code'; [ "$$one1" != "$$(./ck run "$$d/counter.ck" "$$d/code.ck")" ] || { echo "  two starts read one count of the clock in code: one was entered"; fail=1; }; \
	    printf '(#89 [#2 74] (#51 (#69 #52 (#16 [#4 40] [#4 e000] [#4 3b] [#4 d500] [#4 01] [#4] [#4 8000] [#4 d200] [#4 c000] [#4 03] [#4 5f] [#4 d600]))))' | $(NODES) > "$$d/packed.ck"; one1=$$(./ck run "$$d/counter.ck" "$$d/packed.ck"); \
	    is "$$(ls "$$I" | wc -l | tr -d ' ')" 1 'a start that packed bytes it holds'; [ "$$one1" != "$$(./ck run "$$d/counter.ck" "$$d/packed.ck")" ] || { echo "  two starts read one count of the clock in code they packed: one was entered"; fail=1; }; \
	    printf '(#39 (#81 (#76 (#79 [#2 666f726d2f636f6d70696c652e616172636836342e636b]))) (#71 #323 (#36 (#40 [#4 40e03bd500] [#4 010080d200] [#4 c0035fd600]))) (#89 [#2 74] (#51 (#37 (#66 (#66 (#66 (#76 (#79 [#2 666f726d2f737465702e6c6561662e616172636836342e636b])) [#4 01]) ^21) [#4])) ^21)))' | $(NODES) > "$$d/rebound.ck"; one1=$$(./ck run "$$d/counter.ck" "$$d/rebound.ck"); \
	    is "$$(ls "$$I" | wc -l | tr -d ' ')" 1 'a start that bound a name a writer calls'; [ "$$one1" != "$$(./ck run "$$d/counter.ck" "$$d/rebound.ck")" ] || { echo "  two starts read one count of the clock in code the stepper's row packed after the start bound emit.word: one was entered"; fail=1; }; \
	    printf '[#52 40e03bd5010080d2c0035fd6]' | $(NODES) > "$$d/leaf.ck"; \
	    printf '(#39 (#81 (#76 (#79 [#2 666f726d2f6e6f6465732e636b]))) (#89 [#2 74] (#51 (#623 (#79 [#2 %s])))))' "$$(printf %s "$$d/leaf.ck" | ./ck text translation/hex-stdin.ck)" | $(NODES) > "$$d/reader.ck"; one1=$$(./ck run "$$d/counter.ck" "$$d/reader.ck"); \
	    is "$$(ls "$$I" | wc -l | tr -d ' ')" 1 'a start that read code through the Form reader'; [ "$$one1" != "$$(./ck run "$$d/counter.ck" "$$d/reader.ck")" ] || { echo "  two starts read one count of the clock in code the Form reader read: one was entered"; fail=1; }; \
	    printf '(#39 (#81 (#76 (#79 [#2 666f726d2f636f6d70696c652e616172636836342e636b]))) (#71 #4096 (#36 (#46 (#35 [#3]) [#4 05]))) (#100 ^8 #4096 (#100 (#35 [#3 01]) (#102 ^8) (#100 (#35 [#3 02]) (#66 ^13 [#4 01]) (#100 (#35 [#3 03]) (#447 (#70 #16 (#43 (#40 (#505 ^8 ^17 (#34 (#16 [#4] ^20 [#4 02] [#4 03] [#4 04] ^10)) #32 (#16) ^35 #32)))) ^31) (#100 (#35 [#3 04]) (#468 (#851 (#468 ^22 [#4 08])) ^42) (#100 (#35 [#3 05]) (#39 (#92 #883 #33) (#100 ^44 (#1772 ^37 ^31) (#39 (#92 #883 #32) ^44))) (#100 (#35 [#3 06]) (#66 ^44 ^31) (#100 (#35 [#3 07]) (#70 #16 (#43 (#40 (#70 #16 (#43 (#40 (#66 ^53 ^31) [#4 53e03bd500] [#4 100080d200] (#66 ^53 ^33)))) (#66 ^44 ^20) (#66 ^44 ^32) (#66 ^44 ^33)))) (#39 (#89 (#1892 ^37 ^31) (#70 #16 (#43 (#40 ^57)))) (#89 [#2 74] (#70 #16 (#43 (#40 (#128 ^8) (#4096 ^20)))))))))))))))' | $(NODES) > "$$d/cell.ck"; one1=$$(./ck run "$$d/counter.ck" "$$d/cell.ck"); \
	    is "$$(ls "$$I" | wc -l | tr -d ' ')" 1 'a start that held a cell a writer reads'; [ "$$one1" != "$$(./ck run "$$d/counter.ck" "$$d/cell.ck")" ] || { echo "  two starts read one count of the clock in code compile wrote from the row the start held in form.rowc: one was entered"; fail=1; }; \
	    printf '(#39 (#81 (#76 (#79 [#2 666f726d2f636f6d70696c652e616172636836342e636b]))) (#71 #4096 (#36 (#46 (#35 [#3]) [#4 05]))) (#71 #4097 (#36 (#89 (#1892 ^8 (#35 [#3 01])) (#40 (#39 (#42 (#44 (#35 [#3 04]))) (#70 #16 (#43 (#40 ^21)))) (#70 #16 (#43 (#40))))))) (#100 ^8 #4096 (#100 ^15 (#102 ^8) (#100 (#35 [#3 02]) (#66 ^15 [#4 01]) (#100 (#35 [#3 03]) (#447 (#70 #16 (#43 (#40 (#505 ^8 ^33 (#34 (#16 [#4] ^36 [#4 02] [#4 03] [#4 04] ^10)) #32 (#16) ^51 #32)))) ^47) (#100 ^21 (#468 (#851 (#468 ^38 [#4 08])) ^56) (#100 (#35 [#3 05]) (#34 (#16 (#16 [#4 b33340f900] [#4 53e03bd500] [#4 100080d200] [#4 5a0710aa00]) (#16 [#4 5a037fb200] [#4 ecffff17]) ^47 ^47)) (#39 (#4097 ^21 ^47 #32 #32 ^58) (#89 [#2 74] (#70 #16 (#43 (#40 (#128 ^8) (#4096 ^36)))))))))))))' | $(NODES) > "$$d/same.ck"; one1=$$(./ck run "$$d/counter.ck" "$$d/same.ck"); \
	    is "$$(ls "$$I" | wc -l | tr -d ' ')" 1 'a start that held a cell through a node the writer holds'; [ "$$one1" != "$$(./ck run "$$d/counter.ck" "$$d/same.ck")" ] || { echo "  two starts read one count of the clock in code compile wrote from a row held by the writer's own hold node in a recipe of the start: one was entered"; fail=1; }; \
	    printf '(#89 [#2 6d] (#51 (#81 (#76 (#79 [#2 666f726d2f737465702e6c6561662e616172636836342e636b]))) [#4 01]))' | $(NODES) > "$$d/made.ck"; printf '(#90 [#2 6d])' | $(NODES) > "$$d/m.ck"; \
	    is "$$(CK_IMAGES="$$d/made" ./ck run "$$d/m.ck" "$$d/made.ck")" 'node #0' 'a start that ran code a writer wrote'; made=$$(ls -i "$$d/made"/*/*.image 2>/dev/null); [ -n "$$made" ] || { echo "  a start that ran code a writer wrote was not saved"; fail=1; }; \
	    is "$$(CK_IMAGES="$$d/made" ./ck run "$$d/m.ck" "$$d/made.ck")" 'node #0' 'a start entered after code a writer wrote'; is "$$(ls -i "$$d/made"/*/*.image 2>/dev/null)" "$$made" 'the image of a start that ran code a writer wrote, entered'; fi; \
	  rm -f "$$one"; is "$$(./ck run "$$d/program.ck" "$$d/start.ck" "$$d/impure.ck" 2>&1)" 'node [#4 05]' 'a start whose last file read the clock'; \
	  is "$$(ls "$$I" | wc -l | tr -d ' ')" 1 'the part of a start before a file that read the clock'; cmp -s "$$one" "$$d/first" || { echo "  the part of a start at rest was not saved as that part alone is"; fail=1; }; \
	  saved=$$(ls -i "$$one"); is "$$(./ck run "$$d/program.ck" "$$d/start.ck" "$$d/impure.ck" 2>&1)" 'node [#4 05]' 'a start entered at its part at rest'; is "$$(ls -i "$$one")" "$$saved" 'the image of the part entered'; \
	  printf '(#71 #4096 (#36 [#4 06]))' | $(NODES) > "$$d/impure.ck"; is "$$(./ck run "$$d/program.ck" "$$d/start.ck" "$$d/impure.ck" 2>&1)" 'node [#4 06]' 'the rest of a start made pure'; \
	  is "$$(ls "$$I" | wc -l | tr -d ' ')" 2 'the whole start saved after its part was entered'; whole=$$(ls -i "$$I"); \
	  printf '(#71 #4096 (#36 [#4 07]))' | $(NODES) > "$$d/start.ck"; is "$$(./ck run "$$d/program.ck" "$$d/start.ck" "$$d/impure.ck" 2>&1)" 'node [#4 06]' 'the first file of a whole start changed'; \
	  is "$$(./ck run "$$d/program.ck" "$$d/start.ck" "$$d/impure.ck" 2>&1)" 'node [#4 06]' 'the whole start entered'; [ "$$(ls -i "$$I")" != "$$whole" ] || { echo "  a whole start saved from an entered part does not check that part's files"; fail=1; }; \
	  rm -f "$$I"/*.image; printf '(#89 [#2 76] (#45 (#39 (#115 #5 [#4 80f0fa02]) [#2 626967]) (#36 [#2 736d616c6c])))' | $(NODES) > "$$d/big.ck"; printf '(#90 [#2 76])' | $(NODES) > "$$d/v.ck"; \
	  is "$$(CK_MEMORY_BYTES=41943040 ./ck run "$$d/v.ck" "$$d/big.ck")" 'node [#2 736d616c6c]' 'a start that caught full at 40 MiB'; is "$$(ls "$$I" | wc -l | tr -d ' ')" 0 'a start that met the end of its allowance'; \
	  is "$$(CK_MEMORY_BYTES=62914560 ./ck run "$$d/v.ck" "$$d/big.ck")" "$$(CK_IMAGES= CK_MEMORY_BYTES=62914560 ./ck run "$$d/v.ck" "$$d/big.ck")" 'the same start at 60 MiB, as a cold start answers there'; is "$$(CK_MEMORY_BYTES=41943040 ./ck run "$$d/v.ck" "$$d/big.ck")" 'node [#2 736d616c6c]' 'its image offered at 40 MiB'; \
	  if [ "$$(uname -m)" = arm64 ]; then rm -f "$$I"/*.image; printf '(#89 [#2 64] (#45 (#51 [#52 fd7bbfa9ffffff97]) (#36 (#35 [#3]))))' | $(NODES) > "$$d/deep.ck"; printf '(#90 [#2 64])' | $(NODES) > "$$d/d.ck"; \
	    is "$$(./ck run "$$d/d.ck" "$$d/deep.ck")" 'node [#2 6372617368]' 'a start that caught code falling off the stack'; is "$$(ls "$$I" | wc -l | tr -d ' ')" 0 'a start that met the depth of its stack'; fi; \
	  rm -f "$$I"/*.image; cap=67108864; for k in 1 2 3; do printf '(#71 #4096 (#36 [#4 0%s]))' $$k | $(NODES) > "$$d/e$$k.ck"; CK_IMAGES_BYTES=$$cap ./ck run "$$d/program.ck" "$$d/e$$k.ck" > /dev/null; [ $$k != 1 ] || cap=$$(($$(cat "$$I"/*.image | wc -c) * 3 / 2)); done; \
	  last=$$(ls -t "$$I"/*.image | head -1); kept=$$(ls -i "$$last"); is "$$(cat "$$I"/*.image | wc -c | awk -v c=$$cap '{print ($$1 <= c)}')" 1 'a directory of images over its cap after a save'; \
	  is "$$(CK_IMAGES_BYTES=$$cap ./ck run "$$d/program.ck" "$$d/e3.ck")" 'node [#4 03]' 'the start whose image was saved last'; is "$$(ls -i "$$last")" "$$kept" 'the image saved last, kept and entered'; \
	  printf '(#71 #4096 (#36 [#4 06]))' | $(NODES) > "$$d/e6.ck"; for k in 1 2; do ./ck run "$$d/program.ck" "$$d/e$$k.ck" > /dev/null; eval "i$$k=\"\$$(ls -t \"\$$I\"/*.image | head -1)\""; done; touch -t 202001010000 "$$I"/*.image; touch -t 202001010001 "$$d/used"; \
	  is "$$(./ck run "$$d/program.ck" "$$d/e1.ck")" 'node [#4 01]' 'the start saved first, entered after both were saved'; is "$$(find "$$i1" -newer "$$d/used")" "$$i1" 'its image, its last use moved by the entry'; \
	  cat "$$i2" > /dev/null; CK_IMAGES_BYTES=$$(($$(cat "$$i1" "$$i2" | wc -c) + 16384)) ./ck run "$$d/program.ck" "$$d/e6.ck" > /dev/null; \
	  is "$$([ -e "$$i1" ] && echo kept)$$([ -e "$$i2" ] || echo ' gone')" 'kept gone' 'over its cap, the image entered last kept and the one used longest ago gone'; \
	  s="$$d/shared"; mkdir -p "$$s/sub.image"; dd if=/dev/zero of="$$s/Pharo.image" bs=16384 count=128 2>/dev/null; printf 'tiny!' > "$$s/tiny.image"; printf 'notes' > "$$s/notes.txt"; ln -s "$$s/notes.txt" "$$s/link.image"; \
	  mkdir -p "$$s/coherence-seed-images"; printf 'not an image' > "$$s/coherence-seed-images/0123456789abcdef0123456789abcdef.image"; ln -s "$$s/notes.txt" "$$s/coherence-seed-images/fedcba9876543210fedcba9876543210.image"; \
	  for k in 4 5; do printf '(#71 #4096 (#36 [#4 0%s]))' $$k | $(NODES) > "$$d/e$$k.ck"; CK_IMAGES="$$s" CK_IMAGES_BYTES=1 ./ck run "$$d/program.ck" "$$d/e$$k.ck" > /dev/null; done; \
	  for f in Pharo.image tiny.image notes.txt link.image sub.image coherence-seed-images/0123456789abcdef0123456789abcdef.image coherence-seed-images/fedcba9876543210fedcba9876543210.image; do [ -e "$$s/$$f" ] || [ -L "$$s/$$f" ] || { echo "  eviction removed $$f, which is not its image"; fail=1; }; done; \
	  [ "$$(cat "$$s/notes.txt")" = notes ] && [ "$$(ls "$$s/coherence-seed-images" | wc -l | tr -d ' ')" = 3 ] || { echo "  eviction under a shared folder: $$(ls "$$s/coherence-seed-images" | tr '\n' ' ')"; fail=1; }; \
	  mkdir -m 777 "$$d/open" "$$d/open/coherence-seed-images"; chmod 777 "$$d/open/coherence-seed-images"; is "$$(CK_IMAGES="$$d/open" ask)" "$$(CK_IMAGES= ask)" 'a folder others may write'; is "$$(ls "$$d/open/coherence-seed-images" | wc -l | tr -d ' ')" 0 'images kept in a folder others may write'; \
	  mkdir -m 777 "$$d/pub"; chmod 777 "$$d/pub"; is "$$(CK_IMAGES="$$d/pub" ask)" "$$(CK_IMAGES= ask)" 'a folder of images under one others may write'; is "$$(ls -A "$$d/pub" | wc -l | tr -d ' ')" 0 'images kept under a folder others may write'; \
	  shared=$$(ls -R /Library/Caches/coherence-seed 2>/dev/null | wc -l); is "$$(env -u CK_IMAGES HOME= ./ck run "$$d/program.ck" "$$d/start.ck")" "$$(CK_IMAGES= ask)" 'a start with no HOME'; is "$$(ls -R /Library/Caches/coherence-seed 2>/dev/null | wc -l)" "$$shared" 'images kept without a HOME'; \
	  printf '(#89 #103 (#34 (#89 [#2 61] [#4 01])))' | $(NODES) > "$$d/a.ck"; printf '(#89 #103 (#34 (#89 [#2 62] [#4 02])))' | $(NODES) > "$$d/b.ck"; printf '(#70 #16 (#43 (#40 (#90 [#2 61]) (#90 [#2 62]))))' | $(NODES) > "$$d/ab.ck"; \
	  is "$$(./ck run "$$d/ab.ck" "$$d/a.ck" "$$d/b.ck")" 'node (#16 [#4 01] [#4 02])' 'two files each leaving what runs after'; is "$$(./ck run "$$d/ab.ck" "$$d/a.ck" "$$d/b.ck")" 'node (#16 [#4 01] [#4 02])' 'the same start entered'; \
	  words() { printf %s "$$1" | ./ck text lens/to-nodes.ck lens/all.ck; }; words '(first (choice (seq (all (range 0 200000)) (fail)) yes))' > "$$d/give.ck"; words "(first (choice (fail) yes))" > "$$d/none.ck"; \
	  words '(seq (step (read (file "region/places.ck"))) (let p (fb.area-at) c (p + ((fb.children-area) * (fb.area-record))) k {a | (load (fb.head-area) ((p + (a * (fb.area-record))) + (fb.area-peak)) 8)} (tuple (load (fb.head-area) (p + (fb.area-peak)) 8) (load (fb.head-area) (c + (fb.area-peak)) 8) (call k (fb.by-content-area)) (call k (fb.trail-area)))))' > "$$d/peaks.ck"; \
	  for k in run entered; do is "$$(./ck run "$$d/peaks.ck" "$$d/give.ck")" "$$(./ck run "$$d/peaks.ck" "$$d/none.ck")" "the pages a start's nodes, children, working index and trail are charged for, $$k, after it gave back what it made"; done; \
	  rm -f "$$I"/*.image; for c in one two; do mkdir -p "$$d/$$c/region" "$$d/$$c/form" "$$d/$$c/ice"; cp ck "$$d/$$c/"; cp region/rest.ck region/save.ck region/index.ck region/places.ck "$$d/$$c/region/"; cp form/nodes.ck form/print.ck "$$d/$$c/form/"; cp ice/seed.ck "$$d/$$c/ice/"; \
	    cp "$$d/program.ck" "$$d/$$c/"; printf '(#71 #4096 (#36 [#4 01]))' | $(NODES) > "$$d/$$c/start.ck"; done; \
	  inside() { (cd "$$d/$$1" && ./ck run program.ck start.ck 2>&1); }; inodes() { ls -i "$$I" | awk '/\.image$$/ {print $$1, $$2}'; }; witnesses() { ls -i "$$I" | awk '/\.seen$$/ {print $$1, $$2}'; }; \
	  is "$$(inside one)" 'node [#4 01]' 'a start in one checkout'; first=$$(inodes); \
	  is "$$(inside two)" 'node [#4 01]' 'the same start in a second checkout'; is "$$(inodes)" "$$first" 'the image of the first checkout, entered by the second and not made again'; seen=$$(witnesses); is "$$(printf '%s\n' "$$seen" | grep -c '\.seen$$')" 1 'the witness the second checkout keeps of its files'; touch -t 202001010000 "$$I"/*; touch -t 202001010001 "$$d/then"; \
	  is "$$(inside two)" 'node [#4 01]' 'the second checkout, entered by its witness'; is "$$(witnesses)" "$$seen" 'the witness, kept as it was'; \
	  is "$$(find "$$I" -newer "$$d/then" \( -name '*.seen' -o -name "$${first#* }" \) | wc -l | tr -d ' ')" 2 'the image and the witness an entry used, their last use moved'; \
	  printf '(#71 #4096 (#36 [#4 02]))' | $(NODES) > "$$d/two/start.ck"; is "$$(inside two)" 'node [#4 02]' 'a start file of the second checkout changed, at its size'; \
	  is "$$(inodes | wc -l | tr -d ' ')" 2 'the images of two checkouts that differ'; is "$$(inodes | grep -cxF "$$first")" 1 'the image of the first checkout, kept'; second=$$(inodes | grep -vxF "$$first"); \
	  is "$$(inside one)" 'node [#4 01]' 'the first checkout after the second changed'; is "$$(inside two)" 'node [#4 02]' 'the second checkout entered again'; is "$$(inodes | sort)" "$$(printf '%s\n%s' "$$first" "$$second" | sort)" 'the two images, each entered'; \
	  printf '(#71 #4096 (#36 [#4 03]))' | $(NODES) > "$$d/one/start.ck"; is "$$(inside one)" 'node [#4 03]' 'a start file of the first checkout changed'; \
	  is "$$(inodes | grep -cxF "$$first")" 0 'the image a checkout made, once its own file no longer holds'; is "$$(inodes | grep -cxF "$$second")" 1 'the image of the other checkout, kept'; is "$$(inodes | wc -l | tr -d ' ')" 2 'the images after the first checkout changed'; \
	  printf '(#71 #4096 (#36 [#4 05]))' | $(NODES) > "$$d/two/start.ck"; printf '(#71 #4096 (#36 [#4 04]))' | $(NODES) > "$$d/one/start.ck"; is "$$(inside one)" 'node [#4 04]' 'the first checkout changed again, the second moved on'; \
	  is "$$(inodes | grep -cxF "$$second")" 0 'the image whose maker no longer holds it, replaced by a new one under its start name'; is "$$(inodes | wc -l | tr -d ' ')" 1 'the images after a replacement'; \
	  is "$$(inside two)" 'node [#4 05]' 'the second checkout at its new content'; \
	  b="$$d/boot"; B="$$d/booted"; mkdir -p "$$b/region" "$$b/form" "$$b/ice" "$$B"; cp ck "$$b/"; cp region/rest.ck region/save.ck region/index.ck region/places.ck "$$b/region/"; cp form/nodes.ck form/print.ck "$$b/form/"; cp ice/seed.ck "$$b/ice/"; \
	    v=6; for f in stage.aarch64 passes.aarch64 walk digest; do printf '(#71 #4096 (#36 [#4 0%s]))' $$v | $(NODES) > "$$b/form/$$f.ck"; v=$$((v + 1)); done; \
	  booted() { CK_IMAGES="$$B" env -u CK_NO_BOOT "$$b/ck" run "$$d/program.ck" 2>&1; }; kept() { ls -i "$$B/coherence-seed-images" | awk '/\.image$$/ {print $$1, $$2}'; }; \
	  is "$$(booted)" 'node [#4 09]' 'the bootstrap offered the stage with no image of it'; is "$$(kept | wc -l | tr -d ' ')" 1 'the start without the stage, saved alone'; \
	  is "$$(CK_IMAGES="$$B" "$$b/ck" run "$$d/program.ck" "$$b/form/stage.aarch64.ck" "$$b/form/passes.aarch64.ck")" 'node [#4 07]' 'the stage and its passes alone'; stage=$$(ls -t "$$B/coherence-seed-images"/*.image | head -1); \
	  is "$$(booted)" 'node [#4 09]' 'the bootstrap with an image of the stage'; is "$$(kept | wc -l | tr -d ' ')" 3 'the start through the stage, saved'; staged=$$(kept); whole=$$(ls -t "$$B/coherence-seed-images"/*.image | head -1); \
	  is "$$(booted)" 'node [#4 09]' 'the bootstrap through the stage again'; is "$$(kept)" "$$staged" 'the start through the stage, entered'; \
	  is "$$(LC_ALL=C grep -ac "$$(basename "$$stage")" "$$whole")" 1 'the start through the stage, saved over the image of the stage'; \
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
	  o="$$d/odd"; mkdir -p "$$o/form"; cp form/nodes.ck "$$o/form/doors.ck"; \
	  printf '(seq (step (read (file "form/doors.ck"))) (step (read (file "form/doors.ck"))) 7)' | ./ck text lens/to-nodes.ck lens/all.ck > "$$o/start.ck"; \
	  is "$$(CK_IMAGES= ./ck run "$$o/start.ck" 2>&1)" 'node [#4 07]' 'a start that read the file the seed vouches for, said nothing'; \
	  is "$$(cd "$$o" && CK_IMAGES= "$(CURDIR)/ck" run start.ck 2>&1 >/dev/null)" 'ck: form/doors.ck is not the file the seed vouches for: its rows run untrusted and slower until make header writes the seed for it' 'a start that read other bytes by the name of a file the seed vouches for, said once'; \
	  [ $$fail = 0 ] && echo "stale: every case answered as a cold start, and no image it must not enter was entered; a start that ran code one of our writers wrote from nodes was saved and entered, and one that ran code given as bytes, read through the Form reader, packed from bytes it holds or packed by a writer's row after the start bound a name that row calls or held a cell that row reads, also through a node of the writer's own in a recipe of the start, was not; a start saved at another allowance saved the same pages, and the executable built for x86-64, where it runs, answered the same cold start and content-identity vectors; a start entered the image of its part at rest and ran the rest; a directory over its cap after a save was under it, the image just saved kept, and nothing not its own touched; a second checkout at the same content entered the first one's image, a file changed in one made that one's image apart while the other's was kept, and a checkout's own image went once its file no longer held; an entry moved the last use of the image and the witness it used, eviction took the image used longest ago, and a new image under a start name replaced the one whose maker no longer held it; a change of the saver alone set apart the images it wrote; the bootstrap's start went without the stage and its passes until an image of them was kept, then through them, saved as the pages that differ from the stage's image and entered through it, which eviction kept while that image needed it, and started again when it was gone; a start that gave back what it made was charged, run and entered, as one that made nothing; and an entered start named the files it stands on among what it read (CK_READS); a start that read 80 files was saved and entered; a cell a writer's recipe wrote, called by a start no writer took, is marked; a start that read other bytes by the name of a file the seed vouches for said so once on stderr, naming the file, and one that read the file it vouches for said nothing; while the stage, the passes and the seed's entry points stay their writers' own"; \
	  [ $$fail = 0 ]
	$(call area_whole,1074790401,1610612736)

# A file past the 4 GiB the store's leaf bytes reserved until layout version 49, read whole in a process alone: deep, for the
# 4 GiB it takes for about 20 s of a core. Then the store a program begins with when its start was due and compiled in that
# run, against the one it begins with entered: a start of its own (a note lowers the heat that leans a recipe, so what is
# compiled is code no image holds), a ledger of its own, a run that walks the lens enough to make the start due. Deep for the
# 9 s of a core its fresh ledger and compiling take.
store-past-reservation: ck fb
	$(call area_whole,4296015873,5368709120)
	@case "$$(uname -m)" in arm64|aarch64) ;; *) echo "store begun: the walked rule is code for AArch64, and this host is another: not run"; exit 0;; esac; \
	  set -eu; d=$$(mktemp -d); trap 'rm -rf "$$d"' EXIT; mkdir -m 700 "$$d/d"; words() { printf %s "$$1" | ./ck text lens/to-nodes.ck lens/all.ck; }; \
	  words "(seq (note \"walked.lean-heat\" 1) (note \"store-begun.folder\" \"$$d\"))" > "$$d/lean.ck"; \
	  words '(seq (step (read (file "region/all.ck"))) (count (all (let k (range 0 30000) (lens.show (tuple k "a" (tuple k k)))))))' > "$$d/heat.ck"; \
	  words '(seq (step (read (file "region/all.ck"))) (let sz {name | (fb.get "area" "n" (fb.area (fb.named (fb.areas) name)))} mem ((fb.area (count (fb.areas))) + (fb.size "doors")) (tuple ((fb.get "member" "chosen" mem) = 1) (all (call sz (choice "nodes" "leaf-bytes" "children" "by-content" "by-id" "bindings" "cells" "ids"))))))' > "$$d/begun.ck"; \
	  r() { CK_DIGESTS="$$d/d" ./ck run "$$1" "$$d/lean.ck" 2>&1; }; r "$$d/begun.ck" > /dev/null; r "$$d/begun.ck" > /dev/null; \
	  entered=$$(r "$$d/begun.ck"); r "$$d/heat.ck" > /dev/null; due=$$(r "$$d/begun.ck"); \
	  case "$$entered/$$due" in 'node (#16 #32 '*'/node (#16 #33 '*) ;; *) echo "store begun: the entered run chose, or the due one did not ($$entered; $$due)"; exit 1;; esac; \
	  [ "$${due#node (#16 #33 }" = "$${entered#node (#16 #32 }" ] || { echo "store begun: a start that was due and compiled code no image holds left its program another store than an entered start's (entered $$entered; due $$due)"; exit 1; }; \
	  echo "store begun: a start that was due, chose and compiled code no image can hold was put back as it was before the choice, and its program began with the nodes, leaf bytes, children, working indexes, bindings, cells and ids an entered start's program begins with"

check-native: ck fb
	@set -eu; $(SAID) work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; host=$$(uname -s); \
	  case "$$host/$$(uname -m)" in Darwin/*) cpus="arm64 x86_64";; Linux/aarch64|Linux/x86_64) cpus=$$(uname -m);; *) exit 0;; esac; \
	  export CK_NO_BOOT=1 CK_IMAGES=; \
	  printf '(seq (note "cpu only" yes) (note "dir" "%s/"))' "$$work" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/matrix-dir"; \
	  printf '(#71 #4096 (#36 [#4 01]))' | $(NODES) > "$$work/start.ck"; printf '(#4096)' | $(NODES) > "$$work/program.ck"; \
	  for cpu in $$cpus; do runner=./ck; if [ "$$host" = Darwin ]; then \
	    if ! arch -$$cpu /usr/bin/true 2>/dev/null; then echo "native: $$cpu unavailable"; continue; fi; $(darwin_test_runner); fi; \
	    expect() { wanted=$$1; shift; got=$$("$$runner" run "$$@" </dev/null); [ "$$got" = "$$wanted" ] || { echo "native: $$cpu $$1 returned $$got"; exit 1; }; }; \
	    expect 'node #33' ground/async.ck; expect 'node #33' ground/wait-protocol.ck; if [ "$$host" = Darwin ]; then expect 'node #33' ground/wait-events.ck; fi; \
	    expect 'node [#4 01]' "$$work/program.ck" "$$work/start.ck"; \
	    expect 'node #33' ground/matvec-pair.ck "$$work/matrix-dir"; expect 'node #33' ground/compiled-eval.ck; \
	    expect 'node #33' ground/profile-clock.ck; expect 'node (#16)' ground/vectors.ck; \
	    expect 'node (#16 [#14 000000000000f8bf] [#1 34322f312e352f6f6b] #33)' ground/host-parameters.ck; \
	    if [ "$$runner" != ./ck ]; then r86=/ck.remake.$$cpu.$$$$; sb=268435456; \
	      alone=$$(CK_SHARE_BYTES=$$sb CK_SHARE=$$r86 "$$runner" run ground/remake.ck 2>&1) || true; ./fb drop $$r86 2>/dev/null || :; \
	      mkfifo "$$work/held.$$cpu"; CK_SHARE_BYTES=$$sb CK_SHARE=$$r86.j ./ck run /dev/stdin $(MEMBER) < "$$work/held.$$cpu" > /dev/null 2>&1 & h86=$$!; exec 7> "$$work/held.$$cpu"; $(call joined,$$r86.j); \
	      beside=$$(CK_SHARE_BYTES=$$sb CK_SHARE=$$r86.j "$$runner" run ground/remake.ck 2>&1) || true; printf '(#33)' | $(NODES) >&7; exec 7>&-; wait $$h86 || true; ./fb drop $$r86.j 2>/dev/null || :; \
	      for got in "$$alone" "$$beside"; do case "$$got" in 'node (#16 (#16) '*) ;; *) echo "native: $$cpu remake: a start made again differs: $$got"; exit 1;; esac; done; \
	      mkfifo "$$work/lane.$$cpu"; printf '(tuple "lane read" 134 (tuple 1 2 3))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/lane-joiner.ck"; \
	      CK_SHARE_BYTES=$$sb CK_SHARE=$$r86.l "$$runner" run /dev/stdin $(MEMBER) < "$$work/lane.$$cpu" > "$$work/lane-read.$$cpu" 2>&1 & l86=$$!; exec 7> "$$work/lane.$$cpu"; $(call joined,$$r86.l); \
	      CK_SHARE_BYTES=$$sb CK_SHARE=$$r86.l "$$runner" run "$$work/lane-joiner.ck" $(MEMBER) > /dev/null 2>&1 || true; cat ground/lane-read.ck >&7; exec 7>&-; wait $$l86 || true; ./fb drop $$r86.l 2>/dev/null || :; \
	      [ "$$(cat "$$work/lane-read.$$cpu")" = 'node (#16)' ] || { echo "native: $$cpu code x64.floor writes reads the nodes a later member settled otherwise than the walker: $$(cat "$$work/lane-read.$$cpu")"; exit 1; }; fi; \
	    echo "native: $$cpu matrix, compiled evaluation, clocks, content IDs and typed host calls agree, a start is made again in a lane by this processor's remake leaf, alone and beside the host's maker, and on x86_64 code x64.floor writes reads the nodes a later member settled as the walker does"; done
	@case "$$(uname -m)" in arm64|aarch64) ;; *) echo "walked ledger: ice/ledger.ck is code for AArch64, and this host is another: not run"; exit 0;; esac; set -eu; $(SAID) d=$$(mktemp -d); trap 'rm -rf "$$d"' EXIT; \
	  mkdir "$$d/one" "$$d/four"; note() { printf '(seq (note "walked.folder" "%s/%s") %s)' "$$d" "$$1" "$$2" | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/$$3"; }; note one 0 cases; note four '(note "walked.rounds" 2000)' rounds; note four '(note "walked.total" 8000)' total; \
	  cases=$$(./ck run ground/walked-ledger.ck "$$d/cases" 2>&1); [ "$$cases" = 'node (#16 (#16) #33 #33 #33 #33 #33)' ] || { echo "walked ledger: the leaf of ice/ledger.ck and its reference differ, or a planted wrong reference agrees ($$cases)"; exit 1; }; \
	  choice=$$(./ck run ground/walked-choice.ck 2>&1); [ "$$choice" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33)' ] || { echo "walked ledger: the choice of form/walked.ck did not answer a planted ledger with the recipes this process holds without code, or compiled a group that its steps walked since it was last compiled do not pay for ($$choice)"; exit 1; }; \
	  pids=; for n in 1 2 3 4; do ./ck run ground/walked-ledger.ck "$$d/rounds" > "$$d/ran.$$n" 2>&1 & pids="$$pids $$!"; done; for p in $$pids; do wait "$$p"; done; \
	  for n in 1 2 3 4; do [ "$$(cat "$$d/ran.$$n")" = 'node [#4 d007]' ] || { echo "walked ledger: a process of the four did not write its 2,000 rounds ($$(cat "$$d/ran.$$n"))"; exit 1; }; done; \
	  whole=$$(./ck run ground/walked-ledger.ck "$$d/total" 2>&1); [ "$$whole" = 'node #33' ] || { echo "walked ledger: four processes writing at once left a file that is not their 8,000 steps in one row ($$whole)"; exit 1; }; \
	  echo "walked ledger: the leaf of ice/ledger.ck, as shipped and called with the block the bootstrap gives it, left the file and the answer a reference walked in Form expects, byte for byte, over a new file, a short one and one of another magic, a start due at its bound and one step under it, a claim, a cost of saving and one of compiling kept by the start that measured it, a full ledger giving up its coolest rows, steps that wrap, the rows a choice is made from and the marks it leaves, with the steps a row given code had walked by then and its share of the choice's steps, given at an address that is not a multiple of eight; each of five planted wrong references differs, one of them the cost every start once shared and one a ledger that keeps no cost of compiling; the choice, called with a planted ledger, found the one recipe this process holds without code among rows of a changed recipe, an entry not bound, one bound to a leaf, bytes that are no node and a recipe that has code, took none when the rule's cost was above its heat, and said of the one it took what its binding then had; of three groups compiled once before, it took again the one whose steps walked since paid what compiling it was seen to cost and the one with no cost seen, left the one they did not pay for, and differs from a planted rule that always compiles; four processes writing 2,000 rounds each at once left their 8,000 steps in one row"
	@case "$$(uname -m)" in arm64|aarch64) ;; *) echo "born in the print: the leaf born after the print is ice/ledger.ck's, code for AArch64, and this host is another: not run"; exit 0;; esac; set -eu; $(SAID) d=$$(mktemp -d); trap 'rm -rf "$$d"' EXIT; \
	  printf '(bind #4097 {n | (if (0 < n) (call (self) (n - 1)) 0)})' | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/start.ck"; \
	  printf '(seq (#4097 2000) (count (id "%s" file)))' "$$d/fresh" | ./ck text lens/to-nodes.ck lens/all.ck > "$$d/program.ck"; \
	  mkdir -m 700 "$$d/digests" "$$d/images"; export CK_DIGESTS="$$d/digests" CK_IMAGES="$$d/images"; unset CK_NO_BOOT CK_SHARE; \
	  for k in 1 2 3; do echo "$$k" > "$$d/fresh"; got=$$(./ck run "$$d/program.ck" "$$d/start.ck" 2>&1) && [ "$$got" = 'node [#4 20]' ] || { echo "born in the print: run $$k of one start in one folder of images did not end with its answer alone: $$got"; exit 1; }; done; \
	  [ -s "$$d/digests-code/walked" ] || { echo "born in the print: no run wrote the ledger of what it walked, so no leaf was born after a print"; exit 1; }; \
	  echo "born in the print: a start of one recipe was run three times in one folder of images by a program that walks the recipe 2,000 steps and asks the digest of a file not seen before; the second run enters the image, first bears the digest's leaf inside the answer's print, bears the ledger's leaf after it and calls the digest again while it trims the kept digests, and each run ended with its answer"
	@set -eu; $(SAID) work=$$(mktemp -d); name=/ck.remake.$$$$; trap 'for n in '$$name' '$$name'.j '$$name'.c; do ./fb drop $$n 2>/dev/null || true; done; rm -rf "$$work"' EXIT; \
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
	@set -e; $(SAID) if ./ck text ground/paths.ck ground/for-host.ck | grep -Fxq ground/host-refused.ck; then \
	    work=$$(mktemp -d); name=/ck.channel.$$$$; over() { ./fb drop $$name 2> /dev/null || :; rm -rf "$$work"; }; \
	    as="env CK_SHARE=$$name CK_SHARE_BYTES=67108864 CK_MEMORY_BYTES=268435456 ./ck run ground/member-channel.ck"; \
	    words() { printf %s "$${1#* }" | ./ck text lens/show-canonical.ck lens/all.ck; }; \
	    for role in receiver victim poster leaver sender; do printf '(seq (note "role" "%s") (note "left" "%s"))' $$role "$$work/left" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/$$role"; done; mkfifo "$$work/left"; \
	    $$as "$$work/receiver" $(MEMBER) > "$$work/heard" 2>&1 & receiver=$$!; $(call joined,$$name); $$as "$$work/victim" $(MEMBER) > /dev/null 2>&1 & victim=$$!; \
	    n=0; until $(call shown,$$name) 2> /dev/null | grep -q " pid $$victim " || [ $$n -gt 400 ]; do n=$$((n+1)); sleep 0.025; done; \
	    for k in 1 2 3; do $$as "$$work/poster" $(MEMBER) > "$$work/posted.$$k" 2>&1 & eval "q$$k=$$!"; done; \
	    $$as "$$work/sender" $(MEMBER) > "$$work/sent" 2>&1 & sender=$$!; n=0; until $(call shown,$$name) 2> /dev/null | grep -q " pid $$sender " || [ $$n -gt 400 ]; do n=$$((n+1)); sleep 0.025; done; \
	    left=$$($$as "$$work/leaver" $(MEMBER) 2>&1) || :; { printf left > "$$work/left"; } & told=$$!; wait $$sender || :; kill $$told 2> /dev/null || :; sent=$$(cat "$$work/sent"); kill -9 $$victim 2> /dev/null || :; wait $$victim 2> /dev/null || :; \
	    wait $$q1 || :; wait $$q2 || :; wait $$q3 || :; wait $$receiver || :; heard=$$(cat "$$work/heard"); posted=$$(cat "$$work/posted.1" "$$work/posted.2" "$$work/posted.3"); stands=no; ! $(call shown,$$name) > /dev/null 2>&1 || stands=yes; over; \
	    [ "$$(printf '%s\n' "$$posted" | grep -c '^node (#16 (#16) ')" = 3 ] || { echo "channel: the three senders to one inbox found: $$posted"; exit 1; }; \
	    case "$$left" in "nothing "*) ;; *) echo "channel: a member that received from its empty inbox answered: $$left"; exit 1;; esac; \
	    case "$$sent" in 'node (#16 (#16) '*) ;; *) echo "channel: the sender found: $$(words "$$sent")"; exit 1;; esac; \
	    case "$$heard" in 'node (#16 (#16) '*) ;; *) echo "channel: the receiver found: $$(words "$$heard")"; exit 1;; esac; \
	    [ $$stands = no ] || { echo "channel: the substrate outlived its members"; exit 1; }; \
	    echo "channel: one member sent handles to another process, which was served them between the steps of a recursion it walked and read each node where its sender made it: every case made again from its parts answered the handle that was sent, a node of the receiver's own lane came back to it, and a recipe that was carried was called; a letter that waited while a choice was open was served when it closed, and receiving a wide node took the steps a small one takes; three members put a letter each before the receiver looked, none was told full, each was answered at the lane the channel named and woken by the bell it slept on; a member killed while a letter waited for it had the letter taken back; a second letter while a post waits, an empty inbox, a member that left, one the host killed, a lane nobody claimed, a handle not settled and one the receiver may not see were each refused with their note or their fault"; fi; \
	  hclgap=$$(./ck run ground/host-call-leaf-gap.ck 2>&1); \
	  [ "$$hclgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "host-call-leaf gap: $$hclgap"; exit 1; }; \
	  echo "host-call-leaf gap: host/call-leaf.ck owns FLOOR host.call-as-leaf not-yet (host.call itself, a text that arrives as a value, float slots, door-in-search); a varying slot is no part of it any more; emit refuse-not-yet; host-call-leaf-gap-held"; \
	  roomi=$$(mktemp -d); room1=$$(./ck run ground/door-room.ck 2>&1); room2=$$(CK_IMAGES="$$roomi" ./ck run ground/door-room.ck 2>&1); rm -rf "$$roomi"; \
	  case "$$room1" in 'node (#16 #33 #33 #33 #33 #33 #33 [#1 '*) ;; *) echo "door room: $$room1"; exit 1;; esac; \
	  [ "$$room1" = "$$room2" ] || { echo "door room: two processes opened the same doors, one from the start in use and one from a folder of no images, and made other nodes: $$room1 against $$room2"; exit 1; }; \
	  echo "door room: opening the host's doors makes nodes, none of them an address: the symbol door is called through its row of the head, the cells and the berth are noted as places; a note of the symbol word and an address resolved through the row are seen as addresses; two processes that open the same doors make the same nodes, one entering the start in use and one starting from no images"; \
	  srgap=$$(./ck run ground/second-reader-gap.ck 2>&1); \
	  [ "$$srgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "second-reader gap: $$srgap"; exit 1; }; \
	  echo "second-reader gap: form/second-reader.ck owns FLOOR second-reader/second-hand not-yet (6.1.30 encoding-reader/form-id-slow); emit refuse-not-yet; second-reader-gap-held"; \
	  nidgap=$$(./ck run ground/node-id-gap.ck 2>&1); \
	  [ "$$nidgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "node-id gap: $$nidgap"; exit 1; }; \
	  echo "node-id gap: form/node-id.ck owns FLOOR node-id not-yet (6.1.31 sha-256-unasked/digest-or-coordinate); emit refuse-not-yet; node-id-gap-held"; \
	  hagap=$$(./ck run ground/host-accounting-gap.ck 2>&1); \
	  [ "$$hagap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "host-accounting gap: $$hagap"; exit 1; }; \
	  echo "host-accounting gap: host/accounting.ck owns FLOOR host-accounting not-yet (independent-headroom/foreign-host-alloc/observer-four-bytes); emit refuse-not-yet; host-accounting-gap-held"; \
	  case "$$(uname -m)" in arm64|aarch64) deep=$$(sh -c 'ulimit -s 8192 2>/dev/null; exec ./ck run ground/deep-recursion.ck' 2>&1); \
	  [ "$$deep" = 'node (#16 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "deep recursion, started from a shell whose stack is 8 MiB: $$deep"; exit 1; }; \
	  echo "deep recursion: started from a shell whose stack is 8 MiB, forty recursions 25,000 deep have their binding looked at under the continuation within a quarter of the steps it counted, one 500,000 deep answers its depth, and one 150,000 deep answers its depth, asked again after it was given to the compiler, as the walker answered";; \
	  *) echo "deep recursion: its machine code is AArch64's, and this host is another: not run";; esac; \
	  mohgap=$$(./ck run ground/more-of-host-gap.ck 2>&1); \
	  [ "$$mohgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "more-of-host gap: $$mohgap"; exit 1; }; \
	  echo "more-of-host gap: host/more.ck owns FLOOR more-of-the-host not-yet (aapcs64-only/multi-word-struct/sockets-procs-signals); emit refuse-not-yet; more-of-host-gap-held"; \
	  moogap=$$(./ck run ground/more-of-objects-gap.ck 2>&1); \
	  [ "$$moogap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "more-of-objects gap: $$moogap"; exit 1; }; \
	  echo "more-of-objects gap: form/more-objects.ck owns FLOOR more-of-objects not-yet (attributes-not-built/activation-no-reference); emit refuse-not-yet; more-of-objects-gap-held"; \
	  case "$$(uname -m)" in arm64|aarch64) rpath=$$(./ck run ground/running-path.ck 2>&1); \
	    [ "$$rpath" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	    || { echo "running path: $$rpath"; exit 1; }; \
	    echo "running path: a mark beneath a function that hands its answers on is put back between the answers as the walker does: three sets of cases (values that hold before, between and after their answers, generators that call themselves and computed values, static generators) under gathering, first, failing and holding consumers answered as walked with what they held, also under a choice of the walker, and the consumers ran as code";; esac; \
	  hlensgap=$$(./ck run ground/home-lens-gap.ck 2>&1); \
	  [ "$$hlensgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "home-lens gap: $$hlensgap"; exit 1; }; \
	  echo "home-lens gap: form/home-lens.ck owns FLOOR home-lens not-yet (brackets-between-two/no-character-patterns/no-precedence/home-lens-syntax-open); emit refuse-not-yet; home-lens-gap-held"; \
	  feverygap=$$(./ck run ground/form-everywhere-gap.ck 2>&1); \
	  [ "$$feverygap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "form-everywhere gap: $$feverygap"; exit 1; }; \
	  echo "form-everywhere gap: form/everywhere.ck owns FLOOR form-everywhere not-yet (bootstrap-still-c/recorder-graph-checker-c/makefile-drives-checks/graph-docs-axioms-text); emit refuse-not-yet; form-everywhere-gap-held"; \
	  case "$$(uname -m)" in arm64|aarch64) ndoor=$$(./ck run ground/node-door.ck 2>&1); \
	    [ "$$ndoor" = 'node (#16 #33 #33 #33 #33 #33 #33)' ] \
	    || { echo "node door: $$ndoor"; exit 1; }; \
	    echo "node door: four flows answered alike with the C's make, with store.make held in the cell of node, with the C again, and with a maker that asks the bootstrap to store into the working index before its last act (declined, nothing made by the asking), one of them swapping in the middle; a planted maker that skips the working index seen";; esac; \
	  nstoregap=$$(./ck run ground/neutral-store-gap.ck 2>&1); \
	  [ "$$nstoregap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "neutral-store gap: $$nstoregap"; exit 1; }; \
	  echo "neutral-store gap: form/neutral-store.ck owns FLOOR neutral-store not-yet (bare-number-part-reads/hand-numbered-lexicon/lowered-core-storage/emitter-lens-reader-programs); emit refuse-not-yet; neutral-store-gap-held"; \
	  vregs=$$(./ck run ground/vector-regs.ck 2>&1); \
	  case "$$vregs" in 'node (#16 (#16) #33 #33 #33 #33 '*) echo "vector registers: f32.dot as emit.floor compiles it, its sum held in a saved vector register, answers as the walker and as the leaf written by hand over rows of 0, 1, 2, 5 and 9 columns; the sum over rows, held across the call, and eleven values alive at once, some in slots and some read as integers, answer as the walker; a callee that does not put the saved registers back is seen";; \
	    'node [#2 6e6f742d61617263683634]') echo "vector registers: the class is written for AArch64, and this host is another: not run";; \
	    *) echo "vector registers: the cases that differ, then a saved vector register in the code, a value kept in a slot, a planted callee that is a change, and that it is seen: $$vregs"; exit 1;; esac; \
	  cname=$$(CK_NO_BOOT=1 CK_IMAGES= ./ck run ground/content-name.ck 2>&1); \
	  [ "$$cname" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] || { echo "content name: $$cname"; exit 1; }; \
	  named=$$(mktemp -d); CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/content-store.ck > "$$named/store"; \
	  cindex=$$(CK_NO_BOOT=1 CK_IMAGES= ./ck run ground/content-found.ck < "$$named/store" 2>&1); \
	  ccode=$$(CK_NO_BOOT=1 CK_IMAGES= ./ck run ground/content-found.ck form/compile.aarch64.ck < "$$named/store" 2>&1); rm -rf "$$named"; \
	  [ "$$cindex" = 'node (#16 (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33) #32)' ] \
	  || { echo "content index, its definitions found by their content: $$cindex"; exit 1; }; \
	  [ "$$ccode" = 'node (#16 (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33) #33)' ] \
	  || { echo "content index, its definitions found by their content and index.find compiled: $$ccode"; exit 1; }; \
	  echo "content name: a definition's identity is the id of its recipe with what it calls named by their identities and a group that calls itself named whatever its order (form/content-name.ck); the content index's definitions, stored by identity, are found by it in a fresh process and answer as read from their files, walked and with index.find compiled"; \
	  ci=$$(mktemp -d); mkdir -m 700 "$$ci/d" "$$ci/i"; \
	  for k in 1 2 3; do cisaved=$$(CK_NO_BOOT=1 CK_DIGESTS="$$ci/d" CK_IMAGES="$$ci/i" ./ck run ground/index-start.ck region/places.ck region/index.ck 2>&1); done; rm -rf "$$ci"; \
	  [ "$$cisaved" = 'node (#16 [#4 02] [#4])' ] || { echo "content index: a whole start under the saver's refusal was not saved and entered: $$cisaved"; exit 1; }; \
	  echo "content index: region/index.ck finds every node of a run by its content as the bootstrap does, enters one, plants a wrong entry and names it; the bootstrap's make finds what Form entered; the saver refuses a start whose bindings' entries are not found as themselves, and a whole one is still saved and entered"; \
	  hchoosergap=$$(./ck run ground/hot-chooser-gap.ck 2>&1); \
	  [ "$$hchoosergap" = 'node (#16 (#16) #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "hot-chooser: $$hchoosergap"; exit 1; }; \
	  echo "hot-chooser: the chooser's decision (form/hot-chooser.ck) answers what its reference answers below, at and above three heats for each form bound and asked, none differing; it still owns FLOOR's not-yet for the slot a leaf can write (node-constant-slot-missing), where its emit refuses; the deopt maps run in lean-swap"; \
	  sbi=$$(mktemp -d); $(call begun,"$$sbi"); sbound=$$(CK_IMAGES="$$sbi" CK_MEMORY_BYTES=67108864 ./ck run ground/store-bounded.ck 2>&1) || :; rm -rf "$$sbi"; \
	  [ "$$sbound" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "store bounded: $$sbound"; exit 1; }; \
	  echo "store bounded: with 64 MiB a loop with no choice open counted 1,500,000 rounds and answered what the rule of its short count gives, the nodes in use within twice what stood before it; a loop of 150,000 rounds under each of three alternatives of an all kept the nodes within twice what stood when the alternative began, and what it bound before; a cell written under a choice and then failed had its earlier value back; a binding, the frames of a deep recursion, a cell and a note found again by their keys' content, a handle kept as a number, an id and a recovered fault held what they held through it"; \
	  wstartgap=$$(./ck run ground/warm-start-gap.ck 2>&1); \
	  [ "$$wstartgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "warm-start gap: $$wstartgap"; exit 1; }; \
	  echo "warm-start gap: form/warm-start.ck owns FLOOR more-of-the-warm-start not-yet (linux-no-build-id/metal-opening-not-saved/code-start-always-cold/rest-not-component); emit refuse-not-yet; warm-start-gap-held"; \
	  rnumsgap=$$(./ck run ground/rest-nums-gap.ck 2>&1); \
	  [ "$$rnumsgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "rest-nums gap: $$rnumsgap"; exit 1; }; \
	  echo "rest-nums gap: form/rest-nums.ck owns FLOOR rest-of-the-NUMS-engine not-yet (whole-package-bml/full-go-grammar/float-gpu-reductions/control-recipes-open); emit refuse-not-yet; rest-nums-gap-held"; \
	  growsgap=$$(./ck run ground/gone-rows-gap.ck 2>&1); \
	  [ "$$growsgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "gone-rows gap: $$growsgap"; exit 1; }; \
	  echo "gone-rows gap: form/gone-rows.ck owns FLOOR rows-of-processes-that-are-gone not-yet (non-aarch64-no-row/no-tally-tree/group-key-shared/report-at-end-only); emit refuse-not-yet; gone-rows-gap-held"; \
	  cshortgap=$$(./ck run ground/chooser-short-gap.ck 2>&1); \
	  [ "$$cshortgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "chooser-short gap: $$cshortgap"; exit 1; }; \
	  echo "chooser-short gap: form/chooser-short.ck owns FLOOR cpu-gpu-chooser-what-is-short not-yet (held-gpu-unmeasured/idle-no-gpu-claim/worker-loop-unkept/fail-release-inside); emit refuse-not-yet; chooser-short-gap-held"; \
	  sasksgap=$$(./ck run ground/stage-asks-gap.ck 2>&1); \
	  [ "$$sasksgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "stage-asks gap: $$sasksgap"; exit 1; }; \
	  echo "stage-asks gap: form/stage-asks.ck owns FLOOR stage-own-code-reads-inline not-done (stage-arith-asks/stage-outcome-asks/stage-entry-checks/stage-chooser); emit refuse-not-yet; stage-asks-gap-held"; \
	  mlayergap=$$(./ck run ground/middle-layer-gap.ck 2>&1); \
	  [ "$$mlayergap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "middle-layer gap: $$mlayergap"; exit 1; }; \
	  echo "middle-layer gap: form/middle-layer.ck owns FLOOR middle-layer-read-back not-yet (middle-residual-unread/worker-no-new-text/multi-pos-turn-missing/stance-unconfirmed); emit refuse-not-yet; middle-layer-gap-held"; \
	  tconfgap=$$(./ck run ground/tone-confirm-gap.ck 2>&1); \
	  [ "$$tconfgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "tone-confirm gap: $$tconfgap"; exit 1; }; \
	  echo "tone-confirm gap: form/tone-confirm.ck owns FLOOR tone-reading-anyone-has-confirmed not-yet (corpus-unmarked/spectra-one-session/second-reword-unread/prefer-unconfirmed); emit refuse-not-yet; tone-confirm-gap-held"; \
	  cendgap=$$(./ck run ground/check-ends-gap.ck 2>&1); \
	  [ "$$cendgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "check-ends gap: $$cendgap"; exit 1; }; \
	  echo "check-ends gap: form/check-ends.ck owns FLOOR check-ends-what-it-starts leftover not-yet (trap-lost-on-guard-kill/leftover-ck-scratch/region-ck-run-deferred/kill-skips-exit-trap); emit refuse-not-yet; check-ends-gap-held"; \
	  cleafgap=$$(./ck run ground/code-leaves-gap.ck 2>&1); \
	  [ "$$cleafgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "code-leaves gap: $$cleafgap"; exit 1; }; \
	  echo "code-leaves gap: form/code-leaves.ck owns FLOOR Form-apply leftover not-yet (code-leaf-declines-to-c/exec-only-post-publish-missing/birth-patches-in-c/published-rewrite-poisons); emit refuse-not-yet; code-leaves-gap-held"; \
	  ereadygap=$$(./ck run ground/eval-ready-gap.ck 2>&1); \
	  [ "$$ereadygap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "eval-ready gap: $$ereadygap"; exit 1; }; \
	  echo "eval-ready gap: form/eval-ready.ck owns FLOOR what-stands-before compiled-eval not-yet (seed-rebuild-budget-open/records-lists-not-compiled/host-ops-not-in-package/six-ops-not-runtime-calls); emit refuse-not-yet; eval-ready-gap-held"; \
	  ropengap=$$(./ck run ground/runtime-open-gap.ck 2>&1); \
	  [ "$$ropengap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "runtime-open gap: $$ropengap"; exit 1; }; \
	  echo "runtime-open gap: form/runtime-open.ck owns FLOOR independent-runtimes leftover not-yet (nothing-fn-missing/nested-nothing-not-offer/eight-packages-no-ref/not-compared-shapes); emit refuse-not-yet; runtime-open-gap-held"; \
	  roomsgap=$$(./ck run ground/rooms-open-gap.ck 2>&1); \
	  [ "$$roomsgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "rooms-open gap: $$roomsgap"; exit 1; }; \
	  echo "rooms-open gap: form/rooms-open.ck owns FLOOR what-next-builder-takes-up not-yet (search-rows-not-built/arity-over-six/multi-span-area-access/form-fell-unmeasured); emit refuse-not-yet; rooms-open-gap-held"; \
	  lrestgap=$$(./ck run ground/lean-rest-gap.ck 2>&1); \
	  [ "$$lrestgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "lean-rest gap: $$lrestgap"; exit 1; }; \
	  echo "lean-rest gap: form/lean-rest.ck owns FLOOR lean inliner/fold/prologue not-yet (inliner-not-built/const-fold-not-built/slimmer-prologue-missing/lean-no-store); emit refuse-not-yet; lean-rest-gap-held"; \
	  frulegap=$$(./ck run ground/folder-rule-gap.ck 2>&1); \
	  [ "$$frulegap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "folder-rule gap: $$frulegap"; exit 1; }; \
	  echo "folder-rule gap: form/folder-rule.ck owns FLOOR folder-level rule leftover not-yet (folder-rule-not-built/walked-choose-hunk-out/row-per-folder-unread/four-programs-ungreen); emit refuse-not-yet; folder-rule-gap-held"; \
	  hleafgap=$$(./ck run ground/held-leaves-gap.ck 2>&1); \
	  [ "$$hleafgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "held-leaves gap: $$hleafgap"; exit 1; }; \
	  echo "held-leaves gap: form/held-leaves.ck owns FLOOR held-back leaf-compare leftover not-yet (x86-calling-leaves-missing/host-constants-not-rows/compare-macos-aarch64-only/multi-span-copy-missing); emit refuse-not-yet; held-leaves-gap-held"; \
	  smetagap=$$(./ck run ground/seed-meta-gap.ck 2>&1); \
	  [ "$$smetagap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "seed-meta gap: $$smetagap"; exit 1; }; \
	  echo "seed-meta gap: form/seed-meta.ck owns FLOOR seed-not-declared-blueprints leftover not-yet (seed-not-declared-blueprints/sow-reads-by-place/rest-facts-by-position/meta-blueprint-unused); emit refuse-not-yet; seed-meta-gap-held"; \
	  fkeptgap=$$(./ck run ground/falls-kept-gap.ck 2>&1); \
	  [ "$$fkeptgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "falls-kept gap: $$fkeptgap"; exit 1; }; \
	  echo "falls-kept gap: form/falls-kept.ck owns FLOOR kept-region form.falls leftover not-yet (kept-region-falls-unread/leaf-decline-causes-missing/born-code-fields-missing/catalogue-fell-unpinned); emit refuse-not-yet; falls-kept-gap-held"; \
	  ecompgap=$$(./ck run ground/eval-compiled-gap.ck 2>&1); \
	  [ "$$ecompgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "eval-compiled gap: $$ecompgap"; exit 1; }; \
	  echo "eval-compiled gap: form/eval-compiled.ck owns FLOOR eval-not-compiled leftover not-yet (eval-not-compiled/walker-steps-still-c/returns-c-overhead/compiled-walker-c-not-removed); emit refuse-not-yet; eval-compiled-gap-held"; \
	  srsgap=$$(./ck run ground/seed-run-start-gap.ck 2>&1); \
	  [ "$$srsgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "seed-run-start gap: $$srsgap"; exit 1; }; \
	  echo "seed-run-start gap: form/seed-run-start.ck owns FLOOR start-not-seed-run-port leftover not-yet (start-not-seed-run-port/seed-leaves-walk-slower/substrate-member-joins-after); emit refuse-not-yet; seed-run-start-gap-held"; \
	  eqhgap=$$(./ck run ground/eq-handle-gap.ck 2>&1); \
	  [ "$$eqhgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "eq-handle gap: $$eqhgap"; exit 1; }; \
	  echo "eq-handle gap: form/eq-handle.ck owns FLOOR cross-kind-eq leftover not-yet (cross-kind-eq-bootstrap/non-node-handle-bootstrap/planted-gates-untold/head-store-guard-untested); emit refuse-not-yet; eq-handle-gap-held"; \
	  midgap=$$(./ck run ground/mid-call-gap.ck 2>&1); \
	  [ "$$midgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "mid-call gap: $$midgap"; exit 1; }; \
	  echo "mid-call gap: form/mid-call.ck owns FLOOR mid-call-code-exchange leftover not-yet (mid-call-code-exchange-missing/running-frame-not-walker/marks-journal-suspend-open/continuation-marks-undone-missing); emit refuse-not-yet; mid-call-gap-held"; \
	  fmidgap=$$(./ck run ground/form-middle-gap.ck 2>&1); \
	  [ "$$fmidgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "form-middle gap: $$fmidgap"; exit 1; }; \
	  echo "form-middle gap: form/form-middle.ck owns FLOOR nodes-words-form leftover not-yet (nodes-words-form-missing/values-not-in-registers/check-not-per-run/widths-unmodeled); emit refuse-not-yet; form-middle-gap-held"; \
	  hclassgap=$$(./ck run ground/holes-class-gap.ck 2>&1); \
	  [ "$$hclassgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "holes-class gap: $$hclassgap"; exit 1; }; \
	  echo "holes-class gap: form/holes-class.ck owns FLOOR class-with-holes leftover not-yet (class-with-holes-missing/function-with-holes-missing/query-package-unwritten/subject-dependent-step-open); emit refuse-not-yet; holes-class-gap-held"; \
	  qrefgap=$$(./ck run ground/query-reflect-gap.ck 2>&1); \
	  [ "$$qrefgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "query-reflect gap: $$qrefgap"; exit 1; }; \
	  echo "query-reflect gap: form/query-reflect.ck owns FLOOR query-walked leftover not-yet (query-walked-not-recipe/reflect-unread-by-tools/form-no-folder-list/query-one-region-no-arith); emit refuse-not-yet; query-reflect-gap-held"; \
	  pclosgap=$$(./ck run ground/port-closure-gap.ck 2>&1); \
	  [ "$$pclosgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "port-closure gap: $$pclosgap"; exit 1; }; \
	  echo "port-closure gap: form/port-closure.ck owns FLOOR port-closure leftover not-yet (closure-listing-missing/hold-mark-leaves-uncompiled/marks-need-handle-room/request-no-choice-c-runs); emit refuse-not-yet; port-closure-gap-held"; \
	  kreasongap=$$(./ck run ground/kinds-reason-gap.ck 2>&1); \
	  [ "$$kreasongap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "kinds-reason gap: $$kreasongap"; exit 1; }; \
	  echo "kinds-reason gap: form/kinds-reason.ck owns FLOOR kinds-reason leftover not-yet (any-reason-unprinted/record-per-shape-missing/search-expression-ladder-open/result-kind-follows-arg-missing); emit refuse-not-yet; kinds-reason-gap-held"; \
	  lkeygap=$$(./ck run ground/lean-key-gap.ck 2>&1); \
	  [ "$$lkeygap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "lean-key gap: $$lkeygap"; exit 1; }; \
	  echo "lean-key gap: form/lean-key.ck owns FLOOR lean-key leftover not-yet (lean-kept-by-image-not-key/declined-root-not-retried/hot-lean-heat-unmeasured/loop-carried-regs-missing); emit refuse-not-yet; lean-key-gap-held"; \
	  wchoosegap=$$(./ck run ground/walk-choose-gap.ck 2>&1); \
	  [ "$$wchoosegap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "walk-choose gap: $$wchoosegap"; exit 1; }; \
	  echo "walk-choose gap: form/walk-choose.ck owns FLOOR walk-choose leftover not-yet (no-choose-from-walks/counts-not-across-processes/lone-run-no-end-handoff/thin-spread-under-1m); emit refuse-not-yet; walk-choose-gap-held"; \
	  cloopgap=$$(./ck run ground/claim-loop-gap.ck 2>&1); \
	  [ "$$cloopgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "claim-loop gap: $$cloopgap"; exit 1; }; \
	  echo "claim-loop gap: form/claim-loop.ck owns FLOOR claim-loop leftover not-yet (loop-values-in-frame-places/arg-loaded-each-use/prime-built-each-round/one-cbnz-status-round); emit refuse-not-yet; claim-loop-gap-held"; \
	  owordsgap=$$(./ck run ground/op-words-gap.ck 2>&1); \
	  [ "$$owordsgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "op-words gap: $$owordsgap"; exit 1; }; \
	  echo "op-words gap: form/op-words.ck owns FLOOR op-words leftover not-yet (op-words-ladder-not-row/load-store-seven-name-spread/four-baseline-rows-spread/width-via-child-index); emit refuse-not-yet; op-words-gap-held"; \
	  concgap=$$(./ck run ground/choice-once-gap.ck 2>&1); \
	  [ "$$concgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "choice-once gap: $$concgap"; exit 1; }; \
	  echo "choice-once gap: form/choice-once.ck owns FLOOR choice-once leftover not-yet (multi-arm-choice-not-once-value/no-hand-each-answer-to-caller/root-multi-answer-declined/no-know-caller-asks-more); emit refuse-not-yet; choice-once-gap-held"; \
	  rpricegap=$$(./ck run ground/recipe-price-gap.ck 2>&1); \
	  [ "$$rpricegap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "recipe-price gap: $$rpricegap"; exit 1; }; \
	  echo "recipe-price gap: form/recipe-price.ck owns FLOOR recipe-price leftover not-yet (no-price-by-recipe-size/steps-per-node-unpriced/lean-repay-by-guess/tier-row-fixed-40m); emit refuse-not-yet; recipe-price-gap-held"; \
	  bpartsgap=$$(./ck run ground/bare-parts-gap.ck 2>&1); \
	  [ "$$bpartsgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "bare-parts gap: $$bpartsgap"; exit 1; }; \
	  echo "bare-parts gap: form/bare-parts.ck owns FLOOR bare-parts leftover not-yet (gap-parts-read-by-place/known-part-asks-same-without-number/no-blueprint-for-gap-parts/bare-count-moves-on-merge); emit refuse-not-yet; bare-parts-gap-held"; \
	  pcompgap=$$(./ck run ground/page-compare-gap.ck 2>&1); \
	  [ "$$pcompgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "page-compare gap: $$pcompgap"; exit 1; }; \
	  echo "page-compare gap: form/page-compare.ck owns FLOOR page-compare leftover not-yet (page-compare-unmeasured/walked-step-too-costly/memcmp-door-untried/base-cannot-be-walked-per-step); emit refuse-not-yet; page-compare-gap-held"; \
	  wguardgap=$$(./ck run ground/write-guard-gap.ck 2>&1); \
	  [ "$$wguardgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "write-guard gap: $$wguardgap"; exit 1; }; \
	  echo "write-guard gap: form/write-guard.ck owns FLOOR write-guard leftover not-yet (write-guard-refused-wrong/foreign-moved-at-kept-write/credit-library-steps-untried/raise-fewest-with-credit-untried); emit refuse-not-yet; write-guard-gap-held"; \
	  aentrygap=$$(./ck run ground/area-entry-gap.ck 2>&1); \
	  [ "$$aentrygap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "area-entry gap: $$aentrygap"; exit 1; }; \
	  echo "area-entry gap: form/area-entry.ck owns FLOOR area-entry leftover not-yet (area-entry-unpassed/emitter-missing-for-area/entry-stands-unwired/cell-leaf-only-named); emit refuse-not-yet; area-entry-gap-held"; \
	  rprocgap=$$(./ck run ground/region-process-gap.ck 2>&1); \
	  [ "$$rprocgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "region-process gap: $$rprocgap"; exit 1; }; \
	  echo "region-process gap: form/region-process.ck owns FLOOR region-process leftover not-yet (no-region-per-target-process/first-diff-answer-missing/image-entry-unrowed/lane-stop-go-by-rows-missing); emit refuse-not-yet; region-process-gap-held"; \
	  etrustgap=$$(./ck run ground/env-trust-gap.ck 2>&1); \
	  [ "$$etrustgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "env-trust gap: $$etrustgap"; exit 1; }; \
	  echo "env-trust gap: form/env-trust.ck owns FLOOR env-trust leftover not-yet (env-put-row-holds-given-value/start-can-call-with-chosen-value/chosen-cell-marked-clean/trust-follows-read-not-call-why); emit refuse-not-yet; env-trust-gap-held"; \
	  arolegap=$$(./ck run ground/app-role-gap.ck 2>&1); \
	  [ "$$arolegap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "app-role gap: $$arolegap"; exit 1; }; \
	  echo "app-role gap: form/app-role.ck owns FLOOR app-role leftover not-yet (ck-no-boot-role-unlifted/seed-run-role-unlifted/check-tools-role-unlifted/prior-thread-role-unmoved); emit refuse-not-yet; app-role-gap-held"; \
	  rrealgap=$$(./ck run ground/route-real-gap.ck 2>&1); \
	  [ "$$rrealgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "route-real gap: $$rrealgap"; exit 1; }; \
	  echo "route-real gap: form/route-real.ck owns FLOOR route-real leftover not-yet (route-real-27b-unrun/real-student-unrun/weight-digest-unused-by-route/piece-hash-unused-by-route); emit refuse-not-yet; route-real-gap-held"; \
	  mlinesgap=$$(./ck run ground/merge-lines-gap.ck 2>&1); \
	  [ "$$mlinesgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "merge-lines gap: $$mlinesgap"; exit 1; }; \
	  echo "merge-lines gap: form/merge-lines.ck owns FLOOR merge-lines leftover not-yet (three-way-merge-of-lines-missing/no-row-to-start-and-wait/merge-nodes-uses-git-merge-file/form-join-texts-unwritten); emit refuse-not-yet; merge-lines-gap-held"; \
	  bmlhgap=$$(./ck run ground/bml-heavier-gap.ck 2>&1); \
	  [ "$$bmlhgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "bml-heavier gap: $$bmlhgap"; exit 1; }; \
	  echo "bml-heavier gap: form/bml-heavier.ck owns FLOOR bml-heavier leftover not-yet (bml-heavier-not-components/lens-helpers-uncomponented/loaders-not-registry-lookups/expect-token-unlifted); emit refuse-not-yet; bml-heavier-gap-held"; \
	  kplacegap=$$(./ck run ground/kinds-place-gap.ck 2>&1); \
	  [ "$$kplacegap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "kinds-place gap: $$kplacegap"; exit 1; }; \
	  echo "kinds-place gap: form/kinds-place.ck owns FLOOR kinds-place leftover not-yet (kind-per-place-after-test-missing/noted-refusals-fb-show-missing/non-blueprint-if-test-kinds-open/kinds-refusals-unread-in-fb); emit refuse-not-yet; kinds-place-gap-held"; \
	  rfallsgap=$$(./ck run ground/rooms-falls-gap.ck 2>&1); \
	  [ "$$rfallsgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "rooms-falls gap: $$rfallsgap"; exit 1; }; \
	  echo "rooms-falls gap: form/rooms-falls.ck owns FLOOR rooms-falls leftover not-yet (older-shapes-still-fall/falls-not-looked-at/fail-inside-test-declines/unwritable-row-not-fault); emit refuse-not-yet; rooms-falls-gap-held"; \
	  foldgap=$$(./ck run ground/form-old-gap.ck 2>&1); \
	  [ "$$foldgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "form-old gap: $$foldgap"; exit 1; }; \
	  echo "form-old gap: form/form-old.ck owns FLOOR form-old leftover not-yet (form-old-still-stands/old-emitter-templates-stand/emit-star-node-templates-remain/form-old-note-path-open); emit refuse-not-yet; form-old-gap-held"; \
	  cwalkgap=$$(./ck run ground/compile-walked-gap.ck 2>&1); \
	  [ "$$cwalkgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "compile-walked gap: $$cwalkgap"; exit 1; }; \
	  echo "compile-walked gap: form/compile-walked.ck owns FLOOR compile-walked leftover not-yet (compile-still-walked/return-leaf-still-walked/million-instr-per-code-byte/form-compile-not-as-code); emit refuse-not-yet; compile-walked-gap-held"; \
	  seecgap=$$(./ck run ground/see-compiler-gap.ck 2>&1); \
	  [ "$$seecgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "see-compiler gap: $$seecgap"; exit 1; }; \
	  echo "see-compiler gap: form/see-compiler.ck owns FLOOR see-compiler leftover not-yet (lazy-misses-self-calls/first-binding-hides-second/profile-looks-sparse/lazy-after-file-only); emit refuse-not-yet; see-compiler-gap-held"; \
	  hpkggap=$$(./ck run ground/helper-pkg-gap.ck 2>&1); \
	  [ "$$hpkggap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "helper-pkg gap: $$hpkggap"; exit 1; }; \
	  echo "helper-pkg gap: form/helper-pkg.ck owns FLOOR helper-pkg leftover not-yet (helpers-not-components/lexicon-rows-no-shape/word-entry-as-list-pair/mint-replace-uncomponented); emit refuse-not-yet; helper-pkg-gap-held"; \
	  undgap=$$(./ck run ground/undecided-gap.ck 2>&1); \
	  [ "$$undgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "undecided gap: $$undgap"; exit 1; }; \
	  echo "undecided gap: form/undecided.ck owns FLOOR undecided leftover not-yet (undecided-inventory-open/tools-fb-kg-undecided/graph-axioms-undecided/meta-files-undecided); emit refuse-not-yet; undecided-gap-held"; \
	  kasidegap=$$(./ck run ground/kinds-aside-gap.ck 2>&1); \
	  [ "$$kasidegap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "kinds-aside gap: $$kasidegap"; exit 1; }; \
	  echo "kinds-aside gap: form/kinds-aside.ck owns FLOOR kinds-aside leftover not-yet (kinds-answer-not-stored/kinds-beside-tree/held-back-packages-alone/kinds-rows-ephemeral); emit refuse-not-yet; kinds-aside-gap-held"; \
	  krefgap=$$(./ck run ground/kinds-reflect-gap.ck 2>&1); \
	  [ "$$krefgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "kinds-reflect gap: $$krefgap"; exit 1; }; \
	  echo "kinds-reflect gap: form/kinds-reflect.ck owns FLOOR kinds-reflect leftover not-yet (solver-reads-by-hand/entry-test-unread-reflect/value-fits-unread-reflect/blueprint-check-unread-reflect); emit refuse-not-yet; kinds-reflect-gap-held"; \
	  nkeygap=$$(./ck run ground/native-key-gap.ck 2>&1); \
	  [ "$$nkeygap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "native-key gap: $$nkeygap"; exit 1; }; \
	  echo "native-key gap: form/native-key.ck owns FLOOR native-key leftover not-yet (key-by-native-missing/reattach-passes-fails/source-ids-unstored/flows-walk-not-code); emit refuse-not-yet; native-key-gap-held"; \
	  lrootgap=$$(./ck run ground/lane-roots-gap.ck 2>&1); \
	  [ "$$lrootgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "lane-roots gap: $$lrootgap"; exit 1; }; \
	  echo "lane-roots gap: form/lane-roots.ck owns FLOOR lane-roots leftover not-yet (delivery-nums-unkept/delivery-write-unkept/delivery-route-unkept/form-roots-walked-scan); emit refuse-not-yet; lane-roots-gap-held"; \
	  streangap=$$(./ck run ground/stream-n-gap.ck 2>&1); \
	  [ "$$streangap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "stream-n gap: $$streangap"; exit 1; }; \
	  echo "stream-n gap: form/stream-n.ck owns FLOOR stream-n leftover not-yet (no-read-n-bytes/urandom-via-head/stream-read-whole-only/frozen-refs-no-second-reader); emit refuse-not-yet; stream-n-gap-held"; \
	  bmlmemogap=$$(./ck run ground/bml-memo-gap.ck 2>&1); \
	  [ "$$bmlmemogap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "bml-memo gap: $$bmlmemogap"; exit 1; }; \
	  echo "bml-memo gap: form/bml-memo.ck owns FLOOR bml-memo leftover not-yet (bml-parse-still-slow/rule-at-retries/no-memo-bmf-rule-at/bmf-active-unheld); emit refuse-not-yet; bml-memo-gap-held"; \
	  vgraingap=$$(./ck run ground/verdict-grain-gap.ck 2>&1); \
	  [ "$$vgraingap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "verdict-grain gap: $$vgraingap"; exit 1; }; \
	  echo "verdict-grain gap: form/verdict-grain.ck owns FLOOR verdict-grain leftover not-yet (verdicts-target-only/no-program-verdict/no-render-verdict/limit-leaves-scratch); emit refuse-not-yet; verdict-grain-gap-held"; \
	  anyobjgap=$$(./ck run ground/any-object-gap.ck 2>&1); \
	  [ "$$anyobjgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "any-object gap: $$anyobjgap"; exit 1; }; \
	  echo "any-object gap: form/any-object.ck owns FLOOR any-object leftover not-yet (any-param-is-object/list-star-needs-receiver/index-param-not-lens/lexicon-no-part-kind); emit refuse-not-yet; any-object-gap-held"; \
	  rregiongap=$$(./ck run ground/recipe-region-gap.ck 2>&1); \
	  [ "$$rregiongap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "recipe-region gap: $$rregiongap"; exit 1; }; \
	  echo "recipe-region gap: form/recipe-region.ck owns FLOOR recipe-region leftover not-yet (recipe-cost-unkept-region/swap-counts-uses-only/render-recipes-read-zero/no-price-in-framebuffer); emit refuse-not-yet; recipe-region-gap-held"; \
	  eshapegap=$$(./ck run ground/eval-shape-gap.ck 2>&1); \
	  [ "$$eshapegap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "eval-shape gap: $$eshapegap"; exit 1; }; \
	  echo "eval-shape gap: form/eval-shape.ck owns FLOOR eval-shape leftover not-yet (eval-not-in-compiled/jit-eval-no-land/need-regs-emitter-shape/need-kinds-table-shape); emit refuse-not-yet; eval-shape-gap-held"; \
	  rleavesgap=$$(./ck run ground/region-leaves-gap.ck 2>&1); \
	  [ "$$rleavesgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "region-leaves gap: $$rleavesgap"; exit 1; }; \
	  echo "region-leaves gap: form/region-leaves.ck owns FLOOR region-leaves leftover not-yet (seeddiff-c-replaced-partial/leaves-cover-gaps-unlisted/walker-leaf-macro-gone/compiler-not-built-crossref); emit refuse-not-yet; region-leaves-gap-held"; \
	  cacrossgap=$$(./ck run ground/choice-across-gap.ck 2>&1); \
	  [ "$$cacrossgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "choice-across gap: $$cacrossgap"; exit 1; }; \
	  echo "choice-across gap: form/choice-across.ck owns FLOOR choice-across leftover not-yet (choice-point-across-call/frame-cells-unkept/choice-not-kept-over-call/call-drops-choice-point); emit refuse-not-yet; choice-across-gap-held"; \
	  nclassgap=$$(./ck run ground/nothing-class-gap.ck 2>&1); \
	  [ "$$nclassgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "nothing-class gap: $$nclassgap"; exit 1; }; \
	  echo "nothing-class gap: form/nothing-class.ck owns FLOOR nothing-class leftover not-yet (nothing-in-last-place/seq-all-nothing-unreasoned/emit-form-fail-unhandled/walk-kept-nothing-arm); emit refuse-not-yet; nothing-class-gap-held"; \
	  slitegap=$$(./ck run ground/self-literal-gap.ck 2>&1); \
	  [ "$$slitegap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "self-literal gap: $$slitegap"; exit 1; }; \
	  echo "self-literal gap: form/self-literal.ck owns FLOOR self-literal leftover not-yet (literal-calls-self-unlifted/emit-lifts-keeps-call/self-literal-not-as-lets/inplace-self-refused); emit refuse-not-yet; self-literal-gap-held"; \
	  vmarkgap=$$(./ck run ground/value-mark-gap.ck 2>&1); \
	  [ "$$vmarkgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "value-mark gap: $$vmarkgap"; exit 1; }; \
	  echo "value-mark gap: form/value-mark.ck owns FLOOR value-mark leftover not-yet (mark-fn-not-as-value/value-at-most-six-args/choice-arm-multi-call-cut/keep-value-roots-unmoved); emit refuse-not-yet; value-mark-gap-held"; \
	  ransgap=$$(./ck run ground/ref-answers-gap.ck 2>&1); \
	  [ "$$ransgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "ref-answers gap: $$ransgap"; exit 1; }; \
	  echo "ref-answers gap: form/ref-answers.ck owns FLOOR ref-answers leftover not-yet (eight-pkgs-no-ref-answers/instructions-compile-unjudged/part-classes-items-unjudged/bml-link-view-write-unjudged); emit refuse-not-yet; ref-answers-gap-held"; \
	  unprgap=$$(./ck run ground/unproven-gap.ck 2>&1); \
	  [ "$$unprgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "unproven gap: $$unprgap"; exit 1; }; \
	  echo "unproven gap: form/unproven.ck owns FLOOR unproven leftover not-yet (hold-not-compared/class-map-equal-unproven/recipe-instance-blueprint-unproven/takeone-nested-offer-partial); emit refuse-not-yet; unproven-gap-held"; \
	  cwitgap=$$(./ck run ground/checkout-witness-gap.ck 2>&1); \
	  [ "$$cwitgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "checkout-witness gap: $$cwitgap"; exit 1; }; \
	  echo "checkout-witness gap: form/checkout-witness.ck owns FLOOR checkout-witness leftover not-yet (witness-entry-loses-image/maker-move-drops-checkout/cold-start-after-witness-loss/check-ice-witness-unheld); emit refuse-not-yet; checkout-witness-gap-held"; \
	  caimgap=$$(./ck run ground/cold-aim-gap.ck 2>&1); \
	  [ "$$caimgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "cold-aim gap: $$caimgap"; exit 1; }; \
	  echo "cold-aim gap: form/cold-aim.ck owns FLOOR cold-aim leftover not-yet (cold-start-aim-unreached/digest-dominates-save/first-part-save-removed/hasher-cost-unlowered); emit refuse-not-yet; cold-aim-gap-held"; \
	  sgategap=$$(./ck run ground/seal-gate-gap.ck 2>&1); \
	  [ "$$sgategap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "seal-gate gap: $$sgategap"; exit 1; }; \
	  echo "seal-gate gap: form/seal-gate.ck owns FLOOR seal-gate leftover not-yet (seal-gate-load-flaky/seal-kept-write-by-time/gate-moves-with-load/check-native-seal-unpinned); emit refuse-not-yet; seal-gate-gap-held"; \
	  wrgap=$$(./ck run ground/writer-reads-gap.ck 2>&1); \
	  [ "$$wrgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "writer-reads gap: $$wrgap"; exit 1; }; \
	  echo "writer-reads gap: form/writer-reads.ck owns FLOOR writer-reads leftover not-yet (third-run-holds-more/code-resident-not-compile/nine-four-mb-over-walker/writer-back-untrimmed); emit refuse-not-yet; writer-reads-gap-held"; \
	  dsgap=$$(./ck run ground/decline-share-gap.ck 2>&1); \
	  [ "$$dsgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "decline-share gap: $$dsgap"; exit 1; }; \
	  echo "decline-share gap: form/decline-share.ck owns FLOOR decline-share leftover not-yet (decline-walker-rerun/shared-call-extra-steps/java-decline-untraced/yield-block-stays-walked); emit refuse-not-yet; decline-share-gap-held"; \
	  argap=$$(./ck run ground/adopt-rows-gap.ck 2>&1); \
	  [ "$$argap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "adopt-rows gap: $$argap"; exit 1; }; \
	  echo "adopt-rows gap: form/adopt-rows.ck owns FLOOR adopt-rows leftover not-yet (adopt-c-static/as-maker-c-static/forwarded-c-static/no-named-region-row); emit refuse-not-yet; adopt-rows-gap-held"; \
	  rhgap=$$(./ck run ground/reader-held-gap.ck 2>&1); \
	  [ "$$rhgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "reader-held gap: $$rhgap"; exit 1; }; \
	  echo "reader-held gap: form/reader-held.ck owns FLOOR reader-held leftover not-yet (form-reader-extra-held/fourteen-k-untraced/lens-comp-still-walked/nested-generator-walked); emit refuse-not-yet; reader-held-gap-held"; \
	  clock=$$(./ck run ground/profile-clock.ck); test "$$clock" = 'node #33' || { echo "elapsed-time counters: $$clock"; exit 1; }; \
	  hdgap=$$(./ck run ground/hand-drivers-gap.ck 2>&1); \
	  [ "$$hdgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "hand-drivers gap: $$hdgap"; exit 1; }; \
	  echo "hand-drivers gap: form/hand-drivers.ck owns FLOOR hand-drivers leftover not-yet (five-drivers-by-hand/rust-go-driver-choice/encoder-alphabet-hand/resolver-sub-hand); emit refuse-not-yet; hand-drivers-gap-held"; \
	  sfgap=$$(./ck run ground/store-find-gap.ck 2>&1); \
	  [ "$$sfgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "store-find gap: $$sfgap"; exit 1; }; \
	  echo "store-find gap: form/store-find.ck owns FLOOR store-find leftover not-yet (find-twice-c-make/store-waits-emitter/hash-toward-c-unreached/const-out-of-loop-missing); emit refuse-not-yet; store-find-gap-held"; \
	  pmgap=$$(./ck run ground/probe-meet-gap.ck 2>&1); \
	  [ "$$pmgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "probe-meet gap: $$pmgap"; exit 1; }; \
	  echo "probe-meet gap: form/probe-meet.ck owns FLOOR probe-meet leftover not-yet (first-compile-answers-nothing/native-compile-faults-kind/plain-call-ran-walked/warm-folder-find-rewalks); emit refuse-not-yet; probe-meet-gap-held"; \
	  lcgap=$$(./ck run ground/lean-cause-gap.ck 2>&1); \
	  [ "$$lcgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "lean-cause gap: $$lcgap"; exit 1; }; \
	  echo "lean-cause gap: form/lean-cause.ck owns FLOOR lean-cause leftover not-yet (lean-sum-cause-unfound/stage-lean-diff-gone/guard-out-tree-agrees/cause-not-stage-names); emit refuse-not-yet; lean-cause-gap-held"; \
	  lrgap=$$(./ck run ground/lean-round-gap.ck 2>&1); \
	  [ "$$lrgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "lean-round gap: $$lrgap"; exit 1; }; \
	  echo "lean-round gap: form/lean-round.ck owns FLOOR lean-round leftover not-yet (three-mov-at-back-edge/status-not-b-vs/prime-built-each-round/lean-find-not-near-c); emit refuse-not-yet; lean-round-gap-held"; \
	  lggap=$$(./ck run ground/lean-gate-gap.ck 2>&1); \
	  [ "$$lggap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "lean-gate gap: $$lggap"; exit 1; }; \
	  echo "lean-gate gap: form/lean-gate.ck owns FLOOR lean-gate leftover not-yet (delivery-blowup-at-2.4m/no-lean-pure-gate-blowup/recover-same-blowup/gate-alone-at-2.4m-unrun); emit refuse-not-yet; lean-gate-gap-held"; \
	  ccgap=$$(./ck run ground/chooser-count-gap.ck 2>&1); \
	  [ "$$ccgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "chooser-count gap: $$ccgap"; exit 1; }; \
	  echo "chooser-count gap: form/chooser-count.ck owns FLOOR chooser-count leftover not-yet (starts-handoff-count-unread/no-sum-of-steps-apart/walked-choose-missing-arg/row-stays-at-5s); emit refuse-not-yet; chooser-count-gap-held"; \
	  fhgap=$$(./ck run ground/fail-hot-gap.ck 2>&1); \
	  [ "$$fhgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "fail-hot gap: $$fhgap"; exit 1; }; \
	  echo "fail-hot gap: form/fail-hot.ck owns FLOOR fail-hot leftover not-yet (fail-give-back-stays-c/form-fail-path-2x-5x/commit-waits-for-hash/entry-cost-matches-call); emit refuse-not-yet; fail-hot-gap-held"; \
	  lagap=$$(./ck run ground/leaf-ask-gap.ck 2>&1); \
	  [ "$$lagap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "leaf-ask gap: $$lagap"; exit 1; }; \
	  echo "leaf-ask gap: form/leaf-ask.ck owns FLOOR leaf-ask leftover not-yet (leaf-asks-before-run-crashes/serve-unset-until-run/leaf-reborn-each-ledger-call/image-rest-drops-born-code); emit refuse-not-yet; leaf-ask-gap-held"; \
	  fagap=$$(./ck run ground/folder-again-gap.ck 2>&1); \
	  [ "$$fagap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "folder-again gap: $$fagap"; exit 1; }; \
	  echo "folder-again gap: form/folder-again.ck owns FLOOR folder-again leftover not-yet (folder-claim-again-missing/group-not-claim-count/delivery-unhelped-at-5s/reader-still-compiles); emit refuse-not-yet; folder-again-gap-held"; \
	  lcgap2=$$(./ck run ground/layout-cause-gap.ck 2>&1); \
	  [ "$$lcgap2" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "layout-cause gap: $$lcgap2"; exit 1; }; \
	  echo "layout-cause gap: form/layout-cause.ck owns FLOOR layout-cause leftover not-yet (layout-1.4m-cause-unisolated/larger-layout-likely/four-flows-not-run/c-step-unmoved); emit refuse-not-yet; layout-cause-gap-held"; \
	  lkgap=$$(./ck run ground/ledger-kept-gap.ck 2>&1); \
	  [ "$$lkgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "ledger-kept gap: $$lkgap"; exit 1; }; \
	  echo "ledger-kept gap: form/ledger-kept.ck owns FLOOR ledger-kept leftover not-yet (ledger-call-stays-c/walked-choose-reads-node-tables/candidates-of-run-in-c/twelve-line-cut-did-not-hold); emit refuse-not-yet; ledger-kept-gap-held"; \
	  sugap=$$(./ck run ground/suite-unrun-gap.ck 2>&1); \
	  [ "$$sugap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "suite-unrun gap: $$sugap"; exit 1; }; \
	  echo "suite-unrun gap: form/suite-unrun.ck owns FLOOR suite-unrun leftover not-yet (check-full-unrun/check-deep-unrun/four-flows-commands-missing/builder-47-55-unrerun); emit refuse-not-yet; suite-unrun-gap-held"; \
	  ukgap=$$(./ck run ground/unkept-gap.ck 2>&1); \
	  [ "$$ukgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "unkept gap: $$ukgap"; exit 1; }; \
	  echo "unkept gap: form/unkept.ck owns FLOOR unkept leftover not-yet (multi-blob-unit-keeps-nothing/unkept-note-only/share-first-blob-count/no-ground-holds-unkept); emit refuse-not-yet; unkept-gap-held"; \
	  kngap=$$(./ck run ground/kept-name-gap.ck 2>&1); \
	  [ "$$kngap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "kept-name gap: $$kngap"; exit 1; }; \
	  echo "kept-name gap: form/kept-name.ck owns FLOOR kept-name leftover not-yet (kept-name-follows-compiler/binds-after-start-uncounted/substrate-processes-no-code/declined-leaf-not-retried); emit refuse-not-yet; kept-name-gap-held"; \
	  skgap=$$(./ck run ground/sources-key-gap.ck 2>&1); \
	  [ "$$skgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "sources-key gap: $$skgap"; exit 1; }; \
	  echo "sources-key gap: form/sources-key.ck owns FLOOR sources-key leftover not-yet (kept-name-is-sources-not-closure/doors-change-misses-unnamed/sources-omit-closure-file/sources-key-probe-unkept); emit refuse-not-yet; sources-key-gap-held"; \
	  ssgap=$$(./ck run ground/suite-sweep-gap.ck 2>&1); \
	  [ "$$ssgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "suite-sweep gap: $$ssgap"; exit 1; }; \
	  echo "suite-sweep gap: form/suite-sweep.ck owns FLOOR suite-sweep leftover not-yet (c-leaf-sweep-scratch/suite-86-places-full/hundred-k-ops-unpinned/ledger-flows-agree-unheld); emit refuse-not-yet; suite-sweep-gap-held"; \
	  rmgap=$$(./ck run ground/recipe-ms-gap.ck 2>&1); \
	  [ "$$rmgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "recipe-ms gap: $$rmgap"; exit 1; }; \
	  echo "recipe-ms gap: form/recipe-ms.ck owns FLOOR recipe-ms leftover not-yet (recipe-ms-first-guess-only/compile-run-costs-more/later-runs-hold-more-resident/delivery-folder-70mb-larger); emit refuse-not-yet; recipe-ms-gap-held"; \
	  srgap=$$(./ck run ground/second-run-gap.ck 2>&1); \
	  [ "$$srgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "second-run gap: $$srgap"; exit 1; }; \
	  echo "second-run gap: form/second-run.ck owns FLOOR second-run leftover not-yet (second-run-holds-20mb/start-image-saved-second/host-footprint-below-walker/images-near-256mb-cap); emit refuse-not-yet; second-run-gap-held"; \
	  pdgap=$$(./ck run ground/peer-door-gap.ck 2>&1); \
	  [ "$$pdgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "peer-door gap: $$pdgap"; exit 1; }; \
	  echo "peer-door gap: form/peer-door.ck owns FLOOR peer-door leftover not-yet (peer-door-not-moved/door-rows-unadded/kept-open-stays-c/delivery-reader-unmeasured); emit refuse-not-yet; peer-door-gap-held"; \
	  wlgap=$$(./ck run ground/warm-longer-gap.ck 2>&1); \
	  [ "$$wlgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "warm-longer gap: $$wlgap"; exit 1; }; \
	  echo "warm-longer gap: form/warm-longer.ck owns FLOOR warm-longer leftover not-yet (warm-start-0.9m-longer/warm-image-17kb-larger/cause-not-isolated/row-vs-file-cost-known); emit refuse-not-yet; warm-longer-gap-held"; \
	  scgap=$$(./ck run ground/start-c-gap.ck 2>&1); \
	  [ "$$scgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "start-c gap: $$scgap"; exit 1; }; \
	  echo "start-c gap: form/start-c.ck owns FLOOR start-c leftover not-yet (ck-seen-stays-c/ck-reads-stays-c/leading-libs-stays-c/kill-ftruncate-extra-cost); emit refuse-not-yet; start-c-gap-held"; \
	  begap=$$(./ck run ground/bound-end-gap.ck 2>&1); \
	  [ "$$begap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "bound-end gap: $$begap"; exit 1; }; \
	  echo "bound-end gap: form/bound-end.ck owns FLOOR bound-end leftover not-yet (bound-at-end-not-per-write/folder-can-stand-over-bound/killed-process-takes-none/equal-time-name-order); emit refuse-not-yet; bound-end-gap-held"; \
	  sfgap=$$(./ck run ground/seed-facts-gap.ck 2>&1); \
	  [ "$$sfgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "seed-facts gap: $$sfgap"; exit 1; }; \
	  echo "seed-facts gap: form/seed-facts.ck owns FLOOR seed-facts leftover not-yet (seed-facts-not-image/image-155-vs-seed-234/rest-rereads-seed-node/facts-kept-in-c); emit refuse-not-yet; seed-facts-gap-held"; \
	  rcgap=$$(./ck run ground/rest-cost-gap.ck 2>&1); \
	  [ "$$rcgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "rest-cost gap: $$rcgap"; exit 1; }; \
	  echo "rest-cost gap: form/rest-cost.ck owns FLOOR rest-cost leftover not-yet (rest-grew-3.6kb-handle/warm-start-pays-handle/asks-nothing-pays-rest/top-names-cost-0.2m); emit refuse-not-yet; rest-cost-gap-held"; \
	  sogap=$$(./ck run ground/shape-off-gap.ck 2>&1); \
	  [ "$$sogap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "shape-off gap: $$sogap"; exit 1; }; \
	  echo "shape-off gap: form/shape-off.ck owns FLOOR shape-off leftover not-yet (second-shape-232-vs-231/stage-leaf-off-by-one/spread-if-arm-declines/eleven-still-decline); emit refuse-not-yet; shape-off-gap-held"; \
	  cogap=$$(./ck run ground/c-out-gap.ck 2>&1); \
	  [ "$$cogap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "c-out gap: $$cogap"; exit 1; }; \
	  echo "c-out gap: form/c-out.ck owns FLOOR c-out leftover not-yet (all-choice-one-step-c/c-where-c-to-come-out/cold-start-3.8pct-less/seed-build-1.6pct-less); emit refuse-not-yet; c-out-gap-held"; \
	  msgap=$$(./ck run ground/miss-save-gap.ck 2>&1); \
	  [ "$$msgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "miss-save gap: $$msgap"; exit 1; }; \
	  echo "miss-save gap: form/miss-save.ck owns FLOOR miss-save leftover not-yet (miss-file-start-unsaved/cold-pays-base-compare/rest-pays-base-check/zero-pages-planted-fault); emit refuse-not-yet; miss-save-gap-held"; \
	  kogap=$$(./ck run ground/kind-open-gap.ck 2>&1); \
	  [ "$$kogap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "kind-open gap: $$kogap"; exit 1; }; \
	  echo "kind-open gap: form/kind-open.ck owns FLOOR kind-open leftover not-yet (other-readers-named-lens/six-moved-below-shapes/part0-compiled-next-kind-fault/move-or-naming-unfound); emit refuse-not-yet; kind-open-gap-held"; \
	  srgap=$$(./ck run ground/slot-rows-gap.ck 2>&1); \
	  [ "$$srgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "slot-rows gap: $$srgap"; exit 1; }; \
	  echo "slot-rows gap: form/slot-rows.ck owns FLOOR slot-rows leftover not-yet (slot-memo-per-program-entry/index-per-program-memory-cost/shared-list-cross-member-kind-fault/note-shared-holds-numbers-only); emit refuse-not-yet; slot-rows-gap-held"; \
	  dlgap=$$(./ck run ground/digest-leaf-gap.ck 2>&1); \
	  [ "$$dlgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "digest-leaf gap: $$dlgap"; exit 1; }; \
	  echo "digest-leaf gap: form/digest-leaf.ck owns FLOOR digest-leaf leftover not-yet (digest-main-leaf-28388/every-access-recomputes-base/base-only-through-seq-let/sha256-instr-leaf-reference); emit refuse-not-yet; digest-leaf-gap-held"; \
	  rogap=$$(./ck run ground/recipes-one-gap.ck 2>&1); \
	  [ "$$rogap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "recipes-one gap: $$rogap"; exit 1; }; \
	  echo "recipes-one gap: form/recipes-one.ck owns FLOOR recipes-one leftover not-yet (nine-readers-first-4pct/emit-in-14pct-fewer-steps/passes-not-code-form-falls/form-integers-before-compiled); emit refuse-not-yet; recipes-one-gap-held"; \
	  dfgap=$$(./ck run ground/digest-first-gap.ck 2>&1); \
	  [ "$$dfgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "digest-first gap: $$dfgap"; exit 1; }; \
	  echo "digest-first gap: form/digest-first.ck owns FLOOR digest-first leftover not-yet (every-run-asks-digest/plain-leaf-3x-slower/leave-compile-out-costs-later/first-ask-compile-in-start); emit refuse-not-yet; digest-first-gap-held"; \
	  rsgap=$$(./ck run ground/ret-stages-gap.ck 2>&1); \
	  [ "$$rsgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "ret-stages gap: $$rsgap"; exit 1; }; \
	  echo "ret-stages gap: form/ret-stages.ck owns FLOOR ret-stages leftover not-yet (walk-ret-4.79m-steps/plain-leaf-6.06g/form-compile-805-instr-step/nothing-gained-two-stages); emit refuse-not-yet; ret-stages-gap-held"; \
	  lrgap=$$(./ck run ground/layout-rounds-gap.ck 2>&1); \
	  [ "$$lrgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "layout-rounds gap: $$lrgap"; exit 1; }; \
	  echo "layout-rounds gap: form/layout-rounds.ck owns FLOOR layout-rounds leftover not-yet (settle-14-rounds-163-rows/row-changes-return-restore-digest/second-settle-none-or-one/callee-changed-only-92-rows); emit refuse-not-yet; layout-rounds-gap-held"; \
	  elgap=$$(./ck run ground/empty-list-gap.ck 2>&1); \
	  [ "$$elgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "empty-list gap: $$elgap"; exit 1; }; \
	  echo "empty-list gap: form/empty-list.ck owns FLOOR empty-list leftover not-yet (form-cat-empty-joins-other/measured-14.154g-vs-14.159g/no-change-kept/empty-list-special-path-missing); emit refuse-not-yet; empty-list-gap-held"; \
	  fugap=$$(./ck run ground/fail-undo-gap.ck 2>&1); \
	  [ "$$fugap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "fail-undo gap: $$fugap"; exit 1; }; \
	  echo "fail-undo gap: form/fail-undo.ck owns FLOOR fail-undo leftover not-yet (fail-undo-not-written-in-search/marks-inside-first-all-declined/op-marks-store-hold-bind-host/if-test-not-counted-as-search); emit refuse-not-yet; fail-undo-gap-held"; \
	  sagap=$$(./ck run ground/sixteen-args-gap.ck 2>&1); \
	  [ "$$sagap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "sixteen-args gap: $$sagap"; exit 1; }; \
	  echo "sixteen-args gap: form/sixteen-args.ck owns FLOOR sixteen-args leftover not-yet (walker-enters-six-at-most/stack-args-six-and-up/row-over-sixteen-not-made/prologue-copy-via-x17); emit refuse-not-yet; sixteen-args-gap-held"; \
	  spgap=$$(./ck run ground/search-place-gap.ck 2>&1); \
	  [ "$$spgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "search-place gap: $$spgap"; exit 1; }; \
	  echo "search-place gap: form/search-place.ck owns FLOOR search-place leftover not-yet (status-bits-in-x26/ops-skip-while-any-bit/gen-inline-multi-answer-row/non-inline-hands-each-to-block); emit refuse-not-yet; search-place-gap-held"; \
	  srgap=$$(./ck run ground/search-recur-gap.ck 2>&1); \
	  [ "$$srgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "search-recur gap: $$srgap"; exit 1; }; \
	  echo "search-recur gap: form/search-recur.ck owns FLOOR search-recur leftover not-yet (pending-holds-self-call-args/body-answer-to-continuation/self-call-pushed-aside/rec-class-keeps-walker-order); emit refuse-not-yet; search-recur-gap-held"; \
	  hegap=$$(./ck run ground/hand-each-gap.ck 2>&1); \
	  [ "$$hegap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "hand-each gap: $$hegap"; exit 1; }; \
	  echo "hand-each gap: form/hand-each.ck owns FLOOR hand-each leftover not-yet (push-fn-hands-each-to-block/pcall-passes-search-continuation/taken-when-not-in-place-or-long/marking-row-stays-declining-stub); emit refuse-not-yet; hand-each-gap-held"; \
	  slgap=$$(./ck run ground/self-leaf-gap.ck 2>&1); \
	  [ "$$slgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "self-leaf gap: $$slgap"; exit 1; }; \
	  echo "self-leaf gap: form/self-leaf.ck owns FLOOR self-leaf leftover not-yet (floor-compiles-floor-fixed-point/leaf-beside-seed-staged-image/aarch64-attaches-faster-form/x86-writes-nothing-floor-walks); emit refuse-not-yet; self-leaf-gap-held"; \
	  wfgap=$$(./ck run ground/writer-file-gap.ck 2>&1); \
	  [ "$$wfgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "writer-file gap: $$wfgap"; exit 1; }; \
	  echo "writer-file gap: form/writer-file.ck owns FLOOR writer-file leftover not-yet (base-writer-own-file/baseline-keeps-shared-emit/start-no-longer-keeps-writer/seed-plain-code-or-walker-read-it); emit refuse-not-yet; writer-file-gap-held"; \
	  psgap=$$(./ck run ground/process-seen-gap.ck 2>&1); \
	  [ "$$psgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "process-seen gap: $$psgap"; exit 1; }; \
	  echo "process-seen gap: form/process-seen.ck owns FLOOR process-seen leftover not-yet (every-ck-writes-ck-seen-row/fb-list-shows-live-processes/publish-every-region-taken-back/check-live-holds-fb-list-cost); emit refuse-not-yet; process-seen-gap-held"; \
	  svgap=$$(./ck run ground/stand-value-gap.ck 2>&1); \
	  [ "$$svgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "stand-value gap: $$svgap"; exit 1; }; \
	  echo "stand-value gap: form/stand-value.ck owns FLOOR stand-value leftover not-yet (self-answering-no-own-step/value-ops-four-deep-in-parent/if-test-stands-opens-no-choice/nothing-binding-walked-as-before); emit refuse-not-yet; stand-value-gap-held"; \
	  ctgap=$$(./ck run ground/check-three-gap.ck 2>&1); \
	  [ "$$ctgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "check-three gap: $$ctgap"; exit 1; }; \
	  echo "check-three gap: form/check-three.ck owns FLOOR check-three leftover not-yet (bml-through-source-lens-runtime/packed-image-answers-by-id/live-recursion-addition-counter/check-full-deep-ground-and-budget); emit refuse-not-yet; check-three-gap-held"; \
	  fdgap=$$(./ck run ground/full-deep-gap.ck 2>&1); \
	  [ "$$fdgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "full-deep gap: $$fdgap"; exit 1; }; \
	  echo "full-deep gap: form/full-deep.ck owns FLOOR full-deep leftover not-yet (catalogue-rows-in-units-ck/full-vs-deep-lane-split/makefile-reads-unit-rows/held-back-groups-own-targets); emit refuse-not-yet; full-deep-gap-held"; \
	  fugap2=$$(./ck run ground/fail-undoes-gap.ck 2>&1); \
	  [ "$$fugap2" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "fail-undoes gap: $$fugap2"; exit 1; }; \
	  echo "fail-undoes gap: form/fail-undoes.ck owns FLOOR fail-undoes leftover not-yet (fail-puts-back-cells-bindings-rooms/give-back-nodes-rooms-since/note-kept-with-what-it-holds/after-call-never-if-fail-past); emit refuse-not-yet; fail-undoes-gap-held"; \
	  wogap=$$(./ck run ground/walkers-own-gap.ck 2>&1); \
	  [ "$$wogap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "walkers-own gap: $$wogap"; exit 1; }; \
	  echo "walkers-own gap: form/walkers-own.ck owns FLOOR walkers-own leftover not-yet (fail-keeps-no-last-answer/room-failed-over-given-back/return-gives-frames-above-links/trails-empty-no-choice-open); emit refuse-not-yet; walkers-own-gap-held"; \
	  rpgap=$$(./ck run ground/returns-past-gap.ck 2>&1); \
	  [ "$$rpgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "returns-past gap: $$rpgap"; exit 1; }; \
	  echo "returns-past gap: form/returns-past.ck owns FLOOR returns-past leftover not-yet (nodes-since-choice-go-on-fail/no-fail-undoes-holds-move-down/gives-back-ck-ends-standing/give-back-costs-two-to-four); emit refuse-not-yet; returns-past-gap-held"; \
	  ebgap=$$(./ck run ground/engine-by-id-gap.ck 2>&1); \
	  [ "$$ebgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "engine-by-id gap: $$ebgap"; exit 1; }; \
	  echo "engine-by-id gap: form/engine-by-id.ck owns FLOOR engine-by-id leftover not-yet (seed-run-accepts-recipe-arg-ids/packed-image-zero-text-leaves/cell-round-trip-by-id/musl-linux-same-39-replies); emit refuse-not-yet; engine-by-id-gap-held"; \
	  mtbgap=$$(./ck run ground/metal-batch-gap.ck 2>&1); \
	  [ "$$mtbgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "metal-batch gap: $$mtbgap"; exit 1; }; \
	  echo "metal-batch gap: form/metal-batch.ck owns FLOOR metal-batch leftover not-yet (views-byte-offsets-stage-grids/batch-fills-argmax-match-cpu/page-mapped-weights-q-projections/resident-plan-streams-by-id); emit refuse-not-yet; metal-batch-gap-held"; \
	  d27gap=$$(./ck run ground/decoder-27b-gap.ck 2>&1); \
	  [ "$$d27gap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "decoder-27b gap: $$d27gap"; exit 1; }; \
	  echo "decoder-27b gap: form/decoder-27b.ck owns FLOOR decoder-27b leftover not-yet (seed-state-across-streams-match/form-block-greedy-widths-match/flash-attn-scheduler-replay-cache/shared-prefix-cuts-metal-alloc); emit refuse-not-yet; decoder-27b-gap-held"; \
	  wsgap=$$(./ck run ground/word-sub-gap.ck 2>&1); \
	  [ "$$wsgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "word-sub gap: $$wsgap"; exit 1; }; \
	  echo "word-sub gap: form/word-sub.ck owns FLOOR word-sub leftover not-yet (form-compiler-attached-252-bytes/fb-18-walker-steps-vs-5-compiled/same-result-id-at-overflow/signed-unsigned-eight-bit-callers); emit refuse-not-yet; word-sub-gap-held"; \
	  gbidgap=$$(./ck run ground/generics-by-id-gap.ck 2>&1); \
	  [ "$$gbidgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "generics-by-id gap: $$gbidgap"; exit 1; }; \
	  echo "generics-by-id gap: form/generics-by-id.ck owns FLOOR generics-by-id leftover not-yet (template-decl-type-args-numeric-app/class-ctor-blueprint-application/recipe-application-called-by-id/typed-cell-nested-mutual-loop); emit refuse-not-yet; generics-by-id-gap-held"; \
	  uogap=$$(./ck run ground/unsigned-order-gap.ck 2>&1); \
	  [ "$$uogap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "unsigned-order gap: $$uogap"; exit 1; }; \
	  echo "unsigned-order gap: form/unsigned-order.ck owns FLOOR unsigned-order leftover not-yet (four-unsigned-order-share-nums-cmp/unsigned-order-1296-pairs-agree/compile-before-after-order-match/u64-two63-above-two63-minus-one); emit refuse-not-yet; unsigned-order-gap-held"; \
	  cbgap=$$(./ck run ground/cell-bytes-gap.ck 2>&1); \
	  [ "$$cbgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "cell-bytes gap: $$cbgap"; exit 1; }; \
	  echo "cell-bytes gap: form/cell-bytes.ck owns FLOOR cell-bytes leftover not-yet (take-room-under-blueprint/load-store-width-1-2-4-8/room-head-names-blueprint-writer/fixed-width-survives-failed-write); emit refuse-not-yet; cell-bytes-gap-held"; \
	  fogap=$$(./ck run ground/floats-one-gap.ck 2>&1); \
	  [ "$$fogap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "floats-one gap: $$fogap"; exit 1; }; \
	  echo "floats-one gap: form/floats-one.ck owns FLOOR floats-one leftover not-yet (float-ops-from-sign-sig-power/round-nearest-even-by-encoder/sweep-match-hardware-bit-for-bit/bfloat-e5m2-e4m3-round-back); emit refuse-not-yet; floats-one-gap-held"; \
	  fmgap=$$(./ck run ground/fn-machine-gap.ck 2>&1); \
	  [ "$$fmgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "fn-machine gap: $$fmgap"; exit 1; }; \
	  echo "fn-machine gap: form/fn-machine.ck owns FLOOR fn-machine leftover not-yet (first-call-asks-compiler-aarch64/knowledge-as-rows-templates-casts/params-locals-unboxed-registers/decline-or-fault-leaves-frames); emit refuse-not-yet; fn-machine-gap-held"; \
	  olgap=$$(./ck run ground/one-leaf-gap.ck 2>&1); \
	  [ "$$olgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "one-leaf gap: $$olgap"; exit 1; }; \
	  echo "one-leaf gap: form/one-leaf.ck owns FLOOR one-leaf leftover not-yet (decl-compiles-with-callees/call-is-branch-between-decls/mutual-entries-stay-machine-code/redecl-forces-recompile-next-call); emit refuse-not-yet; one-leaf-gap-held"; \
	  fagap=$$(./ck run ground/frames-agree-gap.ck 2>&1); \
	  [ "$$fagap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "frames-agree gap: $$fagap"; exit 1; }; \
	  echo "frames-agree gap: form/frames-agree.ck owns FLOOR frames-agree leftover not-yet (compiled-agrees-frames-37822/ops-casts-edges-none-differ/machine-answers-or-declines/slot-value-one-recipe-both-sides); emit refuse-not-yet; frames-agree-gap-held"; \
	  ecgap=$$(./ck run ground/encoder-cmp-gap.ck 2>&1); \
	  [ "$$ecgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "encoder-cmp gap: $$ecgap"; exit 1; }; \
	  echo "encoder-cmp gap: form/encoder-cmp.ck owns FLOOR encoder-cmp leftover not-yet (arm-package-fields-formats-encodings/sweep-edges-conditions-operands/encodings-same-refuse-fault-agree/kept-under-encoding-and-instruction); emit refuse-not-yet; encoder-cmp-gap-held"; \
	  ccgap=$$(./ck run ground/compiler-cmp-gap.ck 2>&1); \
	  [ "$$ccgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "compiler-cmp gap: $$ccgap"; exit 1; }; \
	  echo "compiler-cmp gap: form/compiler-cmp.ck owns FLOOR compiler-cmp leftover not-yet (compile-package-records-lowerings/agreement-sweep-same-code-or-decline/quoted-mutual-unknown-same-note/specialized-templates-fewer-steps); emit refuse-not-yet; compiler-cmp-gap-held"; \
	  lggap=$$(./ck run ground/lang-graph-gap.ck 2>&1); \
	  [ "$$lggap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "lang-graph gap: $$lggap"; exit 1; }; \
	  echo "lang-graph gap: form/lang-graph.ck owns FLOOR lang-graph leftover not-yet (go-bml-byte-literals-round-trip/frozen-nodes-preserve-composites/shared-children-kept/nums-portable-ground-holds); emit refuse-not-yet; lang-graph-gap-held"; \
	  bcgap=$$(./ck run ground/bml-cursor-gap.ck 2>&1); \
	  [ "$$bcgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "bml-cursor gap: $$bcgap"; exit 1; }; \
	  echo "bml-cursor gap: form/bml-cursor.ck owns FLOOR bml-cursor leftover not-yet (alt-retries-emoji-newline/cut-pos-2-stop-pos-1/thesis-vs-form-bml-subtract/angelic-bml-trees-round-trip); emit refuse-not-yet; bml-cursor-gap-held"; \
	  flgap=$$(./ck run ground/five-langs-gap.ck 2>&1); \
	  [ "$$flgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "five-langs gap: $$flgap"; exit 1; }; \
	  echo "five-langs gap: form/five-langs.ck owns FLOOR five-langs leftover not-yet (write-projects-five-languages/writer-reads-back-bml/seed-runs-rebuilt-recipes/collection-init-free-calls-unread); emit refuse-not-yet; five-langs-gap-held"; \
	  tpgap=$$(./ck run ground/twelve-pkgs-gap.ck 2>&1); \
	  [ "$$tpgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "twelve-pkgs gap: $$tpgap"; exit 1; }; \
	  echo "twelve-pkgs gap: form/twelve-pkgs.ck owns FLOOR twelve-pkgs leftover not-yet (twelve-pkgs-write-five-langs/java-errors-no-more-than-prior/named-params-refuse-unnamed/docs-refuse-undocumented); emit refuse-not-yet; twelve-pkgs-gap-held"; \
	  kpgap=$$(./ck run ground/kind-prove-gap.ck 2>&1); \
	  [ "$$kpgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "kind-prove gap: $$kpgap"; exit 1; }; \
	  echo "kind-prove gap: form/kind-prove.ck owns FLOOR kind-prove leftover not-yet (kind-infer-from-literals-ops/kinds-stored-tighter-rows/write-text-applies-before-writer/kind-check-plants-refused); emit refuse-not-yet; kind-prove-gap-held"; \
	  bpgap=$$(./ck run ground/blueprints-gap.ck 2>&1); \
	  [ "$$bpgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "blueprints gap: $$bpgap"; exit 1; }; \
	  echo "blueprints gap: form/blueprints.ck owns FLOOR blueprints leftover not-yet (meta-blueprint-b-object-self/members-with-kinds-lists/blueprint-check-28035-none-differ/computed-blueprint-unchecked-at-make); emit refuse-not-yet; blueprints-gap-held"; \
	  cwgap=$$(./ck run ground/closed-world-gap.ck 2>&1); \
	  [ "$$cwgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "closed-world gap: $$cwgap"; exit 1; }; \
	  echo "closed-world gap: form/closed-world.ck owns FLOOR closed-world leftover not-yet (eighty-packages-closed-scope/declared-params-proved-by-calls/every-field-has-reason-row/conflicts-twenty-four-stored); emit refuse-not-yet; closed-world-gap-held"; \
	  eggap=$$(./ck run ground/entry-guard-gap.ck 2>&1); \
	  [ "$$eggap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "entry-guard gap: $$eggap"; exit 1; }; \
	  echo "entry-guard gap: form/entry-guard.ck owns FLOOR entry-guard leftover not-yet (entry-guard-wraps-functions/entry-tests-before-body/result-check-at-answer/surprise-go-on-notes); emit refuse-not-yet; entry-guard-gap-held"; \
	  kogap=$$(./ck run ground/kind-observe-gap.ck 2>&1); \
	  [ "$$kogap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "kind-observe gap: $$kogap"; exit 1; }; \
	  echo "kind-observe gap: form/kind-observe.ck owns FLOOR kind-observe leftover not-yet (observe-rebinds-from-outside/note-arg-and-answer-kinds/owed-params-paid-in-run/methods-not-bound-by-name); emit refuse-not-yet; kind-observe-gap-held"; \
	  trgap=$$(./ck run ground/ts-runtime-gap.ck 2>&1); \
	  [ "$$trgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "ts-runtime gap: $$trgap"; exit 1; }; \
	  echo "ts-runtime gap: form/ts-runtime.ck owns FLOOR ts-runtime leftover not-yet (runtime-writes-form-ts/deno-check-error-budget/any-kinds-counted-not-rising/seven-modules-fail-load); emit refuse-not-yet; ts-runtime-gap-held"; \
	  tsgap=$$(./ck run ground/ts-siblings-gap.ck 2>&1); \
	  [ "$$tsgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "ts-siblings gap: $$tsgap"; exit 1; }; \
	  echo "ts-siblings gap: form/ts-siblings.ck owns FLOOR ts-siblings leftover not-yet (module-import-from-siblings/runtime-brings-from-nodes/fourteen-modules-load-deno/deno-check-28-error-budget); emit refuse-not-yet; ts-siblings-gap-held"; \
	  tegap=$$(./ck run ground/ts-encoder-gap.ck 2>&1); \
	  [ "$$tegap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "ts-encoder gap: $$tegap"; exit 1; }; \
	  echo "ts-encoder gap: form/ts-encoder.ck owns FLOOR ts-encoder leftover not-yet (independent-encoder-resolver-agree/alphabet-edges-and-scalars/11988-cases-none-differ/nine-modules-no-ref-answers); emit refuse-not-yet; ts-encoder-gap-held"; \
	  grgap=$$(./ck run ground/go-runtime-gap.ck 2>&1); \
	  [ "$$grgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "go-runtime gap: $$grgap"; exit 1; }; \
	  echo "go-runtime gap: form/go-runtime.ck owns FLOOR go-runtime leftover not-yet (lang-go-rows-and-runtime-prefix/runtime-go-writes-form-go/11996-cases-none-differ/wrong-programs-found-build-clean); emit refuse-not-yet; go-runtime-gap-held"; \
	  rrgap=$$(./ck run ground/rust-runtime-gap.ck 2>&1); \
	  [ "$$rrgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "rust-runtime gap: $$rrgap"; exit 1; }; \
	  echo "rust-runtime gap: form/rust-runtime.ck owns FLOOR rust-runtime leftover not-yet (lang-rust-rows-and-runtime-prefix/runtime-rust-writes-form-rs/11996-cases-none-differ/wrong-programs-found-build-clean); emit refuse-not-yet; rust-runtime-gap-held"; \
	  ltgap=$$(./ck run ground/layer-thunk-gap.ck 2>&1); \
	  [ "$$ltgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "layer-thunk gap: $$ltgap"; exit 1; }; \
	  echo "layer-thunk gap: form/layer-thunk.ck owns FLOOR layer-thunk leftover not-yet (install-as-layer-thunk/three-langs-mark-run-seal/java-layer-faults-name/bml-block-no-by-name-row); emit refuse-not-yet; layer-thunk-gap-held"; \
	  iegap=$$(./ck run ground/independent-evaluate-gap.ck 2>&1); \
	  [ "$$iegap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "independent-evaluate gap: $$iegap"; exit 1; }; \
	  echo "independent-evaluate gap: form/independent-evaluate.ck owns FLOOR independent-evaluate leftover not-yet (evaluate-package-every-language/walker-machine-as-nodes/ts-go-rust-byte-for-byte/independent-deep-million-frames); emit refuse-not-yet; independent-evaluate-gap-held"; \
	  swgap=$$(./ck run ground/surface-word-gap.ck 2>&1); \
	  [ "$$swgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "surface-word gap: $$swgap"; exit 1; }; \
	  echo "surface-word gap: form/surface-word.ck owns FLOOR surface-word leftover not-yet (surface-lazy-lowers-in-place/no-row-faults-at-once/surface-fits-and-headed/surfacearity-wrong-planted); emit refuse-not-yet; surface-word-gap-held"; \
	  begap=$$(./ck run ground/between-evaluator-gap.ck 2>&1); \
	  [ "$$begap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "between-evaluator gap: $$begap"; exit 1; }; \
	  echo "between-evaluator gap: form/between-evaluator.ck owns FLOOR between-evaluator leftover not-yet (unbound-faults-as-walker/kind-entry-by-coordinate/data-entry-ladder-not-rows/planted-wrong-reason-langs); emit refuse-not-yet; between-evaluator-gap-held"; \
	  fggap=$$(./ck run ground/fresh-grader-gap.ck 2>&1); \
	  [ "$$fggap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "fresh-grader gap: $$fggap"; exit 1; }; \
	  echo "fresh-grader gap: form/fresh-grader.ck owns FLOOR fresh-grader leftover not-yet (fresh-grader-unread/write-offer-langs-missing/rust-part-from-clone/grade-table-stale); emit refuse-not-yet; fresh-grader-gap-held"; \
	  cbgap=$$(./ck run ground/compiler-brief-gap.ck 2>&1); \
	  [ "$$cbgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "compiler-brief gap: $$cbgap"; exit 1; }; \
	  echo "compiler-brief gap: form/compiler-brief.ck owns FLOOR compiler-brief leftover not-yet (brief-plan-rest-unmade/seed-recompile-leaves-each-start/cold-first-compile-2-4s/warm-image-after-10ms); emit refuse-not-yet; compiler-brief-gap-held"; \
	  bhgap=$$(./ck run ground/bench-hold-gap.ck 2>&1); \
	  [ "$$bhgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "bench-hold gap: $$bhgap"; exit 1; }; \
	  echo "bench-hold gap: form/bench-hold.ck owns FLOOR bench-hold leftover not-yet (round-counts-unheld/walker-c-count-unpinned/header-plant-misses-leaf/step-cost-rows-missing); emit refuse-not-yet; bench-hold-gap-held"; \
	  fagap=$$(./ck run ground/falls-arg-gap.ck 2>&1); \
	  [ "$$fagap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "falls-arg gap: $$fagap"; exit 1; }; \
	  echo "falls-arg gap: form/falls-arg.ck owns FLOOR falls-arg leftover not-yet (emit-moved-in-rebuilds-arg/emit-argn-zero-mismatch/walk-ret-span-falls/literal-args-ten-fall); emit refuse-not-yet; falls-arg-gap-held"; \
	  s1gap=$$(./ck run ground/sample-128-gap.ck 2>&1); \
	  [ "$$s1gap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "sample-128 gap: $$s1gap"; exit 1; }; \
	  echo "sample-128 gap: form/sample-128.ck owns FLOOR sample-128 leftover not-yet (sample-states-cap-128/not-every-return-restore/sampler-frames-in-copy/answer-only-leaf-compare); emit refuse-not-yet; sample-128-gap-held"; \
	  pairgap=$$(./ck run ground/reg-pairs-gap.ck 2>&1); \
	  [ "$$pairgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "reg-pairs gap: $$pairgap"; exit 1; }; \
	  echo "reg-pairs gap: form/reg-pairs.ck owns FLOOR reg-pairs leftover not-yet (nine-reg-pairs-saved/lean-hash-byte-loop/word-wise-hash-missing/marks-commit-still-c); emit refuse-not-yet; reg-pairs-gap-held"; \
	  fheatgap=$$(./ck run ground/folder-heat-gap.ck 2>&1); \
	  [ "$$fheatgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "folder-heat gap: $$fheatgap"; exit 1; }; \
	  echo "folder-heat gap: form/folder-heat.ck owns FLOOR folder-heat leftover not-yet (stage-compiles-by-lacking-rows/delivery-1s-walk-skew/reader-third-run-blowup/compiler-at-446th); emit refuse-not-yet; folder-heat-gap-held"; \
	  fcntgap=$$(./ck run ground/fail-count-gap.ck 2>&1); \
	  [ "$$fcntgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "fail-count gap: $$fcntgap"; exit 1; }; \
	  echo "fail-count gap: form/fail-count.ck owns FLOOR fail-count leftover not-yet (empty-reclaim-dominates/rise-opening-cutto-hot/find-vs-commit-cycles/kind-check-form-7-35pct); emit refuse-not-yet; fail-count-gap-held"; \
	  mflowgap=$$(./ck run ground/member-flow-gap.ck 2>&1); \
	  [ "$$mflowgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "member-flow gap: $$mflowgap"; exit 1; }; \
	  echo "member-flow gap: form/member-flow.ck owns FLOOR member-flow leftover not-yet (member-flows-uncounted/page-marks-still-static/pend-code-statics/c-2998-unmoved); emit refuse-not-yet; member-flow-gap-held"; \
	  ploopgap=$$(./ck run ground/probe-loop-gap.ck 2>&1); \
	  [ "$$ploopgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "probe-loop gap: $$ploopgap"; exit 1; }; \
	  echo "probe-loop gap: form/probe-loop.ck owns FLOOR probe-loop leftover not-yet (loop-needs-ck-no-boot/walked-17k-per-element/compile-pass-to-75g/area-unmoved-this-step); emit refuse-not-yet; probe-loop-gap-held"; \
	  pdoorgap=$$(./ck run ground/page-doors-gap.ck 2>&1); \
	  [ "$$pdoorgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "page-doors gap: $$pdoorgap"; exit 1; }; \
	  echo "page-doors gap: form/page-doors.ck owns FLOOR page-doors leftover not-yet (memcpy-door-untried/mmap-door-untried/pages-by-megabyte/eighth-reg-ask-ready); emit refuse-not-yet; page-doors-gap-held"; \
	  entrestgap=$$(./ck run ground/entry-rest-gap.ck 2>&1); \
	  [ "$$entrestgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "entry-rest gap: $$entrestgap"; exit 1; }; \
	  echo "entry-rest gap: form/entry-rest.ck owns FLOOR entry-rest leftover not-yet (java-write-probe-flat/same-bytes-three-rounds/cell-leaf-one-line-only/emitter-still-missing); emit refuse-not-yet; entry-rest-gap-held"; \
	  layrestgap=$$(./ck run ground/layout-rest-gap.ck 2>&1); \
	  [ "$$layrestgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "layout-rest gap: $$layrestgap"; exit 1; }; \
	  echo "layout-rest gap: form/layout-rest.ck owns FLOOR layout-rest leftover not-yet (status-rows-from-46-c-lines/plus-two-3461m-delta/plan-by-area-replaced/entry-cost-blocks-large-area); emit refuse-not-yet; layout-rest-gap-held"; \
	  doorrestgap=$$(./ck run ground/door-rest-gap.ck 2>&1); \
	  [ "$$doorrestgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "door-rest gap: $$doorrestgap"; exit 1; }; \
	  echo "door-rest gap: form/door-rest.ck owns FLOOR door-rest leftover not-yet (door-stands-no-c-line/memory-area-zero-address/peek-poke-unneeded/doors-table-20-of-32); emit refuse-not-yet; door-rest-gap-held"; \
	  leafrestgap=$$(./ck run ground/leaf-rest-gap.ck 2>&1); \
	  [ "$$leafrestgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "leaf-rest gap: $$leafrestgap"; exit 1; }; \
	  echo "leaf-rest gap: form/leaf-rest.ck owns FLOOR leaf-rest leftover not-yet (ask-nothing-253m-both/flows-under-0.05pct/delivery-clock-parity/ledger-files-agree-side-by-side); emit refuse-not-yet; leaf-rest-gap-held"; \
	  sweeprestgap=$$(./ck run ground/sweep-rest-gap.ck 2>&1); \
	  [ "$$sweeprestgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "sweep-rest gap: $$sweeprestgap"; exit 1; }; \
	  echo "sweep-rest gap: form/sweep-rest.ck owns FLOOR sweep-rest leftover not-yet (row-costs-0.14m-through-door/library-start-8.9m/attach-7.4m-name-lookup/cost-in-library-not-rows); emit refuse-not-yet; sweep-rest-gap-held"; \
	  sphasegap=$$(./ck run ground/start-phase-gap.ck 2>&1); \
	  [ "$$sphasegap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "start-phase gap: $$sphasegap"; exit 1; }; \
	  echo "start-phase gap: form/start-phase.ck owns FLOOR start-phase leftover not-yet (image-enter-17k-median/chooser-two-thirds-first-run/start-files-150m-dozen/unbound-loops-43m-third); emit refuse-not-yet; start-phase-gap-held"; \
	  strestgap=$$(./ck run ground/start-rest-gap.ck 2>&1); \
	  [ "$$strestgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "start-rest gap: $$strestgap"; exit 1; }; \
	  echo "start-rest gap: form/start-rest.ck owns FLOOR start-rest leftover not-yet (none-claims-79-75-75s/fewest-steps-1000-to-200/steady-clock-not-walked/save-cost-8ms-unchanged); emit refuse-not-yet; start-rest-gap-held"; \
	  foldrestgap=$$(./ck run ground/folder-rest-gap.ck 2>&1); \
	  [ "$$foldrestgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "folder-rest gap: $$foldrestgap"; exit 1; }; \
	  echo "folder-rest gap: form/folder-rest.ck owns FLOOR folder-rest leftover not-yet (old-key-stage-recipes-only/old-key-stage-groups-attach/image-folder-240-of-256mb/longest-unused-image-drop); emit refuse-not-yet; folder-rest-gap-held"; \
	  cstepsgap=$$(./ck run ground/credit-steps-gap.ck 2>&1); \
	  [ "$$cstepsgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "credit-steps gap: $$cstepsgap"; exit 1; }; \
	  echo "credit-steps gap: form/credit-steps.ck owns FLOOR credit-steps leftover not-yet (ledger-omits-start-steps/taken-92-unvouched-attach/base-leaf-entry-fixes-trust/credit-costs-no-win); emit refuse-not-yet; credit-steps-gap-held"; \
	  writerestgap=$$(./ck run ground/write-rest-gap.ck 2>&1); \
	  [ "$$writerestgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "write-rest gap: $$writerestgap"; exit 1; }; \
	  echo "write-rest gap: form/write-rest.ck owns FLOOR write-rest leftover not-yet (plant-vouches-own-kept-files/chooser-runs-not-totalled/saves-per-process-region/flow-counts-image-files); emit refuse-not-yet; write-rest-gap-held"; \
	  undrestgap=$$(./ck run ground/undecided-rest-gap.ck 2>&1); \
	  [ "$$undrestgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "undecided-rest gap: $$undrestgap"; exit 1; }; \
	  echo "undecided-rest gap: form/undecided-rest.ck owns FLOOR undecided-rest leftover not-yet (files-without-a-row-query/node-files-not-stored-query/planted-kinds-named-in-check/inventory-counts-by-kind); emit refuse-not-yet; undecided-rest-gap-held"; \
	  helprestgap=$$(./ck run ground/helper-rest-gap.ck 2>&1); \
	  [ "$$helprestgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "helper-rest gap: $$helprestgap"; exit 1; }; \
	  echo "helper-rest gap: form/helper-rest.ck owns FLOOR helper-rest leftover not-yet (mint-next-below-2-20/mint-dedupe-twice-words/replace-refuse-multi-old/words-lacking-and-twice-asks); emit refuse-not-yet; helper-rest-gap-held"; \
	  asknodesgap=$$(./ck run ground/ask-nodes-gap.ck 2>&1); \
	  [ "$$asknodesgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "ask-nodes gap: $$asknodesgap"; exit 1; }; \
	  echo "ask-nodes gap: form/ask-nodes.ck owns FLOOR ask-nodes leftover not-yet (query-package-in-form/make-ask-save-queries/reflect-on-blueprint-recipe/emit-instance-and-written); emit refuse-not-yet; ask-nodes-gap-held"; \
	  seeinggap=$$(./ck run ground/seeing-gap.ck 2>&1); \
	  [ "$$seeinggap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "seeing gap: $$seeinggap"; exit 1; }; \
	  echo "seeing gap: form/seeing.ck owns FLOOR seeing leftover not-yet (region-describes-itself/framebuffer-as-profiler/being-seen-costs-little/layout-does-not-follow-allowance); emit refuse-not-yet; seeing-gap-held"; \
	  seeingrestgap=$$(./ck run ground/seeing-rest-gap.ck 2>&1); \
	  [ "$$seeingrestgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "seeing-rest gap: $$seeingrestgap"; exit 1; }; \
	  echo "seeing-rest gap: form/seeing-rest.ck owns FLOOR seeing-rest leftover not-yet (one-allowance-covers-runtime/stack-executable-count-toward/live-check-recovers-32mib/named-run-readable-after-exit); emit refuse-not-yet; seeing-rest-gap-held"; \
	  writinggap=$$(./ck run ground/writing-gap.ck 2>&1); \
	  [ "$$writinggap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "writing gap: $$writinggap"; exit 1; }; \
	  echo "writing gap: form/writing.ck owns FLOOR writing leftover not-yet (lens-reads-own-definition/names-lie-beside-nodes/objects-share-ancestor-shape/slot-outside-view-refused); emit refuse-not-yet; writing-gap-held"; \
	  writingrestgap=$$(./ck run ground/writing-rest-gap.ck 2>&1); \
	  [ "$$writingrestgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "writing-rest gap: $$writingrestgap"; exit 1; }; \
	  echo "writing-rest gap: form/writing-rest.ck owns FLOOR writing-rest leftover not-yet (lazy-bound-handed-answers/step-in-activation-of-computed/emitter-trusted-own-name/all-drops-nothing-undoes); emit refuse-not-yet; writing-rest-gap-held"; \
	  modelcontgap=$$(./ck run ground/model-continue-gap.ck 2>&1); \
	  [ "$$modelcontgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "model-continue gap: $$modelcontgap"; exit 1; }; \
	  echo "model-continue gap: form/model-continue.ck owns FLOOR model-continue leftover not-yet (small-model-continues-tool-result/categorical-check-image-nine/separate-process-reads-fitted/sibling-continuation-fails-compare); emit refuse-not-yet; model-continue-gap-held"; \
	  lggufgap=$$(./ck run ground/local-gguf-gap.ck 2>&1); \
	  [ "$$lggufgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "local-gguf gap: $$lggufgap"; exit 1; }; \
	  echo "local-gguf gap: form/local-gguf.ck owns FLOOR local-gguf leftover not-yet (local-gguf-translation-defaults-27b/nums-follows-prior-review-delivery/four-fresh-both-cells-accept-27b/three-3b-changed-route-corrected); emit refuse-not-yet; local-gguf-gap-held"; \
	  twolangsgap=$$(./ck run ground/two-langs-gap.ck 2>&1); \
	  [ "$$twolangsgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "two-langs gap: $$twolangsgap"; exit 1; }; \
	  echo "two-langs gap: form/two-langs.ck owns FLOOR two-langs leftover not-yet (numeric-conversation-two-languages/five-contexts-restore-encoder-bytes/ten-id-fr-decodes-match-tokens/keep-turns-separate-recover-omitted); emit refuse-not-yet; two-langs-gap-held"; \
	  sktembedgap=$$(./ck run ground/sanskrit-embed-gap.ck 2>&1); \
	  [ "$$sktembedgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "sanskrit-embed gap: $$sktembedgap"; exit 1; }; \
	  echo "sanskrit-embed gap: form/sanskrit-embed.ck owns FLOOR sanskrit-embed leftover not-yet (structured-meanings-predict-sanskrit-embed/local-3b-training-vectors-giving-fruit/fitted-encoder-retrieves-withheld-orders/open-text-gguf-one-of-seven-match); emit refuse-not-yet; sanskrit-embed-gap-held"; \
	  sepreadgap=$$(./ck run ground/sep-readings-gap.ck 2>&1); \
	  [ "$$sepreadgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "sep-readings gap: $$sepreadgap"; exit 1; }; \
	  echo "sep-readings gap: form/sep-readings.ck owns FLOOR sep-readings leftover not-yet (separate-local-readings-check-translated/passage-isolation-observation-both-ways/controlled-refusal-reversal-detected/cross-turn-reader-offline-verifier-hold); emit refuse-not-yet; sep-readings-gap-held"; \
	  grphlinksgap=$$(./ck run ground/graph-links-gap.ck 2>&1); \
	  [ "$$grphlinksgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "graph-links gap: $$grphlinksgap"; exit 1; }; \
	  echo "graph-links gap: form/graph-links.ck owns FLOOR graph-links leftover not-yet (local-model-follow-permitted-graph-links/four-fresh-questions-choose-links/full-two-link-neighborhood-three-facts/fourth-fact-unavailable-both-cells); emit refuse-not-yet; graph-links-gap-held"; \
	  crosslanggap=$$(./ck run ground/cross-lang-gap.ck 2>&1); \
	  [ "$$crosslanggap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "cross-lang gap: $$crosslanggap"; exit 1; }; \
	  echo "cross-lang gap: form/cross-lang.ck owns FLOOR cross-lang leftover not-yet (cross-language-discovery-replay-challenge/local-3b-sixteen-of-twenty-equivalent-pairs/complete-set-matched-one-reference/combine-studies-sixty-five-disagreements); emit refuse-not-yet; cross-lang-gap-held"; \
	  twovoicesgap=$$(./ck run ground/two-voices-gap.ck 2>&1); \
	  [ "$$twovoicesgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "two-voices gap: $$twovoicesgap"; exit 1; }; \
	  echo "two-voices gap: form/two-voices.ck owns FLOOR two-voices leftover not-yet (two-voices-share-authored-event/cup-passes-rani-to-mira-roles/witnessed-gesture-motives-attributed/local-3b-greeting-replay-verify); emit refuse-not-yet; two-voices-gap-held"; \
	  sktrecipegap=$$(./ck run ground/skt-recipe-gap.ck 2>&1); \
	  [ "$$sktrecipegap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "skt-recipe gap: $$sktrecipegap"; exit 1; }; \
	  echo "skt-recipe gap: form/skt-recipe.ck owns FLOOR skt-recipe leftover not-yet (sanskrit-word-runs-contextual-recipe/attributed-turn-speaker-addressee-place-day/tomorrow-missing-day-keeps-spelling/quoted-speaker-day-plus-one); emit refuse-not-yet; skt-recipe-gap-held"; \
	  bilingrantgap=$$(./ck run ground/bilingual-grant-gap.ck 2>&1); \
	  [ "$$bilingrantgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "bilingual-grant gap: $$bilingrantgap"; exit 1; }; \
	  echo "bilingual-grant gap: form/bilingual-grant.ck owns FLOOR bilingual-grant leftover not-yet (bilingual-reading-shared-exact-grant/we-may-share-four-readings/exclusive-kami-boleh-berbagi-stream/sibling-writer-claim-caught); emit refuse-not-yet; bilingual-grant-gap-held"; \
	  locinboxgap=$$(./ck run ground/local-inbox-gap.ck 2>&1); \
	  [ "$$locinboxgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "local-inbox gap: $$locinboxgap"; exit 1; }; \
	  echo "local-inbox gap: form/local-inbox.ck owns FLOOR local-inbox leftover not-yet (two-local-roles-disagree-authorized-letter/inclusive-listener-exclusive-speaker/publish-after-owner-grant-invite/race-one-accept-seven-replay); emit refuse-not-yet; local-inbox-gap-held"; \
	  recvbrokergap=$$(./ck run ground/recv-broker-gap.ck 2>&1); \
	  [ "$$recvbrokergap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "recv-broker gap: $$recvbrokergap"; exit 1; }; \
	  echo "recv-broker gap: form/recv-broker.ck owns FLOOR recv-broker leftover not-yet (receiving-broker-attest-across-machines/linux-guest-signed-invitation/signed-grant-137-byte-letter/macos-verified-591-byte-receipt); emit refuse-not-yet; recv-broker-gap-held"; \
	  brkknowsgap=$$(./ck run ground/broker-knows-gap.ck 2>&1); \
	  [ "$$brkknowsgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "broker-knows gap: $$brkknowsgap"; exit 1; }; \
	  echo "broker-knows gap: form/broker-knows.ck owns FLOOR broker-knows leftover not-yet (broker-knows-depends-on-controls-reached/withdrawal-refused-disconnected-peer-delivery/highest-observed-time-stopped-rollback/witness-retained-latest-revisions-stopped-superseded); emit refuse-not-yet; broker-knows-gap-held"; \
	  seedtraingap=$$(./ck run ground/seed-train-gap.ck 2>&1); \
	  [ "$$seedtraingap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "seed-train gap: $$seedtraingap"; exit 1; }; \
	  echo "seed-train gap: form/seed-train.ck owns FLOOR seed-train leftover not-yet (seed-trains-own-causal-language-model/eighteen-sentences-trained-15-token-model/six-withheld-adj-noun-verb-end-token/scalar-implementation-matched-fitted-weights); emit refuse-not-yet; seed-train-gap-held"; \
	  recpconsumegap=$$(./ck run ground/recipe-consume-gap.ck 2>&1); \
	  [ "$$recpconsumegap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "recipe-consume gap: $$recpconsumegap"; exit 1; }; \
	  echo "recipe-consume gap: form/recipe-consume.ck owns FLOOR recipe-consume leftover not-yet (resident-3b-consumed-form-recipe-result/subtraction-token-20-to-22-changed-prediction/prediction-14-to-56012/local-decoder-reproduced-seed-run-gguf); emit refuse-not-yet; recipe-consume-gap-held"; \
	  resstatesgap=$$(./ck run ground/resident-states-gap.ck 2>&1); \
	  [ "$$resstatesgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "resident-states gap: $$resstatesgap"; exit 1; }; \
	  echo "resident-states gap: form/resident-states.ck owns FLOOR resident-states leftover not-yet (resident-3b-reads-texts-gives-final-state/eight-texts-one-position-eight-streams/next-token-and-3072-normed-final-state/llama-cpp-match-within-0-05-nearer-own); emit refuse-not-yet; resident-states-gap-held"; \
	  tonestancegap=$$(./ck run ground/tone-stance-gap.ck 2>&1); \
	  [ "$$tonestancegap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "tone-stance gap: $$tonestancegap"; exit 1; }; \
	  echo "tone-stance gap: form/tone-stance.ck owns FLOOR tone-stance leftover not-yet (text-stance-currents-from-model-states/tone-stance-learns-anchor-directions/tone-states-with-over-away-under/tone-currents-eight-beside-plain-telling); emit refuse-not-yet; tone-stance-gap-held"; \
	  tonespecgap=$$(./ck run ground/tone-spectrum-gap.ck 2>&1); \
	  [ "$$tonespecgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "tone-spectrum gap: $$tonespecgap"; exit 1; }; \
	  echo "tone-spectrum gap: form/tone-spectrum.ck owns FLOOR tone-spectrum leftover not-yet (currents-held-against-whole-dictionary-gpu/tone-spectrum-logits-row-lookup-seeds/principal-axes-named-by-end-words/leave-out-stability-currents-apart-from-chance); emit refuse-not-yet; tone-spectrum-gap-held"; \
	  wrongadapgap=$$(./ck run ground/wrong-adapter-gap.ck 2>&1); \
	  [ "$$wrongadapgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "wrong-adapter gap: $$wrongadapgap"; exit 1; }; \
	  echo "wrong-adapter gap: form/wrong-adapter.ck owns FLOOR wrong-adapter leftover not-yet (better-token-loss-alone-selects-wrong-adapter/two-fitted-adapters-failed-both-owners/unchanged-model-codebook-owner-statement/sixteen-of-eighteen-fresh-pairs-succeeded); emit refuse-not-yet; wrong-adapter-gap-held"; \
	  teachwithgap=$$(./ck run ground/teach-withhold-gap.ck 2>&1); \
	  [ "$$teachwithgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "teach-withhold gap: $$teachwithgap"; exit 1; }; \
	  echo "teach-withhold gap: form/teach-withhold.ck owns FLOOR teach-withhold leftover not-yet (owner-grants-teaching-withholds-fitted-artifact/consumer-needs-round-grant-compare-bytes/first-3b-grant-left-selection-empty-held-eval/false-claim-corrected-retained-original-wording); emit refuse-not-yet; teach-withhold-gap-held"; \
	  fcstovergap=$$(./ck run ground/forecast-overturn-gap.ck 2>&1); \
	  [ "$$fcstovergap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "forecast-overturn gap: $$fcstovergap"; exit 1; }; \
	  echo "forecast-overturn gap: form/forecast-overturn.ck owns FLOOR forecast-overturn leftover not-yet (observed-event-overturns-forecast-changes-next/instrument-contradicted-preferred-rule-seq-11/fresh-process-retained-forecast-bytes-errors/next-reading-confirmed-newly-preferred-rule); emit refuse-not-yet; forecast-overturn-gap-held"; \
	  spokenturnsgap=$$(./ck run ground/spoken-turns-gap.ck 2>&1); \
	  [ "$$spokenturnsgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "spoken-turns gap: $$spokenturnsgap"; exit 1; }; \
	  echo "spoken-turns gap: form/spoken-turns.ck owns FLOOR spoken-turns leftover not-yet (recipient-assembled-two-spoken-turns-after-correction/withdraw-first-indonesian-offer-out-of-stream/both-roles-accepted-correction/pcm-transcription-english-and-corrected-indonesian); emit refuse-not-yet; spoken-turns-gap-held"; \
	  graphholdsgap=$$(./ck run ground/graph-holds-gap.ck 2>&1); \
	  [ "$$graphholdsgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "graph-holds gap: $$graphholdsgap"; exit 1; }; \
	  echo "graph-holds gap: form/graph-holds.ck owns FLOOR graph-holds leftover not-yet (the-graph-holds/kg-check-reports-structural-errors-warnings/kg-check-reports-claims-review-state/sibling-experiments-are-behavioral-comparisons); emit refuse-not-yet; graph-holds-gap-held"; \
	  samedelivgap=$$(./ck run ground/same-delivery-gap.ck 2>&1); \
	  [ "$$samedelivgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "same-delivery gap: $$samedelivgap"; exit 1; }; \
	  echo "same-delivery gap: form/same-delivery.ck owns FLOOR same-delivery leftover not-yet (same-delivery-and-evidence-boundaries/support-these-observed-runs/question-observation-table/thirteen-observed-run-rows); emit refuse-not-yet; same-delivery-gap-held"; \
	  offercellsgap=$$(./ck run ground/offer-cells-gap.ck 2>&1); \
	  [ "$$offercellsgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "offer-cells gap: $$offercellsgap"; exit 1; }; \
	  echo "offer-cells gap: form/offer-cells.ck owns FLOOR offer-cells leftover not-yet (offer-find-interested-cells/carry-learning-result-back/five-local-cells-path-advertisements/public-form-record-replay-fit); emit refuse-not-yet; offer-cells-gap-held"; \
	  restorerecvgap=$$(./ck run ground/restore-receiver-gap.ck 2>&1); \
	  [ "$$restorerecvgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "restore-receiver gap: $$restorerecvgap"; exit 1; }; \
	  echo "restore-receiver gap: form/restore-receiver.ck owns FLOOR restore-receiver leftover not-yet (restore-old-receiver/release-superseded-grant/time-only-witness-delivers/linux-guest-signed-arrival); emit refuse-not-yet; restore-receiver-gap-held"; \
	  modelrespectgap=$$(./ck run ground/model-respect-gap.ck 2>&1); \
	  [ "$$modelrespectgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "model-respect gap: $$modelrespectgap"; exit 1; }; \
	  echo "model-respect gap: form/model-respect.ck owns FLOOR model-respect leftover not-yet (model-respect-evidence/model-respect-stop-request/local-3b-accepted-false-premise/hosted-identified-superseded-source); emit refuse-not-yet; model-respect-gap-held"; \
	  localconsumergap=$$(./ck run ground/local-consumer-gap.ck 2>&1); \
	  [ "$$localconsumergap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "local-consumer gap: $$localconsumergap"; exit 1; }; \
	  echo "local-consumer gap: form/local-consumer.ck owns FLOOR local-consumer leftover not-yet (locally-trained-reach-consumer/explicit-permission-grant/owned-model-zero-to-six/withdrawal-blocks-fresh-consumer); emit refuse-not-yet; local-consumer-gap-held"; \
	  gaugeuncertgap=$$(./ck run ground/gauge-uncertainty-gap.ck 2>&1); \
	  [ "$$gaugeuncertgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "gauge-uncertainty gap: $$gaugeuncertgap"; exit 1; }; \
	  echo "gauge-uncertainty gap: form/gauge-uncertainty.ck owns FLOOR gauge-uncertainty leftover not-yet (gauge-reading-keeps-uncertainty/two-independent-readers-agree/eight-overlapping-windows/journal-retains-raw-values); emit refuse-not-yet; gauge-uncertainty-gap-held"; \
	  fittedadaptergap=$$(./ck run ground/fitted-adapter-gap.ck 2>&1); \
	  [ "$$fittedadaptergap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "fitted-adapter gap: $$fittedadaptergap"; exit 1; }; \
	  echo "fitted-adapter gap: form/fitted-adapter.ck owns FLOOR fitted-adapter leftover not-yet (fitted-adapter-improves-task/preserve-unrelated-behavior/bind-adapted-decision-caller/withdraw-grant-blocks-fresh-use); emit refuse-not-yet; fitted-adapter-gap-held"; \
	  replacekeygap=$$(./ck run ground/replace-key-gap.ck 2>&1); \
	  [ "$$replacekeygap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "replace-key gap: $$replacekeygap"; exit 1; }; \
	  echo "replace-key gap: form/replace-key.ck owns FLOOR replace-key leftover not-yet (who-can-replace-lost-key/delegate-and-replacement-approve/elm-verifies-four-controls/fresh-consent-delivers-successor); emit refuse-not-yet; replace-key-gap-held"; \
	  recipientpausegap=$$(./ck run ground/recipient-pause-gap.ck 2>&1); \
	  [ "$$recipientpausegap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "recipient-pause gap: $$recipientpausegap"; exit 1; }; \
	  echo "recipient-pause gap: form/recipient-pause.ck owns FLOOR recipient-pause leftover not-yet (recipient-pause-during-word/recover-from-lost-reply/paused-at-thirteen-thousand-frames/two-resumed-complete-bilingual); emit refuse-not-yet; recipient-pause-gap-held"; \
	  meaningpermgap=$$(./ck run ground/meaning-permission-gap.ck 2>&1); \
	  [ "$$meaningpermgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "meaning-permission gap: $$meaningpermgap"; exit 1; }; \
	  echo "meaning-permission gap: form/meaning-permission.ck owns FLOOR meaning-permission leftover not-yet (reader-mistake-meaning-for-permission/labels-private-until-frozen/native-specialist-predicted-permission/broker-requires-owner-signed-grant); emit refuse-not-yet; meaning-permission-gap-held"; \
	  secondlearnergap=$$(./ck run ground/second-learner-gap.ck 2>&1); \
	  [ "$$secondlearnergap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "second-learner gap: $$secondlearnergap"; exit 1; }; \
	  echo "second-learner gap: form/second-learner.ck owns FLOOR second-learner leftover not-yet (same-local-learner-second-task/separate-training-observation-grants/task-specific-lora-six-of-six/tokenizer-change-invalidates-grant); emit refuse-not-yet; second-learner-gap-held"; \
	  freshconsentgap=$$(./ck run ground/fresh-consent-gap.ck 2>&1); \
	  [ "$$freshconsentgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "fresh-consent gap: $$freshconsentgap"; exit 1; }; \
	  echo "fresh-consent gap: form/fresh-consent.ck owns FLOOR fresh-consent leftover not-yet (multilingual-correction-fresh-consent/queued-superseded-position-failed/grant-withdrawn-before-delivery/new-listener-invitation-required); emit refuse-not-yet; fresh-consent-gap-held"; \
	  firstenrollgap=$$(./ck run ground/first-enrollment-gap.ck 2>&1); \
	  [ "$$firstenrollgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "first-enrollment gap: $$firstenrollgap"; exit 1; }; \
	  echo "first-enrollment gap: form/first-enrollment.ck owns FLOOR first-enrollment leftover not-yet (first-enrollment-vs-share-permission/roles-signed-roster-statements/advanced-broker-refused-new-episode/preserved-consent-and-delivered-letter); emit refuse-not-yet; first-enrollment-gap-held"; \
	  indcellsgap=$$(./ck run ground/independent-cells-gap.ck 2>&1); \
	  [ "$$indcellsgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "independent-cells gap: $$indcellsgap"; exit 1; }; \
	  echo "independent-cells gap: form/independent-cells.ck owns FLOOR independent-cells leftover not-yet (two-independent-cells-disagree/keep-private-accounts/signed-pause-stops-delivery/independent-replay-verified-signatures); emit refuse-not-yet; independent-cells-gap-held"; \
	  seednodesgap=$$(./ck run ground/seed-nodes-gap.ck 2>&1); \
	  [ "$$seednodesgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "seed-nodes gap: $$seednodesgap"; exit 1; }; \
	  echo "seed-nodes gap: form/seed-nodes.ck owns FLOOR seed-nodes leftover not-yet (seed-files-bound-by-name/records-read-by-bare-number/shapes-undeclared-in-blueprints/search-walks-blueprint-tree-ladder); emit refuse-not-yet; seed-nodes-gap-held"; \
	  linuximagegap=$$(./ck run ground/linux-image-gap.ck 2>&1); \
	  [ "$$linuximagegap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "linux-image gap: $$linuximagegap"; exit 1; }; \
	  echo "linux-image gap: form/linux-image.ck owns FLOOR linux-image leftover not-yet (no-whole-region-image-enter/content-keyed-start-keep-only/no-elf-build-id/no-dual-crystallize); emit refuse-not-yet; linux-image-gap-held"; \
	  contentkeyedgap=$$(./ck run ground/content-keyed-gap.ck 2>&1); \
	  [ "$$contentkeyedgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "content-keyed gap: $$contentkeyedgap"; exit 1; }; \
	  echo "content-keyed gap: form/content-keyed.ck owns FLOOR content-keyed leftover not-yet (ck-kept-start-leaves/start-keep-nums-load-search/warm-steps-under-half-cold/whole-region-image-apple-only); emit refuse-not-yet; content-keyed-gap-held"; \
	  leftconstgap=$$(./ck run ground/left-const-gap.ck 2>&1); \
	  [ "$$leftconstgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "left-const gap: $$leftconstgap"; exit 1; }; \
	  echo "left-const gap: form/left-const.ck owns FLOOR left-const leftover not-yet (left-const-norm-held-back/overflow-keep-guards/right-const-only-norm-add/peeled-apply-wrong-then-arm); emit refuse-not-yet; left-const-gap-held"; \
	  mgap=$$(./ck run ground/model-node-gap.ck 2>&1); \
	  [ "$$mgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 [#2 6875622d352e31322d6b65726e656c732d68656c64])' ] \
	  || { echo "model-node gap: $$mgap"; exit 1; }; \
	  echo "model-node gap: Unseen package first-experiment Form/FB held (3/3); unseen-node-choice-held; as-cell live-held (cell-live 11/11 holder consume); hub-5.12-kernels-held; Metal host-decode held as model/metal-decode.ck"; \
	  rgap=$$(./ck run ground/model-rate.ck 2>&1); \
	  [ "$$rgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "model-rate: $$rgap"; exit 1; }; \
	  echo "model-rate: hub 5.12.13 four currencies with fuse-not-dispatch (unit attach requires fused kernel); refuse weight/wait/dispatch/unfused; rate-held"; \
	  cgap=$$(./ck run ground/model-as-cell.ck 2>&1); \
	  [ "$$cgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "model-as-cell: $$cgap"; exit 1; }; \
	  echo "model-as-cell: hub 6.1.28 / 5.12.9-10 live cell path: holder repoint, consume applies scale/residual, snapshot reads attention-cache binding, refuse preserves attachment; cell-live 11/11; model.as-cell answers model-as-cell-live-held"; \
	  cegap=$$(./ck run ground/compiled-eval.ck 2>&1) || { echo "compiled-eval: $$cegap"; exit 1; }; \
	  [ "$$cegap" = 'node #33' ] \
	  || { echo "compiled-eval: $$cegap"; exit 1; }; \
	  echo "compiled-eval: form/walk-eval.ck walk.eval/walk.go floor on emit and on x64 (amd64); frame holds walk.go; leaf-first from_eval; walk.eval binding lookup; Form apply step+lazy via walk.goes (sees_of; lazy keeps cut; uses++); on AArch64, held in the cell of frame, walk.go answered what the walker before it answered for ten nodes: outside under a choice, in a recipe with arguments and gathered, a nothing and a fault from outside, an entry with no binding, a lazy with base bound from outside, one bound from outside under a layer of the program, and a layer bound from outside; and a leaf whose function holds eleven values across four calls of six arguments, some passed from registers the call keeps, answered the walker's three answers; a loop of six values whose fields are read by one instruction each answered the walker's three; a store after a call whose callee faulted was not made; a function that spills answered the walker 150000 calls deep and declined at its spill room's stack check 1000000 deep; raw reads whose guards an arm or a base proves answered the memory laid, and declined where the base was misaligned or past 2^62; and a loop whose arms share a constant made once before its head answered the walker"; \
	  dgap=$$(./ck run ground/model-decode.ck 2>&1); \
	  [ "$$dgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "model-decode: $$dgap"; exit 1; }; \
	  echo "model-decode: hub 5.12.1 decode step ack owned as token-leaf/recipe/knowledge/feature; known-ack via model.member; decide refuses unknown kind and text-spelled address; decode-for leaves model.decode-last"; \
	  ngap=$$(./ck run ground/model-rows.ck 2>&1); \
	  [ "$$ngap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "model-rows: $$ngap"; exit 1; }; \
	  echo "model-rows: hub 5.12.2 node rows beside vocabulary owned as vocabulary/node-row-table/token-node-gate with gate kinds token/node; known via model.member; decide refuses outside offered and missing gate; rows-for leaves model.rows-last"; \
	  xgap=$$(./ck run ground/model-computed.ck 2>&1); \
	  [ "$$xgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "model-computed: $$xgap"; exit 1; }; \
	  echo "model-computed: hub 5.12.3 rows computed by calling a generator node on the subject node (not trained per-node); only in/out projectors named; two generators differ; compute-fresh refuses train-per-node and rows a just-made node; computed-rows-held"; \
	  vgap=$$(./ck run ground/model-vectors.ck 2>&1); \
	  [ "$$vgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "model-vectors: $$vgap"; exit 1; }; \
	  echo "model-vectors: hub 5.12.5 three derived vectors as component package (structural sketch, learned with leaf base case, lens); refuse digest-as-vector; cache key content+generator; vectors-held"; \
	  igap=$$(./ck run ground/model-input.ck 2>&1); \
	  [ "$$igap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "model-input: $$igap"; exit 1; }; \
	  echo "model-input: hub 5.12.6 nodes enter as input rows (in-projected positions and attention key/value); chosen row replaces token at same width/cost; refuse digest-as-input and width mismatch; input-rows-held"; \
	  kgap=$$(./ck run ground/model-mask.ck 2>&1); \
	  [ "$$kgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "model-mask: $$kgap"; exit 1; }; \
	  echo "model-mask: hub 5.12.8 mask from grammar as component package (lens rows + expected blueprint); allow by blueprint not identity; apply removes cannot-stand; CPU host; refuse outside lens / identity-mask; mask-from-grammar-held"; \
	  crgap=$$(./ck run ground/model-create.ck 2>&1); \
	  [ "$$crgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "model-create: $$crgap"; exit 1; }; \
	  echo "model-create: hub 5.12.7 inline create as component package (choose blueprint, fill under mask, freeze gas to ice); row added to offered without compile; refuse compile/mask/full/incomplete; inline-create-held"; \
	  vgaptop=$$(./ck run ground/model-variants.ck 2>&1); \
	  [ "$$vgaptop" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "model-variants: $$vgaptop"; exit 1; }; \
	  echo "model-variants: hub 5.12.11 variants as branches of one pass (shared prefix, units after branch, commit keeps one); refuse empty branches / blind sum / outside; variants-held"; \
	  dmgap=$$(./ck run ground/model-dreams.ck 2>&1); \
	  [ "$$dmgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "model-dreams: $$dmgap"; exit 1; }; \
	  echo "model-dreams: hub 5.12.12 dreams mint candidates (idle mint to water, check on real data, freeze, offer without replacing real or editing base); dreams-held"; \
	  kngap=$$(./ck run ground/model-kernels.ck 2>&1); \
	  [ "$$kngap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "model-kernels: $$kngap"; exit 1; }; \
	  echo "model-kernels: hub 5.12.14 kernels from nodes (own emitter, content-id address, fuse/regenerate on attach); refuse foreign/empty/missing/not-kernel; kernels-held"; \
	  ogap=$$(./ck run ground/model-offer.ck 2>&1); \
	  [ "$$ogap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "model-offer: $$ogap"; exit 1; }; \
	  echo "model-offer: hub 5.12.4 digest is identity and choice is position in offered table; known-rule via model.member; decide refuses outside offered and digest-as-target; offer-for leaves model.offer-last"; \
	  sgap=$$(./ck run ground/model-step.ck 2>&1); \
	  [ "$$sgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "model-step: $$sgap"; exit 1; }; \
	  echo "model-step: hub 5.12.1-2 Form scored projection runs: rows-live joins vocab+node scores; step-best picks offered row; step returns ack node (gate token/node); refuses text-address/digest-target/parts/gate/outside; step-for leaves model.step-last"; \
	  hgap=$$(./ck run ground/model-host-decode.ck 2>&1); \
	  [ "$$hgap" = 'node (#16 [#4 10] [#4] #33)' ] \
	  || { echo "model-host-decode: $$hgap"; exit 1; }; \
	  mgpu=$$(./ck run ground/model-metal-decode.ck 2>&1); \
	  [ "$$mgpu" = 'node (#16 [#4 10] [#4] [#2 6d6574616c2d686f73742d6465636f64652d68656c64] #33)' ] \
	  || { echo "model-metal-decode: $$mgpu"; exit 1; }; \
	  echo "model-host-decode: Form host-decode package matches model.step over 16 boundary cases; Metal fill→host-decode agrees on the same 16 (covered=16 differing=0) and answers metal-host-decode-held"; \
	  mldgap=$$(./ck run ground/model-metal-live-depth.ck 2>&1); \
	  [ "$$mldgap" = 'node (#16 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	  || { echo "model-metal-live-depth: $$mldgap"; exit 1; }; \
	  echo "model-metal-live-depth: Metal live depth Form package (4x2 planted, fuse-before-dispatch, gpu-cpu-agree, framebuffer outcome); refuse shallow/unfused/disagree; metal-live-depth-held"; \
	  ( $(SAID) d=$$(mktemp -d); mkdir -m 700 "$$d/digests" "$$d/images" "$$d/again"; \
	    CK_DIGESTS="$$d/digests" CK_IMAGES="$$d/images" CK_FB=/ck.start.cold.$$$$ ./ck run ground/add.ck > "$$d/cold.out"; \
	    cold=$$(./fb show /ck.start.cold.$$$$ | awk '/^frame/{print $$6; exit}'); ./fb drop /ck.start.cold.$$$$ >/dev/null 2>&1 || true; \
	    CK_DIGESTS="$$d/digests" CK_IMAGES="$$d/again" CK_FB=/ck.start.warm.$$$$ ./ck run ground/add.ck > "$$d/warm.out"; \
	    warm=$$(./fb show /ck.start.warm.$$$$ | awk '/^frame/{print $$6; exit}'); ./fb drop /ck.start.warm.$$$$ >/dev/null 2>&1 || true; \
	    grep -q '^node \[#4 2a\]$$' "$$d/cold.out" && grep -q '^node \[#4 2a\]$$' "$$d/warm.out" || { echo "start-keep: answer moved ($$(cat "$$d/cold.out") / $$(cat "$$d/warm.out"))"; exit 1; }; \
	    n=$$(ls "$$d"/digests-code/*-start 2>/dev/null | wc -l | tr -d ' '); \
	    [ "$${n:-0}" -ge 1 ] || { echo "start-keep: no content-keyed start leaf was kept"; exit 1; }; \
	    [ "$${warm:-0}" -gt 0 ] && [ "$${cold:-0}" -gt 0 ] && [ "$$warm" -lt "$$cold" ] || { echo "start-keep: warm $${warm:-?} steps not under cold $${cold:-?}"; exit 1; }; \
	    echo "start-keep: second start $$warm steps where cold $$cold, same answer node [#4 2a], $$n content-keyed start leaves (no whole-region image)"; \
	    rm -rf "$$d" ); \
	  ( $(SAID) name=/ck.askpin.$$$$; asker=/ck.askpin.asker.$$$$; \
	    CK_MEMORY_BYTES=134217728 CK_FB=$$name ./ck run $(HELD) > /dev/null 2>&1 & run=$$!; trap 'kill -9 $$run 2> /dev/null || :; ./fb drop '$$name' > /dev/null 2>&1 || :' EXIT; $(up); \
	    got=$$(printf '%s\n(add 1 2)\n' "$$name" | CK_FB=$$asker ./ck text region/ask.ck region/all.ck | tr -d '\n'); \
	    out=$$(./fb show $$asker 2>/dev/null | grep '^outcome'); ./fb drop $$asker >/dev/null 2>&1 || true; \
	    kill -9 $$run 2> /dev/null || true; wait $$run 2> /dev/null || true; ./fb drop $$name >/dev/null 2>&1 || true; \
	    [ "$$got" = '(list "node" 3)' ] || { echo "live-fb-ask: expected (list \"node\" 3), got '$$got'"; exit 1; }; \
	    echo "$$out" | grep -q 'node' || { echo "live-fb-ask: asker FB outcome missing node ($$out)"; exit 1; }; \
	    echo "live-fb-ask: region/ask over region/all on Linux answered (list \"node\" 3) for (add 1 2); asker FB carries node (no *.image)"; ); \
	  ( $(SAID) name=/ck.estim.$$$$; \
	    estim=$$(CK_FB=$$name ./ck run ground/estimate-walk-or-emit.ck 2>&1); \
	    out=$$(./fb show $$name 2>/dev/null | grep '^outcome'); estep=$$(./fb show $$name 2>/dev/null | awk '/^frame/{print $$6; exit}'); \
	    ./fb drop $$name >/dev/null 2>&1 || true; \
	    [ "$$estim" = 'node (#16 [#2 77616c6b] ^1 ^1 [#2 656d6974] ^2 #33 [#4 6d1a] #33)' ] \
	      || { echo "estimate: walk-vs-emit pin moved ($$estim)"; exit 1; }; \
	    echo "$$out" | grep -q 'emit' || { echo "estimate: framebuffer outcome missing emit evidence ($$out)"; exit 1; }; \
	    [ "$${estep:-0}" -gt 0 ] || { echo "estimate: framebuffer left no step row"; exit 1; }; \
	    echo "estimate: shape+heat decides walk/walk/walk/emit/emit; fib 20 agrees under heat (6765); fib shape meets min; FB $$estep steps"; ); \
	  ( $(SAID) name=/ck.heatpol.$$$$; \
	    heatpol=$$(CK_FB=$$name ./ck run ground/heat-default-policy.ck 2>&1); \
	    out=$$(./fb show $$name 2>/dev/null | grep '^outcome'); hstep=$$(./fb show $$name 2>/dev/null | awk '/^frame/{print $$6; exit}'); \
	    ./fb drop $$name >/dev/null 2>&1 || true; \
	    [ "$$heatpol" = 'node (#16 [#4 06] #33 #33 #33 [#4 64] ^2 #33 [#2 77616c6b] ^3 #32 #33 (#16 [#4 01] ^2 ^3) [#2 6c616e65])' ] \
	      || { echo "heat-policy: default-lane pin moved ($$heatpol)"; exit 1; }; \
	    echo "$$out" | grep -q 'lane' || { echo "heat-policy: framebuffer outcome missing lane evidence ($$out)"; exit 1; }; \
	    echo "$$out" | grep -q 'walk' || { echo "heat-policy: framebuffer outcome missing walk evidence ($$out)"; exit 1; }; \
	    [ "$${hstep:-0}" -gt 0 ] || { echo "heat-policy: framebuffer left no step row"; exit 1; }; \
	    echo "heat-policy: lane crystallizes hot mid (answer 6); count stays 100 after; shape-1 stays walk/skip; FB $$hstep steps"; ); \
	  ( $(SAID) name=/ck.heatopt.$$$$; \
	    heatopt=$$(CK_FB=$$name ./ck run ground/heat-opt-fold.ck 2>&1); \
	    out=$$(./fb show $$name 2>/dev/null | grep '^outcome'); ostep=$$(./fb show $$name 2>/dev/null | awk '/^frame/{print $$6; exit}'); \
	    ./fb drop $$name >/dev/null 2>&1 || true; \
	    [ "$$heatopt" = 'node (#16 [#4 0f] #33 #33 #33 (#16 [#2 636667] #33) [#2 6c616e65] [#4 03] #33 (#46 [#4 01] [#4 02]) #33 #33 [#2 756e626f78] #33 [#2 756e726f6c6c] #33 [#2 726567] #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 (#47 [#4] (#35 [#3])) #33 ^14 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 (#47 [#4 07] ^14) #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 (#47 [#4 04] ^14) #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 (#46 ^5 ^14) #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #32 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #32 #33 #32 #32 #33 #32 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #32 #33 #33 #32 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #32 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33 #33)' ] \
	      || { echo "heat-opt: fold pin moved ($$heatopt)"; exit 1; }; \
	    echo "$$out" | grep -q 'cfg' || { echo "heat-opt: framebuffer outcome missing cfg evidence ($$out)"; exit 1; }; \
	    [ "$${ostep:-0}" -gt 0 ] || { echo "heat-opt: framebuffer left no step row"; exit 1; }; \
	    echo "heat-opt: factor-base overflow domain keep; FB $$ostep steps"; ); \
	  ( $(SAID) name=/ck.heatcare.$$$$; asker=/ck.heatcare.asker.$$$$; \
	    answers=$$(mktemp "$$PWD/.ck-heatcare.XXXXXX"); CK_MEMORY_BYTES=268435456 CK_FB=$$name ./ck run ground/heat-care.ck > "$$answers" 2>&1 & run=$$!; \
	    trap 'kill -9 $$run 2> /dev/null || :; ./fb drop '$$name' > /dev/null 2>&1 || :; rm -f "'$$answers'"' EXIT; $(up); \
	    n=0; while :; do got=$$(printf '%s\n(held heat.board)\n' "$$name" | CK_FB=$$asker ./ck text region/ask.ck region/all.ck | tr -d '\n'); \
	      aout=$$(./fb show $$asker 2>/dev/null | grep '^outcome'); ./fb drop $$asker >/dev/null 2>&1 || true; \
	      case "$$got" in '(list "node" (list (list'*) break;; esac; n=$$((n+1)); [ $$n -gt 200 ] && break; sleep 0.05; done; \
	    ended=$$(printf '%s\n(note "care-end" yes)\n' "$$name" | ./ck text region/ask.ck region/all.ck | tr -d '\n'); \
	    case "$$ended" in '(list "node"'*) ;; *) echo "heat-care: the run did not take care-end ($$ended)"; exit 1;; esac; \
	    wait $$run || :; \
	    final=$$(tr -d '\n' < "$$answers"); out=$$(./fb show $$name 2>/dev/null | grep '^outcome'); cstep=$$(./fb show $$name 2>/dev/null | awk '/^frame/{print $$6; exit}'); \
	    ./fb drop $$name >/dev/null 2>&1 || true; rm -f "$$answers"; \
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
	    trap 'kill -9 $$run 2> /dev/null || :; ./fb drop '$$name' > /dev/null 2>&1 || :; rm -f "'$$said'"' EXIT; $(up); \
	    gone() { echo "lean-swap: the run ended $$1, saying: $$(tr '\n' ' ' < "$$said" | cut -c1-400)" >&2; exit 1; }; \
	    ask() { printf '%s\n%s\n' "$$name" "$$1" | ./ck text region/ask.ck region/all.ck 2> /dev/null | tr -d '\n'; }; \
	    got() { until a=$$(ask "$$1"); case "$$a" in '(list "nothing"'*) false;; *) true;; esac; do kill -0 $$run 2> /dev/null || gone "before $$1 held anything"; sleep 0.02; done; printf %s "$$a"; }; \
	    told() { a=$$(ask "$$1"); case "$$a" in '(list "node"'*) ;; *) kill -0 $$run 2> /dev/null || gone "before it took $$1"; echo "lean-swap: $$1 answered '$$a'"; exit 1;; esac; }; \
	    round() { r=$$(got "$$1"); r=$${r#'(list "node" '}; r=$${r%')'}; }; \
	    at() { ask '(held (join lean.at (tuple #1132)))'; }; \
	    till() { local what=$$1 from= k=0; shift; until "$$@"; do kill -0 $$run 2> /dev/null || gone "while waiting: $$what"; k=$$((k+1)); \
	      if [ $$((k % 20)) = 0 ]; then round '(held "lean-i")'; [ -n "$$from" ] || from=$$r; [ "$$r" -le $$((from + 200)) ] || { echo "lean-swap: $$what, 200 rounds on"; exit 1; }; fi; sleep 0.02; done; }; \
	    phase() { [ "$$(ask '(held lean.phase)')" = "(list \"node\" \"$$1\")" ]; }; \
	    lean() { [ "$$(at)" = '(list "node" "lean")' ]; }; \
	    chosen() { chose=$$(ask '(held "lean-chose")'); case "$$chose" in '(list "node" (list))'|'(list "nothing"'*) false;; *) true;; esac; }; \
	    moved() { [ "$$(got '(held lean.looked)')" != "$$looked" ]; }; \
	    served() { local from=; until round '(if (if ((held "lean-busy") = 1) (if ((held "lean-at-start") = "lean") ((held "lean-turned") = "") no) no) (seq (note "lean-served" (held "lean-i")) (lean.off (quote (list #1132))) yes) (held "lean-i"))'; [ "$$r" = yes ]; do \
	      [ -n "$$from" ] || from=$$r; [ "$$r" -le $$((from + 200)) ] || { echo "lean-swap: no call that began in the lean form was running when it was asked to swap back, 200 rounds on"; exit 1; }; sleep 0.02; done; \
	      round '(held "lean-served")'; j=$$r; until round '(held "lean-i")'; [ "$$r" != "$$j" ]; do sleep 0.02; done; \
	      [ "$$(got '(held (join lean.mode (all (held "lean-served"))))')" = '(list "node" (list "lean" "full"))' ] || { told '(lean.use (quote (list #1132)) "lean")'; false; }; }; \
	    till "with no part named, the chooser gave the loop no lean form" lean; \
	    till "the chooser's choice was not noted" chosen; told '(lean.off (quote (list #1132)))'; looked=$$(got '(held lean.looked)'); \
	    till "with the full form asked for, the chooser did not look again" moved; asked=$$(at); \
	    told '(note "lean-cmd" "on")'; \
	    till "the making did not end" phase made; \
	    told '(lean.off (quote (list #1132)))'; told '(note "lean-cmd" "settle")'; \
	    till "a swap back asked between the making and the landing was not held" phase withdrawn; \
	    during_make=$$(at); \
	    told '(note "lean-cmd" "on")'; till "the second making did not end" phase made; told '(note "lean-cmd" "settle")'; \
	    till "landed again, the loop was not given its lean form" lean; \
	    till "no request met a call that began in the lean form between two of its loop heads" served; \
	    i=0; while [ $$i -lt 24 ]; do i=$$((i+1)); w=lean; [ $$((i % 2)) = 0 ] && w=full; \
	      printf '%s\n%s\n' "$$name" "(lean.use (quote (list #1132)) \"$$w\")" | ./ck text region/ask.ck region/all.ck > /dev/null 2>&1 & pid=$$!; \
	      perl -e 'select(undef, undef, undef, 0.005 + rand(0.15))'; kill -9 $$pid 2> /dev/null || :; wait $$pid 2> /dev/null || :; done; \
	    told '(lean.off (quote (list #1132)))'; held_full=$$(at); told '(lean.free (quote (list #1132)))'; \
	    till "released to the chooser, the loop was not given its lean form again" lean; \
	    told '(lean.off (quote (list #1132)))'; told '(note "lean-stop" yes)'; \
	    wait $$run || gone "with $$? once asked to stop"; \
	    out=$$(./fb show $$name 2>/dev/null | grep '^outcome' | sed 's/   (node.*//'); lstep=$$(./fb show $$name 2>/dev/null | awk '/^frame/{print $$6; exit}'); \
	    ./fb drop $$name >/dev/null 2>&1 || true; \
	    [ "$$chose" = '(list "node" (list #1132))' ] && [ "$$asked" = '(list "node" "full")' ] && [ "$$held_full" = '(list "node" "full")' ] \
	      || { echo "lean-swap: what the chooser chose before any request, or the full form asked of it, moved ($$chose, $$asked, $$held_full)"; exit 1; }; \
	    [ "$$during_make" = '(list "node" "full")' ] \
	      || { echo "lean-swap: a swap back asked between the making and the landing did not leave the full form bound ()"; exit 1; }; \
	    case "$$out" in 'outcome  node (list '*' 0 0 '*' yes yes '*' "full" (list "lean" "full") (list #1132) (list yes no 0) (list '*' '*'))') ;; \
	      *) echo "lean-swap: answers, effects or the forms bound moved ($$out)"; exit 1;; esac; \
	    [ "$${lstep:-0}" -gt 0 ] || { echo "lean-swap: framebuffer left no step row"; exit 1; }; \
	    echo "lean-swap: with no part named, the chooser read each binding's time in code and gave the loop's root its lean form (#1132 alone), looked again and left the full form in place once it was asked for, and gave the lean one again when the root was released to it; a round took $$(echo "$$out" | sed 's/.*(list \([0-9]*\) \([0-9]*\)))$$/\1 \2/' | awk '{ printf "%.1f ms in the full form and %.1f in the lean one", $$1 / 1e6, $$2 / 1e6 }'), a measure of this run that no expectation holds"; \
	    echo "lean-swap: lean, swapped back, lean and swapped back again with the same answers and effects; a swap back asked between the making and the landing was held, met at that state; the call running at a request began in the lean form and went on in the full one from its next loop head, inside that call, answering the same (a deopt map: each loop head of the root has a point bound in both forms); 24 requests from a process killed at random left the form bound as the one noted; FB $$lstep steps"; ); \
	  ( $(SAID) name=/ck.stageestim.$$$$; \
	    stage=$$(CK_FB=$$name ./ck run ground/stage-estim.ck 2>&1); \
	    out=$$(./fb show $$name 2>/dev/null | grep '^outcome'); sstep=$$(./fb show $$name 2>/dev/null | awk '/^frame/{print $$6; exit}'); \
	    ./fb drop $$name >/dev/null 2>&1 || true; \
	    [ "$$stage" = 'node (#16 [#2 77616c6b] ^1 [#2 656d6974] ^1 ^2 ^2 #33 #33 ^1 ^2 ^1 ^2)' ] \
	      || { echo "stage-estim: Form stage-folder pin moved ($$stage)"; exit 1; }; \
	    echo "$$out" | grep -q 'emit' || { echo "stage-estim: framebuffer outcome missing emit evidence ($$out)"; exit 1; }; \
	    echo "$$out" | grep -q 'walk' || { echo "stage-estim: framebuffer outcome missing walk evidence ($$out)"; exit 1; }; \
	    [ "$${sstep:-0}" -gt 0 ] || { echo "stage-estim: framebuffer left no step row"; exit 1; }; \
	    lane=$$($(call STAGE_DECIDE,500000000,1,0,500000000) 2>/dev/null); \
	    case "$$lane" in *656d6974*) ;; *) echo "stage-estim: lane STAGE_DECIDE missed emit ($$lane)"; exit 1;; esac; \
	    echo "stage-estim: estim.stage walk/walk/emit/walk/emit/emit; decide agrees; unit=mark-steps/mark; a run cool by walked steps is emit when code answered 4,000,000 of its uses, walk one short of that, and emit when it walked 500,000,000 steps fewer than begun plain, walk one short of that; the lane helper emits for a hot run that read keep.ck and answered nothing by code, as a run begun without the stage leaves; FB $$sstep steps"; ); \
	  ( $(SAID) d=$$(mktemp -d); mkdir -m 700 "$$d/digests" "$$d/images"; name=/ck.sealgate.$$$$; \
	    seal=$$(CK_DIGESTS="$$d/digests" CK_IMAGES="$$d/images" CK_FB=$$name ./ck run ground/seal-kept-write.ck 2>&1); \
	    out=$$(./fb show $$name 2>/dev/null | grep '^outcome'); sstep=$$(./fb show $$name 2>/dev/null | awk '/^frame/{print $$6; exit}'); \
	    ./fb drop $$name >/dev/null 2>&1 || true; \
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
	  home=$$(mktemp -d); binary="$$home/ck"; trap 'rm -rf "$$home"' EXIT; mkdir "$$home/form"; cp form/print.ck "$$home/form/"; mkdir "$$home/ice"; cp ice/seed.ck "$$home/ice/"; cp ck "$$binary"; chmod +x "$$binary"; \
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
	    echo "threads: compiled leaves on a second thread answered as on the walker's, two ran beside the walker, one met a word the walker stored after its start, a fault or an ask of the store on a thread came back as the fault crash and was recovered, a leaf that ran its stack out left its head as it was laid and one that wrote into its head was refused by name, twice as many threads as the rooms hold at once were started and joined, and a thread that faulted inside a function of the host ended the process with the bootstrap's message, also under the hardened runtime (ground/threads.ck)"; fi; \
	else echo "native: hardened signing applies to native Darwin targets"; fi

# The first recorded page starts at byte 44. Its layout version follows the 16-byte identity prefix. The run has an image
# folder of its own, so its start saves an image and ends its walk done before the program's walk begins: the recording
# goes on to the end of the process, not to the first walk that is done.
check-replay: ck fb
	$(verify_instrument)
	$(verify_forecast)
	@$(ends_started); name=/ck.check.$$$$; images=$(IMAGES); trap 'ends $$$$; rm -rf "$$images"' EXIT; CK_IMAGES=$$images CK_FB=$$name ./ck run $(LONG) > /dev/null & $(up); ./fb record $$name .ck-check.rec 5 > /dev/null; \
	  frames=$$(./fb play .ck-check.rec | grep -c moving); last=$$(./fb play .ck-check.rec -1 | grep '^outcome'); \
	  printf '\000\000\000\000' | dd of=.ck-check.rec bs=1 seek=60 conv=notrunc 2>/dev/null || exit 1; \
	  refused=$$(./fb play .ck-check.rec 2>&1); status=$$?; ./fb drop $$name; rm -f .ck-check.rec; \
	  [ $$status = 2 ] && [ "$$refused" = 'fb: incompatible framebuffer layout' ] || { echo "framebuffer replay: $$refused"; exit 1; }; \
	  case "$$last" in "outcome  node 2178309 "*"written by (add (call (self)"*) ok=1;; *) ok=0;; esac; \
	  if [ $$ok = 1 ] && [ $$frames -ge 2 ]; then echo "framebuffer: a second process recorded $$frames frames of a run in motion; the last holds the answer and its writer"; \
	  else echo "framebuffer: $$frames frames in motion; last frame says '$$last'"; exit 1; fi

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
# return and restore. Its two leaves of machine code that call an address are AArch64, and its host constants macOS's.
flow-walker: ck seed-run
	@set -eu; $(SAID) d=$$(mktemp -d); trap 'rm -rf "$$d"' EXIT; export CK_IMAGES="$$d/images"; mkdir -p "$$CK_IMAGES"; $(call begun,"$$CK_IMAGES"); \
	  if [ "$$(uname -sm)" = "Darwin arm64" ]; then \
	  for p in recursion cut-through recover-through-all choice-reentered exhausted held-back need-moves-on; do \
	    got=$$(printf 'ground/%s.ck' "$$p" | ./ck text region/leaves.ck 2>&1 | tail -1); case "$$got" in "ground/$$p.ck: "*" states, "*" returns and "*" restores compared, none differing") ;; *) echo "held back: the walker's return or restore held at the start is not the seed's in $$p: $$got"; exit 1;; esac; done; \
	  cp -R form region lens ice nums "$$d"/; cp ck "$$d"/; ./ck text lens/to-words.ck lens/all.ck <form/base.aarch64.ck >"$$d/base.txt"; \
	  sed 's/(a64.cbz r ((count arm-then) + 2))/(a64.cbz r ((count arm-then) + 3))/' "$$d/base.txt" >"$$d/planted.txt"; \
	  if cmp -s "$$d/base.txt" "$$d/planted.txt"; then echo "held back: the planted writer is not a change"; exit 1; fi; \
	  (cd "$$d" && ./ck text lens/to-nodes.ck lens/all.ck <planted.txt >planted.ck && mv planted.ck form/base.aarch64.ck && ./ck text form/seed.ck >seed.planted); \
	  rc=0; printf 'ground/recursion.ck\n%s' "$$d/seed.planted" | ./ck text region/leaves.ck >"$$d/planted.out" 2>&1 || rc=$$?; \
	  { [ "$$rc" != 0 ] && grep -q 6c65617665732d646966666572 "$$d/planted.out"; } || { echo "held back: a seed whose writer was changed is not told from the leaf compiled at the start: $$(head -c 300 "$$d/planted.out")"; exit 1; }; \
	  echo "walker: the leaf held at the start and the seed's leave every byte of a copy of the region the same after each return and restore, walked down from the states at the additions and fails of seven programs; a seed written by a changed writer is told at a return"; \
	  else echo "held back: the two leaves are not compared on $$(uname -sm): region/leaves.ck has rows for macOS on AArch64 only"; fi
	@case "$$(uname -m)" in arm64|aarch64) ;; *) exit 0;; esac; set -eu; $(SAID) d=$$(mktemp -d); trap 'rm -rf "$$d" 2>/dev/null; ./fb drop /ck.asked.$$$$ > /dev/null 2>&1 || true' EXIT; \
	  mkdir -m 700 "$$d/images" "$$d/digests"; { printf '%s\n' 'saved("bare-reads")'; $(NODE_FILES); } > "$$d/in"; \
	  want=$$(CK_NO_BOOT=1 env -u CK_IMAGES ./ck text nums/ask.ck < "$$d/in"); \
	  run() { env CK_IMAGES="$$d/images" CK_DIGESTS="$$d/digests" CK_FB=/ck.asked.$$$$ ./ck text nums/ask.ck < "$$d/in"; }; \
	  share() { printf '%s\n' "region(\"/ck.asked.$$$$\") saved(\"walked-share\")" | env -u CK_IMAGES ./ck text nums/ask.ck | awk -F'\t' '{print $$1, $$3}'; ./fb drop /ck.asked.$$$$ > /dev/null 2>&1 || true; }; \
	  r1=$$(run); s1=$$(share); r2=$$(run); s2=$$(share); r3=$$(run); s3=$$(share); \
	  [ -n "$$want" ] && [ "$$r1" = "$$want" ] && [ "$$r2" = "$$want" ] && [ "$$r3" = "$$want" ] && [ "$${s3#* }" -gt 0 ] && [ "$${s3% *}" -lt "$${s1% *}" ] && \
	  echo "walker: a query over the stored files falls as the lens does: in a folder of its own the first run walked $${s1% *} steps, the second compiled the query's recipes with the methods their calls reach and who gathers them as one unit, and the third walked $${s3% *} with $${s3#* } uses by code, the walker's answer each time" || \
	  { echo "walker: the query over the stored files did not fall, or answered what the walker does not (want $$want; $$r1, $$s1; $$r2, $$s2; $$r3, $$s3)"; exit 1; }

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

flow-render: ck seed-run
	$(verify_render)

flow-translation-delivery: ck seed-run
	$(verify_translation_delivery)

flow-participant-account: ck seed-run
	$(verify_participant_account)

flow-translation-reference: ck
	@test "$$(./ck run ground/translation-reference.ck)" = 'node #33'
	@test "$$(./ck run ground/tone-reads.ck)" = 'node #33' || { echo "tone: the reader missed its gold, or its sums or its check of a rewording moved (make tone-measure)"; exit 1; }

flow-key-recovery: ck seed-run
	$(verify_key_recovery)

# The resident model's manifest and its GGUF are deployment inputs; the runtime is this tree's (RESIDENT_NATIVE names
# another built checkout), and the image opens Metal at this tree's places (metal.startup in ground/resident-inputs.ck).
.PHONY: resident-replay
resident-replay: ck seed-run
	@set -eu; $(SAID) : "$${RESIDENT_MANIFEST:?Set RESIDENT_MANIFEST to its single-bos manifest}" "$${RESIDENT_GGUF:?Set RESIDENT_GGUF to the mounted 3B GGUF}"; \
	  root=$$PWD; native=$$(cd "$${RESIDENT_NATIVE:-$$PWD}" && pwd); work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; \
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
	  ./ck text lens/show-canonical.ck lens/all.ck < "$$work/observed"

# Texts given to the resident model and each one's final state read back. In a recipe with $$work, from the node file
# $$work/texts (a list of texts) to the node file $$work/states (for each text its next token and the 3,072 Float32 values
# of its normed final state): model/text-image.ck builds the worker's image with a frame for every position of the texts,
# eight a batch, one a stream, tokenized in Form; model/text-states.ck runs the turns. The manifest and GGUF are inputs.
RESIDENT_TEXT_STATES = : "$${RESIDENT_MANIFEST:?Set RESIDENT_MANIFEST to its single-bos manifest}" "$${RESIDENT_GGUF:?Set RESIDENT_GGUF to the mounted 3B GGUF}"; \
	  printf %s "$$RESIDENT_GGUF" | ./ck run model/resident-gguf.ck > /dev/null; \
	  printf %s "$$RESIDENT_GGUF" > "$$work/path"; \
	  printf '%s' '(seq (step (read (file "lens/all.ck"))) (lens.to-store (step (read (file "/dev/fd/7")))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/store"; \
	  ./ck text "$$work/store" 7<model/text-image.ck 4<"$$work/path" 5<"$$work/texts" < "$$RESIDENT_MANIFEST" > "$$work/manifest" || true; \
	  case "$$(head -c 5 "$$work/manifest")" in CKNOD) ;; *) echo "resident states: the image was not built: $$(cat "$$work/manifest")"; exit 1;; esac; \
	  ./ck text nums/pack.ck < "$$work/manifest" > "$$work/image"; \
	  printf '%s' '(let keys (child (read (file "/dev/stdin")) 1) (pack bytes (all (let digest (id (child keys (range 0 (count keys)))) (byte digest (range 0 32))))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/exports"; \
	  ./ck text "$$work/exports" < "$$work/manifest" > "$$work/ids"; \
	  printf '%s' '(seq (step (read (file "lens/all.ck"))) (lens.to-store (child (child (read (file "/dev/stdin")) 1) 7)))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/shape-of"; \
	  ./ck text "$$work/shape-of" < "$$work/manifest" > "$$work/shape"; \
	  mkfifo "$$work/turns" "$$work/returns"; \
	  CK_IMAGES= CK_MEMORY_BYTES=6442450944 ./seed-run "$$work/image" <"$$work/turns" >"$$work/returns" & worker=$$!; \
	  ./ck text "$$work/store" 7<model/text-states.ck 5>"$$work/turns" <"$$work/returns" 3<"$$work/ids" 6<"$$work/shape" > "$$work/states" || true; wait "$$worker"; \
	  case "$$(head -c 5 "$$work/states")" in CKNOD) ;; *) echo "resident states: the turns gave no states: $$(cat "$$work/states")"; exit 1;; esac

# The final states of eight texts held against llama.cpp's (ground/resident-states.ck, ground/resident-states-rows.ck),
# given in order, in reverse and the first again: three batches, the last of one text, so each batch's start again at
# position 0 and a batch filled out by repeating its last text are held too.
.PHONY: resident-states
resident-states: ck seed-run
	@set -eu; $(SAID) work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; \
	  printf '%s' '(seq (step (read (file "lens/all.ck"))) (step (read (file "nums/access.ck"))) (lens.to-store (let rows (read (file "/dev/stdin")) n (count rows) text-at {r | (nums.member-access list 0 (child rows r))} (all (choice (call text-at (range 0 n)) (call text-at ((n - 1) - (range 0 n))) (call text-at 0))))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/texts-of"; \
	  ./ck text "$$work/texts-of" < ground/resident-states-rows.ck > "$$work/texts"; \
	  $(RESIDENT_TEXT_STATES); \
	  out=$$(./ck text ground/resident-states.ck < "$$work/states" 3<ground/resident-states-rows.ck 4<"$$work/texts" | sed 's/^node //' | ./ck text lens/show-canonical.ck lens/all.ck | tr -s ' \n' ' ' | sed 's/ $$//'); \
	  case "$$out" in "(list yes "*) echo "resident states: $$out (agree, texts, values)";; \
	    *) echo "resident states: texts whose state or next token differ from llama.cpp's: $$out"; exit 1;; esac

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
# The bootstrap's C has no size to reach (FLOOR.md, "The bootstrap's size"): it keeps what Form cannot start without and the doors,
# and what else it holds waits to be dissolved. This tree may not hold more lines in bootstrap/ck.c than the tree it came from; it
# can only go down. It runs with check-bare, which is the slot it takes in the inventory.
check-c:
	@set -e; $(SAID) n=$$(wc -l < bootstrap/ck.c | tr -d ' '); \
	  base=$$(git merge-base HEAD "$(BASE)" 2> /dev/null || git rev-parse -q --verify "$(BASE)^{commit}" 2> /dev/null || true); \
	  if [ -z "$$base" ]; then echo "bootstrap size: $$n lines of C in bootstrap/ck.c; git names no $(BASE) here, so it is held against nothing"; exit 0; fi; \
	  m=$$(git show "$$base:bootstrap/ck.c" | wc -l | tr -d ' '); short=$$(printf %s "$$base" | cut -c1-7); \
	  if [ "$$n" -gt "$$m" ]; then echo "bootstrap size: $$n lines of C, $$((n - m)) more than the $$m of the tree this came from ($(BASE), $$short); it moves only down (FLOOR.md)"; exit 1; \
	  elif [ "$$n" -lt "$$m" ]; then echo "bootstrap size: $$n lines of C, $$((m - n)) fewer than the $$m of the tree this came from ($(BASE), $$short)"; \
	  else echo "bootstrap size: $$n lines of C, as many as the tree this came from ($(BASE), $$short)"; fi
check-bare: ck check-c
	@set -e; $(SAID) work=$$(mktemp -d "$$PWD/.ck-bare.XXXXXX"); trap 'rm -rf "$$work"' EXIT; \
	  n=$$({ printf '%s\n' 'saved("bare-reads")'; $(NODE_FILES); } | ./ck text nums/ask.ck); [ -n "$$n" ] || { echo "parts by name: the count was not answered"; exit 1; }; \
	  base=$$(git merge-base HEAD "$(BASE)" 2> /dev/null || git rev-parse -q --verify "$(BASE)^{commit}" 2> /dev/null || true); \
	  if [ -z "$$base" ]; then echo "parts by name: $$n reads of a part by a bare number in the stored nodes; git names no $(BASE) here, so the count is held against nothing"; exit 0; fi; \
	  git ls-tree -r --name-only "$$base" | grep '\.ck$$' | LC_ALL=C sort > "$$work/names"; mkdir "$$work/tree"; git archive "$$base" | tar -x -C "$$work/tree"; \
	  m=$$({ printf '%s\n' 'saved("bare-reads")'; sed "s|^|$$work/tree/|" "$$work/names"; } | ./ck text nums/ask.ck); [ -n "$$m" ] || { echo "parts by name: the count of $(BASE) was not answered"; exit 1; }; \
	  short=$$(printf %s "$$base" | cut -c1-7); \
	  if [ "$$n" -gt "$$m" ]; then echo "parts by name: $$n reads of a part by a bare number, $$((n - m)) more than the $$m of the tree this came from ($(BASE), $$short); name the parts (make ask Q='saved(\"bare-reads-by-file\")' says where they are)"; exit 1; \
	  elif [ "$$n" -lt "$$m" ]; then echo "parts by name: $$n reads of a part by a bare number are left in the stored nodes, $$((m - n)) fewer than the $$m of the tree this came from ($(BASE), $$short)"; \
	  else echo "parts by name: $$n reads of a part by a bare number are left in the stored nodes, as many as in the tree this came from ($(BASE), $$short)"; fi

clean:
	rm -f ck fb kg seed-run .ck-header .ck-check.ice .ck-check.rec .ck-watch.rec .ck-hardened
	rm -rf .ck-images .ck-images.* .ck-ground.*

.PHONY: all views metal-image bench check test-inventory $(CHECK_FLOWS) $(FULL_ONLY) check-full check-deep lanes-full lanes-deep $(FLOWS) ground-isolated ground-isolated-slow ground-files ground-files-form ground-together held-back-flows held-back-stewards held-back-delivery held-back-accounts held-back-packages watch clean header kinds mint replace unicode-rows merge-nodes ask account save check-c

.PHONY: translate-local
translate-local: ck
	@set -eu; $(SAID) work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; \
	  model=$${TRANSLATION_MODEL:?set TRANSLATION_MODEL to a local MLX checkpoint directory}; input=$${TRANSLATION_UTTERANCE:?set TRANSLATION_UTTERANCE to the owned utterance file}; \
	  model=$$(cd "$$model" && pwd -P); test -r "$$input"; engine=$$(command -v mlx_lm.generate); \
	  repo=$$(pwd -P); fdigest() { printf %s "$$PWD/$$1" >"$$work/digest-path"; (cd "$$repo" && ./ck text translation/digest-path.ck 3<"$$work/digest-path"); }; fingerprint() { root=$$1; mkdir "$$root"; (cd "$$model"; test -f model.safetensors; set -- *.safetensors; test "$$#" -eq 1; test -f tokenizer.json; fdigest model.safetensors >"$$root/weights"; fdigest tokenizer.json >"$$root/vocabulary"; for file in *.json *.model *.tiktoken *.jinja; do if test -f "$$file"; then shasum -a 256 "$$file"; fi; done) >"$$root/assets"; }; \
	  fingerprint "$$work/before"; printf '%s' "$${TRANSLATION_MODEL_NAME:-local MLX checkpoint}" >"$$work/name"; \
	  { (cd "$$(dirname "$$engine")" && shasum -a 256 "$$(basename "$$engine")"); interpreter=$$(sed -n '1s/^#!//p' "$$engine"); prefix=$$(dirname "$$(dirname "$$interpreter")"); for meta in "$$prefix"/lib/python*/site-packages/mlx_lm-*.dist-info/METADATA "$$prefix"/lib/python*/site-packages/mlx-*.dist-info/METADATA; do if test -f "$$meta"; then sed -n -e '/^Name: /p' -e '/^Version: /p' "$$meta"; fi; done; } >"$$work/engine"; \
	  ./ck text translation/model.ck 3<"$$work/name" 4<"$$work/before/weights" 5<"$$work/before/vocabulary" 6<"$$work/engine" <"$$work/before/assets" >"$$work/model"; \
	  { printf '@review\n'; cat "$$input"; } >"$$work/open"; ./ck text lens/translate.ck 3<"$$work/model" <"$$work/open" >"$$work/request"; \
	  ./ck text translation/prompt.ck <"$$work/request" >"$$work/prompt"; ./ck text translation/settings.ck <"$$work/request" >"$$work/settings"; \
	  if test -s "$$work/prompt"; then set -- --model "$$model" --prompt -; while IFS= read -r arg; do set -- "$$@" "$$arg"; done <"$$work/settings"; \
	    if HF_HUB_OFFLINE=1 TRANSFORMERS_OFFLINE=1 "$$engine" "$$@" <"$$work/prompt" >"$$work/answer" 2>"$$work/diagnostic"; then status=1; code=0; else code=$$?; status=2; fi; \
	    fingerprint "$$work/after"; for part in weights vocabulary assets; do cmp "$$work/before/$$part" "$$work/after/$$part" || { echo 'Model files changed during translation.' >&2; exit 1; }; done; \
	  else status=0; code=0; : >"$$work/answer"; : >"$$work/diagnostic"; fi; \
	  printf '%s' "$$code" | $(CANONICAL_WORDS) >"$$work/code"; printf '%s' "$$status" | $(CANONICAL_WORDS) >"$$work/status"; ./ck text translation/respond.ck 3<"$$work/request" 4<"$$work/status" 5<"$$work/code" 6<"$$work/diagnostic" <"$$work/answer" >"$$work/reply"; \
	  ./ck text translation/review.ck 3<"$$work/request" <"$$work/reply"

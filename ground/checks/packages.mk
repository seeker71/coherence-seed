# The component packages shown in every language. Each package saved("compiled") answers is written in Python, C#,
# TypeScript, Java and BML by nums/write-text.ck, which links the libraries nums/libraries.ck lists for it. A render that
# ends otherwise than by answering text (a fault, a signal, nothing) is refused. The Java of each names its own package and
# class, no two the same, and every record, interface and function in it is preceded by its Javadoc line. The C# of each names
# its own namespace and class (the Java's, in C# casing), no two the same, and only the writer's says Form.Write; each links
# its siblings by using static; every TypeScript module exports. Each rule is run
# against a planted file and must refuse it. Where a JDK is found, the packages are also compiled against a runtime that
# nums/runtime-text.ck writes from the nodes (the engine operations of form/operations.ck, the part names of the lexicon):
# the errors that remain are the Java's own, and they are counted, not held to a number someone keeps (see no_more below). Ordered
# choice is written when(condition, () -> answers) and chain(...) takes any stream: no answer is cast to Object. A row of nums/names.ck
# (write.row (write.part-kind OWNER INDEX) KIND) says what kind a part of a node is; write.kinded reads it, so the base of a
# subscript that the nodes call any is cast to a node where a language casts, and not otherwise. A declaration of a
# package written here with no doc row there is refused: the writer refuses it (e.undocumented, with its name), so a names table older than its packages is refused; a function with no row is planted. A parameter or local
# the names rows give no name is refused e.unnamed, never called p0; a function with one more parameter than its row is planted.
# Where deno is found the TypeScript of the packages is also type-checked, strictly, against the runtime nums/runtime-typescript.ck writes from
# the nodes (every engine operation of form/operations.ck as a function; the names of every lens shape as the parts of a Node): the errors that
# remain are counted, and a kind the nodes do not say is written any, which is counted too; neither may
# be more than it was. The twelve are then run where they load: ground/independent-encoder.ck and ground/independent-resolver.ck write what
# our runtime answers for the AArch64 encoder, the identifier alphabet and the name resolver over ten packages, ground/independent-targets.ck
# writes the TypeScript that parses those answers, runs arm.ts, bml-alphabet.ts and resolve.ts under deno and compares each answer byte for
# byte; a case the TypeScript refuses (an int past 2^53 is not exact in a number) is counted and never taken for the same; a planted wrong
# word, answer and tree are each found. ground/independent-methods.ck adds the answers of unquote, integer, charAt and digitValue of nums/bml-methods.ck
# for this run alone (the package does not build in Go or Rust), each checked against the recipe it replaced, with eight more planted wrong answers and twelve more
# wrong programs (an offer that does not drop a nothing, a first, a need, the equal of instances, a wrapping sum, an unsigned compare and division, an escape, a radix).
# ground/independent-evaluate.ck adds the evaluator of Form nodes (nums/evaluate.ck): the operation rows it reads, every entry its programs name with
# the number it stands for (each runtime keeps it, and an entry's count and bytes are that number's), then what the walker answers for
# programs of core Form (ordered choice, cut, all, need, let, calls, bindings, cells held and noted, lazies, step, up, base, layer, kinds, the reads, nothing, and
# outcome and recover, which are frames of its machine), each checked first against the
# package run by our engine (ground/independent-deep.ck asks the walker, at check time and with an allowance of its own, for a recursion a million deep, a tail recursion a million turns and a runaway up, each as someone decided), a fault by its reason as the walker names it; every language runs the same lines, with a planted wrong answer, a planted
# wrong reason and wrong programs (a cut that does not close its choice, a cut whose part has answered that leaves the choices of its scope open, a lazy bound in
# flight that takes the node, a kind taken for a word with no
# binding, an entry that does not keep its number, a held that takes the older of a hold and a note, a recover that does not close the choices its body opened, a run that faults
# full activations before a million frames) each. A function that answers once and
# calls itself where it returns is written in TypeScript, Go, Rust and Python as a loop whose next turn takes the new arguments (write.again),
# so a deep recursion takes no stack; the TypeScript and the Go of a held whose loop does not turn again are planted.
# Where go is found the Go of the identifier alphabet and of its model, of the resolver and of the template substitution (nums/lang-go.ck) is built
# with no error against the runtime nums/runtime-go.ck writes from the nodes (a Node with its blueprint and its parts, the part names of every lens shape,
# interned entries, exact two's complement on an int64, and a function for each engine operation of form/operations.ck that the TypeScript runtime also
# runs; the others fault with their name, and none answers nothing), and so is the Go of the encoder. The driver is written by ground/independent-go.ck from rows: the case table, the calls and the imports are made
# from the packages the lens wrote, and only the glue that reads a line of the reference and writes an answer as the reference writes it is text. It runs
# the encoder, the alphabet, the resolver and the template substitution, and the runtime's operations, against the same reference lines as the
# TypeScript, and must answer each byte for byte; a planted wrong word, answer, tree and template are found. Rows a lens may add: write.class-close,
# write.function-close, write.many-close and write.receiver-type give the end of a class, of a function, of one that answers more than once, and the type
# of a method's receiver, where the shared write.close and write.receiver cannot; write.runtime-prefix names every runtime function the package calls,
# write.part-read and write.part-cast read a part of a node by name where the lens does not read it as a member, and the name of a method's receiver kind is
# cast when the nodes call it any.
# The Go and the Rust run the same reference as the TypeScript, which holds the answers of charAt, digitValue, integer and unquote of nums/bml-methods.ck as well, with four planted wrong
# references and four wrong programs each (the TypeScript ones). Every package written for Go and Rust builds with no error, which the check expects.
# Eighteen wrong Go programs (a range, a division, an iterator, an equal, a count, a holds, a join, a text length, a pack, a part of another shape, a shift,
# a field's edge in the encoder, a word of numbers encoded at once, a template slot, an offer that does not recover, a first, a need, an unsigned compare and an unsigned division) are written from the real ones by a sed each, and the independent run must refuse every one; so must a wrong
# word, answer, tree and template planted in the reference.
# Where rustc is found the Rust of the packages (nums/lang-rust.ck) is checked as a crate of modules against the runtime nums/runtime-rust.ck writes
# from the nodes (one Val for everything a package holds, a part read by its name, a fault a panic, nothing answered as Val::Nothing, exact i64 with wrapping
# arithmetic, and a function for each engine operation that the Go runtime runs; the others fault with their name, and none answers nothing). The
# encoder, the alphabet and its model, the resolver and the template substitution must build with no error, and so must the other nine, whose errors are counted as well;
# the clones where a package reads a name it holds (write.read) are counted in the five. Neither may be more than it was. The driver
# is written by ground/independent-rust.ck from rows, and runs the same reference lines as the TypeScript and the Go, byte for byte, with the same eighteen
# wrong programs (written from the Rust runtime and packages by a sed each) and the same seven wrong references, each of which must be found. Rows a lens may
# add: write.read, write.number-open, write.number-close, write.text-form, write.wrapped, write.method-close and write.many-method-close.
# Eleven wrong runtimes (a range, a division, an iterator, an equal, a count, a holds, a join, a text length, a pack, a part of another shape,
# a limit of what a number holds) are written from the real one by a sed each, and the independent run must refuse every one; so must a wrong
# word, answer and tree planted in the reference. The Python of each package is read for a class declared before its base, and what the
# resolver names and resolves back must be the package it was given.
# No word of lens/words.ck is written twice (the query saved("words-twice") of nums/queries.ck lists them), and a package with no row in
# nums/packages.ck faults and does not write a header with nothing in it. The queries and programs that keep the lexicon are asked
# planted cases: saved("words-lacking") lists an entry the lexicon has no word for, planted by lens/replace.ck, which refuses a
# text that stands in more than one place; lens/mint.ck drops the second of a word written twice, gives a name the
# lexicon lacks the number its spelling derives in either order, mints none again, leaves lens/words.ck as it is when asked
# nothing, and refuses a name that cannot be a word and one whose number another word holds, with that word.
# nums/blueprint-check.ck holds every composite of the scope of nums/kinds.ck against the blueprint nums/blueprints.ck declares for
# it, and nums/kind-check.ck is given every stored node file of the tree as the possible callers (KIND_FILES lists them at each run): the rows,
# the conflicts, each field without a proof with its reason, and the counts by package must be what nums/kinds.ck stores. Their
# planted faults run in a copy whose scope is four packages (spec/kinds.md).
# The packages written for the compilers are asked, not listed: saved("compiled") answers each package with a row in
# nums/packages.ck but those a row of nums/compilers-apart.ck sets apart with its reason (for all, or for one language), and
# a module of Go or Rust is named by its class there, in lower case.
# What a compiler still says of the written packages is a count, and no number is kept for it anywhere. no_more NAME COUNT WHAT
# says the count; the same check is run, in the same run, on the tree this one came from (origin/main, or BASE=a commit), its
# own packages rendered against the same dependency list. Each tree uses its own executable, generated
# header, seed and layout together. Content-derived calls in a base cannot run against another tree's
# constants. This tree may not leave more of any count. A tree that is the base's
# own is not asked twice. Where git names no such commit the counts are said and held against nothing. The base is asked
# for its counts only: the words and the lexicon of this check are this tree's and are not held of the base, and its
# plants, its Go and the runs and mutations of its Rust and TypeScript are not repeated there. The base's counts are
# kept by content in $(BASE_COUNTS), named by the digest of what they stand on: the base commit, the compiler and its flags, this
# check's own files it copies there, and the versions of the compilers that count; a run at the same content takes them
# and says so, and a run at another content asks the base again. Each is a file beside the others, marked when used, and
# the folder is held to $(BASE_COUNTS_BYTES) bytes, some thousands of bases, by taking away those used longest ago.
# The Go of every run builds in one cache of the user's ($(GO_CACHE)), which go keys by the content of what it builds;
# a build that fails is not kept, so each error is counted again. Go takes away only what was not used for five days, and
# one day of runs left 729 MB, so the check holds it to $(GO_CACHE_BYTES) bytes by last use (go marks an entry used at most
# once an hour), three runs from nothing (153 MB each). Every go build of every checkout and the trim hold one lock beside
# the cache ($(GO) and gotrim), so a trim never takes an entry a build is between reading and opening: an age could not
# say so, since an output entry is marked only when it is opened, an hour apart at most, after the entry naming it was
# read. A planted reader holding the lock still sees every entry while a trim to nothing waits, and the same trim
# without the lock is seen taking them. Without a host lock, the cache is the checkout's own. The Rust drivers, the right one and each wrong one, are
# built with $(RUST_DRIVER): not optimized, with debug assertions, and so overflow checks, off as at opt-level 1, so
# each answers as optimized code would.
# Every stored node file under the tree, as a node: the closed world nums/kind-check.ck reads for the callers of a package.
# The seed is left out: make header writes it, and the copies of the writers' recipes it holds call no package of their own.
KIND_FILES = { printf '(list'; $(FIND_NODES) ! -path './nums/kinds.ck' ! -path './ice/seed.ck' -print | sed 's|^\./||' | LC_ALL=C sort | sed 's/.*/ "&"/' | tr -d '\n'; printf ')\n'; } | ./ck text lens/to-nodes.ck lens/all.ck
# The kinds answer is kept under the digest of ck and every node file but nums/kinds.ck (the Makefile says why).
KINDS_KEPT = $(if $(TURN),$(TURN_DIR)/kinds,$(CURDIR)/.ck-kinds-kept)
KINDS_KEPT_BYTES := 33554432
KINDS_KEY = { shasum -a 256 ck; $(FIND_NODES) ! -path './nums/kinds.ck' ! -path './ice/seed.ck' -print | LC_ALL=C sort | tr '\n' '\0' | xargs -0 shasum -a 256; } | shasum -a 256 | cut -c1-64
BASE_COUNTS = $(if $(TURN),$(TURN_DIR)/base-counts,$(CURDIR)/.ck-base-counts)
BASE_COUNTS_BYTES := 1048576
PACKAGE_COMPARISON_INPUTS := nums/queries.ck nums/compilers-apart.ck nums/libraries.ck nums/runtime-text.ck nums/runtime-entries.ck
GO_CACHE = $(if $(TURN),$(TURN_DIR)/go-build,$(CURDIR)/.ck-go-build)
GO_CACHE_BYTES := 536870912
GO = $(if $(TURN),$(TURN) "$(GO_CACHE).lock" )env GOCACHE="$(GO_CACHE)" GOFLAGS=-mod=mod GOPROXY=off go
# The JDK the Java is judged with: JAVA_HOME where it is set, else the one the host names (macOS's java_home), else
# Homebrew's openjdk; the first whose bin/javac stands. It is exported, so the base tree's count is asked with the same
# one. Where there is none, the packages check says that the Java was not judged, as an outcome of its own.
JDK := $(firstword $(foreach h,$(JAVA_HOME) $(shell /usr/libexec/java_home 2> /dev/null) /opt/homebrew/opt/openjdk /usr/local/opt/openjdk,$(if $(wildcard $(h)/bin/javac),$(h))))
ifneq ($(JDK),)
export JAVA_HOME := $(JDK)
endif
# The trim of a Go cache folder ($$1) to a number of bytes ($$2), the entries used longest ago first.
GO_TRIM = sh -c 'b=0; if stat -f "%m %z %N" "$$1" >/dev/null 2>&1; then find "$$1" -type f -name "*-[ad]" -exec stat -f "%m %z %N" {} +; else find "$$1" -type f -name "*-[ad]" -exec stat -c "%Y %s %n" {} +; fi | sort -rn | while read -r m z f; do b=$$((b + z)); [ $$b -le $$2 ] || rm -f "$$f"; done' trim
# What the walker needs for the three deep lines of ground/independent-deep.ck when the deep run asks it (CK_DEEP): an allowance
# of its own, since a million frames in the walker hold about 1.4 GB (the packages' own 128 MB and 1.25 GB are too little).
# A runaway call grows both the activation and argument areas. The walker names the one that fills first;
# the independent evaluators represent both in their activation stack. The full run reads the pinned answers.
DEEP_MEMORY := 1610612736
RUST_DRIVER = rustc --edition 2021 -C opt-level=0 -C debug-assertions=off
# The one driver that runs the deep lines is optimised: a million frames of the evaluator take 75 s at level 0 and 27 s at level 2.
RUST_DEEP_DRIVER = rustc --edition 2021 -C opt-level=2 -C debug-assertions=off
# Macros the whole catalogue shares are defined here when this part needs them: the packages check runs this file in a copy of
# the tree it came from, whose Makefile may not hold them yet.
#
# Every check that starts a run in the background ends it on every way out. A recipe that does so begins with
# $(ends_started), starts each run as a job of its own shell (no `( .. &)`, which hands the run to the host) and begins its
# EXIT trap with `ends $$$$`, which takes everything the shell started, however deep; a signal leaves by that trap too. A
# subshell of a recipe has no pid of its own to ask by, so it ends the run by the pid it started. A shell that is killed
# outright runs no trap: the runs that wait for a signal then end by themselves (ground/while-started.ck). check-live plants
# the three ways out (planted-ends).
ends_started = ends() { for k in $$(pgrep -P $$1 2> /dev/null); do kill -STOP $$k 2> /dev/null && (ends $$k); kill -9 $$k 2> /dev/null || :; done; }; trap 'exit 1' HUP INT TERM
# A recipe that names regions, each name holding the shell's pid as a part between dots (/ck.NAME.$$$$), lets them go on every
# way out: $(leaves) in its EXIT trap, after `ends`. What a shell killed outright leaves goes as later ones end (region/ended.ck).
leaves = echo leave $$$$ | $(FB) > /dev/null 2>&1 || :

# What the compiled C# and Java are asked. Each line of the C# but the queries is compared with run code, the queries with the statements
# Form makes, and LINQ with the library of the language itself, over rows with none, one, and several alike.
define PACKAGES_CSHARP
using System;
using System.Collections.Generic;
using System.Linq;
using Form;
using static Form.Data.DatabaseSchema;
using static Form.Data.WorkedValues;
using static Form.Types.AllotmentTypes;
using Rows = Form.Linq.Enumerable;
Reports.Check();

foreach (var words in new[] { "2026-12-25 17:48:01.25+08", "2024-02-29 00:00:00+00", "infinity" }) Console.WriteLine(MomentRead(words).First());
foreach (var moment in new[] { 0L, 1766656081250000L, 951782399999999L }) Console.WriteLine(MomentSaid(moment));
foreach (var pattern in new[] { "south_%", "%_7", "s%h" }) Console.WriteLine(Runtime.AnyHolds(Like("south 7", pattern)) ? "yes" : "no");
Console.WriteLine(Small("GRÜN Éa"));
Reference Grower(string column) => new("grower", new[] { column }, "", "plant", new[] { "id" });
Tell("lists", Runtime.Same(Grower("plant_id"), Grower("plant_id")) && !Runtime.Same(Grower("plant_id"), Grower("bed")));
var came = new Form.Data.Plans.Moment("2025-12-25 09:48:01+00");
var visit = new Visit("a", 7, null, "gate", null, 4, came, null);
var seconds = Form.Data.CountedColumns.CountedAs("seconds", Form.Data.Tables.TIME_KIND).PlanIn().Through;
foreach (var moment in new[] { "2025-12-25 09:48:01+00", "2025-12-25 09:48:01.5+00" }) Console.WriteLine(seconds.IntoColumn(new Form.Data.Plans.Moment(moment)) is long whole ? ((Form.Data.Plans.Moment)seconds.FromColumn(whole)).Said : "refused");
Tell("records", Runtime.Same(visit, new Visit("a", 7, null, "gate", null, 4, came, null)) && !Runtime.Same(visit, visit with { Order = 3 }) && visit.Grower == 7 && visit.X == 4);
var growers = Form.Data.Tables.RowsOf(PlantTable());
Tell("followed", Runtime.Same(GrowerOfVisit().Followed(visit), growers.Where(Form.Data.Tables.Equals<Plant, Node, long>(Plant.ID, 7L))) && Runtime.Same(GrowerOfVisit().Referring(new Plant(7, "rose", null, null, null, null, null, true, null, null, null)), Form.Data.Tables.RowsOf(VisitsTable()).Where(Form.Data.Tables.Equals<Visit, Node, long>(Visit.GROWER, 7L))) && Runtime.Same(GrowerOfVisit().FollowedFrom(Form.Data.Tables.RowsOf(VisitsTable())), growers.Where(Form.Data.Tables.Exists(Form.Data.Tables.RowsOf(VisitsTable()).Where(Form.Data.Tables.Equals<Visit, Node, long>(Visit.GROWER, Form.Data.Tables.Around<Plant, long>(Plant.ID)))))));
foreach (var made in Form.Network.GraphQueries.StatementsIn(Form.Network.GraphQueries.Views())) Console.WriteLine(made.Name + "\n" + made.Sql);

long[] other = { 2, 9, 11, 2 };
foreach (var own in new[] { new long[] { }, new long[] { 5 }, new long[] { 3, 1, 2, 3, 9, -4, 2 }, Enumerable.Range(0, 40).Select(i => i * 7919L % 31 - 9).ToArray() })
{
    var rows = Rows.From<long>(own);
    var others = Rows.From<long>(other);
    Alike("where", () => rows.Where(v => v % 2 == 0).ToList(), () => own.Where(v => v % 2 == 0));
    Alike("order", () => rows.OrderBy(v => v % 3).ThenByDescending(v => v).ToList(), () => own.OrderBy(v => v % 3).ThenByDescending(v => v));
    Alike("group", () => rows.GroupBy(v => v % 4, (k, g) => k + "=" + g.Sum()).ToList(), () => own.GroupBy(v => v % 4, (k, g) => k + "=" + g.Sum()));
    Alike("join", () => rows.Join(others, v => v, v => v, (a, b) => a * 100 + b).ToList(), () => own.Join(other, v => v, v => v, (a, b) => a * 100 + b));
    Alike("sets", () => rows.Union(others).Except(rows.Intersect(others)).ToList(), () => own.Union(other).Except(own.Intersect(other)));
    Alike("while", () => rows.SkipWhile(v => v > 1).TakeWhile(v => v < 9).ToList(), () => own.SkipWhile(v => v > 1).TakeWhile(v => v < 9));
    Alike("ends", () => rows.Skip(1).Take(3).Concat(rows.TakeLast(2)).ToList(), () => own.Skip(1).Take(3).Concat(own.TakeLast(2)));
    Alike("zip", () => rows.Zip(others, (a, b) => a * b).ToList(), () => own.Zip(other, (a, b) => a * b));
    Alike("average", () => new[] { rows.Average(v => v / 4.0) }, () => new[] { (double?)own.Average(v => v / 4.0) });
    Alike("missing", () => new[] { rows.Average(v => v > 2 ? (long?)v : null) }, () => new[] { own.Average(v => v > 2 ? (long?)v : null) });
    Alike("folded", () => new[] { rows.Aggregate((a, b) => a * 3 + b) }, () => new[] { own.Aggregate((a, b) => a * 3 + b) });
    Alike("left join", () => rows.LeftJoin(others, v => v, w => w, (v, w) => v + " " + w).ToList(), () => own.GroupJoin(other, v => v, w => w, (v, found) => found.Any() ? found.Select(w => v + " " + w) : new[] { v + " 0" }).SelectMany(found => found));
    Alike("lookup", () => rows.ToLookup(v => v % 3).At(0).ToList(), () => own.ToLookup(v => v % 3)[0]);
}

static void Tell(string what, bool holds) => Console.WriteLine(holds ? what : what + " differ");

static string Shown<T>(Func<IEnumerable<T>> made)
{
    try { return string.Join(" ", made().Select(one => one is null ? "none" : one.ToString())); }
    catch (Exception wrong) when (wrong is Fault or InvalidOperationException) { return "refused"; }
}

static void Alike<T>(string what, Func<IEnumerable<T>> ours, Func<IEnumerable<T>> theirs)
{
    if (Shown(ours) != Shown(theirs)) Console.WriteLine(what + ": " + Shown(ours) + " and not " + Shown(theirs));
}
endef
define PACKAGES_JAVA
import form.Runtime;
import form.linq.Enumerable;
import java.util.List;
import java.util.function.Supplier;
import java.util.stream.LongStream;
import java.util.stream.Stream;

public final class Drive {
    static final List<Long> OTHER = List.of(2L, 9L, 11L, 2L);

    static void alike(String what, Supplier<List<?>> ours, Supplier<Stream<?>> theirs) {
        String one = ours.get().toString(), other = theirs.get().toList().toString();
        if (!one.equals(other)) System.out.println(what + ": " + one + " and not " + other);
    }

    public static void main(String[] none) {
        for (List<Long> own : List.of(List.<Long>of(), List.of(5L), List.of(3L, 1L, 2L, 3L, 9L, -4L, 2L), LongStream.range(0, 40).map(i -> i * 7919 % 31 - 9).boxed().toList())) {
            var rows = Enumerable.from(own);
            var others = Enumerable.from(OTHER);
            alike("where", () -> rows.where(v -> v % 2 == 0).select(v -> v * 2).toList(), () -> own.stream().filter(v -> v % 2 == 0).map(v -> v * 2));
            alike("order", () -> rows.orderBy(v -> v % 3).thenBy(v -> v).toList(), () -> own.stream().sorted(java.util.Comparator.comparing((Long v) -> v % 3).thenComparing(v -> v)));
            alike("distinct", () -> rows.concat(others).distinct().toList(), () -> Stream.concat(own.stream(), OTHER.stream()).distinct());
            alike("sets", () -> rows.distinct().intersect(others).toList(), () -> own.stream().distinct().filter(OTHER::contains));
            alike("while", () -> rows.skipWhile(v -> v > 1).takeWhile(v -> v < 9).toList(), () -> own.stream().dropWhile(v -> v > 1).takeWhile(v -> v < 9));
            alike("ends", () -> rows.skip(1L).take(3L).toList(), () -> own.stream().skip(1).limit(3));
            alike("last", () -> rows.takeLast(2L).toList(), () -> own.stream().skip(Math.max(0, own.size() - 2)));
            alike("group", () -> rows.groupBy(v -> v % 4).select(g -> g.key() + "=" + g.sum()).toList(),
                () -> own.stream().map(v -> v % 4).distinct().map(k -> k + "=" + own.stream().filter(v -> v % 4 == k).mapToLong(v -> v).sum()));
            alike("zip", () -> rows.zip(others, (a, b) -> a * b).toList(), () -> LongStream.range(0, Math.min(own.size(), 4)).mapToObj(i -> own.get((int) i) * OTHER.get((int) i)));
            alike("fractions", () -> List.of(rows.append(1L).averageOf(v -> v / 4.0)), () -> Stream.of(Stream.concat(own.stream(), Stream.of(1L)).mapToDouble(v -> v / 4.0).average().getAsDouble()));
            alike("left join", () -> rows.leftJoin(others.distinct(), v -> v, w -> w, (v, w) -> v + " " + w).toList(), () -> own.stream().map(v -> v + " " + (OTHER.contains(v) ? v : null)));
            alike("folded", () -> List.of(rows.aggregateFrom("s", (a, b) -> a + b)), () -> Stream.of("s" + own.stream().map(String::valueOf).collect(java.util.stream.Collectors.joining())));
        }
        for (long place : new long[] {-1, 0, 2, 3}) alike("octet " + place, () -> Runtime.offer(() -> Runtime.byteAt("né", place)).toList(), () -> 0 <= place && place < 3 ? Stream.of((long) "né".getBytes(java.nio.charset.StandardCharsets.UTF_8)[(int) place] & 255) : Stream.of());
        System.out.println("alike");
    }
}
endef
# Typed queries over the classes make types wrote, asked in Java, beside the same two queries as a package that Form runs.
define PACKAGES_JAVA_ASKING
import form.Runtime;
import form.data.Plans.*;
import form.data.Postgres;
import form.data.Tables;
import form.types.AllotmentTypes;
import form.types.AllotmentTypes.*;
import java.util.List;

public final class Asking {
    static void tell(String what, boolean holds) { System.out.println(holds ? what : what + " differ"); }

    static boolean refused(java.util.function.Supplier<?> made) {
        try { made.get(); return false; } catch (form.Fault wrong) { return true; }
    }

    public static void main(String[] none) {
        var plants = Tables.rowsOf(AllotmentTypes.plantTable());
        var visits = Tables.rowsOf(AllotmentTypes.visitsTable());
        var grower = AllotmentTypes.growerOfVisit();
        var came = new Moment("2025-12-25 09:48:01+00");
        var visit = new Visit("a", 7L, null, "gate", null, 4L, came, null);
        var rose = new Plant(7L, "rose", null, null, null, null, null, true, null, null, null);
        tell("followed", grower.followed(visit).equals(plants.where(Tables.<Plant, form.Node, Long>isEqual(Plant.ID, 7L)))
            && grower.referring(rose).equals(visits.where(Tables.isEqual(Visit.GROWER, 7L)))
            && grower.followedFrom(visits).equals(plants.where(Tables.exists(visits.where(
                Tables.isEqual(Visit.GROWER, Tables.around(Plant.ID)))))));
        tell("differs", !grower.followed(visit).equals(plants.where(Tables.isEqual(Plant.ID, 8L)))
            && !Tables.around(Plant.ID).equals(Tables.isEqual(Plant.ID, 7L)));
        tell("refused", refused(() -> Tables.isEqual(Plant.NAME, 4L))
            && refused(() -> Tables.questionOf("astray", plants.where(Tables.isEqual(Visit.X, 4L)))));
        System.out.println(Postgres.writtenOf("large", grower.followed(visit)
            .where(Tables.above(Plant.WEIGHT, new Amount("2.5")))
            .orderBy(Tables.<Plant, String>descending(Plant.NAME)).limit(3L)).sql());
        System.out.println(Postgres.writtenOf("sales", grower.followedFrom(
            visits.where(Tables.above(Visit.CAME, came)))).sql());
        for (var made : form.network.GraphQueries.statementsIn(form.network.GraphQueries.views()))
            System.out.println(made.name() + "\n" + made.sql());
    }
}
endef
define PACKAGES_ASKED
((b.instance b.package r.search) (r.type stall.large (write.named (list) (list) (r.function (b.function (b.instance table.select (list allotment.plant))) (list) (r.block (r.return (r.call table.limit (r.call table.order-by (r.call table.where (r.call table.followed (r.call allotment.grower-of-visit) (r.make allotment.visit "a" 7 (r.make b.missing) "gate" (r.make b.missing) 4 (r.make table.moment "2025-12-25 09:48:01+00") (r.make b.missing))) (r.call table.above (r.literal (b.member-ref allotment.plant allotment.weight)) (r.make table.amount "2.5"))) (r.call table.descending (r.literal (b.member-ref allotment.plant allotment.name)))) 3)))))) (r.type stall.sales (write.named (list) (list) (r.function (b.function (b.instance table.select (list allotment.plant))) (list) (r.block (r.return (r.call table.followed-from (r.call allotment.grower-of-visit) (r.call table.where (r.call table.rows-of (r.call allotment.visits-table)) (r.call table.above (r.literal (b.member-ref allotment.visit allotment.came)) (r.make table.moment "2025-12-25 09:48:01+00"))))))))))
endef
export PACKAGES_CSHARP PACKAGES_JAVA PACKAGES_JAVA_ASKING PACKAGES_ASKED

# $(call stage_folder,FOLDER) makes FOLDER begin its starts with the stage's leaves and the passes (AArch64), as the full run
# does for the targets Form's estimator says emit for. A start of it that fails says which and what it said, as its last words.
stage_folder = for staged in 1 2; do said=$$(if [ $$staged = 1 ]; then CK_NO_BOOT=1 CK_IMAGES=$(1) ./ck run ground/add.ck "$$(pwd -P)/form/stage.aarch64.ck" "$$(pwd -P)/form/passes.aarch64.ck"; else CK_IMAGES=$(1) ./ck run ground/add.ck; fi 2>&1) || { echo "stage: start $$staged of 2 of the folder $(1) (1: the stage's leaves and passes, walked; 2: entered through them) ended with $$?, saying: $$(printf %s "$$said" | tail -c 600)"; exit 1; }; done
# Each writer layout needs its own stage image. Compile once with room for the compiler,
# then let the 128 MiB stage load that code for the renders. Compare Java and Python
# Keep the kind solver and blueprint reader on the same prepared images while parallel renderers rotate their own.
# with the walker and check the framebuffer for calls answered by compiled code.
# Count the reference in the compiler image just made. The candidate also builds and runs at STAGE_BYTES.
# Deno keeps what it translates in the scratch folder too, so a run leaves nothing in its shared cache.
# The reference build copies this recipe into an older checkout. Keep its scratch path here.
scratch_dir = $$(mktemp -d "$${TMPDIR:-/tmp}/ck.XXXXXX")
packages_arm = case "$$(uname -m)" in arm64|aarch64) true;; *) false;; esac

# The wrong programs are built and run this many at once, of the three languages together, each in a folder of its own: each
# takes one of the turns of a pipe and gives it back, so one that never ends (stopped by the alarm) holds one turn and no
# more. Its limit is 40 s of the processor, so other work on the machine does not spend it, and 600 s by the clock for one
# that only waits. drained NAME fails when one of its drivers accepts a mutation, times out or dies by a signal,
# and names each planted run whose own process ended with anything but 0, and with what it ended.
MUTANTS_AT_ONCE := 12
define verify_packages
@set -eu; $(SAID) \
  work=$(scratch_dir); export DENO_DIR="$$work/deno"; \
  $(ends_started); trap 'ends $$$$; $(call fb,drop /ck.write.$$$$) > /dev/null 2>&1 || :; $(call fb,drop /ck.read.$$$$) > /dev/null 2>&1 || :; rm -rf "$$work"' EXIT; \
  ulimit -s 65520; export CK_MEMORY_BYTES=$(STAGE_BYTES); \
  if $(packages_arm); then \
    mkdir "$$work/stage"; export CK_IMAGES="$$work/stage"; \
    ( export CK_MEMORY_BYTES=1073741824; $(call stage_folder,"$$CK_IMAGES"); \
      said=$$(printf 'nums/write.ck\nnums/lang-java.ck\n' | ./ck text nums/write-text.ck 2>&1) || { echo "stage: the Java render that compiles the writer into the stage folder ended with $$?, saying: $$(printf %s "$$said" | tail -c 600)"; exit 1; } ) || exit 1; \
    if [ -n "$${PACKAGES_COUNTS_TO:-}" ]; then export CK_MEMORY_BYTES=1073741824; else $(call stage_folder,"$$CK_IMAGES"); fi; \
    if [ -z "$${PACKAGES_COUNTS_TO:-}" ]; then case "$$(uname -s)" in Darwin) cp -cR "$$CK_IMAGES" "$$work/kind-stage";; *) cp -R "$$CK_IMAGES" "$$work/kind-stage";; esac; fi; \
  fi; \
  no_more() { [ "$$2" -lt 999999 ] || { echo "packages: the $$3 were not counted"; exit 1; }; printf '%s %s %s\n' "$$1" "$$2" "$$3" >> "$$work/counts"; }; \
  base=; short=; held=; based=; counted=; \
  if [ -n "$${PACKAGES_COUNTS_TO:-}" ]; then held="the counts of the tree another came from"; \
  else base=$$(git rev-parse -q --verify "$(BASE)^{commit}" 2> /dev/null || true); \
    if [ -z "$$base" ]; then held="git names no $(BASE) here, so it is held against nothing"; \
    elif git diff --quiet "$$base" -- . && [ -z "$$(git ls-files -o --exclude-standard)" ]; then held="this tree is $(BASE)'s own, so the count is its"; base=; \
    else short=$$(printf %s "$$base" | cut -c1-7); \
      counted=$$({ echo "$$base"; echo "$(CC) $(CFLAGS)"; $(CC) --version; shasum -a 256 ground/checks/packages.mk $(PACKAGE_COMPARISON_INPUTS) | cut -c1-64; echo "$${JAVA_HOME:-}"; \
        for tool in "javac -version" "deno --version" "go version" "rustc --version" "dotnet --version"; do $$tool 2>&1 || echo "no $$tool"; done; uname -sm; } | shasum -a 256 | cut -c1-64); \
      if [ -s "$(BASE_COUNTS)/$$counted" ]; then touch "$(BASE_COUNTS)/$$counted"; cp "$(BASE_COUNTS)/$$counted" "$$work/base.counts"; based=; \
        echo "packages: the counts of $(BASE) ($$short) were asked by an earlier run at the same content, kept in $(BASE_COUNTS)"; \
      else ( trap 'echo $$? > "$$work/base.status"' EXIT; bt="$$work/base"; mkdir "$$bt"; git archive "$$base" | tar -x -C "$$bt"; \
        cp ground/checks/packages.mk "$$bt/ground/checks/"; cp $(PACKAGE_COMPARISON_INPUTS) "$$bt/nums/"; \
        cd "$$bt" || exit 1; \
        $(MAKE) --no-print-directory ck; \
        export CK_IMAGES="$$work/base-images" CK_CODE="$$work/base-code" CK_DIGESTS="$$work/base-digests"; \
        mkdir -p "$$CK_IMAGES" "$$CK_CODE" "$$CK_DIGESTS"; \
        if $(packages_arm); then export CK_MEMORY_BYTES=1073741824; $(call stage_folder,"$$CK_IMAGES"); fi; \
        counts() { PACKAGES_COUNTS_TO="$$work/base.counts" $(MAKE) --no-print-directory TURN="$(TURN)" TURN_DIR="$(TURN_DIR)" held-back-packages; }; \
        counts || { git -C "$(CURDIR)" show "$$base:nums/libraries.ck" | cmp -s - nums/libraries.ck && exit 1; \
          echo "packages: $(BASE)'s nodes do not render under this tree's nums/libraries.ck, so they are counted under their own"; \
          git -C "$(CURDIR)" show "$$base:nums/libraries.ck" > nums/libraries.ck; counts; } ) > "$$work/base.out" 2>&1 & based=$$!; fi; fi; fi; \
  named() { printf '%s' "$${1%.ck}" | tr / -; }; compiled() { printf '%s\n%s\n' 'saved("compiled")' "$$1" | ./ck text nums/ask.ck; }; modules() { compiled "$$1" | awk -F'\t' '{ print $$1 ":" tolower($$2) }'; }; \
  mkfifo "$$work/turns"; exec 9<> "$$work/turns"; printf '%$(MUTANTS_AT_ONCE)s' '' >&9; \
  pool=; pooled() { dd bs=1 count=1 <&9 > /dev/null 2>&1; { ( "$$@" ) || : > "$$work/$$1.failed"; printf . >&9; } & pool="$$pool $$!:$$1:$$2"; }; \
  drained() { unwell=; for p in $$pool; do r=0; wait "$${p%%:*}" || r=$$?; [ "$$r" = 0 ] || { unwell=yes; echo "packages: the planted run $${p#*:} (process $${p%%:*}) ended with $$r"; }; done; pool=; [ -z "$$unwell" ] && [ ! -e "$$work/$$1.failed" ]; }; \
  refused_program() { language=$$1; mutation=$$2; shift 2; status=0; \
    perl -MPOSIX=WNOHANG -e '$$p = fork; defined $$p or exit 125; if (!$$p) { exec @ARGV; exit 127 } $$began = time; \
      while (1) { for (1 .. 20) { $$r = waitpid $$p, WNOHANG; $$s = $$?; last if $$r; select undef, undef, undef, 0.05 } last if $$r; \
        $$waited = time - $$began; $$used = 0; $$used = $$used * 60 + $$_ for split /[:-]/, `ps -o time= -p $$p`; \
        if ($$used > 40 || $$waited > 600) { kill 9, $$p; waitpid $$p, 0; printf "stopped after %.0f s of the processor and %d s by the clock\n", $$used, $$waited; exit 124 } } \
      exit(($$s & 127) ? 128 + ($$s & 127) : $$s >> 8)' "$$@" > "$$d/refusal.out" 2>&1 || status=$$?; \
    case "$$language/$$status" in Go/1|Go/2|Rust/1|Rust/101|TypeScript/1) return 0;; esac; \
    echo "packages: $$language mutation $$mutation needed a refusal, got status $$status"; head -c 320 "$$d/refusal.out"; return 1; }; \
  packages=$$(compiled all | cut -f1 | tr '\n' ' '); test -n "$$packages" || { echo "the packages written for the compilers were not answered (saved(\"compiled\"))"; exit 1; }; \
  ( $(subst 0:*,1:*,$(SAID)) if [ -n "$${PACKAGES_COUNTS_TO:-}" ]; then exit 0; fi; test -z "$$(printf '%s\n' 'saved("words-twice")' lens/words.ck | ./ck text nums/ask.ck)" || { echo "a word of lens/words.ck is written twice"; exit 1; }; \
  printf '(bind lens.words {| (quote (list (lens.lexeme "a" root) (lens.lexeme "b" root) (lens.lexeme "a" root)))})' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/twice.ck"; \
  test "$$(printf '%s\n' 'saved("words-twice")' "$$work/twice.ck" | ./ck text nums/ask.ck)" = a || { echo "a word written twice was not listed"; exit 1; }; \
  unnamed=$$(printf '%s\n' 'saved("words-lacking")' $$packages nums/write.ck nums/lang-*.ck | ./ck text nums/ask.ck); \
  test -z "$$unnamed" || { echo "a package or a writer file uses a word that lens/words.ck lacks: $$(printf '%s\n' "$$unnamed" | head -3)"; exit 1; }; \
  printf '%s\n%s\n%s' nums/bml-alphabet.ck '(r.type bml.digits' '(r.type #1152921521786799999' | ./ck text lens/replace.ck lens/all.ck > "$$work/unnamed.ck"; \
  test "$$(printf '%s\n' 'saved("words-lacking")' "$$work/unnamed.ck" | ./ck text nums/ask.ck | tr '\t' ' ')" = "$$work/unnamed.ck #1152921521786799999" || { echo "a word the lexicon lacks was not listed"; exit 1; }; \
  if printf '%s\n%s\n%s' nums/bml-alphabet.ck r.type r.type | ./ck text lens/replace.ck lens/all.ck > /dev/null 2>&1; then echo "a text that stands in six places of a view was replaced"; exit 1; fi; \
  printf '%s\nc a\nd' "$$work/twice.ck" | ./ck text lens/mint.ck > "$$work/minted.ck"; \
  test "$$(./ck text lens/to-words.ck lens/all.ck < "$$work/minted.ck" | tr -d '\n' | tr -s ' ')" = '(bind lens.words {| (quote (list (lens.lexeme "a" root) (lens.lexeme "c" #500088685277468) (lens.lexeme "d" #508741892561258) (lens.lexeme "b" root)))})' || { echo "minting into a lexicon of three rows, one word written twice, did not drop the second and give the two names it lacked the numbers their words derive"; exit 1; }; \
  test "$$(printf '%s\nd c' "$$work/twice.ck" | ./ck text lens/mint.ck | ./ck text lens/to-words.ck lens/all.ck | grep -o '"[cd]" #[0-9]*' | sort | tr '\n' ' ')" = '"c" #500088685277468 "d" #508741892561258 ' || { echo "two words minted in the other order took other numbers"; exit 1; }; \
  printf '%s\nc d' "$$work/minted.ck" | ./ck text lens/mint.ck | cmp -s - "$$work/minted.ck" || { echo "a name the lexicon has was minted again"; exit 1; }; \
  printf 'lens/words.ck\n' | ./ck text lens/mint.ck | cmp -s - lens/words.ck || { echo "minting nothing changed lens/words.ck"; exit 1; }; \
  printf '%s' '{mintLocal | mintLocal}' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/local.ck"; \
  if printf 'lens/words.ck\nmintLocal\000%s\n' "$$work/local.ck" | CK_NO_BOOT=1 CK_IMAGES= ./ck text lens/mint.ck > "$$work/collision"; then echo "a minted word hid a stored local name"; exit 1; fi; \
  printf '(list "would hide local" "mintLocal" "%s")' "$$work/local.ck" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/refusal.ck"; \
  grep -q '^fault ' "$$work/collision" && sed 's/^fault //' "$$work/collision" | ./ck text form/from-print.ck | cmp -s - "$$work/refusal.ck" || { echo "the refusal lost the conflicting word or its source"; exit 1; }; \
  $(SETTLED_NUMBERED); \
  test "$$(./ck text lens/hands.ck | awk -F'\t' '$$1 == "json.peek" || $$1 == "root" { printf "%s: %s; ", $$1, $$3 }')" = "root: declared; json.peek: permanent definition; " || { echo "lens/hands.ck did not say how a declared and a legacy row came by its number"; exit 1; }; \
  printf '%s\n%s\n%s\n%s' translation/json.ck -1 -2 '(bind json.peek' | ./ck text lens/replace.ck lens/all.ck > "$$work/json-edited.ck"; \
  original=$$(printf '%s\n' translation/json.ck | ./ck text lens/derive.ck | ./ck text lens/binding-rows.ck); \
  edited=$$(printf '%s\n' "$$work/json-edited.ck" | ./ck text lens/derive.ck | ./ck text lens/binding-rows.ck); \
  { printf '%s\n' "$$original"; echo EDIT; printf '%s\n' "$$edited"; } | awk -F'\t' '/^EDIT$$/ { edit=1; next } !edit { e[$$1]="e" $$2; c[$$1]=$$3; d[$$1]=$$4; n++; next } { m++; if(e[$$1]!="e" $$2 || (c[$$1]!=$$3)!=($$1=="json.peek")) bad=1; if(d[$$1]!=$$4) { affected++; if($$1=="json.digit?") bad=1 } } END {exit bad || n!=m || affected<2}' || { echo "edited json.peek changed a reference or failed to invalidate its callers"; exit 1; }; \
  rebound() { printf '%s\n' "$$@" | ./ck text lens/derive.ck | ./ck text lens/binding-rows.ck | awk -F'\t' '$$1 == "json.peek" { print $$2, $$5 }'; }; \
  test "$$(rebound "$$work/json-edited.ck" translation/json.ck)" = "$$(rebound translation/json.ck "$$work/json-edited.ck")" && rebound translation/json.ck "$$work/json-edited.ck" | grep -q ' rebound$$' || { echo "json.peek bound two ways in two files was not named rebound with the number it has, in either order"; exit 1; }; \
  if printf '%s\n(' "$$work/twice.ck" | ./ck text lens/mint.ck > /dev/null 2>&1; then echo "a name that cannot be a word was minted"; exit 1; fi; \
  printf '(bind lens.words {| (quote (list (lens.lexeme "a" root) (lens.lexeme "x" #500088685277468)))})' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/held.ck"; \
  if printf '%s\nc' "$$work/held.ck" | ./ck text lens/mint.ck > "$$work/held.said" 2>&1; then echo "a name whose number another word holds was minted"; exit 1; fi; \
  sed -n 's/^fault //p' "$$work/held.said" | ./ck text lens/show-canonical.ck lens/all.ck | grep -qF '"one number with" "x"' || { echo "a name whose number another word holds was not refused with that word: $$(cat "$$work/held.said")"; exit 1; }; \
  cp nums/bml-tree.ck "$$work/unlisted.ck"; \
  printf '%s\n' "$$work/unlisted.ck" nums/lang-python.ck nums/view-patterns.ck bmf/items.ck | ./ck text nums/write-text.ck > "$$work/unlisted.text" 2>&1 || { status=$$?; tail -c 400 "$$work/unlisted.text"; echo "unlisted Python render ended with $$status"; exit 1; }; \
  if grep -q '^fault ' "$$work/unlisted.text" || ! test -s "$$work/unlisted.text"; then echo "a language that names no package refused a package with no row in nums/packages.ck"; exit 1; fi; \
  test "$$(printf '%s\n' "$$work/unlisted.ck" nums/lang-java.ck nums/view-patterns.ck bmf/items.ck | ./ck text nums/write-text.ck 2>&1 | head -1 | sed -n 's/^fault //p' | ./ck text form/from-print.ck | ./ck text lens/to-words.ck lens/all.ck | head -1 | cut -c1-15)" = '(list e.no-path' || { echo "a package with no row in nums/packages.ck was written with a header of nothing"; exit 1; }; ) > "$$work/words.out" 2>&1 & words=$$!; \
  ( if [ -d "$$work/kind-stage" ]; then export CK_IMAGES="$$work/kind-stage"; fi; $(KIND_FILES) > "$$work/files.ck"; \
  kinds_all() { printf 'check\n%s\n' "$$work/files.ck" | CK_MEMORY_BYTES=1073741824 ./ck text nums/kind-check.ck; }; \
  ./ck run ground/kind-projections.ck > "$$work/kinds.projections" && grep -qx 'node #33' "$$work/kinds.projections" || { cat "$$work/kinds.projections"; exit 1; }; \
  kinds_all > "$$work/kinds.all" || { head -c 600 "$$work/kinds.all"; exit 1; }; \
  test "$$(cut -c1-3 "$$work/kinds.all" | head -1)" = 'ok ' || { echo "kinds: nums/kinds.ck is not what the solver answers for the nodes now (make kinds asks again)"; head -40 "$$work/kinds.all"; exit 1; }; \
  no_more kind-conflicts "$$(sed -n '1s/^ok [0-9]* kind rows, \([0-9]*\) conflicts.*/\1/p' "$$work/kinds.all")" "conflicts between a declared kind and what the nodes say"; \
  no_more kinds-unproved "$$(sed -n '1s/.* unproved \([0-9]*\),.*/\1/p' "$$work/kinds.all")" "fields the solver has no proof for"; \
  [ -z "$${PACKAGES_COUNTS_TO:-}" ] || exit 0; \
  cmp -s nums/kinds.ck "$(KINDS_KEPT)/$$($(KINDS_KEY))" || { echo "kinds: the answer kept under the digest of ck and the node files is not nums/kinds.ck"; exit 1; }; \
  shapes_all() { ./ck text nums/blueprint-check.ck < /dev/null; }; \
  shapes_all > "$$work/shapes.all" || { head -c 600 "$$work/shapes.all"; exit 1; }; \
  test "$$(cut -c1-3 "$$work/shapes.all" | head -1)" = 'ok ' || { echo "blueprints: a composite of the packages does not conform to its blueprint (nums/blueprints.ck)"; head -20 "$$work/shapes.all"; exit 1; }; \
  kinds_tree="$$work/kinds"; mkdir -p "$$kinds_tree"; cp -R nums bmf lens ice form region "$$kinds_tree"/; cp ck "$$kinds_tree/ck"; \
  printf '(list "nums/part.ck" "bmf/items.ck" "nums/bml-alphabet.ck" "nums/blueprints.ck" "nums/write-text.ck" "nums/bml.ck" "lens/words.ck" "nums/names.ck")' | ./ck text lens/to-nodes.ck lens/all.ck > "$$kinds_tree/callers.ck"; \
  (cd "$$kinds_tree" && printf 'write\ncallers.ck\n' | ./ck text nums/kind-check.ck > .ck-kinds && mv .ck-kinds nums/kinds.ck && printf 'write\ncallers.ck\n' | ./ck text nums/kind-check.ck | cmp -s - nums/kinds.ck) || { echo "kinds: storing the answer again gives another answer"; exit 1; }; \
  cp "$$kinds_tree/nums/kinds.ck" "$$work/kinds.small"; \
  kk() { (cd "$$kinds_tree" && $(KINDS_KEY)); }; k1=$$(kk); cp "$$kinds_tree/nums/scope.ck" "$$work/scope.saved"; printf ' ' >> "$$kinds_tree/nums/scope.ck"; k2=$$(kk); \
  cp "$$work/scope.saved" "$$kinds_tree/nums/scope.ck"; mv "$$kinds_tree/ck" "$$work/ck.saved"; { cat "$$work/ck.saved"; printf x; } > "$$kinds_tree/ck"; k3=$$(kk); mv -f "$$work/ck.saved" "$$kinds_tree/ck"; \
  [ "$$k1" != "$$k2" ] && [ "$$k1" != "$$k3" ] && [ "$$k1" = "$$(kk)" ] || { echo "kinds: the key of a kept answer did not move with a node file or with ck, or did not come back"; exit 1; }; \
  kinds_first() { (cd "$$kinds_tree" && printf 'check\ncallers.ck\n' | ./ck text nums/kind-check.ck | head -1 | cut -c1-7 | sed 's/^ok .*/ok/'); }; \
  test "$$(kinds_first)" = 'ok' || { echo "kinds: a copy of the tree with a scope of four does not check: $$(kinds_first)"; exit 1; }; \
  ./ck text lens/to-words.ck lens/all.ck < "$$work/kinds.small" > "$$work/kinds.txt"; \
  plant_rows() { sed "$$1" "$$work/kinds.txt" > "$$work/kinds.planted"; if cmp -s "$$work/kinds.txt" "$$work/kinds.planted"; then echo "kinds: the plant '$$1' changed nothing"; exit 1; fi; \
    ./ck text lens/to-nodes.ck lens/all.ck < "$$work/kinds.planted" > "$$kinds_tree/nums/kinds.ck"; \
    test "$$(kinds_first)" = 'differs' || { echo "kinds: stored rows changed by '$$1' were not refused: $$(kinds_first)"; exit 1; }; cp "$$work/kinds.small" "$$kinds_tree/nums/kinds.ck"; }; \
  plant_rows 's/(write.row bmf.atom node)/(write.row bmf.atom int)/'; \
  plant_rows 's/(write.row bmf.atom node)/(write.row bmf.atom node) (write.row bmf.walk node)/'; \
  plant_rows 's/(write.row bmf.atom node)//'; \
  plant_rows 's/(list (b.local part.bind-each 0) "unproved" (list "elements" list))/(list (b.local part.bind-each 0) "open" "anything")/'; \
  plant_rows 's|(list "nums/bml-alphabet.ck" 9 |(list "nums/bml-alphabet.ck" 10 |'; \
  plant_node() { ./ck text lens/to-words.ck lens/all.ck < "$$1" > "$$work/node.txt"; sed "$$2" "$$work/node.txt" > "$$work/node.planted"; \
    if cmp -s "$$work/node.txt" "$$work/node.planted"; then echo "kinds: the plant '$$2' changed nothing in $$1"; exit 1; fi; \
    ./ck text lens/to-nodes.ck lens/all.ck < "$$work/node.planted" > "$$kinds_tree/$$1"; \
    test "$$(kinds_first)" = 'differs' || { echo "kinds: $$1 changed by '$$2' was not refused: $$(kinds_first)"; exit 1; }; cp "$$1" "$$kinds_tree/$$1"; }; \
  plant_node bmf/items.ck 's/(r.make bmf.atom (r.parameter 0))/(r.literal 5)/'; \
  plant_node nums/part.ck 's/(b.function int b.method)/(b.function text b.method)/'; \
  plant_node nums/bml-alphabet.ck 's/(r.if-else (r.call bml.letter (r.parameter 0))/(r.if-else (r.call bml.letter "a")/'; \
  plant_node nums/bml-alphabet.ck 's/(r.return (r.literal (bmf.range 48 57)))/(r.return (r.make bmf.range 48))/'; \
  plant_node nums/reasons.ck 's/(write.row kinds.beside/(write.row part.checked (list "open" "anything")) (write.row kinds.beside/'; \
  plant_node nums/reasons.ck 's/(write.row kinds.beside/(write.row part.dispatcher (list "perhaps" "anything")) (write.row kinds.beside/'; \
  cp "$$kinds_tree/callers.ck" "$$work/files.small"; \
  printf '(list "nums/part.ck" "bmf/items.ck" "nums/bml-alphabet.ck" "nums/blueprints.ck" "nums/write-text.ck" "nums/bml.ck" "lens/words.ck" "nums/names.ck" "nums/bml-reader.ck")' | ./ck text lens/to-nodes.ck lens/all.ck > "$$kinds_tree/callers.ck"; \
  test "$$(kinds_first)" = 'differs' || { echo "kinds: a new file that names a function of the scope was not refused: $$(kinds_first)"; exit 1; }; cp "$$work/files.small" "$$kinds_tree/callers.ck"; \
  test "$$(kinds_first)" = 'ok' || { echo "kinds: the copy of the tree stopped checking"; exit 1; }; \
  shapes_first() { (cd "$$kinds_tree" && ./ck text nums/blueprint-check.ck < /dev/null | head -1 | cut -c1-7 | sed 's/^ok .*/ok/'); }; \
  test "$$(shapes_first)" = 'ok' || { echo "blueprints: the copy of the tree does not conform: $$(shapes_first)"; exit 1; }; \
  plant_shape() { ./ck text lens/to-words.ck lens/all.ck < "$$1" > "$$work/shape.txt"; sed "$$2" "$$work/shape.txt" > "$$work/shape.planted"; \
    if cmp -s "$$work/shape.txt" "$$work/shape.planted"; then echo "blueprints: the plant '$$2' changed nothing in $$1"; exit 1; fi; \
    ./ck text lens/to-nodes.ck lens/all.ck < "$$work/shape.planted" > "$$kinds_tree/$$1"; \
    test "$$(shapes_first)" = 'differs' || { echo "blueprints: $$1 changed by '$$2' was not refused: $$(shapes_first)"; exit 1; }; cp "$$1" "$$kinds_tree/$$1"; }; \
  plant_shape bmf/items.ck 's/(r.member bmf.parser 1 (r.parameter 1))/(r.member bmf.parser "one" (r.parameter 1))/'; \
  plant_shape bmf/items.ck 's/(r.member bmf.parser 1 (r.parameter 1))/(r.member bmf.parser 1 (r.parameter 1) 7)/'; \
  plant_shape bmf/items.ck 's/(r.member bmf.parser 1 (r.parameter 1))/(r.for (r.parameter 1))/'; \
  plant_shape bmf/items.ck 's/(b.member bmf.position int)/(b.member bmf.position)/'; \
  plant_shape nums/bml-alphabet.ck 's/(r.literal (bmf.range 48 57))/(r.literal (bmf.range 48 "9"))/'; \
  plant_shape nums/blueprints.ck 's/(r.type r.parameter (b.object (b.member blueprint.place int)))/(r.type r.parameter (b.object (b.member blueprint.place text)))/'; \
  plant_shape nums/blueprints.ck 's/(b.member blueprint.key root)/(b.member blueprint.key int)/'; \
  plant_shape nums/blueprints.ck 's/(b.member blueprint.parts (b.variadic blueprint.part))$$/(b.member blueprint.parts (b.variadic b.method))/'; \
  test "$$(shapes_first)" = 'ok' || { echo "blueprints: the copy of the tree stopped conforming"; exit 1; }; \
  head -1 "$$work/shapes.all" | sed 's/^ok /blueprints: /'; \
  echo "blueprints: every composite of a declared blueprint in the scope has the parts its blueprint says (nums/blueprints.ck, the meta blueprint among them); a part of another kind, a part too many, a node of no declared shape, a member without its kind, a wrong part in a literal of a declared object, and three changes of the blueprints themselves (a part kind, the key of the meta blueprint, its parts) are each refused"; \
  head -1 "$$work/kinds.all" | sed 's/^ok /kinds: /'; \
  echo "kinds: nums/kinds.ck is what the solver answers for the nodes and what the cache keeps under the digest of ck and the node files, whose key moves with either; and in a copy with a scope of four asking again changes nothing; a wrong row, a row with no proof, a dropped row, a changed reason, a changed count, four changes of the nodes (a result that changes kind, a declared result that conflicts, a caller that no longer pays, a make of the wrong count), a reason for a field that has its proof, a reason of an unknown word and a new file that names a function are each refused";) > "$$work/kinds.out" 2>&1 & kinds=$$!; \
  gopackages=$$(compiled go | cut -f1 | tr '\n' ' '); \
  views=; if [ -z "$${PACKAGES_COUNTS_TO:-}" ]; then views="nums/query.ck nums/reflect.ck nums/antt.ck"; fi; \
  replay_returns() { ( \
    dir="$$1"; label="$$2"; extra="$$3"; shift 3; \
    for sample in automatic observed faulted bounded0 bounded1 $$extra; do \
      ./ck run nums/check-returns.ck < "$$dir/$$sample.ck" > "$$dir/$$sample.out" || exit 1; \
      cmp "$$dir/$$sample.id" "$$dir/$$sample.out" || { echo "Form and $$label disagree about $$sample"; exit 1; }; \
    done; \
    for sample in "$$@"; do \
      if ./ck run nums/check-returns.ck < "$$dir/$$sample.ck" > "$$dir/refusal"; then echo "accepted altered $$label history $$sample"; exit 1; fi; \
      grep -q '^fault ' "$$dir/refusal" || { echo "no refusal for $$label history $$sample"; exit 1; }; \
    done; \
    echo "packages: Form replayed $$label call windows and refused altered histories"; \
  ); }; \
  if [ -n "$$views" ]; then \
    printf window | ./ck text nums/reflect-reference.ck > "$$work/native.ck"; \
    ./ck run nums/check-returns.ck < "$$work/native.ck" > "$$work/native.out"; \
  fi; \
  { if [ -n "$$views" ]; then echo "nums/reflect.ck watch-python"; for l in java csharp go typescript rust; do echo "nums/reflect.ck watch-$$l"; if [ "$$l" != rust ]; then echo "nums/antt.ck watch-$$l"; fi; done; fi; for p in nums/write.ck nums/compile.ck $$views $$packages; do for l in java python csharp typescript bml rust; do echo "$$p $$l"; done; done; for p in $$views $$gopackages; do echo "$$p go"; done; if [ -n "$$views" ]; then for l in java python csharp typescript bml; do echo "data/linq.ck $$l"; done; fi; } | awk '!seen[$$0]++' > "$$work/renders"; \
  export work; xargs -P $(RENDERS) -L 1 sh -c 'name="$$work/$$(printf %s "$${0%.ck}" | tr / -).$$1"; case "$$1" in watch-*) unit=$${0#nums/}; lens="ground/$${unit%.ck}-$${1#watch-}.ck";; *) lens="nums/lang-$$1.ck";; esac; if printf "%s\n%s\n" "$$0" "$$lens" | ./ck text nums/write-text.ck > "$$name" 2> "$$name.err"; then echo 0 > "$$name.rc"; else echo 1 > "$$name.rc"; fi' < "$$work/renders"; \
  rendered=$$(ls "$$work"/*.rc | wc -l | tr -d ' '); asked=$$(wc -l < "$$work/renders" | tr -d ' '); \
  test "$$rendered" = "$$asked" || { echo "a render did not run, or two wrote one file: $$rendered results of $$asked renders"; exit 1; }; \
  answered() { for f in "$$@"; do case "$$f" in *.rc) continue;; esac; test "$$(cat "$$f.rc")" = 0 && test -s "$$f" && ! grep -q '^fault ' "$$f" || { echo "  $$f did not answer text"; head -c 500 "$$f"; cat "$$f.err" 2>/dev/null | head -c 500; echo; return 1; }; done; }; \
  answered "$$work"/*.python "$$work"/*.csharp "$$work"/*.typescript "$$work"/*.java "$$work"/*.bml "$$work"/*.rust "$$work"/*.go; \
  if [ -z "$${PACKAGES_COUNTS_TO:-}" ]; then for rc in "$$work"/*.watch-*.rc; do answered "$${rc%.rc}"; done; \
    reason_holds() { tr '\n' ' ' < "$$1" | sed 's/  *\*  */ /g; s/  */ /g' | grep -Fq "open bmf.each $$why"; }; \
    why=$$(./ck text lens/to-words.ck lens/all.ck < nums/reasons.ck | awk -F'"' '/write.row bmf.each/{seen=1} seen && /"open"/{print $$4;exit}'); test -n "$$why"; \
    for lang in java typescript rust go; do \
      view="$$work/bmf-items.$$lang"; reason_holds "$$view" || { echo "missing bmf.each reason in $$lang"; exit 1; }; \
      sed 's/open bmf.each/open bmf.atom/g' "$$view" > "$$work/wrong-reason"; \
      if reason_holds "$$work/wrong-reason"; then echo "a reason moved to a different function passed in $$lang"; exit 1; fi; \
    done; \
    printf '%s\n' '"nums/arm.ck" written("nums/lang-java.ck")' | ./ck text nums/ask.ck > "$$work/asked.output"; \
    wide() { awk 'length > 120 { print FILENAME, FNR, length; exit 1 }' "$$@"; }; \
    wide "$$work"/*.java || { echo "an emitted Java line exceeds 120 columns"; exit 1; }; \
    if printf '    "%0130d",\n' 0 | wide > /dev/null; then echo "a Java line that is one text alone was accepted"; exit 1; fi; \
    if printf '    first("%0100d", second, third);\n' 0 | wide > /dev/null; then echo "a Java line of code over 120 columns was accepted"; exit 1; fi; \
    { cat "$$work/nums-arm.java"; echo; } | cmp - "$$work/asked.output" || { echo "the query and package writer gave different Java"; exit 1; }; \
  fi; \
  if $(packages_arm) && [ -z "$${PACKAGES_COUNTS_TO:-}" ]; then \
    mkdir "$$work/walking"; $(call begun,"$$work/walking"); \
    for l in java python; do printf 'nums/write.ck\nnums/lang-%s.ck\n' $$l | CK_IMAGES="$$work/walking" CK_MEMORY_BYTES=1073741824 ./ck text nums/write-text.ck > "$$work/walking/by-walker.$$l"; \
      cmp "$$work/walking/by-walker.$$l" "$$work/nums-write.$$l" || { echo "packages: the $$l of nums/write.ck written by code differs from the walker's"; exit 1; }; done; \
    printf 'nums/write.ck\nnums/lang-java.ck\n' | CK_FB=/ck.write.$$$$ ./ck text nums/write-text.ck | cmp - "$$work/nums-write.java"; \
    used=$$($(MAKE) -s ask Q="region(\"/ck.write.$$$$\") saved(\"walked-share\")" | awk -F'\t' '{print $$3}'); \
    [ "$${used:-0}" -gt 0 ] || { echo "packages: the writer did not run as code ($${used:-none} uses by code)"; exit 1; }; \
    echo "writer: every render above was written by the writer's code within 128 MB, and nums/write.ck in Java and Python is byte for byte the walker's"; \
  fi; \
  if [ -z "$${PACKAGES_COUNTS_TO:-}" ]; then (CK_FB=/ck.read.$$$$ CK_MEMORY_BYTES=268435456 ./ck run ground/writer-reads-back.ck < "$$work/nums-write.bml" > "$$work/read-back" 2>&1 || true) & fi; \
  sed 's/^    let MAY_FAIL: Int = 1;$$/    let MAY_FAIL: Int = 5;/' "$$work/nums-write.bml" > "$$work/planted.bml"; \
  if cmp -s "$$work/nums-write.bml" "$$work/planted.bml"; then echo "the plant in the BML of the writer changed nothing"; exit 1; fi; \
  if [ -z "$${PACKAGES_COUNTS_TO:-}" ]; then mkdir -p "$$work/cold/Library/Caches"; mkdir -m 700 "$$work/cold/digests" "$$work/cold/images"; (env -u CK_CODE HOME="$$work/cold" CK_DIGESTS="$$work/cold/digests" CK_IMAGES="$$work/cold/images" CK_MEMORY_BYTES=335544320 ./ck run ground/writer-reads-back.ck < "$$work/planted.bml" > "$$work/read-back.planted" 2>&1 || true) & fi; \
  printf 'fault (#16)\n' > "$$work/planted"; echo 0 > "$$work/planted.rc"; \
  if answered "$$work/planted" > /dev/null; then echo "a fault was taken for an answer"; exit 1; fi; \
  : > "$$work/empty"; echo 0 > "$$work/empty.rc"; \
  if answered "$$work/empty" > /dev/null; then echo "an empty answer was taken for text"; exit 1; fi; \
  for f in "$$work"/*.java; do printf '%s %s\n' "$$(sed -n 's/^package \(.*\);$$/\1/p' "$$f")" "$$(sed -n 's/^public final class \([A-Za-z]*\) {$$/\1/p' "$$f")"; done > "$$work/names"; \
  test "$$(grep -c '^form\.[a-z]* [A-Z][A-Za-z]*$$' "$$work/names")" = "$$(wc -l < "$$work/names" | tr -d ' ')"; \
  test "$$(sort -u "$$work/names" | wc -l | tr -d ' ')" = "$$(wc -l < "$$work/names" | tr -d ' ')"; \
  documented() { awk '/^ +(private |public )?(static [^=;]*\(|record |interface |sealed interface )/ { if (prev !~ /\*\/ *$$/) { print FILENAME ": " $$0; bad = 1 } } { prev = $$0 } END { exit bad }' "$$@"; }; \
  documented "$$work"/*.java; \
  printf '    static long f(long x) {\n' > "$$work/planted.java"; \
  if documented "$$work/planted.java" > /dev/null; then echo "the Javadoc rule accepted a function without one"; exit 1; fi; \
  plain_choice() { ! grep -n 'Object\.class::cast' "$$@"; }; \
  plain_choice "$$work"/*.java || { echo "an answer was cast to Object where ordered choice is written"; exit 1; }; \
  printf '        () -> Stream.of(1L).map(Object.class::cast),\n' > "$$work/cast.java"; \
  if plain_choice "$$work/cast.java" > /dev/null; then echo "a cast of an answer to Object was accepted"; exit 1; fi; \
  chosen() { grep -q ' when(' "$$1" && ! grep -q ' : Stream\.<' "$$1"; }; \
  chosen "$$work/nums-write.java" || { echo "the Java of the writer does not write ordered choice with when"; exit 1; }; \
  printf 'x = when(c, () -> a);\nreturn (c ? Stream.of(1L) : Stream.<Long>empty());\n' > "$$work/ternary.java"; \
  if chosen "$$work/ternary.java"; then echo "a ternary arm was taken for ordered choice"; exit 1; fi; \
  probe() { printf '((b.instance b.package r.search) (r.type projection.select (r.function (b.function b.any %s) (list) (r.block (r.return (r.subscript (r.parameter 0) 0))))))' "$$1" | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/probe-$$1.ck"; printf '%s\nnums/lang-%s.ck\n' "$$work/probe-$$1.ck" "$$2" | ./ck text nums/write-text.ck > "$$work/probe-$$1.$$2"; }; \
  probe b.any typescript; probe node typescript; probe b.any python; \
  printf '((b.instance b.package r.search) (r.type projection.select (r.function (b.function root b.any) (list) (r.block (r.return (r.literal bml.numeric))))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/literal.ck"; \
  printf '%s\nnums/lang-typescript.ck\n' "$$work/literal.ck" | ./ck text nums/write-text.ck > "$$work/literal.ts"; \
  grep -Fq 'new Entry("bml.numeric")' "$$work/literal.ts" && grep -Fq 'return NUMERIC;' "$$work/literal.ts" || { echo "the blueprint literal lost its value"; exit 1; }; \
  if [ -z "$${PACKAGES_COUNTS_TO:-}" ]; then \
  printf '((b.instance b.package r.search) (r.type e.undocumented (r.function (b.function b.any) (list) (r.block (r.return (r.call count ""))))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/undocumented.ck"; \
  if printf '%s\nnums/lang-typescript.ck\n' "$$work/undocumented.ck" | ./ck text nums/write-text.ck > "$$work/undocumented.planted" 2>&1; then echo "a function with no doc row in nums/names.ck was written"; exit 1; fi; \
  test "$$(sed 's/^fault //' "$$work/undocumented.planted" | ./ck text lens/show-canonical.ck lens/all.ck)" = '(list e.undocumented "e.undocumented")' || { echo "a function with no doc row in nums/names.ck was written, not refused undocumented"; exit 1; }; \
  printf '((b.instance b.package r.search) (r.type trial.alone (r.function (b.function b.any b.any b.any b.any b.any) (list) (r.block (r.return (r.parameter 3))))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/nameless.ck"; \
  if printf '%s\nnums/lang-typescript.ck\n' "$$work/nameless.ck" | ./ck text nums/write-text.ck > "$$work/nameless.planted" 2>&1; then echo "a parameter nums/names.ck gives no name was written"; exit 1; fi; \
  test "$$(sed 's/^fault //' "$$work/nameless.planted" | ./ck text lens/show-canonical.ck lens/all.ck)" = '(list e.unnamed trial.alone no 3)' || { echo "a parameter nums/names.ck gives no name was written, not refused unnamed"; exit 1; }; fi; \
  grep -q '(observer as Node)\[0\]' "$$work/probe-b.any.typescript" || { echo "the base of a subscript that the nodes call any was not read as a node (the part-kind row of r.subscript)"; exit 1; }; \
  ! grep -q ' as Node' "$$work/probe-node.typescript" || { echo "a base that is already a node was cast again"; exit 1; }; \
  ! grep -q ' as Node' "$$work/probe-b.any.python" || { echo "a language with no cast row cast a base"; exit 1; }; \
  refers() { grep -q '^import static form\.bmf\.Items\.\*;$$' "$$1" && ! grep -q 'record Parser' "$$1"; }; \
  refers "$$work/nums-part.java"; refers "$$work/nums-bml-link.java"; refers "$$work/nums-bml-methods.java"; \
  printf 'public record Parser() {}\n' > "$$work/copy.java"; \
  if refers "$$work/copy.java"; then echo "a copy of a linked package was taken for a reference to it"; exit 1; fi; \
  printf 'package form.a;\npublic final class A {\n' > "$$work/one.java"; printf 'package form.a;\npublic final class A {\n' > "$$work/two.java"; \
  test "$$(for f in "$$work/one.java" "$$work/two.java"; do printf '%s %s\n' "$$(sed -n 's/^package \(.*\);$$/\1/p' "$$f")" "$$(sed -n 's/^public final class \([A-Za-z]*\) {$$/\1/p' "$$f")"; done | sort -u | wc -l | tr -d ' ')" = 1; \
  for f in "$$work"/*.csharp; do printf '%s %s\n' "$$(sed -n 's/^namespace \(.*\);$$/\1/p' "$$f")" "$$(sed -n 's/^public static class \([A-Za-z]*\)$$/\1/p' "$$f")"; done > "$$work/cs-names"; \
  test "$$(grep -c '^Form\.[A-Z][A-Za-z]* [A-Z][A-Za-z]*$$' "$$work/cs-names")" = "$$(wc -l < "$$work/cs-names" | tr -d ' ')"; \
  distinct() { test "$$(sort -u "$$1" | wc -l | tr -d ' ')" = "$$(wc -l < "$$1" | tr -d ' ')"; }; \
  distinct "$$work/cs-names" || { echo "two C# packages share a namespace and class"; exit 1; }; \
  printf 'Form.A A\nForm.A A\n' > "$$work/planted-names"; \
  if distinct "$$work/planted-names"; then echo "a class named twice was accepted"; exit 1; fi; \
  constant_pattern() { grep -nE ' is (not )?[A-Z][A-Z_0-9]+[ ;)]' "$$@"; }; \
  ! constant_pattern "$$work"/*.csharp || { echo "a C# pattern names a static readonly entry, which C# takes only for a constant"; exit 1; }; \
  printf '        if (category is LITERAL)\n' > "$$work/pattern.csharp"; \
  constant_pattern "$$work/pattern.csharp" > /dev/null || { echo "a pattern on an entry was not found"; exit 1; }; \
  says_write() { grep -l '^namespace Form\.Write;$$' "$$@"; }; \
  test "$$(says_write "$$work"/*.csharp)" = "$$work/nums-write.csharp" || { echo "a C# file other than the writer's says Form.Write"; exit 1; }; \
  printf 'namespace Form.Write;\n' > "$$work/other.csharp"; \
  test "$$(says_write "$$work/nums-write.csharp" "$$work/other.csharp")" != "$$work/nums-write.csharp" || { echo "a C# file that says Form.Write for another package was accepted"; exit 1; }; \
  for p in part bml-link bml-methods; do grep -q '^using static Form\.Bmf\.Items;$$' "$$work/nums-$$p.csharp" || { echo "the C# of $$p does not link Items by using static"; exit 1; }; done; \
  exports() { for f in "$$@"; do grep -q '^export ' "$$f" || { echo "  $$f exports nothing"; return 1; }; done; }; \
  exports "$$work"/*.typescript; \
  printf 'function f() {}\n' > "$$work/planted.ts"; \
  if exports "$$work/planted.ts" > /dev/null; then echo "a TypeScript module that exports nothing was accepted"; exit 1; fi; \
  wait $$words || { status=$$?; cat "$$work/words.out"; echo "packages: the words of the packages did not hold (status $$status)"; exit 1; }; cat "$$work/words.out"; \
  wait $$kinds || { status=$$?; cat "$$work/kinds.out"; echo "packages: the kinds did not hold (status $$status)"; exit 1; }; cat "$$work/kinds.out"; \
  typed=; if [ -z "$${PACKAGES_COUNTS_TO:-}" ] && python3 -I -c 'import sqlite3' > /dev/null 2>&1; then typed=yes; \
    ALLOTMENT="$$work/allotment.db"; export ALLOTMENT; \
    python3 -I -c 'import sqlite3, sys; sqlite3.connect(sys.argv[1]).executescript(sys.argv[2])' "$$ALLOTMENT" 'create table plant(id integer primary key, name text not null, "group" text, bed integer, weight real, seen timestamp, born date, kept boolean not null, about json, leaf blob, price decimal(10,2)); create table visits(id text primary key, plant_id integer not null references plant(id), "order" bigint, "from" text, old_id int, x int, came int not null, day int);'; \
    $(MAKE) --no-print-directory -s types FROM=ALLOTMENT NAME=allotment INTO="$$work/allotment.ck" NAMED=visits.plant_id=grower KEPT=visits.came=seconds,visits.day=days > "$$work/allotment.said" 2>&1 || { cat "$$work/allotment.said"; echo "packages: make types wrote no classes for the Java and C# checks"; exit 1; }; \
  printf '%s' '(seq (step (read (file "network/port.ck"))) (part.load (read (file "crypto/cipher.ck"))) (part.load (read (file "crypto/curve.ck"))) (part.load (read (file "crypto/certificate.ck"))) (part.load (read (file "network/tls.ck"))) (part.load (read (file "network/resolver.ck"))) (part.load (read (file "network/wire.ck"))) (part.load (read (file "data/plan.ck"))) (part.load (read (file "data/table.ck"))) (part.load (read (file "data/postgres.ck"))) (part.load (read (file "data/json.ck"))) (part.load (read (file "network/queries.ck"))) (let made (network.statements-in (network.views)) (pack text (all (let one (child made (range 0 (count made))) (let part (choice (child one 0) "\n" (child one 1) "\n") (byte part (range 0 (count part)))))))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/statements.ck";./ck text "$$work/statements.ck" > "$$work/statements"; fi; \
  jhome=$${JAVA_HOME:-}; javac=$${jhome:+$$jhome/bin/}javac; \
  if "$$javac" -version > /dev/null 2>&1; then \
    parses() { "$$javac" -XDshould-stop.ifError=PARSE -XDshould-stop.ifNoError=PARSE -proc:none -d "$$work/classes" "$$@" > "$$work/javac.out" 2>&1; }; \
    jfiles=; for p in $$packages; do jfiles="$$jfiles $$work/$$(named "$$p").java"; done; \
    for view in $$views; do parses "$$work/$$(named "$$view").java" || { head -20 "$$work/javac.out"; exit 1; }; done; \
    parses $$jfiles || { head -20 "$$work/javac.out"; echo "packages: the Java above does not parse"; exit 1; }; \
    printf 'public final class P {\n    static void f() {\n        true;\n    }\n}\n' > "$$work/Planted.java"; \
    if parses "$$work/Planted.java"; then echo "javac took a statement that is only true; for Java"; exit 1; fi; \
    echo "packages: every generated Java package parses (JDK $$("$$javac" -version 2>&1))"; \
    tree="$$work/tree"; mkdir -p "$$tree/form"; \
    for p in $$packages $$([ -n "$${PACKAGES_COUNTS_TO:-}" ] || echo data/linq.ck); do f="$$work/$$(named "$$p").java"; pkg=$$(sed -n 's/^package \(.*\);$$/\1/p' "$$f"); cls=$$(sed -n 's/^public final class \([A-Za-z]*\) {$$/\1/p' "$$f"); mkdir -p "$$tree/$$(echo "$$pkg" | tr . /)"; cp "$$f" "$$tree/$$(echo "$$pkg" | tr . /)/$$cls.java"; done; \
    for c in Entry Blueprinted Fault Recipe Node Runtime; do printf '%s' "$$c" | ./ck text nums/runtime-text.ck > "$$tree/form/$$c.java"; done; \
    if printf 'Nothing' | ./ck text nums/runtime-text.ck | grep -q '^fault '; then :; else echo "the runtime writer answered for a class it has no row for"; exit 1; fi; \
    errors_of() { status=0; out=$$("$$javac" -proc:none -Xmaxerrs 100000 -d "$$work/built" "$$@" 2>&1) || status=$$?; case $$status in 0) echo 0;; 1) printf '%s\n' "$$out" > "$$work/javac.out"; n=$$(printf '%s\n' "$$out" | sed -n 's/^\([0-9][0-9]*\) errors\{0,1\}$$/\1/p' | tail -1); echo "$${n:-999999}";; *) echo 999999;; esac; }; \
    printf 'class Broken {\n    static int f() {\n        return "text";\n    }\n}\n' > "$$work/Broken.java"; \
    test "$$(errors_of "$$tree"/form/*.java "$$tree/form/arm/Arm.java" "$$tree/form/template/Substitution.java")" = 0 || { echo "the projected instruction, Arm and template packages must compile against the generated runtime"; exit 1; }; \
    test "$$(errors_of "$$tree"/form/*.java "$$work/Broken.java")" -ge 1 || { echo "javac took a type error for Java"; exit 1; }; \
    errors=$$(errors_of $$(find "$$tree" -name '*.java')); \
    no_more javac-errors "$$errors" "javac errors across the generated packages"; \
    [ -n "$${PACKAGES_COUNTS_TO:-}" ] || test "$$errors" = 0 || { head -20 "$$work/javac.out"; echo "generated Java packages failed to compile"; exit 1; }; \
    if [ -z "$${PACKAGES_COUNTS_TO:-}" ]; then printf '%s\n' "$$PACKAGES_JAVA" > "$$work/Drive.java"; "$$javac" -proc:none -cp "$$work/built" -d "$$work/built" "$$work/Drive.java" 2>&1 || exit 1; \
      said=$$("$${jhome:+$$jhome/bin/}java" -cp "$$work/built" Drive 2>&1) || :; [ "$$said" = alike ] || { printf '%s\n' "$$said" | head -10; echo "packages: the Java of data/linq.ck answers other than Java's own streams"; exit 1; }; \
      echo "packages: the Java of data/linq.ck answers as Java's own streams"; fi; \
    if [ -n "$$typed" ]; then \
      printf '%s\nnums/lang-java.ck\n' "$$work/allotment.ck" | ./ck text nums/write-text.ck > "$$work/AllotmentTypes.java"; printf '%s\n' "$$PACKAGES_JAVA_ASKING" > "$$work/Asking.java"; \
      "$$javac" -proc:none -cp "$$work/built" -d "$$work/built" "$$work/AllotmentTypes.java" "$$work/Asking.java" > "$$work/asking.said" 2>&1 || { head -20 "$$work/asking.said"; echo "packages: the Java of the classes make types writes, or a query over them, does not compile"; exit 1; }; \
      printf '%s' "$$PACKAGES_ASKED" > "$$work/asked.txt"; printf '%s\n' "$$work/asked.txt" "$$work/allotment.ck" | ./ck text nums/resolved.ck > "$$work/asked.ck"; \
      printf '%s' '(seq (step (read (file "data/all.ck"))) (let allotment-made (types.load "'"$$work"'/allotment.ck") added (part.load (read (file "'"$$work"'/asked.ck"))) said {name query | (nums.member-access postgres.written-query 1 (postgres.written-of name query))} texts (tuple (call said "large" (stall.large)) (call said "sales" (stall.sales))) (pack text (all (let one (child texts (range 0 (count texts))) part (choice one "\n") (byte part (range 0 (count part))))))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/asking.ck"; \
      { printf 'followed\ndiffers\nrefused\n'; ./ck text "$$work/asking.ck"; cat "$$work/statements"; } > "$$work/asking.ref"; \
      "$${jhome:+$$jhome/bin/}java" -cp "$$work/built" Asking > "$$work/asking.ran" 2>&1 || :; cmp -s "$$work/asking.ref" "$$work/asking.ran" || { diff "$$work/asking.ref" "$$work/asking.ran" | head -10; echo "packages: a typed query in Java is another than Form makes"; exit 1; }; \
      echo "packages: Java makes the tables of the classes make types writes, follows their key, and makes the statements of queries over them and of network/queries.ck as Form does; a text compared with a number and a member of another class are refused"; fi; \
    if [ -n "$$views" ]; then \
      java=$${jhome:+$$jhome/bin/}java; \
      cp "$$work/nums-antt.java" "$$work/WordArithmetic.java"; cp "$$work/nums-reflect.java" "$$work/Reflection.java"; \
      printf java | ./ck text nums/reflect-reference.ck > "$$work/Reports.java"; \
      "$$javac" -proc:none -cp "$$work/built" -d "$$work/built" "$$work/WordArithmetic.java" "$$work/Reflection.java" "$$work/Reports.java"; \
      "$$java" -cp "$$work/built" Reports; \
      echo "packages: Java agrees with Form on values, reflection reports and nested reports"; \
      watched="$$work/java-observed"; mkdir "$$watched"; \
      for pair in reflect:Reflection antt:WordArithmetic; do \
        unit=$${pair%:*}; cp "$$work/nums-$$unit.watch-java" "$$watched/$${pair#*:}.java" || exit 1; \
      done; \
      ./ck text nums/observe-java.ck > "$$watched/CallWindow.java" || exit 1; \
      printf java-observed | ./ck text nums/reflect-reference.ck > "$$watched/Observed.java" || exit 1; \
      "$$javac" -proc:none -sourcepath "" -cp "$$work/built" -d "$$watched" "$$watched"/*.java || exit 1; \
      (cd "$$watched" && "$$java" -cp ".:../built" Observed) || exit 1; \
      replay_returns "$$watched" Java "parallel closed addition substituted" stale || exit 1; \
      ! cmp -s "$$watched/faulted.id" "$$watched/substituted.out" || { echo "replacement history matched original receipt"; exit 1; }; \
    fi; \
      else echo "packages: NOT JUDGED: the Java of the packages was neither parsed nor compiled, nor its errors counted: this host has no JDK (JAVA_HOME, /usr/libexec/java_home, Homebrew's openjdk)"; fi; \
  if [ -n "$${PACKAGES_COUNTS_TO:-}" ]; then :; elif command -v dotnet > /dev/null 2>&1 && version=$$(dotnet --version 2> /dev/null) && [ -n "$$typed" ]; then \
    cw="$$work/cs"; mkdir "$$cw"; for p in $$packages data/linq.ck; do cp "$$work/$$(named "$$p").csharp" "$$cw/$$(named "$$p").cs"; done; \
    printf 'Form.cs' | ./ck text nums/runtime-text.ck > "$$work/Form.cs"; \
    printf '%s\nnums/lang-csharp.ck\n' "$$work/allotment.ck" | ./ck text nums/write-text.ck > "$$work/Allotment.cs"; \
    cp "$$work/nums-reflect.csharp" "$$cw/Reflection.cs"; printf csharp | ./ck text nums/reflect-reference.ck > "$$work/Reports.cs"; \
    printf '%s\n' "$$PACKAGES_CSHARP" > "$$work/Drive.cs"; \
    csbuild() { mkdir "$$1"; { printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><OutputType>Exe</OutputType><TargetFramework>net%s.0</TargetFramework><EnableDefaultCompileItems>false</EnableDefaultCompileItems><WarningLevel>0</WarningLevel></PropertyGroup><ItemGroup>' "$${version%%.*}"; \
        printf '<Compile Include="%s"/>' "$$work/Form.cs" "$$work/Drive.cs" "$$work/Reports.cs" "$$2" "$$cw"/*.cs; printf '</ItemGroup></Project>\n'; } > "$$1/Packages.csproj"; \
      dotnet build "$$1/Packages.csproj" -nodeReuse:false -p:UseSharedCompilation=false -o "$$1/net" --nologo --verbosity quiet > "$$1/said" 2>&1 || : ; \
      sed -nE 's/^.*\/([^/]*\([0-9]+,[0-9]+\): error CS[0-9]+: .*) \[.*$$/\1/p' "$$1/said" | sort -u > "$$1/errors"; }; \
    sed 's/Column("bed", Plant\.BED, WHOLE_KIND)/Column("bed", Plant.BED, TEXT_KIND)/' "$$work/Allotment.cs" > "$$work/Planted.cs"; ! cmp -s "$$work/Allotment.cs" "$$work/Planted.cs" || { echo "packages: the C# plant changed nothing"; exit 1; }; \
    csbuild "$$work/csplant" "$$work/Planted.cs" & csplant=$$!; csbuild "$$work/cs-all" "$$work/Allotment.cs"; \
    [ -f "$$work/cs-all/net/Packages.dll" ] || { head -20 "$$work/cs-all/errors"; [ -s "$$work/cs-all/errors" ] || tail -5 "$$work/cs-all/said"; echo "packages: the C# of the packages does not compile ($$(wc -l < "$$work/cs-all/errors" | tr -d ' ') errors)"; exit 1; }; \
    wait $$csplant; [ "$$(cut -d'(' -f1 "$$work/csplant/errors")" = Planted.cs ] || { head -5 "$$work/csplant/errors"; echo "packages: a text kind for a whole-number column was not the one thing refused in C#"; exit 1; }; \
    { printf '%s' '(seq (step (read (file "lens/all.ck"))) (lens.ready) (step (read (file "data/all.ck"))) (pack text (all (choice (let w (choice "2026-12-25 17:48:01.25+08" "2024-02-29 00:00:00+00" "infinity") (choice (lens.dec (first (choice (data.moment-read w) 0))) 10)) (let m (choice 0 1766656081250000 951782399999999) (choice (lens.bytes-of (data.moment-said m)) 10)) (let p (choice "south_%" "%_7" "s%h") (choice (lens.bytes-of (if (first (choice (data.like? "south 7" p) no)) "yes" "no")) 10)) (lens.bytes-of (data.small "GRÜN Éa")) 10))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/values.ck"; ./ck text "$$work/values.ck"; echo lists; echo '2025-12-25 09:48:01+00'; echo refused; echo records; echo followed; cat "$$work/statements"; } > "$$work/csref"; \
    dotnet "$$work/cs-all/net/Packages.dll" > "$$work/csran" 2>&1 || :; cmp -s "$$work/csref" "$$work/csran" || { diff "$$work/csref" "$$work/csran" | head -10; echo "packages: the C# of the packages answers other than run code"; exit 1; }; \
    echo "packages: C# agrees with Form on values, reflection reports and nested reports"; echo "packages: the C# of every package ($$(ls "$$cw" | wc -l | tr -d ' ')) and of the classes make types writes compiles on the generated runtime (dotnet $$version). It reads and says values and makes the statements of network/queries.ck as Form does, and its LINQ answers as .NET's own; a text kind for a whole-number column is refused"; \
    watched="$$work/cs-observed"; mkdir "$$watched"; \
    cp "$$work/Form.cs" "$$cw/bmf-items.cs" "$$cw/nums-part.cs" "$$cw/nums-classes.cs" "$$cw/nums-substitution.cs" "$$watched/"; \
    for unit in reflect antt; do \
      cp "$$work/nums-$$unit.watch-csharp" "$$watched/$$unit.cs" || exit 1; \
    done; \
    ./ck text nums/observe-csharp.ck > "$$watched/Observe.cs" || exit 1; \
    printf cs-observed | ./ck text nums/reflect-reference.ck > "$$watched/Test.cs" || exit 1; \
    printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><OutputType>Exe</OutputType><TargetFramework>net%s.0</TargetFramework><WarningLevel>0</WarningLevel></PropertyGroup></Project>\n' "$${version%%.*}" > "$$watched/Observed.csproj"; \
    (cd "$$watched" && dotnet run --project Observed.csproj -p:UseSharedCompilation=false) || exit 1; \
    replay_returns "$$watched" 'C#' "parallel closed addition" stale || exit 1; \
  else echo "packages: NOT JUDGED: the C# of the packages was not compiled: this host has no dotnet or no python3 with sqlite3"; fi; \
  if python3 -I -c 'import ast' > /dev/null 2>&1; then \
    if [ -n "$$views" ]; then \
      py="$$work/python"; mkdir "$$py"; cp "$$work/nums-reflect.watch-python" "$$py/reflect.py"; \
      printf form.py | ./ck text nums/runtime-text.ck > "$$py/form.py"; \
      printf python | ./ck text nums/reflect-reference.ck > "$$py/reports.py"; python3 -B "$$py/reports.py"; \
      replay_returns "$$py" Python "" switched repeated stale reordered wrongCount; \
      echo "packages: Python agrees with Form on values, occurrences, reports and nested reports"; \
    fi; \
    parses_python() { python3 -I -c 'import ast,sys; ast.parse(open(sys.argv[1]).read())' "$$1" > /dev/null 2>&1; }; \
    for f in "$$work"/*.python; do parses_python "$$f" || { echo "the Python of $$(basename "$$f") does not parse"; exit 1; }; done; \
    printf 'if x:\nelse:\n    y\n' > "$$work/planted.py"; \
    if parses_python "$$work/planted.py"; then echo "python took an empty block"; exit 1; fi; \
    printf '%s\n' 'import ast, sys' 'tree = ast.parse(open(sys.argv[1]).read())' 'later = {n.name for n in tree.body if isinstance(n, ast.ClassDef)}' 'seen = set()' 'bad = 0' 'for n in tree.body:' '    if isinstance(n, ast.ClassDef):' '        for b in n.bases:' '            if isinstance(b, ast.Name) and b.id in later and b.id not in seen:' '                print(sys.argv[1] + ": " + n.name + " is declared before its base " + b.id)' '                bad = 1' '        seen.add(n.name)' 'sys.exit(bad)' > "$$work/order.py"; \
    for f in "$$work"/*.python; do python3 -I "$$work/order.py" "$$f" || { echo "a Python class is declared before its base, so the module does not load"; exit 1; }; done; \
    printf 'class A(B):\n    pass\nclass B:\n    pass\n' > "$$work/planted-order.py"; \
    if python3 -I "$$work/order.py" "$$work/planted-order.py" > /dev/null; then echo "a class declared before its base was accepted"; exit 1; fi; \
    echo "packages: the Python of the packages parses, and each class comes after the classes it takes as bases"; \
  else echo "packages: the Python was not parsed: no python3 found"; fi; \
  [ -n "$${PACKAGES_COUNTS_TO:-}" ] || { grep -q "layer(lambda: " "$$work/nums-part.python" && grep -q "layer(() -> " "$$work/nums-part.java" && grep -q "Layer(() => " "$$work/nums-part.csharp" && grep -q "Bool = layer({ " "$$work/nums-part.bml" || { echo "a layer is written with its block evaluated first in Python, Java, C# or BML"; exit 1; }; \
    printf "return layer((bind(a), b)[-1])\n" > "$$work/planted-layer.python"; if grep -q "layer(lambda: " "$$work/planted-layer.python"; then echo "a layer with its block evaluated first was taken for a thunk"; exit 1; fi; }; \
  if [ -z "$${PACKAGES_COUNTS_TO:-}" ] && [ "$$(uname -s)" = Darwin ]; then \
    printf '(note "compare assembler" yes)' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/assembly.ck"; \
    ./ck text ground/independent-encoder.ck "$$work/assembly.ck" > "$$work/encoder.s"; \
    $(CC) -arch arm64 -c "$$work/encoder.s" -o "$$work/encoder.o"; \
    words_in() { otool -X -s "$$1" "$$2" "$$work/encoder.o" | awk '{for(i=2;i<=NF;i++) print $$i}'; }; \
    words_in __TEXT __text > "$$work/assembled"; words_in __DATA __form > "$$work/encoded"; \
    test -s "$$work/assembled" && cmp "$$work/assembled" "$$work/encoded" || { echo "the arm64 assembler and Form disagree"; exit 1; }; \
    echo "packages: Form agrees with the arm64 assembler on $$(wc -l < "$$work/assembled") encodings"; \
  fi; \
  ./ck text ground/independent-encoder.ck > "$$work/encoder.reference" 2> "$$work/encoder.said" || { echo "independent-encoder.ck did not answer; it said:"; tail -c 512 "$$work/encoder.said"; echo "and its answer ended:"; tail -c 512 "$$work/encoder.reference"; $(or $(HOST_SAID),:); exit 1; }; \
  CK_MEMORY_BYTES=268435456 CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/independent-resolver.ck > "$$work/resolver.reference" || { tail -c 512 "$$work/resolver.reference"; exit 1; }; \
  test "$$(wc -l < "$$work/encoder.reference" | tr -d ' ')" -gt 1000 || { echo "the encoder's reference answers are too few"; exit 1; }; \
  test "$$(grep -c '^\["resolved"' "$$work/resolver.reference")" -gt 100 || { echo "the resolver's reference answers are too few"; exit 1; }; \
  grep '^\["package"' "$$work/resolver.reference" | sed 's/^\["package"/["X"/' > "$$work/given"; grep '^\["resolved"' "$$work/resolver.reference" | sed 's/^\["resolved"/["X"/' > "$$work/back"; \
  cmp -s "$$work/given" "$$work/back" || { echo "resolving what the names rows named did not give back the package"; exit 1; }; \
  printf '\n' >> "$$work/encoder.reference"; cat "$$work/encoder.reference" "$$work/resolver.reference" > "$$work/independent.reference"; \
  ./ck text ground/independent-methods.ck > "$$work/methods.reference" 2> "$$work/methods.said" || { echo "independent-methods.ck did not answer; it said:"; tail -c 512 "$$work/methods.said"; echo "and its answer ended:"; tail -c 512 "$$work/methods.reference"; $(or $(HOST_SAID),:); exit 1; }; \
  test "$$(grep -c '^\["unquote"' "$$work/methods.reference")" -gt 20 && test "$$(grep -c '^\["integer"' "$$work/methods.reference")" -gt 20 || { echo "the reference answers of unquote and integer are too few"; exit 1; }; \
  if [ -n "$${PACKAGES_COUNTS_TO:-}" ]; then : > "$$work/evaluate.reference"; else ./ck text ground/independent-evaluate.ck > "$$work/evaluate.reference" 2> "$$work/evaluate.said" || { echo "independent-evaluate.ck did not answer; it said:"; tail -c 512 "$$work/evaluate.said"; echo "and its answer ended:"; tail -c 512 "$$work/evaluate.reference"; $(or $(HOST_SAID),:); exit 1; }; \
  head -1 "$$work/evaluate.reference" | grep -q '^\["operations",\["N","list",\["N","operation",\["E","quote"\]' && grep -qxF '["evaluate",["N","seq",["N","choice",1,2],["N","cut"],["N","range",0,2]],["N","list",0,1]]' "$$work/evaluate.reference" && grep -qxF '["evaluate",["N","seq",["N","bind",["E","ground.twice"],["N","lazy",["N","seq",["N","choice",1,2],["N","cut"]]]],["N","choice",["N","ground.twice",0],5]],["N","list",true]]' "$$work/evaluate.reference" || { echo "the evaluator's reference does not begin with the operation rows, or a cut after a choice does not close it, or a lazy's cut does not reach its user's choice"; exit 1; }; fi; \
  if [ -n "$${PACKAGES_COUNTS_TO:-}" ]; then : > "$$work/deep.reference"; elif [ -n "$${CK_DEEP:-}" ]; then (ulimit -s 65520; printf walk | CK_MEMORY_BYTES=$(DEEP_MEMORY) ./ck text ground/independent-deep.ck > "$$work/deep.reference"); else printf pinned | ./ck text ground/independent-deep.ck > "$$work/deep.reference"; \
  test "$$(grep -c '^\["evaluate",' "$$work/deep.reference")" = 3 || { head -c 300 "$$work/deep.reference"; echo "the walker did not answer the three deep lines as someone decided (a recursion a million deep, a tail recursion a million turns, a runaway up)"; exit 1; }; fi; \
  (cat "$$work/independent.reference"; printf '\n'; cat "$$work/methods.reference"; printf '\n'; cat "$$work/evaluate.reference") | awk '{ print }' > "$$work/fast.reference"; \
  (cat "$$work/fast.reference"; cat "$$work/deep.reference") > "$$work/ts.reference"; \
  ( if [ -z "$${PACKAGES_COUNTS_TO:-}" ] && command -v go > /dev/null 2>&1; then \
    gd="$$work/go"; mkdir "$$gd" "$$gd/drive" "$$gd/broken"; \
    ./ck text nums/runtime-go.ck > "$$gd/form.go"; printf 'module form\n\ngo 1.23\n' > "$$gd/go.mod"; \
    mkdir "$$gd/reflect" "$$gd/reports"; cp "$$work/nums-reflect.go" "$$gd/reflect/body.go"; \
    printf go | ./ck text nums/reflect-reference.ck > "$$gd/reports/main.go"; \
    (cd "$$gd" && $(GO) run ./reports) || { echo "Go reflection differs from Form"; exit 1; }; \
    echo "packages: Go agrees with Form on values, reflection reports and nested reports"; \
    watched="$$gd/watched"; mkdir "$$watched" "$$watched/reflect" "$$watched/antt" "$$watched/check"; \
    cp "$$gd/form.go" "$$gd/go.mod" "$$watched/"; \
    for unit in reflect antt; do \
      cp "$$work/nums-$$unit.watch-go" "$$watched/$$unit/body.go" || exit 1; \
      printf 'nums/%s.ck' "$$unit" | ./ck text nums/observe-go.ck > "$$watched/$$unit/observe.go" || exit 1; \
    done; \
    printf go-observed | ./ck text nums/reflect-reference.ck > "$$watched/check/main.go" || exit 1; \
    (cd "$$watched" && $(GO) run ./check) || { echo "Go call observation failed"; exit 1; }; \
    replay_returns "$$watched" Go "parallel addition" stale || exit 1; \
    ! grep -q '{ return nil }' "$$gd/form.go" || { echo "the Go runtime has a function that answers nothing"; exit 1; }; \
    grep -q '^func Count(' "$$gd/form.go" && grep -q '^func Shr(' "$$gd/form.go" && grep -q '^func Load(' "$$gd/form.go" && grep -q 'return ported("load", ' "$$gd/form.go" && grep -q 'panic(Fault{"cas"})' "$$gd/form.go" || { echo "the Go runtime writer did not write the operations, or an operation it does not run does not fault with its name"; exit 1; }; \
    for pair in $$(modules go); do p=$${pair%%:*}; d=$${pair##*:}; mkdir "$$gd/$$d"; \
      cp "$$work/$$(named "$$p").go" "$$gd/$$d/a.go"; \
      if test -s "$$gd/$$d/a.go" && ! grep -q '^fault ' "$$gd/$$d/a.go"; then :; else echo "the Go of $$p did not answer text"; exit 1; fi; done; \
    go_errors() { if out=$$(cd "$$gd" && $(GO) build -gcflags=-e "./$$1" 2>&1); then echo 0; else [ "$$1" = broken ] || printf "%s\n" "$$out" >&2; n=$$(printf '%s\n' "$$out" | grep -c '\.go:[0-9][0-9]*:[0-9][0-9]*:' || true); if test "$$n" = 0; then echo 999999; else echo "$$n"; fi; fi; }; \
    printf 'package Broken\n\nfunc F() int {\n\treturn "text"\n}\n' > "$$gd/broken/a.go"; \
    test "$$(go_errors broken)" -ge 1 || { echo "go build took a type error for Go"; exit 1; }; \
    gerr=0; for d in $$(modules go | sed 's/.*://'); do one=$$(go_errors $$d); gerr=$$((gerr + one)); done; test "$$gerr" = 0 || { echo "packages: $$gerr go build errors in the Go of the packages, which is expected to build with none"; exit 1; }; \
    echo "packages: the Go of the packages builds with no error"; \
    ./ck text ground/independent-go.ck > "$$gd/drive/main.go"; \
    grep -q '"encode": func' "$$gd/drive/main.go" && grep -q '"letter": func' "$$gd/drive/main.go" || { echo "the Go driver does not hold the case table"; exit 1; }; \
    (cd "$$gd" && $(GO) build -o "$$work/drive" ./drive); \
    "$$work/drive" "$$work/ts.reference" > "$$work/independent.go.out" || { cat "$$work/independent.go.out"; echo "the packages as written in Go answer differently from ours"; exit 1; }; \
    head -1 "$$work/independent.go.out" | sed 's/^independent/packages: the encoder, the alphabet, the resolver and the template substitution written in Go and run with four functions of bml-methods, against ours/'; \
    goran() { "$$work/drive" "$$1" 2>&1 | head -1; }; \
    godiffers() { goran "$$1" | grep -Eq '^independent: .*, [1-9][0-9]* differ$$'; }; \
    awk '/^\["encode"/ && !done && /\],\[[0-9]/ { sub(/\],\[/, "],[9"); done = 1 } { print }' "$$work/fast.reference" > "$$work/planted.go.reference"; \
    godiffers "$$work/planted.go.reference" || { echo "a planted wrong word of the encoder was not found by the Go run"; exit 1; }; \
    sed 's/^\["letter",65,true\]/["letter",65,false]/' "$$work/fast.reference" > "$$work/planted.go.reference"; \
    godiffers "$$work/planted.go.reference" || { echo "a planted wrong answer of the alphabet was not found by the Go run"; exit 1; }; \
    awk '/^\["resolved"/ && !done { sub(/\["N","/, "[\"N\",\"x"); done = 1 } { print }' "$$work/fast.reference" > "$$work/planted.go.reference"; \
    godiffers "$$work/planted.go.reference" || { echo "a planted wrong tree of the resolver was not found by the Go run"; exit 1; }; \
    sed 's/\["N","list",20,10,7\]\]$$/["N","list",20,10,8]]/' "$$work/fast.reference" > "$$work/planted.go.reference"; \
    godiffers "$$work/planted.go.reference" || { echo "a planted wrong answer of the template substitution was not found by the Go run"; exit 1; }; \
    sed 's/^\["op","offerDiv",1,0,\["N","list"\]\]/["op","offerDiv",1,0,["N","list",1]]/' "$$work/fast.reference" > "$$work/planted.go.reference"; \
    godiffers "$$work/planted.go.reference" || { echo "a planted wrong answer of an offer (a division by zero that answers) was not found by the Go run"; exit 1; }; \
    sed 's/^\["op","first",\["N","list",3,2,1\],3\]/["op","first",["N","list",3,2,1],2]/' "$$work/fast.reference" > "$$work/planted.go.reference"; \
    godiffers "$$work/planted.go.reference" || { echo "a planted wrong answer of first was not found by the Go run"; exit 1; }; \
    awk '/^\["op","instances"/ && /,true\]$$/ && !done { sub(/,true\]$$/, ",false]"); done = 1 } { print }' "$$work/fast.reference" > "$$work/planted.go.reference"; \
    godiffers "$$work/planted.go.reference" || { echo "a planted wrong answer of the equal of two instances was not found by the Go run"; exit 1; }; \
    sed 's/^\["charAt","ab",1,98\]/["charAt","ab",1,99]/' "$$work/fast.reference" > "$$work/planted.go.reference"; \
    godiffers "$$work/planted.go.reference" || { echo "a planted wrong answer of charAt was not found by the Go run"; exit 1; }; \
    sed 's/^\["digitValue",65,10\]/["digitValue",65,11]/' "$$work/fast.reference" > "$$work/planted.go.reference"; \
    godiffers "$$work/planted.go.reference" || { echo "a planted wrong answer of digitValue was not found by the Go run"; exit 1; }; \
    sed 's/^\["unquote","2261626322",\[97,98,99\]\]/["unquote","2261626322",[97,98,100]]/' "$$work/fast.reference" > "$$work/planted.go.reference"; \
    godiffers "$$work/planted.go.reference" || { echo "a planted wrong answer of unquote was not found by the Go run"; exit 1; }; \
    sed 's/^\["integer","30783166",1,\[31\]\]/["integer","30783166",1,[32]]/' "$$work/fast.reference" > "$$work/planted.go.reference"; \
    godiffers "$$work/planted.go.reference" || { echo "a planted wrong answer of integer was not found by the Go run"; exit 1; }; \
    sed 's/^\["evaluate",\["N","seq",\["N","choice",1,2\],\["N","cut"\],\["N","range",0,2\]\],\["N","list",0,1\]\]$$/["evaluate",["N","seq",["N","choice",1,2],["N","cut"],["N","range",0,2]],["N","list",0,1,0,1]]/' "$$work/fast.reference" > "$$work/planted.go.reference"; \
    godiffers "$$work/planted.go.reference" || { echo "a planted wrong answer of the evaluator was not found by the Go run"; exit 1; }; \
    sed 's/^\["evaluate",\["N","call",5\],\["X",\["T","6e6f742d612d726563697065"\]\]\]$$/["evaluate",["N","call",5],["X",["T","6172697479"]]]/' "$$work/fast.reference" > "$$work/planted.go.reference"; \
    godiffers "$$work/planted.go.reference" || { echo "a planted wrong reason of a fault of the evaluator was not found by the Go run"; exit 1; }; \
    cp "$$work/fast.reference" "$$work/planted.go.reference"; \
    goran "$$work/planted.go.reference" | grep -Eq '^independent: .*, 0 differ$$' || { echo "an unchanged reference was not accepted by the Go run"; exit 1; }; \
    gomutate() { d="$$work/gomutant-$$1"; mkdir "$$d"; cp -R "$$gd/form.go" "$$gd/go.mod" "$$gd/alphabet" "$$gd/identifiermodel" "$$gd/arm" "$$gd/resolve" "$$gd/substitution" "$$gd/methods" "$$gd/evaluator" "$$gd/drive" "$$d/"; file=$${3:-form.go}; ref=$${4:-fast.reference}; sed "$$2" "$$gd/$$file" > "$$d/$$file"; \
      if cmp -s "$$gd/$$file" "$$d/$$file"; then echo "the mutation $$1 of the Go ($$file) changed nothing"; exit 1; fi; \
      (cd "$$d" && $(GO) build -o "$$d/drive.bin" ./drive) || { echo "the mutation $$1 of the Go does not build"; exit 1; }; \
      refused_program Go "$$1" "$$d/drive.bin" "$$work/$$ref" --mutant; }; \
    pooled gomutate recipe-entry '/"sha.of", /s/byte{/byte{0, /'; \
    pooled gomutate range 's/at < to; at++/at <= to; at++/'; \
    pooled gomutate division 's/^    return a \/ b$$/    return (a - (((a % b) + b) % b)) \/ b/'; \
    pooled gomutate parts 's/return \[\]any(x)\[:len(x):len(x)\]$$/return nil/'; \
    pooled gomutate equal 's/return structure(a) == structure(b)/return true/'; \
    pooled gomutate count '/^func Count(/,/^}/s/return 1$$/return 2/'; \
    pooled gomutate holds '/^func Holds/,/^}/ s/^        return x$$/        return true/'; \
    pooled gomutate bytes 's/return \[\]byte(x), true/return make([]byte, len([]rune(x))), true/; s/return byteAt(s, place)/return byteAt(make([]byte, len([]rune(s))), place)/'; \
    pooled gomutate pack 's/bytes: held, leaf: true/bytes: held[min(1, len(held)):], leaf: true/'; \
    pooled gomutate shape 's/panic(Fault{Flat(\[\]any{"e.member-shape", name, h.blueprint.Name})})/return nil/'; \
    pooled gomutate shift 's/return int64(uint64(a) >> uint(n))/return a >> uint(n)/'; \
    pooled gomutate join 's/return append(\[\]any{}, items(parts)...)/return NodeOf(blueprint, items(parts)...)/'; \
    pooled gomutate fits 's/value < half/value <= half/' arm/a.go; \
    pooled gomutate at-once 's/PackFields(fields, base, integers, 0)/PackFields(fields, base, integers, 1)/' arm/a.go; \
    pooled gomutate slots 's/index < form.Count(arguments)/index <= form.Count(arguments)/' substitution/a.go; \
    pooled gomutate offer 's/^                answers = nil$$/                panic(caught)/'; \
    pooled gomutate first 's/^        return fallback$$/        return *new(T)/'; \
    pooled gomutate need 's/^    if Holds(answer) {$$/    if true {/'; \
    pooled gomutate unsigned 's/return uint64(As\[int64\](x)) < uint64(As\[int64\](y))/return As[int64](x) < As[int64](y)/'; \
    pooled gomutate udiv 's/return int64(uint64(a) \/ uint64(b))/return a \/ b/'; \
    pooled gomutate absent '/^func Octet(/,/^}/ s/return -1/return 0/' methods/a.go; \
    pooled gomutate escape 's/escaped == 110/escaped == 111/' methods/a.go; \
    pooled gomutate radix 's/prefix == 120, func() int64 { return 16 }/prefix == 120, func() int64 { return 8 }/' methods/a.go; \
    pooled gomutate lowest 's/place < form.Count(chars) - 1/place < form.Count(chars)/' methods/a.go; \
    gorun() { dir=$$1; shift; $(if $(TURN),$(TURN) "$$dir.lock" )"$$@"; }; \
    gounlocked() { $(GO_TRIM) "$$1" "$$2"; }; gotrim() { gorun "$$1" $(GO_TRIM) "$$1" "$$2"; }; \
    pooled gomutate cut 's/if n < form.As\[Point\](p)\.Depth \&\& /if false \&\& /' evaluator/a.go; \
    pooled gomutate inflight 's/(lazies || !IsLazy(/(true || !IsLazy(/' evaluator/a.go; \
    pooled gomutate cells 's/if form.Equal(form.IndexAs\[Cell\](cells, place).Key, key) {/if true {/' evaluator/a.go; \
    pooled gomutate unbound 's/Faulting(m, form.Flat(\[\]any{"unbound", shape}))/Faulting(m, form.Flat([]any{"unbind", shape}))/' evaluator/a.go; \
    pooled gomutate handler 's/if form\.As\[Cont\](k)\.Born < form\.As\[Point\](p)\.Born {/if false {/' evaluator/a.go; \
    pooled gomutate pruned 's/return CutBack(Popped(m, k), k\.Cut)/return Popped(m, k)/' evaluator/a.go; \
    pooled gomutate budget 's/var BUDGET int64 = 2097152/var BUDGET int64 = 209715/' evaluator/a.go ts.reference; \
    pooled gomutate kind 's/form.Count(entry) == 8/form.Count(entry) == 7/' evaluator/a.go; \
    pooled gomutate number 's/return x.Number, true/return nil, true/'; \
    pooled gomutate noted 's/held.Order < noted.Order/held.Order > noted.Order/' evaluator/a.go; \
    pooled gomutate again '/^func HeldIn(/,/^}/ s/continue$$/_ = 0/' evaluator/a.go; \
    pooled gomutate hookfirst 's/BoundIn(state, entry, -1)/BoundIn(state, entry, int64(1))/' evaluator/a.go; \
    pooled gomutate hookdrops 's/BindIn(state, entry, implementation, false)/BindIn(State{nil, state.Cells, state.Memory}, entry, implementation, false)/' evaluator/a.go; \
    pooled gomutate hookforgets 's/engine.state = engine.bind(engine.state, entry, implementation)/engine.bind(engine.state, entry, implementation)/'; \
    pooled gomutate closeswaps 's/return Call(recipe, append(append(\[\]any{}, values...), args...)...)/return Call(recipe, append(append([]any{}, args...), values...)...)/'; \
    pooled gomutate closeforgets 's/return Call(recipe, append(append(\[\]any{}, values...), args...)...)/return Call(recipe, args...)/'; \
    pooled gomutate closeaccepts 's/recipe == nil || reflect.ValueOf(recipe).Kind() != reflect.Func/false/'; \
    pooled gomutate takeplaces 's/(roomHead+n+7)\/8\*8/(n+7)\/8*8/'; \
    pooled gomutate takenegative '/^func Take(/,/^}/ s/if n < 0 {/if false {/'; \
    pooled gomutate takefull 's/if end > 1<<32 {/if false {/'; \
    pooled gomutate stepfirst 's/return engine.run(engine.state, program)/return engine.run(engine.state, program)[:1]/'; \
    pooled gomutate stepforgets 's/return engine.run(engine.state, program)/return []any{}/'; \
    pooled gomutate stepprogram 's/return engine.run(engine.state, program)/return []any{program}/'; \
    pooled gomutate chainstarts '/^func continued(/,/^}/ s/^            rewind(entry)$$/            _ = entry/'; \
    pooled gomutate chainmarks '/^func continued(/,/^}/ s/^    keep(out, entry, marks)$$/    _ = marks/'; \
    pooled gomutate allforgets '/^func All/,/^}/ s/rewind(entry)/_ = entry/'; \
    pooled gomutate attemptforgets '/^func Attempt/,/^}/ s/rewind(entry)/_ = entry/'; \
    pooled gomutate holdshared 's/^    if holdsShared {$$/    if false {/'; \
    pooled gomutate noteundone 's/notes\[structure(key)\] = cell{value, written}/Hold(key, value)/'; \
    pooled gomutate heldolder 's/held\.order > noted\.order/held.order < noted.order/'; \
    pooled gomutate rewindrooms 's/^    roomsEnd = to\.rooms$$/    _ = to.rooms/'; \
    pooled gomutate rewindheld 's/^    rooms = to\.held$$/    _ = to.held/'; \
    pooled gomutate rewindbinds 's/^    engine\.state = to\.bindings$$/    _ = to.bindings/'; \
    pooled gomutate stepstate 's/Run(Start(program, operations, begun))/Run(Start(program, operations, Begin([]any{}, []any{})))/' evaluator/a.go; \
    pooled gomutate stepnostate 's/return engine.run(engine.state, program)/return engine.run(nil, program)/'; \
    pooled gomutate layermarks 's/marks\[place\] = &Mark{engine.seal(one.bindings, before), one.rooms, one.held, one.cells}/marks[place] = one/'; \
    pooled gomutate answersrewind 's/^                rewind(states.marks\[place\])$$/                _ = place/'; \
    pooled gomutate firststate '/^func First(/,/^}/ s/enter(given, 0)/enter(given, len(given)-1)/'; \
    pooled gomutate firstorstate '/^func FirstOr\[/,/^}/ s/enter(given, 0)/enter(given, len(given)-1)/'; \
    pooled gomutate firstlazystate '/^func FirstLazy\[/,/^}/ s/enter(given, 0)/enter(given, len(given)-1)/'; \
    pooled gomutate takeonemarks '/^func TakeOne(/,/^}/ s/states.marks\[:len(out)\]/states.marks[len(states.marks)-len(out):]/'; \
    pooled gomutate somenoenter '/^func Some(/,/^}/ s/enter(given, place)/_ = place/'; \
    pooled gomutate somenofinal '/^func Some(/,/^}/ s/^    rewind(entry)$$/    _ = entry/'; \
    pooled gomutate flatmapnoenter 's/start = func(at int) { enter(given, at) }/start = func(at int) { _ = at }/'; \
    pooled gomutate appendermarks '/^func Appender\[/,/^}/ s/marks = append(marks, mark())/_ = mark()/'; \
    pooled gomutate mapmarks '/^func Map(/,/^}/ s/marks = append(marks, mark())/_ = mark()/'; \
    pooled gomutate nothingkeeps '/^func Appender\[/,/^}/ s/^            rewind(entry)$$/            _ = entry/; /^func Answers(/,/^}/ s/^        rewind(entry)$$/        _ = entry/'; \
    pooled gomutate expandrest 's/form.Answers(form.Span(from, form.Count(node)))/form.Answers(form.Span(from+1, form.Count(node)))/' evaluator/a.go; \
    pooled gomutate expandhole 's/return PartOf(node, form.As\[int64\](form.Child(template, 0)))/return PartOf(node, 0)/' evaluator/a.go; \
    pooled gomutate surfacerow 's/if Surfaces(form.Index(rows, place), shape) {/if true {/' evaluator/a.go; \
    pooled gomutate surfacearity 's/^\treturn form.Equal(form.Count(pattern), size)$$/\treturn true/' evaluator/a.go; \
    pooled gomutate ultsigned 's/return form.As\[Value\](form.Ult(left, right))/return form.As[Value](left < right)/' evaluator/a.go; \
    pooled gomutate udivsigned 's/form.Offer(func() any { return form.Udiv(left, right) })/form.Offer(func() any { return form.Div(left, right) })/' evaluator/a.go; \
    drained gomutate; \
    echo "packages: wrong Go programs (an instruction of numbers encoded at once into another word, a held whose loop does not turn again after a cell of another key, a cut whose part has answered that leaves the choices of its scope open, a recover that does not close the choices its body opened, a run that faults full activations before a million frames, a cut that does not close its choice, a lazy bound in flight that takes the node, a held that reads the cell of another key, a held that takes the older of a hold and a note, an unbound word that faults with another reason, a kind taken for a word with no binding, an entry that does not keep its number, a range, a division, an iterator, an equal, a count, a holds, a join, a text length, a pack, a part of another shape, a shift, a field's edge, a template slot, an offer that does not recover, a first without its fallback, a need that always answers, an unsigned compare read as signed, an unsigned division read as signed, a charAt that answers 0 for an absent place, an escape that is another letter, a radix of sixteen that is eight, the end of a string one place late, a bound that answers the first binding, a bind that drops an older one, a runtime that forgets the state a bind made, a closing that puts the call's arguments before its values, a closing that forgets its values, a close that takes what is no recipe, a room that leaves out its head, a room taken for a negative size, a room past the end of the area, a step that answers its first answer only, a step that runs nothing, a step that answers otherwise than the evaluator gives its answers, a choice that does not start each of its parts from its own state, an all that does not put back what it did, an attempt that does not put back what a fault found, a hold that does not copy a map a mark shares, a note that a fail takes back, a read that takes the older of a hold and a note, a mark that forgets the rooms, a mark that forgets the bindings, a loop over answers that does not put back the state each answer left, a first, a first with a fallback and a take-one that go on in another answer's state, a first with a lazy fallback that asks it when it has answered, a some that does not go on in the state of the answer it asked or does not put back what it asked, a map, a flat map or a gathered list that forgets the state each answer left, a function that answers nothing and keeps what it did, a step that is run without the bindings of the state it is asked in, a layer that does not seal what its answers bound, a surface form (tuple, if, first, when, not) that takes a node of any number of places, a surface form that reads a hole from the wrong place or a rest from the wrong place, a row taken for a surface row that is not, an unsigned compare done signed, an unsigned division done signed) and thirteen wrong references (the four and an evaluation, the reason of a fault, an offer, a first, the equal of two instances, a charAt, a digitValue, an unquote, an integer) were each found by the Go run"; \
    mkdir -p "$$work/goplant/0a"; for k in 1 2 3; do printf 1234 > "$$work/goplant/0a/$$k-d"; touch -t 20260101000$$k "$$work/goplant/0a/$$k-d"; done; printf x > "$$work/goplant/trim.txt"; \
    touch "$$work/goplant/0a/1-d"; gotrim "$$work/goplant" 8; test "$$(ls "$$work/goplant/0a" | tr '\n' ' ')" = '1-d 3-d ' && test -f "$$work/goplant/trim.txt" || { echo "the bound of the Go cache did not keep the two entries used last"; exit 1; }; \
    if test -n "$(TURN)"; then for trim in gotrim gounlocked; do \
      for k in 1 2 3; do printf 1234 > "$$work/goplant/0a/$$k-d"; done; rm -f "$$work/goplant/reading" "$$work/goplant/trimming"; \
      gorun "$$work/goplant" sh -c 'touch "$$0/reading"; n=0; until test -e "$$0/trimming" || test $$n -gt 500; do n=$$((n+1)); sleep 0.01; done; n=0; until test -e "$$0/trimmed.$$1" || test $$n -ge $$2; do n=$$((n+1)); sleep 0.01; done; ls "$$0/0a" | wc -l | tr -d " " > "$$0/seen"' "$$work/goplant" $$trim $$([ $$trim = gotrim ] && echo 30 || echo 3000) & reader=$$!; \
      n=0; until test -e "$$work/goplant/reading" || test $$n -gt 500; do n=$$((n+1)); sleep 0.01; done; touch "$$work/goplant/trimming"; $$trim "$$work/goplant" 0; touch "$$work/goplant/trimmed.$$trim"; wait $$reader; \
      test -z "$$(ls "$$work/goplant/0a")" || { echo "a trim of the Go cache to nothing left an entry"; exit 1; }; \
      case "$$trim/$$(cat "$$work/goplant/seen")" in gotrim/3|gounlocked/0) :;; *) echo "a trim of the Go cache during a build ($$trim) was not seen as it is: $$(cat "$$work/goplant/seen") entries left under the build"; exit 1;; esac; done; fi; \
    gotrim "$(GO_CACHE)" $(GO_CACHE_BYTES); echo "packages: the Go cache is held to $(GO_CACHE_BYTES) bytes by last use, under the lock every go build holds (a trim during a planted build waited for it; without the lock it took the entries under it), $$(du -sk "$(GO_CACHE)" | cut -f1) KB now"; \
  elif [ -n "$${PACKAGES_COUNTS_TO:-}" ]; then echo "packages: the Go was not built and not run: this run only counts, and the Go counts nothing"; else echo "packages: the Go was not built and not run: no go found"; fi; ) > "$$work/go.out" 2>&1 & go=$$!; \
  ( if command -v rustc > /dev/null 2>&1; then \
    rd="$$work/rust"; mkdir "$$rd" "$$rd/all" "$$rd/five" "$$rd/drive" "$$rd/broken"; \
    ./ck text nums/runtime-rust.ck > "$$rd/form.rs"; \
    if [ -z "$${PACKAGES_COUNTS_TO:-}" ]; then \
      cp "$$work/nums-reflect.rust" "$$rd/reflect.rs"; printf rust | ./ck text nums/reflect-reference.ck > "$$rd/reports.rs"; \
      (cd "$$rd" && rustc --edition 2021 -o reports reports.rs && ./reports) || { echo "Rust reflection differs from Form"; exit 1; }; \
      echo "packages: Rust agrees with Form on values, reflection reports and nested reports"; \
      watched="$$rd/watched"; mkdir "$$watched"; cp "$$rd/form.rs" "$$watched/"; \
      for fixture in aliases constant one both; do printf %s "$$fixture" | ./ck text ground/observe-aliases.ck > "$$watched/$$fixture.ck"; done; \
      for fixture in aliases constant; do \
        if printf '%s/%s.ck\n%s/one.ck\n' "$$watched" "$$fixture" "$$watched" | ./ck text nums/write-text.ck > "$$watched/refusal"; then echo "unexpected observation of $$fixture"; exit 1; fi; \
        grep -q '^fault ' "$$watched/refusal" || exit 1; \
      done; \
      printf '%s/aliases.ck\n%s/both.ck\n' "$$watched" "$$watched" | ./ck text nums/write-text.ck > "$$watched/twins.rs"; \
      cp "$$work/nums-reflect.watch-rust" "$$watched/reflect.rs"; \
      ./ck text nums/observe-rust.ck > "$$watched/observe.rs"; \
      printf rust-observed | ./ck text nums/reflect-reference.ck > "$$watched/main.rs"; \
      (cd "$$watched" && rustc --edition 2021 -o reports main.rs && ./reports) || { echo "Rust return capture failed"; exit 1; }; \
      replay_returns "$$watched" Rust paired stale; \
    fi; \
    test -z "$$(tr '\n' ' ' < "$$rd/form.rs" | grep -Eo 'fn [a-z_0-9]+\([^)]*\) -> [A-Za-z<>]+ \{ *Val::Nothing *\}' | grep -v '^fn default(' || true)" || { echo "the Rust runtime has a function that answers nothing"; exit 1; }; \
    grep -q '^pub fn count(' "$$rd/form.rs" && grep -q '^pub fn shr(' "$$rd/form.rs" && grep -q '^pub fn load(' "$$rd/form.rs" && grep -q 'fault(entry("load"))' "$$rd/form.rs" || { echo "the Rust runtime writer did not write the operations, or an operation it does not run does not fault with its name"; exit 1; }; \
    for pair in $$(modules rust); do p=$${pair%%:*}; m=$${pair##*:}; \
      cp "$$work/$$(named "$$p").rust" "$$rd/all/$$m.rs"; done; \
    cp "$$rd/form.rs" "$$rd/all/form.rs"; \
    for m in alphabet identifiermodel arm resolve substitution; do cp "$$rd/all/$$m.rs" "$$rd/five/$$m.rs"; done; cp "$$rd/form.rs" "$$rd/five/form.rs"; \
    (printf 'mod form;\n'; for f in "$$rd"/all/*.rs; do m=$$(basename $$f .rs); case $$m in form|lib) ;; *) printf 'mod %s;\n' $$m;; esac; done) > "$$rd/all/lib.rs"; \
    (printf 'mod form;\n'; for f in "$$rd"/five/*.rs; do m=$$(basename $$f .rs); case $$m in form|lib) ;; *) printf 'mod %s;\n' $$m;; esac; done) > "$$rd/five/lib.rs"; \
    rust_errors() { if out=$$(rustc --edition 2021 --crate-type lib --emit=metadata --error-format=short -o "$$rd/check.rmeta" "$$1" 2>&1); then echo 0; else n=$$(printf '%s\n' "$$out" | grep -c '\.rs:[0-9][0-9]*:[0-9][0-9]*: error' || true); if test "$$n" = 0; then echo 999999; else echo "$$n"; fi; fi; }; \
    printf 'pub fn f() -> i64 {\n    "text"\n}\n' > "$$rd/broken/lib.rs"; \
    test "$$(rust_errors "$$rd/broken/lib.rs")" -ge 1 || { echo "rustc took a type error for Rust"; exit 1; }; \
    test "$$(rust_errors "$$rd/five/lib.rs")" = 0 || { echo "the Rust of the encoder, the alphabet and its model, the resolver or the template substitution does not build"; exit 1; }; \
    rerr=$$(rust_errors "$$rd/all/lib.rs"); no_more rustc-errors "$$rerr" "rustc errors in the Rust of the packages"; \
    clones=0; for m in alphabet identifiermodel arm resolve substitution; do clones=$$((clones + $$(grep -o '\.clone()' "$$rd/five/$$m.rs" | wc -l))); done; \
    no_more rust-clones "$$clones" "clones in the Rust of the five that build"; \
    [ -z "$${PACKAGES_COUNTS_TO:-}" ] || exit 0; \
    if grep -Eq "form::part\(&[a-zA-Z_][a-zA-Z_0-9]*\.clone\(\)," "$$rd"/all/*.rs; then echo "a part read cloned its named receiver"; exit 1; fi; \
    test "$$rerr" = 0 || { printf '%s\n' "$$(rustc --edition 2021 --crate-type lib --emit=metadata --error-format=short -o "$$rd/check.rmeta" "$$rd/all/lib.rs" 2>&1 | grep ': error' | head -20)"; echo "packages: the Rust of the packages stops at $$rerr rustc errors, where all of them build with none"; exit 1; }; \
    echo "packages: the Rust of the encoder, the identifier alphabet and its model, the resolver and the template substitution builds with no error ($$clones clones, one where a package reads a name it holds), and so do the other nine, the compiler among them"; \
    ./ck text ground/independent-rust.ck > "$$rd/drive/main.rs"; \
    grep -q '"encode" => Some' "$$rd/drive/main.rs" && grep -q '"letter" => Some' "$$rd/drive/main.rs" || { echo "the Rust driver does not hold the case table"; exit 1; }; \
    for m in form alphabet arm resolve substitution; do cp "$$rd/five/$$m.rs" "$$rd/drive/$$m.rs"; done; cp "$$rd/all/methods.rs" "$$rd/drive/methods.rs"; cp "$$rd/all/evaluator.rs" "$$rd/drive/evaluator.rs"; \
    $(RUST_DRIVER) -o "$$work/drive.rust" "$$rd/drive/main.rs" > "$$work/rust.build" 2>&1 || { cat "$$work/rust.build"; echo "the Rust driver does not build"; exit 1; }; \
    "$$work/drive.rust" "$$work/fast.reference" > "$$work/independent.rust.out" || { cat "$$work/independent.rust.out"; echo "the packages as written in Rust answer differently from ours"; exit 1; }; \
    head -1 "$$work/independent.rust.out" | sed 's/^independent/packages: the encoder, the alphabet, the resolver and the template substitution written in Rust and run with four functions of bml-methods, against ours/'; \
    rustran() { "$$work/drive.rust" "$$1" 2>&1 | head -1; }; \
    rustdiffers() { rustran "$$1" | grep -Eq '^independent: .*, [1-9][0-9]* differ$$'; }; \
    awk '/^\["encode"/ && !done && /\],\[[0-9]/ { sub(/\],\[/, "],[9"); done = 1 } { print }' "$$work/fast.reference" > "$$work/planted.rust.reference"; \
    rustdiffers "$$work/planted.rust.reference" || { echo "a planted wrong word of the encoder was not found by the Rust run"; exit 1; }; \
    sed 's/^\["letter",65,true\]/["letter",65,false]/' "$$work/fast.reference" > "$$work/planted.rust.reference"; \
    rustdiffers "$$work/planted.rust.reference" || { echo "a planted wrong answer of the alphabet was not found by the Rust run"; exit 1; }; \
    awk '/^\["resolved"/ && !done { sub(/\["N","/, "[\"N\",\"x"); done = 1 } { print }' "$$work/fast.reference" > "$$work/planted.rust.reference"; \
    rustdiffers "$$work/planted.rust.reference" || { echo "a planted wrong tree of the resolver was not found by the Rust run"; exit 1; }; \
    sed 's/\["N","list",20,10,7\]\]$$/["N","list",20,10,8]]/' "$$work/fast.reference" > "$$work/planted.rust.reference"; \
    rustdiffers "$$work/planted.rust.reference" || { echo "a planted wrong answer of the template substitution was not found by the Rust run"; exit 1; }; \
    sed 's/^\["op","offerDiv",1,0,\["N","list"\]\]/["op","offerDiv",1,0,["N","list",1]]/' "$$work/fast.reference" > "$$work/planted.rust.reference"; \
    rustdiffers "$$work/planted.rust.reference" || { echo "a planted wrong answer of an offer (a division by zero that answers) was not found by the Rust run"; exit 1; }; \
    sed 's/^\["op","first",\["N","list",3,2,1\],3\]/["op","first",["N","list",3,2,1],2]/' "$$work/fast.reference" > "$$work/planted.rust.reference"; \
    rustdiffers "$$work/planted.rust.reference" || { echo "a planted wrong answer of first was not found by the Rust run"; exit 1; }; \
    awk '/^\["op","instances"/ && /,true\]$$/ && !done { sub(/,true\]$$/, ",false]"); done = 1 } { print }' "$$work/fast.reference" > "$$work/planted.rust.reference"; \
    rustdiffers "$$work/planted.rust.reference" || { echo "a planted wrong answer of the equal of two instances was not found by the Rust run"; exit 1; }; \
    sed 's/^\["charAt","ab",1,98\]/["charAt","ab",1,99]/' "$$work/fast.reference" > "$$work/planted.rust.reference"; \
    rustdiffers "$$work/planted.rust.reference" || { echo "a planted wrong answer of charAt was not found by the Rust run"; exit 1; }; \
    sed 's/^\["digitValue",65,10\]/["digitValue",65,11]/' "$$work/fast.reference" > "$$work/planted.rust.reference"; \
    rustdiffers "$$work/planted.rust.reference" || { echo "a planted wrong answer of digitValue was not found by the Rust run"; exit 1; }; \
    sed 's/^\["unquote","2261626322",\[97,98,99\]\]/["unquote","2261626322",[97,98,100]]/' "$$work/fast.reference" > "$$work/planted.rust.reference"; \
    rustdiffers "$$work/planted.rust.reference" || { echo "a planted wrong answer of unquote was not found by the Rust run"; exit 1; }; \
    sed 's/^\["integer","30783166",1,\[31\]\]/["integer","30783166",1,[32]]/' "$$work/fast.reference" > "$$work/planted.rust.reference"; \
    rustdiffers "$$work/planted.rust.reference" || { echo "a planted wrong answer of integer was not found by the Rust run"; exit 1; }; \
    sed 's/^\["evaluate",\["N","seq",\["N","choice",1,2\],\["N","cut"\],\["N","range",0,2\]\],\["N","list",0,1\]\]$$/["evaluate",["N","seq",["N","choice",1,2],["N","cut"],["N","range",0,2]],["N","list",0,1,0,1]]/' "$$work/fast.reference" > "$$work/planted.rust.reference"; \
    rustdiffers "$$work/planted.rust.reference" || { echo "a planted wrong answer of the evaluator was not found by the Rust run"; exit 1; }; \
    sed 's/^\["evaluate",\["N","call",5\],\["X",\["T","6e6f742d612d726563697065"\]\]\]$$/["evaluate",["N","call",5],["X",["T","6172697479"]]]/' "$$work/fast.reference" > "$$work/planted.rust.reference"; \
    rustdiffers "$$work/planted.rust.reference" || { echo "a planted wrong reason of a fault of the evaluator was not found by the Rust run"; exit 1; }; \
    cp "$$work/fast.reference" "$$work/planted.rust.reference"; \
    rustran "$$work/planted.rust.reference" | grep -Eq '^independent: .*, 0 differ$$' || { echo "an unchanged reference was not accepted by the Rust run"; exit 1; }; \
    $(RUST_DEEP_DRIVER) -o "$$work/drive.rust.deep" "$$rd/drive/main.rs" > "$$work/rust.deep.build" 2>&1 || { cat "$$work/rust.deep.build"; echo "the optimised Rust driver of the deep lines does not build"; exit 1; }; \
    (cat "$$work/evaluate.reference"; printf '\n'; cat "$$work/deep.reference") > "$$work/rust.deep.reference"; \
    sed 's/^\(\["evaluate",.*\),\["N","list",1000000\]\]$$/\1,["N","list",999999]]/' "$$work/rust.deep.reference" > "$$work/planted.rust.reference"; \
    (ulimit -s 65520; "$$work/drive.rust.deep" "$$work/planted.rust.reference" 2>&1 | head -1) | grep -Eq '^independent: .*, [1-9][0-9]* differ$$' & deep_planted=$$!; \
    (ulimit -s 65520; "$$work/drive.rust.deep" "$$work/rust.deep.reference" 2>&1 | head -1) | grep -Eq '^independent: .*, 0 differ$$' & deep_good=$$!; \
    rustmutate() { d="$$work/rustmutant-$$1"; mkdir "$$d"; cp "$$rd"/drive/*.rs "$$d/"; file=$${3:-form.rs}; ref=$${4:-fast.reference}; sed "$$2" "$$rd/drive/$$file" > "$$d/$$file"; \
      if cmp -s "$$rd/drive/$$file" "$$d/$$file"; then echo "the mutation $$1 of the Rust ($$file) changed nothing"; exit 1; fi; \
      $(RUST_DRIVER) -o "$$d/drive.bin" "$$d/main.rs" > "$$d/build.out" 2>&1 || { echo "the mutation $$1 of the Rust does not build"; exit 1; }; \
      refused_program Rust "$$1" "$$d/drive.bin" "$$work/$$ref" --mutant; }; \
    pooled rustmutate recipe-entry '/numbered("host.call", /s/\&\[/\&[0, /'; \
    pooled rustmutate range 's/(from\.\.to)\.map/(from..=to).map/'; \
    pooled rustmutate division 's/Val::Int(a\.wrapping_div(c))/Val::Int(a.div_euclid(c))/'; \
    pooled rustmutate parts 's/Val::Node(tree) => tree\.parts\.clone(),/Val::Node(tree) => Vec::new(),/'; \
    pooled rustmutate equal 's/_ => structure(&a) == structure(&b),/_ => true,/'; \
    pooled rustmutate count '/if let Val::Bool(_) = value {/{n;s/Val::Int(1)/Val::Int(2)/;}'; \
    pooled rustmutate holds 's/Val::Bool(yes) => yes,/Val::Bool(yes) => true,/'; \
    pooled rustmutate bytes 's/return Val::Int(bytes\.len() as i64);/return Val::Int(String::from_utf8_lossy(\&bytes).chars().count() as i64);/'; \
    pooled rustmutate pack 's/held\.push(\*n as u8)/held.push(0)/'; \
    pooled rustmutate shape 's/None => fault(Val::List(Rc::new(vec!\[entry("e\.member-shape"), text(name\.as_bytes()), entry(tree\.blueprint)\]))),/None => Val::Nothing,/'; \
    pooled rustmutate shift 's/Val::Int(((a as u64) >> n) as i64)/Val::Int(a >> n)/'; \
    pooled rustmutate join 's/Val::Entry("list") => Val::List(Rc::new(parts)),/Val::Entry("list") => node_of(entry("list"), parts),/'; \
    pooled rustmutate fits 's/form::lt(value\.clone(), half\.clone())/form::le(value.clone(), half.clone())/' arm.rs; \
    pooled rustmutate at-once 's/pack_fields(fields\.clone(), base\.clone(), integers\.clone(), Val::Int(0))/pack_fields(fields.clone(), base.clone(), integers.clone(), Val::Int(1))/' arm.rs; \
    pooled rustmutate slots 's/form::lt(index\.clone(), form::count_ref(\&arguments))/form::le(index.clone(), form::count_ref(\&arguments))/' substitution.rs; \
    pooled rustmutate offer 's/Val::Nothing => Val::List(Rc::new(Vec::new())),/Val::Nothing => Val::List(Rc::new(vec![Val::Nothing])),/'; \
    pooled rustmutate first 's/unwrap_or_else(|| fallback\.into())/unwrap_or(Val::Nothing)/'; \
    pooled rustmutate need 's/if holds(answer\.clone()) { Val::List(Rc::new(vec!\[answer\])) }/if true { Val::List(Rc::new(vec![answer])) }/'; \
    pooled rustmutate unsigned 's/Val::Bool((int(&a\.into()) as u64) < (int(&b\.into()) as u64))/Val::Bool(int(\&a.into()) < int(\&b.into()))/'; \
    pooled rustmutate udiv 's/Val::Int((a \/ b) as i64)/Val::Int(((a as i64) \/ (b as i64)) as i64)/'; \
    pooled rustmutate absent '/^pub fn octet(/,/^}/ s/return Val::Int(-1);/return Val::Int(0);/' methods.rs; \
    pooled rustmutate escape 's/escaped.clone(), Val::Int(110)/escaped.clone(), Val::Int(111)/' methods.rs; \
    pooled rustmutate radix 's/Val::Int(120))) { Val::from(Val::Int(16))/Val::Int(120))) { Val::from(Val::Int(8))/' methods.rs; \
    pooled rustmutate lowest 's/form::lt(place.clone(), form::sub(form::count_ref(\&chars), Val::Int(1)))/form::lt(place.clone(), form::count_ref(\&chars))/' methods.rs; \
    pooled rustmutate cut 's/if form::holds(form::b(form::holds(form::lt(n\.clone(), form::read_field::<Point, _>(p\.clone(), |object| &object.depth))) \&\& /if form::holds(form::b(false \&\& /' evaluator.rs; \
    pooled rustmutate inflight 's/form::holds(lazies.clone()) || /true || /' evaluator.rs; \
    pooled rustmutate cells 's/if form::holds(form::equal(form::read_field::<Cell, _>(form::index(cells.clone(), place.clone()), |object| &object.key), key.clone())) {/if true {/' evaluator.rs; \
    pooled rustmutate unbound 's/form::flatten!\[Val::from("unbound"), shape\.clone()\]/form::flatten![Val::from("unbind"), shape.clone()]/' evaluator.rs; \
    pooled rustmutate handler 's/if form::holds(form::lt(form::read_field::<Cont, _>(k\.clone(), |object| &object.born), form::read_field::<Point, _>(p\.clone(), |object| &object.born))) {/if false {/' evaluator.rs; \
    pooled rustmutate pruned 's/return cut_back(popped(m\.clone(), k\.clone()), k\.cut\.clone());/return popped(m.clone(), k.clone());/' evaluator.rs; \
    pooled rustmutate kind 's/form::count_ref(\&entry), Val::Int(8)/form::count_ref(\&entry), Val::Int(7)/' evaluator.rs; \
    pooled rustmutate number '/^fn bytes_in(/,/^}/ s/Val::Entry(name) => NUMBERS.with(.*),/Val::Entry(_) => Some(Default::default()),/'; \
    pooled rustmutate noted 's/form::lt(held_.order.clone(), noted.order.clone())/form::lt(noted.order.clone(), held_.order.clone())/' evaluator.rs; \
    pooled rustmutate hookfirst 's/bound_in(state.clone(), entry.clone(), Val::Int(-1))/bound_in(state.clone(), entry.clone(), Val::Int(1))/' evaluator.rs; \
    pooled rustmutate hookswaps 's/let next = step(state, name.into(), implementation.into());/let next = step(state, implementation.into(), name.into());/' form.rs; \
    pooled rustmutate hookforgets 's/hooks.borrow_mut().as_mut().unwrap().state = next);/drop(next));/' form.rs; \
    pooled rustmutate closeswaps 's/let mut all = values.clone();/let mut all = args.to_vec();/; s/all.extend_from_slice(args);/all.extend_from_slice(\&values);/' form.rs; \
    pooled rustmutate closeforgets 's/let mut all = values.clone();/let mut all: Vec<Val> = Vec::new();/' form.rs; \
    pooled rustmutate closeaccepts 's/_ => fault(text(b"not-a-recipe")),/_ => Val::Nothing,/' form.rs; \
    pooled rustmutate takeplaces 's/let end = place + (24 + n + 7) \/ 8 \* 8;/let end = place + (n + 7) \/ 8 * 8;/' form.rs; \
    pooled rustmutate takenegative '/^pub fn take(/,/^}/ s/if n < 0 {/if false {/' form.rs; \
    pooled rustmutate takefull 's/if end > 1 << 32 {/if false {/' form.rs; \
    pooled rustmutate stepfirst 's/^    run(state, program)$$/    Val::List(Rc::new(items(\&run(state, program)).into_iter().take(1).collect()))/' form.rs; \
    pooled rustmutate stepforgets 's/^    run(state, program)$$/    Val::List(Rc::new(Vec::new()))/' form.rs; \
    pooled rustmutate stepprogram 's/^    run(state, program)$$/    Val::List(Rc::new(vec![program]))/' form.rs; \
    pooled rustmutate chainstarts '/^fn continued/,/^}/ s/^            None => rewind(entry),$$/            None => (),/' form.rs; \
    pooled rustmutate chainmarks '/^fn continued/,/^}/ s/^    gathered(out, entry, marks.unwrap_or_default())$$/    gathered(out, entry, Vec::new())/' form.rs; \
    pooled rustmutate allforgets '/^pub fn all(/,/^}/ s/^    rewind(&entry);$$/    ();/' form.rs; \
    pooled rustmutate attemptforgets '/^pub fn attempt/,/^}/ s/^                rewind(&entry);$$/                ();/' form.rs; \
    pooled rustmutate holdnote 's/HOLDS\.with(|cells| { Rc::make_mut(&mut cells\.borrow_mut())\.insert(key, (value\.clone(), order)); });/NOTES.with(|cells| { cells.borrow_mut().insert(key, (value.clone(), order)); });/' form.rs; \
    pooled rustmutate noteundone 's/NOTES\.with(|cells| cells\.borrow_mut()\.insert(key, (value\.clone(), order)));/HOLDS.with(|cells| { Rc::make_mut(\&mut cells.borrow_mut()).insert(key, (value.clone(), order)); });/' form.rs; \
    pooled rustmutate heldolder 's/if held > noted => value/if held < noted => value/' form.rs; \
    pooled rustmutate rewindrooms 's/ROOMS_END\.with(|end| end\.set(to\.rooms));/();/' form.rs; \
    pooled rustmutate rewindbinds 's/registered\.state = to\.bindings\.clone();/();/' form.rs; \
    pooled rustmutate stepstate 's/let mut last = run(start(program.clone(), operations.clone(), begun.clone()));/let mut last = run(start(program.clone(), operations.clone(), begin(Val::List(Rc::new(Vec::new())), Val::List(Rc::new(Vec::new())))));/' evaluator.rs; \
    pooled rustmutate stepnostate 's/^    run(state, program)$$/    run(Val::Nothing, program)/' form.rs; \
    pooled rustmutate layermarks 's/Rc::new(Mark { bindings: seal(one.bindings.clone(), before.clone()), rooms: one.rooms, cells: one.cells.clone() })/one.clone()/' form.rs; \
    pooled rustmutate answersrewind 's/^                    Some((_, marks)) => rewind(&marks\[self.place\]),$$/                    Some((_, marks)) => { let _ = marks; }/' form.rs; \
    pooled rustmutate firststate '/^pub fn first(/,/^}/ s/enter(&states_of(&source), 0)/enter(\&states_of(\&source), 1)/' form.rs; \
    pooled rustmutate firstorstate '/^pub fn first_or(/,/^}/ s/enter(&states_of(&source), 0)/enter(\&states_of(\&source), 1)/' form.rs; \
    pooled rustmutate firstlazystate '/^pub fn first_lazy</,/^}/ s/enter(&states_of(&source), 0)/enter(\&states_of(\&source), 1)/' form.rs; \
    pooled rustmutate takeonemarks 's/let kept: Vec<Rc<Mark>> = marks.iter().take(out.len()).cloned().collect();/let kept: Vec<Rc<Mark>> = marks.iter().skip(marks.len() - out.len()).cloned().collect();/' form.rs; \
    pooled rustmutate somenoenter '/^pub fn some(/,/^}/ s/enter(&states, place);/let _ = place;/' form.rs; \
    pooled rustmutate somenofinal '/^pub fn some(/,/^}/ s/^    rewind(&entry);$$/    let _ = \&entry;/' form.rs; \
    pooled rustmutate flatmapnoenter 's/^            Some((_, marks)) => rewind(&marks\[at\]),$$/            Some((_, marks)) => { let _ = marks; }/' form.rs; \
    pooled rustmutate appendermarks 's/self.marks.get_or_insert_with(|| vec!\[entry; before\]).push(mark());/let _ = (entry, before);/' form.rs; \
    pooled rustmutate mapmarks '/^pub fn map</,/^}/ s/^    gathered(out, &entry, marks.unwrap_or_default())$$/    gathered(out, \&entry, Vec::new())/' form.rs; \
    pooled rustmutate nothingkeeps '/^impl<.a, T: Kind> Drop for Gathering/,/^}/ s/^            rewind(&self.entry);$$/            let _ = \&self.entry;/; /^impl<I> Iterator for Answers<I>/,/^}/ s/^                rewind(&self.entry);$$/                let _ = \&self.entry;/' form.rs; \
    pooled rustmutate expandrest 's/for answer in form::answers(form::span(from.clone(), form::count_ref(\&node))) {/for answer in form::answers(form::span(form::wadd(from.clone(), Val::Int(1)), form::count_ref(\&node))) {/' evaluator.rs; \
    pooled rustmutate expandhole 's/return part_of(node.clone(), form::as_::<form::Int>(form::child(template.clone(), Val::Int(0))));/return part_of(node.clone(), Val::Int(0));/' evaluator.rs; \
    pooled rustmutate surfacerow 's/if form::holds(surfaces(form::index(rows.clone(), place.clone()), shape.clone())) {/if true {/' evaluator.rs; \
    pooled rustmutate surfacearity 's/^\treturn form::equal(form::count_ref(\&pattern), size.clone());$$/\treturn Val::Bool(true);/' evaluator.rs; \
    pooled rustmutate ultsigned 's/return form::as_::<Value>(form::ult(left.clone(), right.clone()));/return form::as_::<Value>(form::lt(left.clone(), right.clone()));/' evaluator.rs; \
    pooled rustmutate udivsigned 's/form::offer(form::udiv(left.clone(), right.clone()))/form::offer(form::div(left.clone(), right.clone()))/' evaluator.rs; \
    drained rustmutate; \
    wait $$deep_good || { echo "the Rust run of a recursion a million deep, a tail recursion a million turns and a runaway up does not answer as decided"; exit 1; }; \
    wait $$deep_planted || { echo "a planted wrong answer of a recursion a million deep was not found by the Rust run"; exit 1; }; \
    echo "packages: wrong Rust programs (an instruction of numbers encoded at once into another word, a cut whose part has answered that leaves the choices of its scope open, a recover that does not close the choices its body opened, a cut that does not close its choice, a lazy bound in flight that takes the node, a held that reads the cell of another key, a held that takes the older of a hold and a note, an unbound word that faults with another reason, a kind taken for a word with no binding, an entry that does not keep its number, a range, a division, an iterator, an equal, a count, a holds, a join, a text length, a pack, a part of another shape, a shift, a field's edge, a template slot, an offer that answers nothing as an answer, a first without its fallback, a need that always answers, an unsigned compare read as signed, an unsigned division read as signed, a charAt that answers 0 for an absent place, an escape that is another letter, a radix of sixteen that is eight, the end of a string one place late, a bound that answers the first binding, a bind that binds the implementation to the entry, a runtime that forgets the state a bind made, a closing that puts the call's arguments before its values, a closing that forgets its values, a close that takes what is no recipe, a room that leaves out its head, a room taken for a negative size, a room past the end of the area, a step that answers its first answer only, a step that runs nothing, a step that answers otherwise than the evaluator gives its answers, a choice that does not start each of its parts from its own state, an all that does not put back what it did, an attempt that does not put back what a fault found, a hold that does not copy a map a mark shares, a note that a fail takes back, a read that takes the older of a hold and a note, a mark that forgets the rooms, a mark that forgets the bindings, a loop over answers that does not put back the state each answer left, a first, a first with a fallback and a take-one that go on in another answer's state, a first with a lazy fallback that asks it when it has answered, a some that does not go on in the state of the answer it asked or does not put back what it asked, a map, a flat map or a gathered list that forgets the state each answer left, a function that answers nothing and keeps what it did, a step that is run without the bindings of the state it is asked in, a layer that does not seal what its answers bound, a surface form (tuple, if, first, when, not) that takes a node of any number of places, a surface form that reads a hole from the wrong place or a rest from the wrong place, a row taken for a surface row that is not, an unsigned compare done signed, an unsigned division done signed) and thirteen wrong references (the four and an evaluation, the reason of a fault, an offer, a first, the equal of two instances, a charAt, a digitValue, an unquote, an integer) were each found by the Rust run"; \
  else echo "packages: the Rust was not built and not run: no rustc found"; fi; ) > "$$work/rust.out" 2>&1 & rust_job=$$!; \
  ( if command -v deno > /dev/null 2>&1; then \
    ts="$$work/ts"; mkdir "$$ts"; \
    modules=; for p in $$packages; do m=$$(named "$$p"); cp "$$work/$$(named "$$p").typescript" "$$ts/$$m.ts"; modules="$$modules ./$$m.ts"; done; \
    for p in part bml-link bml-methods; do grep -q '^import {[^}]*} from "\./bmf-items\.ts";$$' "$$ts/nums-$$p.ts" && ! grep -q '^export function at(' "$$ts/nums-$$p.ts" || { echo "the TypeScript of $$p does not import Items, or copies it"; exit 1; }; done; \
    printf 'export function at(): number { return 1; }\n' > "$$work/copy.ts"; \
    if grep -q '^import {[^}]*} from "\./bmf-items\.ts";$$' "$$work/copy.ts" && ! grep -q '^export function at(' "$$work/copy.ts"; then echo "a copy of a linked package was taken for an import of it"; exit 1; fi; \
    ./ck text nums/runtime-typescript.ck > "$$ts/form.ts"; \
    grep -q '^export function count' "$$ts/form.ts" && grep -q '^export function shl' "$$ts/form.ts" || { echo "the TypeScript runtime writer did not write the operations"; exit 1; }; \
    errors=$$(cd "$$ts" && if deno check ./*.ts > check.out 2>&1; then echo 0; else \
      sed 's/\x1b\[[0-9;]*m//g' check.out | awk '/^Found [0-9]+ errors?\.$$/ { total=$$2 } /^TS[0-9]+ \[ERROR\]:/ { seen++ } /^error: Type checking failed\.$$/{ failed=1 } END { if(total) print total; else if(failed && seen==1) print seen }'; fi); \
    test -n "$${errors:-}" || { cat "$$ts/check.out"; echo "packages: the deno check errors in the TypeScript of the packages were not counted"; exit 1; }; \
    no_more deno-errors "$$errors" "deno check errors in the TypeScript of the packages"; \
    [ -n "$${PACKAGES_COUNTS_TO:-}" ] || test "$$errors" = 0 || { cat "$$ts/check.out"; echo "generated TypeScript modules failed to type-check"; exit 1; }; \
    anys=$$(for m in $$modules; do cat "$$ts/$$m"; done | grep -v '^ *\(//\|/\*\|\*\)' | grep -ow any | wc -l | tr -d ' '); \
    no_more typescript-any "$$anys" "kinds written any in the TypeScript of the packages"; \
    clash() { (cd "$$1" && deno check ./nums-part.ts 2>&1 | sed 's/\x1b\[[0-9;]*m//g' | grep -c 'TS2440\|TS2554' || true); }; \
    [ -n "$${PACKAGES_COUNTS_TO:-}" ] || test "$$(clash "$$ts")" = 0 || { echo "a package that declares a function named as a runtime function (part: bind) does not build in TypeScript: the runtime import is not written under an alias"; exit 1; }; \
    [ -n "$${PACKAGES_COUNTS_TO:-}" ] || { mkdir "$$work/ts-clash"; cp "$$ts"/*.ts "$$work/ts-clash/"; sed 's/bindEngine/bind/; s/ as bind,$$/,/' "$$ts/nums-part.ts" > "$$work/ts-clash/nums-part.ts"; }; \
    [ -n "$${PACKAGES_COUNTS_TO:-}" ] || test "$$(clash "$$work/ts-clash")" -gt 0 || { echo "a runtime import that clashes with a declaration of the package was not found by the type check"; exit 1; }; \
    echo "packages: the TypeScript of the packages type-checks (strict) against the runtime made from the nodes with $$errors errors of its own, and writes $$anys kinds the nodes do not say as any"; \
    if [ -z "$${PACKAGES_COUNTS_TO:-}" ]; then \
    cp "$$work/nums-antt.typescript" "$$ts/nums-antt.ts"; cp "$$work/nums-reflect.typescript" "$$ts/nums-reflect.ts"; ./ck text nums/reflect-reference.ck </dev/null > "$$ts/reflect-reference.ts"; \
    (cd "$$ts" && deno check reflect-reference.ts && deno run reflect-reference.ts); \
    watched="$$work/ts-observed"; mkdir "$$watched"; \
    cp "$$ts/form.ts" "$$ts/bmf-items.ts" "$$ts/nums-part.ts" "$$ts/nums-classes.ts" "$$ts/nums-substitution.ts" "$$watched/"; \
    ./ck text nums/observe-typescript.ck </dev/null > "$$watched/observe.ts" || exit 1; \
    for unit in reflect antt; do \
      cp "$$work/nums-$$unit.watch-typescript" "$$watched/nums-$$unit.ts" || exit 1; \
      printf 'nums/%s.ck' "$$unit" | ./ck text nums/observe-typescript.ck >> "$$watched/nums-$$unit.ts" || exit 1; \
    done; \
    printf ts-observed | ./ck text nums/reflect-reference.ck > "$$watched/test.ts" || exit 1; \
    (cd "$$watched" && deno check test.ts && deno run --allow-write=. test.ts) || exit 1; \
    replay_returns "$$watched" TypeScript "parallel closed interrupted addition" stale || exit 1; \
    mkdir "$$work/ts-probe"; cp "$$ts/form.ts" "$$work/ts-probe/"; \
    printf 'import { count } from "./form.ts";\nexport const n: number = count([1]);\n' > "$$work/ts-probe/clean.ts"; \
    printf 'export const n: number = "text";\n' > "$$work/ts-probe/broken.ts"; \
    (cd "$$work/ts-probe" && deno check clean.ts > /dev/null 2>&1) || { echo "the TypeScript runtime made from the nodes does not declare count"; exit 1; }; \
    if (cd "$$work/ts-probe" && deno check broken.ts > /dev/null 2>&1); then echo "deno check took a type error for TypeScript"; exit 1; fi; \
    printf typescript-independent | ./ck text ground/independent-targets.ck > "$$ts/driver.ts"; \
    (cd "$$ts" && deno run --check --allow-read driver.ts ../ts.reference $$modules) > "$$work/independent.out" || { cat "$$work/independent.out"; echo "the packages as written in TypeScript answer differently from ours"; exit 1; }; \
    head -1 "$$work/independent.out" | sed 's/^independent/packages: the encoder, the alphabet and the resolver written in TypeScript and run by deno, against ours/'; \
    ran() { (cd "$$ts" && deno run --allow-read driver.ts ../planted.reference $$modules 2>&1) | head -1; }; \
    differs() { ran | grep -Eq '^independent: .*, [1-9][0-9]* differ$$'; }; \
    agrees() { ran | grep -Eq '^independent: .*, 0 differ$$'; }; \
    awk '/^\["encode"/ && !done && /\],\[[0-9]/ { sub(/\],\[/, "],[9"); done = 1 } { print }' "$$work/fast.reference" > "$$work/planted.reference"; \
    differs || { echo "a planted wrong word of the encoder was not found by the independent run"; exit 1; }; \
    sed 's/^\["letter",65,true\]/["letter",65,false]/' "$$work/fast.reference" > "$$work/planted.reference"; \
    differs || { echo "a planted wrong answer of the alphabet was not found by the independent run"; exit 1; }; \
    awk '/^\["resolved"/ && !done { sub(/\["N","/, "[\"N\",\"x"); done = 1 } { print }' "$$work/fast.reference" > "$$work/planted.reference"; \
    differs || { echo "a planted wrong tree of the resolver was not found by the independent run"; exit 1; }; \
    sed 's/\["N","list",20,10,7\]\]$$/["N","list",20,10,8]]/' "$$work/fast.reference" > "$$work/planted.reference"; \
    differs || { echo "a planted wrong answer of the template substitution was not found by the independent run"; exit 1; }; \
    sed 's/^\["charAt","ab",1,98\]/["charAt","ab",1,99]/' "$$work/fast.reference" > "$$work/planted.reference"; \
    differs || { echo "a planted wrong answer of charAt was not found by the independent run"; exit 1; }; \
    sed 's/^\["digitValue",65,10\]/["digitValue",65,11]/' "$$work/fast.reference" > "$$work/planted.reference"; \
    differs || { echo "a planted wrong answer of digitValue was not found by the independent run"; exit 1; }; \
    sed 's/^\["op","first",\["N","list",3,2,1\],3\]/["op","first",["N","list",3,2,1],2]/' "$$work/fast.reference" > "$$work/planted.reference"; \
    differs || { echo "a planted wrong answer of first was not found by the independent run"; exit 1; }; \
    sed 's/^\["op","need",false,\["N","list"\]\]/["op","need",false,["N","list",false]]/' "$$work/fast.reference" > "$$work/planted.reference"; \
    differs || { echo "a planted wrong answer of need was not found by the independent run"; exit 1; }; \
    awk '/^\["op","instances"/ && /,true\]$$/ && !done { sub(/,true\]$$/, ",false]"); done = 1 } { print }' "$$work/fast.reference" > "$$work/planted.reference"; \
    differs || { echo "a planted wrong answer of the equal of two instances was not found by the independent run"; exit 1; }; \
    awk '/^\["op","wadd"/ && !done { sub(/,[-0-9]+\]$$/, ",1]"); done = 1 } { print }' "$$work/fast.reference" > "$$work/planted.reference"; \
    differs || { echo "a planted wrong answer of wadd was not found by the independent run"; exit 1; }; \
    sed 's/^\["unquote","2261626322",\[97,98,99\]\]/["unquote","2261626322",[97,98,100]]/' "$$work/fast.reference" > "$$work/planted.reference"; \
    differs || { echo "a planted wrong answer of unquote was not found by the independent run"; exit 1; }; \
    sed 's/^\["integer","30783166",1,\[31\]\]/["integer","30783166",1,[32]]/' "$$work/fast.reference" > "$$work/planted.reference"; \
    differs || { echo "a planted wrong answer of integer was not found by the independent run"; exit 1; }; \
    sed 's/^\["evaluate",\["N","seq",\["N","choice",1,2\],\["N","cut"\],\["N","range",0,2\]\],\["N","list",0,1\]\]$$/["evaluate",["N","seq",["N","choice",1,2],["N","cut"],["N","range",0,2]],["N","list",0,1,0,1]]/' "$$work/fast.reference" > "$$work/planted.reference"; \
    differs || { echo "a planted wrong answer of the evaluator was not found by the independent run"; exit 1; }; \
    sed 's/^\["evaluate",\["N","call",5\],\["X",\["T","6e6f742d612d726563697065"\]\]\]$$/["evaluate",["N","call",5],["X",["T","6172697479"]]]/' "$$work/fast.reference" > "$$work/planted.reference"; \
    differs || { echo "a planted wrong reason of a fault of the evaluator was not found by the independent run"; exit 1; }; \
    sed 's/^\(\["evaluate",.*\),\["N","list",1000000\]\]$$/\1,["N","list",999999]]/' "$$work/ts.reference" > "$$work/planted.reference"; \
    differs || { echo "a planted wrong answer of a recursion a million deep was not found by the independent run"; exit 1; }; \
    cp "$$work/fast.reference" "$$work/planted.reference"; \
    agrees || { echo "an unchanged reference was not accepted by the independent run"; exit 1; }; \
    mutate() { d="$$work/mutant-$$1"; mkdir "$$d"; cp "$$ts"/*.ts "$$d/"; file=$${3:-form.ts}; ref=$${4:-fast.reference}; sed "$$2" "$$ts/$$file" > "$$d/$$file"; \
      if cmp -s "$$ts/$$file" "$$d/$$file"; then echo "the mutation $$1 of the TypeScript ($$file) changed nothing"; exit 1; fi; \
      (cd "$$d" && refused_program TypeScript "$$1" deno run --allow-read --v8-flags=--max-old-space-size=1536 driver.ts ../$$ref --mutant $$modules); }; \
    pooled mutate range 's/at < to/at <= to/'; \
    pooled mutate division 's/Math\.trunc(a \/ b)/Math.floor(a \/ b)/'; \
    pooled mutate parts 's/\[Symbol\.iterator\](): Iterator<any> {/[Symbol.iterator](): Iterator<any> { return [][Symbol.iterator]();/'; \
    pooled mutate equal 's/return structure(a) === structure(b);/return true;/'; \
    pooled mutate count 's/if (typeof value === "boolean") return 1;/if (typeof value === "boolean") return 2;/'; \
    pooled mutate holds 's/answer !== NOTHING \&\& answer !== false/answer !== NOTHING/'; \
    pooled mutate bytes 's/return new TextEncoder().encode(value).length;/return value.length;/'; \
    pooled mutate pack 's/return Node.leaf(entry, bytes);/return Node.leaf(entry, bytes.slice(1));/'; \
    pooled mutate shape 's/if (at < 0) throw new Fault(\[.*\]);/if (at < 0) return undefined;/'; \
    pooled mutate limit 's/return signed as unknown as number;/return Number(signed);/'; \
    pooled mutate slots 's/index < count(arguments_)/index <= count(arguments_)/' nums-substitution.ts; \
    pooled mutate join 's/return entry === LIST ? \[\.\.\.parts\] : Node\.of(entry, \.\.\.parts);/return Node.of(entry, ...parts);/'; \
    pooled mutate offer 's/return answer === (NOTHING as unknown) ? \[\] : \[answer\];/return [answer];/'; \
    pooled mutate first 's/return fallback === undefined ? (NOTHING as unknown as T) : fallback;/return NOTHING as unknown as T;/'; \
    pooled mutate lazy 's/^  return fallback();$$/  return undefined as unknown as F;/'; \
    pooled mutate need 's/if (holds(answer)) yield answer;/yield answer;/'; \
    pooled mutate instances 's/Object\.entries(value)\.map/Object.entries(value).slice(0, 1).map/'; \
    pooled mutate wide 's/return back(wide(a) + wide(b));/return back(wide(a) | wide(b));/'; \
    pooled mutate unsigned 's/return wide(a) < wide(b);/return BigInt.asIntN(64, wide(a)) < BigInt.asIntN(64, wide(b));/'; \
    pooled mutate udiv 's/return back(wide(a) \/ wide(b));/return back(BigInt.asIntN(64, wide(a)) \/ BigInt.asIntN(64, wide(b)));/'; \
    pooled mutate absent '/^export function octet(/,/^}/ s/return -1;/return 0;/' bmf-items.ts; \
    pooled mutate escape 's/escaped === 110/escaped === 111/' nums-bml-methods.ts; \
    pooled mutate radix 's/prefix === 120 ? 16 : 10/prefix === 120 ? 8 : 10/' nums-bml-methods.ts; \
    pooled mutate lowest 's/if (place < wsub(count(chars), 1)) {/if (place < count(chars)) {/' nums-bml-methods.ts; \
    pooled mutate cut 's/if (n < (p as Point)\.depth \&\& /if (false \&\& /' nums-evaluate.ts; \
    pooled mutate inflight 's/(lazies || !isLazy(/(true || !isLazy(/' nums-evaluate.ts; \
    pooled mutate cells 's/if (equal(cells\[place\]\.key, key)) {/if (true) {/' nums-evaluate.ts; \
    pooled mutate unbound 's/faulting(m, \["unbound", shape\])/faulting(m, ["unbind", shape])/' nums-evaluate.ts; \
    pooled mutate handler 's/if ((k as Cont)\.born < (p as Point)\.born) {/if (false) {/' nums-evaluate.ts; \
    pooled mutate pruned 's/return cutBack(popped(m, k), k\.cut);/return popped(m, k);/' nums-evaluate.ts; \
    pooled mutate budget 's/BUDGET: number = 2097152;/BUDGET: number = 209715;/' nums-evaluate.ts ts.reference; \
    pooled mutate at-once 's/packFields(fields, base, integers, 0)/packFields(fields, base, integers, 1)/' nums-arm.ts; \
    pooled mutate kind 's/count(entry) === 8/count(entry) === 7/' nums-evaluate.ts; \
    pooled mutate number 's/return value.number.length;/return 8;/'; \
    pooled mutate noted 's/held.order < noted.order/held.order > noted.order/' nums-evaluate.ts; \
    pooled mutate again '/^export function heldIn(/,/^}/ s/continue;$$/void 0;/' nums-evaluate.ts; \
    pooled mutate hookfirst 's/boundIn(state, entry, -1)/boundIn(state, entry, 1)/' nums-evaluate.ts; \
    pooled mutate hookdrops 's/bindIn(state, entry, implementation, false)/bindIn(new State([], state.cells, state.memory), entry, implementation, false)/' nums-evaluate.ts; \
    pooled mutate hookforgets 's/hooks\.state = hooks\.bind(hooks\.state, entry, implementation);/hooks.bind(hooks.state, entry, implementation);/'; \
    pooled mutate closeswaps 's/(\.\.\.values, \.\.\.args)/(...args, ...values)/'; \
    pooled mutate closeforgets 's/(\.\.\.values, \.\.\.args)/(...args)/'; \
    pooled mutate closeaccepts 's/typeof recipe !== "function"/false/'; \
    pooled mutate takeplaces 's/Math.ceil((ROOM_HEAD + n) \/ 8)/Math.ceil(n \/ 8)/'; \
    pooled mutate takenegative 's/if (n < 0) return NOTHING as unknown as Node;/void 0;/'; \
    pooled mutate takefull 's/if (end > 4294967296) throw/if (false) throw/'; \
    pooled mutate stepfirst 's/yield\* hooks.run(hooks.state, program);/yield* [...hooks.run(hooks.state, program)].slice(0, 1);/'; \
    pooled mutate stepforgets 's/yield\* hooks.run(hooks.state, program);/void hooks.run(hooks.state, program);/'; \
    pooled mutate stepreversed 's/yield\* hooks.run(hooks.state, program);/yield* [...hooks.run(hooks.state, program)].reverse();/'; \
    pooled mutate chainstarts 's/^    rewind(entry);$$/    void 0;/'; \
    pooled mutate rangeanswers '/export function\* range/,/^}/ s/rewind(answered);/void 0;/'; \
    pooled mutate allforgets '/export function all</,/^}/ s/rewind(entry);/void 0;/'; \
    pooled mutate attemptforgets '/export function attempt/,/^}/ s/rewind(entry);/void 0;/'; \
    pooled mutate holdshared 's/if (holdsShared) {/if (false) {/'; \
    pooled mutate noteundone 's/notes\.set(structure(key), { value, order: ++writeOrder });/hold(key, value);/'; \
    pooled mutate heldolder 's/held_\.order > noted\.order/held_.order < noted.order/'; \
    pooled mutate rewindrooms 's/^  roomsEnd = to\.rooms;$$/  void 0;/'; \
    pooled mutate rewindbinds 's/^  if (hooks !== undefined) hooks\.state = to\.bindings;$$/  void 0;/'; \
    pooled mutate stepstate 's/const last = run(start(program, operations, begun));/const last = run(start(program, operations, begin([], [])));/' nums-evaluate.ts; \
    pooled mutate stepnostate 's/yield\* hooks.run(hooks.state, program);/yield* hooks.run(undefined, program);/'; \
    pooled mutate layerforgets '/^export function layer</,/^}/ s/hooks.state = hooks.seal(hooks.state, before);/;/'; \
    pooled mutate firstlazykeeps '/^export function firstLazy</,/^}/ s/^  rewind(entry);$$/  ;/'; \
    pooled mutate firstlazyfallback '/^export function firstLazy</,/^}/ s/for (const value of source) return value;/for (const value of source) { fallback(); return value; }/'; \
    pooled mutate somekeeps '/^export function some</,/^}/ s/^  rewind(entry);$$/  ;/'; \
    pooled mutate takeonecount '/^export function\* takeOne</,/^}/ s/--left === 0/--left === -1/'; \
    pooled mutate expandrest 's/range(from, count(node))/range(from + 1, count(node))/' nums-evaluate.ts; \
    pooled mutate expandhole 's/return partOf(node, (child(template, 0) as number));/return partOf(node, 0);/' nums-evaluate.ts; \
    pooled mutate surfacerow 's/if (surfaces(rows\[place\], shape)) {/if (true) {/' nums-evaluate.ts; \
    pooled mutate surfacearity 's/^  return equal(count(pattern), size);$$/  return true;/' nums-evaluate.ts; \
    pooled mutate ultsigned 's/return (ult(left, right) as Value);/return ((left < right) as Value);/' nums-evaluate.ts; \
    pooled mutate udivsigned 's/offer(udiv(left, right))/offer(div(left, right))/' nums-evaluate.ts; \
    drained mutate; \
    echo "packages: wrong TypeScript programs (an instruction of numbers encoded at once into another word, a held whose loop does not turn again after a cell of another key, a cut whose part has answered that leaves the choices of its scope open, a recover that does not close the choices its body opened, a run that faults full activations before a million frames, a cut that does not close its choice, a lazy bound in flight that takes the node, a held that reads the cell of another key, a held that takes the older of a hold and a note, an unbound word that faults with another reason, a kind taken for a word with no binding, an entry that does not keep its number, a range, a division, an iterator, an equal, a count, a holds, a text length, a pack, a part of another shape, a limit, a template slot, a join, an offer, a first, a lazy fallback asked at once, a need, the equal of two instances, a wrapping sum, an unsigned compare, an unsigned division, a byte past the end that answers, an escape, a radix, an end of the string, a bound that answers the first binding, a bind that drops an older one, a runtime that forgets the state a bind made, a closing that puts the call's arguments before its values, a closing that forgets its values, a close that takes what is no recipe, a room that leaves out its head, a room taken for a negative size, a room past the end of the area, a step that answers its first answer only, a step that runs nothing, a step that answers otherwise than the evaluator gives its answers, a choice that does not start each of its parts from its own state, an all that does not put back what it did, an attempt that does not put back what a fault found, a hold that does not copy a map a mark shares, a note that a fail takes back, a read that takes the older of a hold and a note, a mark that forgets the rooms, a mark that forgets the bindings, a loop over answers that does not put back the state each answer left, a first, a first with a fallback and a take-one that go on in another answer's state, a first with a lazy fallback that asks it when it has answered, a some that does not go on in the state of the answer it asked or does not put back what it asked, a map, a flat map or a gathered list that forgets the state each answer left, a function that answers nothing and keeps what it did, a step that is run without the bindings of the state it is asked in, a layer that does not seal what its answers bound, a surface form (tuple, if, first, when, not) that takes a node of any number of places, a surface form that reads a hole from the wrong place or a rest from the wrong place, a row taken for a surface row that is not, an unsigned compare done signed, an unsigned division done signed) and fourteen wrong references, an evaluation and the reason of a fault among them, were each found by the independent run"; \
    fi; \
  else echo "packages: the TypeScript was not type-checked and not run: no deno found"; fi; ) > "$$work/typescript.out" 2>&1 & typescript_job=$$!; \
  if [ -z "$${PACKAGES_COUNTS_TO:-}" ] && [ -f ground/holes-package.ck ]; then \
  hw="$$work/holes"; mkdir "$$hw"; want='13 x 6'; ran=; \
  for l in typescript go rust java csharp python; do printf 'ground/holes-package.ck\nnums/lang-%s.ck\n' "$$l" | ./ck text nums/write-text.ck > "$$work/holes-package.$$l" 2> "$$work/holes-package.$$l.err" || { head -c 300 "$$work/holes-package.$$l" "$$work/holes-package.$$l.err"; echo "holes: the $$l of an interface with holes was not written"; exit 1; }; done; \
  if command -v deno > /dev/null 2>&1; then \
    mkdir "$$hw/ts"; cp "$$work/holes-package.typescript" "$$hw/ts/holes.ts"; ./ck text nums/runtime-typescript.ck > "$$hw/ts/form.ts"; \
    printf 'import { Add, Word, Both, go, label } from "./holes.ts";\nconsole.log(go(new Both(new Add(1), new Add(2)), 10), label(new Word("x"), 5 as never), go(new Add(5), 1));\n' > "$$hw/ts/main.ts"; \
    (cd "$$hw/ts" && deno check main.ts > check.out 2>&1) || { cat "$$hw/ts/check.out"; echo "holes: the TypeScript of an interface with holes does not type-check"; exit 1; }; \
    test "$$(cd "$$hw/ts" && deno run main.ts)" = "$$want" || { echo "holes: the TypeScript of an interface with holes answers other than $$want"; exit 1; }; \
    mkdir "$$hw/ts-planted"; cp "$$hw/ts/form.ts" "$$hw/ts/main.ts" "$$hw/ts-planted/"; sed 's/class Add implements Step<number, number>/class Add implements Step<number, string>/' "$$hw/ts/holes.ts" > "$$hw/ts-planted/holes.ts"; \
    ! cmp -s "$$hw/ts/holes.ts" "$$hw/ts-planted/holes.ts" || { echo "holes: the TypeScript plant changed nothing"; exit 1; }; \
    if (cd "$$hw/ts-planted" && deno check main.ts > /dev/null 2>&1); then echo "holes: a class that gives an interface with holes the wrong answer kind was taken in TypeScript"; exit 1; fi; ran="$$ran TypeScript"; \
  fi; \
  if command -v go > /dev/null 2>&1; then \
    mkdir "$$hw/go" "$$hw/go/holes" "$$hw/go/drive"; ./ck text nums/runtime-go.ck > "$$hw/go/form.go"; printf 'module form\n\ngo 1.23\n' > "$$hw/go/go.mod"; cp "$$work/holes-package.go" "$$hw/go/holes/a.go"; \
    printf 'package main\n\nimport (\n\t"fmt"\n\t"form/holes"\n)\n\nfunc main() {\n\tboth := Holes.Both{First: Holes.Add{Amount: 1}, Second: Holes.Add{Amount: 2}}\n\tfmt.Println(Holes.Go(both, 10), Holes.Label(Holes.Word{Text: "x"}, 5), Holes.Go(Holes.Add{Amount: 5}, 1))\n}\n' > "$$hw/go/drive/main.go"; \
    test "$$(cd "$$hw/go" && $(GO) run ./drive 2> "$$hw/go/run.err")" = "$$want" || { cat "$$hw/go/run.err"; echo "holes: the Go of an interface with holes does not build or answers other than $$want"; exit 1; }; \
    sed 's/func (self Add) Run(subject int64) int64 {/func (self Add) Run(subject int64) string {/' "$$hw/go/holes/a.go" > "$$hw/go/holes/planted.go"; mv "$$hw/go/holes/a.go" "$$hw/go/holes/a.go.kept"; mv "$$hw/go/holes/planted.go" "$$hw/go/holes/a.go"; \
    if (cd "$$hw/go" && $(GO) build ./drive > /dev/null 2>&1); then echo "holes: a class whose method does not give the answer kind of the interface it instances was taken in Go"; exit 1; fi; ran="$$ran Go"; \
  fi; \
  if command -v rustc > /dev/null 2>&1; then \
    mkdir "$$hw/rs"; ./ck text nums/runtime-rust.ck > "$$hw/rs/form.rs"; cp "$$work/holes-package.rust" "$$hw/rs/holes.rs"; \
    printf 'mod form;\nmod holes;\nuse form::Val;\nfn main() {\n    let a1: Val = holes::Add { amount: Val::Int(1) }.into();\n    let a2: Val = holes::Add { amount: Val::Int(2) }.into();\n    let both: Val = holes::Both { first: a1, second: a2 }.into();\n    let w: Val = holes::Word { text: form::text("x".as_bytes()) }.into();\n    let five: Val = holes::Add { amount: Val::Int(5) }.into();\n    let s = |v: Val| form::as_::<holes::Step<Val, Val>>(v);\n    println!("{:?} {:?} {:?}", holes::go(s(both), Val::Int(10)), holes::label(s(w), Val::Int(0)), holes::go(s(five), Val::Int(1)));\n}\n' > "$$hw/rs/main.rs"; \
    (cd "$$hw/rs" && rustc --edition 2021 -C opt-level=0 -o main.bin main.rs > build.out 2>&1) || { head -30 "$$hw/rs/build.out"; echo "holes: the Rust of an interface with holes does not build"; exit 1; }; \
    test "$$("$$hw/rs/main.bin")" = 'n13 t[120] n6' || { echo "holes: the Rust of an interface with holes answers other than n13 t[120] n6"; exit 1; }; \
    sed 's/^	fn run(&self, subject: Subject) -> Answer;$$/	fn run(\&self, subject: Subject, extra: Subject) -> Answer;/' "$$hw/rs/holes.rs" > "$$hw/rs/planted.rs"; ! cmp -s "$$hw/rs/holes.rs" "$$hw/rs/planted.rs" || { echo "holes: the Rust plant changed nothing"; exit 1; }; mv "$$hw/rs/planted.rs" "$$hw/rs/holes.rs"; \
    if (cd "$$hw/rs" && rustc --edition 2021 -C opt-level=0 -o main2.bin main.rs > /dev/null 2>&1); then echo "holes: a trait of an interface with holes that asks one more place than the classes that instance it give was taken in Rust"; exit 1; fi; ran="$$ran Rust"; \
  fi; \
  jhome=$${JAVA_HOME:-}; javac=$${jhome:+$$jhome/bin/}javac; java=$${jhome:+$$jhome/bin/}java; \
  if "$$javac" -version > /dev/null 2>&1; then \
    mkdir -p "$$hw/jv/form/holes"; cp "$$work/holes-package.java" "$$hw/jv/form/holes/Holes.java"; for type in Entry Blueprinted Fault Recipe Node Runtime; do printf '%s' "$$type" | ./ck text nums/runtime-text.ck > "$$hw/jv/form/$$type.java"; done; \
    printf 'import form.holes.Holes;\npublic class Main {\n  public static void main(String[] a) {\n    var parts = java.util.List.of(7L);\n    if (form.Runtime.partAt(parts, 0L) != 7L || form.Runtime.partAt(parts, -1L) != null || form.Runtime.partAt(parts, 1L << 32) != null) throw new AssertionError();\n    try { form.Runtime.partAt("wrong", 0); throw new AssertionError(); } catch (form.Fault fault) { if (!fault.reason().equals(form.Entry.of("e.kind"))) throw fault; }\n    var both = new Holes.Both(new Holes.Add(1), new Holes.Add(2));\n    System.out.println(Holes.go(both, 10L) + " " + Holes.label(new Holes.Word("x"), null) + " " + Holes.go(new Holes.Add(5), 1L));\n  }\n}\n' > "$$hw/jv/Main.java"; \
    "$$javac" -proc:none -d "$$hw/jv/built" "$$hw/jv/Main.java" "$$hw/jv/form"/*.java "$$hw/jv/form/holes/Holes.java" > "$$hw/jv/build.out" 2>&1 || { head -20 "$$hw/jv/build.out"; echo "holes: the Java of an interface with holes does not compile"; exit 1; }; \
    test "$$("$$java" -cp "$$hw/jv/built" Main)" = "$$want" || { echo "holes: the Java of an interface with holes answers other than $$want"; exit 1; }; \
    sed 's/record Add(long amount) implements Step<Long, Long>/record Add(long amount) implements Step<Long, String>/' "$$hw/jv/form/holes/Holes.java" > "$$hw/jv/planted.java"; ! cmp -s "$$hw/jv/form/holes/Holes.java" "$$hw/jv/planted.java" || { echo "holes: the Java plant changed nothing"; exit 1; }; mkdir "$$hw/jv/planted" "$$hw/jv/planted/form" "$$hw/jv/planted/form/holes"; cp "$$hw/jv/form"/*.java "$$hw/jv/planted/form/"; cp "$$hw/jv/planted.java" "$$hw/jv/planted/form/holes/Holes.java"; cp "$$hw/jv/Main.java" "$$hw/jv/planted/"; \
    if (cd "$$hw/jv/planted" && "$$javac" -proc:none -d built Main.java form/*.java form/holes/Holes.java > /dev/null 2>&1); then echo "holes: a record that does not implement the interface it instances with its own kinds was taken in Java"; exit 1; fi; ran="$$ran Java"; \
  fi; \
  if command -v dotnet > /dev/null 2>&1 && version=$$(dotnet --version 2>/dev/null); then \
    mkdir "$$hw/cs"; cp "$$work/holes-package.csharp" "$$hw/cs/Holes.cs"; \
    printf 'Form.cs' | ./ck text nums/runtime-text.ck > "$$hw/cs/Runtime.cs"; \
    printf 'using System;\nclass Program {\n  static void Main() {\n    var both = new Form.Holes.Holes.Both(new Form.Holes.Holes.Add(1), new Form.Holes.Holes.Add(2));\n    Console.WriteLine(Form.Holes.Holes.Go(both, 10) + " " + Form.Holes.Holes.Label(new Form.Holes.Holes.Word("x"), new Form.Entry("node")) + " " + Form.Holes.Holes.Go(new Form.Holes.Holes.Add(5), 1));\n  }\n}\n' > "$$hw/cs/Program.cs"; \
    printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><OutputType>Exe</OutputType><TargetFramework>net%s.0</TargetFramework></PropertyGroup></Project>\n' "$${version%%.*}" > "$$hw/cs/Fixture.csproj"; \
    dotnet build "$$hw/cs/Fixture.csproj" -nodeReuse:false -p:UseSharedCompilation=false -o "$$hw/cs/net" --nologo --verbosity quiet > "$$hw/cs/build.out" 2>&1 || { head -20 "$$hw/cs/build.out"; echo "holes: the C# of an interface with holes does not build"; exit 1; }; \
    test "$$(dotnet "$$hw/cs/net/Fixture.dll")" = "$$want" || { echo "holes: the C# of an interface with holes answers other than $$want"; exit 1; }; \
    sed 's/) : Record(ADD), Step<long, long>/) : Record(ADD), Step<long, string>/' "$$hw/cs/Holes.cs" > "$$hw/cs/planted.cs"; ! cmp -s "$$hw/cs/Holes.cs" "$$hw/cs/planted.cs" || { echo "holes: the C# plant changed nothing"; exit 1; }; mv "$$hw/cs/planted.cs" "$$hw/cs/Holes.cs"; \
    if dotnet build "$$hw/cs/Fixture.csproj" -nodeReuse:false -p:UseSharedCompilation=false -o "$$hw/cs/net2" --nologo --verbosity quiet > /dev/null 2>&1; then echo "holes: a record that does not implement the interface it instances with its own kinds was taken in C#"; exit 1; fi; ran="$$ran C#"; \
  fi; \
  if python3 -I -c 'import sys; assert sys.version_info >= (3, 12)' > /dev/null 2>&1; then \
    mkdir "$$hw/py"; cp "$$work/holes-package.python" "$$hw/py/holes.py"; printf 'form.py' | ./ck text nums/runtime-text.ck > "$$hw/py/form.py"; \
    printf 'import holes\nboth = holes.Both(holes.Add(1), holes.Add(2))\nprint(holes.go(both, 10), holes.label(holes.Word("x"), None), holes.go(holes.Add(5), 1))\n' > "$$hw/py/main.py"; \
    test "$$(cd "$$hw/py" && python3 main.py)" = "$$want" || { echo "holes: the Python of an interface with holes answers other than $$want"; exit 1; }; \
    sed 's/return self.second.run(answer)/return self.second.run(answer) + 1/' "$$hw/py/holes.py" > "$$hw/py/planted.py"; ! cmp -s "$$hw/py/holes.py" "$$hw/py/planted.py" || { echo "holes: the Python plant changed nothing"; exit 1; }; mv "$$hw/py/planted.py" "$$hw/py/holes.py"; \
    test "$$(cd "$$hw/py" && python3 main.py)" != "$$want" || { echo "holes: a changed answer of a class that instances an interface with holes was not found in Python"; exit 1; }; ran="$$ran Python"; \
  fi; \
  echo "packages: an interface with holes (ground/holes-package.ck, one interface of a subject and an answer that three classes instance with their own kinds, one of them running another step through the interface on the first answer of a choice) written as$$ran, built and run: it answers $$want, and a class that gives the wrong kind of answer, a trait that asks a place more, and a changed answer are each found"; \
  kept='small many'; ran=; \
  for l in typescript java csharp python bml; do printf 'ground/kept-package.ck\nnums/lang-%s.ck\n' "$$l" | ./ck text nums/write-text.ck > "$$work/kept-package.$$l" 2> "$$work/kept-package.$$l.err" || { head -c 300 "$$work/kept-package.$$l" "$$work/kept-package.$$l.err"; echo "kept: the $$l of a method with a kind of its own was not written"; exit 1; }; done; \
  grep -q 'def change<Other>(' "$$work/kept-package.bml" && grep -q 'public <Other> Kept<Other> change(' "$$work/kept-package.java" && ran=" BML Java" || { echo "kept: the BML or the Java of a method with a kind of its own does not say it"; exit 1; }; \
  if [ -d "$$hw/ts" ]; then \
    cp "$$work/kept-package.typescript" "$$hw/ts/kept.ts"; printf 'import { Kept, named } from "./kept.ts";\nconsole.log(named(new Kept(3), "many").value, named(new Kept(12), "many").value);\n' > "$$hw/ts/kept-main.ts"; \
    (cd "$$hw/ts" && deno check kept-main.ts > check.out 2>&1) || { cat "$$hw/ts/check.out"; echo "kept: the TypeScript of a method with a kind of its own does not type-check"; exit 1; }; \
    test "$$(cd "$$hw/ts" && deno run kept-main.ts)" = "$$kept" || { echo "kept: the TypeScript of a method with a kind of its own answers other than $$kept"; exit 1; }; \
    sed 's/new Kept(3)/new Kept("x")/' "$$hw/ts/kept-main.ts" > "$$hw/ts/kept-plant.ts"; if (cd "$$hw/ts" && deno check kept-plant.ts > /dev/null 2>&1); then echo "kept: a kept text was taken for a kept amount in TypeScript"; exit 1; fi; ran="$$ran TypeScript"; \
  fi; \
  if [ -d "$$hw/cs" ]; then \
    mkdir "$$hw/ck"; cp "$$hw/cs/Runtime.cs" "$$hw/cs/Fixture.csproj" "$$hw/ck/"; cp "$$work/kept-package.csharp" "$$hw/ck/Kept.cs"; \
    printf 'using System;\nusing static Form.Kept.Keeping;\nclass Program {\n  static void Main() => Console.WriteLine(Named(new Kept<long>(3), "many").Value + " " + Named(new Kept<long>(12), "many").Value);\n}\n' > "$$hw/ck/Program.cs"; \
    dotnet build "$$hw/ck/Fixture.csproj" -nodeReuse:false -p:UseSharedCompilation=false -o "$$hw/ck/net" --nologo --verbosity quiet > "$$hw/ck/build.out" 2>&1 || { head -20 "$$hw/ck/build.out"; echo "kept: the C# of a method with a kind of its own does not build"; exit 1; }; \
    test "$$(dotnet "$$hw/ck/net/Fixture.dll")" = "$$kept" || { echo "kept: the C# of a method with a kind of its own answers other than $$kept"; exit 1; }; \
    sed 's/Kept<long>(3)/Kept<string>("x")/' "$$hw/ck/Program.cs" > "$$hw/ck/planted"; mv "$$hw/ck/planted" "$$hw/ck/Program.cs"; if dotnet build "$$hw/ck/Fixture.csproj" -nodeReuse:false -p:UseSharedCompilation=false -o "$$hw/ck/net2" --nologo --verbosity quiet > /dev/null 2>&1; then echo "kept: a kept text was taken for a kept amount in C#"; exit 1; fi; ran="$$ran C#"; \
  fi; \
  if [ -d "$$hw/py" ]; then \
    cp "$$work/kept-package.python" "$$hw/py/kept.py"; printf 'from kept import Kept, named\nprint(named(Kept(3), "many").value, named(Kept(12), "many").value)\n' > "$$hw/py/kept-main.py"; \
    test "$$(cd "$$hw/py" && python3 kept-main.py)" = "$$kept" || { echo "kept: the Python of a method with a kind of its own answers other than $$kept"; exit 1; }; ran="$$ran Python"; \
  fi; \
  echo "packages: a method with a kind of its own (ground/kept-package.ck, a kept value changed to one of another kind) written as$$ran: where one that runs it stands beside, TypeScript, C# and Python answer $$kept, and TypeScript and C# refuse a kept text given for a kept amount"; \
  fi; \
  if [ -z "$${PACKAGES_COUNTS_TO:-}" ] && [ -f ground/marked-package.ck ] && [ -n "$${hw:-}" ]; then \
  marks='10 soil nr x json=xj sql=xs a "b", c /a 9223372036854775807 5'; ran=; mw="$$work/marks"; mkdir "$$mw"; \
  mwrite() { printf '%s.ck\nnums/lang-%s.ck\n' "$$1" "$$2" | ./ck text nums/write-text.ck > "$$mw/$${1##*/}.$$2" 2> "$$mw/$${1##*/}.$$2.err" || true; }; \
  ( for l in typescript java csharp; do mwrite nums/classes "$$l" & mwrite nums/substitution "$$l" & mwrite data/marks "$$l" & wait $$!; done; for l in typescript go rust java csharp python; do mwrite ground/marked-package "$$l" & done; wait ); \
  for l in typescript go rust java csharp python; do for p in marked-package marks classes substitution; do case "$$p.$$l" in marked-package.*|*.typescript|*.java|*.csharp) if ! test -s "$$mw/$$p.$$l" || grep -q '^fault ' "$$mw/$$p.$$l"; then head -c 300 "$$mw/$$p.$$l" "$$mw/$$p.$$l.err"; echo "marks: the $$l of $$p was not written"; exit 1; fi;; esac; done; done; \
  if [ -d "$$hw/ts" ]; then \
    mkdir "$$mw/ts"; cp "$$hw/ts/form.ts" "$$mw/ts/"; cp "$$mw/marks.typescript" "$$mw/ts/data-marks.ts"; cp "$$mw/classes.typescript" "$$mw/ts/nums-classes.ts"; cp "$$mw/substitution.typescript" "$$mw/ts/nums-substitution.ts"; cp "$$mw/marked-package.typescript" "$$mw/ts/marked.ts"; printf 'import { annotationsOf } from "./form.ts";\nimport { Soil, least } from "./marked.ts";\nconst on = (part: string): any[] => annotationsOf(Soil).filter((a) => a.part === part).map((a) => a.mark);\nconst route: any = annotationsOf(least)[0].mark;\nconsole.log(annotationsOf(Soil).length, on("")[0].said, on("id")[1].said, on("label")[0].said, ...on("label").slice(1).map((a) => a.format + "=" + a.said), on("weight")[0].said, on("whole")[0].said, String(route.few), least(4));\n' > "$$mw/ts/main.ts"; \
    (cd "$$mw/ts" && deno check main.ts > check.out 2>&1) || { cat "$$mw/ts/check.out"; echo "marks: the TypeScript of annotations does not type-check"; exit 1; }; \
    test "$$(cd "$$mw/ts" && deno run main.ts)" = "$$marks" || { echo "marks: the TypeScript keeps other annotations"; exit 1; }; \
    sed 's/annotated(Soil, "id"/annotated(Soil, "idx"/' "$$mw/ts/marked.ts" > "$$mw/planted.typescript"; ! cmp -s "$$mw/ts/marked.ts" "$$mw/planted.typescript" || { echo "marks: the typescript plant changed nothing"; exit 1; }; mv "$$mw/planted.typescript" "$$mw/ts/marked.ts"; \
    if (cd "$$mw/ts" && deno check main.ts > /dev/null 2>&1); then echo "marks: an annotation on a member that is not there was taken in TypeScript"; exit 1; fi; ran="$$ran TypeScript"; \
  fi; \
  if [ -d "$$hw/go" ]; then \
    mkdir "$$mw/go" "$$mw/go/marked" "$$mw/go/drive"; cp "$$hw/go/form.go" "$$hw/go/go.mod" "$$mw/go/"; cp "$$mw/marked-package.go" "$$mw/go/marked/a.go"; printf 'package main\n\nimport (\n	"fmt"\n	"form"\n	"form/marked"\n)\n\nfunc on(part string) []any {\n	out := []any{}\n	for _, a := range form.AnnotationsOf(Marked.Soil{}) {\n		if a.Part == part {\n			out = append(out, a.Mark)\n		}\n	}\n	return out\n}\n\nfunc said(part string, at int) string { return on(part)[at].(Marked.Name).Said }\n\nfunc in(at int) string { a := on("Label")[at].(Marked.NameIn); return a.Format + "=" + a.Said }\n\nfunc main() {\n	fmt.Println(len(form.AnnotationsOf(Marked.Soil{})), said("", 0), said("Id", 1), said("Label", 0), in(1), in(2), said("Weight", 0), on("Whole")[0].(Marked.Case).Said, form.AnnotationsOf(Marked.Least)[0].Mark.(Marked.Case).Few, Marked.Least(4))\n}\n' > "$$mw/go/drive/main.go"; \
    test "$$(cd "$$mw/go" && $(GO) run ./drive 2> run.err)" = "$$marks" || { head -20 "$$mw/go/run.err"; echo "marks: the Go keeps other annotations"; exit 1; }; \
    sed 's/Annotated(Soil{}, "Id"/Annotated(Soil{}, "Idx"/' "$$mw/go/marked/a.go" > "$$mw/planted.go"; ! cmp -s "$$mw/go/marked/a.go" "$$mw/planted.go" || { echo "marks: the go plant changed nothing"; exit 1; }; mv "$$mw/planted.go" "$$mw/go/marked/a.go"; \
    if (cd "$$mw/go" && $(GO) run ./drive > /dev/null 2> planted.err); then echo "marks: an annotation on a member that is not there was taken in Go"; exit 1; fi; grep -q 'annotated Idx' "$$mw/go/planted.err" || { head -20 "$$mw/go/planted.err"; echo "marks: the planted Go ended for another reason"; exit 1; }; ran="$$ran Go"; \
  fi; \
  if [ -d "$$hw/rs" ]; then \
    mkdir "$$mw/rs"; cp "$$hw/rs/form.rs" "$$mw/rs/"; cp "$$mw/marked-package.rust" "$$mw/rs/marked.rs"; printf 'mod form;\nmod marked;\nuse form::Kind;\nfn on(part: &str) -> Vec<form::Val> { marked::soil_annotations().into_iter().filter(|a| a.0 == part).map(|a| a.1).collect() }\nfn said(part: &str, at: usize) -> form::Text { marked::Name::from_val(&on(part)[at]).said }\nfn within(at: usize) -> (form::Text, form::Text) { let a = marked::NameIn::from_val(&on("label")[at]); (a.format, a.said) }\nfn main() {\n    let route = marked::Case::from_val(&on("whole")[0]);\n    let few = marked::Case::from_val(&marked::least_annotations()[0].1).few;\n    println!("{} {:?} {:?} {:?} {:?} {:?} {:?} {:?} {:?} {:?}", marked::soil_annotations().len(), said("", 0), said("id", 1), said("label", 0), within(1), within(2), said("weight", 0), route.said, few, marked::least(form::Val::Int(4)));\n}\n' > "$$mw/rs/main.rs"; \
    (cd "$$mw/rs" && rustc --edition 2021 -C opt-level=0 -o main.bin main.rs > build.out 2>&1) || { grep -A6 '^error' "$$mw/rs/build.out" | head -30; echo "marks: the Rust of annotations does not build"; exit 1; }; \
    rust='10 t[115, 111, 105, 108] t[110, 114] t[120] (t[106, 115, 111, 110], t[120, 106]) (t[115, 113, 108], t[120, 115]) t[97, 32, 34, 98, 34, 44, 32, 99] t[47, 97] n9223372036854775807 n5'; test "$$("$$mw/rs/main.bin")" = "$$rust" || { "$$mw/rs/main.bin"; echo "marks: the Rust keeps other annotations"; exit 1; }; \
    sed 's/("id", Val::from(Name { said:/("id", Val::from(Name { side:/' "$$mw/rs/marked.rs" > "$$mw/planted.rust"; ! cmp -s "$$mw/rs/marked.rs" "$$mw/planted.rust" || { echo "marks: the rust plant changed nothing"; exit 1; }; mv "$$mw/planted.rust" "$$mw/rs/marked.rs"; \
    if (cd "$$mw/rs" && rustc --edition 2021 -C opt-level=0 -o main2.bin main.rs > /dev/null 2>&1); then echo "marks: an annotation with a part its class does not have was taken in Rust"; exit 1; fi; ran="$$ran Rust"; \
  fi; \
  if [ -d "$$hw/jv" ]; then \
    mkdir -p "$$mw/jv/form/marked" "$$mw/jv/form/data" "$$mw/jv/form/classes" "$$mw/jv/form/template"; cp "$$hw/jv/form"/*.java "$$mw/jv/form/"; cp "$$mw/marks.java" "$$mw/jv/form/data/Marks.java"; cp "$$mw/marked-package.java" "$$mw/jv/form/marked/Marked.java"; \
    cp "$$mw/classes.java" "$$mw/jv/form/classes/Classes.java"; cp "$$mw/substitution.java" "$$mw/jv/form/template/Substitution.java"; printf 'import form.marked.Marked;\nimport form.data.Marks.NameMark;\nimport form.data.Marks.NameInMark;\nimport form.data.Marks.NameInMarks;\npublic class Main {\n  static String on(String member) {\n    for (var c : Marked.Soil.class.getRecordComponents()) if (c.getName().equals(member)) return c.getAnnotation(NameMark.class).said();\n    return "";\n  }\n  static String in(String member) {\n    String out = "";\n    for (var c : Marked.Soil.class.getRecordComponents()) if (c.getName().equals(member)) for (NameInMark n : c.getAnnotationsByType(NameInMark.class)) out += " " + n.format() + "=" + n.said();\n    return out;\n  }\n  public static void main(String[] a) throws Exception {\n    int all = Marked.Soil.class.getAnnotations().length;\n    for (var c : Marked.Soil.class.getRecordComponents()) all += c.getAnnotations().length + (c.getAnnotation(NameInMarks.class) == null ? 0 : 1);\n    var whole = Marked.Soil.class.getMethod("whole").getAnnotation(Marked.CaseMark.class);\n    if (whole != null) all++;\n    long few = Marked.class.getMethod("least", long.class).getAnnotation(Marked.CaseMark.class).few();\n    System.out.println(all + " " + Marked.Soil.class.getAnnotation(NameMark.class).said() + " " + on("id") + " " + on("label") + in("label") + " " + on("weight") + " " + whole.said() + " " + few + " " + Marked.least(4));\n  }\n}\n' > "$$mw/jv/Main.java"; \
    jbuild() { "$$javac" -proc:none -d "$$1" "$$mw/jv/Main.java" "$$mw/jv/form"/*.java "$$mw/jv/form"/*/*.java; }; jbuild "$$mw/jv/built" > "$$mw/jv/build.out" 2>&1 || { head -20 "$$mw/jv/build.out"; echo "marks: the Java of annotations does not compile"; exit 1; }; \
    test "$$("$$java" -cp "$$mw/jv/built" Main)" = "$$marks" || { echo "marks: the Java keeps other annotations"; exit 1; }; \
    sed 's/@NameMark(said = "nr")/@NameMark(said = 5)/' "$$mw/jv/form/marked/Marked.java" > "$$mw/planted.java"; ! cmp -s "$$mw/jv/form/marked/Marked.java" "$$mw/planted.java" || { echo "marks: the java plant changed nothing"; exit 1; }; mv "$$mw/planted.java" "$$mw/jv/form/marked/Marked.java"; \
    if jbuild "$$mw/jv/built2" > /dev/null 2>&1; then echo "marks: a number as a written name was taken in Java"; exit 1; fi; ran="$$ran Java"; \
  fi; \
  if [ -d "$$hw/cs" ]; then \
    mkdir "$$mw/cs"; cp "$$hw/cs/Fixture.csproj" "$$mw/cs/"; cp "$$mw/marks.csharp" "$$mw/cs/Marks.cs"; cp "$$mw/marked-package.csharp" "$$mw/cs/Marked.cs"; cp "$$hw/cs/Runtime.cs" "$$mw/cs/"; cp "$$mw/classes.csharp" "$$mw/cs/Classes.cs"; cp "$$mw/substitution.csharp" "$$mw/cs/Substitution.cs"; printf 'using System;\nusing System.Linq;\nusing System.Reflection;\nusing M = Form.Marked.Marked;\nusing Name = Form.Data.Marks.NameAttribute;\nusing NameIn = Form.Data.Marks.NameInAttribute;\nclass Program {\n  static object[] Kept(MemberInfo m) => m.GetCustomAttributes(false).Where(a => a.GetType().Namespace.StartsWith("Form")).ToArray();\n  static string On(string member) => typeof(M.Soil).GetProperty(member).GetCustomAttribute<Name>().Said;\n  static string In(string member) => string.Concat(typeof(M.Soil).GetProperty(member).GetCustomAttributes<NameIn>().Select(a => " " + a.Format + "=" + a.Said));\n  static void Main() {\n    var soil = typeof(M.Soil);\n    var whole = soil.GetMethod("Whole");\n    var all = Kept(soil).Length + new[] { "Id", "Label", "Bed", "Weight" }.Sum(n => Kept(soil.GetProperty(n)).Length) + Kept(whole).Length;\n    Console.WriteLine(all + " " + soil.GetCustomAttribute<Name>().Said + " " + On("Id") + " " + On("Label") + In("Label") + " " + On("Weight") + " " + whole.GetCustomAttribute<M.CaseAttribute>().Said + " " + typeof(M).GetMethod("Least").GetCustomAttribute<M.CaseAttribute>().Few + " " + M.Least(4));\n  }\n}\n' > "$$mw/cs/Program.cs"; \
    csbuild() { dotnet build "$$mw/cs/Fixture.csproj" -nodeReuse:false -p:UseSharedCompilation=false -o "$$1" --nologo --verbosity quiet; }; csbuild "$$mw/cs/net" > "$$mw/cs/build.out" 2>&1 || { grep error "$$mw/cs/build.out" | head -20; echo "marks: the C# of annotations does not build"; exit 1; }; \
    test "$$(dotnet "$$mw/cs/net/Fixture.dll")" = "$$marks" || { echo "marks: the C# keeps other annotations"; exit 1; }; \
    sed 's/\[property: Name("nr")\]/[property: Name(5)]/' "$$mw/cs/Marked.cs" > "$$mw/planted.csharp"; ! cmp -s "$$mw/cs/Marked.cs" "$$mw/planted.csharp" || { echo "marks: the csharp plant changed nothing"; exit 1; }; mv "$$mw/planted.csharp" "$$mw/cs/Marked.cs"; \
    if csbuild "$$mw/cs/net2" > /dev/null 2>&1; then echo "marks: a number as a written name was taken in C#"; exit 1; fi; ran="$$ran C#"; \
  fi; \
  if [ -d "$$hw/py" ]; then \
    mkdir "$$mw/py"; cp "$$hw/py/form.py" "$$mw/py/form.py"; cp "$$mw/marked-package.python" "$$mw/py/marked.py"; printf 'import typing, marked, form\nhints = {name: getattr(kind, "__metadata__", ()) for name, kind in typing.get_type_hints(marked.Soil, include_extras=True).items()}\nsoil, whole, least = form.annotations_of(marked.Soil), form.annotations_of(marked.Soil.whole), form.annotations_of(marked.least)\nprint(len(soil) + sum(map(len, hints.values())) + len(whole), soil[0].said, hints["id_"][1].said, hints["label"][0].said, *[a.format_ + "=" + a.said for a in hints["label"][1:]], hints["weight"][0].said, whole[0].said, least[0].few, marked.least(4))\n' > "$$mw/py/main.py"; \
    test "$$(cd "$$mw/py" && python3 main.py)" = "$$marks" || { echo "marks: the Python keeps other annotations"; exit 1; }; \
    sed 's/Annotated\[int, Key(), Name("nr")\]/int/' "$$mw/py/marked.py" > "$$mw/planted.python"; ! cmp -s "$$mw/py/marked.py" "$$mw/planted.python" || { echo "marks: the python plant changed nothing"; exit 1; }; mv "$$mw/planted.python" "$$mw/py/marked.py"; \
    if test "$$(cd "$$mw/py" && python3 main.py 2> /dev/null)" = "$$marks"; then echo "marks: a member without its annotations was not found in Python"; exit 1; fi; ran="$$ran Python"; \
  fi; \
  echo "packages: annotations (ground/marked-package.ck, on a class, its members, its method and a function) written as$$ran, built, and read back by what each language keeps of them; an annotation planted wrong is found in each"; \
  fi; \
  if [ -z "$${PACKAGES_COUNTS_TO:-}" ] && [ -f ground/independent-operators.ck ]; then \
  op="$$work/ops"; mkdir -p "$$op"; ran=; \
  printf 'reference\n' | ./ck text ground/independent-operators.ck > "$$op/ref" && test -s "$$op/ref" || { head -c 300 "$$op/ref"; echo "operators: the reference was not asked"; exit 1; }; \
  for l in python typescript java csharp go rust bml; do printf 'ground/package-operations.ck\nnums/lang-%s.ck\n' "$$l" | ./ck text nums/write-text.ck > "$$op/w.$$l" 2> "$$op/w.$$l.err" && ! grep -q '^fault ' "$$op/w.$$l" || { head -c 300 "$$op/w.$$l" "$$op/w.$$l.err"; echo "operators: the package of the operators was not written in $$l"; exit 1; }; done; \
  drive() { printf 'driver\n%s\n' "$$1" | ./ck text ground/independent-operators.ck > "$$2"; test -s "$$2"; }; \
  { echo readback; cat "$$op/w.bml"; } | ./ck text ground/independent-operators.ck > "$$op/bml.out"; test "$$(cat "$$op/bml.out")" = 'every function read back alike' || { head -c 300 "$$op/bml.out"; echo "operators: the BML of the package did not read back as the nodes it was written from"; exit 1; }; \
  { echo readback; sed 's/left >> right/left >>> right/' "$$op/w.bml"; } | ./ck text ground/independent-operators.ck > "$$op/bml.planted"; test "$$(cat "$$op/bml.planted")" = 'read back differs: each.shift-right' || { head -c 300 "$$op/bml.planted"; echo "operators: a shift changed in the BML was not found when it was read back"; exit 1; }; ran=BML; \
  answers() { same="$$1"; want="$$2"; shift 2; "$$@" < "$$want" > "$$same" 2> "$$same.err" && cmp -s "$$want" "$$same"; }; \
  refused() { if answers "$$@"; then echo "operators: a written shift that fills with zeros was not found"; exit 1; fi; test -s "$$1" || { head -5 "$$1.err"; echo "operators: the planted program did not run, so it found nothing"; exit 1; }; }; \
  if python3 -I -c 'import sys; assert sys.version_info >= (3, 12)' > /dev/null 2>&1; then \
    mkdir "$$op/py"; cp "$$op/w.python" "$$op/py/ops.py"; printf 'form.py' | ./ck text nums/runtime-text.ck > "$$op/py/form.py"; drive drive.py "$$op/py/drive.py"; \
    answers "$$op/py.out" "$$op/ref" python3 "$$op/py/drive.py" || { head -5 "$$op/py.out.err"; diff "$$op/ref" "$$op/py.out" | head -10; echo "operators: the Python answers other than run code"; exit 1; }; \
    sed 's/return ashr(left, right)/return shr(left, right)/' "$$op/w.python" > "$$op/py/ops.py"; refused "$$op/py.planted" "$$op/ref" python3 "$$op/py/drive.py"; ran="$$ran Python"; \
  fi; \
  if command -v deno > /dev/null 2>&1; then \
    mkdir "$$op/ts"; cp "$$op/w.typescript" "$$op/ts/ops.ts"; ./ck text nums/runtime-typescript.ck > "$$op/ts/form.ts"; drive drive.ts "$$op/ts/drive.ts"; \
    answers "$$op/ts.out" "$$op/ref" deno run "$$op/ts/drive.ts" || { head -5 "$$op/ts.out.err"; diff "$$op/ref" "$$op/ts.out" | head -10; echo "operators: the TypeScript answers other than run code"; exit 1; }; \
    sed 's/return ashr(left, right)/return shr(left, right)/' "$$op/w.typescript" > "$$op/ts/ops.ts"; refused "$$op/ts.planted" "$$op/ref" deno run "$$op/ts/drive.ts"; ran="$$ran TypeScript"; \
  fi; \
  if command -v go > /dev/null 2>&1; then \
    mkdir "$$op/go" "$$op/go/operators" "$$op/go/drive"; ./ck text nums/runtime-go.ck > "$$op/go/form.go"; printf 'module form\n\ngo 1.23\n' > "$$op/go/go.mod"; cp "$$op/w.go" "$$op/go/operators/a.go"; drive drive.go "$$op/go/drive/main.go"; \
    gorun() { (cd "$$op/go" && $(GO) run ./drive); }; \
    answers "$$op/go.out" "$$op/ref" gorun || { head -5 "$$op/go.out.err"; diff "$$op/ref" "$$op/go.out" | head -10; echo "operators: the Go answers other than run code"; exit 1; }; \
    sed 's/form.Ashr(/form.Shr(/' "$$op/w.go" > "$$op/go/operators/a.go"; refused "$$op/go.planted" "$$op/ref" gorun; ran="$$ran Go"; \
  fi; \
  if command -v rustc > /dev/null 2>&1; then \
    mkdir "$$op/rs"; ./ck text nums/runtime-rust.ck > "$$op/rs/form.rs"; cp "$$op/w.rust" "$$op/rs/ops.rs"; drive drive.rs "$$op/rs/main.rs"; \
    rsrun() { (cd "$$op/rs" && $(RUST_DRIVER) -o main.bin main.rs > build.out 2>&1 || { head -30 build.out >&2; exit 1; } && ./main.bin); }; \
    answers "$$op/rs.out" "$$op/ref" rsrun || { head -5 "$$op/rs.out.err"; diff "$$op/ref" "$$op/rs.out" | head -10; echo "operators: the Rust answers other than run code"; exit 1; }; \
    sed 's/form::ashr(/form::shr(/' "$$op/w.rust" > "$$op/rs/ops.rs"; refused "$$op/rs.planted" "$$op/ref" rsrun; ran="$$ran Rust"; \
  fi; \
  jhome=$${JAVA_HOME:-}; javac=$${jhome:+$$jhome/bin/}javac; java=$${jhome:+$$jhome/bin/}java; \
  if "$$javac" -version > /dev/null 2>&1; then \
    mkdir -p "$$op/jv/form/operators"; for type in Entry Blueprinted Fault Recipe Node Runtime; do printf '%s' "$$type" | ./ck text nums/runtime-text.ck > "$$op/jv/form/$$type.java"; done; cp "$$op/w.java" "$$op/jv/form/operators/Operators.java"; drive Drive.java "$$op/jv/Drive.java"; \
    jvrun() { (cd "$$op/jv" && "$$javac" -proc:none -d built Drive.java form/*.java form/operators/Operators.java > build.out 2>&1 || { head -20 build.out >&2; exit 1; } && "$$java" -cp built Drive); }; \
    answers "$$op/jv.out" "$$op/ref" jvrun || { head -5 "$$op/jv.out.err"; diff "$$op/ref" "$$op/jv.out" | head -10; echo "operators: the Java answers other than run code"; exit 1; }; \
    sed 's/return ashr(left, right)/return shr(left, right)/' "$$op/w.java" > "$$op/jv/form/operators/Operators.java"; refused "$$op/jv.planted" "$$op/ref" jvrun; ran="$$ran Java"; \
  fi; \
  if command -v dotnet > /dev/null 2>&1 && version=$$(dotnet --version 2>/dev/null); then \
    mkdir "$$op/cs"; cp "$$op/w.csharp" "$$op/cs/Operators.cs"; printf 'Form.cs' | ./ck text nums/runtime-text.ck > "$$op/cs/Runtime.cs"; drive Drive.cs "$$op/cs/Program.cs"; \
    printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><OutputType>Exe</OutputType><TargetFramework>net%s.0</TargetFramework></PropertyGroup></Project>\n' "$${version%%.*}" > "$$op/cs/Fixture.csproj"; \
    csrun() { dotnet build "$$op/cs/Fixture.csproj" -nodeReuse:false -p:UseSharedCompilation=false -o "$$op/cs/net" --nologo --verbosity quiet > "$$op/cs/build.out" 2>&1 || { head -20 "$$op/cs/build.out" >&2; return 1; }; dotnet "$$op/cs/net/Fixture.dll"; }; \
    answers "$$op/cs.out" "$$op/ref" csrun || { head -5 "$$op/cs.out.err"; diff "$$op/ref" "$$op/cs.out" | head -10; echo "operators: the C# answers other than run code"; exit 1; }; \
    sed 's/return Ashr(left, right)/return Shr(left, right)/' "$$op/w.csharp" > "$$op/cs/Operators.cs"; refused "$$op/cs.planted" "$$op/ref" csrun; ran="$$ran C#"; \
  fi; \
  echo "packages: every operator a package can load (ground/package-operations.ck) is written, run and compared with run code over the edges of an int in $$ran, and a shift written as one that fills with zeros is found in each"; \
  fi; \
  wait $$typescript_job || { cat "$$work/typescript.out"; echo "packages: the TypeScript did not hold"; exit 1; }; cat "$$work/typescript.out"; \
  wait $$go || { cat "$$work/go.out"; echo "packages: the Go did not hold"; exit 1; }; cat "$$work/go.out"; \
  match_returns() { ( \
    if [ -f "$$1/addition.ck" ] && [ -f "$$2/addition.ck" ]; then \
      for d in "$$1" "$$2"; do \
        printf '"%s/addition.ck" open .reports * {.where .content,.why .arguments-id,.what .content,.how .call-number,.when .ordinal}\n' "$$d" | ./ck text nums/ask.ck > "$$d/matched" || exit 1; \
        test -s "$$d/matched" || exit 1; \
      done; \
      cmp "$$1/matched" "$$2/matched" || { echo "$$3 disagree on AnTT return evidence"; exit 1; }; \
    fi; \
  ); }; \
  match_returns "$$work/go/watched" "$$work/ts-observed" "Go and TypeScript" || exit 1; \
  match_returns "$$work/java-observed" "$$work/cs-observed" "Java and C#" || exit 1; \
  wait $$rust_job || { cat "$$work/rust.out"; echo "packages: the Rust did not hold"; exit 1; }; cat "$$work/rust.out"; \
  touch "$$work/counts"; if [ -n "$${PACKAGES_COUNTS_TO:-}" ]; then cp "$$work/counts" "$$PACKAGES_COUNTS_TO"; wait; exit 0; fi; \
  if [ -n "$$base" ] && [ -n "$$based" ]; then wait $$based 2> /dev/null || :; status=$$(cat "$$work/base.status" 2> /dev/null || echo unsaid); [ "$$status" = 0 ] || { tail -20 "$$work/base.out"; echo "packages: the run that counts $(BASE) ended with status $$status, and the lines above are all it said"; echo "packages: the counts of $(BASE) ($$short) were not asked: its packages did not hold under this check"; exit 1; }; \
    grep '^packages: .* counted under their own$$' "$$work/base.out" || :; \
    mkdir -p "$(BASE_COUNTS)"; cp "$$work/base.counts" "$(BASE_COUNTS)/$$counted.$$$$" && mv "$(BASE_COUNTS)/$$counted.$$$$" "$(BASE_COUNTS)/$$counted"; \
    b=0; ls -t "$(BASE_COUNTS)" | while IFS= read -r f; do b=$$((b + $$(wc -c < "$(BASE_COUNTS)/$$f"))); [ $$b -le $(BASE_COUNTS_BYTES) ] || rm -f "$(BASE_COUNTS)/$$f"; done; fi; \
  while read -r name n what; do \
    if [ -z "$$base" ]; then echo "packages: $$n $$what; $$held"; continue; fi; \
    m=$$(sed -n "s/^$$name \([0-9]*\) .*/\1/p" "$$work/base.counts"); [ -n "$$m" ] || { echo "packages: $(BASE) ($$short) did not count the $$what"; exit 1; }; \
    if [ "$$n" -gt "$$m" ]; then echo "packages: $$n $$what, $$((n - m)) more than the $$m of $(BASE) ($$short)"; exit 1; \
    elif [ "$$n" -lt "$$m" ]; then echo "packages: $$n $$what, $$((m - n)) fewer than the $$m of $(BASE) ($$short)"; \
    else echo "packages: $$n $$what, as many as in $(BASE) ($$short)"; fi; done < "$$work/counts"; \
  wait; \
  test "$$(cat "$$work/read-back")" = 'node #33' || { echo "the writer's BML read back: $$(head -c 300 "$$work/read-back")"; exit 1; }; \
  test "$$(cat "$$work/read-back.planted")" = 'node #32' || { echo "a constant changed in the writer's BML was not found when it was read back: $$(head -c 300 "$$work/read-back.planted")"; exit 1; }; \
  if $(packages_arm) && [ -z "$${PACKAGES_COUNTS_TO:-}" ]; then used=$$($(MAKE) -s ask Q="region(\"/ck.read.$$$$\") saved(\"walked-share\")" | awk -F'\t' '{print $$3}'); [ "$${used:-0}" -gt 0 ] || { echo "packages: the writer's BML was not read back by the reader's code ($${used:-none} uses by code)"; exit 1; }; fi; \
  echo "packages: the BML of the writer, as written here, read back into a syntax tree: its constant signatures are the nodes', and its integer and text recipes rebuilt from it answer as the originals; a constant changed in the BML is found"; \
  echo "packages: each package written in five languages, none faulting; each Java and C# names its own package and class, each Java documents every part, each TypeScript module exports"
endef

# Compare numeric references as strings. A shell number loses bits above 2^53.
BINDINGS_VALID = printf '%s\n' "$$numbered" | awk -F'\t' 'NF != 5 || $$1 == "-" || $$2 !~ /^[0-9]+$$/ || seen["e" $$2]++ || names["w" $$1]++ || length($$3) != 64 || length($$4) != 64 || $$3 $$4 ~ /[^0-9a-f]/ || ($$5 != "bound" && $$5 != "rebound") { print "invalid binding", $$1; bad=1 } END { exit bad || !NR }'
SETTLED_NUMBERED = snapshot=$$(printf '%s\n' $(SETTLED) | CK_MEMORY_BYTES=2147483648 ./ck text lens/derive.ck | ./ck text lens/binding-rows.ck) || { echo "binding derivation failed"; exit 1; }; \
  numbered="$$snapshot"; $(BINDINGS_VALID)

# Compare high-range references and the lexicon in both directions.
ASTRAY = { printf '%s\n' $(1); printf '%s\n' "$$numbered" | awk -F'\t' '{ print $$2 }'; } | ./ck text lens/astray.ck
WORDS_DERIVE = astray=$$($(call ASTRAY,lens/words.ck)) || { printf '%s\n' "$$astray" | head -3; echo "settled: the words were not held against the definitions"; exit 1; }; \
  test -z "$$astray" || { echo "a word of lens/words.ck names a missing definition, or a definition has a number no word names (word, name, number):"; printf '%s\n' "$$astray" | head -8; exit 1; }

# Check continuity, identical merge bytes in both directions and refusal without changing OURS.
# Check quoted targets and two builders minting from one base,
# one common word and one each whose ids
# begin with the same three bytes (probe.b242 and probe.b1766, one number when a minted number was those bytes). One branch is
# rebased onto the other through the driver make views names, and the lexicon it leaves holds every word of the base and each
# new word once, at the number minting its name alone gives it. $(1) of WORD_N makes a word's number.
WORD_N = \#47000000000000000$(1)
# Named through a variable, since make runs a recipe line that names MAKE even in a dry run.
MERGE_AGAIN = $(MAKE)
WORDS_PLANTED = mw=$(scratch_dir); trap 'rm -rf "$$mw"' EXIT; \
  peek=$$(printf '%s\n' "$$numbered" | awk -F'\t' '$$1 == "json.peek" { print $$2 }'); \
  printf '%s\n%s\n%s\n%s' lens/words.ck json.peek '\#5000000000000000001' '"json.peek"' | ./ck text lens/replace.ck lens/all.ck > "$$mw/planted.ck"; \
  moved=$$(./ck text lens/continuity.ck < "$$mw/planted.ck"); \
  test "$$moved" = "$$(printf 'json.peek\t5000000000000000001\t%s' "$$peek")" || { echo "settled: reassigned reference not identified: $$moved"; exit 1; }; \
  test "$$($(call ASTRAY,"$$mw/planted.ck"))" = "$$(printf 'word\tjson.peek\t5000000000000000001\nnumber\t-\t%s' "$$peek")" || { echo "settled: a word moved off its definition's number was not named with it"; exit 1; }; \
  view() { ./ck text lens/to-words.ck lens/all.ck < "$$1" | tr '\n' ' ' | tr -s ' '; }; \
  made() { printf '%s' "$$2" | ./ck text lens/to-nodes.ck lens/all.ck > "$$mw/$$1.ck"; }; \
  words() { made "$$1" "(bind lens.words {| (quote (list (lens.lexeme \"root\" root) $$2))})"; }; \
  merge() { cp "$$mw/$$2.ck" "$$mw/out.ck"; $(MERGE_AGAIN) --no-print-directory -s merge-nodes BASE="$$mw/$$1.ck" OURS="$$mw/out.ck" THEIRS="$$mw/$$3.ck" > "$$mw/said" 2>&1; }; \
  refused() { if merge $$1 $$2 $$3; then echo "settled: a merge that cannot stand was stored: $$4"; exit 1; fi; \
    cmp -s "$$mw/out.ck" "$$mw/$$2.ck" && tr '\n' ' '  < "$$mw/said" | tr -s ' ' | grep -qF -- "$$4" || { echo "settled: a refused merge changed OURS or did not name $$4:"; cat "$$mw/said"; exit 1; }; }; \
  a='(lens.lexeme "a" $(call WORD_N,01))'; b='(lens.lexeme "b" $(call WORD_N,02))'; c='(lens.lexeme "c" $(call WORD_N,03))'; d='(lens.lexeme "d" $(call WORD_N,04) "p")'; g='(lens.lexeme "g" $(call WORD_N,07))'; \
  m='(lens.lexeme "m" $(call WORD_N,22))'; n='(lens.lexeme "n" $(call WORD_N,21) "r")'; \
  ap='(lens.lexeme "a" $(call WORD_N,01) "aa")'; bp='(lens.lexeme "b" $(call WORD_N,02) "bb")'; \
  b2='(lens.lexeme "b" $(call WORD_N,12))'; dp='(lens.lexeme "d" $(call WORD_N,04) "p" "q")'; \
  words base "$$a $$b $$c $$d $$g"; words ours "$$n $$ap $$b $$c $$dp"; words theirs "$$m $$a $$bp $$c $$d $$g"; \
  merge base ours theirs || { echo "settled: two sides' word changes did not merge:"; cat "$$mw/said"; exit 1; }; \
  words want "$$n $$m $$ap $$bp $$c $$dp"; cmp "$$mw/out.ck" "$$mw/want.ck" || { echo "settled: a merge of the words lost a side's change: $$(view "$$mw/out.ck")"; exit 1; }; \
  merge base theirs ours || { echo "settled: two sides' word changes did not merge the other way round:"; cat "$$mw/said"; exit 1; }; \
  cmp "$$mw/out.ck" "$$mw/want.ck" || { echo "settled: a merge of the words the other way round lost a side's change: $$(view "$$mw/out.ck")"; exit 1; }; \
  words other "$$m (lens.lexeme \"a\" $(call WORD_N,31)) $$b $$c $$d $$g"; refused base ours other '(list "a" "changed two ways'; \
  words taken "(lens.lexeme \"m\" $(call WORD_N,21)) $$a $$b $$c $$d $$g"; refused base ours taken '"m" "one number with" "n"'; \
  words onto "(lens.lexeme \"m\" $(call WORD_N,01)) $$a $$b $$c $$d $$g"; refused base base onto '"m" "one number with" "a"'; \
  made chain '(seq (bind \#281474976710700 {| 7771234}) (bind \#281474976710701 {| (quote \#281474976710700)}) (bind \#281474976710702 {| (\#281474976710701)}) (bind \#281474976710703 {| (tuple (quote \#281474976710701) (\#281474976710702))}) (bind \#281474976710704 (lazy (tuple (quote \#281474976710700) $$0))) (bind \#281474976710705 {x | (\#281474976710704 x)}) (bind \#281474976710706 {| (quote (list \#281474976710700 \#281474976710702))}))'; \
  printf '%s\n' "$$mw/chain.ck" | ./ck text lens/derive.ck | ./ck text lens/binding-rows.ck > "$$mw/chain.rows"; \
  view "$$mw/chain.ck" | sed 's/7771234/7771235/' | ./ck text lens/to-nodes.ck lens/all.ck > "$$mw/edited.ck"; \
  printf '%s\n' "$$mw/edited.ck" | ./ck text lens/derive.ck | ./ck text lens/binding-rows.ck > "$$mw/edited.rows"; \
  awk -F'\t' 'NR==FNR { a["e" $$2]=$$0; next } { k="e" $$2; if(!(k in a) || (a[k]!=$$0)!=(k=="e281474976710700")) bad=1; delete a[k] } END {for(k in a) bad=1; exit bad || FNR!=7}' "$$mw/chain.rows" "$$mw/edited.rows" || { echo "editing a definition changed the meaning of its quoted identity"; exit 1; }; \
  made aliases '(seq (bind json.peek {| 3}) (bind json.digit? {| 3}))'; \
  made single '(bind json.peek {| 3})'; made empty '(list)'; \
  for f in single aliases; do printf '%s\n' "$$mw/$$f.ck" | ./ck text lens/derive.ck > "$$mw/$$f.env"; done; \
  delta() { printf '(list "%s" "%s")' "$$mw/$$1" "$$mw/$$2" | ./ck text lens/to-nodes.ck lens/all.ck > "$$mw/paths" && ./ck text nums/binding-delta.ck < "$$mw/paths" > "$$mw/delta"; }; \
  delta single.env aliases.env; view "$$mw/delta" | grep -qF '(list (nums.binding-change json.digit? nums.binding-added))' || { echo "alias addition lost"; exit 1; }; \
  delta aliases.env single.env; view "$$mw/delta" | grep -qF '(list (nums.binding-change json.digit? nums.binding-removed))' || { echo "alias removal lost"; exit 1; }; \
  delta aliases.env aliases.env; view "$$mw/delta" | grep -qF '(list))' || { echo "equal environments differ"; exit 1; }; \
  made through "(seq (step (read (file \"$$mw/outside.ck\"))) (bind json.peek {| (tuple (json.digit?) (quote start.read4))}))"; \
  printf '%s\n' json.peek json.digit? json.space? > "$$mw/reached"; \
  for n in 3 4; do \
    made outside "(seq (bind json.digit? {| (json.space?)}) (bind json.space? {| $$n}))"; \
    printf '%s\n' "$$mw/through.ck" | ./ck text lens/derive.ck > "$$mw/through.$$n"; \
    ./ck text lens/binding-rows.ck < "$$mw/through.$$n" | cut -f1 | cmp - "$$mw/reached"; \
  done; \
  delta through.3 through.4; view "$$mw/delta" | grep -qF '(list (nums.binding-change json.peek nums.binding-closure) (nums.binding-change json.digit? nums.binding-closure) (nums.binding-change json.space? nums.binding-body))' || { echo "an imported edit did not reach both callers"; exit 1; }; \
  made dangling "$$(view "$$mw/through.3" | sed 's/(list json.space?)/(list start.read4)/')"; \
  if delta dangling.ck through.3 || delta through.3 dangling.ck; then echo "an unresolved call passed as a quotation"; exit 1; fi; \
  made duplicate "$$(view "$$mw/aliases.env" | sed 's/json.digit?/json.peek/')"; \
  if delta duplicate.ck empty.ck || delta empty.ck duplicate.ck || delta chain.ck empty.ck; then echo "a duplicate reference or malformed environment passed"; exit 1; fi; \
  words gone "$$a $$c $$d $$g"; words moved "$$a $$b2 $$c $$d $$g"; refused base gone moved '(list "b" "changed two ways'; \
  refused base base moved '"b" "stable entry changed"'; refused base moved base '"b" "stable entry changed"'; refused base moved moved '"b" "stable entry changed"'; \
  words renamed "(lens.lexeme \"new.b\" $(call WORD_N,02)) $$a $$c $$d $$g"; merge base base renamed && cmp "$$mw/out.ck" "$$mw/renamed.ck" || exit 1; \
  made computed '(bind lens.words {| (seq yes (quote (list (lens.lexeme "root" root))))})'; refused base base computed 'words are not merged'; \
  made plainrow '(list "a" 3)'; refused base base plainrow 'words are not merged'; \
  words malformed "$$a $$b $$c $$d $$g (list \"a\" $(call WORD_N,31))"; refused base ours malformed 'words are not merged'; \
  words repeated "$$a $$b $$c $$d $$g $$a"; refused base base repeated 'written twice'; \
  words twice "$$a $$b $$c $$d $$g (lens.lexeme \"a\" $(call WORD_N,31))"; refused base ours twice 'written twice'; \
  p='"a-line-long-enough-to-stand-alone-in-the-view-of-a-file"'; q='"a-line-long-enough-to-stand-alone-in-the-view-of-a-file"'; made plain "(tuple 1 $$p 3 $$q 5)"; made near "(tuple 10 $$p 3 $$q 5)"; made far "(tuple 1 $$p 3 $$q 50)"; made held "(tuple 1 $$p 3 $$q 50 $(call WORD_N,99))"; made want "(tuple 10 $$p 3 $$q 50)"; \
  merge plain near far && test "$$(view "$$mw/out.ck")" = "$$(view "$$mw/want.ck")" || { echo "settled: two plain changes of a file did not merge:"; cat "$$mw/said"; exit 1; }; \
  refused plain near held '$(call WORD_N,99)'; \
  g="$$mw/git"; mkdir -p "$$g/lens"; cp "$$mw/base.ck" "$$g/lens/words.ck"; echo 'lens/words.ck merge=words' > "$$g/.gitattributes"; \
  at() { git -C "$$g" -c user.name=builder -c user.email=builder@invalid "$$@" > /dev/null 2>&1; }; \
  minted() { printf '%s\n%s' "$$g/lens/words.ck" "$$1" | ./ck text lens/mint.ck > "$$mw/minted" && cp "$$mw/minted" "$$g/lens/words.ck" && at commit -qam "$$1"; }; \
  at init -q; at checkout -qb main; git -C "$$g" config merge.words.driver "at=\$$PWD; cd $(CURDIR) && $(MERGE_AGAIN) -s merge-nodes BASE=\$$at/%O OURS=\$$at/%A THEIRS=\$$at/%B"; \
  at add -A; at commit -qm base; at checkout -qb other; minted 'probe.b242 same.word'; at checkout -q main; minted 'probe.b1766 same.word'; \
  at checkout -q other; at rebase main || { echo "settled: a branch whose builder minted words was not rebased onto one that minted others"; exit 1; }; \
  pairs() { grep -o '"[a-z0-9.]*" [\#a-z0-9]*' | LC_ALL=C sort | tr '\n' ' '; }; \
  alone=$$({ ./ck text lens/to-words.ck lens/all.ck < "$$mw/base.ck"; for w in probe.b242 probe.b1766 same.word; do printf '%s\n%s' "$$mw/base.ck" "$$w" | ./ck text lens/mint.ck | ./ck text lens/to-words.ck lens/all.ck | grep -F "\"$$w\""; done; } | pairs); \
  test "$$(./ck text lens/to-words.ck lens/all.ck < "$$g/lens/words.ck" | pairs)" = "$$alone" || { echo "settled: two builders' minted words met or moved in a rebase: $$(view "$$g/lens/words.ck")"; exit 1; }

# Reconstruct binding versions, check uniqueness and verify references beside the ground flows.
# Deriving takes most of a minute of one core, so a tree that held is noted under the digest of ck, every node file, the list
# SETTLED and these recipes, beside the kept kinds, and is not derived again while they are as they were.
# Check the prior allocation even on a cache hit. A matching current lexicon and
# current graph alone cannot detect a coordinated rewrite of both.
IDENTITY_BASE ?= $(BASE)
binding-continuity: ck
	@set -e; $(SAID) base=$$(git rev-parse -q --verify "$(IDENTITY_BASE)^{commit}" 2>/dev/null || true); \
	  if [ -n "$$base" ]; then \
	    work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
	    git show "$$base:lens/words.ck" > "$$work/prior"; \
	    ./ck text lens/continuity.ck < "$$work/prior" > "$$work/moved" || { head -c 240 "$$work/moved"; exit 1; }; \
	    if [ -s "$$work/moved" ]; then echo "settled: existing names changed identity since $$base (word, previous entry, current entry)"; cat "$$work/moved"; exit 1; fi; \
	  elif [ "$(IDENTITY_BASE)" != origin/main ]; then echo "settled: could not resolve $(IDENTITY_BASE)"; exit 1; \
	  else echo "settled: no prior revision $(IDENTITY_BASE) available to compare"; fi

.PHONY: binding-continuity
settled-held: ck binding-continuity
	@set -e; $(SAID) key=$$({ $(KINDS_KEY); echo '$(SETTLED)'; shasum -a 256 Makefile ground/checks/packages.mk; } | shasum -a 256 | cut -c1-64); kept="$(KINDS_KEPT)/settled.$$key"; \
	  if [ -f "$$kept" ]; then touch "$$kept"; echo "settled: stable references have unique bindings and complete digests (as derived before at this content)"; exit 0; fi; \
	  $(SETTLED_NUMBERED); $(WORDS_DERIVE); \
	  stale=$$({ printf '%s\n' 'saved("words-lacking")'; $(NODE_FILES) | grep -v '^nums/kinds.ck$$'; } | ./ck text nums/ask.ck | $(STALE_NUMBERS)); \
	  test -z "$$stale" || { echo "a stored file holds a number no word names, which a word held before it moved:"; printf '%s\n' "$$stale" | head -8; exit 1; }; \
	  $(WORDS_PLANTED); \
	  mkdir -p "$(KINDS_KEPT)"; : > "$$kept"; echo "settled: stable references have unique bindings and complete digests"

# Compare complete environments from the same start, independent of a previous lane's compiled image.
settled-hosts: ck
	@set -eu; $(SAID) $(ends_started); d=$(scratch_dir); trap 'ends $$$$; rm -rf "$$d"' EXIT; work="$$d"; ran=; jobs=; \
	  [ "$$(uname -s)" = Darwin ] || { echo "settled hosts: one processor on this host, nothing to derive beside it: not run"; exit 0; }; \
	  for cpu in arm64 x86_64; do arch -$$cpu /usr/bin/true 2>/dev/null || continue; \
	    ( $(darwin_test_runner); \
	      export CK_IMAGES="$$d/images.$$cpu"; mkdir "$$CK_IMAGES"; $(call begun,"$$CK_IMAGES"); \
	      printf '%s\n' $(SETTLED) | CK_MEMORY_BYTES=2147483648 "$$runner" text lens/derive.ck > "$$d/rows.$$cpu" || { head -3 "$$d/rows.$$cpu"; echo "settled hosts: $$cpu did not derive SETTLED"; exit 1; }; \
	      "$$runner" text lens/binding-rows.ck < "$$d/rows.$$cpu" > "$$d/view.$$cpu"; test -s "$$d/view.$$cpu"; LC_ALL=C sort "$$d/view.$$cpu" > "$$d/sorted.$$cpu") & \
	    jobs="$$jobs $$!"; ran="$$ran $$cpu"; done; \
	  for job in $$jobs; do wait "$$job"; done; \
	  set -- $$ran; [ $$# -gt 1 ] || { echo "settled hosts: one processor runs here, nothing to derive beside it: not run"; exit 0; }; \
	  differ() { LC_ALL=C join -a 1 -a 2 -e missing -o 0,1.2,1.3,1.4,1.5,2.2,2.3,2.4,2.5 -t "$$(printf '\t')" "$$d/sorted.$$1" "$$d/sorted.$$2" | \
	    awk -F'\t' 'function show(rank,field,a,b) { print rank, $$1 " (" field " " a "/" b ")" } \
	      $$2 == "missing" || $$6 == "missing" { show(5,"entry",$$2,$$6); next } \
	      "e" $$2 != "e" $$6 { show(1,"reference",$$2,$$6); next } \
	      $$3 != $$7 { show(2,"body",$$3,$$7); next } \
	      $$5 != $$9 { show(3,"status",$$5,$$9); next } \
	      $$4 != $$8 { show(4,"meaning",$$4,$$8) }' | sort -s -k1,1 | cut -d' ' -f2-; }; \
	  cmp -s "$$d/sorted.$$1" "$$d/sorted.$$2" || { echo "settled hosts: $$1 and $$2 differ in references or digests for $$(differ "$$1" "$$2" | head -4 | tr '\n' ' ')($$(differ "$$1" "$$2" | wc -l | tr -d ' ') in all)"; exit 1; }; \
	  cmp "$$d/rows.$$1" "$$d/rows.$$2" || { echo "settled hosts: complete environments differ, including edge lists and order"; exit 1; }; \
	  echo "settled hosts: $$1 and $$2 reconstruct matching references and digests for all $$(wc -l < "$$d/sorted.$$1" | tr -d ' ') definitions of SETTLED"

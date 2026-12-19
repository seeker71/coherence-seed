# The field

Every resource that does work for the body can say what it did in one shared place, and every cell can say
what it wants to hear. That place is the field: a published region (`spec/framebuffer.md`) held by
`field/hold.ck`. Any process of this host maps it and reads its cells in place, by query, with nothing
copied; a writer adds a row by asking the run (Asking a running program).

## Where cells find each other

The field has one address on a host, the same for every session: the region `/ck.field` (`FIELD` in the
Makefile), so nobody needs a file or a message from another session to find it. A cell that tells an
interest or an event is known by the name it gives there, and `make -s field-who` lists every cell the
field has heard from, what it wants and what it said. The processes of the bootstrap stand in `/ck.seen`
(`make -s fb DO=list`), so a cell can also find each running program and read its own cells.

The kernel under `coherence-kernel` keeps its own shared names on the same host: `/fg-roster` lists the
names that publish frames with the time each last spoke, `/fg-field<version>-<letter>` is its shared
field store, and `/fg-bus1` is the ring every kernel appends its stage moments to. Both bodies use the host's
shared memory under the user who made it (mode 0600).

`/fg-roster` is the one roster both bodies register in. It is 511 slots of 128 bytes after a head of 64:
a name of at most 119 bytes ending in a zero, and at byte 120 the wall clock in milliseconds when that name
last spoke. `field/roster.ck` reads and writes it in Form through the share package's words:
`(field.roster-say name)` takes the slot holding that name, or the first empty one, writes the name and the
time, and answers the slot; `(field.roster)` answers every name with its time. Where no roster stands, both
answer nothing found (`no`, an empty list), and the field opens all the same. The field registers
`/ck.field` when it opens and speaks again every two seconds or so while it stands, so a reader that judges
a name silent after a few of its cadences sees it living. `make -s field-roster` lists the roster from a
shell.

This was checked against the kernel itself, on a Linux host with `fkwu` built from `runtime/fkwu-uni.c`: the
name `/fg-test-cell`, registered by `gift_roster_register`, was read by `(field.roster)` with its time, and
`/ck.field`, written by `field.roster-say`, was read by `gift_roster_names()` with the time it last spoke,
a second old and rising.

## The two records

| Record | Parts | Meaning |
| --- | --- | --- |
| `field.event` | `writer` `kind` `topic` `gives` `costs` `at` | a resource tells what it did: who, what kind of moment (`gave` by default), the topic it is about, a node of what it gives, a list of what it spent as `(list resource amount)` rows, and the clock when it was told |
| `field.interest` | `cell` `topic` `reach` | a cell tells what it wants to hear: a topic, a prefix ending in `*`, or `*` for everything, and whether it listens on this host (`local`) or from beyond it (`remote`) |

What a resource spends is its own to name: `gpu-ms`, `cpu-ms`, `ram-bytes`, `net-bytes` for a local
recipe or model, `tokens` or `usd-micro` for a paid one. The field keeps the rows as given.

`field/field.ck` binds the four recipes: `(field.say writer kind topic gives costs)` adds an event to the
cell `"field"` of the run it is called in, `(field.want cell topic reach)` adds an interest to
`"field.interest"`, `(field.welcome? interest event)` says whether the interest welcomes the event, and
`(field.heard cell)` answers every event some interest of that cell welcomes, in the order told. A
program that loads `field/field.ck` keeps its own field in its own region the same way.

## From a shell, a session or a script

```sh
make -s field                                        # opens the field, or names the one standing
make -s field-want CELL=lark TOPIC='model.*'         # REACH=local by default
make -s field-say WRITER=qwen TOPIC=model.reply GIVES='"a reply"' COSTS='(list (list "gpu-ms" 820))'
make -s field-hear CELL=lark                         # the events lark's interests welcome
make -s field-who                                    # who wants what, who said what
make ask Q='region("/ck.field") cell("field") * {.writer, .topic, .costs}'
make -s field-close
```

A sibling session on this host, local or in a terminal, takes part the same way: it tells its interests
once with `field-want` and tells each piece of work with `field-say`. GIVES and COSTS are Form words;
the three texts lose their quotes, backslashes and control bytes.

## How it is known

The last part of `ground/cells.ck`, beside the cells it rests on, holds `field.welcome?` against a second
matcher written with `pack` over every pattern and topic of up to two letters from `a` and `b`, with and
without a trailing star: 98 cases, none differs (an exact-only matcher differs at 17 of them). Then three
events, one told in a branch that fails, and three interests: the cell that wants `model.*` hears both
model events, since a fail does not take back what was told, and the first is the same node that was
told; the cell that wants `weather` hears none, the cell that wants `*` hears all three, and a cell with
no interest hears none.

What is not there yet is the gap `field-carry` of `floor/records.ck`: a member of a named substrate
handing an event's handle to each lane that wants it, a mesh topic for cells on other hosts, interests on
the shape of what is given, withdrawing an interest, giving back what everyone has heard.

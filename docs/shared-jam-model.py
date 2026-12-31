"""Tries every order of events when songs are sent during a jam (docs/shared-listening.md, section 3.7).

    python3 docs/shared-jam-model.py          # every case, side by side

A host and two guests play three songs. Each song belongs to one of them and travels from its owner to the host, and
from the host to the others. The host starts a song when everybody has it, or when it has waited long enough.
Guests can skip, get stuck (nothing reaches them any more) and leave. A case says who owns the songs, and how often
each guest may skip, get stuck and leave. A song arrives as a whole.

The waiting time is only allowed to run out when somebody who is here is stuck. So if the music hangs without that,
or a song starts too early, it shows. The music hangs when only a key press or someone leaving could still help.
Only the song that plays and the one after it are sent.

Not in here: time, pausing, seeking, parts of a song, a song that two people own, a short loss of the connection,
the host leaving. shared-listening-model.py is about who presses what when.
"""
import sys
from collections import deque, namedtuple
from concurrent.futures import ProcessPoolExecutor

SONGS, HOST = 3, 2
# Who owns the three songs (0 and 1 are guests, 2 is the host), then what each guest may do: skip, get stuck, leave.
CASES = (
    ((2, 0, 1), ((1, 0, 0), (1, 0, 0))),
    ((0, 1, 2), ((1, 0, 1), (0, 0, 0))),
    ((0, 1, 0), ((0, 0, 1), (0, 0, 1))),
    ((0, 0, 1), ((1, 0, 0), (0, 1, 0))),
    ((0, 1, 2), ((0, 0, 0), (0, 1, 1))),
    ((2, 1, 0), ((0, 1, 1), (1, 0, 0))),
)
RULES = dict(
    ready_names_song=True,       # "I have song 2", not "I am ready"
    leaving_is_looked_at=True,   # when someone leaves, the host looks again whether it can start
    owner_takes_songs=True,      # the leaver's songs go out of the queue, also those that have arrived
    waiting_has_an_end=True,
    leaving_ends_the_sending=True,  # what still arrives after leaving is thrown away
)

# What people do, and cannot be counted on.
BY_CHOICE = (" leaves", " is stuck")

# `song` is SONGS when all is done. `ready` is who has said to have the song that is waited for.
Host = namedtuple("Host", "rev song started has ready gone")
Guest = namedtuple("Guest", "here stuck view has told down up budget")
World = namedtuple("World", "host guests")


def tell(w):
    v = (w.host.rev, w.host.song, w.host.started)
    return w._replace(guests=tuple(g._replace(down=g.down + (("state", v),)) if g.here else g for g in w.guests))


def next_song(h, owners, rules, first):
    """The first song from here on whose owner is here. The current song may also go on if the host has all of it."""
    s = first
    while s < SONGS and rules["owner_takes_songs"] and owners[s] in h.gone and not (s == h.song and s in h.has): s += 1
    return s


def go(w, owners, rules, first):
    s = next_song(w.host, owners, rules, first)
    # Looks at once: when nobody else is left, nobody will say that they are ready.
    return look(tell(w._replace(host=w.host._replace(rev=w.host.rev + 1, song=s, started=False, ready=frozenset()))))


def look(w):
    """Starts the song if everybody who is here has it."""
    h = w.host
    if h.song == SONGS or h.started or h.song not in h.has: return w
    if any(g.here and i not in h.ready for i, g in enumerate(w.guests)): return w
    return tell(w._replace(host=h._replace(rev=h.rev + 1, started=True)))


def steps(w, owners, rules):
    h = w.host
    def guest(w, i, **k): return w._replace(guests=tuple(g._replace(**k) if j == i else g for j, g in enumerate(w.guests)))
    if h.song < SONGS:
        if h.started: yield "the song ends", go(w, owners, rules, h.song + 1)
        elif rules["waiting_has_an_end"] and any(g.here and g.stuck for g in w.guests):
            yield "the host has waited long enough", tell(w._replace(host=h._replace(rev=h.rev + 1, started=True)))
    for s in range(h.song, min(h.song + 2, SONGS)):
        o = owners[s]
        if s not in h.has and o != HOST and w.guests[o].here and not w.guests[o].stuck:
            yield f"song {s} reaches the host", look(w._replace(host=h._replace(has=h.has | {s})))
    for i, g in enumerate(w.guests):
        if g.down:
            (kind, what), rest = g.down[0], g.down[1:]
            if kind == "song":
                if g.here or not rules["leaving_ends_the_sending"]:
                    yield f"song {what} reaches guest {i}", guest(w, i, down=rest, has=g.has | {what})
                else: yield f"song {what} is thrown away by guest {i}", guest(w, i, down=rest)
            elif g.here: yield f"guest {i} hears state {what}", guest(w, i, down=rest, view=what)
            else: yield f"guest {i} throws away a state", guest(w, i, down=rest)
        if not g.here: continue
        sent = {what for kind, what in g.down if kind == "song"}
        for s in range(h.song, min(h.song + 2, SONGS)):
            if s in h.has and s not in g.has and s not in sent and not g.stuck:
                yield f"the host sends song {s} to guest {i}", guest(w, i, down=g.down + (("song", s),))
        song = g.view[1]
        if song in g.has and g.told != song:
            yield f"guest {i} says it has song {song}", guest(w, i, up=g.up + (("ready", song),), told=song)
        skip, stuck, leave = g.budget
        if skip and song < SONGS:
            yield f"guest {i} skips song {song}", guest(w, i, up=g.up + (("skip", song),), budget=(skip - 1, stuck, leave))
        if stuck and not g.stuck: yield f"guest {i} is stuck", guest(w, i, stuck=True, budget=(skip, 0, leave))
        if g.up:
            (kind, s), n = g.up[0], guest(w, i, up=g.up[1:])
            if kind == "skip": n = go(n, owners, rules, s + 1) if s == h.song else n
            elif s == h.song or not rules["ready_names_song"]:
                n = look(n._replace(host=h._replace(ready=h.ready | {i})))
            yield f"the host handles {kind} {s} of guest {i}", n
        if leave:
            own = frozenset(s for s in range(SONGS) if owners[s] == i)
            n = guest(w, i, here=False, has=own, up=(), budget=(0, 0, 0))
            n = n._replace(host=h._replace(gone=h.gone | {i}, ready=h.ready - {i}))
            if h.song < SONGS and next_song(n.host, owners, rules, h.song) != h.song: n = go(n, owners, rules, h.song + 1)
            elif rules["leaving_is_looked_at"]: n = look(n)
            yield f"guest {i} leaves", n


def wrong(before, line, w, owners):
    h = w.host
    if h.started and not before.host.started:
        here = [g for g in w.guests if g.here]
        if owners[h.song] in h.gone and before.host.song != h.song: return "a song starts after its owner has left"
        if h.song not in h.has and not any(h.song in g.has for g in here): return "a song starts that nobody here has"
        if "waited" not in line and any(h.song not in g.has for g in here): return "a song starts before everybody has it"
    for i, g in enumerate(w.guests):
        if not g.here and any(owners[s] != i for s in g.has): return "someone who left has a song of another"
    return None


def search(rules, owners, budgets):
    guests = tuple(Guest(True, False, (0, 0, False), frozenset(s for s in range(SONGS) if owners[s] == i), None, (), (), b)
                   for i, b in enumerate(budgets))
    start = World(Host(0, 0, False, frozenset(s for s in range(SONGS) if owners[s] == HOST), frozenset(), frozenset()), guests)
    came, todo = {start: None}, deque([start])

    def story(w, *end):
        lines = []
        while came[w]:
            w, line = came[w]
            lines.append(line)
        return lines[::-1] + list(end)

    while todo:
        w = todo.popleft()
        moved = False
        for line, n in steps(w, owners, rules):
            moved = moved or not line.endswith(BY_CHOICE) and ' skips ' not in line
            fault = wrong(w, line, n, owners)
            if fault: return len(came), fault, story(w, line)
            if n not in came:
                came[n] = (w, line)
                todo.append(n)
        if not moved:
            if w.host.song < SONGS: return len(came), "the music hangs for ever", story(w)
            if any(g.here and g.view[0] != w.host.rev for g in w.guests): return len(came), "a guest missed something", story(w)
    return len(came), None, []


def job(j):
    """One case with all rules, or one rule left out until a case shows what that does."""
    off, cases = j
    done = []
    for case in cases:
        done.append((case, *search({k: k != off for k in RULES}, *case)))
        if done[-1][2]: break
    return off, done


if __name__ == "__main__":
    good = True
    with ProcessPoolExecutor() as pool:
        for off, done in pool.map(job, [(None, (case,)) for case in CASES] + [(off, CASES) for off in RULES]):
            for case, states, fault, story in done:
                print(f"{'all rules' if off is None else 'without ' + off}, {case}: {states} states, {fault or 'nothing wrong'}", flush=True)
                for line in story: print("   ", line)
            # The rules must hold in every case, and leaving any of them out must go wrong in one.
            good = good and (done[-1][2] is None) == (off is None)
    sys.exit(not good)

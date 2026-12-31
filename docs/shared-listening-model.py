"""Tries every order of events in a small version of the shared listening protocol (docs/shared-listening.md, section 3.6).

    python3 docs/shared-listening-model.py          # every case, side by side

One host and two guests, and three songs, which can also end by themselves. A case says how often each guest may
press a key and lose its connection. A lost connection throws away what was on its way to the guest, but a request
on its way to the host may still arrive, late, or never. After joining again a guest may repeat its last request,
since it cannot know whether that arrived.

The two guests are interchangeable, so in a story that is printed "guest 0" and "guest 1" can trade places.

Not in here: time, clocks, sound, joining with a code, changes to the queue, the host leaving.
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from collections import deque, namedtuple

SONGS = 3
# (presses, lost connections) that each of the two guests has.
CASES = (((2, 0), (2, 0)), ((1, 1), (1, 1)), ((2, 1), (0, 0)), ((2, 1), (1, 0)))

# What the host decides: how often it did, which song, playing or not.
View = namedtuple("View", "rev song playing")
# `down` is what the host sent and `up` what the guest asked, both in order.
Guest = namedtuple("Guest", "on view down up presses drops last")
World = namedtuple("World", "host guests late")

RULES = dict(skip_names_song=True, pause_is_a_wish=True, whole_state_on_join=True)


def change(g, **k): return g._replace(**k)
def put(t, i, x): return t[:i] + (x,) + t[i + 1:]


def tell(guests, view):
    return tuple(change(g, down=g.down + (view,)) if g.on else g for g in guests)


def decide(w, ask, rules):
    """The host handles one request. Gives the new world, and what was wrong with it."""
    kind, seen, wish = ask
    h = w.host
    if kind == "skip":
        if rules["skip_names_song"] and seen != h.song: return w, None
        if h.song == SONGS: return w, None
        new = View(h.rev + 1, h.song + 1, h.playing)
        wrong = None if seen == h.song else f"song {h.song} was skipped by someone who was looking at song {seen}"
    else:
        value = wish if rules["pause_is_a_wish"] else not h.playing
        wrong = None if value == wish else f"asked for playing={wish}, got playing={value}"
        if value == h.playing: return w, wrong
        new = View(h.rev + 1, h.song, value)
    return w._replace(host=new, guests=tell(w.guests, new)), wrong


def steps(w, rules):
    h = w.host
    if h.playing and h.song < SONGS:
        new = View(h.rev + 1, h.song + 1, True)
        yield "song ends", w._replace(host=new, guests=tell(w.guests, new)), None
    for i, g in enumerate(w.guests):
        def with_guest(**k): return w._replace(guests=put(w.guests, i, change(g, **k)))
        if g.on:
            if g.presses:
                for ask in (("skip", g.view.song, None), ("pause", g.view.song, not g.view.playing)):
                    yield f"guest {i} asks {ask}", with_guest(up=g.up + (ask,), presses=g.presses - 1, last=ask), None
            if g.down:
                wrong = None if g.down[0].rev >= g.view.rev else "a guest went back to an older state"
                yield f"guest {i} hears {g.down[0]}", with_guest(view=g.down[0], down=g.down[1:]), wrong
            if g.up:
                after, wrong = decide(with_guest(up=g.up[1:]), g.up[0], rules)
                yield f"host handles {g.up[0]} of guest {i}", after, wrong
            if g.drops:
                lost = with_guest(on=False, down=(), up=(), drops=g.drops - 1)
                yield f"guest {i} loses the connection", lost._replace(late=tuple(sorted(w.late + g.up, key=repr))), None
        else:
            down = (h,) if rules["whole_state_on_join"] else ()
            yield f"guest {i} is back", with_guest(on=True, down=down, last=None), None
            if g.last:
                yield f"guest {i} is back and repeats {g.last}", with_guest(on=True, down=down, up=(g.last,), last=None), None
    for i, ask in enumerate(w.late):
        rest = w._replace(late=w.late[:i] + w.late[i + 1:])
        yield f"late {ask} is lost", rest, None
        after, wrong = decide(rest, ask, rules)
        yield f"host handles late {ask}", after, wrong


def quiet(w): return not w.late and all(g.on and not g.down and not g.up for g in w.guests)


def search(rules, case):
    first = View(0, 1, True)
    start = World(first, tuple(Guest(True, first, (), (), presses, drops, None) for presses, drops in case), ())
    came, todo, back, calm = {start: None}, deque([start]), {}, []

    def story(w, *end):
        lines = []
        while came[w]:
            w, line = came[w]
            lines.append(line)
        return lines[::-1] + list(end)

    while todo:
        w = todo.popleft()
        if quiet(w):
            calm.append(w)
            if any(g.view != w.host for g in w.guests):
                return len(came), "all is quiet, but a guest does not have the host's state", story(w)
        for line, n, wrong in steps(w, rules):
            # Two guests that swap places are the same case.
            n = n._replace(guests=tuple(sorted(n.guests, key=repr)))
            if wrong: return len(came), wrong, story(w, line)
            back.setdefault(n, []).append(w)
            if n not in came:
                came[n] = (w, line)
                todo.append(n)
    # From everywhere it must be possible to come to rest, or the check above says little.
    seen, todo = set(calm), deque(calm)
    while todo:
        for p in back.get(todo.popleft(), ()):
            if p not in seen: seen.add(p); todo.append(p)
    if len(seen) != len(came): return len(came), "some states never come to rest", []
    return len(came), None, []


def job(j):
    off, case = j
    return j, search({k: k != off for k in RULES}, case)


if __name__ == "__main__":
    jobs = [(off, case) for off in (None, *RULES) for case in CASES]
    found = set()
    with ProcessPoolExecutor() as pool:
        for (off, case), (states, wrong, story) in pool.map(job, jobs):
            name = "all rules" if off is None else f"without {off}"
            print(f"{name}, {case}: {states} states, {wrong or 'nothing wrong'}", flush=True)
            if wrong and off not in found:
                for line in story: print("   ", line)
            if wrong: found.add(off)
    # The rules must hold in every case, and leaving any of them out must go wrong in at least one.
    sys.exit(found != set(RULES))

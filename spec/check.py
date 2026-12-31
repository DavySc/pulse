"""Checks Jam.tla with TLC: some small jams with all rules, and then each rule left out, which must go wrong.

    python3 spec/check.py            # needs Java; fetches TLC the first time

Everything it says holds for these sizes only: every order of events, but with two guests and a few key presses.
"""
import hashlib, os, re, subprocess, sys, tempfile, time, urllib.request
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
JAR = os.environ.get("TLC_JAR", os.path.join(tempfile.gettempdir(), "tla2tools-1.7.4.jar"))
URL = "https://github.com/tlaplus/tlaplus/releases/download/v1.7.4/tla2tools.jar"
SHA256 = "936a262061c914694dfd669a543be24573c45d5aa0ff20a8b96b23d01e050e88"
SAFE = "OnlyOwnOutside HostOnlyOwnAfter OnlyWhatIsQueued OwnersAreThere PlaysWhatIsThere NoIdleWaiting NothingBad".split()
LIVE = "NeverHangs AllAgree EndIsTheEnd".split()


def case(owners, queue, late=(), asks=(), breaks=(), leave=(), stick=(), end=False):
    s = lambda x: "{" + ", ".join('"%s"' % i for i in x) + "}"
    return dict(Songs="1..%d" % len(owners), Owners="<<%s>>" % ", ".join(s(o) for o in owners),
                FirstQueue="<<%s>>" % ", ".join(map(str, queue)), Late=s(late), Press1=s(asks), Break1=s(breaks),
                MayLeave=s(leave), MayStick=s(stick), MayEnd=str(end).upper())


H, A, B = "host", "a", "b"
CASES = {
    "two people press": case([[H], [A]], [1, 2], asks=[A, B]),
    "leaving": case([[A], [B], [H]], [1, 2, 3], leave=[A, B]),
    "a song that two have": case([[A, B], [A]], [2, 1], leave=[A, B], breaks=[B]),
    "a connection breaks": case([[H], [A]], [1, 2], breaks=[A, B]),
    "pressing, and then the connection breaks": case([[H], [A]], [1, 2], asks=[A], breaks=[A]),
    "someone else presses when it breaks": case([[H], [A]], [1, 2], asks=[B], breaks=[A]),
    "stuck": case([[A], [H]], [1, 2], stick=[A, B], leave=[A]),
    "coming late": case([[H], [B]], [1, 1], late=[B], asks=[B], leave=[B]),
    "the host ends it": case([[A], [H]], [1, 2], leave=[A], breaks=[B], end=True),
}
# Each rule, and where it should show what it is for.
RULES = {
    "skip names the entry": "two people press",
    "a request says what should be": "two people press",
    "whoever is back is told all": "a connection breaks",
    "ready names the entry": "two people press",
    "ready is said again when back": "a connection breaks",
    "waiting has an end": "stuck",
    "looks again when someone goes": "leaving",
    "a song goes with its owner": "leaving",
    "what comes after leaving is thrown away": "leaving",
    "what is not in the queue any more is thrown away": "leaving",
    "what the host lacks is passed over": "stuck",
}


def run(name, off, live):
    with tempfile.TemporaryDirectory() as d:
        c = CASES[name]
        with open(os.path.join(d, "MC.tla"), "w") as f:
            f.write("---- MODULE MC ----\nEXTENDS Jam\n" + "".join("c%s == %s\n" % kv for kv in c.items()) + "====\n")
        with open(os.path.join(d, "MC.cfg"), "w") as f:
            f.write("SPECIFICATION Spec\nCHECK_DEADLOCK FALSE\nCONSTANTS\n Guests = {\"a\", \"b\"}\n Off = \"%s\"\n" % off)
            f.write("".join(" %s <- c%s\n" % (k, k) for k in c))
            f.write("INVARIANTS %s\n" % " ".join(SAFE) + ("PROPERTIES %s\n" % " ".join(LIVE) if live else ""))
        with open(os.path.join(HERE, "Jam.tla")) as f, open(os.path.join(d, "Jam.tla"), "w") as g:
            g.write(f.read())
        began = time.time()
        out = subprocess.run(["java", "-XX:+UseParallelGC", "-Xmx3g", "-cp", JAR, "tlc2.TLC", "-workers", "2", "-lncheck", "final", "MC"],
                             cwd=d, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True).stdout
    states = re.findall(r"([\d,]+) distinct states found", out)
    fault = re.search(r"Invariant (\w+) is violated|Temporal properties were violated", out)
    if "No error has been found" in out: fault = None
    elif fault: fault = (fault.group(1) or "a liveness property") + "".join(set(re.findall(r'bad = ("[^"]+")', out)))
    else: fault = "TLC BROKE OFF\n" + "\n".join(x for x in out.splitlines() if "rror" in x or "line" in x)[:1500]
    return name, off, fault, states[-1] if states else "?", time.time() - began, out


def main():
    if not os.path.exists(JAR):
        urllib.request.urlretrieve(URL, JAR)
    if hashlib.sha256(open(JAR, "rb").read()).hexdigest() != SHA256:
        sys.exit("this is not the TLC that was meant: " + JAR)
    only = sys.argv[1:]
    jobs = [(n, "") for n in CASES] + [(n, r) for r, n in RULES.items()]
    if only == ["rules"]: jobs = [j for j in jobs if j[1]]
    elif only: jobs = [j for j in jobs if j[0] in only or j[1] in only]
    good = True
    with ThreadPoolExecutor(2) as pool:
        for name, off, fault, states, took, out in pool.map(lambda j: run(*j, True), jobs):
            fine = (fault is None) == (off == "") and "BROKE" not in (fault or "")
            good = good and fine
            print("%s  %s: %s, %s states, %.0f s" % ("ok " if fine else "NOT OK", "without '%s' (%s)" % (off, name) if off else name,
                                                    fault or "all holds", states, took), flush=True)
            if not fine or os.environ.get("TRACE"):
                print("\n".join(re.findall(r"^State \d+: .*|^Back to.*", out, re.M)))
    sys.exit(not good)


main()

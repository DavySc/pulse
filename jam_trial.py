# Runs the trial of jam_trial.blood in several ways at once, and tells how far apart the two listeners were.
# python jam_trial.py PROGRAM
import bisect, os, random, socket, subprocess, sys, tempfile, threading, time

PROGRAM = os.path.abspath(sys.argv[1])
SECONDS = 45


class Line:
    """A network line between the two: `there` and `back` ms, `shake` ms at random on top, and a top speed."""

    def __init__(self, port, to, there, back, shake, mbit):
        self.door = socket.create_server(("127.0.0.1", port))
        self.to, self.there, self.back, self.shake, self.mbit = to, there, back, shake, mbit
        threading.Thread(target=self.serve, daemon=True).start()

    def serve(self):
        while True:
            a, _ = self.door.accept()
            b = socket.create_connection(("127.0.0.1", self.to))
            for x in (a, b):
                x.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
            self.carry(a, b, self.there)
            self.carry(b, a, self.back)

    def carry(self, a, b, delay):
        queue, lock = [], threading.Condition()

        def take():
            free = 0
            while True:
                try:
                    d = a.recv(8192)
                except OSError:
                    d = b""
                now = time.perf_counter()
                free = max(free, now) + len(d) * 8 / (self.mbit * 1e6)
                due = free + (delay + random.uniform(0, self.shake)) / 1000
                with lock:
                    queue.append((max(due, queue[-1][0] if queue else 0), d))
                    lock.notify()
                if not d:
                    return
                # No more on its way than a real line would hold.
                time.sleep(max(0, free - now - 0.05))

        def give():
            while True:
                with lock:
                    while not queue:
                        lock.wait()
                    due, d = queue.pop(0)
                time.sleep(max(0, due - time.perf_counter()))
                try:
                    if not d:
                        return b.shutdown(socket.SHUT_WR)
                    b.sendall(d)
                except OSError:
                    return

        for f in (take, give):
            threading.Thread(target=f, daemon=True).start()


def read(out):
    points, last = [], {}
    for line in out.splitlines():
        w = line.split()
        if w and w[0] == "P":
            points.append((int(w[1]) / 1e9, int(w[2]) / 1000 / 44.1, int(w[3]) / 1e6 if len(w) > 3 else 0))
        elif w and w[0] == "size":
            last = dict(zip(w[::2], w[1::2]))
    return points, last


def run(name, port, song, mode, line, limit, results):
    host = subprocess.Popen([PROGRAM, "host", str(port), song, str(SECONDS), mode], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    first = host.stdout.readline()
    if "listening" not in first:
        results[name] = (False, "the host does not listen: " + first)
        return
    to = port
    if line:
        to = port + 1
        Line(to, port, *line)
    guest = subprocess.Popen([PROGRAM, "guest", str(to), mode], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    outs = [None, None]

    def collect(i, p):
        try:
            outs[i] = p.communicate(timeout=SECONDS + 30)[0]
        except subprocess.TimeoutExpired:
            p.kill()
            outs[i] = p.communicate()[0] + "\nTIMEOUT"

    both = [threading.Thread(target=collect, args=x) for x in ((0, host), (1, guest))]
    [t.start() for t in both]
    [t.join() for t in both]
    (h, hl), (g, gl) = read(outs[0]), read(outs[1])
    if not h or not g or not hl or not gl:
        results[name] = (False, "no result\n--- host\n%s\n--- guest\n%s" % (outs[0][-600:], outs[1][-600:]))
        return
    apart, at = [], [x[0] for x in h]
    for t, ms, _ in g:
        i = bisect.bisect(at, t)
        if 0 < i < len(h):
            (t0, a, _), (t1, b, _) = h[i - 1], h[i]
            # Before the first sample there is silence, which is not counted.
            if a >= 0 and ms >= 0:
                apart.append(ms - (a + (b - a) * (t - t0) / (t1 - t0)))
    size = [abs(x) for x in apart]
    size_sorted = sorted(size)
    text = "apart, in ms: at first %.1f, at the end %.1f, 95%% within %.1f, most %.1f (%d looks)\n" % (
        apart[0], apart[-1], size_sorted[int(len(size) * .95)], max(size), len(size))
    text += "  jam time of the guest is off by %.1f to %.1f ms\n" % (min(x[2] for x in g), max(x[2] for x in g))
    text += "  host  %s\n  guest %s" % (hl, gl)
    same = hl["size"] == gl["size"] and hl["sum"] == gl["sum"]
    whole = all(x[k] == "0" for x in (hl, gl) for k in ("gaps", "starved"))
    if not same:
        text += "\n  THE SONG CAME IN DAMAGED"
    if not whole:
        text += "\n  THE MUSIC STUTTERED"
    results[name] = (same and whole and max(size) <= limit, text)


with tempfile.TemporaryDirectory() as folder:
    song = os.path.join(folder, "song.flac")
    subprocess.run([PROGRAM, "make", song, "60"], check=True)
    mbit = os.path.getsize(song) * 8 / 60 / 1e6
    print("a song of 60 s, %.2f Mbit/s; clocks 60 and sound cards 500 parts per million apart" % mbit)
    # Name, mode, line (there, back, shake, Mbit/s), and how far apart they may be.
    ways = [
        ("one computer, no line between", "correct", None, 30),
        ("a home network", "correct", (2, 2, 4, 50), 30),
        ("two homes, 5 Mbit/s", "correct", (25, 25, 15, 5), 50),
        ("two homes, uneven: 10 ms there, 50 back", "correct", (10, 50, 15, 5), 60),
        ("two homes, 5 Mbit/s, awake only 30 times a second", "slow", (25, 25, 15, 5), 100),
        ("a home network, without steering", "drift", (2, 2, 4, 50), 1000),
    ]
    results = {}
    base = random.randrange(20000, 40000, 100)
    jobs = [threading.Thread(target=run, args=(n, base + 10 * i, song, m, l, limit, results)) for i, (n, m, l, limit) in enumerate(ways)]
    [j.start() for j in jobs]
    [j.join() for j in jobs]
good = True
for n, *_ in ways:
    ok, text = results.get(n, (False, "it broke off"))
    good = good and ok
    print("\n%s: %s\n  %s" % ("ok" if ok else "NOT OK", n, text))
sys.exit(0 if good else 1)

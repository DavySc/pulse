# Goes through a jam with two whole copies of pulse in two Windows consoles, over the real network of this computer.
# python jam_check.py PROGRAM      needs: pip install pywinpty pyte numpy soundfile
import os, re, sys, tempfile, threading, time
import numpy, pyte, soundfile, winpty

PROGRAM = os.path.abspath(sys.argv[1])
COLUMNS, ROWS = 110, 34


class Screen(pyte.Screen):
    # pulse moves lines with these two, which pyte leaves out.
    def shift(self, n, down):
        m = self.margins or pyte.screens.Margins(0, self.lines - 1)
        x, y = self.cursor.x, self.cursor.y
        for _ in range(n or 1):
            self.cursor.y = m.top if down else m.bottom
            self.reverse_index() if down else self.index()
        self.cursor.x, self.cursor.y = x, y

    def scroll_down(self, n=1, *_): self.shift(n, True)
    def scroll_up(self, n=1, *_): self.shift(n, False)


pyte.Stream.csi.update(T="scroll_down", S="scroll_up")
pyte.Stream.events = frozenset([*pyte.Stream.events, "scroll_down", "scroll_up"])


class Pulse:
    def __init__(self, home, *args):
        self.screen, self.lock = Screen(COLUMNS, ROWS), threading.Lock()
        self.stream = pyte.Stream(self.screen)
        env = dict(os.environ, LOCALAPPDATA=home, PULSE_NO_UPDATE="1")
        self.pty = winpty.PtyProcess.spawn([PROGRAM, *args], dimensions=(ROWS, COLUMNS), env=env)
        threading.Thread(target=self.read, daemon=True).start()

    def read(self):
        try:
            while True:
                s = self.pty.read(65536)
                with self.lock:
                    self.stream.feed(s)
        except EOFError:
            pass

    def text(self):
        with self.lock:
            return "\n".join(x.rstrip() for x in self.screen.display)

    def press(self, keys):
        for k in keys:
            self.pty.write(k)
            time.sleep(0.1)


def wait(p, what, gone=False, seconds=15):
    until = time.time() + seconds
    while time.time() < until:
        if (what in p.text()) != gone:
            return print("ok:", "gone:" if gone else "seen:", what)
        time.sleep(0.05)
    sys.exit("NEVER %s: %r\n%s" % ("GONE" if gone else "SEEN", what, p.text()))


def song(folder, n, title, artist, album, seconds=40):
    os.makedirs(folder, exist_ok=True)
    noise = numpy.random.default_rng(n).normal(0, 0.1, (44100 * seconds, 2))
    with soundfile.SoundFile(os.path.join(folder, "%d.flac" % n), "w", 44100, 2, "PCM_16", format="FLAC") as f:
        f.title, f.artist, f.album, f.tracknumber = title, artist, album, str(n)
        f.write(noise)


with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as d:
    at = lambda *x: os.path.join(d, *x)
    for i, t in enumerate(["Low Tide", "Lantern"]): song(at("anna"), i + 1, t, "Ada", "Harbour")
    for i, t in enumerate(["Moss", "Fern"]): song(at("bram"), i + 11, t, "Birch", "Understory")
    a = Pulse(at("A"), "--jam", "--name", "Anna", at("anna"))
    wait(a, "Friends join with")
    code = re.search("PULSE-[0-9A-Z-]+", a.text())[0]
    b = Pulse(at("B"), "--join", code, "--name", "Bram", at("bram"))
    wait(a, "Bram wants to join")
    assert "Low Tide" not in b.text()
    a.press("y")
    wait(b, "Low Tide")
    wait(a, "Moss")
    b.press("g\r")
    for p in (a, b): wait(p, "\u25b6 0:0")
    wait(b, "0:03")
    # From Bram to Anna, and a skip by Anna to get there.
    b.press("G\r")
    wait(a, "1 queued")
    a.press("n")
    wait(a, "1 queued", gone=True)
    for p in (a, b): wait(p, "0:02")
    print(a.text())
    b.press(" ")
    wait(a, "\u2016")
    a.press(" ")
    wait(b, "\u25b6 0:0")
    b.press("q")
    wait(a, "Bram has left")
    wait(a, "Moss", gone=True)
    a.press("q")
    time.sleep(1)
    left = [os.path.join(r, f) for x in "AB" for r, _, fs in os.walk(at(x)) for f in fs]
    assert not any("session" in f or "flac" in f for f in left), left
print("All of it works.")

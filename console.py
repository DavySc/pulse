# Drives pulse in a Windows console, for the checks. Needs: pip install pywinpty==3.0.2 pyte==0.8.2 numpy soundfile
import os, sys, threading, time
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
    began = time.time()
    while time.time() < began + seconds:
        if (what in p.text()) != gone:
            return print("ok: %s: %s (%.1f s)" % ("gone" if gone else "seen", what, time.time() - began))
        time.sleep(0.05)
    sys.exit("NEVER %s: %r\n%s" % ("GONE" if gone else "SEEN", what, p.text()))


def song(folder, n, title, artist, album, seconds=40):
    os.makedirs(folder, exist_ok=True)
    noise = numpy.random.default_rng(n).normal(0, 0.1, (44100 * seconds, 2))
    path = os.path.join(folder, "%d.flac" % n)
    with soundfile.SoundFile(path, "w", 44100, 2, "PCM_16", format="FLAC") as f:
        f.title, f.artist, f.album, f.tracknumber = title, artist, album, str(n)
        f.write(noise)
    return path

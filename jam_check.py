# Goes through a jam with two whole copies of pulse in two Windows consoles, over the real network of this computer.
# python jam_check.py PROGRAM [SERVER [refuse]]     with a server, over the relay there; its password is in PULSE_RELAY_PASSWORD
import os, re, shutil, sys, tempfile, time
from console import Pulse, song, wait

with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as d:
    at = lambda *x: os.path.join(d, *x)
    for i, t in enumerate(["Low Tide", "Lantern"]): song(at("anna"), i + 1, t, "Ada", "Harbour")
    for i, t in enumerate(["Moss", "Fern"]): song(at("bram"), i + 11, t, "Birch", "Understory")
    if len(sys.argv) > 2:
        a = Pulse(at("A"), "--online", "--server", sys.argv[2], "--name", "Anna", at("anna"))
        wait(a, "The password of the relay")
        if sys.argv[3:] == ["refuse"]:
            # Its certificate is not trusted here, so not even the password may go there.
            a.press(os.environ["PULSE_RELAY_PASSWORD"] + "\r")
            wait(a, "cannot prove that it is the one you mean")
            assert "PULSE-" not in a.text() and not os.path.exists(at("A", "pulse", "server.txt"))
            sys.exit(0)
        a.press("not-the-password\r")
        wait(a, "that is not the password")
        a = Pulse(at("A"), "--online", "--server", sys.argv[2], "--name", "Anna", at("anna"))
        wait(a, "The password of the relay")
        a.press(os.environ["PULSE_RELAY_PASSWORD"] + "\r")
    else:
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
    # What Bram gets while they are at it, Anna sees too.
    song(at("late"), 13, "Canopy", "Birch", "Understory", 5)
    shutil.copy(at("late", "13.flac"), at("bram"))
    wait(b, "1 song added")
    wait(a, "Canopy")
    os.remove(at("bram", "11.flac"))
    wait(a, "Moss", gone=True)
    b.press("q")
    wait(a, "Bram has left")
    wait(a, "Canopy", gone=True)
    a.press("q")
    time.sleep(1)
    left = [os.path.join(r, f) for x in "AB" for r, _, fs in os.walk(at(x)) for f in fs]
    assert not any("session" in f or "flac" in f for f in left), left
print("All of it works.")

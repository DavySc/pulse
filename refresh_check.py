# Sees whether pulse follows what happens in its folders, on Windows, where Windows has to say so.
# python refresh_check.py PROGRAM
import os, shutil, tempfile, time
from console import Pulse, song, wait

with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as d:
    music, away = os.path.join(d, "Music \u00e9"), os.path.join(d, "away")
    song(os.path.join(music, "one"), 1, "First", "Ada", "One", 5)
    p = Pulse(os.path.join(d, "home"), music)
    wait(p, "First")
    time.sleep(4)
    late = song(away, 2, "Second", "Ada", "One", 5)
    shutil.copy(late, os.path.join(music, "one"))
    wait(p, "Second")
    wait(p, "1 song added")
    song(os.path.join(away, "deep", "er"), 3, "Third", "Bea", "Two", 5)
    shutil.move(os.path.join(away, "deep"), music)
    wait(p, "Third")
    os.remove(os.path.join(music, "one", "1.flac"))
    wait(p, "First", gone=True)
    song(os.path.join(music, "one"), 2, "Renamed", "Ada", "One", 6)
    wait(p, "Renamed")
    wait(p, "Second", gone=True)
    # pulse does not keep a folder from being thrown away.
    shutil.rmtree(os.path.join(music, "deep"))
    wait(p, "Third", gone=True)
    p.press("q")
    time.sleep(0.5)
print("All of it works.")

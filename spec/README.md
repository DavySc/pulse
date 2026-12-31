# The rules of a jam, checked

The rules for listening together (sections 3.6, 3.7 and 6 of `docs/shared-listening.md`) are written down twice, in
forms that a program can search through. Both go through *every* order of events in small jams.

| | [`Jam.tla`](Jam.tla) | [`jam_rules.blood`](../jam_rules.blood) and its tests |
|---|---|---|
| Checks | the design | the code that decides in a jam |
| With | TLA+ and its checker TLC | Blood's own `verify` package |
| Run | `python3 spec/check.py` (needs Java) | `blood test -k jam:` |

## What holds

Never:

- someone who is not in the jam has a song of another, or keeps one that is not in the queue;
- a key press does what its sender did not mean: skip a song they were not looking at, or start what they wanted paused;
- a song starts before everybody who can have it has it, or without the host having it;
- a song waits in the queue whose owners have all left;
- the music waits though everybody who is here is ready.

Always, in the end:

- a song that is waited for starts or is passed over;
- all who are there see the same, and agree on who is there;
- after the host ends it, everybody is out, with only their own songs.

## How far to trust it

- It holds for a host and two guests, two or three songs, and at most one key press and one broken connection for each
  guest. The nine situations (eleven in Blood) are gone through, not all of them at once. It is no proof for larger jams.
- Each of the 11 rules in `Jam.tla` was left out once, and each time something went wrong. In Blood, nine mistakes in
  how the rules are used are planted by the tests and found.
- **Not in it:** time, clocks, sound, slow lines, parts of songs, `seek`, `back`, `play`, `move` and `remove`, coming
  back into a jam one has left, the invite code, and members who send what they should not.
- The Blood tests check the decisions, and `jam.blood` uses that same code. What is around it, the messages and the
  songs, is tested in `jam_tests.blood` by playing whole jams, not by going through every order.
- The player does not come back by itself yet after a lost connection; the rules already cover it.
- Fairness is assumed: what a program can keep doing, it does in the end. About people nothing is assumed.

## What came out of it

A song begins when its start is there, but may only outlive its owner's leaving when all of it is. Both forms keep
those apart.

Three rules that the design did not have:

1. **What comes in and is no longer in the queue is thrown away**, not only after leaving. Songs and messages travel on
   two connections, so a song can arrive after the message that it is not needed any more.
2. **Whoever comes back says "ready" again.** The first time may have been lost with the connection. Without this
   everybody would wait until the 8 seconds are over.
3. **If the host does not have the song when waiting ends, it is passed over.** "Start with those who have it" could
   start a song that nobody hears, or only its owner.

And two choices that were open: someone whose connection is lost is *not waited for*, and what comes from someone the
host has given up on is refused.

The checks only let waiting end when nothing else can help. In the player that is a matter of clocks: 8 seconds without
anything of the song coming in, or 60 in all.

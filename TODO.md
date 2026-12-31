# To do

## Before listening together can go into a release

- [ ] **Try a jam on two PCs with real speakers.** All tests so far had imitated sound cards.
  - The program: `pulse-jam-test` under Artifacts of the latest run of the
    [jam workflow](https://github.com/DavySc/pulse/actions/workflows/jam.yml). GitHub keeps it for a limited time;
    `blood build pulse.main -o pulse.exe` on this branch makes it again.
  - First PC: `.\pulse.exe --jam`, and allow it on private networks if Windows asks. Second PC, on the same home
    network: `.\pulse.exe --join CODE`. Then y on the first.
  - Note down:
    - [ ] Can the second PC join, and what does Windows ask about the network? Is an administrator needed?
    - [ ] The same song on both, listened to from between them: an echo, clicks, or a wobble?
    - [ ] Is that still so after half an hour?
    - [ ] What is awkward or missing while picking songs together?
- [ ] **Find out whether sending songs to friends is allowed** (section 7 of `docs/shared-listening.md`, on the branch
  `claude/shared-listening-protocol`). Ask someone who knows, before it is published.
- [ ] **Set up the relay on the server** (`docs/relay.md`) and try a jam over it.
  - [ ] On the work laptop, if that is allowed there: does `.\pulse.exe --version` run, does a browser open the domain, and
    is there a proxy in Settings, Network & internet, Proxy?
- [ ] Have the encryption looked at by someone who does that for a living: `jam_seal.blood`, `jam_crypt.blood`,
  `jam_tls.blood`.
- [ ] Try it between two homes over Tailscale, with the rule of section 8.4 that lets friends reach only pulse. Do not
  share a computer for this before that rule is in place.

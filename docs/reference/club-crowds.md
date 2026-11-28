# Club crowds and lively game crowds: a reference

Researched 28 November 2026, a short pass of about 25 minutes of web reading at the start of iteration 9 (`docs/specs/13-a-living-party.md`), for the crowd and for the groove meter (`docs/groove-meter.md`). Ideas only, nothing copied. The user is doing deeper research of their own; add theirs here when it comes.

Tags: **[read]** the page was read; **[snippet]** only a search summary or abstract was seen; **[memory]** not checked in this pass.

## 1. Club behaviour a cartoon crowd could show

- **Small groups are the unit.** In public crowds, 55 to 70 % of people move in groups of 2 to 4. They walk side by side when there is room and bend into a V as it gets denser [Moussaïd 2010, snippet]. Free conversation tops out at about four people: groups of five are 4.7 % of groups and groups of six 0.7 %, and bigger ones split [Dunbar 1995, snippet]. So a party is mostly pairs, threes and rings of four; a big party stands as two rings.
- **Talking groups form a ring (an F-formation)**, facing a shared space in the middle. The bigger the ring, the looser it is [REFORM 2020, snippet].
- **Zones.** The front by the booth goes hardest and moves most. The back and the edges are looser and change more. DJs looking at wristband data read "everyone at the front" as a good floor, and a crowd thinning to the back as "at the bar, or they don't like it" [Brettschneider 2017, read].
- **Odd music empties the floor.** A DJ quoted there: "If you get breaky... people just leave." How full the floor is, and how hard the front goes, is the crowd's verdict.
- **Which way people face is cultural.** Older house and rave floors faced the speakers or each other, with the DJ hidden in a corner. Facing the DJ grew from around 2000 and spreads by copying: the first rows face the booth and later arrivals follow [Magnetic Mag, Vice; opinion pieces, snippet].
- **Glances at strangers are tiny.** In a street field experiment, a polite glance at a stranger lasted 0.02 to 0.56 s, median 0.06 s. About 1 s or more counted as a stare (stares had a median near 1.9 s). Stares at someone who stood out were up to ten times more common [Arminen & Heino 2023, read]. An alien looking at the player for over half a second is already staring.
- **Eye contact with friends is longer.** Preferred mutual gaze averaged about 3.3 s. Nearly everyone chose 2 to 5 s; nobody chose under 1 s or over 9 s [Binetti 2016, snippet].
- **Breakdown, build, drop.** Motion capture of groups dancing to a DJ mix: movement falls in the breakdown and climbs through the build. After the drop people move more and in better sync, mostly up and down (bouncing). Dancers rated the build and the drop as the best parts to dance to [Solberg & Jensenius 2017 and 2019, snippet].
- **Moving in lockstep is partial and depends on the song.** Jumping groups showed weak sync overall, moderate on beats of 2 to 3 Hz [Georgiou et al., via structural-vibration research, snippet]. In a real club, body sync was strongest at 100 to 150 BPM and on better-known songs [Ellamil 2016, snippet].
- **Bass moves bodies, and some guests are more "into it" than others.** Very low bass that nobody could hear, switched on and off every two minutes, made a concert audience dance about 12 % more [Cameron 2022, LIVELab, snippet]. Groove raises movement energy [Dotov 2021, snippet]. Fans move faster and lock to the beat more than neutral listeners [Swarbrick 2018, snippet].
- **Praise is cheering, clapping and whistling** [Brettschneider, citing Gates 2006]. Clapping audiences drift into sync and out of it: sync comes as the clapping slows to about half speed, and breaks when people speed up to be louder [Néda 2000, memory].
- **Waves.** A stadium wave travels at about 12 m/s (20 seats a second) and needs roughly 20 to 35 people to start it [Farkas 2002, snippet]. A good speed for a cheer spreading back from the stand.
- **Pushing through.** Mosh pits behave like a gas of colliding particles and circle pits like a vortex; a simple flocking model (self-propelled, noisy, aligning agents) reproduces both [Silverberg 2013, memory].
- **Not found.** No measured share of a club crowd walking about at any moment (to the bar, toilets, outside), and no rest-to-dance ratios over a night. Thornton's and Malbon's books are not readable online. DJs plan sets around the warm-up, "prime time" and the crowd's "mental and physical shape" [Brettschneider].

## 2. Games and the techniques behind them

**Planet Coaster** (Frontier) [read]
- 10,000 guests and a few hundred goals. Each goal gets a flow field, so no guest needs its own path.
- Guests interact only through one shared density and velocity field, which produces lanes and jams. A stuck guest's collision radius shrinks so it can squeeze past.
- A family moves as one particle; its members wander inside a radius and turn individually (locked formations looked wrong at corners).
- Guests that notice something, such as an entertainer, play reaction animations (pointing, laughing, tired, needing the toilet).
- Crowd sound comes from the density field, with individual voices only near the camera.
- It reads as alive because everyone is visibly going somewhere for a reason, in loose groups.

**Assassin's Creed Unity** (Ubisoft, GDC 2015) [abstracts only]
- Behaviour has levels of detail: at most 40 real AIs and 120 high-resolution models, yet about 10,000 crowd characters on screen, from a pool, swapped from low to high resolution without the player noticing. The bulk runs on a simplified brain.
- A second talk covers "systemic crowd events": things that happen in the crowd that are not about the player.

**Hitman: Absolution and Hitman 2** (IO Interactive) [abstracts and snippets]
- Absolution ran about 1,200 crowd agents at 30 fps on PS3 and Xbox 360, about 500 on screen; the second season reached 1,700 per level, 700 on screen.
- A crowd agent is upgraded on demand into a full character, taken from a small pool of invisible ones, to play scripted "crowd acts".
- An alarm spreads from person to person, not to everyone at once.

**Hi-Fi Rush** (Tango) [snippets]
- One rule: all game logic is tied to the music's BPM. Characters, background objects, the UI and cutscenes all move on the beat, and animations still land in time when the player is off beat. The animation was timed by hand and needed many redos.
- One shared musical clock does a lot. But this is one hero, not a crowd in lockstep.

**Rock Band and Guitar Hero** [snippets]
- The crowd is the score made visible: it cheers good players, boos bad ones off stage, and sings along to the chorus when you are on fire. Time's Rock Band 3 review called dropping the sing-along its "heart-breaking omission".
- In Rock Band VR the crowd's energy follows your skill and your own headbanging.
- The closest fit for f-project, where the music the player makes is the performance.

**The Sims 4** (Maxis, GDC 2014) [abstract only]
- Sims do several things at once, such as talking while doing something else. Talking while dancing is the club version.

**"Clone Attack!"** (crowd perception research, not a game) [snippet]
- Viewers spotted look-alike characters more readily than copied motion (2008). A 2024 follow-up found that how varied the motion was mattered more than body-shape variety to how a crowd was judged. f-project's bodies already differ; repetition will show in the dances.

Nothing technical turned up for RDR2, Untitled Goose Game, Fortnite concerts or GTA Online's nightclubs.

## 3. Five principles for a few hundred to a thousand dancing aliens

1. **Groups and places before individuals.** Seed the crowd as groups of 1 to 4 (mostly 2 or 3), each with a role: a ring facing inward, a pair at the edge, the packed front facing the stand. Move each group as one unit with its members loose inside it (Planet Coaster). Most of the staring goes away once eyes have somewhere to be.
2. **Gaze is a budget with priorities.** Group-mates first (holds of 2 to 5 s), then the stand at a change in the song, then anything flying past, and only then the player. A glance at the player lasts 0.1 to 0.5 s with a per-guest cooldown of tens of seconds; a longer look only when the player does something to that guest. Staring for over a second is an event, never the idle.
3. **Follow the song's shape, not just its beat.** In the breakdown, movement drops, heads turn to the stand and a few guests drift off. In the build, energy rises and hands go up. On the drop, everyone bounces together for a few bars, then their timing drifts apart again. Lockstep is a moment; each guest's own timing is the resting state. Cheers spread outward from the stand as a front at about 12 m/s, not all at once.
4. **Visible circulation, with fullness as the verdict.** A small share of guests is always walking (to the bar, the lobby, friends, back again). More leave when the music thins out or turns odd, and the front fills when drums and bass are strong. No measured share was found: start with a tunable guess (say 5 to 10 % walking) and judge by eye.
5. **Tiers and shared fields.** Everyone reads one clock (the song's place) and a few cheap fields: zone, density, wave fronts, section changes. Full behaviour runs only for the guests nearest the player and anyone something happens to (AC Unity, Hitman); the game's near/far split already has this shape. Spend variation on motion, per guest and per group (timing, amplitude, style), before anything else.

## Sources

- Arminen & Heino 2023, gaze lengths [read]: https://www.frontiersin.org/journals/sociology/articles/10.3389/fsoc.2023.1212090/full
- Brettschneider 2017, MSc thesis (UvA/CWI) [read]: https://www.dis.cwi.nl/files/Masters-2017-Ronja.pdf
- Planet Coaster deep dive [read]: https://gamedeveloper.com/audio/game-design-deep-dive-creating-believable-crowds-in-i-planet-coaster-i-
- AC Unity, AI Recycling [abstract]: https://www.gdcvault.com/play/1022141/Massive-Crowd-on-Assassin-s
- AC Unity, systemic crowd events [abstract]: https://www.gdcvault.com/play/1022211/Postmortem-Developing-Systemic-Crowd-Events
- Crowds in Hitman, GDC 2012 [abstract]: https://gdcvault.com/play/1015315/Crowds-in-Hitman
- Intel's Hitman 2 slides [snippet]: https://www.intel.com/content/dam/develop/external/us/en/documents/06-create-a-scalable-and-destructible-world-in-hitman2-807276.pdf
- PCGamesN on Hitman alarms spreading [snippet]: https://www.pcgamesn.com/hitman/seven-brilliant-things-about-hitman-absolution
- Binetti 2016 [snippet]: https://eprints.nottingham.ac.uk/34694 ; BPS summary: https://www.bps.org.uk/research-digest/psychologists-have-identified-length-eye-contact-people-find-most-comfortable
- Dunbar, Duncan & Nettle 1995 [snippet]: https://danielnettle.org.uk/wp-content/uploads/2024/06/002.pdf
- Moussaïd et al. 2010 [snippet]: https://www.ncbi.nlm.nih.gov/pmc/articles/PMC2850937/
- REFORM, F-formations [snippet]: https://arxiv.org/pdf/2008.07668
- Solberg & Jensenius [snippet]: https://uia.brage.unit.no/uia-xmlui/handle/11250/2481132 ; https://arj.no/2017/07/15/group-behaviour-edm
- Ellamil et al. 2016 [snippet]: https://doaj.org/article/a82dde9d75b74525901248840a067ec4
- Cameron et al. 2022 [snippet]: https://www.sciencedaily.com/releases/2022/11/221107114445.htm ; https://news.mcmaster.ca/want-to-fire-up-the-dance-floor-play-low-frequency-bass/
- Dotov et al. 2021 [snippet]: https://trainorlab.mcmaster.ca/publications/pdfs/2021_Dotov_Bosynak_Trainor.pdf
- Swarbrick et al. 2018 [snippet]: https://www.frontiersin.org/journals/psychology/articles/10.3389/fpsyg.2018.02682/full
- Crowd jumping sync [snippet]: https://ueaeprints.uea.ac.uk/67778/ ; https://wrap.warwick.ac.uk/77517/1/WRAP_THESIS_McDonald_2015.pdf
- Farkas et al. 2002 [snippet]: https://www.nature.com/articles/419131a ; NPR: https://www.npr.org/2016/08/15/488285360/the-physics-and-psychology-of-the-wave-at-sporting-events
- Facing the DJ [snippet, opinion]: https://magneticmag.com/2023/12/why-people-face-the-dj-and-not-their-friends/ ; https://www.vice.com/en/article/xypxa7/if-youre-facing-the-dj-youre-getting-dance-music-wrong
- Gates, Subramanian & Gutwin 2006 [abstract]: https://dblp.uni-trier.de/rec/bibtex/conf/ACMdis/GatesSG06
- Hi-Fi Rush [snippet]: https://www.gamespark.jp/article/2023/08/30/133508.html ; https://gameinformer.com/review/hi-fi-rush/riff-city ; https://schedule.gdconf.com/session/developing-hi-fi-rush-backwards-and-finding-our-positive-gameplay-loop/899845
- Rock Band [snippet]: https://techland.time.com/2010/10/26/rock-band-3-review-you-might-accidentally-learn-an-instrument/2/ ; https://uploadvr.com/hands-on-rock-band-vr-pax-west/
- Sims 4 concurrent interactions [snippet]: https://gamedeveloper.com/programming/video-coding-ai-to-do-multiple-things-at-once-in-i-the-sims-4-i-
- Clone Attack [snippet]: https://research.gold.ac.uk/id/eprint/15203 ; 2024 follow-up: https://arxiv.org/abs/2412.16151v1
- [memory, not checked]: Néda et al. 2000, "The sound of many hands clapping", Nature 403; Silverberg et al. 2013, mosh pits, Phys. Rev. Lett. 110, 228701; Goffman 1963 (seen only through the civil-inattention papers).
- Not reachable online: Thornton, Club Cultures (her thesis is on stax.strath.ac.uk); Malbon, Clubbing (Taylor & Francis listing only).

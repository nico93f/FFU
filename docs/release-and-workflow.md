# A full Steam release, and how to work towards it: being talked through

**Status (2026-11-28): a conversation, paused by the user to keep iterating on the game ("archive the agentic worlflow conversation in a file so I can resume it at any other point"). The release itself is decided; how to run the work is not. Nothing here is set up yet except the clip test (below).** Resume by reading this file, then asking the user where they want to pick it up.

The user asked the lead, for this conversation: "I want you to challenge me and push back when you think it's needed, and advice and promote what's good."

## What the user said (2026-11-28)

Their note, "Full steam release", in full where it matters (the same quotes are in `docs/vision.md`, "A full Steam release"):

- **The decision:** "I love the concept of this game, and I decided I want to make something real of it. A real game. The roadmap for the actual game remains the same: I use my god dj playground to have fun with the mechanics, without even thinking about the gameplay loop (or just a little), and when just making music, listening to music and playing live while being in that party, walking around, it's fun af, I'll start designing the actual gamplay: story, progression, npcs, sidekick, tutorials, etc."
- **The aim:** "I want to be one of the few peoples in the world to make an insanely fun game, fully capable of being a viral game of one of those indie games like Dani's (youtuber), Slotbound, Megabonk, etc. But with way less effort." "In a few months can be a really polish indie release with a great progression and feeling of a production polished game."
- **Why it can work:** "In a traditional gamedev experience, doing what we did in 3 days could take me several months of insane hours, instead I have this in 3 days with low effort. But also with a lot of taste calls from me, if I would let you take all the decisions and not give you feedback, the game would be lame af, I made it real funny and wacky and fun to use, and you made it possible". "The game being all shapes, and code for everything, characters, movements, animations, fx, lights, etc. We cna even make cutscenes, all kind of things, and the music making being the core of the game we musicalize the game basically for free."
- **What they bring:** a 200 USD a month Claude Code plan; three machines (this PC and two MacBook Pros); "a senior web dev with 10+y of experience ... I can read and understand software, I can build websites, I can deploy stuff, I can actually write code if needed"; "I'm great at agentic coding is what I do for a living 24x7"; "I love making music, I'm learning ableton, I play drums everyday, I have a guitar and a bass, I love to learn music theory and still suck at making music: I'm literally the best test audicence in the world if I can make my own music and express myself here means a lot of people can. I'm a n00b at music produciton but it's my dream."
- **AI for the whole thing, not only the game:** "From now work on things like menu, settings, some levels according to progression: shady small club -> normal club -> better club -> vip club -> club in the moon whatever we want. We can work in instruments. We can work in songs. We can work in tutorials. We can work in social network promotion: yt, tiktok, instagram."
- **One thing of each:** "usually I don't like to many parallel stuff because it overwhelm my focus span attention, but that happen when I work in several things too similar: a bug in the game, a feature in the game, something else in the game, etc. But ONE THING OF EACH? That wou ld be amazing. In parallel I can have one agent working in the menu. One in the settings. One helping me come out wiht social strategies ... some other agent working in new wacky aliens. Other agent working in new wacky dances or objects, or lights, or instruments. And while is one of each very distintictive thing I can literally get up to idk 10 agents workin on stuff and I only check they are done or have question and I jump during the day."
- **One shared vision:** "all agents with the same vision undesratanging what we are doing so the settings agent or the menu agent or the social content agent whatever all knows that this is a WIP that will go fast, and we need to make things in a way that while the game grows, this things grow."

## What the lead answered

**Strong, to protect:** everything is code, so agents can make all of it; the user's taste is the ingredient that makes it fun (their one remark, "it's all backs", changed the floor more than any agent's decision); "one thing of each" is a sound way to run parallel work; the user is the player this game is for.

**Pushback:**

1. **The limit is how much the user can judge, not tokens or machines.** Agents cannot see motion or hear sound; every package ends with "nobody has seen it move", and iterations 2 and 3 still say "the user has not played it yet". Ten agents is ten times the unjudged work. *Size the operation by what the user can play and react to in a day, and grow it only while that queue stays empty.* The user: "LOVE IT".
2. **There is no game loop yet, and it is the one part that cannot be delegated or run in parallel.** Progression, tutorials, story and the clubs all hang on it; building five venues or a tutorial now is building around a hole. (The user's answer, below, changed part of this.)
3. **"Way less effort" is half true:** the effort moves to deciding, judging and saying no. Story, sidekick, tutorials, cutscenes, five clubs and maybe the roguelike half (discarded by the user later the same day) is several games: a few months needs a cut list and one small shippable target.
4. **How the "made by agents" story is told is a decision.** Steam asks for AI use to be disclosed (to verify when the store page is made); part of the indie audience is hostile to it.
5. **Nobody can promise viral.** What can be controlled: a hook readable in five seconds, moments worth clipping, a demo. (The lead does not know Slotbound.)

**How to get in shape, in order (proposed, none done):**

1. A private git remote: the whole project is on one disk with no backup, and three machines cannot share work without one. Needs the user (an empty private repository, or their word to make one with `gh`).
2. A one-page "what this game is" every agent reads, and a slimmer `CLAUDE.md` (it is huge, every agent reads all of it, it conflicts on every merge).
3. A review clip with every package: the game recording a short video with sound, hidden and silent. **Being tested** (an agent, 2026-11-28: `tools/clip.sh`, three sample clips); the same clips are what the user would post.
4. Tracks, each with its own lead session and file, three or four to start, not ten. Safe now: a Windows build (Steam is almost all Windows; never built), settings and a menu skeleton, content inside systems the user has tuned (aliens, dances, items, sounds), devlog-style social. Not yet: venues, story, tutorials, sidekick.
5. A demo as the first real target: one club, one loop, twenty minutes (the planned "demo checkpoint for friends" grown up).
6. Regular sessions on the loop itself, with cheap prototypes in the playground.

Also noted from the day's work: three parallel build agents on this machine made the full check flaky under load (three studio tests, listed in `docs/roadmap.md`); the Macs would need the tools ported (the hidden window is Hyprland's) and would double as a test of a Mac build; the weekly limits are real (on 2026-11-28 the user was at 95 % and 93 % of two models' limits three hours before a reset).

## Building in public

The user, on having no loop yet: "I can imagine content like: I have this game with wacky aliends that love EDM, I still don't even know what the game is but it's so fun to just make music and look at them. I feel that's great content right and can grow like: Oh I added this feature so 2 aliens can get mad and fight and you need to split them up. Etc and the game is taking for right there with the community. They suggest stuff I implement some we have fun and build the game."

The lead agreed and withdrew "no loop means nothing to show": finding the game becomes the story. Cautions that stand: community suggestions pull towards funny one-offs (a filter: does it make being at the party or making music more fun?), and the loop must still exist before a demo; content costs the user's attention (start at one short a week); content needs somewhere to send people: **a name** (the game is still "f-project") and a Steam page for wishlists.

Picked up on 2026-11-28, later the same day, after asking whether a game can sell on Steam with no marketing at all: "it's true that it's a very appealing game for content ... making funny videos of this game should be super easy. And quick shorts, like, I throw this little guy to the, and he started dancing like this, and I put this effect, and blah blah, whatever ... Probably making a small community on TikTok and YouTube is a smart move, but I would like to do it in a way that doesn't consume my life, like some of those game devs, YouTubers I see that keep adding content all the time, and looks like it's their full-time job ... I don't want it to be mine. Like, making shorts all day and thinking about thumbnails and titles and metrics and blah blah blah." The lead's proposal (nothing set up): content as a by-product of playtesting (a replay buffer on while playing, one key keeps the last 30 seconds), one fixed half hour a week to post one clip to all three places, a tool in `tools/` that turns a recording into a vertical short with a caption, and rules that keep it small (no Discord until people ask for one, numbers read once a month, no thumbnails or trends). Shorts double as the cheapest playtest with strangers; a Steam page is where they send people once something lands.

## AI disclosure and the hook

- The user first: "I would not say anything until I actually have to and just not giving much care, I would just ignore any conversation about AI wiht the community, idk". The lead pushed back: hiding it while building in public is the one bad option (the store page will say it; a devlog's content is the process; being found out costs more than saying it). The true answer is a good one: no generated images or music, every shape, animation and sound is code, the player makes the music, every taste call is the user's. Advice: do not lead with it, do not hide it, one plain line when asked.
- The user then turned it round: "it could be a devlog of making everythiung with AI, that would be pretty counterintuitive and sometimes that work, yuo know, the only content creator that's making an actual good game and not writing a single line of code? also a professional developer that could code it... that's a different hookj".
- The lead: a real hook (different from "AI made my game" toys; the user's credibility carries it; it settles disclosure). Two traps: it pulls two audiences, developers who watch for the workflow and players who would wishlist the game, and the channel can become an AI coding channel with the game as a prop (decide which is the hero); and the claim must survive scrutiny ("not a single line of code" is an absolute someone will check; "an actual good game" is for viewers to say; the novelty fades by release).
- A sharper version the lead offered: **the AI has never seen or heard this game.** It builds a music game without hearing and a visual comedy without seeing, from still frames and numbers; the user is the eyes, the ears and the taste. A cheap test: two lanes cut from the same footage, alien clips for players (no AI talk) and the making-of for developers, a few of each, one a week per lane at most.

## Open, waiting for the user

- Does "the AI has never seen or heard it" feel like theirs? Which is the hero, the game or the method?
- What "a few months" means: a date, or a feeling?
- The ten-second clip that explains the game today.
- When to open a Steam page. (Done since: the remote, `origin` on GitHub, made by the user on 2026-11-28; and a working title, FFU, "Fiesta del fin del universo", in English EUP, "End of the universe party".)
- Which tracks to start, and how many, once the review clips work.
- The cut list: what the first release is not.

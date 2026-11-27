//! One engine playing to another's clock. The two are rendered block by
//! block as a host mixes them, in either order, and their hits compared to
//! the sample.

use std::sync::Arc;

use groovebox_core::params::{HAT, KICK, OPEN_HAT};
use groovebox_core::{Controls, Engine, GlobalParam, HandoverState, Note, track_param_index};

const BLOCK: usize = 512;

fn hit() -> [Note; 1] {
    [Note::new(60, 127, 1)]
}

/// Indices where sound starts after a stretch of exact silence.
fn onsets(samples: &[f32]) -> Vec<usize> {
    const QUIET_RUN: usize = 64;
    let mut found = Vec::new();
    let mut quiet = QUIET_RUN;
    for (index, sample) in samples.iter().enumerate() {
        if *sample == 0.0 {
            quiet += 1;
        } else {
            if quiet >= QUIET_RUN {
                found.push(index);
            }
            quiet = 0;
        }
    }
    found
}

/// Hits on these steps of a bar on one short drum, and nothing else.
fn ticks(track: usize, steps: &[usize], tempo: f32) -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    assert!(controls.set_track_param_named(track, "decay", 0.01));
    for step in steps {
        controls.set_step_notes(track, *step, &hit());
    }
    controls.set_tempo(tempo);
    controls
}

/// Two engines mixed by one host: every block, both render, in the order
/// asked for. Their outputs are kept from the first frame each rendered.
struct Host {
    rate: f32,
    leader: Engine,
    follower: Engine,
    follower_first: bool,
    led: Vec<f32>,
    followed: Vec<f32>,
}

impl Host {
    fn new(
        rate: f32,
        leader: &Arc<Controls>,
        follower: &Arc<Controls>,
        follower_first: bool,
    ) -> Self {
        Self {
            rate,
            leader: Engine::new(rate, Arc::clone(leader)),
            follower: Engine::new(rate, Arc::clone(follower)),
            follower_first,
            led: Vec::new(),
            followed: Vec::new(),
        }
    }

    /// Only the leader, as before the follower's player starts.
    fn lead_alone(&mut self, blocks: usize) {
        let mut out = [[0.0; 2]; BLOCK];
        for _ in 0..blocks {
            self.leader.render(&mut out);
            self.led.extend(out.iter().map(|frame| frame[0]));
        }
    }

    fn both(&mut self, blocks: usize) {
        let mut out = [[0.0; 2]; BLOCK];
        for _ in 0..blocks {
            for turn in 0..2 {
                if (turn == 0) == self.follower_first {
                    self.follower.render(&mut out);
                    self.followed.extend(out.iter().map(|frame| frame[0]));
                } else {
                    self.leader.render(&mut out);
                    self.led.extend(out.iter().map(|frame| frame[0]));
                }
            }
        }
    }

    fn seconds(&self, seconds: f32) -> usize {
        (seconds * self.rate) as usize / BLOCK
    }
}

/// Where the follower's hits fall, in the leader's frames.
fn in_leader_frames(followed: &[f32], offset: usize) -> Vec<usize> {
    onsets(followed).into_iter().map(|at| at + offset).collect()
}

#[test]
fn a_follower_keeps_to_its_leaders_steps_for_minutes() {
    for follower_first in [true, false] {
        // A step is a fraction of a sample long: 6819.587... at 97 BPM.
        let rate = 44_100.0;
        let leader = ticks(HAT, &[0, 4, 8, 12], 97.0);
        leader.set_playing(true);
        // The follower has its own pattern and its own tempo, which is not
        // used while it follows.
        let follower = ticks(OPEN_HAT, &[0, 4, 8, 12], 140.0);
        follower.set_playing(true);
        let mut host = Host::new(rate, &leader, &follower, follower_first);
        host.lead_alone(37);
        assert!(follower.follow(&leader));
        assert!(follower.is_following());
        let offset = host.led.len();
        host.both(host.seconds(180.0));
        assert!(follower.snapshot().following);

        let led = onsets(&host.led);
        let followed = in_leader_frames(&host.followed, offset);
        // (On the very first block it may still be waiting to hear where the
        // leader is.)
        let since_join: Vec<usize> = led
            .iter()
            .copied()
            .filter(|at| *at > offset + BLOCK)
            .collect();
        assert!(followed.len() > 280, "{} hits", followed.len());
        assert_eq!(
            followed, since_join,
            "follower first: {follower_first}: every hit on the leader's sample"
        );
        // And they agree on where they are.
        assert_eq!(leader.snapshot().count, follower.snapshot().count);
        assert_eq!(leader.snapshot().beat_phase, follower.snapshot().beat_phase);
    }
}

#[test]
fn a_follower_starts_and_stops_with_its_leader_on_the_same_frame() {
    for follower_first in [true, false] {
        let leader = ticks(HAT, &[0, 4, 8, 12], 120.0);
        let follower = ticks(OPEN_HAT, &[2, 6, 10, 14], 120.0);
        follower.set_playing(true);
        assert!(follower.follow(&leader));
        let mut host = Host::new(48_000.0, &leader, &follower, follower_first);
        host.both(10);
        assert!(onsets(&host.followed).is_empty(), "the leader is stopped");
        for _ in 0..2 {
            leader.set_playing(true);
            let started = host.led.len();
            const PLAYING: usize = 400;
            host.both(PLAYING);
            leader.set_playing(false);
            host.both(60);
            let led = onsets(&host.led[started..]);
            let followed = onsets(&host.followed[started..]);
            // The leader on its beats, the follower on its offbeats: the
            // same grid from the same frame, and not a hit after they stop.
            assert_eq!(led[..4], [0, 24_000, 48_000, 72_000]);
            let expected: Vec<usize> = led
                .iter()
                .map(|at| at + 12_000)
                .filter(|at| *at < PLAYING * BLOCK)
                .collect();
            assert_eq!(followed, expected, "follower first: {follower_first}");
            assert!(followed.len() >= 8);
        }
    }
}

#[test]
fn a_follower_changes_tempo_with_its_leader() {
    for follower_first in [true, false] {
        let leader = ticks(HAT, &[0, 4, 8, 12], 120.0);
        leader.set_playing(true);
        let follower = ticks(OPEN_HAT, &[0, 4, 8, 12], 120.0);
        follower.set_playing(true);
        follower.follow(&leader);
        let mut host = Host::new(48_000.0, &leader, &follower, follower_first);
        host.both(100);
        // A knob turned, between blocks.
        leader.set_tempo(151.0);
        host.both(300);
        // A handover with a tempo, on a bar line.
        let id = leader.begin_handover().unwrap();
        leader.handover_global(id, GlobalParam::Tempo, 83.0);
        leader.handover_track(id, HAT, 16);
        leader.handover_param(id, HAT, track_param_index(HAT, "decay").unwrap(), 0.01);
        for step in [0, 4, 8, 12] {
            leader.handover_step(id, HAT, step, &hit());
        }
        leader.queue_handover(id, None, false);
        host.both(500);
        assert!(matches!(leader.handover(id), HandoverState::Landed { .. }));
        let led = onsets(&host.led);
        let followed = onsets(&host.followed);
        assert!(led.len() > 15, "{} hits", led.len());
        assert_eq!(followed, led, "follower first: {follower_first}");
    }
}

#[test]
fn a_follower_starts_from_the_top_when_its_leader_does() {
    for follower_first in [true, false] {
        // Three-bar songs, so that a restart on bar 2 is not where the
        // follower would have been anyway.
        let song = |track: usize| {
            let controls = ticks(track, &[], 120.0);
            controls.set_global(GlobalParam::Length, 48.0);
            for bar in 0..3 {
                controls.set_step_notes(track, bar * 16 + bar * 4, &hit());
            }
            controls.set_playing(true);
            controls
        };
        let leader = song(HAT);
        let follower = song(OPEN_HAT);
        follower.follow(&leader);
        let mut host = Host::new(48_000.0, &leader, &follower, follower_first);
        host.both(20);
        let id = leader.begin_handover().unwrap();
        leader.queue_handover(id, Some(2), true);
        host.both(5 * 96_000 / BLOCK);
        let led = onsets(&host.led);
        // Bar 1 and 2 of the song, then from the top on bar 3: its first
        // bar's hit, then its second and third, and its first again.
        let bar = 96_000;
        assert_eq!(
            led,
            [
                0,
                bar + 4 * 6_000,
                2 * bar,
                3 * bar + 4 * 6_000,
                4 * bar + 8 * 6_000,
                5 * bar
            ]
        );
        assert_eq!(
            onsets(&host.followed),
            led,
            "follower first: {follower_first}"
        );
    }
}

#[test]
fn a_follower_plays_its_own_pattern_and_length_on_its_leaders_bars() {
    let leader = ticks(KICK, &[0], 120.0);
    leader.set_playing(true);
    // Two bars of its own under a leader of one: a hit in each bar, on a
    // different step.
    let follower = ticks(HAT, &[0], 120.0);
    follower.set_global(GlobalParam::Length, 32.0);
    follower.set_step_notes(HAT, 0, &[]);
    follower.set_step_notes(HAT, 3, &hit());
    follower.set_step_notes(HAT, 16 + 9, &hit());
    follower.set_playing(true);
    follower.follow(&leader);
    let mut host = Host::new(48_000.0, &leader, &follower, true);
    // Four of the leader's bars, 6000 samples a step.
    host.both(4 * 96_000 / BLOCK);
    assert_eq!(
        onsets(&host.followed),
        [3, 25, 32 + 3, 32 + 25].map(|step| step * 6_000)
    );
    assert_eq!(leader.snapshot().step, Some(15));
    assert_eq!(follower.snapshot().step, Some(31));
    assert_eq!(follower.snapshot().count, Some(63));
}

#[test]
fn a_follower_can_play_on_its_own_again_and_finds_a_lost_leader() {
    let leader = ticks(KICK, &[0, 4, 8, 12], 120.0);
    leader.set_playing(true);
    let follower = ticks(HAT, &[0, 4, 8, 12], 90.0);
    follower.set_playing(true);
    follower.follow(&leader);
    let mut host = Host::new(48_000.0, &leader, &follower, false);
    host.both(200);
    // On its own it goes on from where it is, at its own tempo.
    follower.play_alone();
    let alone_from = host.followed.len();
    host.both(800);
    assert!(!follower.snapshot().following);
    let hits = onsets(&host.followed[alone_from..]);
    let gaps: Vec<usize> = hits.windows(2).map(|pair| pair[1] - pair[0]).collect();
    assert!(gaps.len() > 5);
    // (The first beat may still be on the step that was read before.)
    assert!(
        gaps[1..].iter().all(|gap| *gap == 32_000),
        "a beat at 90 BPM: {gaps:?}"
    );

    // Following again, then the leader goes away.
    follower.follow(&leader);
    host.both(100);
    assert!(follower.snapshot().following);
    let mut engine = host.follower;
    drop(host.leader);
    drop(leader);
    let mut out = [[0.0; 2]; BLOCK];
    engine.render(&mut out);
    assert!(!follower.snapshot().following);
    assert!(!follower.is_following());
}

#[test]
fn an_engine_does_not_follow_itself_or_its_own_follower() {
    let one = Controls::new();
    let two = Controls::new();
    assert!(!one.follow(&one));
    assert!(two.follow(&one));
    assert!(!one.follow(&two), "never in a circle");
}

#[test]
fn a_follower_keeps_to_a_slowed_leader() {
    // The laptop's slowdown runs the leader's whole engine at half speed: a
    // follower follows its clock (it plays on the leader's slowed steps),
    // not its pitch, and never has to join afresh.
    for follower_first in [true, false] {
        let leader = ticks(HAT, &[0, 4, 8, 12], 120.0);
        leader.set_playing(true);
        let follower = ticks(OPEN_HAT, &[2, 6, 10, 14], 120.0);
        follower.set_playing(true);
        follower.follow(&leader);
        let mut host = Host::new(48_000.0, &leader, &follower, follower_first);
        host.both(100);
        leader.set_global(GlobalParam::Slow, 1.0);
        let mut apart = 0_u64;
        for block in 0..1700 {
            if block == 1200 {
                leader.set_global(GlobalParam::Slow, 0.0);
            }
            host.both(1);
            if let (Some(led), Some(followed)) =
                (leader.snapshot().count, follower.snapshot().count)
            {
                apart = apart.max(led.abs_diff(followed));
            }
        }
        assert!(
            apart <= 1,
            "follower first: {follower_first}: {apart} steps apart"
        );
        // Each of its offbeats falls half way between two of the leader's
        // beats, however slow those are. (Looked at where the speed holds
        // steady: while it is changing, half way through a beat of the song
        // is not half way through it in time.)
        let led = onsets(&host.led);
        let followed = onsets(&host.followed);
        assert!(followed.len() + 1 >= led.len() && followed.len() <= led.len() + 1);
        let mut checked = 0;
        for hit in &followed {
            let Some(after) = led.iter().position(|beat| beat > hit) else {
                continue;
            };
            if after < 2 || after + 1 >= led.len() {
                continue;
            }
            let gaps = [
                led[after - 1] - led[after - 2],
                led[after] - led[after - 1],
                led[after + 1] - led[after],
            ];
            let steady = gaps
                .iter()
                .all(|gap| (*gap as f64 - gaps[1] as f64).abs() < gaps[1] as f64 * 0.01);
            if !steady {
                continue;
            }
            let (before, next) = (led[after - 1] as f64, led[after] as f64);
            let half = (before + next) / 2.0;
            assert!(
                (*hit as f64 - half).abs() < (next - before) * 0.01,
                "follower first: {follower_first}: {hit} between {before} and {next}"
            );
            checked += 1;
        }
        assert!(checked > 10, "{checked}");
    }
}

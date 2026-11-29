#[compute]
#version 450
// The far crowd, worked out on the graphics card: what `Dance` and `Creature`
// do on the processor for an alien near the camera, done here for every alien
// at once, for the ones that are too far away to be worth nodes of their own.
// `FarCrowd` runs it once a frame, in two passes:
//
//   pass 0, one thread an alien: the dance (`Dance.apply`), then the body's
//     springs as `Creature` has them for an alien standing on its spot
//     (`_move_body`, `_move_head`, `_move_arms`), then where each segment of
//     its body is (`_frame_body`). Its springs are kept from frame to frame
//     in `states`, so a far alien moves with the same lag and overshoot as a
//     near one.
//   pass 1, one thread a part: where that blob, noodle or eye is, written
//     straight into its MultiMesh (`_place_legs`, `_move_arms`, `bend`).
//
// What a far alien leaves out, against a near one: its feet never step (it
// stands on its spot), antennae, tails and the like hold still, nothing in
// the air (a jump is the whole of it going up), and its hands follow the
// dance in its own space, not the world's. Everything else is the same
// formula with the same numbers: keep the two in step (`dance.gd`,
// `creature.gd`).
//
// Iteration 9, package F: pass 0 also decides how each alien is drawn: not
// at all when the ball it dances inside is out of the picture (`view`), in
// full within `full_within` of the eye or in the pool of a moving spot, and
// rough (`CreatureParts.rough_blob`: the same shapes with fewer sides) from
// further off. Pass 1 writes only what is drawn, packed at the front of the
// MultiMesh of its kind and detail (a counter each, `counts`), and
// `FarCrowd` copies the counts into the MultiMeshes' draw commands: what is
// left out costs the card nothing.

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

// What each alien is (see `FarAlien`): written when the crowd is made.
const int ALIEN = 28;
layout(set = 0, binding = 0, std430) restrict readonly buffer Aliens {
	vec4 v[];
} aliens;

// What changes now and then: its spot, whether it is drawn here, floating.
const int DYN = 3;
layout(set = 0, binding = 1, std430) restrict readonly buffer Dynamic {
	vec4 v[];
} dyn;

// Its springs, from frame to frame.
const int STATE = 18;
layout(set = 0, binding = 2, std430) restrict buffer States {
	vec4 v[];
} states;

// Pass 0 writes how it stands this frame, pass 1 reads it.
const int POSE = 24;
layout(set = 0, binding = 3, std430) restrict buffer Poses {
	vec4 v[];
} poses;

// Every part of every far alien.
const int PART = 6;
layout(set = 0, binding = 4, std430) restrict readonly buffer Parts {
	vec4 v[];
} parts;

// The MultiMeshes: balls, pills, boxes, drums, noodles, eyes, and the rings
// of what is worn; in full, then rough. An instance is twenty floats: three
// rows of its transform, its colour, its custom data.
layout(set = 0, binding = 5, std430) restrict writeonly buffer Balls { vec4 v[]; } balls;
layout(set = 0, binding = 6, std430) restrict writeonly buffer Pills { vec4 v[]; } pills;
layout(set = 0, binding = 7, std430) restrict writeonly buffer Boxes { vec4 v[]; } boxes;
layout(set = 0, binding = 8, std430) restrict writeonly buffer Drums { vec4 v[]; } drums;
layout(set = 0, binding = 9, std430) restrict writeonly buffer Noodles { vec4 v[]; } noodles;
layout(set = 0, binding = 10, std430) restrict writeonly buffer Eyes { vec4 v[]; } eyes;
layout(set = 0, binding = 11, std430) restrict writeonly buffer Rings { vec4 v[]; } rings;
layout(set = 0, binding = 12, std430) restrict writeonly buffer RoughBalls { vec4 v[]; } rough_balls;
layout(set = 0, binding = 13, std430) restrict writeonly buffer RoughPills { vec4 v[]; } rough_pills;
layout(set = 0, binding = 14, std430) restrict writeonly buffer RoughBoxes { vec4 v[]; } rough_boxes;
layout(set = 0, binding = 15, std430) restrict writeonly buffer RoughDrums { vec4 v[]; } rough_drums;
layout(set = 0, binding = 16, std430) restrict writeonly buffer RoughNoodles { vec4 v[]; } rough_noodles;
layout(set = 0, binding = 17, std430) restrict writeonly buffer RoughEyes { vec4 v[]; } rough_eyes;
layout(set = 0, binding = 18, std430) restrict writeonly buffer RoughRings { vec4 v[]; } rough_rings;

// How many instances of each MultiMesh this frame (kind + 7 x detail),
// counted up as they are written; `FarCrowd` clears them before and copies
// them into the draws after.
const int KINDS = 7;
layout(set = 0, binding = 19, std430) restrict buffer Counts { uint c[]; } counts;

// Where the eye is and what it sees, in the crowd's space (`FarCrowd._view`):
//   0       the eye, and how far off an alien is drawn in full
//   1 to 6  the picture's sides: inside where dot(xyz, p) + w >= 0
//   7       x how many pools of light there are
//   8 to 15 the pools of the moving spots on the floor: x, z, radius
layout(set = 0, binding = 20, std430) restrict readonly buffer View { vec4 v[]; } view;
// How an alien is drawn (in `poses`, row 23's w): in full, rough, or not.
const int FULL = 0, ROUGH = 1, LEFT_OUT = 2;
// An alien this near a pool's edge (metres) is in its light.
const float IN_A_POOL = 0.4;

// The clock, read from `DanceClock` once a frame (see `FarCrowd._clock`).
layout(push_constant, std430) uniform Params {
	float v[32];
} pc;

#define PASS pc.v[0]
#define COUNT int(pc.v[1])
#define DELTA pc.v[2]
#define BEAT pc.v[3]
#define BPS pc.v[4]
#define SECONDS pc.v[5]
#define ENERGY pc.v[6]
#define OPEN pc.v[7]
#define FX pc.v[8]
#define PUSH pc.v[9]
#define GRAVITY pc.v[10]
#define PUNCH(i) pc.v[12 + (i)]
#define ALIVE(i) pc.v[18 + (i)]
#define PITCH(i) pc.v[24 + (i)]

const float PI = 3.14159265358979;
const float TAU = 6.28318530717959;

// Creature
const float MAX_DELTA = 1.0 / 30.0;
const float HIPS_FAST = 17.0;
const float HIPS_RING = 0.42;
const float LEAN_FAST = 13.0;
const float LEAN_RING = 0.38;
const float TOP_FAST = 10.0;
const float TOP_RING = 0.34;
const float SQUASH_FAST = 21.0;
const float SQUASH_RING = 0.36;
const float HEAD_FAST = 15.0;
const float HEAD_RING = 0.5;
const float HAND_FAST = 13.0;
const float HAND_RING = 0.4;
const float WADDLE = 0.25;
const float WADDLE_ROLL = 0.3;
const float ARM_STRETCH = 1.7;
const float HEAD_TURN = 0.9;
const float HEAD_NOD = 0.45;
const float EYE_TURN = 0.6;
const float BLINK_TIME = 0.16;
// Dance
const float AHEAD = 0.07;
const float QUICKEST = 0.3;
const float CALM_QUICKEST = 0.9;
const float HIT_FADE = 3.5;
const float HOLD = 1.0;
const float LONG_HOLD = 2.0;
const float WIND_UP = 0.4;
const float QUARTER = PI / 2.0;
const float JELLY_RATE = 3.2;
const float JELLY_SETTLE = 4.0;
const float BOBBLE_RATE = 2.6;
const float NOTCH = 0.42;
const float BEATS_A_BAR = 4.0;
// Alien
const float TURN_SPEED = 9.0;
// Liftoff
const float SPRING = 1.5;
const float DAMP = 0.9;
// CreatureParts
const float THINNEST = 0.4;

const vec3 FIST_LOW = vec3(0.25, 0.2, -0.45);
const vec3 FIST_HIGH = vec3(0.2, 1.05, -0.15);
const vec3 FIST_REST = vec3(0.3, 0.05, -0.35);
const vec3 ROOF_LOW = vec3(0.35, 0.5, -0.2);
const vec3 ROOF_HIGH = vec3(0.3, 1.12, -0.1);
const vec3 POINT_UP = vec3(0.7, 0.9, -0.1);
const vec3 POINT_DOWN = vec3(-0.5, -0.5, -0.4);
const vec3 FLAP_IN = vec3(0.3, -0.1, 0.05);
const vec3 FLAP_OUT = vec3(1.05, 0.3, 0.0);
const vec3 STAR = vec3(0.85, 0.55, 0.0);
const vec3 SKY = vec3(0.3, 1.2, -0.05);
const vec3 ROBOT[4] = vec3[4](
	vec3(0.15, 1.0, -0.1), vec3(1.0, 0.1, 0.0), vec3(0.1, 0.05, -1.0), vec3(0.5, -0.25, -0.45)
);
const vec3 GUARD = vec3(0.22, 0.4, -0.35);
const vec3 JAB = vec3(0.05, 0.45, -1.05);
const vec3 FISH[4] = vec3[4](
	vec3(0.95, 0.35, -0.4), vec3(0.08, 0.35, -0.6), vec3(0.3, 0.75, -0.5), vec3(0.3, 0.0, -0.5)
);
const vec3 VOGUE[4] = vec3[4](
	vec3(-0.15, 0.85, -0.35), vec3(0.25, 1.1, -0.15), vec3(0.5, 0.7, -0.25), vec3(0.05, 0.5, -0.5)
);
const vec3 BEHIND_HEAD = vec3(-0.1, 1.0, 0.2);
const vec3 CORD_LOW = vec3(-0.25, -0.45, -0.5);
const vec3 CORD_HIGH = vec3(0.75, 0.8, 0.15);
const vec3 HANDLE = vec3(0.15, 0.0, -0.6);
const vec3 BATON[4] = vec3[4](
	vec3(0.25, 0.1, -0.55), vec3(-0.15, 0.35, -0.5), vec3(0.65, 0.35, -0.45), vec3(0.3, 0.85, -0.4)
);
const vec3 CHEST = vec3(0.12, 0.35, -0.35);
const vec3 FLAIL[8] = vec3[8](
	vec3(0.9, 0.9, -0.2), vec3(1.0, -0.2, -0.3), vec3(-0.3, 0.8, -0.4), vec3(0.2, 1.25, 0.2),
	vec3(0.6, 0.2, -0.9), vec3(0.7, 0.5, 0.5), vec3(-0.4, -0.2, -0.5), vec3(1.1, 0.5, 0.0)
);
const vec3 HIP = vec3(0.45, -0.2, 0.05);
const vec3 HIGH = vec3(0.35, 1.1, -0.05);
const vec3 CLAPS_APART = vec3(0.4, 1.0, -0.15);
// A star's moves (iteration 9, package D).
const vec3 HYPE_LOW = vec3(0.3, 0.75, -0.2);
const vec3 HYPE_HIGH = vec3(0.22, 1.25, -0.2);
const vec3 HYPE_OUT = vec3(0.3, 0.7, -1.0);
const vec3 STRUM_UP = vec3(0.0, 0.1, -0.5);
const vec3 STRUM_DOWN = vec3(0.12, -0.35, -0.4);
const vec3 NECK = vec3(0.95, 0.4, -0.45);
const vec3 YOU = vec3(0.15, 0.6, -1.1);

// DanceStyle's enums, in their order.
const int BOUNCE = 0, SWAY = 1, ROCK = 2, TWIST = 3, STOMP = 4, PUMP = 5, HULA = 6, HOP = 7,
		STEP = 8, SHRUG = 9, JACK = 10, RUN = 11, SHUFFLE = 12, JELLY = 13, TICK = 14, MELT = 15,
		WIND = 16, BODYROLL = 17;
const int A_HANG = 0, A_PUMP = 1, A_SWITCH = 2, A_ROOF = 3, A_WAVE = 4, A_POINT = 5, A_ROBOT = 6,
		A_CLAP = 7, A_ROLL = 8, A_FLAP = 9, A_FOLLOW = 10, A_LASSO = 11, A_SHAKE = 12, A_SWING = 13,
		A_PUNCH = 14, A_FISH = 15, A_VOGUE = 16, A_SPRINKLER = 17, A_MOWER = 18, A_RIPPLE = 19,
		A_WINDMILL = 20, A_FLAIL = 21, A_CONDUCT = 22, A_HYPE = 23, A_GUITAR = 24;
const int H_STILL = 0, H_NOD = 1, H_BANG = 2, H_TILT = 3, H_LOOK = 4, H_UP = 5, H_WAG = 6,
		H_CIRCLE = 7, H_OWL = 8, H_BOBBLE = 9;
const int X_NONE = 0, X_JUMP = 1, X_SPIN = 2, X_DROP = 3, X_FREEZE = 4, X_TURN = 5, X_SHIMMY = 6,
		X_STRETCH = 7, X_BOW = 8, X_PIROUETTE = 9, X_POSE = 10, X_CLAPS = 11, X_HELLO = 12,
		X_CALLOUT = 13;
const int EAR_BASS = 3;

// A part's role (see `FarAlien`).
const int ROLE_MOUTH = 4, ROLE_EYE = 5, ROLE_HAND = 8, ROLE_ARM = 9, ROLE_FOOT = 10, ROLE_LEG = 11;

// --- small things ---

float fposmod(float x, float y) {
	return x - y * floor(x / y);
}

// (GLSL leaves `%` of a negative number undefined.)
int posmod(int x, int y) {
	return x - y * int(floor(float(x) / float(y)));
}

float move_toward(float from, float to, float by) {
	return abs(to - from) <= by ? to : from + sign(to - from) * by;
}

// Godot's rotations, as columns.
mat3 rot_x(float a) {
	float c = cos(a), s = sin(a);
	return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, s), vec3(0.0, -s, c));
}

mat3 rot_y(float a) {
	float c = cos(a), s = sin(a);
	return mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c));
}

mat3 rot_z(float a) {
	float c = cos(a), s = sin(a);
	return mat3(vec3(c, s, 0.0), vec3(-s, c, 0.0), vec3(0.0, 0.0, 1.0));
}

// `Basis.from_euler`, in its usual order (YXZ).
mat3 euler(vec3 e) {
	return rot_y(e.y) * rot_x(e.x) * rot_z(e.z);
}

// A random number from 0 to 1 that only depends on a counter.
float hash(uint n) {
	n = (n << 13u) ^ n;
	n = n * (n * n * 15731u + 789221u) + 1376312589u;
	return float(n & 0x7fffffffu) / float(0x7fffffff);
}

vec4 A(int a, int i) {
	return aliens.v[a * ALIEN + i];
}

// How it is drawn: left out if the ball round `middle` is out of the
// picture, in full near the eye or in a pool of light, rough further off.
int detail_of(vec3 middle, float ball) {
	for (int i = 1; i <= 6; i++) {
		vec4 side = view.v[i];
		if (dot(side.xyz, middle) + side.w < -ball) {
			return LEFT_OUT;
		}
	}
	if (distance(middle, view.v[0].xyz) <= view.v[0].w) {
		return FULL;
	}
	int pools = int(view.v[7].x);
	for (int i = 0; i < pools && i < 8; i++) {
		vec4 pool = view.v[8 + i];
		if (distance(middle.xz, pool.xy) <= pool.z + IN_A_POOL) {
			return FULL;
		}
	}
	return ROUGH;
}

// --- pass 0: the dance and the springs ---

// What a dance asks of the body this frame (`CreaturePose`).
struct Pose {
	vec3 hips;
	float pitch, roll, twist, squash, nod, turn, tilt, lids, mouth;
	vec3 hands[4];
	vec3 goals[4];
	float pulls[4];
	float feet[6];
};

// How crisp the dancer being worked out is (`Dance._crisp`, by its skill):
// set at the top of its dance, for `hit`.
float crisp = 1.0;

float hit(float phase, float every) {
	return exp(-phase * every * HIT_FADE * crisp);
}

float every_of(float beats, float quickest) {
	for (int i = 0; i < 8 && beats < quickest; i++) {
		beats *= 2.0;
	}
	return beats;
}

void main_alien(int a) {
	int s = a * STATE;
	int p = a * POSE;
	vec4 home = dyn.v[a * DYN + 0];
	vec4 mood = dyn.v[a * DYN + 1];
	vec4 lift = dyn.v[a * DYN + 2];
	vec4 body = A(a, 1);
	float hip_height = body.x;
	int count = int(body.y);
	float bounce_ = body.z;
	float floppy = body.w;
	vec4 joints = A(a, 2);
	vec4 carry = A(a, 3);
	vec4 sup = A(a, 4);
	vec4 arm_info = A(a, 5);
	int hands = int(arm_info.x);
	float arm_length = arm_info.y;
	float hand_radius = arm_info.z;
	int arm_segment = int(arm_info.w);
	vec4 leg_info = A(a, 14);
	int legs = int(leg_info.x);
	vec4 d_ear = A(a, 17);
	vec4 d_groove = A(a, 18);
	vec4 d_arms = A(a, 19);
	vec4 d_head = A(a, 20);
	vec4 d_accent = A(a, 21);
	vec4 d_style = A(a, 22);
	vec4 dims = A(a, 23);
	vec4 dims2 = A(a, 24);
	vec4 dims3 = A(a, 25);
	// How many figures, every how many bars it changes, which it starts
	// on, how crisp; the second to fourth figures, and how far its hands get.
	vec4 d_more = A(a, 26);
	vec4 d_figures = A(a, 27);
	float room = dims.x, hop = dims.y, lift_ = dims.z, wide_ = dims.w;
	float deep = dims2.x, reach = dims2.y, leap_time = dims2.z, leap_height = dims2.w;
	float way = d_style.y;
	int lead_hand = int(d_style.z);
	uint poses_packed = uint(d_style.w);

	float delta = min(DELTA, MAX_DELTA);

	vec4 st_hips = states.v[s + 0];
	vec4 st_hips_speed = states.v[s + 1];
	vec4 st_lean = states.v[s + 2];
	vec4 st_lean_speed = states.v[s + 3];
	vec4 st_head = states.v[s + 4];
	vec4 st_head_speed = states.v[s + 5];
	vec4 st_look = states.v[s + 14];
	vec4 st_blink = states.v[s + 15];
	vec4 st_lift = states.v[s + 16];
	vec3 hand_at[4];
	vec3 hand_speed[4];
	for (int i = 0; i < 4; i++) {
		hand_at[i] = states.v[s + 6 + i].xyz;
		hand_speed[i] = states.v[s + 10 + i].xyz;
	}
	// Where the shoulders were last frame (what `creature.shoulder` reads
	// while the dance runs).
	mat4x3 last[4];
	for (int i = 0; i < 4; i++) {
		last[i] = transpose(mat3x4(poses.v[p + 1 + i * 3], poses.v[p + 2 + i * 3], poses.v[p + 3 + i * 3]));
	}
	vec3 shoulders[4];
	vec3 hangs[4];
	float sides[4];
	for (int i = 0; i < 4; i++) {
		vec4 sh = A(a, 6 + i);
		shoulders[i] = sh.xyz;
		sides[i] = sh.w;
		hangs[i] = A(a, 10 + i).xyz;
	}

	bool fresh = st_lift.w < 0.5;
	if (fresh) {
		// The first frame: standing at rest, as `settle` leaves it.
		st_hips = vec4(0.0, hip_height, 0.0, 1.0);
		st_hips_speed = vec4(0.0);
		st_lean = vec4(0.0);
		st_lean_speed = vec4(0.0);
		st_head = vec4(0.0);
		st_head_speed = vec4(0.0, 0.0, 0.0, dims3.z);
		st_look = vec4(0.0, 0.0, dims3.w, -1.0);
		st_blink = vec4(sup.w, 0.0, 0.5, 0.0);
		st_lift = vec4(0.0, 0.0, -1.0, 1.0);
		float at = hip_height;
		for (int i = 0; i < 4; i++) {
			at += i > 0 ? joints[i] : 0.0;
			last[i] = mat4x3(vec3(1.0, 0.0, 0.0), vec3(0.0, 1.0, 0.0), vec3(0.0, 0.0, 1.0),
					vec3(0.0, at, 0.0));
		}
	}
	float time = st_head_speed.w + delta;
	uint rng = uint(dims3.y) * 9781u + uint(st_blink.w);

	// --- Dance.apply ---
	Pose pose;
	pose.hips = vec3(0.0);
	pose.pitch = 0.0; pose.roll = 0.0; pose.twist = 0.0; pose.squash = 1.0;
	pose.nod = 0.0; pose.turn = 0.0; pose.tilt = 0.0; pose.lids = 0.0; pose.mouth = 0.0;
	for (int i = 0; i < 4; i++) {
		pose.hands[i] = vec3(0.0);
		pose.goals[i] = vec3(0.0);
		pose.pulls[i] = 0.0;
	}
	for (int i = 0; i < 6; i++) {
		pose.feet[i] = 0.0;
	}
	float leap = -1.0;
	float dance_turn = 0.0;
	float follow = st_blink.z;
	crisp = d_more.w;
	float reaches = d_figures.w;

	float go = ENERGY;
	if (go > 0.0) {
		int ear = int(d_ear.x);
		float punch = PUNCH(ear);
		float hit_ = 1.0 + d_ear.z * punch;
		float drive = go * mix(d_ear.y, 1.0, ALIVE(ear)) * (0.5 + 0.5 * OPEN);
		float beat = BEAT + AHEAD * BPS;
		float quickest = mix(CALM_QUICKEST, QUICKEST, ENERGY) * BPS;
		vec3 over_goals[4];
		float over_pulls[4];
		for (int i = 0; i < 4; i++) {
			over_goals[i] = vec3(0.0);
			over_pulls[i] = 0.0;
		}

		// Which of its figures it dances (`DanceStyle.figure_at`), and that
		// figure's moves.
		int groove = int(d_groove.x);
		int arms_move = int(d_arms.x);
		int head_move = int(d_head.x);
		int moves = int(d_more.x);
		if (moves > 1) {
			float span = max(d_more.y, 1.0) * BEATS_A_BAR;
			int figure = posmod(int(floor(beat / span)) + int(d_more.z), moves);
			if (figure > 0) {
				int packed = int(d_figures[figure - 1]);
				groove = packed % 32;
				arms_move = (packed / 32) % 32;
				head_move = packed / 1024;
			}
		}

		// The accent.
		int accent = int(d_accent.x);
		if (accent != X_NONE) {
			float span = d_accent.y * BEATS_A_BAR;
			float accent_beat = d_accent.z;
			float back = 0.0;
			if (accent == X_JUMP || accent == X_SPIN) {
				float until = span - fposmod(BEAT - accent_beat, span);
				float air = leap_time * BPS;
				if (!(go < 0.9 || until > air + WIND_UP)) {
					if (until > air) {
						float down = 1.0 - (until - air) / WIND_UP;
						pose.hips.y -= room * down;
						pose.squash -= 0.14 * down;
						back = down * 0.7;
					} else {
						leap = 1.0 - until / air;
						if (accent == X_SPIN) {
							dance_turn = TAU * way * smoothstep(0.0, 1.0, leap);
						}
						back = 1.0;
					}
				}
			} else if (accent == X_TURN) {
				if (posmod(int(floor((beat - accent_beat) / span)), 2) == 1) {
					dance_turn = QUARTER * way;
				}
			} else {
				float lasts = (accent == X_CLAPS || accent == X_HELLO) ? LONG_HOLD : HOLD;
				float since = fposmod(beat - accent_beat, span);
				if (since < lasts) {
					float hold = min((lasts - since) * 4.0, 1.0);
					float size = d_accent.w * go;
					// What it does with its hands (`Dance._over`): the leading
					// hand to one place, the others to another (none: left to
					// the arms' own move), or a clap over the head.
					vec3 lead_to = vec3(0.0);
					vec3 other_to = vec3(0.0);
					float over_amount = 0.0;
					float clap = -1.0;
					if (accent == X_DROP) {
						pose.hips.y -= room * 1.5 * hold * size;
						pose.squash -= 0.22 * hold * size;
						pose.nod += 0.3 * hold * size;
						back = hold * 0.8;
					} else if (accent == X_FREEZE) {
						pose.roll += 0.14 * way * hold * size;
						pose.nod -= 0.25 * hold * size;
						lead_to = STAR;
						other_to = STAR;
						over_amount = hold * go;
						back = hold;
					} else if (accent == X_SHIMMY) {
						float shake = beat * TAU * (BPS < 2.4 ? 2.0 : 1.0);
						pose.roll += sin(shake) * 0.17 * hold * size;
						pose.twist += cos(shake) * 0.3 * hold * size;
						lead_to = FLAP_OUT;
						other_to = FLAP_OUT;
						over_amount = hold * go * 0.8;
						back = hold * 0.6;
					} else if (accent == X_STRETCH) {
						float up = exp(-since * 3.0);
						pose.squash += 0.28 * up * size;
						pose.nod -= 0.35 * up * size;
						lead_to = SKY;
						other_to = SKY;
						over_amount = min(up * 1.6, 1.0) * go;
						back = up * 0.7;
					} else if (accent == X_BOW) {
						pose.pitch += 0.8 * hold * size;
						pose.nod += 0.35 * hold * size;
						pose.hips.z += wide_ * 0.25 * hold * size;
						pose.hips.y -= room * 0.4 * hold * size;
						back = hold * 0.9;
					} else if (accent == X_PIROUETTE) {
						pose.twist += TAU * way * smoothstep(0.0, 1.0, since / lasts);
						lead_to = SKY;
						other_to = SKY;
						over_amount = hold * go * 0.6;
						back = hold * 0.5;
					} else if (accent == X_POSE) {
						pose.tilt += 0.28 * way * hold * size;
						pose.nod -= 0.2 * hold * size;
						pose.roll += 0.1 * way * hold * size;
						pose.hips.x += wide_ * 0.12 * way * hold * size;
						lead_to = HIGH;
						other_to = HIP;
						over_amount = hold * go;
						back = hold;
					} else if (accent == X_CLAPS) {
						clap = hit(fposmod(since, 1.0), 1.0);
						over_amount = hold * go;
						pose.nod -= 0.2 * hold * size;
						back = hold * 0.5;
					} else if (accent == X_HELLO) {
						lead_to = HIGH + vec3(0.3 * sin(since * TAU), 0.0, 0.0);
						over_amount = hold * go;
						pose.tilt += 0.15 * way * hold * size;
						back = hold * 0.3;
					} else if (accent == X_CALLOUT) {
						pose.nod -= 0.3 * hold * size;
						pose.pitch -= 0.12 * hold * size;
						pose.tilt += 0.12 * way * hold * size;
						lead_to = YOU;
						other_to = HIP;
						over_amount = hold * go;
						back = hold * 0.8;
					}
					if (over_amount > 0.0) {
						for (int h = 0; h < hands; h++) {
							vec3 shoulder = last[arm_segment] * vec4(shoulders[h], 1.0);
							if (clap >= 0.0) {
								vec3 apart = shoulder
										+ vec3(sides[h] * CLAPS_APART.x, CLAPS_APART.y, CLAPS_APART.z) * reach;
								vec3 together = vec3(sides[h] * 0.03, shoulder.y + reach, -0.2 * reach);
								over_goals[h] = mix(apart, together, clap);
								over_pulls[h] = over_amount;
								continue;
							}
							bool leads = h % 2 == lead_hand;
							if (!leads && other_to == vec3(0.0)) {
								continue;
							}
							vec3 to = leads ? lead_to : other_to;
							to.x *= sides[h];
							over_goals[h] = shoulder + to * reach;
							over_pulls[h] = over_amount;
						}
					}
				}
			}
			drive *= 1.0 - back;
		}

		// The groove.
		{
			float every = every_of(d_groove.y, quickest);
			float at = (beat - d_groove.z) / every;
			int count_ = int(floor(at));
			float phase = at - float(count_);
			float side = posmod(count_, 2) == 0 ? 1.0 : -1.0;
			float pulse = hit(phase, every) * hit_;
			float size = drive * d_groove.w;
			if (groove == BOUNCE) {
				pose.hips.y -= pulse * room * 0.8 * size;
				pose.squash -= pulse * 0.12 * size;
			} else if (groove == SWAY) {
				pose.hips.x += side * wide_ * 0.2 * size;
				pose.roll += side * 0.13 * size;
				pose.hips.y -= pulse * room * 0.3 * size;
				float tap = sin(min(phase * every * 2.0, 1.0) * PI) * lift_ * 0.5 * size;
				for (int l = 0; l < legs; l++) {
					float leg_side = A(a, 15 + l / 4)[l % 4];
					if (leg_side * side < 0.0) {
						pose.feet[l] += tap;
					}
				}
			} else if (groove == ROCK) {
				pose.pitch += (pulse * 0.32 - 0.07) * size;
				pose.hips.y -= pulse * room * 0.35 * size;
			} else if (groove == TWIST) {
				pose.twist += side * 0.6 * size;
				pose.roll += side * 0.05 * size;
				pose.hips.y -= pulse * room * 0.3 * size;
			} else if (groove == STOMP) {
				if (legs > 0) {
					int landed = posmod(count_, legs);
					float rise = max(phase * 2.0 - 1.0, 0.0);
					pose.feet[(landed + 1) % legs] += sin(rise * rise * PI) * lift_ * size;
					float landed_side = A(a, 15 + landed / 4)[landed % 4];
					pose.roll += landed_side * 0.12 * pulse * size;
				}
				pose.hips.y -= pulse * room * 0.6 * size;
				pose.squash -= pulse * 0.08 * size;
			} else if (groove == PUMP) {
				pose.squash += (sin(phase * PI) * 0.14 - pulse * 0.22) * size;
			} else if (groove == HULA) {
				float round_ = at * PI * way;
				float across = cos(round_);
				float along = sin(round_);
				pose.hips.x += across * wide_ * 0.2 * size;
				pose.hips.z += along * wide_ * 0.2 * size;
				pose.roll -= across * 0.14 * size;
				pose.pitch += along * 0.14 * size;
			} else if (groove == HOP) {
				float air = max(phase * 2.0 - 1.0, 0.0);
				float up = 4.0 * air * (1.0 - air) * hop * size;
				pose.hips.y += up - pulse * room * 0.5 * size;
				pose.squash -= pulse * 0.14 * size;
				pose.twist += side * 0.25 * size;
				for (int l = 0; l < legs; l++) {
					pose.feet[l] += up * 0.9;
				}
			} else if (groove == STEP) {
				float x = mix(-side, side, smoothstep(0.0, 0.3, phase));
				pose.hips.x += x * wide_ * 0.22 * size;
				pose.hips.y -= pulse * room * 0.55 * size;
				pose.roll += x * 0.07 * size;
				pose.twist += x * 0.1 * size;
				float trail = sin(clamp((phase - 0.05) / 0.55, 0.0, 1.0) * PI);
				for (int l = 0; l < legs; l++) {
					float leg_side = A(a, 15 + l / 4)[l % 4];
					if (leg_side * side < 0.0) {
						pose.feet[l] += trail * lift_ * 0.6 * size;
					}
				}
			} else if (groove == SHRUG) {
				pose.squash += pulse * 0.1 * size;
				pose.roll -= side * pulse * 0.09 * size;
				for (int h = 0; h < hands; h++) {
					float raised = sides[h] * side > 0.0 ? 1.4 : 0.5;
					pose.hands[h].y += pulse * 0.16 * reach * raised * size;
				}
			} else if (groove == JACK) {
				float push = pulse - 0.3;
				pose.pitch += push * 0.32 * size;
				pose.hips.z += push * wide_ * 0.3 * size;
				pose.hips.y -= pulse * room * 0.45 * size;
			} else if (groove == RUN) {
				if (legs > 0) {
					pose.feet[posmod(count_, legs)] += sin(phase * PI) * lift_ * 1.2 * size;
				}
				pose.hips.y -= pulse * room * 0.55 * size;
				pose.pitch += (pulse * 0.12 - 0.08) * size;
			} else if (groove == SHUFFLE) {
				pose.twist += side * 0.32 * size;
				float half_ = at * 2.0;
				int flick = int(floor(half_));
				float flicked = half_ - float(flick);
				if (legs > 0) {
					pose.feet[posmod(flick, legs)] += sin(flicked * PI) * lift_ * 0.55 * size;
				}
				pose.hips.y -= hit(flicked, every * 0.5) * hit_ * room * 0.35 * size;
			} else if (groove == JELLY) {
				float since = phase * every / max(BPS, 0.1);
				float ring = exp(-since * JELLY_SETTLE) * hit_;
				pose.squash += sin(since * TAU * JELLY_RATE) * ring * 0.17 * size;
				pose.roll += sin(since * TAU * JELLY_RATE * 0.66) * ring * 0.14 * side * size;
				pose.pitch += cos(since * TAU * JELLY_RATE * 0.66) * ring * 0.08 * size;
				pose.hips.y -= pulse * room * 0.3 * size;
			} else if (groove == TICK) {
				pose.roll += side * (0.26 + 0.06 * pulse) * size;
				pose.hips.x -= side * wide_ * 0.1 * size;
				pose.squash -= pulse * 0.05 * size;
			} else if (groove == MELT) {
				float bar = fposmod(beat - d_groove.z, BEATS_A_BAR) / BEATS_A_BAR;
				float melt = smoothstep(0.0, 1.0, bar);
				float pop = hit(bar, BEATS_A_BAR) * hit_;
				pose.hips.y += (pop * hop * 0.5 - melt * room * 1.3) * size;
				pose.squash += (pop * 0.2 - melt * 0.24) * size;
			} else if (groove == WIND) {
				float into = fposmod(beat - d_groove.z, BEATS_A_BAR);
				float notches = 3.0 * (1.0 - smoothstep(0.0, 0.2, into));
				if (into >= 1.0) {
					notches = floor(into) - 1.0 + smoothstep(0.0, 0.12, into - floor(into));
				}
				pose.twist += notches * NOTCH * way * size;
				pose.hips.y -= pulse * room * 0.3 * size;
			} else if (groove == BODYROLL) {
				float wave = phase * TAU;
				pose.hips.z -= sin(wave) * wide_ * 0.28 * size;
				pose.pitch += sin(wave - 1.1) * 0.24 * size;
				pose.nod += sin(wave - 2.2) * 0.3 * size;
				pose.hips.y -= pulse * room * 0.35 * size;
			}
		}

		// The arms, each out to its own side (`Dance._put`).
		if (hands > 0 && arms_move != A_HANG) {
			float every = every_of(d_arms.y, quickest);
			float at = (beat - d_arms.z) / every;
			if (arms_move == A_CLAP) {
				every = every_of(2.0, quickest);
				at = (beat - 1.0) / every;
			}
			int count_ = int(floor(at));
			float phase = at - float(count_);
			float pulse = hit(phase, every);
			float pull = clamp(drive * 1.6, 0.0, 1.0) * reaches;
			for (int h = 0; h < hands; h++) {
				vec3 shoulder = last[arm_segment] * vec4(shoulders[h], 1.0);
				bool leads = h % 2 == lead_hand;
				bool put = false;
				vec3 to = vec3(0.0);
				if (arms_move == A_PUMP) {
					if (leads) {
						float up = h < 2 ? pulse : hit(fposmod(phase + 0.5, 1.0), every);
						to = mix(FIST_LOW, FIST_HIGH, up * hit_);
						put = true;
					}
				} else if (arms_move == A_SWITCH) {
					float up = posmod(count_ + h + h / 2, 2) == 0 ? pulse : 0.0;
					to = mix(FIST_REST, FIST_HIGH, up * hit_);
					put = true;
				} else if (arms_move == A_ROOF) {
					to = mix(ROOF_LOW, ROOF_HIGH, pulse * hit_);
					put = true;
				} else if (arms_move == A_WAVE) {
					float over_ = sin(at * PI);
					float lean = (h < 2 ? over_ : -over_) * sides[h];
					to = vec3(0.3 + lean * 0.45, 1.0 - abs(over_) * 0.12, -0.05);
					put = true;
				} else if (arms_move == A_POINT) {
					if (leads) {
						bool high = posmod(count_ + h / 2, 2) == 0;
						to = (high ? POINT_UP : POINT_DOWN) * (1.0 + 0.1 * pulse);
						put = true;
					}
				} else if (arms_move == A_ROBOT) {
					int step_ = posmod(count_ + h * 3, 8);
					int which = int((poses_packed >> uint(step_ * 2)) & 3u);
					to = ROBOT[which];
					put = true;
				} else if (arms_move == A_CLAP) {
					float low = h < 2 ? 0.0 : -0.3 * reach;
					vec3 apart = shoulder + vec3(sides[h] * 0.5, 0.05, -0.4) * reach;
					vec3 together = vec3(sides[h] * 0.04, shoulder.y + 0.05 * reach, -(deep * 0.5 + 0.3 * reach));
					pose.goals[h] = mix(apart, together, pulse) + vec3(0.0, low, 0.0);
					pose.pulls[h] = pull;
				} else if (arms_move == A_ROLL) {
					float round_ = (phase + float(h) * 0.5) * TAU * way;
					pose.goals[h] = vec3(
						sides[h] * 0.1 * reach,
						shoulder.y - 0.05 * reach + sin(round_) * 0.17 * reach,
						-(deep * 0.5 + 0.32 * reach) + cos(round_) * 0.17 * reach
					);
					pose.pulls[h] = pull;
				} else if (arms_move == A_FLAP) {
					to = mix(FLAP_IN, FLAP_OUT, pulse * hit_);
					put = true;
				} else if (arms_move == A_FOLLOW) {
					float high = leads ? follow : 0.8 - follow * 0.8;
					float out_ = 0.55 + 0.25 * punch;
					to = vec3(out_, mix(-0.25, 1.1, high), -0.3);
					put = true;
				} else if (arms_move == A_LASSO) {
					if (leads) {
						float round_ = (phase + float(h) * 0.25) * TAU * way;
						to = vec3(0.15 + cos(round_) * 0.42, 1.0, sin(round_) * 0.42);
						put = true;
					}
				} else if (arms_move == A_SHAKE) {
					float loud = 0.2 + punch;
					float shake = sin((SECONDS + dims3.x) * 40.0 + float(h) * 2.1);
					to = vec3(0.85, 0.45 + shake * 0.14 * loud, -0.1);
					put = true;
				} else if (arms_move == A_SWING) {
					float swing = sin(at * PI);
					to = vec3(0.28 + swing * 0.28 * sides[h], -0.2 + pulse * 0.1, -0.45);
					put = true;
				} else if (arms_move == A_PUNCH) {
					bool punching = posmod(count_ + h + h / 2, 2) == 0;
					to = punching ? mix(GUARD, JAB, pulse * hit_) : GUARD;
					put = true;
				} else if (arms_move == A_FISH) {
					to = FISH[posmod(count_, 4)] * (1.0 + 0.06 * pulse);
					if (h >= 2) {
						to.y -= 0.35;
					}
					put = true;
				} else if (arms_move == A_VOGUE) {
					to = VOGUE[posmod(count_ + (h % 2) * 2 + h / 2, 4)];
					put = true;
				} else if (arms_move == A_SPRINKLER) {
					float cycle = fposmod(at, 4.0);
					float angle = mix(-0.5, 1.0, floor(cycle * 2.0) / 5.0);
					if (cycle >= 3.0) {
						angle = mix(1.0, -0.5, smoothstep(3.0, 3.5, cycle));
					}
					to = leads ? vec3(sin(angle), 0.3, -cos(angle)) * 0.95 : BEHIND_HEAD;
					put = true;
				} else if (arms_move == A_MOWER) {
					to = leads ? mix(CORD_LOW, CORD_HIGH, pulse * hit_) : HANDLE;
					put = true;
				} else if (arms_move == A_RIPPLE) {
					float late = (0.5 + 0.5 * sides[h] * way) * 0.25 + float(h >> 1) * 0.1;
					float wave = sin((at * 0.5 - late) * TAU);
					to = vec3(0.95, 0.3 + wave * 0.35, -0.1);
					put = true;
				} else if (arms_move == A_WINDMILL) {
					float turns = (float(count_) + smoothstep(0.0, 0.7, phase)) * 0.5;
					float round_ = (turns + float(h % 2) * 0.5 + float(h >> 1) * 0.25) * TAU * way;
					to = vec3(0.6, cos(round_) * 0.8, sin(round_) * 0.8);
					put = true;
				} else if (arms_move == A_FLAIL) {
					int step_ = posmod(int(floor(at * 2.0)) + h * 3, 8);
					int first = int((poses_packed >> uint(step_ * 2)) & 3u);
					int second = int((poses_packed >> uint(((step_ + 5) % 8) * 2)) & 1u);
					to = FLAIL[first + 4 * second];
					put = true;
				} else if (arms_move == A_CONDUCT) {
					to = leads ? BATON[posmod(count_, 4)] + vec3(0.0, -0.1 * pulse, 0.0) : CHEST;
					put = true;
				} else if (arms_move == A_HYPE) {
					bool out_ = leads && posmod(count_, 2) == 1;
					to = out_ ? HYPE_OUT * (1.0 + 0.1 * pulse) : mix(HYPE_LOW, HYPE_HIGH, pulse * hit_);
					put = true;
				} else if (arms_move == A_GUITAR) {
					to = leads
							? mix(STRUM_UP, STRUM_DOWN, pulse * hit_)
							: NECK + vec3(-0.2 * abs(sin(at * PI * 0.5)), 0.0, 0.0);
					put = true;
				}
				if (put) {
					to.x *= sides[h];
					pose.goals[h] = shoulder + to * reach;
					pose.pulls[h] = pull;
				}
			}
			if (arms_move == A_FOLLOW) {
				float note = ear >= EAR_BASS ? PITCH(ear - EAR_BASS) : punch;
				follow = mix(follow, note, 1.0 - exp(-12.0 * DELTA));
			}
		}

		// The head.
		if (head_move != H_STILL) {
			float every = every_of(d_head.y, quickest);
			float at = (beat - d_head.z) / every;
			int count_ = int(floor(at));
			float phase = at - float(count_);
			float side = posmod(count_, 2) == 0 ? 1.0 : -1.0;
			float size = drive * d_head.w;
			if (head_move == H_NOD) {
				pose.nod += hit(phase, every) * hit_ * 0.4 * size;
			} else if (head_move == H_BANG) {
				float down = hit(phase, every) * hit_;
				pose.nod += down * 0.8 * size;
				pose.pitch += down * 0.14 * size;
			} else if (head_move == H_TILT) {
				pose.tilt += 0.32 * side * size;
			} else if (head_move == H_LOOK) {
				pose.turn += 0.65 * side * size;
			} else if (head_move == H_UP) {
				pose.nod -= hit(phase, every) * hit_ * 0.35 * size;
			} else if (head_move == H_WAG) {
				pose.turn += sin(phase * TAU) * 0.3 * size;
			} else if (head_move == H_CIRCLE) {
				float round_ = at * PI * way;
				pose.nod += cos(round_) * 0.22 * size;
				pose.tilt += sin(round_) * 0.22 * size;
			} else if (head_move == H_OWL) {
				int looks = posmod(count_, 4);
				float round_ = looks % 2 == 0 ? 0.0 : (looks == 1 ? 1.0 : -1.0);
				pose.turn += round_ * 1.5 * way * size;
			} else if (head_move == H_BOBBLE) {
				float since = phase * every / max(BPS, 0.1);
				float ring = exp(-since * 3.5) * hit_;
				pose.tilt += sin(since * TAU * BOBBLE_RATE) * ring * 0.35 * side * size;
				pose.nod += sin(since * TAU * BOBBLE_RATE * 1.2 + 1.0) * ring * 0.2 * size;
			}
		}

		pose.mouth += punch * d_style.x * go;
		pose.hips.y -= (d_ear.w * drive + (1.0 - OPEN) * 0.7 * go) * room;

		for (int h = 0; h < hands; h++) {
			float over_ = over_pulls[h];
			if (over_ <= 0.0) {
				continue;
			}
			vec3 to = over_goals[h];
			float pull = pose.pulls[h];
			if (pull > 0.0) {
				to = mix(pose.goals[h], to, over_);
			}
			pose.goals[h] = to;
			pose.pulls[h] = mix(pull, 1.0, over_);
		}

		float fx = FX * go;
		if (fx > 0.01) {
			float now = SECONDS + dims3.x;
			pose.squash += sin(now * 47.0) * 0.06 * fx;
			pose.roll += sin(now * 31.0) * 0.07 * fx;
			pose.nod -= 0.3 * fx;
			for (int h = 0; h < hands; h++) {
				pose.pulls[h] *= 1.0 - fx;
				float up = 1.25 + 0.12 * sin(now * 53.0 + float(h) * 2.0);
				pose.hands[h] += vec3(sides[h] * 0.35, up, 0.0) * (reach * fx);
			}
		}
	}

	// --- Alien._stand: a jump, and the turns a dance asks for ---
	float up = 0.0;
	float turned = st_blink.y;
	if (leap >= 0.0 && mood.y < 0.5) {
		up = 4.0 * leap * (1.0 - leap) * leap_height;
		turned = dance_turn;
	} else {
		turned = mod(turned + PI, TAU) - PI;
		turned = mix(turned, dance_turn, 1.0 - exp(-TURN_SPEED * DELTA));
	}

	// --- Afloat in the low-gravity moment, with no body (`_drift_alone`) ---
	float adrift = st_lift.x;
	float adrift_speed = st_lift.y;
	if (lift.w != st_lift.z) {
		// Lifted off just now: from the floor, at the speed it was given.
		st_lift.z = lift.w;
		if (mood.y > 0.5) {
			adrift = max(adrift, 0.001);
			adrift_speed = lift.x;
		}
	}
	if (mood.y > 0.5) {
		float want = max(mood.z, 0.3);
		adrift_speed += ((want - adrift) * SPRING - adrift_speed * DAMP) * DELTA;
		adrift_speed += PUSH;
	} else if (adrift > 0.0) {
		adrift_speed -= 9.8 * GRAVITY * DELTA;
	}
	adrift += adrift_speed * DELTA;
	if (adrift <= 0.0 && mood.y < 0.5) {
		adrift = 0.0;
		adrift_speed = 0.0;
	}
	if (adrift > 0.0) {
		up = max(adrift, 0.001);
	}

	// --- Creature._move_body, for one that stands still ---
	vec3 support = vec3(carry.w, 0.0, sup.x);
	vec3 shift = support * WADDLE * min(carry.x, 1.5);
	vec3 goal = vec3(shift.x, hip_height, shift.z * 0.4) + pose.hips;
	goal.x += sin(time * 0.7) * 0.012 * carry.x;
	vec3 hips = st_hips.xyz;
	vec3 hips_speed = st_hips_speed.xyz;
	hips_speed += ((goal - hips) * HIPS_FAST * HIPS_FAST - hips_speed * 2.0 * HIPS_RING * HIPS_FAST) * delta;
	hips += hips_speed * delta;
	hips.y = max(hips.y, 0.02);

	vec2 lean_goal = vec2(0.0);
	lean_goal.y += clamp(support.x / carry.z, -1.0, 1.0) * WADDLE_ROLL * 0.2 * carry.x;
	lean_goal += vec2(pose.pitch, pose.roll);
	vec2 lean = st_lean.xy;
	vec2 lean_speed = st_lean_speed.xy;
	lean_speed += ((lean_goal - lean) * LEAN_FAST * LEAN_FAST - lean_speed * 2.0 * LEAN_RING * LEAN_FAST) * delta;
	lean += lean_speed * delta;
	float loose = TOP_FAST / sqrt(floppy);
	vec2 top = st_lean.zw;
	vec2 top_speed = st_lean_speed.zw;
	top_speed += ((lean - top) * loose * loose - top_speed * 2.0 * TOP_RING * loose) * delta;
	top += top_speed * delta;
	float twist = st_head.w;
	twist = mix(twist, 0.0, 1.0 - exp(-10.0 * delta));

	float breath = sin(time * 1.9) * 0.012;
	float squash_goal = pose.squash + breath;
	float squash = st_hips.w;
	float squash_speed = st_hips_speed.w;
	squash_speed += ((squash_goal - squash) * SQUASH_FAST * SQUASH_FAST - squash_speed * 2.0 * SQUASH_RING * SQUASH_FAST) * delta;
	squash = clamp(squash + squash_speed * delta, 0.45, 1.7);

	// --- Creature._move_head, looking about as it pleases ---
	vec2 wander = st_look.xy;
	float wander_in = st_look.z - delta * carry.y;
	float blink = st_look.w;
	if (wander_in <= 0.0) {
		wander_in = mix(0.5, 3.2, hash(rng++));
		float far_ = hash(rng++) < 0.35 ? 1.1 : 0.35;
		wander = vec2(mix(-far_, far_, hash(rng++)), mix(-0.25, 0.3, hash(rng++)));
		if (hash(rng++) < 0.5 && blink < 0.0) {
			blink = 0.0;
		}
	}
	float yaw = wander.x;
	float pitch = wander.y;
	vec3 head_goal = vec3(
		clamp(pitch * 0.6, -HEAD_NOD, HEAD_NOD) - pose.nod,
		clamp(yaw * 0.6, -HEAD_TURN, HEAD_TURN) + pose.turn,
		pose.tilt + sin(time * 0.9 + 1.0) * 0.03
	);
	vec3 head = st_head.xyz;
	vec3 head_speed = st_head_speed.xyz;
	head_speed += ((head_goal - head) * HEAD_FAST * HEAD_FAST - head_speed * 2.0 * HEAD_RING * HEAD_FAST) * delta;
	head += head_speed * delta;
	vec2 look = vec2(clamp(yaw - head.y, -EYE_TURN, EYE_TURN), clamp(pitch - head.x, -0.45, 0.45));
	float blink_in = st_blink.x - delta;
	if (blink_in <= 0.0 && blink < 0.0) {
		blink = 0.0;
		blink_in = hash(rng++) < 0.15 ? 0.25 : mix(1.2, 5.0, hash(rng++));
	}
	float shut = 0.0;
	if (blink >= 0.0) {
		blink += delta / BLINK_TIME;
		shut = sin(min(blink, 1.0) * PI);
		if (blink >= 1.0) {
			blink = -1.0;
		}
	}
	float lid = max(max(sup.y, shut), pose.lids);

	// --- Creature._frame_body ---
	float wide = 1.0 / sqrt(squash);
	vec2 whip = top - lean;
	vec2 low = lean * 0.7;
	float turn = twist + pose.twist;
	if (count == 1) {
		low += whip + vec2(-head.x, 0.0) * 0.3;
		turn += head.y * 0.3;
	}
	mat3 basis0 = mat3(vec3(wide, 0.0, 0.0), vec3(0.0, squash, 0.0), vec3(0.0, 0.0, wide)) * euler(vec3(-low.x, turn, -low.y));
	mat4x3 frames[4];
	frames[0] = mat4x3(basis0[0], basis0[1], basis0[2], hips);
	vec2 each = count > 1 ? (lean * 0.3 + whip * 1.4) / float(count - 1) : vec2(0.0);
	for (int i = 1; i < 4; i++) {
		if (i >= count) {
			frames[i] = frames[i - 1];
			continue;
		}
		vec3 r = vec3(-each.x, 0.0, -each.y);
		if (i == count - 1) {
			r += vec3(head.x, head.y, -head.z);
		}
		mat3 jb = euler(r);
		mat3 pb = mat3(frames[i - 1]);
		vec3 at = frames[i - 1] * vec4(0.0, joints[i], 0.0, 1.0);
		mat3 nb = pb * jb;
		frames[i] = mat4x3(nb[0], nb[1], nb[2], at);
	}

	// --- Creature._move_arms, for one that stands still ---
	float fast = HAND_FAST / sqrt(floppy);
	vec3 drags[4];
	for (int h = 0; h < 4; h++) {
		drags[h] = vec3(0.0);
		if (h >= hands) {
			continue;
		}
		vec3 from = frames[arm_segment] * vec4(shoulders[h], 1.0);
		if (fresh) {
			hand_at[h] = from + hangs[h];
			hand_speed[h] = vec3(0.0);
		}
		vec3 local = from + hangs[h];
		local += vec3(sin(time * 1.3 + float(h) * 2.0), 0.0, cos(time * 0.9 + float(h))) * (0.025 * arm_length);
		local += pose.hands[h];
		local.y = max(local.y, hand_radius);
		if (pose.pulls[h] > 0.0) {
			local = mix(local, pose.goals[h], pose.pulls[h]);
		}
		hand_speed[h] += ((local - hand_at[h]) * fast * fast - hand_speed[h] * 2.0 * HAND_RING * fast) * delta;
		hand_at[h] += hand_speed[h] * delta;
		vec3 hand = hand_at[h];
		vec3 pull = hand - from;
		float most = arm_length * ARM_STRETCH;
		if (length(pull) > most) {
			hand = from + normalize(pull) * most;
		}
		if (hand.y < hand_radius) {
			hand.y = hand_radius;
			hand_speed[h].y = max(hand_speed[h].y, 0.0);
		}
		hand_at[h] = hand;
		drags[h] = hand_speed[h] * -0.12;
	}

	// --- keep it all for next frame ---
	states.v[s + 0] = vec4(hips, squash);
	states.v[s + 1] = vec4(hips_speed, squash_speed);
	states.v[s + 2] = vec4(lean, top);
	states.v[s + 3] = vec4(lean_speed, top_speed);
	states.v[s + 4] = vec4(head, twist);
	states.v[s + 5] = vec4(head_speed, time);
	for (int i = 0; i < 4; i++) {
		states.v[s + 6 + i] = vec4(hand_at[i], 0.0);
		states.v[s + 10 + i] = vec4(hand_speed[i], 0.0);
	}
	states.v[s + 14] = vec4(wander, wander_in, blink);
	states.v[s + 15] = vec4(blink_in, turned, follow, float(rng - uint(dims3.y) * 9781u));
	states.v[s + 16] = vec4(adrift, adrift_speed, st_lift.z, 1.0);

	// --- and how it stands, for the parts ---
	poses.v[p + 0] = vec4(home.x, home.y + up, home.z, home.w + turned);
	for (int i = 0; i < 4; i++) {
		mat3x4 rows = transpose(frames[i]);
		poses.v[p + 1 + i * 3] = rows[0];
		poses.v[p + 2 + i * 3] = rows[1];
		poses.v[p + 3 + i * 3] = rows[2];
	}
	for (int h = 0; h < 4; h++) {
		poses.v[p + 13 + h] = vec4(hand_at[h], 0.0);
		poses.v[p + 17 + h] = vec4(drags[h], 0.0);
	}
	poses.v[p + 21] = vec4(pose.mouth, lid, look);
	poses.v[p + 22] = vec4(pose.feet[0], pose.feet[1], pose.feet[2], pose.feet[3]);
	// How it is drawn this frame, if it is drawn here at all.
	int detail = LEFT_OUT;
	if (mood.x > 0.5) {
		vec4 reach = A(a, 14);
		detail = detail_of(vec3(home.x, home.y + up + reach.z, home.z), reach.w);
	}
	poses.v[p + 23] = vec4(pose.feet[4], pose.feet[5], mood.x, float(detail));
}

// --- pass 1: the parts ---

// `CreatureParts.bend`: a noodle laid from one point to another. Returns its
// transform, and its shape (bow, span, radius, tip) in `shape`.
mat4x3 bend(vec3 from, vec3 to, vec3 toward, float len, float radius, float tip, float least_bow, out vec4 shape) {
	vec3 chord = to - from;
	float span = length(chord);
	if (span < 0.001) {
		chord = vec3(0.0, -0.001, 0.0);
		span = 0.001;
	}
	vec3 along = chord / span;
	vec3 side = toward - along * dot(toward, along);
	if (dot(side, side) < 0.0001) {
		side = cross(along, abs(along.x) < 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0));
	}
	side = normalize(side);
	float bow = 0.0;
	if (span < len) {
		bow = sqrt(len * len - span * span) * 0.45;
	} else {
		radius *= max(sqrt(len / span), THINNEST);
	}
	bow = max(bow, least_bow);
	shape = vec4(bow, span, radius, tip);
	return mat4x3(side, along, cross(side, along), from);
}

// Write a part into the MultiMesh `mesh` (kind + 7 x detail), at `index`.
void put(int mesh, int index, mat4x3 t, vec4 color, vec4 custom) {
	mat3x4 rows = transpose(t);
	int o = index * 5;
	if (mesh == 0) {
		balls.v[o] = rows[0]; balls.v[o + 1] = rows[1]; balls.v[o + 2] = rows[2];
		balls.v[o + 3] = color; balls.v[o + 4] = custom;
	} else if (mesh == 1) {
		pills.v[o] = rows[0]; pills.v[o + 1] = rows[1]; pills.v[o + 2] = rows[2];
		pills.v[o + 3] = color; pills.v[o + 4] = custom;
	} else if (mesh == 2) {
		boxes.v[o] = rows[0]; boxes.v[o + 1] = rows[1]; boxes.v[o + 2] = rows[2];
		boxes.v[o + 3] = color; boxes.v[o + 4] = custom;
	} else if (mesh == 3) {
		drums.v[o] = rows[0]; drums.v[o + 1] = rows[1]; drums.v[o + 2] = rows[2];
		drums.v[o + 3] = color; drums.v[o + 4] = custom;
	} else if (mesh == 4) {
		noodles.v[o] = rows[0]; noodles.v[o + 1] = rows[1]; noodles.v[o + 2] = rows[2];
		noodles.v[o + 3] = color; noodles.v[o + 4] = custom;
	} else if (mesh == 5) {
		eyes.v[o] = rows[0]; eyes.v[o + 1] = rows[1]; eyes.v[o + 2] = rows[2];
		eyes.v[o + 3] = color; eyes.v[o + 4] = custom;
	} else if (mesh == 6) {
		rings.v[o] = rows[0]; rings.v[o + 1] = rows[1]; rings.v[o + 2] = rows[2];
		rings.v[o + 3] = color; rings.v[o + 4] = custom;
	} else if (mesh == 7) {
		rough_balls.v[o] = rows[0]; rough_balls.v[o + 1] = rows[1]; rough_balls.v[o + 2] = rows[2];
		rough_balls.v[o + 3] = color; rough_balls.v[o + 4] = custom;
	} else if (mesh == 8) {
		rough_pills.v[o] = rows[0]; rough_pills.v[o + 1] = rows[1]; rough_pills.v[o + 2] = rows[2];
		rough_pills.v[o + 3] = color; rough_pills.v[o + 4] = custom;
	} else if (mesh == 9) {
		rough_boxes.v[o] = rows[0]; rough_boxes.v[o + 1] = rows[1]; rough_boxes.v[o + 2] = rows[2];
		rough_boxes.v[o + 3] = color; rough_boxes.v[o + 4] = custom;
	} else if (mesh == 10) {
		rough_drums.v[o] = rows[0]; rough_drums.v[o + 1] = rows[1]; rough_drums.v[o + 2] = rows[2];
		rough_drums.v[o + 3] = color; rough_drums.v[o + 4] = custom;
	} else if (mesh == 11) {
		rough_noodles.v[o] = rows[0]; rough_noodles.v[o + 1] = rows[1];
		rough_noodles.v[o + 2] = rows[2]; rough_noodles.v[o + 3] = color;
		rough_noodles.v[o + 4] = custom;
	} else if (mesh == 12) {
		rough_eyes.v[o] = rows[0]; rough_eyes.v[o + 1] = rows[1]; rough_eyes.v[o + 2] = rows[2];
		rough_eyes.v[o + 3] = color; rough_eyes.v[o + 4] = custom;
	} else {
		rough_rings.v[o] = rows[0]; rough_rings.v[o + 1] = rows[1]; rough_rings.v[o + 2] = rows[2];
		rough_rings.v[o + 3] = color; rough_rings.v[o + 4] = custom;
	}
}

mat4x3 frame_of(int p, int i) {
	return transpose(mat3x4(poses.v[p + 1 + i * 3], poses.v[p + 2 + i * 3], poses.v[p + 3 + i * 3]));
}

mat4x3 times(mat4x3 a, mat4x3 b) {
	mat3 basis = mat3(a) * mat3(b);
	return mat4x3(basis[0], basis[1], basis[2], a * vec4(b[3], 1.0));
}

void main_part(int id) {
	int q = id * PART;
	vec4 info = parts.v[q + 5];
	int a = int(info.x);
	int role = int(info.y);
	int kind = int(info.z);
	vec4 color = parts.v[q + 3];
	vec4 custom = parts.v[q + 4];
	int p = a * POSE;
	vec4 extra = poses.v[p + 23];
	int detail = int(extra.w + 0.5);
	if (extra.z < 0.5 || detail == LEFT_OUT) {
		// Drawn by its own nodes now, or out of the picture: nothing to draw.
		return;
	}
	int mesh = kind + KINDS * detail;
	int index = int(atomicAdd(counts.c[mesh], 1u));
	vec4 root_ = poses.v[p + 0];
	mat3 turn = rot_y(root_.w);
	mat4x3 root = mat4x3(turn[0], turn[1], turn[2], root_.xyz);
	vec4 r0 = parts.v[q];
	vec4 r1 = parts.v[q + 1];
	vec4 r2 = parts.v[q + 2];
	mat4x3 rest = transpose(mat3x4(r0, r1, r2));
	mat4x3 local;
	if (role < 4 || role == ROLE_MOUTH || (role >= ROLE_EYE && role < ROLE_EYE + 3)) {
		int segment = role < 4 ? role : int(A(a, 1).y) - 1;
		if (role == ROLE_MOUTH) {
			rest[1] *= 1.0 + poses.v[p + 21].x * 2.5;
		}
		local = times(frame_of(p, segment), rest);
		if (role >= ROLE_EYE) {
			// Where it looks, and how far its lids are down.
			vec4 face = poses.v[p + 21];
			float side = float(role - ROLE_EYE - 1);
			float t = face.z - side * A(a, 4).z;
			vec3 gaze = vec3(-sin(t) * cos(face.w), sin(face.w), -cos(t) * cos(face.w));
			custom = vec4(gaze.x, gaze.y, face.y, custom.w);
		}
	} else if (role == ROLE_HAND) {
		int h = int(r0.x);
		float size = r0.y;
		vec3 at = poses.v[p + 13 + h].xyz;
		local = mat4x3(vec3(size, 0.0, 0.0), vec3(0.0, size, 0.0), vec3(0.0, 0.0, size), at);
	} else if (role == ROLE_ARM) {
		int h = int(r0.x);
		vec4 info_ = A(a, 5);
		int segment = int(info_.w);
		vec4 sh = A(a, 6 + h);
		vec3 from = frame_of(p, segment) * vec4(sh.xyz, 1.0);
		vec3 hand = poses.v[p + 13 + h].xyz;
		vec3 drag = poses.v[p + 17 + h].xyz;
		float len = info_.y;
		float radius = r0.y;
		local = bend(from, hand, vec3(sh.w, -0.25, 0.6) + drag, len, radius, 1.0, len * 0.07, custom);
	} else if (role == ROLE_FOOT) {
		int l = int(r0.x);
		vec3 home = r1.xyz;
		vec3 size = r2.xyz;
		vec4 feet = l < 4 ? poses.v[p + 22] : poses.v[p + 23];
		vec3 at = home + vec3(0.0, feet[l % 4], 0.0);
		vec3 middle = at + vec3(0.0, size.y * 0.5, -size.z * 0.22);
		local = mat4x3(vec3(size.x, 0.0, 0.0), vec3(0.0, size.y, 0.0), vec3(0.0, 0.0, size.z), middle);
	} else {
		// ROLE_LEG: from the hip, which moves with the body, to the ankle.
		int l = int(r0.x);
		vec3 hip = frame_of(p, 0) * vec4(r1.xyz, 1.0);
		vec4 feet = l < 4 ? poses.v[p + 22] : poses.v[p + 23];
		vec3 home = r2.xyz;
		vec4 more = custom;
		vec3 at = home + vec3(0.0, feet[l % 4], 0.0);
		vec3 ankle = at + vec3(0.0, more.w * 0.6, 0.0);
		vec3 knee = vec3(r0.y, 0.0, r0.z);
		local = bend(hip, ankle, knee, more.x, more.y, 1.0, 0.0, custom);
	}
	put(mesh, index, times(root, local), color, custom);
}

void main() {
	int id = int(gl_GlobalInvocationID.x);
	if (id >= COUNT) {
		return;
	}
	if (PASS < 0.5) {
		main_alien(id);
	} else {
		main_part(id);
	}
}

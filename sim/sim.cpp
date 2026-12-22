// Simulace pravidel z KONCEPT.md: dva boti, žádná grafika.
// clang++ -O3 -std=c++20 -pthread sim.cpp -o /tmp/seasim && /tmp/seasim games=1000 fixed=0 mix=1
// Úplný seznam voleb je ve struct Opt, výchozí hodnoty odpovídají konceptu verze 3. Verze 2 (s akčními body):
//   simple=0 grip=1 drop=0 center=1 bracecost=1 crabfree=1 magnet=0 bubble=0 shove=1 crabhp=6 shrimphp=4 harp=4
// Zjednodušeno: deska bez výšek, sopouchů a sasanek; Tlaková vlna nehýbe volnými moduly; Třesky jen přibližně.
#include <algorithm>
#include <atomic>
#include <cstdio>
#include <cstring>
#include <map>
#include <mutex>
#include <random>
#include <string>
#include <thread>
#include <unordered_set>
#include <vector>
using namespace std;

enum Kind { CRAB, SHRIMP, LOBSTER, HERMIT, BOXER, KINDS };
enum Mod { NONE, SAW, HARPOON, MAGNET, BUBBLE, BATTERY, WEIGHT, ROCKET, ARMOR, MODS };
const char* KN[] = {"krab", "kreveta", "humr", "poustevnicek", "strasek"};
const char* MN[] = {"-", "pila", "harpuna", "magnet", "bublinomet", "baterie", "zavazi", "raketa", "pancir"};
inline bool claw(int m) { return m >= SAW && m <= BUBBLE; }

struct Opt {
	int games = 1000, a = 2, b = 2, seed = 1, threads = 8, rounds = 12;
	int fixed = 1;       // 1 trojice z prototypu, 0 náhodné trojice i moduly
	int tear = 1;        // 0 moduly nejdou urvat
	int mods = 1;        // 0 hra úplně bez modulů
	int center = 2;      // 0 nic, 1 harpuna uprostřed, 2 dvojice modulů po stranách, 3 obojí
	int cushion = 1;     // urvaný modul ztlumí ránu na 1
	int pity = 0;        // náboje Třesku pro toho, komu modul urvali
	int battery = 0;     // 0 +1 AB, 1 náboj Třesku za tah
	int first = 5;       // AB prvního tahu
	int hp = 0;          // životy navíc všem
	int chp = 3;         // životy nabíječky
	int sawdmg = 3, sawap = 3;
	int fly = 1;         // o kolik polí modul odletí
	int blindA = 0, blindB = 0;   // bot modulům nepřikládá cenu
	int drop = 2;        // každé N-té kolo spadne na dno nový modul
	int wide = 0;        // rozestup startů navíc není, 1 = poloměr 5
	int verbose = 0;
	int grip = 0;        // zapření: 1 brání urvání, 0 nebrání
	int bracecost = 2, crabfree = 0;
	int bracepush = 0;   // 1 zapřeného lze odstrčit o 1 méně místo vůbec
	int magnet = 1;      // 1 magnet strhne cizí záda do 3 polí a přitáhne je
	int bubble = 1;      // 1 bublina za 1 AB a cíl se nezapře ani neutočí
	int shove = 2;       // odhození Krevetou
	int crabhp = 5, shrimphp = 5;
	int simple = 3;      // N: bez akčních bodů, každý dojde až N polí a jednou něco udělá; kdo neútočil, je zapřený
	int autobrace = 1;   // bez bodů: 0 nikdo se sám nezapře
	int ult = 1;         // 0 bez Třesku
	int harp = 3;        // dostřel harpuny
	int mix = 0;         // strany hrají různé náhodné trojice
} O;

int R = 4, N = 0;
int nb[91][6];
int cq[91], cr[91], dist_[91][91], mirror_[91];
int id[13][13];
const int DQ[] = {1, 0, -1, -1, 0, 1}, DR[] = {0, 1, 1, 0, -1, -1};
void grid() {
	R = O.wide ? 5 : 4; N = 0; memset(id, -1, sizeof id);
	for (int q = -R; q <= R; q++) for (int r = -R; r <= R; r++) if (abs(q + r) <= R) { cq[N] = q; cr[N] = r; id[q + 6][r + 6] = N++; }
	for (int c = 0; c < N; c++) {
		for (int d = 0; d < 6; d++) { int q = cq[c] + DQ[d], r = cr[c] + DR[d]; nb[c][d] = abs(q) <= R && abs(r) <= R && abs(q + r) <= R ? id[q + 6][r + 6] : -1; }
		mirror_[c] = id[6 - cq[c]][6 - cr[c]];
		for (int e = 0; e < N; e++) dist_[c][e] = max({abs(cq[c] - cq[e]), abs(cr[c] - cr[e]), abs(cq[c] + cr[c] - cq[e] - cr[e])});
	}
}
inline int at(int q, int r) { return id[q + 6][r + 6]; }

struct Board { uint8_t t[91]; int8_t flow[91]; };   // 0 dno, 1 kámen, 2 propast; flow směr proudu nebo -1
struct Unit { int8_t kind, team, hp, pos, mclaw, mback; uint8_t braced, bubbled, acted, guard, steps; };
struct Stat { int torn = 0, picked = 0, stolen = 0, lost = 0, firstTear = -1, abyss = 0; int act[24] = {}; };
struct State {
	Unit u[10];          // 0-2 a 3-5 korýši, 6-9 nabíječky (kind -1)
	int8_t occ[91]; int8_t mod[91]; int8_t owner[91];
	int8_t side, ap, round, bang[2], win, first;
	uint8_t torn; int8_t tornBy;
};
thread_local Stat* ST = nullptr;      // zapisuje se jen při skutečném tahu
thread_local const Board* B;

inline bool live(const State& s, int i) { return s.u[i].hp > 0; }
void drop(State& s, int m, int from, int dir, int owner) {
	int to = from;
	for (int k = 0; k < O.fly; k++) { int n = dir >= 0 ? nb[to][dir] : to; if (n < 0 || B->t[n] == 1) break; to = n; if (B->t[n] == 2) { if (ST) ST->lost++; return; } }
	auto ok = [&](int c) { return c >= 0 && B->t[c] == 0 && s.occ[c] < 0 && !s.mod[c]; };
	if (!ok(to)) {
		int best = -1;
		for (int k = 1; k <= 6 && best < 0; k++) { int c = nb[from][((dir < 0 ? 0 : dir) + k) % 6]; if (ok(c)) best = c; }
		if (best < 0) for (int c = 0; c < N; c++) if (ok(c) && (best < 0 || dist_[from][c] < dist_[from][best])) best = c;
		if (best < 0) return;
		to = best;
	}
	s.mod[to] = m; s.owner[to] = owner;
}
void check(State& s) {
	if (s.win >= 0) return;
	bool dead[2];
	for (int t = 0; t < 2; t++) dead[t] = (!live(s, t * 3) && !live(s, t * 3 + 1) && !live(s, t * 3 + 2)) || (!live(s, 6 + t * 2) && !live(s, 7 + t * 2));
	if (dead[0] && dead[1]) s.win = 2; else if (dead[0]) s.win = 1; else if (dead[1]) s.win = 0;
}
void kill(State& s, int i, int dir, bool gone) {
	Unit& u = s.u[i]; u.hp = 0; s.occ[u.pos] = -1;
	if (u.kind >= 0) { if (u.mclaw) { if (!gone) drop(s, u.mclaw, u.pos, dir, u.team); else if (ST) ST->lost++; } if (u.mback) { if (!gone) drop(s, u.mback, u.pos, dir, u.team); else if (ST) ST->lost++; } }
	u.mclaw = u.mback = 0; check(s);
}
void tearOff(State& s, int i, bool isClaw, int dir) {
	Unit& u = s.u[i]; int8_t& m = isClaw ? u.mclaw : u.mback;
	int was = m; m = 0; s.torn |= 1 << i;
	drop(s, was, u.pos, dir, u.team);
	s.bang[u.team] = min(8, s.bang[u.team] + O.pity);
	if (ST) { ST->torn++; if (ST->firstTear < 0 && u.team != s.side) ST->firstTear = s.side; }
}
void hit(State& s, int i, int dmg, int dir, bool crash = false) {
	Unit& u = s.u[i]; if (u.hp <= 0) return;
	int raw = dmg; if (u.braced) dmg--;
	if (u.kind == HERMIT && !u.guard && !crash) { dmg--; u.guard = 1; }
	if (dmg <= 0 && (O.grip || !u.braced)) return;
	if (O.tear && u.kind >= 0 && !(u.braced && O.grip) && !(s.torn >> i & 1)) {
		if (crash ? u.mback != 0 : ((O.grip ? dmg : raw) >= 2 && u.mclaw)) { tearOff(s, i, !crash, dir); if (O.cushion) dmg = min(dmg, 1); }
	}
	if (dmg <= 0) return;
	u.hp -= dmg;
	if (u.team != s.side) s.bang[s.side] = min(8, s.bang[s.side] + 1);
	if (u.hp <= 0) kill(s, i, dir, false);
}
void place(State& s, int i, int c) { s.occ[s.u[i].pos] = -1; s.u[i].pos = c; s.occ[c] = i; }
void push(State& s, int i, int dir, int n) {
	Unit& u = s.u[i]; if (u.hp <= 0 || u.kind < 0) return; if (u.braced) { if (!O.bracepush) return; n--; }
	if (u.mback == WEIGHT) n = min(n, 1);
	else if (u.bubbled) n = 12;
	while (n-- > 0 && u.hp > 0) {
		int to = nb[u.pos][dir];
		if (to < 0 || B->t[to] == 1 || s.occ[to] >= 0) {
			int o = to < 0 || B->t[to] == 1 ? -1 : s.occ[to];
			bool armor = o >= 0 && s.u[o].mback == ARMOR;
			hit(s, i, 1, dir, true);
			if (o >= 0) hit(s, o, 1, dir, true);
			if (armor && u.hp > 0) hit(s, i, 2, (dir + 3) % 6);
			return;
		}
		place(s, i, to);
		if (B->t[to] == 2) { if (ST) ST->abyss++; if (u.team != s.side) s.bang[s.side] = min(8, s.bang[s.side] + 1); kill(s, i, dir, true); return; }
	}
}
void grabMod(State& s, int i) {
	Unit& u = s.u[i]; int m = s.mod[u.pos]; if (!m) return;
	int8_t& slot = claw(m) ? u.mclaw : u.mback;
	if (slot) return;
	slot = m; s.mod[u.pos] = 0;
	if (ST) { ST->picked++; if (s.owner[u.pos] >= 0 && s.owner[u.pos] != u.team) ST->stolen++; }
}
// a: 0 základ, 1 klepeto, 2 zapřít, 3 třesk, 4 výměna, 5 nic; x směr nebo cíl, y varianta
struct Act { int8_t i, to, a, x, y; };
int cost(const State& s, int i, int a) {
	const Unit& u = s.u[i]; if (O.simple) return 0;
	switch (a) { case 0: return 2; case 1: return u.mclaw == SAW ? O.sawap : u.mclaw == MAGNET ? 1 + O.magnet : u.mclaw == BUBBLE ? 2 - O.bubble : 2; case 2: return u.kind == CRAB && O.crabfree ? 0 : O.bracecost; case 4: return u.kind == LOBSTER ? 0 : 1; }
	return 0;
}
int ray(const State& s, int from, int dir, int range) {
	for (int c = from; range-- > 0;) { c = nb[c][dir]; if (c < 0 || B->t[c] == 1) return -1; if (s.occ[c] >= 0) return s.occ[c]; }
	return -1;
}
bool doAct(State& s, int i, int a, int x, int y) {
	Unit& u = s.u[i]; int before = 0; s.torn = 0;
	if (u.kind == BOXER) for (int k = 0; k < 6; k++) before += live(s, k) && s.u[k].team != u.team;
	if (a == 0) {
		if (u.kind == CRAB || u.kind == LOBSTER || u.kind == BOXER) {
			int c = nb[u.pos][x]; int o = c < 0 ? -1 : s.occ[c]; if (o < 0) return false;
			if (u.kind == CRAB) { int d = (x + (y ? 1 : 5)) % 6; hit(s, o, 1, d); if (s.u[o].kind < 0) {} else push(s, o, d, 1); }
			else if (u.kind == LOBSTER) hit(s, o, 2, x);
			else { hit(s, o, 1, x); hit(s, o, 1, x); }
		} else if (u.kind == SHRIMP) { int o = ray(s, u.pos, x, 3); if (o < 0 || s.u[o].kind < 0) return false; push(s, o, x, O.shove); }
		else {
			int c = u.pos, k = 0, o = -1;
			for (; k <= 3; k++) { int n = nb[c][x]; if (n < 0 || B->t[n]) break; if (s.occ[n] >= 0) { o = s.occ[n]; break; } if (k == 3) break; c = n; }
			if (o < 0 || s.u[o].kind < 0) return false;
			if (c != u.pos) { place(s, i, c); grabMod(s, i); }
			push(s, o, x, 1);
		}
	} else if (a == 1) {
		if (u.mclaw == SAW) { int c = nb[u.pos][x]; int o = c < 0 ? -1 : s.occ[c]; if (o < 0) return false; hit(s, o, O.sawdmg, x); }
		else if (u.mclaw == HARPOON) {
			int o = ray(s, u.pos, x, O.harp); if (o < 0) return false; hit(s, o, 1, (x + 3) % 6);
			Unit& v = s.u[o];
			if (v.hp > 0 && v.kind >= 0 && !v.braced) { int n = dist_[v.pos][u.pos] - 1; if (v.mback == WEIGHT) n = min(n, 1); while (n-- > 0) { int to = nb[v.pos][(x + 3) % 6]; if (s.occ[to] >= 0 || B->t[to] == 1) break; place(s, o, to); if (B->t[to] == 2) { if (ST) ST->abyss++; if (v.team != s.side) s.bang[s.side] = min(8, s.bang[s.side] + 1); kill(s, o, x, true); break; } } }
		} else if (u.mclaw == MAGNET && O.magnet && s.occ[x] >= 0) {
			int o = s.occ[x]; if (o > 5 || s.u[o].team == u.team || !s.u[o].mback || dist_[x][u.pos] > 3 || (s.u[o].braced && O.grip)) return false;
			int m = s.u[o].mback; s.u[o].mback = 0; if (ST) { ST->torn++; if (ST->firstTear < 0) ST->firstTear = s.side; }
			s.bang[s.side] = min(8, s.bang[s.side] + 1);
			if (!u.mback) { u.mback = m; if (ST) ST->picked++, ST->stolen++; } else drop(s, m, u.pos, -1, s.u[o].team);
		} else if (u.mclaw == MAGNET) {
			if (!s.mod[x] || dist_[x][u.pos] > 4 || dist_[x][u.pos] < 2) return false;
			int best = -1; for (int d = 0; d < 6; d++) { int c = nb[u.pos][d]; if (c >= 0 && !B->t[c] && s.occ[c] < 0 && !s.mod[c] && (best < 0 || dist_[c][x] < dist_[best][x])) best = c; }
			if (best < 0) return false; s.mod[best] = s.mod[x]; s.owner[best] = s.owner[x]; s.mod[x] = 0;
		} else { int o = ray(s, u.pos, x, 3); if (o < 0 || s.u[o].kind < 0 || s.u[o].bubbled) return false; s.u[o].bubbled = 2; }
	} else if (a == 2) u.braced = 1;
	else if (a == 4) {
		int m = s.mod[u.pos]; if (!m) return false; int8_t& slot = claw(m) ? u.mclaw : u.mback; if (!slot) return false;
		s.mod[u.pos] = slot; slot = m; if (ST) { ST->picked++; if (s.owner[u.pos] >= 0 && s.owner[u.pos] != u.team) ST->stolen++; } s.owner[u.pos] = u.team; return true;
	} else if (a == 3) {
		s.bang[s.side] = 0;
		if (u.kind == CRAB) { int c = nb[u.pos][x]; int o = c < 0 ? -1 : s.occ[c]; if (o < 0) return false; hit(s, o, 1, x); push(s, o, x, 4); }
		else if (u.kind == SHRIMP) { bool any = false; for (int r = 2; r > 0; r--) for (int k = 0; k < 6; k++) if (k != i && live(s, k) && dist_[s.u[k].pos][u.pos] == r) { int bd = 0; for (int d = 1; d < 6; d++) if (nb[s.u[k].pos][d] >= 0 && dist_[nb[s.u[k].pos][d]][u.pos] > r && (nb[s.u[k].pos][bd] < 0 || dist_[nb[s.u[k].pos][bd]][u.pos] <= r)) bd = d; push(s, k, bd, 2); any = true; } if (!any) return false; }
		else if (u.kind == LOBSTER) { bool any = false; for (int d = 0; d < 6; d++) { int c = nb[u.pos][d]; int o = c < 0 ? -1 : s.occ[c]; if (o >= 0 && s.u[o].team != u.team) { hit(s, o, 2, d); any = true; } } if (!any) return false; }
		else if (u.kind == HERMIT) { if (x == i || x > 5 || !live(s, x)) return false; Unit& v = s.u[x]; if (v.braced) return false; swap(u.pos, v.pos); s.occ[u.pos] = i; s.occ[v.pos] = x; swap(u.mclaw, v.mclaw); swap(u.mback, v.mback); }
		else { int c = nb[u.pos][x]; int o = c < 0 ? -1 : s.occ[c]; if (o < 0) return false; hit(s, o, 4, x); push(s, o, x, 3); }
	}
	u.acted = 1; u.steps = 0;
	if (u.kind == BOXER) { int now = 0; for (int k = 0; k < 6; k++) now += live(s, k) && s.u[k].team != u.team; if (now < before) { u.acted = 0; u.steps = O.simple ? 1 : 0; } }
	return true;
}
void startTurn(State& s) {
	int t = s.side; s.ap = s.round == 1 && s.side == s.first ? O.first : 8;
	for (int i = t * 3; i < t * 3 + 3; i++) { Unit& u = s.u[i]; u.acted = u.braced = u.guard = 0; u.steps = O.simple - (O.simple && s.round == 1 && s.side == s.first && O.first < 8); if (live(s, i) && u.mback == BATTERY) { if (O.simple) for (int k = t * 3; k < t * 3 + 3; k++) s.u[k].steps++; else if (O.battery == 0) s.ap++; else s.bang[t] = min(8, s.bang[t] + 1); } }
}
void endTurn(State& s, mt19937* rng) {
	for (int i = s.side * 3; i < s.side * 3 + 3; i++) { if (O.simple && O.autobrace && !s.u[i].acted && !s.u[i].bubbled && live(s, i)) s.u[i].braced = 1; s.u[i].bubbled = 0; }
	if (s.side != s.first) {
		// konec kola: proud
		State old = s;
		for (int c = 0; c < N; c++) if (B->flow[c] >= 0) {
			int to = nb[c][B->flow[c]]; if (to < 0 || B->t[to] == 1) continue;
			int i = old.occ[c];
			if (i >= 0 && i < 6 && live(s, i) && s.u[i].pos == c && !s.u[i].braced && s.occ[to] < 0) { place(s, i, to); if (B->t[to] == 2) { if (ST) ST->abyss++; kill(s, i, 0, true); } }
			if (old.mod[c] && s.mod[c] == old.mod[c]) { if (B->t[to] == 2) s.mod[c] = 0; else if (!s.mod[to]) { s.mod[to] = s.mod[c]; s.owner[to] = s.owner[c]; s.mod[c] = 0; } }
		}
		s.round++;
		if (rng && O.drop && O.mods && s.round % O.drop == 0) {
			vector<int> f; for (int c = 0; c < N; c++) if (!B->t[c] && s.occ[c] < 0 && !s.mod[c]) { int d0 = 99, d1 = 99; for (int i = 0; i < 6; i++) if (live(s, i)) (i < 3 ? d0 : d1) = min(i < 3 ? d0 : d1, dist_[c][s.u[i].pos]); if (abs(d0 - d1) <= 1) f.push_back(c); }
			if (!f.empty()) { int c = f[(*rng)() % f.size()]; s.mod[c] = 1 + (*rng)() % 8; s.owner[c] = -1; }
		}
		if (s.round > O.rounds && s.win < 0) { int h[2] = {}; for (int i = 0; i < 10; i++) h[s.u[i].team] += max<int>(0, s.u[i].hp); s.win = h[0] > h[1] ? 0 : h[1] > h[0] ? 1 : 2; }
	}
	s.side ^= 1; if (s.win < 0) startTurn(s);
}
const float MV[] = {0, 4.0, 3.0, 1.0, 2.0, 4.0, 1.5, 2.0, 1.8};
float value(const State& s, int me, bool blind) {
	if (s.win >= 0) return s.win == 2 ? 0 : s.win == me ? 1000 - s.round : -1000 + s.round;
	float v = (s.bang[me] - s.bang[1 - me]) * 0.45f;
	for (int i = 0; i < 10; i++) if (live(s, i)) {
		const Unit& u = s.u[i]; float w = 0;
		if (u.kind < 0) { int pal = u.team * 2 + 6; w = u.hp * 3.f + 5 + (live(s, pal) && live(s, pal + 1) ? 0 : 9); }
		else {
			w = u.hp * 3.f + 8; if (!blind) w += MV[u.mclaw] + MV[u.mback];
			int near = 99, seen = 0; for (int k = 0; k < 10; k++) if (live(s, k) && s.u[k].team != u.team) { int d = dist_[u.pos][s.u[k].pos]; near = min(near, d); if (k < 6 && d <= 4) seen++; }
			w -= near * 0.35f; if (u.bubbled) w -= 1.5f;
			if (!u.braced && seen) { for (int d = 0; d < 6; d++) { int c = nb[u.pos][d]; if (c >= 0 && B->t[c] == 2) w -= 1.6f; } }
			if (u.braced) w += 0.7f;
			if (B->flow[u.pos] >= 0) { int c = nb[u.pos][B->flow[u.pos]]; if (c >= 0 && B->t[c] == 2) w -= 12; }
			if (!blind) for (int c = 0; c < N; c++) if (s.mod[c] && !(claw(s.mod[c]) ? u.mclaw : u.mback)) w += MV[s.mod[c]] * max(0, 5 - dist_[c][u.pos]) * 0.06f;
		}
		v += u.team == me ? w : -w;
	}
	return v;
}
uint64_t hashOf(const State& s) { uint64_t h = 1469598103934665603ull; auto p = (const uint8_t*)&s; for (size_t i = 0; i < sizeof(State); i++) h = (h ^ p[i]) * 1099511628211ull; return h; }
struct Node { State s; float v; vector<Act> path; };
void expand(const State& s, const auto& put) {
	int t = s.side;
	for (int i = t * 3; i < t * 3 + 3; i++) {
		const Unit& u = s.u[i]; if (!live(s, i)) continue;
		int8_t d[91]; memset(d, -1, sizeof d); int q[91], h = 0, e = 0; int8_t from[91]; q[e++] = u.pos; d[u.pos] = 0; from[u.pos] = -1; bool fly = u.mback == ROCKET;
		while (h < e) { int c = q[h++]; if (d[c] >= (O.simple ? u.steps : s.ap)) continue; for (int k = 0; k < 6; k++) { int n = nb[c][k]; if (n < 0 || d[n] >= 0) continue; if (!fly && (B->t[n] || s.occ[n] >= 0)) continue; d[n] = d[c] + 1; from[n] = c; q[e++] = n; } }
		for (int z = 0; z < e; z++) {
			int c = q[z]; if (c != u.pos && (B->t[c] || s.occ[c] >= 0)) continue;
			State m = s;
			if (c != u.pos) { if (O.simple) m.u[i].steps -= d[c]; else m.ap -= d[c]; int way[91], w = 0; for (int k = c; k != u.pos; k = from[k]) way[w++] = k;
				while (w-- > 0) { int k = way[w]; if (s.occ[k] >= 0 || B->t[k]) continue; m.u[i].pos = k; grabMod(m, i); }
				m.u[i].pos = u.pos; place(m, i, c); put(m, Act{(int8_t)i, (int8_t)c, 5, 0, 0}); }
			auto tryAct = [&](int a, int x, int y) { int k = cost(m, i, a); if (m.ap < k) return; State n = m; n.ap -= k; if (doAct(n, i, a, x, y)) put(n, Act{(int8_t)i, (int8_t)c, (int8_t)a, (int8_t)x, (int8_t)y}); };
			if (m.mod[c]) tryAct(4, 0, 0);
			if (m.u[i].acted) continue;
			for (int x = 0; x < 6; x++) { tryAct(0, x, 0); if (u.kind == CRAB) tryAct(0, x, 1); }
			if (m.u[i].mclaw == MAGNET) { for (int x = 0; x < N; x++) if (m.mod[x] || (O.magnet && m.occ[x] >= 0)) tryAct(1, x, 0); } else if (m.u[i].mclaw) for (int x = 0; x < 6; x++) tryAct(1, x, 0);
			if (O.ult && m.bang[t] >= 8) { if (u.kind == SHRIMP || u.kind == LOBSTER) tryAct(3, 0, 0); else for (int x = 0; x < 6; x++) tryAct(3, x, 0); }
			if (!O.simple && !(O.bubble && u.bubbled)) tryAct(2, 0, 0);
		}
	}
}
// Nejlepší tahy strany na tahu, seřazené.
vector<Node> plans(const State& s, int width, bool blind, float noise, mt19937& rng) {
	Stat* keep = ST; ST = nullptr;
	int me = s.side; vector<Node> beam{{s, value(s, me, blind), {}}}, all = beam; unordered_set<uint64_t> seen;
	uniform_real_distribution<float> rnd(-1, 1);
	for (int depth = 0; depth < 8 && !beam.empty(); depth++) {
		vector<Node> next;
		for (auto& b : beam) { if (b.s.win >= 0) continue; expand(b.s, [&](const State& n, Act a) {
			float v = value(n, me, blind) + (noise > 0 ? noise * rnd(rng) : 0);
			if ((int)next.size() >= width * 3 && v <= next.back().v) return;
			if (!seen.insert(hashOf(n)).second) return;
			Node x{n, v, b.path}; x.path.push_back(a); next.push_back(std::move(x));
			if ((int)next.size() > width * 6) { sort(next.begin(), next.end(), [](auto& p, auto& q) { return p.v > q.v; }); next.resize(width * 3); }
		}); }
		sort(next.begin(), next.end(), [](auto& p, auto& q) { return p.v > q.v; });
		if ((int)next.size() > width) next.resize(width);
		all.insert(all.end(), next.begin(), next.end()); beam = std::move(next);
	}
	stable_sort(all.begin(), all.end(), [](auto& p, auto& q) { return p.v > q.v; });
	ST = keep; return all;
}
// 0 nedbalý, 1 vidí celý svůj tah, 2 počítá i s odpovědí soupeře
Node think(const State& s, int level, bool blind, mt19937& rng) {
	auto p = plans(s, level == 0 ? 1 : level == 1 ? 8 : 12, blind, level == 0 ? 6.f : 0.02f, rng);
	if (level < 2) return p[0];
	Stat* keep = ST; ST = nullptr; int me = s.side; Node best = p[0]; float top = -1e9; vector<uint64_t> done; int n = 0;
	for (auto& c : p) { if (n >= 14) break; uint64_t h = hashOf(c.s); if (find(done.begin(), done.end(), h) != done.end()) continue; done.push_back(h); n++;
		float v; if (c.s.win >= 0) v = value(c.s, me, blind); else { State e = c.s; endTurn(e, nullptr); v = e.win >= 0 ? value(e, me, blind) : -plans(e, 3, blind, 0, rng)[0].v; }
		if (v > top) { top = v; best = c; } }
	ST = keep; return best;
}
struct Sum { double n = 0, first = 0, winA = 0, draw = 0, rounds = 0, torn = 0, picked = 0, stolen = 0, lost = 0, ftN = 0, ftW = 0, abyss = 0, leadN = 0, leadW = 0, modN = 0, modW = 0, byNest = 0, cap = 0;
	double kn[5] = {}, kw[5] = {}, mn[9] = {}, mw[9] = {}, act[24] = {}, swing = 0, tn[32] = {}, tw[32] = {}; };
void play(int g, Sum& S) {
	mt19937 rng(O.seed * 1000003u + g / 2); // dvojice her: stejná deska, prohozené strany botů
	Board b; State s; auto R0 = [&](int n) { return int(rng() % n); };
	int team[2][3], mod[2][3];
	for (int t = 0; t < 2; t++) {
		int p[] = {0, 1, 2, 3, 4}; shuffle(p, p + 5, rng); int m[] = {1, 2, 3, 4, 5, 6, 7, 8}; shuffle(m, m + 8, rng);
		for (int i = 0; i < 3; i++) { team[t][i] = p[i]; mod[t][i] = m[i]; }
	}
	if (!O.mix) for (int i = 0; i < 3; i++) { team[1][i] = team[0][i]; mod[1][i] = mod[0][i]; }
	if (O.fixed) { int k[] = {CRAB, SHRIMP, LOBSTER}, m[] = {WEIGHT, BATTERY, SAW}; for (int t = 0; t < 2; t++) for (int i = 0; i < 3; i++) { team[t][i] = k[i]; mod[t][i] = m[i]; } }
	int r = R; int sc[3] = {at(-r, 1), at(-r, 2), at(-r, 3)}, nc[2] = {at(1 - r, -1), at(1 - r, r)};
	for (;;) {
		memset(&b, 0, sizeof b); memset(b.flow, -1, sizeof b.flow); vector<int> keep(sc, sc + 3); keep.insert(keep.end(), nc, nc + 2); keep.push_back(at(0, 0));
		auto pick = [&] { for (;;) { int c = R0(N); if (b.t[c] || b.flow[c] >= 0 || b.t[mirror_[c]] || c == mirror_[c]) continue; bool bad = false; for (int k : keep) bad |= c == k || c == mirror_[k]; if (!bad) return c; } };
		auto both = [&](int c, int t) { b.t[c] = b.t[mirror_[c]] = t; };
		for (int i = 0; i < 3; i++) both(pick(), 1);
		int a = pick(); both(a, 2); { vector<int> n; for (int d = 0; d < 6; d++) { int c = nb[a][d]; if (c < 0 || b.t[c]) continue; bool bad = c == mirror_[c]; for (int k : keep) bad |= c == k || c == mirror_[k]; if (!bad) n.push_back(c); } if (!n.empty()) both(n[R0(n.size())], 2); }
		int f = pick(), d = R0(6); for (int i = 0; i < 2 && f >= 0; i++) { bool bad = b.t[f]; for (int k : keep) bad |= f == k || f == mirror_[k]; if (bad) break; b.flow[f] = d; b.flow[mirror_[f]] = (d + 3) % 6; f = nb[f][d]; }
		// deska musí být souvislá
		vector<int> q{sc[0]}; vector<char> v(N, 0); v[sc[0]] = 1; for (size_t h = 0; h < q.size(); h++) for (int k = 0; k < 6; k++) { int c = nb[q[h]][k]; if (c >= 0 && !v[c] && !b.t[c]) { v[c] = 1; q.push_back(c); } }
		bool ok = true; for (int c = 0; c < N; c++) ok &= b.t[c] || v[c]; if (ok) break;
	}
	B = &b; memset(&s, 0, sizeof s); memset(s.occ, -1, sizeof s.occ); memset(s.owner, -1, sizeof s.owner); s.win = -1; s.round = 1;
	const int HP[] = {O.crabhp, O.shrimphp, 5, 5, 4};
	for (int i = 0; i < 10; i++) {
		Unit& u = s.u[i]; int t = i < 6 ? i / 3 : (i - 6) / 2, k = i < 6 ? i % 3 : (i - 6) % 2; int c = i < 6 ? sc[k] : nc[k]; u.team = t; u.pos = t ? mirror_[c] : c; s.occ[u.pos] = i;
		if (i < 6) { u.kind = team[t][k]; u.hp = HP[u.kind] + O.hp; if (O.mods) (claw(mod[t][k]) ? u.mclaw : u.mback) = mod[t][k]; } else { u.kind = -1; u.hp = O.chp; }
	}
	auto lay = [&](int c, int m) { if (c >= 0 && !b.t[c] && s.occ[c] < 0 && !s.mod[c]) s.mod[c] = m; };
	if (O.mods) { if (O.center & 1) lay(at(0, 0), O.fixed ? HARPOON : 1 + R0(8)); if (O.center & 2) { int m = O.fixed ? HARPOON : 1 + R0(8); vector<int> f; for (int c = 0; c < N; c++) if (!b.t[c] && b.flow[c] < 0 && dist_[c][at(0, 0)] >= 2 && abs(2 * cq[c]) <= 3) f.push_back(c); if (!f.empty()) { int c = f[R0(f.size())]; lay(c, m); lay(mirror_[c], m); } } }
	s.first = R0(2); s.side = s.first; if (O.verbose < 0) s.first = 0; startTurn(s);
	int flip = g & 1; Stat st; ST = &st; mt19937 mind(rng() + g); int lead = -1, mlead = -1; float last = 0; int swings = 0;
	while (s.win < 0) {
		int bot = s.side ^ flip; bool blind = bot ? O.blindB : O.blindA;
		Node n = think(s, bot ? O.b : O.a, blind, mind);
		// přehrát skutečně, aby se spočítaly události
		for (auto& a : n.path) {
			Unit& u = s.u[a.i]; int from = u.pos;
			if (a.to != from) { State* pick_ = nullptr; ST = nullptr; expand(s, [&](const State& m, Act z) { if (!pick_ && z.i == a.i && z.to == a.to && z.a == 5) pick_ = new State(m); }); ST = &st; if (pick_) { for (int c = 0; c < N; c++) if (s.mod[c] && !pick_->mod[c]) { st.picked++; if (s.owner[c] >= 0 && s.owner[c] != u.team) st.stolen++; } s = *pick_; delete pick_; } }
			if (a.a != 5) { st.act[a.a == 0 ? s.u[a.i].kind : a.a == 1 ? 5 + s.u[a.i].mclaw : a.a == 2 ? 10 : a.a == 3 ? 11 : 12]++; s.ap -= cost(s, a.i, a.a); doAct(s, a.i, a.a, a.x, a.y); }
			if (s.win >= 0) break;
		}
		if (s.win < 0) { endTurn(s, &mind); }
		if (s.win < 0 && s.side == s.first) {
			float v = value(s, 0, true); if (v * last < 0 && fabs(v) > 2) swings++; if (fabs(v) > 2) last = v;
			if (s.round == 4) { int h[2] = {}, m[2] = {}; for (int i = 0; i < 6; i++) { h[i / 3] += max<int>(0, s.u[i].hp); m[i / 3] += (s.u[i].mclaw > 0) + (s.u[i].mback > 0); } if (h[0] != h[1]) lead = h[0] > h[1] ? 0 : 1; if (m[0] != m[1]) mlead = m[0] > m[1] ? 0 : 1; }
		}
	}
	auto got = [&](int t) { return s.win == 2 ? 0.5 : s.win == t ? 1. : 0.; };
	S.n++; S.first += got(s.first); S.winA += got(flip); S.draw += s.win == 2; S.rounds += min<int>(s.round, O.rounds); S.torn += st.torn; S.picked += st.picked; S.stolen += st.stolen; S.lost += st.lost; S.abyss += st.abyss; S.swing += swings; S.cap += s.round > O.rounds;
	if (st.firstTear >= 0) S.ftN++, S.ftW += got(st.firstTear);
	if (lead >= 0) S.leadN++, S.leadW += got(lead); if (mlead >= 0) S.modN++, S.modW += got(mlead);
	if (s.win < 2) { int l = 1 - s.win; S.byNest += !live(s, 6 + l * 2) && !live(s, 7 + l * 2); }
	for (int t = 0; t < 2; t++) for (int i = 0; i < 3; i++) { S.kn[team[t][i]]++; S.kw[team[t][i]] += got(t); S.mn[mod[t][i]]++; S.mw[mod[t][i]] += got(t); }
	for (int t = 0; t < 2; t++) { int k = 1 << team[t][0] | 1 << team[t][1] | 1 << team[t][2]; S.tn[k]++; S.tw[k] += got(t); }
	for (int i = 0; i < 24; i++) S.act[i] += st.act[i];
	ST = nullptr;
}
int main(int c, char** v) {
	map<string, int*> f{{"games", &O.games}, {"a", &O.a}, {"b", &O.b}, {"seed", &O.seed}, {"threads", &O.threads}, {"rounds", &O.rounds}, {"fixed", &O.fixed}, {"tear", &O.tear}, {"mods", &O.mods}, {"center", &O.center}, {"cushion", &O.cushion}, {"pity", &O.pity}, {"battery", &O.battery}, {"first", &O.first}, {"hp", &O.hp}, {"chp", &O.chp}, {"sawdmg", &O.sawdmg}, {"sawap", &O.sawap}, {"fly", &O.fly}, {"blindA", &O.blindA}, {"blindB", &O.blindB}, {"drop", &O.drop}, {"wide", &O.wide}, {"mix", &O.mix}, {"harp", &O.harp}, {"simple", &O.simple}, {"ult", &O.ult}, {"autobrace", &O.autobrace}, {"grip", &O.grip}, {"bracecost", &O.bracecost}, {"crabfree", &O.crabfree}, {"bracepush", &O.bracepush}, {"magnet", &O.magnet}, {"bubble", &O.bubble}, {"shove", &O.shove}, {"crabhp", &O.crabhp}, {"shrimphp", &O.shrimphp}};
	string label;
	for (int i = 1; i < c; i++) { string s = v[i]; auto e = s.find('='); if (e == string::npos || !f.count(s.substr(0, e))) { printf("neznám %s\n", v[i]); return 1; } *f[s.substr(0, e)] = stoi(s.substr(e + 1)); label += s + " "; }
	grid(); vector<Sum> part(O.threads); atomic<int> next{0}; vector<thread> th;
	for (int t = 0; t < O.threads; t++) th.emplace_back([&, t] { for (int g; (g = next++) < O.games;) play(g, part[t]); });
	for (auto& t : th) t.join();
	Sum S; for (auto& p : part) for (size_t i = 0; i < sizeof(Sum) / sizeof(double); i++) ((double*)&S)[i] += ((double*)&p)[i];
	auto pc = [](double a, double b) { return b ? 100 * a / b : 0.; };
	printf("[%s]\n  A %.0f%%  zacinajici %.0f%%  kol %.1f (limit %.0f%%)  urvano %.1f sebrano %.1f ukradeno %.1f ztraceno %.1f propast %.2f\n", label.c_str(), pc(S.winA, S.n), pc(S.first, S.n), S.rounds / S.n, pc(S.cap, S.n), S.torn / S.n, S.picked / S.n, S.stolen / S.n, S.lost / S.n, S.abyss / S.n);
	printf("  prvni urvani vyhraje %.0f%%  vedeni zivotu po 3. kole %.0f%% (%.0f)  vedeni modulu %.0f%% (%.0f)  obratu %.2f  pres nabijecky %.0f%%\n", pc(S.ftW, S.ftN), pc(S.leadW, S.leadN), S.leadN, pc(S.modW, S.modN), S.modN, S.swing / S.n, pc(S.byNest, S.n));
	printf("  utoky/hra: "); const char* an[] = {"krab", "krev", "humr", "poust", "stras", "", "PILA", "HARP", "MAGN", "BUBL", "zaprit", "tresk", "vymena"}; for (int i = 0; i < 13; i++) if (i != 5 && S.act[i]) printf("%s %.1f  ", an[i], S.act[i] / S.n); puts("");
	if (!O.fixed && O.mix) { printf("  korysi: "); for (int i = 0; i < 5; i++) printf("%s %.0f%%  ", KN[i], pc(S.kw[i], S.kn[i])); printf("\n  moduly: "); for (int i = 1; i < 9; i++) printf("%s %.0f%%  ", MN[i], pc(S.mw[i], S.mn[i])); printf("\n  trojice: "); for (int k = 0; k < 32; k++) if (S.tn[k]) { for (int i = 0; i < 5; i++) if (k >> i & 1) printf("%.2s", KN[i]); printf(" %.0f%%  ", pc(S.tw[k], S.tn[k])); } puts(""); }
}

// HTTP only. Talks to the Go harness. Never opens MySQL or Redis.
// Weights match benchmarks/README.md (95% reads, 5% writes).
// Cacheable reads record X-Cache so the hit-rate gate ignores the forced-miss route.

import { check } from 'k6';
import http from 'k6/http';
import { Rate } from 'k6/metrics';

const cacheHitRate = new Rate('cache_hit_rate');
const base = __ENV.BASE_URL || 'http://127.0.0.1:8080';

const thresholds = {
  http_req_failed: ['rate==0'],
};
if (__ENV.CHECK_LATENCY === '1') {
  thresholds.http_req_duration = [`avg<${__ENV.AVG_MS}`, `p(95)<${__ENV.P95_MS}`];
  thresholds.cache_hit_rate = ['rate>0.80'];
}

export const options = {
  scenarios: {
    mix: {
      executor: 'constant-arrival-rate',
      rate: Number(__ENV.RATE || 20),
      timeUnit: '1s',
      duration: __ENV.DURATION || '30s',
      preAllocatedVUs: Number(__ENV.VUS || 5),
      maxVUs: Number(__ENV.VUS || 5),
    },
  },
  thresholds,
};

export default function () {
  const roll = rand(1, 100);
  let res;
  let cached = true;
  if (roll <= 40) {
    res = http.get(`${base}/matches/${rand(1, 48)}/scoreboard`);
  } else if (roll <= 60) {
    res = http.get(`${base}/tournaments/${rand(1, 12)}/standings`);
  } else if (roll <= 75) {
    res = season();
  } else if (roll <= 85) {
    res = http.get(`${base}/teams/${rand(1, 24)}/form`);
  } else if (roll <= 95) {
    cached = false;
    res = http.get(`${base}/tournaments/${rand(1, 12)}/matches?from=2026-01-01&to=2027-01-01`);
  } else {
    cached = false;
    res = writeMatch();
  }
  check(res, { 'status ok': (r) => r.status === 200 || r.status === 201 });
  if (cached) {
    cacheHitRate.add((res.headers['X-Cache'] || res.headers['x-cache']) === 'HIT');
  }
}

function season() {
  const player = rand(1, 120);
  const team = Math.floor((player - 1) / 5) + 1;
  const game = Math.floor((team - 1) / 8) + 1;
  const sid = (game - 1) * 2 + rand(1, 2);
  return http.get(`${base}/players/${player}/season/${sid}`);
}

function writeMatch() {
  const trn = rand(1, 12);
  const game = Math.floor((trn - 1) / 4) + 1;
  const baseTeam = (game - 1) * 8;
  const teamA = baseTeam + rand(1, 8);
  let teamB = teamA;
  while (teamB === teamA) {
    teamB = baseTeam + rand(1, 8);
  }
  const mapID = (game - 1) * 6 + rand(1, 6);
  const winner = rand(1, 2) === 1 ? teamA : teamB;
  return http.post(
    `${base}/matches`,
    JSON.stringify({
      tournament_id: trn,
      team_a: teamA,
      team_b: teamB,
      map_id: mapID,
      winner_team_id: winner,
    }),
    { headers: { 'Content-Type': 'application/json' } },
  );
}

function rand(min, max) {
  return Math.floor(Math.random() * (max - min + 1)) + min;
}

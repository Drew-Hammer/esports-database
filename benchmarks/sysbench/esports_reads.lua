-- Read-only workload. Every statement is an autocommit SELECT, so ProxySQL
-- routes all of it to the replica hostgroup (HG 20).
-- Use this to measure sustained reads/s against the read tier.
-- Weights match the read mix in esports_oltp.lua (scoreboard/standings/season/form/matches).

function thread_init()
   local drv = sysbench.sql.driver()
   con = drv:connect()
end

function thread_done()
   con:disconnect()
end

function event()
   local roll = sysbench.rand.uniform(1, 95)
   if roll <= 40 then
      read_scoreboard()
   elseif roll <= 60 then
      read_standings()
   elseif roll <= 75 then
      read_season()
   elseif roll <= 85 then
      read_form()
   else
      read_matches()
   end
end

function read_scoreboard()
   local id = sysbench.rand.uniform(1, 48)
   q(string.format([[
      SELECT mt.team_id, t.team_name, mt.maps_won, mt.result
      FROM MATCH_TEAM mt
      JOIN TEAM t ON t.team_id = mt.team_id
      WHERE mt.match_id = %d
   ]], id))
   q(string.format([[
      SELECT mm.map_number, mm.map_id, m.map_name, mm.winner_team_id, mm.team1_score, mm.team2_score
      FROM MATCH_MAP mm
      JOIN MAP m ON m.map_id = mm.map_id
      WHERE mm.match_id = %d
   ]], id))
   q(string.format([[
      SELECT pms.player_id, p.username, pms.team_id, mm.map_number, pms.kills, pms.deaths, pms.assists
      FROM PLAYER_MAP_STATS pms
      JOIN PLAYER p ON p.player_id = pms.player_id
      JOIN MATCH_MAP mm ON mm.match_map_id = pms.match_map_id
      WHERE mm.match_id = %d
   ]], id))
end

function read_standings()
   local id = sysbench.rand.uniform(1, 12)
   q(string.format([[
      SELECT tt.placement, tt.prize_money, t.team_id, t.team_name
      FROM TOURNAMENT_TEAM tt
      JOIN TEAM t ON t.team_id = tt.team_id
      WHERE tt.tournament_id = %d
      ORDER BY tt.placement
   ]], id))
end

function read_season()
   -- Player recent-form lookup. Drives from idx_player_map_stats_player
   -- (player_id), so it reads only this player's rows instead of scanning the
   -- whole season. Replaces the old 4-table AVG aggregate that scanned ~5,800
   -- match_map rows per call.
   local player = sysbench.rand.uniform(1, 120)
   q(string.format([[
      SELECT pms.match_map_id, pms.kills, pms.deaths, pms.assists
      FROM PLAYER_MAP_STATS pms
      WHERE pms.player_id = %d
      ORDER BY pms.player_map_stats_id DESC
      LIMIT 20
   ]], player))
end

function read_form()
   -- Team's maps/results. Drives from MATCH_TEAM by team_id (indexed) with no
   -- join or filesort. Replaces the old MATCH_TEAM->MATCH join that sorted by
   -- match_date DESC (a filesort).
   local team = sysbench.rand.uniform(1, 24)
   q(string.format([[
      SELECT mt.match_id, mt.maps_won, mt.result
      FROM MATCH_TEAM mt
      WHERE mt.team_id = %d
      ORDER BY mt.match_id DESC
      LIMIT 5
   ]], team))
end

function read_matches()
   -- Matches in a tournament. Drives from idx_match_tournament (tournament_id)
   -- with no date-range scan or extra sort. Replaces the old date-range filter
   -- that had no composite (tournament_id, match_date) index.
   local id = sysbench.rand.uniform(1, 12)
   q(string.format([[
      SELECT match_id, match_date, match_round, best_of, status
      FROM `MATCH`
      WHERE tournament_id = %d
      ORDER BY match_id
      LIMIT 50
   ]], id))
end

function q(sql)
   local rs = con:query(sql)
   if rs then
      rs:free()
   end
end

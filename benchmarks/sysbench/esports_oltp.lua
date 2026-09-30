-- SQL only. ProxySQL :6033. Never Redis.
-- Weights match benchmarks/README.md (95% reads, 5% writes).
-- Reads stay autocommit so ProxySQL sends them to replicas.
-- Writes are one transaction so they stay on the primary.

function thread_init()
   local drv = sysbench.sql.driver()
   con = drv:connect()
end

function thread_done()
   con:disconnect()
end

function event()
   local roll = sysbench.rand.uniform(1, 100)
   if roll <= 40 then
      read_scoreboard()
   elseif roll <= 60 then
      read_standings()
   elseif roll <= 75 then
      read_season()
   elseif roll <= 85 then
      read_form()
   elseif roll <= 95 then
      read_matches()
   else
      write_match()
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
   local player = sysbench.rand.uniform(1, 120)
   local team = math.floor((player - 1) / 5) + 1
   local game = math.floor((team - 1) / 8) + 1
   local season = (game - 1) * 2 + sysbench.rand.uniform(1, 2)
   q(string.format([[
      SELECT AVG(pms.kills), AVG(pms.deaths), AVG(pms.assists), COUNT(*)
      FROM PLAYER_MAP_STATS pms
      JOIN MATCH_MAP mm ON mm.match_map_id = pms.match_map_id
      JOIN `MATCH` m ON m.match_id = mm.match_id
      JOIN TOURNAMENT t ON t.tournament_id = m.tournament_id
      WHERE pms.player_id = %d AND t.season_id = %d
   ]], player, season))
end

function read_form()
   local team = sysbench.rand.uniform(1, 24)
   q(string.format([[
      SELECT m.match_id, m.tournament_id, m.match_date, mt.maps_won, mt.result
      FROM MATCH_TEAM mt
      JOIN `MATCH` m ON m.match_id = mt.match_id
      WHERE mt.team_id = %d
      ORDER BY m.match_date DESC
      LIMIT 5
   ]], team))
end

function read_matches()
   local id = sysbench.rand.uniform(1, 12)
   q(string.format([[
      SELECT match_id, match_date, match_round, best_of, status
      FROM `MATCH`
      WHERE tournament_id = %d
        AND match_date >= '2026-01-01'
        AND match_date < '2027-01-01'
      ORDER BY match_date
   ]], id))
end

function write_match()
   local trn = sysbench.rand.uniform(1, 12)
   local game = math.floor((trn - 1) / 4) + 1
   local base = (game - 1) * 8
   local team_a = base + sysbench.rand.uniform(1, 8)
   local team_b = team_a
   while team_b == team_a do
      team_b = base + sysbench.rand.uniform(1, 8)
   end
   local map_id = (game - 1) * 6 + sysbench.rand.uniform(1, 6)
   local winner = team_a
   local loser = team_b
   if sysbench.rand.uniform(1, 2) == 2 then
      winner = team_b
      loser = team_a
   end

   con:query("START TRANSACTION")
   local ok, err = pcall(function()
      con:query(string.format([[
         INSERT INTO `MATCH` (tournament_id, match_date, match_round, best_of, status)
         VALUES (%d, NOW(), 'sysbench', 1, 'COMPLETED')
      ]], trn))
      local match_id = last_id()
      con:query(string.format([[
         INSERT INTO MATCH_TEAM (match_id, team_id, maps_won, result)
         VALUES (%d, %d, 1, 'WIN'), (%d, %d, 0, 'LOSS')
      ]], match_id, winner, match_id, loser))
      con:query(string.format([[
         INSERT INTO MATCH_MAP (match_id, map_id, map_number, winner_team_id, team1_score, team2_score)
         VALUES (%d, %d, 1, %d, 13, 7)
      ]], match_id, map_id, winner))
      local map_row = last_id()
      insert_roster(match_id, map_row, game, team_a)
      insert_roster(match_id, map_row, game, team_b)
   end)
   if not ok then
      con:query("ROLLBACK")
      error(err)
   end
   con:query("COMMIT")
end

function insert_roster(match_id, map_row, game, team_id)
   local kills = 0
   for slot = 1, 5 do
      local player = (team_id - 1) * 5 + slot
      con:query(string.format([[
         INSERT INTO PLAYER_MAP_STATS
            (match_map_id, player_id, team_id, kills, deaths, assists, headshots, damage)
         VALUES (%d, %d, %d, 10, 8, 3, 4, 1500)
      ]], map_row, player, team_id))
      local stat_id = last_id()
      kills = kills + 10
      if game == 1 then
         con:query(string.format([[
            INSERT INTO VALORANT_PLAYER_STATS
               (player_map_stats_id, first_kills, first_deaths, plants, defuses, average_combat_score)
            VALUES (%d, 1, 1, 0, 0, 200.00)
         ]], stat_id))
      elseif game == 2 then
         con:query(string.format([[
            INSERT INTO R6_PLAYER_STATS
               (player_map_stats_id, entry_kills, entry_deaths, plants, disables, clutches)
            VALUES (%d, 1, 1, 0, 0, 0)
         ]], stat_id))
      else
         con:query(string.format([[
            INSERT INTO CS2_PLAYER_STATS
               (player_map_stats_id, first_kills, first_deaths, kast_percentage, rating)
            VALUES (%d, 1, 1, 70.00, 1.00)
         ]], stat_id))
      end
   end
   con:query(string.format([[
      INSERT INTO TEAM_MATCH_STATS (match_id, team_id, kills, deaths, assists)
      VALUES (%d, %d, %d, 40, 15)
   ]], match_id, team_id, kills))
end

function last_id()
   local rs = con:query("SELECT LAST_INSERT_ID()")
   local row = rs:fetch_row()
   local id = tonumber(row[1])
   rs:free()
   return id
end

function q(sql)
   local rs = con:query(sql)
   if rs then
      rs:free()
   end
end

-- Write-only workload. Every event is one START TRANSACTION ... COMMIT, so
-- ProxySQL routes all of it to the primary hostgroup (HG 10).
-- One event == one "write" for the 1,000 writes/s gate. Drive the rate with
-- --rate on the runner, not the query count.
--
-- Inserts are batched into multi-row statements so one transaction makes ~11
-- round-trips instead of ~39. The row volume is unchanged (1 match, 2
-- match_team, 1 match_map, 10 player_map_stats, 10 game stats, 2 team stats).
-- Auto-increment ids from a single multi-row INSERT are contiguous, so the 10
-- player_map_stats ids are first_stat .. first_stat+9.

function thread_init()
   local drv = sysbench.sql.driver()
   con = drv:connect()
end

function thread_done()
   con:disconnect()
end

function event()
   write_match()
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
   if sysbench.rand.uniform(1, 2) == 2 then
      winner = team_b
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
      ]], match_id, winner, match_id, (winner == team_a) and team_b or team_a))

      con:query(string.format([[
         INSERT INTO MATCH_MAP (match_id, map_id, map_number, winner_team_id, team1_score, team2_score)
         VALUES (%d, %d, 1, %d, 13, 7)
      ]], match_id, map_id, winner))
      local map_row = last_id()

      -- All 10 player rows (both teams) in one insert.
      local pms_rows = {}
      for _, tid in ipairs({ team_a, team_b }) do
         for slot = 1, 5 do
            local player = (tid - 1) * 5 + slot
            pms_rows[#pms_rows + 1] = string.format(
               "(%d, %d, %d, 10, 8, 3, 4, 1500)", map_row, player, tid)
         end
      end
      con:query(string.format([[
         INSERT INTO PLAYER_MAP_STATS
            (match_map_id, player_id, team_id, kills, deaths, assists, headshots, damage)
         VALUES %s
      ]], table.concat(pms_rows, ",")))
      local first_stat = last_id()   -- 10 contiguous ids

      -- Game-specific stats for all 10 players in one insert.
      local gs_rows = {}
      for i = 0, 9 do
         local sid = first_stat + i
         if game == 1 then
            gs_rows[#gs_rows + 1] = string.format("(%d, 1, 1, 0, 0, 200.00)", sid)
         elseif game == 2 then
            gs_rows[#gs_rows + 1] = string.format("(%d, 1, 1, 0, 0, 0)", sid)
         else
            gs_rows[#gs_rows + 1] = string.format("(%d, 1, 1, 70.00, 1.00)", sid)
         end
      end
      if game == 1 then
         con:query(string.format([[
            INSERT INTO VALORANT_PLAYER_STATS
               (player_map_stats_id, first_kills, first_deaths, plants, defuses, average_combat_score)
            VALUES %s
         ]], table.concat(gs_rows, ",")))
      elseif game == 2 then
         con:query(string.format([[
            INSERT INTO R6_PLAYER_STATS
               (player_map_stats_id, entry_kills, entry_deaths, plants, disables, clutches)
            VALUES %s
         ]], table.concat(gs_rows, ",")))
      else
         con:query(string.format([[
            INSERT INTO CS2_PLAYER_STATS
               (player_map_stats_id, first_kills, first_deaths, kast_percentage, rating)
            VALUES %s
         ]], table.concat(gs_rows, ",")))
      end

      -- Both teams' aggregate stats in one insert.
      con:query(string.format([[
         INSERT INTO TEAM_MATCH_STATS (match_id, team_id, kills, deaths, assists)
         VALUES (%d, %d, 50, 40, 15), (%d, %d, 50, 40, 15)
      ]], match_id, team_a, match_id, team_b))
   end)
   if not ok then
      con:query("ROLLBACK")
      error(err)
   end
   con:query("COMMIT")
end

function last_id()
   local rs = con:query("SELECT LAST_INSERT_ID()")
   local row = rs:fetch_row()
   local id = tonumber(row[1])
   rs:free()
   return id
end

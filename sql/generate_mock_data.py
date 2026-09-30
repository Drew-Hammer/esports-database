import random
from pathlib import Path
from datetime import date, datetime, timedelta

random.seed(4560)
OUT = Path(__file__).with_name("seed.sql")

GAMES = {
  1: ("VALORANT", ["Ascent","Bind","Haven","Lotus","Sunset","Icebox"], ["North America","Europe","Pacific"]),
  2: ("Rainbow Six Siege", ["Clubhouse","Oregon","Chalet","Kafe Dostoyevsky","Bank","Border"], ["North America","Europe","Brazil"]),
  3: ("Counter-Strike 2", ["Mirage","Inferno","Nuke","Ancient","Dust II","Anubis"], ["North America","Europe","South America"])
}
A=["Crimson","Neon","Iron","Solar","Arctic","Shadow","Quantum","Storm","Titan","Nova","Phantom","Vertex"]
B=["Foxes","Knights","Ravens","Wolves","Dragons","Guard","Legion","Falcons","Reapers","Giants","Pulse","Raiders"]
COUNTRIES=["United States","Canada","Brazil","France","Germany","United Kingdom","Sweden","Finland","Japan","South Korea"]

def q(v):
    if v is None: return "NULL"
    if isinstance(v,(int,float)): return str(v)
    return "'" + str(v).replace("\\","\\\\").replace("'","''") + "'"

def ins(table, cols, rows):
    return "INSERT INTO "+table+" ("+", ".join(cols)+") VALUES\n    "+",\n    ".join(
        "(" + ", ".join(q(v) for v in r) + ")" for r in rows
    )+";\n\n"

out=["-- Synthetic development/test data. All teams, players, competitions and results are fictional.\nUSE esports_db;\n\n"]

# Maps
maps=[]; map_by_game={}; mid=1
for gid,(gname,names,regions) in GAMES.items():
    map_by_game[gid]=[]
    for name in names:
        maps.append((gid,name,1)); map_by_game[gid].append(mid); mid+=1
out.append(ins("MAP",["game_id","map_name","active"],maps))

# Organizations and teams
orgs=[]; teams=[]; team_by_game={1:[],2:[],3:[]}; tid=1; used=set()
for gid,(gname,names,regions) in GAMES.items():
    for n in range(8):
        while True:
            name=random.choice(A)+" "+random.choice(B)
            if name not in used: used.add(name); break
        orgs.append((name+" Esports",random.choice(COUNTRIES),f"{random.randint(2015,2023)}-01-01",None))
        teams.append((tid,gid,name,random.choice(regions)))
        team_by_game[gid].append(tid); tid+=1
out.append(ins("ORGANIZATION",["organization_name","country","founded_date","website"],orgs))
out.append(ins("TEAM",["organization_id","game_id","team_name","region"],teams))

# Players
players=[]; pt=[]; players_by_team={}; pid=1
for gid in GAMES:
    for tid in team_by_game[gid]:
        players_by_team[tid]=[]
        for slot in range(5):
            players.append((f"G{gid}T{tid}P{slot+1}",f"Player{pid}",f"Mock{gid}",random.choice(COUNTRIES),f"{random.randint(1995,2005)}-{random.randint(1,12):02d}-{random.randint(1,28):02d}"))
            pt.append((pid,tid,f"2025-{random.randint(1,6):02d}-{random.randint(1,28):02d}",None,random.choice(["Player","Captain","IGL","Support","Flex"])))
            players_by_team[tid].append(pid); pid+=1
out.append(ins("PLAYER",["username","first_name","last_name","country","birth_date"],players))
out.append(ins("PLAYER_TEAM",["player_id","team_id","join_date","leave_date","player_role"],pt))

# Seasons and tournaments
seasons=[]; tournaments=[]; tourn_by_game={1:[],2:[],3:[]}; sid=1; trnid=1
for gid,(gname,_,__) in GAMES.items():
    for sn in (1,2):
        start=date(2026,1 if sn==1 else 7,1); end=date(2026,6 if sn==1 else 12,28)
        seasons.append((gid,f"2026 Season {sn}",start.isoformat(),end.isoformat()))
        for en in (1,2):
            es=start+timedelta(days=30+(en-1)*60); ee=es+timedelta(days=7)
            tournaments.append((gid,sid,f"{gname} Mock Cup S{sn}-{en}",random.choice(["Regional","Qualifier","Major","Championship"]),"Online",es.isoformat(),ee.isoformat(),float(random.choice([25000,50000,100000]))))
            tourn_by_game[gid].append(trnid); trnid+=1
        sid+=1
out.append(ins("SEASON",["game_id","season_name","start_date","end_date"],seasons))
out.append(ins("TOURNAMENT",["game_id","season_id","tournament_name","tournament_type","location","start_date","end_date","prize_pool"],tournaments))

# Tournament membership
tt=[]; tp=[]
for gid,tids in tourn_by_game.items():
    for trn in tids:
        places=list(range(1,9)); random.shuffle(places)
        for tid,place in zip(team_by_game[gid],places):
            tt.append((trn,tid,place,10000.0 if place==1 else 5000.0 if place==2 else 0.0))
            for pid in players_by_team[tid]: tp.append((trn,pid,tid))
out.append(ins("TOURNAMENT_TEAM",["tournament_id","team_id","placement","prize_money"],tt))
out.append(ins("TOURNAMENT_PLAYER",["tournament_id","player_id","team_id"],tp))

# Matches, maps, common + game-specific stats
matches=[]; mt=[]; mm=[]; pms=[]; vs=[]; r6=[]; cs=[]; tms=[]
match_id=1; match_map_id=1; stat_id=1
trn_game={t:g for g,ts in tourn_by_game.items() for t in ts}
for trn in sorted(trn_game):
    gid=trn_game[trn]
    for m in range(4):
        ta,tb=random.sample(team_by_game[gid],2); winner=random.choice([ta,tb]); loser=tb if winner==ta else ta
        dt=datetime(2026,2+((trn-1)%10),5+m,18)
        matches.append((trn,dt.strftime("%Y-%m-%d %H:%M:%S"),f"Round {m+1}",3,"COMPLETED"))
        mt += [(match_id,winner,2,"WIN"),(match_id,loser,random.choice([0,1]),"LOSS")]
        totals={ta:[0,0,0],tb:[0,0,0]}
        for mapno,mapid in enumerate(random.sample(map_by_game[gid],2),1):
            mw=random.choice([ta,tb]); win=7 if gid==2 else 13; lose=random.randint(3,6) if gid==2 else random.randint(5,11)
            sa,sb=(win,lose) if mw==ta else (lose,win)
            mm.append((match_id,mapid,mapno,mw,sa,sb))
            for team in (ta,tb):
                for player in players_by_team[team]:
                    k=random.randint(5,28); d=random.randint(5,24); a=random.randint(0,15); hs=random.randint(0,k); dmg=random.randint(700,5000)
                    pms.append((match_map_id,player,team,k,d,a,hs,dmg))
                    totals[team][0]+=k; totals[team][1]+=d; totals[team][2]+=a
                    if gid==1: vs.append((stat_id,random.randint(0,5),random.randint(0,5),random.randint(0,3),random.randint(0,2),round(random.uniform(100,350),2)))
                    elif gid==2: r6.append((stat_id,random.randint(0,5),random.randint(0,5),random.randint(0,3),random.randint(0,2),random.randint(0,2)))
                    else: cs.append((stat_id,random.randint(0,5),random.randint(0,5),round(random.uniform(45,95),2),round(random.uniform(.6,1.6),2)))
                    stat_id+=1
            match_map_id+=1
        for team in (ta,tb): tms.append((match_id,team,*totals[team]))
        match_id+=1

out.append(ins("`MATCH`",["tournament_id","match_date","match_round","best_of","status"],matches))
out.append(ins("MATCH_TEAM",["match_id","team_id","maps_won","result"],mt))
out.append(ins("MATCH_MAP",["match_id","map_id","map_number","winner_team_id","team1_score","team2_score"],mm))
out.append(ins("PLAYER_MAP_STATS",["match_map_id","player_id","team_id","kills","deaths","assists","headshots","damage"],pms))
out.append(ins("VALORANT_PLAYER_STATS",["player_map_stats_id","first_kills","first_deaths","plants","defuses","average_combat_score"],vs))
out.append(ins("R6_PLAYER_STATS",["player_map_stats_id","entry_kills","entry_deaths","plants","disables","clutches"],r6))
out.append(ins("CS2_PLAYER_STATS",["player_map_stats_id","first_kills","first_deaths","kast_percentage","rating"],cs))
out.append(ins("TEAM_MATCH_STATS",["match_id","team_id","kills","deaths","assists"],tms))

out.append(ins("AWARD",["award_name","description"],[
 ("Tournament MVP","Most valuable player of a tournament."),
 ("Finals MVP","Outstanding player in a tournament final."),
 ("Rookie of the Year","Recognition for an outstanding new player.")
]))

pa=[]
for gid,tids in tourn_by_game.items():
    for trn in tids:
        champion=next(r[1] for r in tt if r[0]==trn and r[2]==1)
        pa.append((random.choice(players_by_team[champion]),random.choice([1,2]),trn,"2026-12-20"))
out.append(ins("PLAYER_AWARD",["player_id","award_id","tournament_id","award_date"],pa))

out.append("""-- Verification
SELECT COUNT(*) AS teams FROM TEAM;
SELECT COUNT(*) AS players FROM PLAYER;
SELECT COUNT(*) AS tournaments FROM TOURNAMENT;
SELECT COUNT(*) AS matches FROM `MATCH`;
SELECT COUNT(*) AS match_maps FROM MATCH_MAP;
SELECT COUNT(*) AS player_map_stat_rows FROM PLAYER_MAP_STATS;
""")

OUT.write_text("".join(out),encoding="utf-8")
print("Created",OUT)

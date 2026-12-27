extends RefCounted
# Short-lived visual events carry the original sprite even after its cell changes.
const LIMIT=20
const RATE=16
const STEPS=16
const TALL=["fir0","fir1","fir2","hut","radio"]
const SMALL=["rock","soil","sentry","plot02","plot12",
	"build0","build1","build2","build3","build4","build5","build6","build7","build8","build9","build10",
	"camp00","camp01","camp02","camp03","camp10","camp11","camp12","camp13","camp20","camp21","camp22","camp23",
	"loot0","loot1","loot2","loot3","loot4","loot5","loot6","loot7","loot8","plot00","plot01","plot10","plot11"]
const BIG=Vector2i(192,144)
const TILE=Vector2i(96,96)
const ROOT=Vector2i(96,114)
const FOOT=Vector2i(48,72)

static func emit(s,at,kind):
	if not s.has("breaks"): s.breaks=[]
	if s.breaks.size()>=LIMIT: s.breaks.pop_front()
	s.breaks.append([s.time,at,kind])

static func prune(s):
	if not s.has("breaks"): return
	while not s.breaks.is_empty() and s.time-s.breaks[0][0]>=float(STEPS)/RATE:
		s.breaks.pop_front()
	if s.breaks.is_empty(): s.erase("breaks")

static func structure(tile):
	if tile.size()>2: return "camp%d%d"%[tile[2],tile[3]]
	if tile[0]==11: return "rock"
	if tile[0]==12: return "build3"
	return "build%d"%tile[0]

static func duration(plot,bed):
	if plot.size()>3: return maxf(.01,plot[3])
	if plot[2]: return 16.
	return (25. if plot[0]==0 else 20.)*(.5 if bed else 1.)

static func growth(plot,now,bed):
	if now>=plot[1]: return 11
	return clampi(floori(11.*(1.-(plot[1]-now)/duration(plot,bed))),0,10)

static func plant(plot,now,bed):
	var stage=growth(plot,now,bed)
	return "plot%d%d"%[plot[0],0 if stage<4 else (1 if stage<9 else 2)]

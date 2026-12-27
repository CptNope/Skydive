extends RefCounted
# The field kit at twice the text size, for phones and for anyone who asks for
# large text. Rows keep the same order as the normal pages, so keys, controllers
# and saved habits work the same. `hot` holds the extra places that can be pressed.
const Gear=preload("res://scripts/gear.gd")
const Salvage=preload("res://scripts/salvage.gd")
const Looks=preload("res://scripts/looks.gd")
const Life=preload("res://scripts/life.gd")
const Settings=preload("res://scripts/settings.gd")
const Contracts=preload("res://scripts/contracts.gd")
const Cases=preload("res://scripts/cases.gd")
const Sprites=preload("res://scripts/sprites.gd")
const Standing=preload("res://scripts/standing.gd")
const TABS=["BUILD","GUNS","CRAFT","MAP","LOOK","GEAR"]
const INK=Color("121625")
const ROW=Color("252a40")
const HINTS=[
	["LEFT RIGHT CHANGE   TAB CLOSE","ENTER EQUIP   X SCRAP   F KEEP   G CLEAR OUT","ENTER CRAFT","V WATCH A CAMP","LEFT RIGHT CHANGE   R PRESETS","T TUNE  Y REFIT  U UPGRADE  X REMOVE","ENTER TAKE   E TAKE ALL   Z CLOSE"],
	["A CHANGE   LB RB PAGES","A EQUIP   X SCRAP   Y KEEP   RT CLEAR OUT","A CRAFT   LB RB PAGES","A WATCH A CAMP   LB RB PAGES","LEFT RIGHT CHANGE   X PRESETS","Y TUNE  LT REFIT  RT UPGRADE  X REMOVE","A TAKE   Y TAKE ALL   B CLOSE"],
	["TAP TO CHANGE   HOLD TO GO BACK","PICK A GUN, THEN CHOOSE BELOW","PICK A RECIPE, THEN CRAFT","TAP A FACTION TO WATCH IT","TAP TO CHANGE   HOLD TO GO BACK","PICK A SLOT, THEN A CHANGE","PICK AN ITEM, THEN TAKE IT"]]

static func big(g,x,y,text,color):
	g.label(x,y,text,color,2,1)

static func row(g,x,y,w,h):
	var on=g.buttons.size()==g.selected
	g.buttons.append(Rect2(x,y,w,h))
	g.box(x,y,w,h-2,g.GOLD if on else ROW)
	return on

static func press(g,rect,text,color,action,on=true):
	g.box(rect.position.x,rect.position.y,rect.size.x,rect.size.y,Color("2d5349") if on else Color("23263a"))
	g.box(rect.position.x,rect.position.y,rect.size.x,2,color if on else g.DIM)
	big(g,rect.get_center().x-text.length()*6,rect.get_center().y-7,text,color if on else g.DIM)
	g.hot.append([rect,action])

static func draw(g,p):
	g.hot.clear()
	if g.ink!=null: g.ink.clear()
	g.box(0,0,640,360,INK)
	var tab=g.book_tab
	if tab==6: loot_head(g)
	else:
		for i in 6:
			var on=i==tab
			g.box(4+i*97,4,94,32,g.GOLD if on else Color("333448"))
			big(g,51+i*97-TABS[i].length()*6,13,TABS[i],g.DARK if on else g.IVORY)
			g.hot.append([Rect2(4+i*97,0,97,38),"tab%d"%i])
	g.box(590,4,46,32,Color("5b2f3a"))
	big(g,607,13,"X",g.IVORY)
	g.hot.append([Rect2(588,0,52,40),"close"])
	match tab:
		0: build(g,p)
		1: guns(g,p)
		2: craft(g,p)
		3: district(g,p)
		4: look(g,p)
		5: gear(g,p)
		6: loot(g,p)
	var note=p.msg if p.notice>0 and p.msg!="" else (g.set_hint() if tab==0 and g.selected>=3 else HINTS[g.pads.device][tab])
	big(g,8,340,note.left(52),g.MINT if p.notice>0 else g.DIM)

static func build(g,p):
	var titles=[["JOB",Gear.JOBS[p.job],Gear.JOB_INFO[p.job]],["TRAIT",Gear.TALENTS[p.trait],Gear.TALENT_INFO[p.trait]],["SKILL",Gear.SKILLS[p.skill],Gear.SKILL_INFO[p.skill]]]
	for i in 3:
		var y=44+i*62
		var on=row(g,8,y,624,60)
		big(g,20,y+9,titles[i][0],g.DARK if on else g.DIM)
		big(g,104,y+9,titles[i][1],g.DARK if on else g.GOLD)
		big(g,20,y+34,titles[i][2],g.DARK if on else g.IVORY)
		big(g,560,y+22,"< >",g.DARK if on else g.GOLD)
		g.hot.append([Rect2(545,y,34,58),"less%d"%i])
	if p.has("sets"):
		for i in p.sets.size():
			var x=8+210*i
			var on=row(g,x,234,204,60)
			var worn=p.sets[i]==Gear.outfit(p)
			g.box(x,234,4,58,g.MINT if worn else g.DIM)
			var words=g.set_lines(p,i)
			big(g,x+10,243,words[0],g.DARK if on else (g.RED if g.asking(i) else (g.MINT if worn else g.IVORY)))
			big(g,x+10,268,words[1],g.DARK if on else g.DIM)
	big(g,8,300,"LEVEL %d   XP %d/%d   ARMOR %d"%[p.lv,p.xp,25+p.lv*5,p.armor],g.MINT)
	big(g,8,319,Gear.title(p.gun)+"  MAG %d"%p.stats[2],Color(Gear.COLORS[p.gun[4]]))

# What the selected piece is, and what changes if you use it.
static func detail(g,p,item,worn,x,y):
	var s=Gear.slot(item)
	var ink=Color(Gear.COLORS[item[4]])
	var current=Gear.equipped(p,s)
	g.box(x,y,636-x,218,Color("1d2133"))
	g.box(x,y,636-x,2,ink)
	big(g,x+8,y+10,Gear.TIERS[item[4]]+"  L%d"%item[5],ink)
	for i in Settings.wrap(Gear.title(item),22).size(): big(g,x+8,y+32+i*19,Settings.wrap(Gear.title(item),22)[i],g.IVORY)
	big(g,x+8,y+54,Gear.ELEMENTS[item[2]]+" / "+Gear.mod_name(item),Color(Gear.TINT[item[2]]))
	if s==0:
		var stats=Gear.stats(p,item)
		big(g,x+8,y+80,"DAMAGE %.2f"%stats[0]+(" X%d"%stats[4] if stats[4]>1 else ""),g.IVORY)
		big(g,x+8,y+100,"MAGAZINE %d"%stats[2],g.IVORY)
		big(g,x+8,y+120,"%.1f PER SECOND"%(1./stats[1]),g.IVORY)
		if worn: big(g,x+8,y+148,"EQUIPPED",g.MINT)
		else:
			var delta=stats[0]*stats[4]/stats[1]-p.stats[0]*p.stats[4]/p.stats[1]
			big(g,x+8,y+148,"%+.1f DPS"%delta,g.MINT if delta>=0 else g.RED)
		g.weapon(Vector2(x+90,y+192),item,Vector2.RIGHT,3)
	else:
		big(g,x+8,y+80,Gear.SLOTS[s],g.DIM)
		big(g,x+8,y+100,"+%d%% "%Gear.bonus(item),g.IVORY)
		big(g,x+8,y+120,Gear.PERKS[s],g.IVORY)
		if worn: big(g,x+8,y+148,"EQUIPPED",g.MINT)
		else:
			var delta=Gear.bonus(item)-Gear.bonus(current)
			big(g,x+8,y+148,"%+d%% ON YOURS"%delta if not current.is_empty() else "EMPTY SLOT",g.MINT if delta>=0 else g.RED)
		var angle=2 if s==3 else (1 if s==4 else 0)
		g.draw_texture_rect_region(g.wardrobe.player(p,true,item),Rect2(x+190,y+128,84,84),Sprites.region(angle,0))

static func guns(g,p):
	g.selected=clampi(g.selected,0,maxi(0,p.stock.size()-1))
	for i in p.stock.size():
		var item=p.stock[i][0]
		var on=row(g,8,44+i*28,330,28)
		g.box(8,44+i*28,4,26,Color(Gear.COLORS[item[4]]))
		var marked=p.stock[i].size()>2 and p.stock[i][2]
		if marked: g.lock(318,48+i*28,true,g.DARK if on else g.GOLD,2)
		big(g,20,51+i*28,Gear.title(item)+(" X%d"%p.stock[i][1] if p.stock[i][1]>1 else ""),g.DARK if on else Color(Gear.COLORS[item[4]]))
	if p.stock.is_empty():
		big(g,40,120,"NO MATCHES" if p.search!="" else "NO SPARE GEAR",g.GOLD)
	if g.editing_search or p.search!="": big(g,12,308,("SEARCH "+(g.search_text+"_" if g.editing_search else p.search)).right(27),g.GOLD)
	press(g,Rect2(8,272,70,28),"<",g.IVORY,"page-",p.pages>1)
	big(g,122,279,"PAGE %d/%d"%[p.page+1,p.pages],g.IVORY)
	press(g,Rect2(268,272,70,28),">",g.IVORY,"page+",p.pages>1)
	detail(g,p,p.gun if p.stock.is_empty() else p.stock[g.selected][0],p.stock.is_empty(),346,44)
	if p.stock.is_empty(): return
	var row=p.stock[g.selected]
	var held=row.size()>2 and row[2]
	press(g,Rect2(346,272,290,27),"EQUIP",g.MINT,"use")
	press(g,Rect2(346,302,142,27),"LET GO" if held else "KEEP",g.GOLD,"keep",row.size()>2)
	press(g,Rect2(494,302,142,27),"SCRAP",g.RED,"alt",not held)
	var spare=p.get("spare",[])
	if g.editing_search or p.search!="" or spare.is_empty(): return
	press(g,Rect2(8,302,330,27),"SURE? +%d SCRAP"%(spare[1]*(2+spare[0])) if g.sure() else "SCRAP %s TIER X%d"%[Gear.TIERS[spare[0]],spare[1]],g.RED if g.sure() else g.IVORY,"clear")

static func craft(g,p):
	for i in Gear.RECIPES.size():
		var cost=Gear.cost(p,i)
		var ok=range(cost.size()).all(func(j):return cost[j]<=p.bag[j])
		var x=8+168*int(i/8)
		var y=44+(i%8)*35
		var on=row(g,x,y,164,35)
		big(g,x+8,y+10,Gear.RECIPES[i][0],g.DARK if on else (g.IVORY if ok else Color("7f8295")))
	var r=Gear.RECIPES[g.selected]
	var needs=Gear.cost(p,g.selected)
	g.box(350,44,286,218,Color("1d2133"))
	big(g,358,54,r[0],g.GOLD)
	var text=Settings.wrap(r[2],22)
	for i in text.size(): big(g,358,78+i*19,text[i],g.IVORY)
	var y=84+text.size()*19
	var can=true
	for j in needs.size():
		if needs[j]<1: continue
		if p.bag[j]<needs[j]: can=false
		big(g,358,y,"%s %d"%[Gear.MATERIALS[j],needs[j]],g.IVORY)
		big(g,500,y,"HAVE %d"%p.bag[j],g.MINT if p.bag[j]>=needs[j] else g.RED)
		y+=20
	var next=Gear.preview(p,0,g.selected) if g.selected in [1,2,3] else []
	if not next.is_empty():
		big(g,358,y+8,"NEXT > "+next[0],g.GOLD)
		big(g,358,y+28,next[1],g.IVORY)
		big(g,358,y+48,next[2],g.MINT if next[3]>0 else (g.RED if next[3]<0 else g.DIM))
	press(g,Rect2(350,272,286,56),"CRAFT",g.MINT,"use",can)

static func district(g,p):
	g.draw_set_transform(Vector2(8-66*1.42,46-85*1.42),0,Vector2(1.42,1.42))
	g.atlas_map()
	g.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	for k in 3:
		var y=44+k*66
		var ink=Color(Life.COLORS[k])
		var foe=Standing.hostile(g.state,k)
		g.box(296,y,340,62,ROW)
		g.box(296,y,3,62,ink)
		g.hot.append([Rect2(296,y,340,62),"watch%d"%k])
		big(g,306,y+5,Standing.NAMES[k],ink)
		big(g,410,y+5,"%s %+d"%[Standing.tier(g.state,k),Standing.of(g.state,k)],g.RED if foe else g.MINT)
		big(g,306,y+24,Standing.offer(g.state,k),g.DIM)
		var job=Contracts.of(g.state,k)
		big(g,306,y+43,"NO JOB RIGHT NOW" if job.is_empty() else Contracts.title(job)+" %d/%d"%[job.have,job.need],g.DIM if job.is_empty() else g.IVORY)
	var case=Cases.of(g.state)
	if case.is_empty():
		for i in mini(3,g.state.feed.size()): big(g,298,248+i*22,g.state.feed[i].left(28),g.DIM)
		return
	big(g,298,248,"WHO HIT THE %s?"%Cases.TITLES[case.victim],g.GOLD)
	big(g,298,270,"WHO: "+(Cases.TITLES[case.by] if Cases.who(case) else "UNKNOWN"),g.IVORY)
	big(g,298,292,"WHY: "+(Cases.reason(case) if Cases.found(case,Cases.MOTIVE) else "UNKNOWN"),g.IVORY)

static func look(g,p):
	for i in Looks.FIELDS.size()+1:
		var y=44+i*29
		var on=row(g,8,y,420,29)
		if i==Looks.FIELDS.size():
			big(g,16,y+7,"SHUFFLE",g.DARK if on else g.MINT)
			continue
		big(g,16,y+7,Looks.FIELDS[i],g.DARK if on else g.DIM)
		big(g,126,y+7,"CUSTOMIZE" if p.style[4]>=6 and i!=4 else Looks.OPTIONS[i][p.style[i]].left(17),g.DARK if on else g.IVORY)
		big(g,380,y+7,"< >",g.DARK if on else g.GOLD)
		g.hot.append([Rect2(366,y,30,28),"less%d"%i])
	g.box(436,44,200,290,Color("202439"))
	var texture=g.wardrobe.player(p,true,[],true)
	var frame=Sprites.pose(g.elapsed*.7,true)
	g.draw_texture_rect_region(texture,Rect2(446,60,180,180),Sprites.region(0,frame,texture))
	g.draw_texture_rect_region(texture,Rect2(450,236,88,88),Sprites.region(1,frame,texture))
	g.draw_texture_rect_region(texture,Rect2(536,236,88,88),Sprites.region(2,frame,texture))

static func gear(g,p):
	g.selected=clampi(g.selected,0,4)
	for i in 5:
		var item=Gear.equipped(p,i)
		var y=44+i*38
		var on=row(g,8,y,400,38)
		var ink=g.DIM if item.is_empty() else Color(Gear.COLORS[item[4]])
		g.box(8,y,4,36,ink)
		big(g,20,y+12,Gear.SLOTS[i],g.DARK if on else g.DIM)
		big(g,112,y+12,"EMPTY" if item.is_empty() else Gear.title(item),g.DARK if on else ink)
	var worn=Gear.equipped(p,g.selected)
	if worn.is_empty():
		big(g,12,244,"CRAFT ONE, OR LOOT THE FALLEN",g.GOLD)
	else:
		big(g,12,244,Gear.TIERS[worn[4]]+" L%d  "%worn[5]+Gear.ELEMENTS[worn[2]],Color(Gear.COLORS[worn[4]]))
		big(g,12,266,(Gear.MOD_INFO[worn[3]] if g.selected==0 else "+%d%% "%Gear.bonus(worn)+Gear.PERKS[g.selected]).left(33),g.IVORY)
	var matches=Gear.matches_element(p,p.gun)
	big(g,12,298,"%s LINK %d/4   +%d%% DAMAGE"%[Gear.ELEMENTS[p.gun[2]],matches,2*matches],Color(Gear.TINT[p.gun[2]]))
	for j in 4:
		var y=44+j*80
		var high=76 if j<3 else 50
		var name=["TUNE","REFIT","UPGRADE","REMOVE"][j]
		var price="TO YOUR ARMORY"
		var can=not worn.is_empty() and (j<3 or g.selected>0)
		if j==3 and g.selected==0: price="KEEP ONE WEAPON"
		if j<3 and not worn.is_empty():
			var cost=Gear.cost(p,j+1)
			price="%d SCRAP"%cost[0]+["  1 HERB","","  1 CROP"][j]
			can=p.bag[0]>=cost[0] and p.bag[1]>=cost[1] and p.bag[3]>=cost[3]
			if j==2 and worn[4]==4:
				price="TOP TIER"
				can=false
		elif j<3: price="EMPTY SLOT"
		g.box(416,y,220,high,Color("2d5349") if can else Color("23263a"))
		g.box(416,y,220,2,(g.RED if j==3 else g.MINT) if can else g.DIM)
		var next=Gear.preview(p,g.selected,j+1) if j<3 else []
		if next.is_empty():
			big(g,422,y+int(high/2)-17,name,g.IVORY if can else g.DIM)
			big(g,422,y+int(high/2)+3,price,g.MINT if can else g.DIM)
		else:
			big(g,422,y+5,name+" >",g.DIM)
			big(g,422+12*(name.length()+3),y+5,next[0].split(" ")[-1],g.IVORY)
			big(g,422,y+23,next[1],g.IVORY if can else g.DIM)
			big(g,422,y+41,next[2],g.MINT if next[3]>0 else (Color("ff9a86") if next[3]<0 else g.DIM))
			big(g,422,y+59,price,g.GOLD if can else g.DIM)
		g.hot.append([Rect2(416,y,220,high),["tune","refit","upgrade","remove"][j]])

static func loot_head(g):
	if not g.state.drops.has(g.loot_id): return
	var bag=g.state.drops[g.loot_id]
	big(g,12,13,Salvage.NAMES[bag[1]],Color(Gear.COLORS[Salvage.highest(bag[2])]))
	if g.close_bags.size()<2: return
	press(g,Rect2(300,5,60,30),"<",g.IVORY,"bag-")
	big(g,372,13,"BAG %d/%d"%[g.close_bags.find(g.loot_id)+1,g.close_bags.size()],g.IVORY)
	press(g,Rect2(500,5,60,30),">",g.IVORY,"bag+")

static func loot(g,p):
	if not g.state.drops.has(g.loot_id): return
	g.displayed_items=g.state.drops[g.loot_id][2].duplicate()
	var count=g.displayed_items.size()/6
	g.selected=clampi(g.selected,0,count-1)
	for i in count:
		var item=Salvage.item(g.displayed_items,i)
		var y=44+i*56
		var ink=Color(Gear.COLORS[item[4]])
		var on=row(g,8,y,330,56)
		g.box(8,y,4,54,ink)
		big(g,20,y+10,Gear.title(item),g.DARK if on else ink)
		big(g,20,y+32,Gear.SLOTS[Gear.slot(item)]+" / "+Gear.ELEMENTS[item[2]],g.DARK if on else g.DIM)
	detail(g,p,Salvage.item(g.displayed_items,g.selected),false,346,44)
	press(g,Rect2(346,272,142,56),"TAKE",g.GOLD,"use")
	press(g,Rect2(494,272,142,56),"TAKE ALL",g.MINT,"all")

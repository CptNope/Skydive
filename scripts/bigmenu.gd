extends RefCounted
# Every menu outside the field kit at twice the text size. Buttons keep the order
# of the normal menus, so the code that acts on them is shared.
const Settings=preload("res://scripts/settings.gd")
const Vault=preload("res://scripts/vault.gd")
const Pads=preload("res://scripts/controls.gd")

static func text(g,x,y,s,color):
	g.label(x,y,s,color,2,1)

static func lines(g,x,y,s,width,color):
	var rows=Settings.wrap(s,width)
	for i in rows.size(): text(g,x,y+i*19,rows[i],color)
	return y+rows.size()*19

static func button(g,x,y,w,h,title):
	var on=g.buttons.size()==g.selected
	g.buttons.append(Rect2(x,y,w,h))
	g.box(x,y,w,h-3,g.GOLD if on else Color("292c42"))
	g.box(x,y,w,1,g.IVORY if on else Color("464050"))
	text(g,x+12,y+int((h-3-14)/2),title,g.DARK if on else g.IVORY)
	return on

static func sheet(g,title):
	g.box(0,0,640,360,Color("0e1220f6"))
	g.box(0,0,640,2,g.GOLD)
	text(g,12,14,title,g.GOLD)

static func draw(g):
	if g.ink!=null: g.ink.clear()
	match g.screen:
		"menu": title(g)
		"help": help(g)
		"host": host(g)
		"join": join(g)
		"connecting":
			sheet(g,"CONNECTING")
			lines(g,12,120,"OPENING A ROOM" if g.mode=="ONLINE" else "CONTACTING "+g.address,50,g.IVORY)
			button(g,12,190,300,46,"CANCEL")
		"saves": saves(g)
		"settings": settings(g)
		"keys","pads": keys(g)
		"end": ending(g)
		"board": board(g)
		_: pause(g)

static func title(g):
	var titles=g.title_items()
	var step=int(224/titles.size())
	for i in titles.size(): button(g,48,130+i*step,250,step-1,titles[i])
	if g.status!="": lines(g,318,320,g.status,26,g.GOLD)
	else:
		var past=g.daily_hint() if titles[clampi(g.selected,0,titles.size()-1)]=="DAILY CHALLENGE" else g.records.summary()
		for i in past.size(): text(g,628-12*past[i].length(),318+i*19,past[i],g.GOLD if i else g.IVORY)

static func board(g):
	var b=g.board
	sheet(g,"DAILY "+g.Daily.day(b.date))
	var count="%d POSTED  %d ESCAPED"%[b.total,b.escaped] if b.total>0 else g.records.daily_note(b.date)
	text(g,628-count.length()*12,14,count,g.DIM)
	for i in b.rows.size(): board_row(g,b.rows[i],36+i*20)
	if not b.mine.is_empty() and b.mine[0]>b.TOP: board_row(g,b.mine,238)
	text(g,12,261,b.hint(),g.IVORY)
	# The first buttons share a row. Your name and the way back sit below them.
	var items=b.items()
	var top=items.size()-2
	var x=8
	for i in top:
		var w=632-x if i==top-1 else items[i].length()*12+26
		button(g,x,280,w,39,items[i])
		x+=w+4
	button(g,8,319,440,39,items[top])
	button(g,452,319,180,39,items[top+1])

static func board_row(g,row,y):
	g.box(8,y-2,624,19,Color("28413f") if row[5] else Color("1d2133"))
	var c=g.MINT if row[5] else g.IVORY
	text(g,12,y,str(row[0]),g.GOLD if row[0]<=3 else g.DIM)
	text(g,12+maxi(36,12*str(row[0]).length()+12),y,g.Board.called(row[1]),c)
	text(g,326,y,g.Board.HOW[row[2]],g.DIM if row[2]==0 else g.GOLD)
	text(g,404,y,Vault.clock(row[3]),c)
	text(g,628-12*str(row[4]).length(),y,str(row[4]),g.DIM)

static func ending(g):
	if g.ended.is_empty(): g.ended=g.records.report(g.state,g.state.players[g.local_id])
	var e=g.ended
	g.box(0,0,640,360,Color("0e1220f6"))
	g.box(0,0,640,2,g.MINT if e.won else g.RED)
	text(g,12,14,g.state.result,g.GOLD if e.won else g.RED)
	text(g,628-e.how.length()*12,14,e.how,g.IVORY)
	for i in e.rows.size():
		var row=e.rows[i]
		var y=38+i*33
		g.box(8,y,624,31,Color("1d2133"))
		text(g,16,y+9,row[0],g.DIM)
		text(g,154,y+9,row[1],g.IVORY)
		text(g,622-row[2].length()*12,y+9,row[2],g.MINT if row[3] else g.DIM)
	text(g,12,274,e.career,g.GOLD)
	text(g,12,293,"WAITING FOR THE HOST" if g.mode=="CLIENT" else g.world_name(),g.DIM)
	var items=g.menu_items()
	var wide=int((624-8*(items.size()-1))/items.size())
	for i in items.size(): button(g,8+i*(wide+8),314,wide,42,g.copied if items[i]=="COPY RESULT" and g.elapsed<g.copied_until else items[i])

static func pause(g):
	var paused=g.screen=="pause"
	g.box(0,0,640,360,Color("080a16c8"))
	g.box(120,6,400,348,g.PANEL)
	g.box(120,6,400,2,g.GOLD)
	var head=("PAUSED" if g.mode=="SOLO" else "SQUAD MENU") if paused else g.state.result
	text(g,320-head.length()*6,18,head,g.GOLD)
	var facts="FUSES %d/3  KILLS %d  %s"%[g.state.cells,g.state.kills,Vault.clock(g.state.time)]
	text(g,320-facts.length()*6,42,facts,g.IVORY)
	var note=g.world_name()
	if g.mode!="SOLO":
		note=("ROOM CODE "+g.room_code if g.room_code!="" else "LOCAL NETWORK") if paused else ("WAITING FOR THE HOST" if g.mode=="CLIENT" else "SQUAD OF %d"%g.state.players.size())
	text(g,320-note.length()*6,66,note,g.DIM)
	var items=g.menu_items()
	for i in items.size(): button(g,140,94+i*51,360,48,items[i])

static func saves(g):
	var saving=not g.state.is_empty()
	sheet(g,("SAVE RUN" if g.mode=="SOLO" else "SAVE WORLD") if saving else ("HOST A SAVED WORLD" if g.host_saved else "LOAD RUN"))
	for i in g.save_rows.size():
		var row=g.save_rows[i]
		var meta=row.meta
		var y=40+i*62
		var on=g.selected==i
		g.buttons.append(Rect2(8,y,624,60))
		g.box(8,y,624,58,g.GOLD if on else Color("242840"))
		var ink=g.DARK if on else g.IVORY
		var soft=Color("4c3a2a") if on else g.DIM
		text(g,20,y+10,"AUTO" if row.slot==Vault.AUTO else str(row.slot),ink)
		if row.status!="ok":
			text(g,80,y+10,{"missing":"EMPTY SLOT","damaged":"DAMAGED FILE","newer":"NEEDS A NEWER GAME"}[row.status],soft)
			if row.status=="damaged": text(g,80,y+33,"NO READABLE BACKUP FOUND",soft)
		else:
			text(g,80,y+10,Vault.title(meta),ink)
			var tag="THIS RUN" if saving and row.slot==g.run_slot else ""
			if row.source!="slot": tag="RECOVERED COPY"
			elif tag=="" and meta.get("squad",0)>0: tag="SQUAD OF %d"%(meta.squad+1)
			text(g,622-tag.length()*12,y+10,tag,soft)
			if g.confirm_slot!=row.slot or not on:
				text(g,80,y+33,"%s  L%d  %s"%[Vault.clock(meta.time),meta.level,Vault.objective(meta)],soft)
				var date=Vault.stamp(meta.saved)
				text(g,622-date.length()*12,y+33,date,soft)
		if g.confirm_slot==row.slot and on:
			g.box(76,y+29,552,24,Color("6b2f33"))
			text(g,80,y+33,"REPLACES THIS RUN. AGAIN TO CONFIRM",g.IVORY)
	if saving:
		g.name_rect=Rect2(8,230,624,30)
		if g.pads.device==0:
			g.box(8,230,624,30,Color("303146"))
			var name=g.run_name+("_" if g.editing_name else "") if g.editing_name or g.run_name!="" else Vault.title({"name":"","seed":g.state.seed})
			text(g,20,238,name,g.IVORY)
			var how="ENTER WHEN OK" if g.editing_name else "N TO RENAME"
			text(g,622-how.length()*12,238,how,g.GOLD)
	button(g,8,298,170,50,"BACK")
	var hint="THE LAST SAVE IS KEPT AS A BACKUP" if saving else ("FRIENDS GET THEIR SURVIVORS BACK" if g.host_saved else "RUNS ALSO SAVE EVERY TWO MINUTES")
	lines(g,192,306,g.status if g.status!="" else hint,36,g.RED if g.status!="" else g.DIM)

static func host(g):
	sheet(g,"HOST CO-OP")
	var titles=["HOST ONLINE","HOST A SAVED WORLD","HOST LOOPBACK","HOST LAN","BACK"]
	if g.web: titles=[titles[0],titles[1],titles[4]]
	for i in titles.size(): button(g,8,44+i*58,290,54,titles[i])
	var y=lines(g,314,52,"UP TO FOUR SURVIVORS. SHARE A ROOM CODE OR A LINK.",26,g.IVORY)
	if g.web: y=lines(g,314,y+16,"KEEP THE GAME IN VIEW. THE SQUAD FREEZES WHILE IT IS HIDDEN.",26,g.DIM)
	else: y=lines(g,314,y+16,"LOOPBACK IS FOR ONE COMPUTER. LAN IS FOR YOUR OWN NETWORK.",26,g.DIM)
	lines(g,314,y+16,g.status,26,g.RED)

static func join(g):
	sheet(g,"JOIN CO-OP")
	g.box(8,40,624,42,Color("303146"))
	text(g,20,54,g.address+("_" if sin(g.elapsed*5)>0 else ""),g.IVORY)
	if g.pads.device:
		text(g,622-13*12,54,"TAP TO DELETE" if g.pads.device==2 else "    X DELETES",g.DIM)
		for i in 24:
			var r=Pads.letter_rect(i,true)
			var on=g.pads.device==1 and g.pads.on_letters and i==g.pads.letter
			g.box(r.position.x,r.position.y,r.size.x,r.size.y,g.GOLD if on else Color("292c42"))
			text(g,r.get_center().x-5,r.get_center().y-7,Pads.Room.LETTERS[i],g.DARK if on else g.IVORY)
	else: lines(g,20,120,"TYPE THE FIVE-LETTER ROOM CODE" if g.web else "TYPE A ROOM CODE OR AN IPV4 ADDRESS. DEL CLEARS IT.",48,g.DIM)
	button(g,8,246,308,52,"CONNECT")
	button(g,324,246,308,52,"BACK")
	lines(g,12,310,g.status,51,g.MINT if g.status.begins_with("PRESS") else g.RED)

static func help(g):
	sheet(g,"FIELD GUIDE")
	var rows=g.help_rows()
	for i in rows.size():
		text(g,12,38+i*17,rows[i][0],g.GOLD)
		text(g,250,38+i*17,rows[i][1],g.IVORY)
	button(g,8,314,308,44,"BACK")
	button(g,324,314,308,44,"HIDE TIPS" if g.guide.active() else "REPLAY TIPS")

static func settings(g):
	sheet(g,"SETTINGS")
	for i in Settings.ROWS.size():
		var y=38+i*36
		var on=button(g,8,y,624,35,Settings.row(i,g.pads.device))
		var value=g.prefs.value(i)
		if i==6: value=g.prefs.layout_name(g.pads.device)
		text(g,622-value.length()*12,y+9,value,g.DARK if on else g.MINT)
	button(g,8,298,170,50,"BACK")
	lines(g,192,298,g.status if g.status!="" else Settings.about(g.selected,g.pads.device),36,g.RED if g.status!="" else g.DIM)

static func keys(g):
	var pad=g.screen=="pads"
	var list=Settings.PADS if pad else Settings.ACTIONS
	var tall=7 if pad else 9
	sheet(g,"CHANGE BUTTONS" if pad else "CHANGE KEYS")
	for i in list.size():
		var x=8+316*int(i/tall)
		var y=38+(i%tall)*(36 if pad else 28)
		var on=button(g,x,y,308,35 if pad else 27,list[i][0])
		var key=("PRESS ONE" if pad else "PRESS KEY") if g.binding==i else (g.pads.label(list[i][1]) if pad else g.prefs.label_of(list[i][1]).left(9))
		text(g,x+302-key.length()*12,y+(9 if pad else 5),key,g.DARK if on else g.MINT)
	button(g,8,294,308,38,"BACK")
	button(g,324,294,308,38,"STANDARD BUTTONS" if pad else "STANDARD KEYS")
	var hint="ESC TO CANCEL" if g.binding>=0 else "ENTER, THEN A KEY. KEYS IN USE SWAP PLACES."
	if pad: hint="MENU TO CANCEL" if g.binding>=0 else "A, THEN A BUTTON. BUTTONS IN USE SWAP PLACES."
	text(g,12,338,g.status if g.status!="" else hint,g.RED if g.status!="" else g.DIM)

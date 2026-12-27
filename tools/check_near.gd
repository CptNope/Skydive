extends SceneTree
const Field=preload("res://scripts/fieldwork.gd")
const Salvage=preload("res://scripts/salvage.gd")
const Cast=preload("res://scripts/near_cast.gd")
const Motion=preload("res://scripts/motion.gd")
const Sprites=preload("res://scripts/sprites.gd")
var failures=0

func expect(ok,msg):
	if not ok:
		failures+=1
		if failures<=10: push_error(msg)

func _initialize():
	var sprites=Sprites.new()
	sprites.setup()
	var m=Motion.new(sprites)
	var checked=0
	for id in 9:
		var animal=id>=7
		var n=64 if animal else ((Field.FIRST+Field.COUNT) if id<3 else 48)
		var group="life" if id<3 or animal else "mobs"
		var actor={"kind":id-4 if animal else (id if id<3 else mini(2,id-3))}
		if id==6: actor.boss=true
		if not animal: actor.kit=Salvage.roll(47310,128+id,id,10)
		var bank=load("res://art/near/%d.res"%id)
		expect(bank.frames.size()==n*3 and bank.layers==(1 if animal else 2),"Bank size")
		for view in 3:
			var signatures={}
			var throws={}
			for f in n:
				var tex=m.texture(actor,group,view,f,true)
				var img=tex.get_image()
				var area=img.get_used_rect()
				expect(img.get_size()==Cast.CELL and area.has_area(),"Empty frame "+str([id,view,f]))
				expect(area.position.x>0 and area.position.y>0 and area.end.x<256 and area.end.y<224,"Clipped "+str([id,view,f]))
				signatures[hash(img.get_data())]=true
				if id<3 and f>=Field.FIRST+Field.DOUSE*8:
					throws[[f/8,hash(img.get_data())]]=true
					expect(m.texture(actor,group,view,f).get_image().get_used_rect().has_area(),"Missing throw")
				checked+=1
			if id<3: expect(throws.size()==Field.COUNT-Field.DOUSE*8,"Repeated throw "+str([id,view]))
			expect(signatures.size()>n*3/4,"Frozen pose bank "+str([id,view]))
			var near=m.texture(actor,group,view,0,true)
			expect(m.texture(actor,group,view,0,true)==near,"Cache miss")
			expect(m.texture(actor,group,view,0).get_size()==Vector2(128,112),"Other cameras")
		expect(m.nearby.tiles.size()<=Cast.LIMIT,"Unbounded texture cache")
	var npc={"kind":0,"kit":PackedByteArray()}
	for item in [0,8,11,14,17]: npc.kit.append_array(PackedByteArray([item,1,2,3,2,1]))
	for slot in 5:
		var before=m.texture(npc,"life",1,0,true)
		var updated=npc.kit.duplicate()
		updated[slot*6+1]=3
		npc.kit=updated
		var after=m.texture(npc,"life",1,0,true)
		expect(hash(before.get_image().get_data())!=hash(after.get_image().get_data()),"Invisible equipment "+str(slot))
	print("Checked ",checked," first-person exposures. Close-up failures ",failures)
	quit(int(failures>0))

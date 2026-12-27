extends SceneTree
const Valley=preload("res://scripts/valley.gd")
const Season=preload("res://scripts/season.gd")
var art=Valley.new()
var failures=0
var count=0

func expect(value,label):
	if not value:
		if failures<10: push_error(label)
		failures+=1

func atlas(key,w,h,cols,rows):
	var img=art.tex(key).get_image()
	expect(img.get_size()==Vector2i(w*cols,h*rows),key+" dimensions")
	for y in rows:
		var variants={}
		for x in cols:
			var region=art.part(key,w,h,x,y)
			var frame=img.get_region(region.region)
			var bounds=frame.get_used_rect()
			expect(bounds.has_area(),key+" empty")
			expect(bounds.position.x>0 and bounds.position.y>0 and bounds.end.x<w and bounds.end.y<h,key+" clipped "+str([x,y,bounds]))
			variants[hash(frame.get_data())]=true
			count+=1
		expect(variants.size()>1,key+" frozen row "+str(y))

func _initialize():
	for i in 3: atlas("pine"+str(i),288,384,4,6)
	atlas("stone",160,128,4,1)
	atlas("brush",160,80,12,12)
	atlas("garden",144,144,8,24)
	atlas("hearth",160,192,8,4)
	atlas("finds",96,96,5,3)
	for key in ["earth","lodge","lodge_end","gable","shingles","brick","truck","bonnet","windscreen","rubble","mast"]:
		expect(art.tex(key).get_image().get_used_rect().has_area(),key)
	for k in [0,1,2,3,5,7,9]:
		expect(art.tex("panel"+str(k)).get_size()==Vector2(128,128),"build "+str(k))
	var season=Season.new()
	var c=Vector2i(17,19)
	season.moving=false
	var tree=art.tree("fir1",c,season)
	var fire=art.fire(c,season)
	season.now=42.
	season.wind=9
	expect(tree==art.tree("fir1",c,season) and fire==art.fire(c,season),"reduced motion")
	season.moving=true
	season.storm=true
	expect(tree!=art.tree("fir1",c,season) and fire!=art.fire(c,season),"storm frames")
	var s={"time":10.,"builds":{},"plots":{c:[1,9.,false,20.]}}
	expect(art.crop(c,s,season).region.position.y==23*144,"ripe sage")
	print("Valley cells ",count,", errors ",failures)
	quit(int(failures>0))

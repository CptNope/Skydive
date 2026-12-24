extends RefCounted
# Small transparent workshop, supply rack, barricade and watchtower tiles.
# Both renderers use these textures and the same faction fabric colors.
const CLOTH=[["20507a","4294b9","8ee9fa"],["375d3d","72a747","c8ee76"],["832f40","d75038","ff9251"]]
const MARK=[["..#..",".###.","#####","..#..","..#.."],["...##","..##.","#.#..",".##..","..#.."],["#...#",".#.#.","..#..",".#.#.","#...#"]]
const INK="151527"
const OAK="794138"
const LOG="b46840"
const SUN="f5b363"
const IRON="49465d"
const RIM="8e98a5"
var image:Image
var cloth
var faction

func block(x,y,w,h,hex):
	image.fill_rect(Rect2i(x,y,w,h),Color(hex))

func badge(x,y):
	for j in 5:
		for i in 5:
			if MARK[faction][j][i]=="#": block(x+i,y+j,1,1,"ffefbc")

func banner(x,y):
	block(x,y,4,32,INK)
	block(x+1,y+1,1,30,SUN)
	block(x-1,y,6,3,INK)
	block(x,y,4,2,"ffcb62")
	for i in 14:
		var v=2 if i>8 else (1 if i>3 else 0)
		var h=12-absi(5-(i%6)) if i>10 else 12
		block(x+3+i,y+v+3,1,h,INK)
		block(x+3+i,y+v+4,1,h-2,cloth[1 if i<8 else 0])
		block(x+3+i,y+v+4,1,1,cloth[2])
	badge(x+6,y+7)

func crate(x,y):
	block(x,y,14,12,INK)
	block(x+1,y+1,12,10,OAK)
	for j in 3: block(x+2,y+2+3*j,10,2,LOG)
	for i in 8: block(x+2+i,y+8-i,3,1,SUN)
	for i in [1,11]:
		block(x+i,y+1,2,10,IRON)
		block(x+i,y+1,2,2,RIM)
	block(x+4,y+1,7,1,SUN)

func shop():
	block(4,48,32,13,INK)
	for i in [6,29]:
		block(i,25,5,32,INK)
		block(i+1,26,3,31,OAK)
		block(i+1,27,1,28,LOG)
	block(8,32,23,13,"382436")
	for x in [11,16,21,26]:
		block(x,35,1,7,SUN)
		block(x-1,35,4,2,RIM)
	block(26,14,7,17,INK)
	block(27,15,4,10,IRON)
	block(25,13,9,4,INK)
	block(26,14,7,1,RIM)
	block(6,20,27,9,INK)
	for j in 6:
		var width=22+2*j
		block(20-width/2-2,21+j*2,width+4,3,INK)
		for i in 6:
			var left=20-width/2+int(i*width/6)
			block(left,21+j*2,int(width/6)+1,2,cloth[1 if j<4 else 0] if i%2==0 else ("edc384" if j<4 else "c38c55"))
	for i in 6:
		block(2+i*6,31,6,4,INK)
		block(3+i*6,31,5,3,cloth[1] if i%2==0 else SUN)
	block(14,25,11,11,INK)
	block(15,26,9,9,cloth[0])
	badge(17,28)
	block(3,44,34,7,INK)
	block(4,45,32,3,LOG)
	block(4,45,32,1,SUN)
	block(6,51,28,8,OAK)
	for i in [7,16,26,31]: block(i,51,2,8,LOG)
	block(7,41,10,3,IRON)
	block(6,40,12,2,RIM)
	block(9,39,5,1,"fff0ca")
	block(20,46,13,14,INK)
	block(21,47,11,12,IRON)
	block(23,49,7,8,INK)
	for i in 5:
		hottest(24+i,56,[3,6,4,5,2][i])
	block(21,58,11,1,RIM)
	banner(7,1)

func hottest(x,y,h):
	block(x,y-h,1,h,"e45c30")
	block(x,y-h/2,1,h/2+1,"ffd968")

func depot():
	block(4,53,32,8,INK)
	block(5,54,30,4,OAK)
	crate(12,37)
	crate(4,48)
	crate(18,48)
	block(22,33,12,22,INK)
	block(23,34,10,20,cloth[0])
	block(24,34,2,20,cloth[1])
	for y in [34,50]:
		block(23,y,10,3,IRON)
		block(23,y,10,1,RIM)
	badge(26,40)
	for i in 4:
		var x=5+i*3
		block(x,34-i%2*2,3,13,INK)
		block(x+1,35-i%2*2,1,11,["99bcce","afde66","f39945"][faction])

func wall():
	for i in 5:
		var x=4+i*6
		var y=23+i%2*3
		block(x,y,8,61-y,INK)
		block(x+1,y+2,5,56-y,OAK)
		block(x+1,y+1,4,17,LOG)
		block(x+1,y+1,4,2,SUN)
		block(x+2,y-1,2,2,SUN)
	for y in [33,50]:
		block(4,y,32,7,INK)
		block(4,y+1,32,4,LOG)
		block(4,y+1,32,1,SUN)
		for i in [6,14,23,32]: block(i,y+2,2,2,IRON)
	block(15,34,11,14,INK)
	block(16,35,9,11,cloth[1])
	badge(18,38)

func tower():
	banner(14,0)
	block(4,25,32,36,INK)
	for y in range(5):
		for x in [0,1,2]:
			var dx=5+10*x
			block(dx,29+y*6,9,5,"505366" if (x+y)%2 else "666378")
			block(dx,29+y*6,9,1,RIM)
	for i in range(4):
		block(4+8*i,20,8,9,INK)
		block(5+8*i,21,6,7,"7d8192")
		block(5+8*i,21,6,2,"c6c4bc")
	block(3,27,34,4,INK)
	block(4,28,32,2,RIM)
	for i in [7,28]:
		block(i,36,5,12,INK)
		block(i+1,38,2,6,"ffbc4c")
	block(13,30,14,22,INK)
	block(14,31,12,19,cloth[0])
	block(15,31,10,16,cloth[1])
	block(15,31,10,1,cloth[2])
	badge(17,37)
	block(4,58,32,2,IRON)

func setup(art):
	for k in 3:
		faction=k
		cloth=CLOTH[k]
		for role in 4:
			image=Image.create(40,64,false,Image.FORMAT_RGBA8)
			match role:
				0: shop()
				1: depot()
				2: wall()
				3: tower()
			art["camp%d%d"%[k,role]]=ImageTexture.create_from_image(image)

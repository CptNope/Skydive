extends Resource
# Compress each row independently so neighboring poses share repeated pixels.
# A miss unpacks at most eight frames (448 KiB), never a full GPU atlas.
const P=preload("res://scripts/poses.gd")
const SIZE=P.WIDTH*P.HEIGHT*4
@export var rows:Array[PackedByteArray]=[]

func append_sheet(atlas:Image):
	atlas.convert(Image.FORMAT_RGBA8)
	for view in 3:
		for row in P.Y:
			var pixels=PackedByteArray()
			for x in P.X:
				pixels.append_array(atlas.get_region(P.rect(view,row*P.X+x)).get_data())
			rows.append(pixels.compress(FileAccess.COMPRESSION_ZSTD))

func read(actor:int,view:int,f:int) -> Image:
	var row=rows[(actor*3+view)*P.Y+f/P.X]
	var start=(f%P.X)*SIZE
	var raw=row.decompress(SIZE*P.X,FileAccess.COMPRESSION_ZSTD)
	return Image.create_from_data(P.WIDTH,P.HEIGHT,false,Image.FORMAT_RGBA8,raw.slice(start,start+SIZE))

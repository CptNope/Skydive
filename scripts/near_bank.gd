extends Resource
# Lossless RGBA cells compressed independently. Loading one animation does
# not allocate a district's worth of expanded textures. Upper layers let
# hands and heads overlap an interchangeable chest piece.
const CELL=Vector2i(256,224)
const BYTES=256*224*4
@export var frames:Array[PackedByteArray]=[]
@export var layers=1
@export var length=0

func add(images):
	var raw=images[0].get_data()
	for j in range(1,images.size()): raw.append_array(images[j].get_data())
	frames.append(raw.compress(FileAccess.COMPRESSION_ZSTD))

func read(view,f):
	var raw=frames[view*length+f].decompress(BYTES*layers,FileAccess.COMPRESSION_ZSTD)
	var images=[]
	for i in layers:
		images.append(Image.create_from_data(CELL.x,CELL.y,false,Image.FORMAT_RGBA8,raw.slice(BYTES*i,BYTES*(i+1))))
	return images

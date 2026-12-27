extends SceneTree
# Offline winter palettes. Follow each animated branch, using the clear air
# above its outer edge and the original highlight clusters as snow shelves.
func _initialize():
	for key in ["pine0","pine1","pine2","stone","brush","cabin"]:
		var cabin=key=="cabin"
		var path="res://art/"+("overlook/" if cabin else "valley/")
		var src=Image.new()
		if src.load_png_from_buffer(FileAccess.get_file_as_bytes(path+key+".png"))!=OK:
			quit(1)
			return
		src.convert(Image.FORMAT_RGBA8)
		var img=src.duplicate()
		var size=src.get_size()
		var pine=key.begins_with("pine")
		var h=384 if pine else (80 if key=="brush" else 128)
		for x in size.x:
			var layer=0
			for y in size.y:
				if y%h==0: layer=0
				var ink=src.get_pixel(x,y)
				if ink.a<.5:
					layer=0
					continue
				layer+=1
				var dust=posmod(x*71+y*37+x*y*7,13)/13.
				var rim=layer<=(4 if pine else 2)
				if cabin:
					var chimney=x>=169 and x<208 and y>=8 and y<52
					var window=abs(x-119)<y-38 and y>38
					if chimney or window or y>101 or ink.r>ink.b: continue
				var value=maxf(ink.g,ink.r*.83)
				var peak=.31 if pine else .41
				var patch=sin(x*.12+sin(y*.17))*.05+cos(y*.31+x*.07)*.037
				var snow=smoothstep(peak-.15,peak+.14,value+patch)
				if cabin: snow=clampf(value*1.41+patch+.28,0.,.97)
				if rim: snow=maxf(snow,.62+dust*.35)
				if pine and y%h>332 and layer>5: snow*=.1
				var base=Color(.085,.14,.22).lerp(Color(.39,.61,.74),value)
				var ice=Color(.57,.76,.91).lerp(Color(1.,1.,1.),minf(1.,value+dust*.22+.12))
				var out=base.lerp(ice,snow)
				if not cabin:
					var k=roundf(out.g*16.)/16.
					out=Color(.06,.14,.23).lerp(Color(1.,1.,1.),k)
				out.a=ink.a
				img.set_pixel(x,y,out)
		var err=img.save_png(path+"frost_"+key+".png")
		if not cabin:
			img.resize(size.x/4,size.y/4,Image.INTERPOLATE_NEAREST)
			err|=img.save_png("res://art/overlook/frost_"+key+".png")
		if err!=OK:
			push_error("Cannot save "+key)
			quit(1)
			return
		print("Painted ",key)
	quit()

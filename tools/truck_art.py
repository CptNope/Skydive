"""Draw the truck and fuel can and synthesize the engine. Run from the project root
with Python 3 and Pillow. The results are committed, so the game never needs this."""
from PIL import Image
import math,random,wave,struct
C=dict(o='141326',d='29243c',g='49445c',l='756d79',L='a9a3a3',b='a8442f',B='cf6239',H='ef8e4f',s='71302e',w='82d4d8',W='c9f4ec',k='1f1c30',y='ffdf74',Y='fff2cc',r='cb3a46',R='ff6541',t='e7b260',i='5a5568',m='8e4250')
def hx(c): v=C[c]; return tuple(int(v[i:i+2],16) for i in (0,2,4))+(255,)
W,Hh=74,46
im=Image.new('RGBA',(W,Hh))
def px(x,y,c):
    if 0<=x<W and 0<=y<Hh: im.putpixel((x,y),hx(c))
def rect(x,y,w,h,c):
    for j in range(h):
        for i in range(w): px(x+i,y+j,c)
# Facing right. Bed on the left, cab in the middle, hood to the right.
rect(2,19,30,17,'o'); rect(3,20,28,15,'b'); rect(3,20,28,2,'H'); rect(3,22,28,2,'B')     # bed side
for x in (9,16,23): rect(x,24,1,10,'s')
rect(3,33,28,2,'s')
rect(30,5,24,31,'o'); rect(31,6,22,29,'b')
rect(31,6,20,2,'H'); rect(31,8,20,1,'B')
rect(33,10,12,10,'k'); rect(34,11,10,8,'w'); rect(34,11,10,2,'W'); px(36,15,'W'); px(37,14,'W'); px(38,13,'W')
for y in range(5,18):                                                                      # sloping windshield
    e=48+(y-5)//2
    for x in range(46,55):
        if x>e: im.putpixel((x,y),(0,0,0,0))
        elif x==e or y==5: px(x,y,'o')
        elif y>8 and x>46: px(x,y,'w' if y>10 else 'W')
rect(46,9,1,11,'k')
rect(31,21,22,2,'B'); rect(33,24,1,9,'s'); rect(44,24,1,9,'s'); rect(39,25,4,1,'t')
rect(53,18,19,18,'o'); rect(53,19,18,16,'b'); rect(53,19,18,2,'H'); rect(53,21,18,2,'B')      # hood
rect(68,22,3,5,'Y'); rect(68,22,1,5,'y'); rect(67,28,4,5,'l'); 
for y in (28,30,32): rect(67,y,4,1,'g')
rect(56,24,8,1,'s'); rect(56,26,8,1,'s')
rect(1,34,72,3,'o'); rect(2,35,70,1,'g'); rect(70,33,4,4,'L'); rect(70,36,4,1,'g'); rect(0,33,4,4,'l')
for x,y in ((6,27),(12,30),(19,25),(27,28),(48,29),(58,30),(62,22),(36,28)): rect(x,y,2,1,'m'); px(x,y+1,'m')     # rust
def wheel(cx,cy):
    for y in range(-7,8):
        for x in range(-7,8):
            d=math.hypot(x,y)
            if d<=7.3: px(cx+x,cy+y,'o')
            if d<=5.8: px(cx+x,cy+y,'d')
            if d<=3.4: px(cx+x,cy+y,'l')
            if d<=1.4: px(cx+x,cy+y,'g')
    px(cx-2,cy-2,'L'); px(cx-1,cy-2,'L')
wheel(15,37); wheel(59,37)
# crates and a tarp in the bed
rect(6,13,11,7,'o'); rect(7,14,9,5,'i'); rect(7,14,9,1,'l'); rect(19,15,9,5,'o'); rect(20,16,7,3,'g')
im.save('art/truck.png')
W,Hh=22,19
im=Image.new('RGBA',(W,Hh))
rect(4,3,14,16,'o'); rect(5,4,12,14,'r'); rect(5,4,12,2,'R'); rect(5,16,12,2,'m')
rect(6,0,7,4,'o'); rect(7,1,5,2,'R'); rect(8,3,3,1,'o'); rect(14,1,4,4,'o'); rect(15,2,2,2,'t')
for i in range(7): px(7+i,7+i,'m'); px(14-i,7+i,'m'); px(8+i,7+i,'R')
im.save('art/loot8.png')
random.seed(4); rate=24000; n=int(rate*.95); out=[]; lp=0
for i in range(n):
    t=i/rate; ph=(t*24)%1; pulse=math.exp(-ph*7)*math.sin(2*math.pi*62*t)+.5*math.exp(-ph*10)*math.sin(2*math.pi*118*t+1)
    lp+=(random.uniform(-1,1)-lp)*.12
    v=.62*pulse+.55*lp*(.35+math.exp(-ph*6))
    fade=min(1,i/600,(n-i)/2400); out.append(int(max(-1,min(1,v*.8*fade))*30000))
w=wave.open('audio/engine.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(rate); w.writeframes(struct.pack('<%dh'%n,*out)); w.close()

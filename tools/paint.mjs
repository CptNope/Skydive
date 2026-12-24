// Original Skydive pixel patterns. Run with Node 22+ from any directory.
// Each part occupies a strip of front, right and back cels. Transparent pixels
// are skipped. Rows are aligned to the boot sole at y=36 and center x=20.
import {writeFileSync} from 'node:fs';
import {deflateSync,crc32} from 'node:zlib';

const pal={
 '#':'141326', p:'29243c', v:'49445c', l:'756d79', w:'fff2cc', t:'e7b260',
 r:'cb3a46', R:'ff6541', a:'8e4250', b:'714139', f:'ac6241', g:'815e4c',
 i:'82f4ee', I:'4784ab', d:'283b55', j:'3c5365', e:'7292a0', u:'b0c4b4',
 s:'9b4d40', S:'da7951', F:'ffb273', L:'ffdc9e', // complexion
 h:'3e2534', H:'743938', A:'ae523b', B:'f88a41', // hair
 x:'5a2936', y:'aa4433', z:'ef702f', Z:'ffb247', // coat
 m:'21424d', n:'207483', o:'36b4af', O:'89ffe1', // trim
 k:'2c2435', K:'755446', q:'c48a53', Q:'ffcf77', // luggage
 V:'fff37a', G:'89d673', D:'346154'
};
const parts=[];
let at,dir;
function part(name,draw){
  const pixels=new Uint8Array(120*40*4);
  at=pixels;
  for(dir=0;dir<3;dir++)draw(dir===1,dir===2);
  parts.push({name,pixels});
}
function dot(x,y,c){
  if(c==='.'||c===' ')return;
  if(!pal[c]||x<0||x>=40||y<0||y>=40)throw Error([x,y,c]);
  const v=parseInt(pal[c],16);
  at.set([v>>16,v>>8&255,v&255,255],4*(y*120+dir*40+x));
}
function rect(x,y,w,h,c){
  for(let j=0;j<h;j++)for(let i=0;i<w;i++)dot(x+i,y+j,c);
}
function tile(x,y,...rows){
  rows.forEach((row,j)=>[...row].forEach((c,i)=>dot(x+i,y+j,c)));
}
function round(x,y,w,h,c){
  rect(x+1,y,w-2,h,c);rect(x,y+1,w,h-2,c);
}
function pair(fn){for(const sign of [-1,1])fn(sign)}

for(let i=0;i<5;i++)part('stride'+i,(side,back)=>{
  const step=[0,1,0,-1,0][i];
  for(const sign of [-1,1]){
    const lift=(i===2&&sign===1||i===4&&sign===-1)?2:0;
    const x=17+(side?sign*(1+step*4):sign*(i===2||i===4?3:4));
    const y=30-lift-(side?0:Math.max(0,sign*step));
    const hip=17+sign*(side?1:3);
    rect(hip,27,6,5,'#');rect(hip+1,28,4,3,'d');
    rect(x,y,6,6,'#');rect(x+1,y,4,4,side&&sign<0?'p':'j');
    rect(x+1,y+2,4,1,'d');rect(x+1,y+1,2,1,'e');
    const shoe=x-(sign<0&&!side?1:0);
    tile(shoe,y+3,'.#####.','#gKppp#','#vvppp#','#######');
    if(back)rect(shoe+2,y+5,3,1,'K');
    if(side)rect(shoe+4,y+5,2,1,'l');
  }
});

for(let i=0;i<6;i++)part('coat'+i,(side,back)=>{
  const center=side?22:20, x=side?14:12;
  const width=side?12:16;
  if(i===1||i===4){ // split tails
    round(x-1,24,width+2,8,'#');rect(x,25,width,6,'x');
    rect(x,29,width,1,i===1?'z':'o');rect(center-2,29,3,3,'#');
  }
  round(x,18,width,12,'#');rect(x+1,20,width-2,9,'x');
  rect(x+2,21,width-4,6,'y');rect(x+2,21,width-6,4,'z');
  rect(x+2,21,3,1,'Z');rect(x+1,27,width-2,2,'p');
  for(let n=x+2;n<x+width-2;n+=4)rect(n,27,2,2,'K');
  if(!back)tile(center-2,21,'x#wx','y#tx','y#xx','y#xx','y#xx','y#xx','####','#tt#');
  switch(i){
    case 0: // alpine flight jacket
      rect(x+1,22,width-2,1,'Z');rect(x+1,23,width-2,1,'y');
      if(!back)tile(center-4,23,'www','mnn','mmm');
      break;
    case 1: // crossed cartridge belt
      for(let j=0;j<6;j++){
        rect(center+2-j,21+j,3,1,'#');
        dot(center+3-j,21+j,j%2?'f':'t');
      }break;
    case 2: // carrier plates
      round(x+1,20,width-2,8,'#');
      for(let j=0;j<3;j++){
        rect(x+2,21+j*2,width-4,2,'d');rect(x+2,21+j*2,width-5,1,j===0?'e':'j');
      }
      rect(x+2,24,width-4,1,'n');rect(center-1,22,2,1,'O');break;
    case 3: // rescue
      rect(x+1,24,width-2,2,'w');rect(center-2,21,5,6,'w');
      rect(center,22,1,4,'r');rect(center-1,23,3,2,'r');break;
    case 4: // mantle
      for(let j=0;j<5;j++){
        rect(center-5+j,21+j,10-2*j,1,'m');rect(center-4+j,21+j,8-2*j,1,'n');
        dot(center-5+j,21+j,'O');
      }
      dot(center-1,25,'t');break;
    case 5: // denim bib
      for(const n of [center-4,center+2])rect(n,20,2,7,'d');
      rect(center-4,23,8,6,'j');rect(center-3,24,6,4,'d');
      for(const n of [center-3,center+2])dot(n,23,'t');
      rect(center-2,25,4,1,'e');break;
  }
});

for(let pose=0;pose<3;pose++)part('sleeves'+pose,(side,back)=>{
  function sleeve(x,y){
    tile(x,y,'..###..','.##Zz#.','#ZZzzy#','#zzzyx#','#zyyyx#','#Ooonm#','#yyxx##','.####..','.#vvp#.','.#ppp#.','..###..');
  }
  if(side)sleeve(16+[0,3,-3][pose],20);
  else pair(sign=>sleeve(sign<0?8:25,20+(pose===0?0:sign*(pose===1?1:-1))));
});
part('face',(side,back)=>{
  round(12,7,16,12,'#');rect(14,18,12,2,'#');
  round(13,8,14,10,'S');
  if(back){rect(14,13,12,5,'s');rect(15,17,10,2,'S');return}
  round(side?17:14,10,side?11:12,8,'F');
  rect(15,17,11,2,'S');rect(16,17,8,1,'F');
  tile(side?16:11,14,'###','#FS','#Ss','.##');
  if(!side)tile(26,14,'###','SF#','sS#','##.');
  rect(side?21:15,12,side?6:9,1,'L');
  if(side)tile(26,15,'FL#','FS#','S#.');
  else tile(19,16,'FL','Ss');
});
for(let i=0;i<2;i++)part('eyes'+i,(side,back)=>{
  if(back)return;
  for(const x of side?[24]:[16,22]){
    rect(x-1,13,3,1,'s');
    if(i)rect(x-1,15,3,1,'#');
    else tile(x,14,'w#','##','##');
    rect(x-1,17,2,1,'S');
  }
});
for(let i=0;i<8;i++)part('hair'+i,(side,back)=>{
  if(i===7)return;
  round(11,6,18,7,'#');round(13,5,14,6,'#');
  rect(12,8,16,4,'h');round(13,6,14,5,'H');rect(14,7,9,2,'A');
  rect(15,7,4,1,'B');dot(22,7,'B');
  if(back||side){
    round(11,10,side?10:18,9,'#');rect(12,11,side?8:16,6,'h');
    for(let x=12;x<(side?20:28);x+=3){
      rect(x,10,2,5+x%3,'H');rect(x,10,1,2+x%3,'A');dot(x,17,'H')
    }
  }else{
    tile(11,11,'#HHh','#Hh.','#h..');tile(25,11,'hHH#','.hH#','..h#');
  }
  if(i===0){ // quiff
    tile(14,4,'...##...####.','..#AA###HAB#.', '.#HABBAAAB#.','#HAHHAAHH#..');
    if(!back)tile(18,10,'HHAAAHHHh','hHHAHHhh.','.hHHh....','..h......');
  }
  if(i===1||i===6){ // bob or long
    const h=i===1?9:12;
    for(const x of side?[11,16]:[10,25]){
      rect(x,10,5,h,'#');rect(x+1,10,3,h-1,'h');rect(x+1,10,2,h-2,'H');
      rect(x+1,11,1,3,'A');dot(x+2,15,'A');
    }
    if(back)rect(13,14,14,4,'H');
    if(!back)tile(15,10,'AHHHHHHAHH','AHHHHHHHhh','HHhh.hhh..','h.........');
  }
  if(i===2){ // curls
    for(const [x,y] of [[10,9],[12,6],[16,4],[21,5],[25,7],[25,10],[17,8],[13,9]]){
      round(x,y,6,5,'#');round(x+1,y+1,4,3,'H');rect(x+1,y+1,2,1,'A');dot(x+2,y+1,'B');
    }
  }
  if(i===3){ // crest
    tile(side?14:16,2,'.##..###.','.#A##AB#.','##ABABBA#','#AABAAH#.','#HAHHHH#.', '.HHHHHh..');
    rect(12,10,3,2,'h');rect(26,10,2,2,'h');
  }
  if(i===4){ // topknot
    round(16,1,9,6,'#');round(17,2,7,4,'H');rect(18,2,4,1,'B');
    rect(17,5,7,1,'o');rect(19,5,2,1,'O');
    if(!back)tile(18,11,'hHHHHHh','.hHHH..','..hH...','...h...');
  }
  if(i===5){ // swept spikes
    tile(9,4,'...##.##...#...','.##HA#HB###A##.','.#AHAHBAABBAA#.','##HAAAAAHHHH#..','#HHHHAHHHHHH...','.#hHHHHh.......','..#hhh.........');
    if(!back)tile(13,10,'HAAHHHHHHHH','hHAAHHHHhh.','.hHHHhh....','..hHH......','...h.......');
  }
});
part('ponytail',(side,back)=>{
  const x=side?5:10;
  tile(x,11,'....####.','...#HAAH#','..#AAHH#.','..#HHh#..','.#AHHh#..','.#AHh#...','.#HHh#...','.#Hhh#...','.#Hhh#...','#AHh#....','#Hhh#....','#hh#.....','.#h#.....','..#......');
});
// Eight job silhouettes. Hair can also be worn uncovered.
for(let i=0;i<8;i++)part('hat'+i,(side,back)=>{
  function crown(color,lit,shade){
    round(10,7,20,5,'#');round(12,5,16,5,'#');rect(14,4,12,2,'#');
    rect(11,8,18,3,shade);rect(12,7,16,3,color);
    rect(13,6,14,3,color);rect(15,5,10,2,color);
    rect(14,6,8,1,lit);rect(12,7,3,1,lit);dot(12,8,lit);
  }
  switch(i){
    case 0:
      crown('z','Z','y');
      if(!back){
        tile(side?21:17,6,'..ww..','.wttw.','..ww..');
        round(side?17:10,10,side?17:21,3,'#');
        rect(side?18:11,10,side?15:19,1,'Z');rect(side?19:12,11,side?13:17,1,'y');
      }else rect(17,9,6,2,'p');
      break;
    case 1:
      crown('v','e','p');round(10,9,20,4,'#');rect(11,10,18,2,'v');
      for(let x=11;x<28;x+=2)dot(x,10,'l');
      rect(12,10,4,2,'z');break;
    case 2:
      crown('w','w','u');rect(11,10,18,2,'w');
      rect(side?23:19,6,2,6,'r');rect(side?21:17,8,6,2,'r');break;
    case 3:
      crown('j','e','d');rect(10,9,20,3,'#');rect(10,9,19,1,'e');
      if(!back)tile(side?20:12,11,'###############','#eIIIIIIIIIIId#','#IiiIiIIIIIIId#','#IIIIIIIIIIIdd#','.#############.');
      rect(11,11,3,5,'d');rect(11,11,2,3,'j');break;
    case 4:
      rect(10,8,20,3,'#');rect(11,9,18,1,'f');
      for(const x of side?[21]:back?[]:[13,21])tile(x,6,'.####.','#lllv#','#diiI#','#iIId#','#IIdd#','.####.');
      break;
    case 5:
      crown('t','w','f');rect(11,9,18,2,'r');
      round(5,10,30,4,'#');rect(6,11,28,2,'t');rect(6,11,20,1,'w');
      for(const x of [9,11,18,28,31])dot(x,12,'f');break;
    case 6:
      tile(6,10,'...####','#.##Rr#','##Rrrr#','#Rrr##.','.###...','..#rr#.','...#rr#','....##.');
      rect(10,9,20,4,'#');rect(11,9,18,3,'r');rect(11,9,16,1,'R');
      if(!back)rect(side?23:19,9,2,3,'w');break;
    case 7:
      tile(11,0,'..........######.','.........#oonnnO#','.......##onmmm##.','......#oonnmm#...','.....#Oonnnnm#...','....#Oonnnnnmm#..','...#Oonnnnnnmmm#.','..#oonnnnnnnnmmm#','.##nnnnnnnnnnmmm#','#KKKKKKKttKKKKKKK#');
      round(6,10,28,4,'#');rect(7,11,26,2,'m');rect(8,10,24,2,'n');rect(8,10,14,1,'o');
      rect(18,8,4,3,'t');rect(19,9,2,1,'w');break;
  }
});
for(let i=0;i<6;i++)part('trim'+i,(side,back)=>{
  round(12,18,16,4,'#');rect(13,19,14,2,'n');rect(13,19,10,1,'o');rect(14,19,3,1,'O');
  if(i===0)tile(13,20,'mnoo#','mnoo#','#nom#','#nm#.','.##..');
  if(i===1&&!back)tile(side?20:14,16,'m##########','#ooooononn#','#nnnononnm#','.mmnnnnmm#.','..mmmmmm#..');
  if(i===2&&!back){
    rect(12,14,17,1,'#');
    for(const x of side?[22]:[13,21])tile(x,13,'#######','#OOond#','#Oonnd#','#onnmd#','.####..');
  }
  if(i===3&&!back)tile(side?20:14,16,'..########..','##hHHHHHHh##','#HHHhhhhHHH#','.hHHHHHHHHh.','..hHHAAHHh..','...hhHHhh...','.....hh.....');
  if(i===4){
    for(const x of side?[13]:[9,26])tile(x,12,'.###.','#vll#','#vzo#','#vno#','#vmn#','.###.');
    if(!back)rect(side?16:12,17,5,1,'#');
  }
  if(i===5&&!back){
    tile(side?21:14,16,'..########..','.#vjeejjvv#.','#ppjddjjppp#','#evdjjdvvev#','.##djjd###..','...#dd#.....','....##......');
  }
});
for(let i=1;i<6;i++)part('pack'+i,(side,back)=>{
  const x=side?9:13;
  const w=side?7:14;
  round(x,18,w,12,'#');round(x+1,19,w-2,10,'K');
  rect(x+1,20,w-2,3,'q');rect(x+2,19,w-4,1,'Q');
  rect(x+1,23,w-2,1,'k');
  if(i===1||i===2){
    rect(x+2,25,w-4,3,'q');rect(x+2,26,w-4,1,'K');
    for(const n of [x+2,x+w-4]){rect(n,20,2,5,'k');rect(n,23,2,1,'t')}
    if(i===2){round(x-1,16,w+2,5,'#');rect(x,17,w,3,'n');rect(x,17,w,1,'O');for(const n of [x+1,x+w-2])rect(n,17,1,3,'k')}
  }
  if(i===3){
    rect(x+1,21,w-2,7,'w');rect(x+Math.floor(w/2)-1,22,2,5,'r');rect(x+1,24,w-2,1,'r');
  }
  if(i===4){
    rect(x,9,2,10,'#');rect(x,9,1,8,'e');rect(x,8,2,2,'R');
    rect(x+1,19,w-2,9,'d');rect(x+1,20,w-2,3,'#');rect(x+2,21,w-4,1,'G');
    for(let n=0;n<3;n++)rect(x+2,24+2*n,w-4,1,'j');
  }
  if(i===5){
    for(const n of side?[x]:[x,x+7])tile(n,16,'..###..','.#vvv#.','.#####.','#eOOon#','#eOonn#','#eOonn#','#eOonn#','#eOonn#','#eOonn#','#eOonn#','#eOonn#','#vjjjj#','.#####.');
  }
});
for(let i=0;i<3;i++)part('dead'+i,(side,back)=>{
  const skin=['G','S','e'][i],shade=['D','s','j'][i];
  const x=i===2?11:13;
  round(x,9,i===2?19:16,11,'#');
  round(x+1,10,i===2?17:14,9,shade);
  round(x+2,10,i===2?15:12,8,skin);
  rect(14,12,12,1,'u');rect(16,10,3,1,'r');
  if(i===0)tile(12,7,'..###..##..','.#HhH##HH#.', '#HHhHHhhh##','.#hh...h...');
  if(i===1)tile(14,5,'..##...##.','.#Rr###R#.', '#RrRrrR#..','#rrRrRr##.','.#rrrRrr#.');
  if(i===2){rect(12,9,17,3,'v');rect(12,9,13,1,'e');rect(15,10,2,2,'r')}
  if(!back){
    for(const n of side?[23]:[14,22]){
      tile(n,13,'####','#rr#','#VV#','.##.');
    }
    tile(side?22:16,17,'########','#w#w#w##','#aarrrr#','.##w##r.','......r.');
    dot(18,12,shade);
  }
  for(const n of side?[14]:[10,25]){
    const a=side?18:n;
    tile(a,21,'..###..','.zyyx#.','#yyxx##','#x#x##.','#DDGDD#','#GGuGD#','.DDGDD#','.DGGG#.','.#G#G#.','..#.#..');
    if(side)tile(23,22,'..#######.','##DDGGuGG#','#GGGGDD#G#','.####..##.');
  }
  rect(17,23,5,1,'r');rect(19,24,2,2,'a');dot(17,28,'r');
});

// Pack four strips across. Each section can also be repainted directly in the PNG.
const width=480,height=40*Math.ceil(parts.length/4);
const raw=Buffer.alloc((width*4+1)*height);
const rows={};
parts.forEach(({name,pixels},i)=>{
  const x=i%4*120,y=Math.floor(i/4)*40;
  rows[name]=[x,y];
  for(let j=0;j<40;j++)raw.set(pixels.subarray(j*480,j*480+480),(y+j)*(width*4+1)+1+x*4);
});
const word=v=>{const b=Buffer.alloc(4);b.writeUInt32BE(v);return b};
function chunk(type,data){
  const d=Buffer.concat([Buffer.from(type),data]);
  return Buffer.concat([word(data.length),d,word(crc32(d))]);
}
const png=Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),
  chunk('IHDR',Buffer.concat([word(width),word(height),Buffer.from([8,6,0,0,0])])),
  chunk('IDAT',deflateSync(raw)),chunk('IEND',Buffer.alloc(0))]);
const save=(path,data)=>writeFileSync(new URL('../'+path,import.meta.url),data);
save('art/survivors.png',png);
save('scripts/cels.gd','# Generated by tools/paint.mjs. Pixel origins in art/survivors.png.\nextends RefCounted\nconst ORIGIN = '+JSON.stringify(rows,null,1).replace(/\[\s+(\d+),\s+(\d+)\s+\]/g,'[$1, $2]')+'\nconst DYES = '+JSON.stringify([...('sSFLhHABxyzZmnoOkKqQ')].map(c=>pal[c]))+'\n');
console.log(parts.length+' parts painted, '+width+' x '+height);

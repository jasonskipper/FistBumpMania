// The whole cast, drawn from code. Every fist faces right in a 240x230 box (origin at -30,-60).
const INK='#2a1440';
const S=(w=6)=>`stroke="${INK}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"`;
const path=(d,fill='none',w=6,x='')=>`<path d="${d}" fill="${fill}" ${w?S(w):''} ${x}/>`;
const line=(d,c=INK,w=5,x='')=>`<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${x}/>`;
const rect=(x,y,w,h,r,fill,sw=6,ex='')=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${fill}" ${sw?S(sw):''} ${ex}/>`;
const circ=(x,y,r,fill,sw=0)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" ${sw?S(sw):''}/>`;
function starPath(cx,cy,n,R,r,rot=-Math.PI/2){let p='';for(let i=0;i<n*2;i++){const a=Math.PI*i/n+rot,q=i%2?r:R;p+=`${i?'L':'M'}${(cx+q*Math.cos(a)).toFixed(1)} ${(cy+q*Math.sin(a)).toFixed(1)}`}return p+'Z'}
let uid=0;

function eyes(kind,o={}){           // drawn around x 80 and 108, y 56
  const L=79,R=108,y=o.y||56,iris=o.iris||'#1a1230';
  const eye=(x,r,ry,pr,dx=4,dy=2)=>`<ellipse cx="${x}" cy="${y}" rx="${r}" ry="${ry}" fill="#fff" ${S(4)}/>`+circ(x+dx,y+dy,pr,iris)+circ(x+dx+2.5,y+dy-3.5,pr*.38,'#fff');
  const lid=(x,r,ry,fill,cut)=>{const id='l'+(uid++);return `<clipPath id="${id}"><rect x="${x-r-4}" y="${y-ry-6}" width="${2*r+8}" height="${cut}"/></clipPath><ellipse cx="${x}" cy="${y}" rx="${r}" ry="${ry}" fill="${fill}" ${S(4)} clip-path="url(#${id})"/>`+line(`M${x-r} ${y-ry-6+cut} h${2*r}`,INK,4)};
  switch(kind){
    case 'calm': return eye(L,12,14.5,6.5)+eye(R,12,14.5,6.5);
    case 'big': return eye(L,14,17,5,3,1)+eye(R,14,17,5,3,1);
    case 'mean': return eye(L,12.5,13.5,5.5,4,3)+eye(R,12.5,13.5,5.5,4,3);
    case 'sly': return eye(L,13,14,6,5,3)+eye(R,13,14,6,5,3)+lid(L,13,14,o.lid,17)+lid(R,13,14,o.lid,17);
    case 'hurt': return line(`M${L-9} ${y-9} l16 9 l-16 9`)+line(`M${R+9} ${y-9} l-16 9 l16 9`);
    case 'happy': return line(`M${L-11} ${y+5} q11 -18 22 0`,INK,6)+line(`M${R-11} ${y+5} q11 -18 22 0`,INK,6);
  } return '';
}
const brows={
  calm:line('M66 35 q12 -9 23 -3 M100 32 q12 -6 22 3',INK,6), worry:line('M64 33 q10 -10 22 -10 M102 23 q12 0 21 10',INK,6),
  mean:line('M61 36 L92 48 M126 36 L98 48',INK,9), heavy:path('M56 28 L92 42 L90 54 L56 42Z M130 28 L98 42 L100 54 L130 42Z',INK,4),
  sly:line('M64 38 q12 -4 24 0 M99 29 q12 -8 23 2',INK,6), none:''};
const mouths={
  smile:line('M82 79 q12 10 26 0'), nervous:line('M80 82 q5 -6 10 0 t10 0 t10 0',INK,5), smirk:line('M80 82 q18 6 30 -7'),
  frown:line('M82 86 q12 -10 26 0'), grit:path('M78 76 h34 q3 6 0 12 h-34 q-3 -6 0 -12Z','#fff',4)+line('M87 77 v10 M95 77 v10 M103 77 v10',INK,3),
  teeth:line('M76 82 q18 -7 40 0')+path('M83 81 l4 -11 l5 10Z M101 80 l5 -11 l4 12Z','#fff',3.5),
  grin:path('M78 75 q17 5 34 0 q-2 17 -17 17 t-17 -17Z','#7a1f3d',4)+path('M82 77 q13 4 26 0 v5 q-13 4 -26 0Z','#fff',0),
  ouch:`<ellipse cx="95" cy="83" rx="8" ry="9" fill="#7a1f3d" ${S(4)}/>`, none:''};

function fist(c,parts={}){
  const id='h'+(uid++); let g=parts.back||'';
  g+=path('M22 52 H80 V112 H22Z',c.dark);                                   // wrist
  g+=parts.cuff||rect(2,36,38,92,13,c.cuff)+rect(10,47,8,68,4,'#fff',0,'opacity=".35"');
  const hand='M88 14 H128 Q152 14 152 40 V110 Q152 137 126 137 H88 Q52 137 52 100 V50 Q52 14 88 14Z';
  g+=path(hand,c.main);
  g+=`<clipPath id="${id}"><path d="${hand}"/></clipPath><g clip-path="url(#${id})">`+
     path('M50 84 Q60 124 104 124 H160 V150 H40Z',c.dark,0,'opacity=".7"')+(parts.pattern||'')+`</g>`+path(hand,'none');
  if(!parts.noShine) g+=line('M66 44 q3 -18 22 -19',c.light,8);
  for(const [w,y] of [[50,13],[61,43],[60,73],[48,102]]){                   // fingers
    g+=rect(122,y,w,34,16,c.main);
    g+=line(`M136 ${y+10} h${w-29}`,c.light,6)+line(`M${122+w-9} ${y+13} q4 5 0 11`,c.dark,4);
    if(parts.finger) g+=parts.finger(122+w,y);
  }
  g+=parts.under||'';
  g+=`<g transform="rotate(-10 110 106)">`+rect(70,91,84,34,17,c.main)+line('M87 101 h38',c.light,6)+line('M137 101 q9 7 2 15',c.dark,4)+(parts.thumb||'')+`</g>`;
  return g+(parts.face||'')+(parts.front||'');
}
const face=(e,b,m,o)=>brows[b]&&(b==='heavy')?eyes(e,o)+brows[b]+mouths[m]:eyes(e,o)+brows[b]+mouths[m];
const blush=(c)=>`<ellipse cx="66" cy="73" rx="7" ry="4.5" fill="${c}" opacity=".7"/><ellipse cx="120" cy="71" rx="6" ry="4.5" fill="${c}" opacity=".7"/>`;
const spark=(x,y,r,c='#fff')=>`<path d="${starPath(x,y,4,r,r*.28)}" fill="${c}"/>`;
const cuffStripe=(c1,c2)=>rect(2,36,38,92,13,c1)+`<path d="M5 60 H37 M5 104 H37" stroke="${c2}" stroke-width="9"/>`+rect(2,36,38,92,13,'none');
const moods={calm:['calm','calm','smile'],punch:['mean','mean','grit'],win:['happy','calm','grin'],hurt:['hurt','worry','ouch']};
const m=(mood,o)=>face(...moods[mood],o);
const vein=`<g transform="translate(150 -2)">`+['M-4 -16 q1 11 -12 12','M4 -16 q-1 11 12 12','M-4 14 q1 -11 -12 -12','M4 14 q-1 -11 12 -12'].map(d=>line(d,INK,11)).join('')+['M-4 -16 q1 11 -12 12','M4 -16 q-1 11 12 12','M-4 14 q1 -11 -12 -12','M4 14 q-1 -11 12 -12'].map(d=>line(d,'#ff4458',5.5)).join('')+`</g>`;
const mad=mood=>mood==='mad'?vein:'';
const pick=(mood,calm,angry,hurt=face('hurt','worry','ouch'))=>mood==='hurt'?hurt:mood==='mad'?angry:calm;

const C={
  classic:(mood='calm')=>fist({main:'#ffc53d',light:'#fff0b8',dark:'#ee8f24',cuff:'#2f7dff'},{face:m(mood)+(mood==='win'?blush('#ff7a5c'):'')}),
  ice:(mood='calm')=>fist({main:'#7fdcff',light:'#f0fcff',dark:'#3f9fe8'},{
    back:path('M70 24 L62 -14 L84 8 L96 -34 L112 6 L132 -16 L130 26Z','#c9f3ff')+line('M96 -20 V8 M70 0 l6 14 M124 0 l-4 14','#fff',4),
    cuff:path('M4 40 Q20 28 38 40 V126 l-8 14 l-7 -13 l-7 19 l-7 -19 l-5 8Z','#e9fbff')+line('M13 50 V108','#a9e6ff',7),
    face:m(mood),front:spark(146,30,9)+spark(60,112,7)}),
  golden:(mood='calm')=>fist({main:'#ffb400',light:'#fffbe0',dark:'#c26a00'},{
    pattern:path('M44 70 L96 6 H118 L44 100Z','#fff2a8',0,'opacity=".75"')+path('M44 118 L134 8 H142 L52 126Z','#fff2a8',0,'opacity=".6"'),
    cuff:rect(2,36,38,92,13,'#8a2be2')+rect(0,34,42,18,9,'#ffd84a')+rect(0,112,42,18,9,'#ffd84a')+path('M21 66 l12 16 l-12 16 l-12 -16Z','#4df0ff',5)+line('M17 80 l5 -7','#fff',4),
    face:m(mood),front:spark(148,8,15)+spark(52,14,11)+spark(166,132,10)}),
  robot:(mood='calm')=>{const on=mood==='punch'?'#ff5a5a':mood==='hurt'?'#ffc53d':'#4dffd2';
    const e=mood==='win'?line('M74 58 q7 -12 14 0 M99 58 q7 -12 14 0',on,6):mood==='hurt'?line('M75 48 l12 12 m0 -12 l-12 12 M100 48 l12 12 m0 -12 l-12 12',on,5):mood==='punch'?path('M73 46 L90 52 V60 H73Z M114 46 L97 52 V60 H114Z',on,0):rect(74,45,13,17,5,on,0)+rect(100,45,13,17,5,on,0);
    const mo=mood==='win'?'M82 70 q12 9 24 0':mood==='calm'?'M82 72 h23':'M80 73 l6 -5 l6 5 l6 -5 l6 5';
    return fist({main:'#b9c4d6',light:'#ffffff',dark:'#6f7d99'},{
      back:line('M96 16 V-14',INK,12)+line('M96 14 V-12','#8fa0bd',5)+circ(96,-22,11,on,6)+circ(93,-25,3,'#fff'),
      cuff:rect(2,36,38,92,6,'#5b6885')+[50,68,86,104].map(y=>line(`M6 ${y+4} H36`,INK,5)).join(''),
      finger:(x,y)=>circ(x-20,y+22,3,'#6f7d99'),
      face:rect(63,34,63,49,13,'#1d2340',5)+e+line(mo,on,4.5),
      front:[[66,25],[63,116]].map(([x,y])=>circ(x,y,4.5,'#e7edf7',3)).join('')})},
  flaming:(mood='calm')=>fist({main:'#ff6a2b',light:'#ffd27a',dark:'#c9213a'},{
    back:path('M50 70 Q28 40 48 14 Q52 26 60 26 Q52 -14 84 -42 Q82 -16 98 -10 Q104 -34 124 -38 Q116 -10 136 -2 Q142 -12 152 -14 Q146 10 158 30 L150 70Z','#ff3b30')
      +path('M62 60 Q50 36 60 26 Q70 26 72 14 Q70 -8 82 -18 Q86 0 100 4 Q112 -4 114 -16 Q118 4 132 10 Q142 14 142 40Z','#ffc53d',0),
    cuff:path('M2 48 Q2 36 14 36 H40 V128 H14 Q2 128 2 116Z','#3a1a4a')+path('M8 122 q-2 -26 10 -40 q0 12 8 14 q0 -16 10 -24 v50Z','#ffc53d',0),
    face:m(mood)}),
  // Bosses
  roy:(mood='calm')=>fist({main:'#a5dc5a',light:'#ecffc2',dark:'#5fa23a'},{
    back:'',cuff:cuffStripe('#ffffff','#ff5a5a'),
    face:pick(mood,face('big','worry','nervous'),face('mean','mean','grit'))+[[63,72],[69,77],[118,73],[124,68]].map(([x,y])=>circ(x,y,2.3,'#5fa23a')).join('')
      +path('M131 22 q9 13 0 18 q-9 -5 0 -18Z','#bfefff',3.5),
    front:path('M58 26 Q62 -22 104 -20 Q138 -18 140 20 Q98 8 58 26Z','#ff5a5a')+path('M122 6 Q160 -4 182 12 Q184 22 172 21 Q146 14 122 21Z','#d93a4a')+line('M100 -19 Q92 -4 96 13',INK,4)+circ(103,-21,6,'#ffe3e3',4)+mad(mood)}),
  tina:(mood='calm')=>fist({main:'#ff6fb5',light:'#ffd6ea',dark:'#c23a8c'},{
    cuff:path('M40 34 L4 28 L14 50 L-6 62 L12 80 L-6 100 L14 112 L4 134 L40 130Z','#7b3ff2')+circ(3,28,6,'#ffd84a',4)+circ(-7,62,6,'#ffd84a',4)+circ(-7,101,6,'#ffd84a',4)+circ(3,135,6,'#ffd84a',4)+rect(30,33,14,98,7,'#ffd84a',5),
    face:pick(mood,face('sly','sly','smirk',{lid:'#a43be0'}),face('mean','mean','teeth'))+line('M65 50 l-8 -5 M66 57 l-9 0 M122 50 l7 -5',INK,4),
    front:path('M60 24 Q36 6 30 -28 Q62 -30 84 6 Q90 -30 118 -48 Q124 -18 116 6 Q140 -22 170 -10 Q162 14 140 24 Q100 10 60 24Z','#7b3ff2')+path('M84 6 Q90 -30 118 -48 Q124 -18 116 6 L112 16 Q98 12 86 16Z','#2ed6c0')
      +circ(29,-30,8,'#ffd84a',5)+circ(119,-50,8,'#ffd84a',5)+circ(172,-11,8,'#ffd84a',5)+mad(mood)}),
  sam:(mood='calm')=>fist({main:'#2fd3c5',light:'#d2fff8',dark:'#11889b'},{
    back:line('M-24 60 H-2 M-28 84 H-4 M-20 108 H-2','#ffffff',7),
    pattern:path('M46 96 L96 86 L88 102 L160 96 V112 L78 120 L88 106 L46 112Z','#ffe14a',0),
    cuff:rect(2,36,38,92,13,'#ffe14a')+path('M26 48 L10 84 H20 L14 116 L34 76 H22 L30 48Z',INK,0),
    face:line('M52 52 H136',INK,20)+line('M54 52 H134','#ff5a3c',11)+rect(61,34,33,37,15,'#dff6ff',6)+rect(95,34,33,37,15,'#dff6ff',6)
      +(mood==='hurt'?line('M73 47 l14 14 m0 -14 l-14 14 M106 47 l14 14 m0 -14 l-14 14',INK,5):circ(81,54,mood==='mad'?4.5:6.5,'#1a1230')+circ(114,54,mood==='mad'?4.5:6.5,'#1a1230'))+line('M68 45 l8 -5 M102 45 l8 -5','#fff',5)+line('M63 30 L90 36 M126 30 L99 36',INK,7)+(mood==='hurt'?mouths.ouch:mood==='mad'?mouths.grit:path('M80 78 q17 4 32 -2 q-4 14 -17 14 t-15 -12Z','#fff',4)),
    front:path('M70 18 L52 -8 L84 2 L78 -26 L108 2 L118 -18 L128 16 Q98 8 70 18Z','#11889b')+mad(mood)}),
  bruno:(mood='calm')=>fist({main:'#ef4b4b',light:'#ffb3a3',dark:'#a8203f'},{
    cuff:[44,70,96].map(y=>path(`M4 ${y} l-22 12 l22 12Z`,'#eceaf6')).join('')+rect(2,34,40,96,10,'#3b2a5c')+rect(11,46,8,72,4,'#fff',0,'opacity=".3"'),
    face:pick(mood,face('mean','heavy','teeth'),face('mean','heavy','grit'))+line('M122 62 l8 14 M119 72 l12 -5',"#a8203f",4),
    front:`<g transform="rotate(-16 88 16)">`+rect(68,6,42,16,7,'#ffe7c9',5)+[80,89,98].map(x=>circ(x,14,1.8,'#d9a77c')).join('')+`</g>`+mad(mood)}),
  niko:(mood='calm')=>fist({main:'#4b4f86',light:'#a9b0ea',dark:'#272a55'},{
    back:path('M58 34 Q20 14 -20 26 Q-6 34 -12 44 Q24 34 56 48Z','#ff4458')+path('M58 40 Q24 44 -10 70 Q8 70 8 80 Q34 56 60 54Z','#d92a48'),
    cuff:rect(2,38,38,88,10,'#272a55')+line('M6 56 L36 68 M6 76 L36 88 M6 96 L36 108','#8f96d8',6)+rect(2,38,38,88,10,'none'),
    under:path('M54 42 H128 V70 Q92 80 54 70Z','#ffd9ae',5),
    face:mood==='hurt'?eyes('hurt',{y:57}):eyes('mean',{y:57,iris:mood==='mad'?'#d92a48':undefined})+line('M62 42 L92 52 M126 42 L98 52',INK,8),
    front:path('M53 22 Q92 10 140 18 L139 38 Q92 30 52 42Z','#ff4458')+rect(80,14,34,22,5,'#dfe5f2',5)+path(starPath(97,25,4,8,3),INK,0)+mad(mood)}),
  max:(mood='calm')=>fist({main:'#cfd9ea',light:'#ffffff',dark:'#8796b5'},{
    pattern:path('M40 60 L104 0 H132 L40 92Z','#fff',0,'opacity=".9"')+path('M40 112 L146 8 H156 L48 124Z','#fff',0,'opacity=".8"'),
    cuff:rect(0,32,42,100,16,'#ffb52e')+rect(10,46,22,72,10,'#aee6ff',5)+line('M15 74 l11 -14 M15 92 l11 -14','#fff',5),
    face:path('M60 42 H91 L88 62 Q76 70 64 60Z M97 42 H128 L124 60 Q112 70 100 62Z','#26204a',5)+line('M56 42 H132',INK,7)+line('M68 58 l10 -11 M105 58 l10 -11','#7fdcff',5)+(mood==='hurt'?mouths.ouch+line('M66 46 l8 8 l-4 5 l8 6','#fff',3):mood==='mad'?mouths.grit:mouths.smirk),
    front:path('M56 40 Q44 14 62 -4 Q74 -34 116 -34 Q158 -34 160 -8 Q160 10 142 12 Q148 0 134 0 Q122 14 96 16 Q70 18 66 40Z','#26204a')+line('M78 -4 Q92 -20 120 -20','#7a72c9',6)+line('M76 8 Q94 -2 116 -5','#7a72c9',4)+spark(150,46,12)+mad(mood)}),
  fay:(mood='calm')=>fist({main:'#a6c8ff',light:'#ffffff',dark:'#6386e6'},{
    back:path('M66 22 L58 -14 L80 4 L98 -46 L116 4 L138 -14 L132 22Z','#d9fbff')+line('M98 -30 V4 M68 0 l7 13 M130 0 l-7 13','#fff',4),
    cuff:path(`M40 34 Q30 22 20 32 Q4 28 4 44 Q-8 52 2 64 Q-10 76 2 86 Q-8 98 4 108 Q0 126 18 126 Q28 140 40 130Z`,'#ffffff')+line('M14 52 q6 4 10 0 M12 82 q6 4 10 0 M16 110 q6 4 10 0','#c5d8ff',5),
    face:pick(mood,face('sly','calm','smirk',{lid:'#6a5cf0',iris:'#2350c9'}),face('mean','mean','frown',{iris:'#2350c9'}))+line('M65 49 l-9 -5 M65 57 l-10 1 M122 49 l8 -5',INK,4)+blush('#ff9ed0'),
    front:path('M60 24 Q98 8 138 20 L137 30 Q98 20 60 34Z','#5ee0ff',5)+path('M98 4 l10 14 l-10 14 l-10 -14Z','#6a5cf0',5)+line('M94 17 l4 -6','#fff',3.5)
      +`<g stroke="#fff" stroke-width="4" stroke-linecap="round"><path d="M176 -14 v24 M166 -8 l20 12 M186 -8 l-20 12"/></g>`+(mood==='mad'?vein:'')}),
  champ:(mood='calm')=>fist({main:'#8a4df0',light:'#dcc6ff',dark:'#5320a8'},{
    cuff:rect(0,32,42,100,12,'#ffc52e')+circ(21,82,15,'#ff4458',5)+path(starPath(21,82,5,10,4.4),'#fff',0)+line('M8 46 H34 M8 118 H34','#fff3b0',6),
    face:(mood==='hurt'?face('hurt','worry','none'):face('mean',mood==='mad'?'heavy':'mean','none',{iris:mood==='mad'?'#d92a48':undefined}))+path('M95 74 Q84 66 72 74 Q64 80 58 74 Q60 90 76 89 Q88 88 95 81 Q102 88 114 89 Q130 90 132 74 Q126 80 118 74 Q106 66 95 74Z',INK,3),
    front:path('M60 24 L52 -28 L76 -8 L98 -40 L120 -8 L146 -28 L138 22 Q98 8 60 24Z','#ffc52e')+line('M66 4 Q98 -8 134 4','#fff3b0',5)
      +circ(52,-30,6,'#ff4458',4)+circ(98,-43,7,'#4df0ff',4)+circ(146,-30,6,'#ff4458',4)+circ(99,4,6,'#ff4458',4)+(mood==='mad'?vein.replace('150 -2','176 -14'):'')}),
  // Hazards: nobody in particular, so they stand out from every opponent
  spike:()=>fist({main:'#4a2a78',light:'#b98cff',dark:'#2a1550'},{
    cuff:rect(2,34,40,96,6,'#8d96ac')+[48,82,116].map(y=>circ(21,y,5,'#dfe5f2',4)).join(''),
    under:[[172,30],[182,60],[181,90],[169,119]].map(([x,y])=>path(`M${x-13} ${y-13} L${x+17} ${y} L${x-13} ${y+13} Z`,'#f2f4fb',5)).join(''),
    face:path('M64 44 L92 54 Q88 70 72 66 Q64 60 64 44Z M124 44 L98 54 Q102 70 116 66 Q124 60 124 44Z','#ff4fd8',5)+path('M74 80 l6 8 l6 -8 l6 8 l6 -8 l6 8 l6 -8','none',5),
    front:path('M66 22 L60 -12 L84 14Z M90 14 L98 -26 L110 14Z M116 14 L138 -12 L134 22Z','#f2f4fb',5)}),
  icy:()=>fist({main:'#6fd6ff',light:'#ffffff',dark:'#2f8fe0'},{
    pattern:path('M44 70 L100 4 H118 L44 96Z','#fff',0,'opacity=".55"'),
    cuff:rect(2,36,38,86,8,'#d9f6ff')+path('M2 116 l6 26 l8 -20 l7 28 l8 -28 l9 16 V112 H2Z','#d9f6ff')+line('M12 48 V100','#9adfff',7),
    face:face('mean','mean','frown',{iris:'#0b4fa8'}),
    front:path('M54 30 Q50 4 74 8 Q84 -8 104 2 Q124 -6 130 10 Q148 10 144 28 L136 24 L130 44 L122 24 L112 38 L104 22 L94 42 L86 22 L76 36 L68 22 L62 48Z','#eefbff',5)}),
  frozen:()=>`<rect x="-6" y="-8" width="200" height="158" rx="22" fill="#2f8fe0" opacity=".45"/>`
    +fist({main:'#8fdcff',light:'#ffffff',dark:'#4aa3ea',cuff:'#5a8dff'},{face:face('big','worry','nervous')})
    +path('M14 -8 H174 Q196 -8 196 14 V126 Q196 150 172 150 H16 Q-8 150 -8 126 V14 Q-8 -8 14 -8Z','#bff0ff',6,'fill-opacity=".34"')
    +line('M12 34 V14 Q12 10 18 10 H46 M162 134 H172 Q178 134 178 126 V108 M150 14 l16 16 M136 14 l30 30','#fff',7),
};

if(typeof module!=='undefined')module.exports={};

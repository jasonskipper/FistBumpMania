// Orbs, HUD pieces and icons, each in a 100x100 box. Uses the helpers in cast.js.
const heartD='M50 88 C14 62 6 44 10 28 C14 10 40 6 50 26 C60 6 86 10 90 28 C94 44 86 62 50 88Z';
const flameD='M50 6 Q56 26 74 40 Q92 58 82 76 Q74 94 50 94 Q24 94 17 74 Q12 54 30 36 Q32 50 40 50 Q42 26 50 6Z';
const I={
  heart:path(heartD,'#ff4458',7)+line('M24 34 q2 -12 13 -12','#ffc2c4',8),
  heart_empty:path(heartD,'#33207a',7),
  star:path(starPath(50,53,5,44,21),'#ffd83d',7)+line('M42 38 l5 -11','#fff6c9',7),
  bomb:line('M62 30 Q70 8 84 16',INK,13)+line('M62 30 Q70 8 84 16','#d9a77c',5)+circ(45,59,33,'#3a3560',7)+rect(50,22,22,15,4,'#6d68a0',6,'transform="rotate(28 61 30)"')+line('M26 52 q5 -13 17 -15','#a9a4e0',8)+path(starPath(86,16,6,14,6),'#ff8a2b',0)+path(starPath(86,16,6,7,3),'#fff3b0',0),
  giant:`<g transform="translate(14 28) scale(.42)">${C.classic('punch')}</g>`+path('M50 4 L70 24 H58 V34 H42 V24 H30Z','#5cf08a',6),
  focus:circ(50,50,40,'#fff',7)+circ(50,50,28,'#ff4458')+circ(50,50,17,'#fff')+circ(50,50,8,'#ff4458')+line('M50 2 V18 M50 82 V98 M2 50 H18 M82 50 H98',INK,8),
  magnet:path('M12 16 H36 V52 Q36 66 50 66 Q64 66 64 52 V16 H88 V52 Q88 92 50 92 Q12 92 12 52Z','#ff4458',7)+path('M12 16 H36 V34 H12Z M64 16 H88 V34 H64Z','#eef1fa',7)+line('M24 48 V56 Q26 74 40 79','#ffb0b0',6),
  shield:path('M50 6 Q68 18 90 18 Q94 68 50 94 Q6 68 10 18 Q32 18 50 6Z','#2f9dff',7)+path('M50 20 Q62 28 77 29 Q78 62 50 80Z','#1c6fd1',0)+path(starPath(50,48,5,17,7.5),'#fff',0),
  double:path('M26 14 H74 L94 40 L50 92 L6 40Z','#b05cff',7)+path('M26 14 L36 40 H64 L74 14 M36 40 L50 92 L64 40',"none",4)+line('M8 40 H92',INK,4)+path('M30 19 H48 L40 35 H20Z','#ecd2ff',0),
  coin:circ(50,50,42,'#ffc52e',7)+circ(50,50,30,'#ffdf6b')+path(starPath(50,51,5,20,9),'#d98a00',0)+line('M22 40 q5 -13 17 -17','#fff8d6',6),
  flame:path(flameD,'#ff5a2b',7)+path('M51 44 Q55 58 64 66 Q70 84 50 86 Q30 84 36 66 Q42 66 44 60 Q46 52 51 44Z','#ffd83d',0),
  snowflake:['M50 8 V92 M14 29 L86 71 M86 29 L14 71','M38 14 L50 26 L62 14 M38 86 L50 74 L62 86','M12 44 L28 38 L25 21 M88 56 L72 62 L75 79 M88 44 L72 38 L75 21 M12 56 L28 62 L25 79'].map((d,_,a)=>d).reduce((g,d)=>[g[0]+line(d,INK,17),g[1]+line(d,'#dff8ff',8)],['','']).join(''),
  sparkle:path(starPath(50,50,4,46,15),'#fff6c9',6),
  gear:`<g>`+[0,45,90,135].map(a=>rect(38,4,24,92,6,'#c3cce0',7,`transform="rotate(${a} 50 50)"`)).join('')+circ(50,50,32,'#c3cce0',7)+[0,45,90,135].map(a=>`<rect x="41" y="7" width="18" height="86" rx="4" fill="#c3cce0" transform="rotate(${a} 50 50)"/>`).join('')+circ(50,50,13,'#4b3a9e',7)+`</g>`,
  lock:line('M30 46 V32 Q30 12 50 12 Q70 12 70 32 V46',INK,19)+line('M30 46 V32 Q30 12 50 12 Q70 12 70 32 V46','#c3cce0',8)+rect(16,42,68,50,11,'#ffc52e',7)+circ(50,62,7,INK)+line('M50 64 V76',INK,7),
  palette:path('M50 8 Q94 8 94 48 Q94 68 74 66 Q58 64 60 78 Q62 92 48 92 Q6 90 6 50 Q6 8 50 8Z','#ffe2b8',7)+circ(32,34,8,'#ff4458')+circ(56,26,8,'#ffc52e')+circ(76,42,8,'#2fd3c5')+circ(25,58,8,'#2f7dff'),
  mode_endless:line('M50 50 Q30 20 18 34 Q4 50 18 66 Q30 80 50 50 Q70 20 82 34 Q96 50 82 66 Q70 80 50 50Z',INK,25)+line('M50 50 Q30 20 18 34 Q4 50 18 66 Q30 80 50 50 Q70 20 82 34 Q96 50 82 66 Q70 80 50 50Z','#2fd3c5',12),
  mode_boss:path('M12 78 L6 26 L30 46 L50 12 L70 46 L94 26 L88 78 Q50 90 12 78Z','#ffc52e',7)+line('M20 66 Q50 76 80 66','#fff3b0',6)+circ(50,54,6,'#ff4458',4)+circ(6,24,5,'#ff4458',4)+circ(94,24,5,'#ff4458',4)+circ(50,10,5,'#4df0ff',4),
  mode_duel:`<clipPath id="half"><path d="M60 0 H100 V100 H40Z"/></clipPath>`+circ(50,50,42,'#2f7dff',7)+`<circle cx="50" cy="50" r="38.5" fill="#ff4458" clip-path="url(#half)"/>`+path('M58 10 L26 56 H46 L40 92 L76 42 H54Z','#ffd83d',7),
  mode_daily:rect(10,18,80,74,12,'#fff',7)+path('M10 44 V30 Q10 18 22 18 H78 Q90 18 90 30 V44Z','#ff4458',7)+line('M30 8 V26 M70 8 V26',INK,10)+path(starPath(50,68,5,18,8),'#ffc52e',5),
  glow:`<radialGradient id="g"><stop offset=".35" stop-color="#ff2a2a"/><stop offset=".62" stop-color="#ff3b2a" stop-opacity=".7"/><stop offset="1" stop-color="#ff5a2a" stop-opacity="0"/></radialGradient><circle cx="50" cy="50" r="50" fill="url(#g)"/>`,
  boom:path(starPath(50,50,11,46,27,.2),'#fff',4)+path(starPath(50,50,11,36,21,.2),'#ffd83d',0)+path(starPath(50,50,11,22,12,.35),'#ff9a2b',0),
};
function rays(w,h,a,b,cx=w/2,cy=h/2,n=12){let g=`<rect width="${w}" height="${h}" fill="${a}"/>`;const R=w+h;for(let i=0;i<n;i++){const t=2*Math.PI*i/n+.13,u=t+Math.PI/n;g+=`<path d="M${cx} ${cy} L${cx+R*Math.cos(t)} ${cy+R*Math.sin(t)} L${cx+R*Math.cos(u)} ${cy+R*Math.sin(u)}Z" fill="${b}"/>`}return g}
const icon=()=>rays(1024,1024,'#5b3fd6','#7a5cf5',560,512,12)+`<path d="${starPath(700,500,11,560,330,.2)}" fill="#fff" stroke="${INK}" stroke-width="26" stroke-linejoin="round"/><path d="${starPath(700,500,11,440,250,.2)}" fill="#ffd83d"/><g transform="translate(70 92) scale(4.75) rotate(-6 90 80)">${C.classic('punch')}</g>`;
const launch=()=>`<path d="${starPath(200,200,11,190,116,.2)}" fill="#fff" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/><path d="${starPath(200,200,11,150,90,.2)}" fill="#ffd83d"/><g transform="translate(72 108) scale(1.28)">${C.classic('win')}</g>`;

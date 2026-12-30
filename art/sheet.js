const {chromium}=require('playwright'),fs=require('fs');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:1240,height:1560},deviceScaleFactor:2});
await p.setContent('<body style="margin:0;font-family:Inter"><div id=r></div></body>');
await p.addScriptTag({content:fs.readFileSync(__dirname+'/cast.js','utf8')+`
const cell=(n,sub,svg,w,flip,top=-64)=>'<div style="width:'+w+'px;text-align:center"><svg width="'+w+'" height="'+(w*(158-top)/240)+'" viewBox="-40 '+top+' 240 '+(158-top)+'">'+(flip?'<g transform="translate(160 0) scale(-1 1)">'+svg+'</g>':svg)+'</svg><div style="font-weight:900;font-size:21px;color:#fff;margin-top:2px">'+n+'</div><div style="font-size:14.5px;font-weight:600;color:#d9d0ff;margin-top:3px">'+sub+'</div></div>';
const head=t=>'<div style="font-weight:900;font-style:italic;font-size:32px;color:#ffd83d;margin:30px 0 8px 34px;-webkit-text-stroke:7px #2a1440;paint-order:stroke">'+t+'</div>';
const row=c=>'<div style="display:flex;justify-content:center;gap:14px">'+c.join('')+'</div>';
r.style.cssText='background:#5b3fd6;padding:1px 0 34px';
r.innerHTML=head('YOU')+row([['Ready','calm'],['Punching','punch'],['Winning','win'],['Ouch','hurt']].map(([n,k])=>cell(n,'',C.classic(k),225,false,-2)))
+head('SKINS')+row([['Classic','Free','classic'],['Ice','30 coins','ice'],['Golden','75 coins','golden'],['Robot','125 coins','robot'],['Flaming','200 coins','flaming']].map(([n,s,k])=>cell(n,s,C[k](),215)))
+head('BOSSES')+row([['1. Rookie Roy','First day on the job','roy'],['2. Tricky Tina','Fakes you out','tina'],['3. Speedy Sam','Punches twice','sam'],['4. Big Bruno','Stomps the ground','bruno']].map(([n,s,k])=>cell(n,s,C[k](),270,true)))
+'<div style="height:16px"></div>'+row([['5. Ninja Niko','Fades away','niko'],['6. Mirror Max','Copies you backwards','max'],['7. Frosty Fay','Freezes you','fay'],['8. The Champ','Knows every move','champ']].map(([n,s,k])=>cell(n,s,C[k](),270,true)))+head('AT REAL GAME SIZE')+'<div style="display:flex;justify-content:center;gap:6px">'+['classic','ice','golden','robot','flaming','roy','tina','sam','bruno','niko','max','fay','champ'].map((k,i)=>'<svg width="88" height="82" viewBox="-40 -64 240 222">'+(i>4?'<g transform="translate(160 0) scale(-1 1)">'+C[k]()+'</g>':C[k]())+'</svg>').join('')+'</div>';`});
await (await p.$('#r')).screenshot({path:__dirname+'/cast.png'});await b.close()})();

// Schaltet HDR aus (macOS 27 startet manchmal mit HDR10, dann sind die Farben grell; Tahoe nutzt SDR) und den Hauptmonitor von 10 auf 8 Bit:
// gleiche Aufloesung, gleiche Hz, nur fuer diese Sitzung. Argument "signal-hdr": das Bild ist HDR, auch wenn der HDR-Schalter "aus" meldet.
// Argument "pruefe": meldet nur, ob das Bild gerade HDR ist. ioreg "startup-timing" taugt dafuer nicht, es zeigt nur den Stand beim Start.
// Mit dem Argument "probe" wird alles vorbereitet und dann verworfen.
ObjC.import('CoreGraphics'); ObjC.import('Foundation');
ObjC.bindFunction('CGSMainDisplayID',['unsigned int',[]]);
ObjC.bindFunction('CGSGetNumberOfDisplayModes',['int',['unsigned int','void *']]);
ObjC.bindFunction('CGSGetCurrentDisplayMode',['int',['unsigned int','void *']]);
ObjC.bindFunction('CGSGetDisplayModeDescriptionOfLength',['int',['unsigned int','int','void *','int']]);
ObjC.bindFunction('CGBeginDisplayConfiguration',['int',['void *']]);
ObjC.bindFunction('CGSConfigureDisplayMode',['int',['unsigned long','unsigned int','int']]);
ObjC.bindFunction('CGCompleteDisplayConfiguration',['int',['unsigned long','unsigned int']]);
ObjC.bindFunction('CGCancelDisplayConfiguration',['int',['unsigned long']]);
ObjC.bindFunction('SLSDisplaySupportsHDRMode',['bool',['unsigned int']]);
ObjC.bindFunction('SLSDisplayIsHDRModeEnabled',['bool',['unsigned int']]);
ObjC.bindFunction('SLSDisplaySetHDRModeEnabled',['int',['unsigned int','bool']]);
const A='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
function u(d,o,n){const h=d.subdataWithRange($.NSMakeRange(o,n)).base64EncodedStringWithOptions(0).js,b=[];for(let i=0;i<h.length;i+=4){const c=[0,1,2,3].map(j=>A.indexOf(h[i+j]));b.push((c[0]<<2|c[1]>>4)&255);if(c[2]>=0)b.push((c[1]<<4|c[2]>>2)&255);if(c[3]>=0)b.push((c[2]<<6|c[3])&255)}let v=0;for(let i=n-1;i>=0;i--)v=v*256+b[i];return v}
function buf(n){return $.NSMutableData.dataWithLength(n)}
function info(D,i){const m=buf(212);if($.CGSGetDisplayModeDescriptionOfLength(D,i,m.mutableBytes,212)!=0)return null;return {i:i,w:u(m,8,4),h:u(m,12,4),t:u(m,16,4),hz:u(m,190,2),dens:u(m,208,4)}}
function akt(D){const q=buf(8);return $.CGSGetCurrentDisplayMode(D,q.mutableBytes)==0?info(D,u(q,0,4)):null}
function txt(m){return m?'Modus '+m.i+' '+m.w+'x'+m.h+' '+m.hz+' Hz '+(m.t==8?'10 Bit':m.t==4?'8 Bit':'Tiefe '+m.t):'unbekannt'}
function hdrAus(f,D,signal,probe,warte){ // f: die drei Funktionen, zum Pruefen austauschbar
  if(!f.kann(D))return 'HDR nicht vorhanden';
  const an=f.an(D);if(!an&&!signal)return 'HDR aus';
  if(probe)return 'HDR an, PROBE';
  if(!an){f.setze(D,true);warte(3)} // Signal ist HDR, macOS haelt es fuer aus: einmal an und wieder aus
  f.setze(D,false);warte(3);return f.an(D)?'HDR bleibt an':'HDR ausgeschaltet'
}
function pruefe(){ // HDR: der Bildschirm kann heller als Weiss (EDR ueber 1). Jede Messung braucht einen neuen Prozess.
  ObjC.import('AppKit');const D=$.CGSMainDisplayID(),l=$.NSScreen.screens;
  for(let i=0;i<l.count;i++){
    const s=l.objectAtIndex(i);if(s.deviceDescription.objectForKey('NSScreenNumber').js!=D)continue;
    const e=s.maximumPotentialExtendedDynamicRangeColorComponentValue;if(!(e>=1))break;
    return (e>1.01?'HDR':'SDR')+' (EDR '+e.toFixed(2)+', Profil '+s.colorSpace.localizedName.js+')'
  }
  return 'unbekannt'
}
function run(argv){
  if(argv.indexOf('pruefe')>=0){try{return pruefe()}catch(e){return 'unbekannt ('+e+')'}}
  const probe=argv.indexOf('probe')>=0,D=$.CGSMainDisplayID(),p=buf(8);let h;
  try{h=hdrAus({kann:d=>!!$.SLSDisplaySupportsHDRMode(d),an:d=>!!$.SLSDisplayIsHDRModeEnabled(d),setze:(d,w)=>$.SLSDisplaySetHDRModeEnabled(d,w)},D,argv.indexOf('signal-hdr')>=0,probe,delay)}catch(e){h='HDR unbekannt ('+e+')'}
  return h+'; '+bit8(D,p,probe)
}
function bit8(D,p,probe){
  const c=akt(D);
  if(!c||c.w==0)return 'FEHLER: kein aktueller Modus lesbar';
  $.CGSGetNumberOfDisplayModes(D,p.mutableBytes);const n=u(p,0,4),out=['Monitor 0x'+D.toString(16)+', '+n+' Modi, jetzt '+txt(c)];
  if(c.t!=8)return out.concat('nichts zu tun, laeuft nicht mit 10 Bit').join('; ');
  let z=null;for(let i=0;i<n&&!z;i++){const m=info(D,i);if(m&&m.t==4&&m.w==c.w&&m.h==c.h&&m.hz==c.hz&&m.dens==c.dens)z=m}
  if(!z)return out.concat('FEHLER: kein passender 8-Bit-Modus').join('; ');
  out.push('Ziel '+txt(z));
  const k=buf(8);let e=$.CGBeginDisplayConfiguration(k.mutableBytes);if(e!=0)return out.concat('FEHLER Begin '+e).join('; ');
  const cfg=u(k,0,8);e=$.CGSConfigureDisplayMode(cfg,D,z.i);
  if(e!=0||probe){$.CGCancelDisplayConfiguration(cfg);return out.concat((probe?'PROBE verworfen, Rueckgabe ':'FEHLER Configure ')+e).join('; ')}
  e=$.CGCompleteDisplayConfiguration(cfg,1);delay(1);
  return out.concat('Umschalten Rueckgabe '+e,'danach '+txt(akt(D))).join('; ')
}

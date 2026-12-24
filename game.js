(() => {
  'use strict';

  const $ = selector => document.querySelector(selector);
  const icon = name => '<svg aria-hidden="true"><use href="#i-' + name + '"/></svg>';
  const radio = window.GreyfordRadio;
  const ballistics = window.GreyfordBallistics;
  const {shells:shellTypes, missions, sites} = window.GreyfordMissions;
  const convoyRules = window.GreyfordConvoy;
  const weatherRules = window.GreyfordWeather;
  const SHELLS = 6;
  // Engkol tangan: laju derajat per detik, dari awal putaran sampai putaran penuh.
  const crankRate = {az:{min:1.2, max:14}, el:{min:.6, max:6}};
  const dialStep = {az:30, el:10}; // derajat per satu putaran roda tangan.
  const HIDE = [0,-40,0], CHAMBER = -1.45, BLOCK = -.62;
  const sound = new window.TurretAudio();
  const dialog = $('#dialog');
  const clockText = ms => Math.floor(ms/60000).toString().padStart(2,'0') + ':' + (Math.floor(ms/1000)%60).toString().padStart(2,'0');
  let prefs = {volume:.72, muted:false, reducedMotion:matchMedia('(prefers-reduced-motion: reduce)').matches};
  try {
    const saved = JSON.parse(localStorage.getItem('immovable.settings') || '{}');
    if (typeof saved.muted === 'boolean') prefs.muted = saved.muted;
    if (typeof saved.reducedMotion === 'boolean') prefs.reducedMotion = saved.reducedMotion;
    if (Number.isFinite(saved.volume)) prefs.volume = Math.max(0,Math.min(1,saved.volume));
  } catch {}

  const pick = list => list[Math.floor(Math.random()*list.length)];
  let selected = missions[0];
  // Misi bertahap: data dasar ditimpa entri stages yang sedang berjalan.
  const stageDef = (base,i) => base.stages ? {...base, ...base.stages[i], stage:i, stageCount:base.stages.length} : base;
  // Satu malam: semua misi berurutan, satu persediaan peluru, jam berjalan sampai fajar.
  const NIGHT = {stock:40, start:22*60, length:420, scale:6};
  let night = null;
  const newNight = () => ({stock:NIGHT.stock, clock:0, toll:{civil:0, enemy:0, sites:[], godam:0}, results:[], dawn:false});
  const newMission = () => {
    const az = Math.round(150 + Math.random()*120);
    const wind = ballistics.randomWind();
    return {
      base:selected, def:stageDef(selected,0), outcome:null, failed:null, heat:0, crewPaid:{}, stageDone:[],
      phase:'call', view:'seat', wind, weather:weatherRules.create(wind),
      plot:{bearing:40, range:2000}, note:null,
      // tray: peluru di baki; shell dan charge: yang sudah di kamar; closed: blok sungsang.
      load:{tray:null, shell:null, charge:0, closed:false},
      cmd:{az, el:15}, act:{az, el:15}, shells:night ? night.stock : selected.shells ?? SHELLS, stock0:night ? night.stock : selected.shells ?? SHELLS, banked:false, shots:[],
      log:[], elapsed:0, pending:null, radioUnread:false, photos:2,
      // Harga peluru ledak: korban warga, awak musuh yang tewas, dan tempat yang kena.
      toll:{civil:0, enemy:0, sites:[]},
      // Kerusakan turret tua: yang sedang aktif, pukulan perbaikan, dan kapan yang berikutnya muncul.
      fault:{active:null, hits:0, next:Infinity, count:0, last:null}, rams:0,
      // Kawal konvoi: keadaan konvoi, peluru yang masih di udara, dan teks kalah khusus.
      convoy:selected.escort ? convoyRules.create(selected) : null, flights:[], startedAt:0, lastPost:-1e9, lossText:null
    };
  };
  let mission = newMission();
  let playing = false;
  let paused = false;
  let modal = '';
  let scene;
  let lastTime = performance.now();
  let frame = 0;
  let lastSecond = -1;
  let look = {x:0,y:0};
  let drag = null;
  let logFocus = null;
  let measuring = null;
  let turning = null;
  let driving = false;
  let driveLevel = 0;
  let loaderAnim = null;
  let lever = {mode:'idle',value:0,time:0,from:0,pointer:null};
  let ignoreLeverClick = -Infinity;

  function syncPreferences(save = true) {
    sound.setVolume(prefs.volume);
    sound.setMuted(prefs.muted);
    scene?.setReducedMotion?.(prefs.reducedMotion);
    const btn = $('#sound-button');
    btn.innerHTML = icon(prefs.muted ? 'mute' : 'sound');
    btn.setAttribute('aria-label', prefs.muted ? 'Aktifkan audio' : 'Matikan audio');
    btn.title = btn.getAttribute('aria-label');
    if (save) {
      try { localStorage.setItem('immovable.settings', JSON.stringify(prefs)); } catch {}
    }
  }

  function post(keys, label) {
    const message = {keys, text:radio.text(keys), label, time:mission.elapsed};
    mission.log.push(message);
    mission.lastPost = mission.elapsed;
    mission.radioUnread = mission.view !== 'radio';
    sound.effect('ring');
    sound.speak(keys);
    showCaption('Pos Greyford', label, message.text);
    if (modal === 'log') fillLog();
  }

  function showCaption(source, kind, text) {
    $('#caption-source').textContent = source;
    $('#caption-kind').textContent = kind;
    $('#caption-text').textContent = text;
    // Pesan baru selalu membuka lagi kartu yang sudah ditutup pemain.
    $('#radio-caption').hidden = false;
  }

  function pauseWorld(value) {
    if (paused === value) return;
    if (value && playing) tickClock(performance.now());
    paused = value;
    lastTime = performance.now();
    scene?.setPaused(value || !playing);
    sound.setPaused(value || !playing);
    if (value) { sound.motor(false,false); driving = false; driveLevel = 0; $('#space').classList.remove('rumble'); }
    if (value) cancelAnimationFrame(frame);
    else schedule();
  }

  function schedule() {
    cancelAnimationFrame(frame);
    if (!playing || paused) return;
    frame = requestAnimationFrame(now => { tickClock(now); schedule(); });
  }

  const over = () => ['won','lost'].includes(mission.phase);

  function tickClock(now) {
    if (!playing || paused) return;
    const dt = Math.max(0,now-lastTime);
    lastTime = now;
    if (!over()) mission.elapsed += dt;
    advanceLever(dt);
    advanceLoader(dt);
    driveTurret(Math.min(dt,100));
    const pending = mission.pending;
    if (pending) {
      const age = mission.elapsed - pending.at;
      if (!pending.interim && age >= 4600) {
        pending.interim = true;
        post([pick(['interim1','interim2','interim3'])],'Laporan sementara');
        refresh();
      }
      if (age >= pending.delay) resolve(pending.shot);
    }
    if (mission.convoy && !over() && mission.phase !== 'call') escortTick(Math.min(dt,5000));
    if (!over() && mission.phase !== 'call') weatherTick(Math.min(dt,5000));
    if (!over() && mission.phase !== 'call') faultTick();
    if (night && !over() && dawnLeft() <= 0) dawn();
    mission.heat = Math.max(0,mission.heat-Math.min(dt,250)/28000);
    if (mission.base.limit && !over() && mission.phase !== 'call' && mission.elapsed-mission.startedAt >= mission.base.limit) timeUp();
    // Pesan yang masuk di luar alur biasa (cuaca, konvoi) harus tampil di stasiun radio.
    if (mission.log.length !== shownLog) { shownLog = mission.log.length; if (mission.view === 'radio' && !over()) refresh(); }
    const second = Math.floor(mission.elapsed/1000);
    if (second !== lastSecond) {
      lastSecond = second;
      const limit = mission.base.limit && mission.phase !== 'call' && !over() ? ' · SISA WAKTU ' + clockText(Math.max(0,mission.base.limit-(mission.elapsed-mission.startedAt))) : '';
      $('#footer-right').textContent = (mission.convoy ? 'KABUT TERANGKAT  ' + clockText(fogLeft()) : (night ? 'PUKUL ' + nightClock() + ' · FAJAR 05.00' : 'WAKTU MISI  ' + clockText(mission.elapsed))) + limit;
      const heat = $('#heat-read'); if (heat) heat.textContent = heatText();
    }
  }

  /* ---- Kawal konvoi: konvoi bergerak sendiri; peluru mendarat tanpa mengunci operator. ---- */
  const escortLines = {lit:'cvLit', dark:'cvDark', zone:'cvZone', hit:'cvHit', smoke:'cvSmoke', gunDown:'cvGunDown', own:'cvOwn', boom:'cvBoom', half:'cvHalf', ahead:'cvAhead'};
  const urgent = ['zone','hit','own','gunDown'];
  let convoyDraw = 0;
  let weatherDraw = 0;
  let shownLog = 0;

  /* ---- Satu malam: jam, fajar, dan pembukuan antarmisi. ---- */
  const nightMs = () => night.clock + (mission.banked ? 0 : mission.elapsed);
  const dawnLeft = () => NIGHT.length*60000/NIGHT.scale - nightMs();
  const nightClock = () => {
    const minutes = Math.floor(NIGHT.start + Math.min(NIGHT.length, nightMs()/1000*NIGHT.scale/60)) % 1440;
    return String(Math.floor(minutes/60)).padStart(2,'0')+'.'+String(minutes%60).padStart(2,'0');
  };
  const nextCall = () => night && !night.dawn && night.stock > 0 ? missions[missions.indexOf(mission.base)+1] : null;

  // Laras yang baru menembak menyebarkan peluru; panasnya turun pelan selama menunggu.
  const heatSpread = () => 1+.4*Math.max(0,mission.heat-1.4);
  const heatText = () => (mission.heat<.6 ? 'dingin' : mission.heat<1.4 ? 'hangat' : mission.heat<2.4 ? 'panas' : 'membara')+' · sebaran ±'+Math.round(28*heatSpread())+' m';

  function timeUp() {
    mission.flights = [];
    mission.pending = null;
    mission.phase = 'lost';
    mission.lossText = {title:'Waktu habis', story:mission.base.timeUp};
    post([mission.base.timeUpKey ?? 'timeUp'],'Laporan akhir');
    refresh();
  }

  function dawn() {
    mission.flights = [];
    mission.pending = null;
    mission.phase = 'lost';
    mission.lossText = {title:'Fajar', story:'Kabut terangkat sebelum tugas ini selesai. Turret terlihat dari bukit timur dan harus diam.'};
    showCaption('Pos Greyford','Fajar','Turret, fajar. Kabut terangkat. Hentikan tembakan.');
    refresh();
  }

  // Pindahkan hasil misi ke catatan malam, sekali saja per misi.
  function bank() {
    if (!night || mission.banked || !over()) return;
    night.clock += mission.elapsed;
    mission.banked = true;
    night.stock = mission.shells;
    night.dawn = dawnLeft() <= 0;
    night.toll.civil += mission.toll.civil;
    night.toll.enemy += mission.toll.enemy;
    night.toll.godam += mission.shots.filter(s=>shellTypes[s.shell].lethal).length;
    mission.toll.sites.forEach(name => { if (!night.toll.sites.includes(name)) night.toll.sites.push(name); });
    night.results.push({def:mission.base, won:mission.phase==='won', used:mission.shots.length, trucks:mission.convoy ? (mission.phase==='won' ? mission.convoy.trucks : 0) : null});
  }

  /* ---- Turret tua yang rewel: satu kerusakan pada satu waktu, diperbaiki dengan tangan di stasiunnya. ---- */
  const faultDefs = {
    jam:{station:'panel', where:'panel bidik (2)', title:'Engkol azimut macet', text:'Gigi traverse macet. Engkol azimut tidak mau berputar. Ketuk rumah giginya di panel bidik.',
      steps:['Ketuk rumah gigi azimut','Ketuk lagi','Ketuk sekali lagi'], done:'Gigi traverse lepas. Engkol azimut berputar lagi.'},
    breech:{station:'loader', where:'stasiun pemuat (4)', title:'Sungsang nyangkut', text:'Blok sungsang nyangkut di relnya. Pukul tuasnya di stasiun pemuat.',
      steps:['Pukul tuas sungsang','Pukul sekali lagi'], done:'Blok sungsang bebas lagi.'},
    lamp:{station:'radio', where:'stasiun radio (1)', title:'Lampu padam', text:'Sekering lampu putus. Ruang turret gelap. Ganti sekeringnya di kotak bawah radio.',
      steps:['Cabut sekering putus','Pasang sekering cadangan'], done:'Lampu menyala lagi.'}
  };
  const MAX_FAULTS = 3;

  function faultTick() {
    const fault = mission.fault;
    if (fault.active || fault.count >= MAX_FAULTS || mission.elapsed < fault.next) return;
    fault.active = pick(Object.keys(faultDefs).filter(name=>name!==fault.last));
    fault.last = fault.active;
    fault.hits = 0;
    fault.count++;
    sound.effect(fault.active==='lamp' ? 'click' : 'clunk');
    showCaption('Operator turret','Kerusakan',faultDefs[fault.active].text);
    refresh();
  }

  function fix() {
    const fault = mission.fault, def = faultDefs[fault.active];
    if (!def || paused || mission.view !== def.station) return;
    fault.hits++;
    sound.effect(fault.active==='lamp' ? 'latch' : 'clunk');
    if (fault.hits >= def.steps.length) {
      fault.active = null;
      fault.next = mission.elapsed+70000+Math.random()*60000;
      sound.effect('settle');
      showCaption('Operator turret','Perbaikan',def.done);
    }
    refresh();
    $('#station-pane [data-action="fix"]')?.focus({preventScroll:true});
  }

  const fixButton = station => {
    const fault = mission.fault, def = faultDefs[fault.active];
    return def && def.station===station && !over() ? action('fix',def.steps[fault.hits]+' ('+fault.hits+'/'+def.steps.length+')','mini-button wide fault-fix') : '';
  };

  /* ---- Cuaca: kabut hanyut di peta dan angin bisa berubah. ---- */
  const fogNames = ['Tipis','Tebal','Pekat'];
  const fogEffects = ['pengamat lebih tenang, cahaya Lentera penuh','keadaan biasa','pengamat makin tegang, foto tidak bisa diambil, cahaya Lentera menyempit'];
  const lightScale = [1,.85,.65];
  const fogAt = () => weatherRules.density(mission.weather, mission.convoy ? convoyRules.pointAt(mission.def,mission.convoy.s) : mission.def.target);
  const weatherText = () => '<b>KARTU CUACA</b>Angin dari '+mission.wind.from+', '+mission.wind.strength+'. Peluru terdorong ke '+mission.wind.to+' ±'+mission.wind.drift+' m pada jarak 4 km. Bidik ke arah datangnya angin; angin bisa berubah.'+
    (mission.phase==='call' ? '' : '<br>Kabut di '+(mission.convoy?'konvoi':'sasaran')+': <em>'+fogNames[fogAt()]+'</em> · '+fogEffects[fogAt()]+'.');
  // Satu filter kabur untuk seluruh gumpalan tebal, bukan satu per gumpalan.
  const fogLayer = () => {
    const circle = b => '<circle class="fog-'+b.kind+'" cx="'+b.x.toFixed(1)+'" cy="'+b.y.toFixed(1)+'" r="'+b.r.toFixed(1)+'"/>';
    const blobs = mission.weather.blobs;
    return '<g filter="url(#fog-blur)">'+blobs.filter(b=>b.kind==='dense').map(circle).join('')+'</g>'+blobs.filter(b=>b.kind!=='dense').map(circle).join('');
  };

  function weatherTick(dt) {
    const sky = mission.weather;
    if (weatherRules.step(sky,dt/1000,mission.elapsed,ballistics.randomWind).includes('shift')) { mission.wind = sky.wind; sky.announce = true; }
    // Laporan cuaca menunggu radio sepi supaya tidak memotong laporan tembakan.
    const quiet = mission.elapsed-mission.lastPost > 6000 && !mission.pending;
    const fog = fogAt();
    if (sky.announce && quiet) {
      sky.announce = false;
      post(['windShift','wind'+{utara:'N',selatan:'S',timur:'E',barat:'W'}[sky.wind.from],sky.wind.strength==='sedang'?'windStrong':'windWeak'],'Laporan cuaca');
    } else if (fog !== (sky.told ?? 1)) {
      if (fog === 1) sky.told = 1;
      else if (quiet) { sky.told = fog; post([fog===2?'fogDense':'fogClear'],'Laporan cuaca'); }
    }
    // Kartu pengamat dan tombol foto di stasiun radio bergantung pada kabut.
    if (fog !== sky.shown) { sky.shown = fog; if (mission.view === 'radio') refresh(); }
    weatherDraw += dt;
    if (weatherDraw < 500) return;
    weatherDraw = 0;
    const layer = $('#fog-layer');
    if (layer) layer.innerHTML = fogLayer();
    document.querySelectorAll('.weather-card').forEach(card => { card.innerHTML = weatherText(); });
  }

  const fogLeft = () => Math.max(0, mission.def.deadline - (mission.phase==='call' ? 0 : mission.elapsed-mission.startedAt));
  const roadLeft = () => convoyRules.length(mission.def) - mission.convoy.s;

  function endEscort(key,title,story) {
    const {convoy, def} = mission;
    mission.flights = [];
    if (title) { mission.phase = 'lost'; mission.lossText = {title, story}; }
    else {
      mission.phase = 'won';
      mission.outcome = {done:'Konvoi tiba di pos medis', win:convoy.trucks===def.trucks ? 'Keempat truk medis tiba di pos medis tanpa kehilangan satu pun.' : convoy.trucks+' dari '+def.trucks+' truk medis tiba di pos medis.'};
    }
    post([key],'Laporan akhir');
    refresh();
  }

  function escortEvents(events,shot,wanted) {
    for (const event of events) {
      if (over()) return;
      if (event==='arrive') return endEscort(mission.convoy.trucks===mission.def.trucks ? 'cvWin' : 'cvWinSome');
      if (event==='lost') return endEscort('cvLost','Konvoi habis','Truk terakhir terbakar di jalan terbuka dekat gudang. Tidak ada yang sampai ke pos medis.');
      if (event==='ownLost') return endEscort('cvLost','Konvoi habis','Peluru ledak dari turret sendiri menghabisi konvoi.');
      if (event==='far') {
        // Arah meleset dihitung terhadap titik jalan di depan konvoi, dilihat dari turret.
        const miss = ballistics.offset(shot.impact,wanted), keys = ['cvFar'];
        for (const [value,negative,positive] of [[miss.along,'short','long'],[miss.cross,'left','right']]) {
          if (Math.abs(value) >= 60) keys.push(radio.fragment(value<0?negative:positive,Math.abs(value)*(1-nerveSpread[nerve()]+Math.random()*2*nerveSpread[nerve()])));
        }
        post(keys,'Laporan konvoi');
        continue;
      }
      if (!urgent.includes(event) && mission.elapsed-mission.lastPost < 5000) continue;
      post([escortLines[event]],urgent.includes(event)?'Darurat':'Laporan konvoi');
    }
  }

  function escortTick(dt) {
    const {convoy, def} = mission;
    const landed = mission.flights.filter(f=>mission.elapsed>=f.at);
    mission.flights = mission.flights.filter(f=>mission.elapsed<f.at);
    for (const {shot} of landed) {
      const spot = ballistics.toMap(shot.impact);
      const result = convoyRules.land(convoy,def,shot.shell,spot,mission.elapsed,lightScale[weatherRules.density(mission.weather,spot)]);
      shot.report = result.report;
      const grief = tally(shot);
      if (grief.keys.length) { shot.report += grief.note; post(grief.keys,'Darurat'); result.events = result.events.filter(e=>e!=='boom'); }
      escortEvents(result.events,shot,result.wanted);
    }
    // Bingkai yang lambat dipecah supaya konvoi tidak tertinggal dari jam misi.
    for (let rest=dt; rest>0 && !over(); rest-=250) escortEvents(convoyRules.step(convoy,def,Math.min(rest,250)/1000,mission.elapsed));
    if (!over()) {
      const left = fogLeft();
      if (left<=0) endEscort('cvLate','Kabut terangkat','Kabut terangkat sebelum konvoi sampai. Seluruh jalan terlihat dari bukit timur.');
      else if (!mission.shells && !mission.flights.length && !convoy.effects.some(e=>e.kind==='light') && roadLeft()/def.speed.dark*1000 > left)
        endEscort('out','Peluru habis','Persediaan peluru habis saat konvoi masih merayap di dalam gelap.');
    }
    if (over()) return;
    // Seretan benang di peta tidak boleh terputus oleh gambar ulang, jadi peta hanya diperbarui lapisannya.
    if (landed.length && mission.view!=='map') refresh();
    convoyDraw += dt;
    if (convoyDraw>=250 || landed.length) { convoyDraw = 0; drawConvoy(); }
  }

  const convoyStatus = () => {
    const {convoy, def} = mission;
    const state = mission.phase==='won' ? 'TIBA' : (convoy.lit ? 'TERANG, melaju' : 'GELAP, merayap')+(convoy.inZone ? (convoy.covered ? ' · tertutup asap' : ' · DITEMBAKI') : '');
    return '<b>KONVOI</b>'+convoy.trucks+' dari '+def.trucks+' truk · '+(roadLeft()/1000).toFixed(1).replace('.',',')+' km lagi · '+state+'<br>Kabut terangkat dalam '+clockText(fogLeft());
  };
  const convoyCard = () => mission.convoy && mission.phase!=='call' ? '<div class="field-card" id="convoy-card">'+convoyStatus()+'</div>' : '';

  /* Lapisan peta yang berubah terus: cahaya, asap, titik jatuh, dan posisi konvoi. */
  function convoyLayer() {
    const {convoy, def} = mission;
    const fx = convoy.effects.map(e=>'<circle class="fx-'+e.kind+'" cx="'+e.at[0].toFixed(1)+'" cy="'+e.at[1].toFixed(1)+'" r="'+e.radius/10+'"/>').join('');
    const hits = mission.shots.filter(s=>s.report).map(s=>{
      const [ix,iy] = ballistics.toMap(s.impact);
      return '<g class="impact" transform="translate('+ix.toFixed(1)+' '+iy.toFixed(1)+')"><path d="M-6-6L6 6M-6 6L6-6"/></g><text class="impact-label" x="'+(ix+9).toFixed(1)+'" y="'+(iy-7).toFixed(1)+'">T'+s.n+'</text>';
    }).join('');
    const [cx,cy] = convoyRules.pointAt(def,convoy.s);
    return fx+hits+'<g class="convoy" transform="translate('+cx.toFixed(1)+' '+cy.toFixed(1)+')"><path d="M0-7L7 0 0 7-7 0Z"/><text x="'+(cx>600?-10:10)+'" y="-6"'+(cx>600?' text-anchor="end"':'')+'>'+convoy.trucks+' truk</text></g>';
  }

  function drawConvoy() {
    $('#objective-text').textContent = objective();
    const layer = $('#convoy-layer'), card = $('#convoy-card');
    if (layer) layer.innerHTML = convoyLayer();
    if (card) { card.innerHTML = convoyStatus(); card.classList.toggle('alarm',mission.convoy.inZone && !mission.convoy.covered); }
  }

  /* Ketegangan pengamat: 0 tenang, 1 tegang, 2 panik. Naik bila tembakan terus meleset dan peluru menipis;
     di misi konvoi mengikuti keadaan konvoi. Makin tegang, makin lebar salah taksirnya. */
  const nerveSpread = [.1,.25,.45];
  const nerveText = ['Tenang · taksirannya bisa dipegang','Tegang · taksirannya kasar, kadang hanya satu arah','Panik · taksirannya bisa jauh meleset, bahkan terbalik arah'];
  const nerve = () => {
    const base = mission.convoy ? (mission.convoy.inZone && !mission.convoy.covered ? 2 : mission.convoy.lit ? 0 : 1)
      : (mission.def.nerve ?? 0)+(mission.shots.filter(s=>s.report).length>=2 ? 1 : 0)+(mission.shells<=1 ? 1 : 0);
    // Kabut pekat menambah ketegangan, celah kabut menguranginya.
    return ballistics.clamp(base+fogAt()-1,0,2);
  };

  // Regu depan hanya bisa memotret titik jatuh yang masih di dalam lembar peta.
  const onSheet = shot => { const [x,y] = ballistics.toMap(shot.impact); return x>=45 && x<=675 && y>=39 && y<=449; };

  /* Foto dari regu depan menunjukkan titik jatuh yang sebenarnya, tetapi pelatnya terbatas. */
  function askPhoto() {
    const shot = mission.shots.filter(s=>s.report).pop();
    if (!shot || shot.photo || mission.convoy || !mission.photos || over() || paused || !onSheet(shot) || fogAt()===2) return;
    shot.photo = true;
    mission.photos--;
    post(['photoSent'],'Foto lapangan');
    refresh();
  }

  /* Setiap Godam yang mendarat dihitung harganya. Mengembalikan klip radio dan catatan untuk daftar tembakan. */
  function tally(shot) {
    const grief = {keys:[], note:''};
    if (!shellTypes[shot.shell].lethal) return grief;
    const at = ballistics.toMap(shot.impact), toll = mission.toll, def = mission.def;
    const meters = point => Math.hypot(point[0]-at[0],point[1]-at[1])*10;
    for (const site of sites) {
      const d = meters(site.at);
      if (d > site.radius) continue;
      toll.civil += Math.max(1,Math.round(site.people*(1-d/site.radius)));
      if (!toll.sites.includes(site.name)) toll.sites.push(site.name);
      grief.keys.push(site.clip);
      grief.note += ' · korban warga di '+site.name;
    }
    const crewKey = def.id+':'+(def.stage ?? 0);
    if (def.crew && !mission.crewPaid[crewKey] && meters(def.target) <= (def.blast?.gun ?? def.radius)) { mission.crewPaid[crewKey] = 1; toll.enemy += def.crew; toll.crewWord = def.crewWord; toll.crewPlace = def.crewPlace; }
    return grief;
  }

  /* Pengamat menaksir dari luar: laporan dibulatkan dan meleset sesuai ketegangannya. */
  function report(shot) {
    const {def} = mission;
    const miss = ballistics.offset(shot.impact,def.target);
    const outcome = def.accepts[shot.shell];
    if (shellTypes[shot.shell].lethal && def.friendly && miss.distance <= 350) {
      return {hit:false, fail:'friendly', keys:['ceasefire'], short:'Peluru tajam jatuh di dekat kawan'};
    }
    if (miss.distance <= def.radius) {
      return outcome ? {hit:true, outcome, keys:[pick(outcome.keys)], short:'Tepat sasaran'}
        : {hit:false, keys:['wrongShell'], short:'Tepat, tetapi pelurunya salah'};
    }
    const keys = [miss.distance < 250 ? pick(['near1','near2']) : miss.distance > 900 ? 'far1' : pick(['miss1','miss2'])];
    const level = nerve(), spread = nerveSpread[level];
    if (level) keys.push(pick(level===1 ? ['unsure1','unsure2'] : ['panic1','panic2']));
    const parts = [];
    let axes = [[miss.along,'short','long'],[miss.cross,'left','right']].filter(a=>Math.abs(a[0])>=60);
    // Tegang: kadang hanya arah yang paling mencolok yang terlihat. Panik: kadang satu arah terbalik.
    if (level===1 && axes.length===2 && Math.random()<.25) axes = [axes[Math.abs(axes[0][0])>Math.abs(axes[1][0]) ? 0 : 1]];
    if (level===2 && axes.length && Math.random()<.3) { const wrong = pick(axes); wrong[0] = -wrong[0]; }
    for (const [value,negative,positive] of axes) {
      const size = Math.max(60,Math.abs(value)*(1-spread+Math.random()*2*spread));
      const axis = value < 0 ? negative : positive;
      const key = radio.fragment(axis,size);
      keys.push(key);
      const amount = key.endsWith('Far') ? '>900' : key.slice(axis.length);
      parts.push({short:'kurang',long:'lewat',left:'kiri',right:'kanan'}[axis]+' '+amount+' m');
    }
    if (!outcome) { keys.push('wrongShell'); parts.push('peluru salah'); }
    return {hit:false, keys, short:parts.join(' · ')};
  }

  function resolve(shot) {
    const result = report(shot), grief = tally(shot);
    mission.pending = null;
    result.keys.unshift(...grief.keys);
    shot.report = result.short+grief.note;
    if (result.hit && mission.def.stage < mission.def.stageCount-1) {
      // Tahap selesai: perintah berikutnya masuk, peluru yang tersisa terbawa.
      mission.stageDone.push(result.outcome.done);
      mission.def = stageDef(mission.base,mission.def.stage+1);
      mission.phase = 'order';
      mission.note = null;
      result.keys.push(mission.def.order);
      result.stage = true;
    }
    else if (result.hit) { mission.phase = 'won'; mission.outcome = result.outcome; }
    else if (result.fail) { mission.phase = 'lost'; mission.failed = result.fail; }
    else if (mission.shells === 0) { mission.phase = 'lost'; result.keys.push('out'); }
    else {
      mission.phase = 'retry';
      // Foto dari regu depan menyusul laporan; pengamat menyebutnya sekali saja.
      result.keys.push(shot.n === 1 ? 'photo' : mission.shells === 1 ? 'last' : pick(['again1','again2']));
    }
    post(result.keys,result.stage ? 'Tahap '+mission.def.stage+' selesai' : 'Laporan akhir');
    refresh();
  }

  const newCrank = () => ({dir:0, held:0, vel:0, backlog:0, source:null});
  const crank = {az:newCrank(), el:newCrank()};
  let driveTime = 0;
  let clunked = false;
  const settled = () => !driving;

  /* Mulai memutar engkol. Ketukan singkat menggeser 0,1°; ditahan, putaran makin cepat. */
  function startCrank(axis,dir,source) {
    if (!canEdit() || mission.view!=='panel') return;
    const c = crank[axis];
    c.dir = dir; c.held = 0; c.source = source; c.backlog += dir*.1;
  }
  function stopCrank(source) {
    for (const c of Object.values(crank)) if (!source || c.source===source) { c.dir = 0; c.source = null; }
  }

  function driveTurret(dt) {
    const wasDriving = driving, s = dt/1000, moved = {az:false, el:false};
    if (!canEdit() || mission.view!=='panel') { stopCrank(); crank.az.backlog = crank.el.backlog = 0; }
    const before = Math.floor(mission.act.az/2)+Math.floor(mission.act.el);
    for (const axis of ['az','el']) {
      const c = crank[axis], rate = crankRate[axis];
      // Gigi traverse macet: engkol azimut hanya berdentang sampai rumah giginya diketuk.
      if (axis==='az' && mission.fault.active==='jam') {
        if (c.dir && c.held===0) sound.effect('clunk');
        if (c.dir) c.held += s;
        c.vel = 0; c.backlog = 0;
        continue;
      }
      if (c.dir) {
        c.held += s;
        const k = Math.max(0,Math.min(1,(c.held-.25)/1.4));
        c.vel = c.held<.25 ? 0 : c.dir*(rate.min+(rate.max-rate.min)*k*k);
      } else {
        // Massa turret masih meluncur sebentar setelah engkol dilepas.
        c.vel *= Math.exp(-s/.12);
        if (Math.abs(c.vel)<.15) c.vel = 0;
      }
      const take = ballistics.clamp(c.backlog,-rate.max*s,rate.max*s);
      c.backlog -= take;
      if (Math.abs(c.backlog)<1e-6) c.backlog = 0;
      const step = c.vel*s+take;
      if (step) {
        moved[axis] = true;
        if (axis==='az') mission.act.az = ballistics.wrap(mission.act.az+step);
        else {
          const el = mission.act.el+step;
          mission.act.el = ballistics.clamp(el,ballistics.elevation.min,ballistics.elevation.max);
          if (mission.act.el!==el) { c.vel = 0; c.backlog = 0; }
        }
      } else if (!c.dir) {
        const snap = Math.round(mission.act[axis]*10)/10;
        mission.act[axis] = axis==='az' ? ballistics.wrap(snap) : snap;
      }
    }
    mission.cmd = {...mission.act};
    driving = moved.az || moved.el;
    if (driving && before !== Math.floor(mission.act.az/2)+Math.floor(mission.act.el)) sound.effect('tick');
    // Traverse memutar seluruh turret, jadi guncangannya lebih kuat daripada elevasi.
    driveLevel = driving ? (moved.az?1:0)+(moved.el?.6:0) : 0;
    sound.motor(moved.az,moved.el);
    driveTime = driving ? driveTime+dt : 0;
    // Hentakan hanya untuk putaran yang ditahan, bukan ketukan halus.
    if (driving && !clunked && driveTime>250) { clunked = true; sound.effect('clunk'); }
    if (driving !== wasDriving) {
      $('#space').classList.toggle('rumble',driving && !prefs.reducedMotion);
      if (!driving) { sound.effect(clunked?'settle':'tick'); clunked = false; }
    }
    if (driving || wasDriving) updateGun();
  }

  function start() {
    cancelAnimationFrame(frame);
    closeModal(false);
    sound.reset();
    sound.unlock();
    mission = newMission();
    sound.warm(mission.def.call); sound.warm(mission.def.order);
    sound.warmAll(Object.keys(window.GreyfordRadio.lines));
    $('#objective-kicker').innerHTML = '<i></i> '+(night?'SATU MALAM · ':'')+'MISI '+mission.def.number+' · '+mission.def.title.toUpperCase();
    playing = true;
    paused = false;
    lastTime = performance.now();
    lastSecond = -1;
    look = {x:0,y:0};
    $('#home').hidden = true;
    $('#play').hidden = false;
    $('#pause-button').hidden = false;
    document.body.classList.add('on-duty');
    $('#mast-caption').textContent = 'POS GREYFORD';
    if (!scene) scene = new window.TurretScene($('#interior'));
    scene.resize();
    scene.setPaused(false);
    scene.setReducedMotion?.(prefs.reducedMotion);
    resetLever();
    loaderAnim = null;
    syncLoader();
    measuring = null;
    turning = null;
    driving = false;
    driveLevel = 0;
    $('#space').classList.remove('rumble');
    scene.view('seat');
    scene.look(0,0);
    scene.setGun(mission.act.az,mission.act.el,0);
    sound.setPaused(false);
    post([mission.def.call],'Panggilan masuk');
    refresh();
    $('#caption-controls button')?.focus({preventScroll:true});
    schedule();
  }

  function goHome() {
    night = null;
    closeModal(false);
    cancelAnimationFrame(frame);
    playing = false;
    paused = false;
    resetLever();
    measuring = null;
    turning = null;
    driving = false;
    driveLevel = 0;
    $('#space').classList.remove('rumble');
    scene?.setPaused(true);
    sound.reset();
    sound.setPaused(true);
    $('#play').hidden = true;
    $('#home').hidden = false;
    $('#pause-button').hidden = true;
    document.body.classList.remove('on-duty');
    $('#mast-caption').textContent = 'POS KOMANDO';
    $('#system-text').textContent = 'Sistem siap';
    $('#footer-right').innerHTML = icon('headphones') + ' Headphone direkomendasikan';
    $('[data-action="start"]').focus();
  }

  function visit(view) {
    if (!playing || modal || paused) return;
    if (mission.view !== view) { cancelPull(); measuring=null; turning=null; }
    mission.view = view;
    if (view === 'radio') mission.radioUnread = false;
    scene.view(view);
    look = {x:0,y:0};
    scene.look(0,0);
    sound.effect('click');
    refresh();
    const focusTarget = view === 'seat' ? $('[data-station="radio"]') : $('#station-title');
    focusTarget?.focus({preventScroll:true});
  }

  function receive() {
    if (mission.phase !== 'call' || paused) return;
    mission.phase = 'order';
    mission.startedAt = mission.elapsed;
    mission.fault.next = mission.elapsed+45000+Math.random()*45000;
    mission.radioUnread = false;
    post([mission.def.order],'Perintah misi');
    refresh();
    $('[data-action="to-map"]')?.focus({preventScroll:true});
  }

  const editable = () => ['order','retry'].includes(mission.phase) && !paused;

  const loaded = () => mission.load.closed && mission.load.shell && mission.load.charge>0;

  function ready() {
    return mission.view==='panel' && editable() && !modal && loaded() && settled();
  }

  function setLever(value) {
    lever.value=value;
    scene?.setLever(value);
    $('#play').style.setProperty('--lever-pull',String(value));
  }

  function resetLever() {
    lever={mode:'idle',value:0,time:0,from:0,pointer:null};
    setLever(0);
  }

  function springBack() {
    lever.mode='return';lever.from=lever.value;lever.time=0;lever.pointer=null;
  }

  function cancelPull() {
    if (lever.mode==='drag' || lever.mode==='auto') springBack();
  }

  function autoPull() {
    if (!ready() || lever.mode!=='idle') return;
    lever.mode='auto';lever.time=0;
    sound.effect('click');
  }

  function discharge() {
    if (!ready() || !['drag','auto'].includes(lever.mode)) return;
    setLever(1);
    lever.mode='detent';lever.time=0;lever.pointer=null;
    turning=null;
    const shot = {n:mission.shots.length+1, az:mission.act.az, el:mission.act.el,
      charge:mission.load.charge, shell:mission.load.shell, report:null};
    shot.spread = heatSpread();
    shot.impact = ballistics.impact(shot,mission.wind,Math.random,shot.spread);
    mission.heat += shot.charge===3 ? 1.25 : 1;
    mission.shots.push(shot);
    mission.shells--;
    // Sungsang tetap tertutup dan kosong: operator harus ke pemuat untuk mengisi lagi.
    mission.load = {tray:null, shell:null, charge:0, closed:true};
    syncLoader();
    if (mission.convoy) mission.flights.push({shot, at:mission.elapsed+4000+shot.impact.range*.6});
    else {
      mission.phase = 'waiting';
      // Waktu luncur mengikuti jarak; kabut menambah lama pengamat memastikan.
      mission.pending = {shot, at:mission.elapsed, interim:false, delay:ballistics.clamp(7600+shot.impact.range,9000,12500)+fogAt()*1500};
    }
    sound.stopVoice();
    sound.effect('latch');
    sound.effect('shot');
    scene.shot(prefs.reducedMotion);
    showCaption('Operator turret',mission.convoy?'Peluru meluncur':'Menunggu',mission.convoy ? shot.shell+' meluncur. Konvoi terus bergerak: muat peluru berikutnya.' : 'Peluru meluncur. Kanal terbuka untuk laporan pengamat.');
    refresh();
    $('#station-title')?.focus({preventScroll:true});
  }

  function advanceLever(dt) {
    if (lever.mode==='idle' || lever.mode==='drag') return;
    lever.time+=dt;
    if (lever.mode==='auto') {
      const t=Math.min(1,lever.time/540);
      setLever(t*t*(3-2*t));
      if (t===1) discharge();
    } else if (lever.mode==='detent' && lever.time>=220) {
      sound.effect('return');springBack();
    } else if (lever.mode==='return') {
      const t=Math.min(1,lever.time/430);
      setLever(lever.from*(1-t)*(1-t));
      if (t===1) resetLever();
    }
  }

  const canEdit = () => editable() && !['drag','auto'].includes(lever.mode);
  const degrees = value => value.toFixed(1).replace('.',',')+'°';
  const bearing = value => value.toFixed(1).padStart(5,'0').replace('.',',')+'°';
  const half = value => Math.round(value*2)/2;

  const canLoad = () => canEdit() && !loaderAnim;

  function runLoader(kind,duration) {
    loaderAnim = {kind,t:0,duration};
    refresh();
  }

  /* Angkat peluru dari rak ke baki. Memilih jenis lain menukar peluru di baki. */
  function setLoad(key,value) {
    const load = mission.load;
    if (key!=='shell' || !canLoad() || load.closed || load.shell) return;
    load.tray = value;
    load.armed = false;
    sound.effect('click');
    runLoader('place',420);
    $('#station-pane [data-field="shell"][data-value="'+value+'"]')?.focus({preventScroll:true});
  }

  function ram() {
    if (!canLoad() || mission.load.closed || !mission.load.tray) return;
    if (shellTypes[mission.load.tray].lethal && !mission.load.armed) return;
    sound.effect('clunk');
    runLoader('ram',1400);
  }

  /* Peluru ledak baru bisa dimuat setelah pen pengamannya dicabut: keputusan yang disengaja. */
  function arm() {
    const load = mission.load;
    if (!canLoad() || load.closed || !load.tray || !shellTypes[load.tray].lethal || load.armed) return;
    load.armed = true;
    sound.effect('latch');
    refresh();
  }

  function addBag() {
    const load = mission.load;
    if (!canLoad() || load.closed || !load.shell || load.tray || load.charge>=3) return;
    sound.effect('click');
    runLoader('bag',1250);
  }

  function unload() {
    const load = mission.load;
    if (!canLoad() || load.closed || !(load.shell || load.tray)) return;
    mission.load = {tray:null, shell:null, charge:0, closed:false};
    sound.effect('return');
    syncLoader();
    refresh();
  }

  function breech() {
    const load = mission.load;
    if (!canLoad()) return;
    if (!load.closed && (!load.shell || !load.charge || load.tray)) return;
    if (mission.fault.active==='breech') { sound.effect('clunk'); showCaption('Operator turret','Kerusakan',faultDefs.breech.text); return; }
    sound.effect('clunk');
    runLoader(load.closed?'open':'close',620);
  }

  function advanceLoader(dt) {
    const anim = loaderAnim;
    if (!anim) return;
    anim.t += dt;
    if (anim.t >= anim.duration) {
      const load = mission.load;
      if (anim.kind==='ram') {
        // Pendorong tua kadang selip: peluru meluncur balik ke baki dan harus didorong lagi.
        if (mission.rams++ > 0 && Math.random() < .12) { sound.effect('return'); showCaption('Operator turret','Kerusakan','Pendorong selip. Peluru meluncur balik ke baki. Dorong lagi.'); }
        else { load.shell = load.tray; load.tray = null; sound.effect('ram'); }
      }
      if (anim.kind==='bag') { load.charge++; sound.effect('ram'); }
      if (anim.kind==='close') { load.closed = true; sound.effect('latch'); }
      if (anim.kind==='open') { load.closed = false; sound.effect('latch'); }
      loaderAnim = null;
      refresh();
    }
    syncLoader();
  }

  /* Posisi bagian pemuat di ruang 3D mengikuti keadaan dan animasi yang sedang jalan. */
  function syncLoader() {
    const load = mission.load, anim = loaderAnim;
    const k = anim ? Math.min(1,anim.t/anim.duration) : 0;
    const ease = v => v*v*(3-2*v);
    const parts = {shellLentera:HIDE, shellTirai:HIDE, shellGodam:HIDE, bag:HIDE, rammer:[0,0,0], block:[load.closed?BLOCK:0,0,0]};
    if (load.tray) parts['shell'+load.tray] = [0,0,0];
    if (anim?.kind==='place') parts['shell'+load.tray] = [0,.55*(1-ease(k)),0];
    if (anim?.kind==='ram' || anim?.kind==='bag') {
      // 0–25%: benda turun ke baki (kantong saja), 25–75%: didorong masuk, 75–100%: pendorong kembali.
      const drop = anim.kind==='bag' ? .5*(1-ease(Math.min(1,k/.25))) : 0;
      const push = CHAMBER*ease(Math.max(0,Math.min(1,(k-.25)/.5)));
      const back = ease(Math.max(0,(k-.75)/.25));
      parts[anim.kind==='ram' ? 'shell'+load.tray : 'bag'] = [0,drop,push];
      parts.rammer = [0,0,push*(1-back)];
    }
    if (anim?.kind==='close') parts.block = [BLOCK*ease(k),0,0];
    if (anim?.kind==='open') parts.block = [BLOCK*(1-ease(k)),0,0];
    scene?.setLoader(parts);
  }

  function updateGun() {
    scene?.setGun(mission.act.az,mission.act.el,driveLevel);
    if (mission.view!=='panel' || !$('#gun-az')) return;
    for (const axis of ['az','el']) {
      const show = axis==='az' ? bearing : degrees;
      $('#gun-'+axis).textContent = show(mission.act[axis]);
      const dial = $('[data-dial="'+axis+'"]');
      dial.setAttribute('aria-valuenow',mission.act[axis].toFixed(1));
      dial.setAttribute('aria-valuetext',show(mission.act[axis]));
      dial.querySelector('.dial-face').style.transform = 'rotate('+(mission.act[axis]/dialStep[axis]*360)+'deg)';
    }
    $('#mechanical-status').textContent = readinessText();
    $('[data-action="shoot"]').disabled = !ready();
  }

  function objective() {
    if (mission.phase === 'call') return 'Terima panggilan pengamat';
    if (mission.fault.active && !over()) return faultDefs[mission.fault.active].title+' · perbaiki di '+faultDefs[mission.fault.active].where;
    if (mission.phase === 'waiting') return 'Tunggu laporan pengamat';
    if (mission.phase === 'won') return mission.outcome.done;
    if (mission.phase === 'lost') return mission.lossText?.title ?? (mission.failed ? 'Tembakan dihentikan' : 'Peluru habis');
    if (mission.convoy) return (mission.convoy.inZone && !mission.convoy.covered ? 'Konvoi ditembaki! Tutup dengan Tirai' : mission.convoy.lit ? 'Terangi jalan di depan konvoi' : 'Konvoi dalam gelap. Kirim Lentera ke depan')+' · '+mission.convoy.trucks+' truk · '+(roadLeft()/1000).toFixed(1).replace('.',',')+' km lagi';
    if (mission.phase === 'retry') return 'Koreksi bidikan dari laporan pengamat';
    if (!mission.note) return 'Tentukan arah dan jarak sasaran di peta';
    if (!loaded()) return 'Muat peluru dan mesiu di stasiun pemuat';
    return 'Bidikkan turret, lalu tarik tuas';
  }

  function refresh() {
    $('#objective-text').textContent = objective();
    $('#radio-light').classList.toggle('on', mission.radioUnread || mission.phase === 'call');
    $('#system-text').textContent = mission.phase === 'waiting' ? 'Kanal terbuka' : over() ? 'Misi ditutup' : 'Pos aktif · '+mission.shells+' peluru'+(night?' · pukul '+nightClock():'');
    $('#seat-back').hidden = mission.view === 'seat';
    $('#space').classList.toggle('blackout',mission.fault.active==='lamp' && !over());
    document.querySelectorAll('[data-station]').forEach(btn => {
      const active = btn.dataset.station === mission.view;
      btn.classList.toggle('active',active);
      btn.setAttribute('aria-pressed',String(active));
      btn.classList.toggle('alert',!over() && faultDefs[mission.fault.active]?.station === btn.dataset.station);
    });
    $('#caption-controls').innerHTML = mission.phase === 'call' && mission.view !== 'radio' ? '<button class="mini-button" data-action="to-radio">Dekati radio</button>' :
      over() ? '<button class="mini-button" data-action="summary">Lihat ringkasan</button>' :
      mission.phase === 'retry' && mission.view !== 'radio' ? '<button class="mini-button" data-action="to-radio">Buka radio</button>' : '';
    renderStation();
  }

  const action = (name,text,style='mini-button',disabled=false) => '<button class="'+style+'" data-action="'+name+'"'+(disabled?' disabled':'')+'>'+text+'</button>';
  const note = () => '<div class="paper-note"><b>SALINAN PESAN · GREYFORD</b>'+mission.def.grid+' · '+mission.def.place+'<br>'+mission.def.request+'</div>';
  const stationHeader = (n,title) => '<div class="station-head"><span class="eyebrow"><i></i> STASIUN '+n+'</span><h2 id="station-title" tabindex="-1">'+title+'</h2></div>';
  const shotList = () => !mission.shots.length ? '<p class="instrument-hint">Belum ada tembakan.</p>' :
    '<ol class="shot-list">'+mission.shots.slice().reverse().map(s=>'<li><b>T'+s.n+'</b> '+bearing(s.az)+' · '+degrees(s.el)+' · isian '+s.charge+
      '<span>'+(s.report ?? 'menunggu laporan')+'</span></li>').join('')+'</ol>';
  const weatherCard = () => '<div class="field-card weather-card">'+weatherText()+'</div>';
  const smallestCharge = range => [1,2,3].find(c=>ballistics.elevationFor(c,range)!==null) ?? null;
  const decimal = value => value.toFixed(1).replace('.',',');

  /* Tabel mengikuti jarak benang: tujuh baris di sekitarnya, dua baris pengapit ditandai. */
  function fireTable(range) {
    const base = ballistics.clamp(Math.round(range/250)*250,1250,5750);
    const lower = Math.floor(range/250)*250;
    let rows = '';
    for (let r=base-750; r<=base+750; r+=250) {
      rows += '<tr'+(r===lower||r===lower+250?' class="near"':'')+'><th scope="row">'+r+'</th>'+[1,2,3].map(c=>{const el=ballistics.elevationFor(c,r);return '<td>'+(el===null?'—':decimal(el))+'</td>';}).join('')+'</tr>';
    }
    return '<table class="fire-table"><caption>TABEL TEMBAK · elevasi (°)</caption><thead><tr><th scope="col">Jarak m</th><th scope="col">Isian 1</th><th scope="col">Isian 2</th><th scope="col">Isian 3</th></tr></thead><tbody>'+rows+'</tbody></table>';
  }
  function aimHint(range) {
    const charge = smallestCharge(range);
    return charge ? 'Jarak '+range+' m → pakai isian '+charge+'. Elevasinya di antara dua baris terang, kolom isian '+charge+'.'
      : 'Jarak '+range+' m di luar jangkauan meriam.';
  }

  /* Foto dari regu depan: potongan peta di sekitar titik jatuh yang sebenarnya. */
  function fieldPhoto(shot) {
    const [x,y] = ballistics.toMap(shot.impact);
    if (x<45 || x>675 || y<39 || y>449) return '<p class="instrument-hint">T'+shot.n+' jatuh di luar lembar peta. Tidak ada foto.</p>';
    const [gx,gy] = mission.def.target, w=150, h=84;
    return '<figure class="field-photo"><svg viewBox="'+(x-w/2)+' '+(y-h/2)+' '+w+' '+h+'" role="img" aria-label="Foto lapangan tembakan '+shot.n+'">'+
      '<image href="greyford-map.svg" width="700" height="480"/>'+
      '<circle class="photo-goal" cx="'+gx+'" cy="'+gy+'" r="'+mission.def.radius/10+'"/>'+
      '<g class="photo-hit" transform="translate('+x+' '+y+')"><circle r="5"/><path d="M-9 0H-3M3 0H9M0-9V-3M0 3V9"/></g>'+
      '<path class="photo-scale" d="M'+(x-w/2+6)+' '+(y+h/2-6)+'h20"/></svg>'+
      '<figcaption>FOTO LAPANGAN · T'+shot.n+' · titik = jatuhnya peluru · lingkaran = sasaran · garis = 200 m</figcaption></figure>';
  }

  function radioPane() {
    const head = stationHeader('01','Radio lapangan');
    if (mission.phase === 'call') return head+'<p class="pane-copy">Lampu penerima menyala. Pengamat menunggu jawaban dari turret.</p>'+action('receive',icon('radio')+'Terima panggilan','button primary wide');
    const last = mission.log[mission.log.length-1];
    const seen = mission.shots.filter(s=>s.report).pop();
    const pictured = mission.shots.filter(s=>s.photo).pop();
    return head+fixButton('radio')+(seen?'':note())+'<div class="station-legend">'+last.label+'</div><p class="pane-copy">“'+last.text+'”</p><div class="radio-action-row">'+
      action('replay',icon('sound')+' Putar ulang')+action('log',icon('log')+' Transkrip')+action('brief',icon('fog')+' Berkas misi')+'</div>'+
      '<div class="field-card'+(nerve()===2?' alarm':'')+'"><b>PENGAMAT</b>'+nerveText[nerve()]+'</div>'+weatherCard()+convoyCard()+
      (seen && !seen.photo && !mission.convoy && !over() && !onSheet(seen) ? '<p class="instrument-hint">T'+seen.n+' jatuh di luar lembar peta. Regu depan tidak bisa memotretnya.</p>' : '')+
      (seen && !seen.photo && !mission.convoy && mission.photos>0 && !over() && onSheet(seen) && fogAt()===2 ? '<p class="instrument-hint">Kabut di sasaran terlalu pekat untuk memotret. Tunggu kabut menipis.</p>' : '')+
      (seen && !seen.photo && !mission.convoy && mission.photos>0 && !over() && onSheet(seen) && fogAt()<2 ? action('photo',icon('map')+' Minta foto lapangan T'+seen.n+' (sisa '+mission.photos+')','mini-button wide') : '')+
      (pictured && !mission.convoy ? fieldPhoto(pictured) : '')+
      (editable() ? action('to-map',icon('map')+' Buka meja peta','button secondary wide') : '')+
      (over() ? action('summary','Lihat ringkasan','button primary wide') : '')+
      '<div class="station-legend">Catatan tembakan</div>'+shotList()+(seen?note():'');
  }

  function readinessText() {
    if (mission.phase === 'call') return 'Terima perintah lewat radio.';
    if (mission.phase === 'waiting') return 'Tuas terkunci · Menunggu pengamat.';
    if (over()) return 'Misi ditutup.';
    if (mission.fault.active==='jam') return 'Engkol azimut macet · ketuk rumah giginya.';
    if (!loaded()) return 'Meriam belum dimuat · Ke stasiun pemuat (4).';
    return settled() ? 'Meriam diam, tuas siap.' : 'Turret bergerak…';
  }

  const loadText = () => {
    const load = mission.load;
    return (load.shell ? load.shell+' ('+shellTypes[load.shell].kind+') · '+load.charge+' kantong mesiu' : 'Kamar kosong')+' · sungsang '+(load.closed?'tertutup':'terbuka');
  };

  function dialBlock(axis,label) {
    const locked = canEdit() ? '' : ' disabled';
    const turn = (dir,text,name) => '<button data-crank="'+axis+'" data-dir="'+dir+'" aria-label="Engkol '+label.toLowerCase()+' '+name+', tahan untuk memutar"'+locked+'>'+text+'</button>';
    const show = axis==='az' ? bearing : degrees;
    return '<div class="gun-block"><span class="station-legend">'+label+'</span>'+
      '<div class="dial" data-dial="'+axis+'" role="slider" tabindex="0" aria-label="Engkol '+label.toLowerCase()+'" aria-valuemin="'+(axis==='az'?0:15)+'" aria-valuemax="'+(axis==='az'?360:45)+'" aria-valuenow="'+mission.act[axis].toFixed(1)+'" aria-valuetext="'+show(mission.act[axis])+'"'+(canEdit()?'':' aria-disabled="true"')+'>'+
      '<div class="dial-face" style="transform:rotate('+(mission.act[axis]/dialStep[axis]*360)+'deg)"><i></i><i></i><i></i><b></b></div></div>'+
      '<div class="gauge-read"><span>Meriam</span><output id="gun-'+axis+'">'+show(mission.act[axis])+'</output><small>Tahan = putar<br>Ketuk = 0,1°</small></div>'+
      '<div class="step-row">'+(axis==='az' ? turn(-1,'◀ Kiri · A','kiri')+turn(1,'Kanan · D ▶','kanan') : turn(-1,'▼ Turun · S','turun')+turn(1,'Naik · W ▲','naik'))+'</div></div>';
  }

  function panelPane() {
    const memo = mission.note ? 'Arah '+bearing(mission.note.bearing)+' · Jarak '+mission.note.range+' m' : 'Belum ada bidikan dicatat dari meja peta.';
    return stationHeader('02','Panel bidik')+
      '<div class="paper-note slim"><b>CATATAN BIDIK</b>'+memo+'</div>'+
      fixButton('panel')+'<div class="gun-grid">'+dialBlock('az','Azimut')+dialBlock('el','Elevasi')+'</div>'+
      '<div class="paper-note slim load-note"><b>MUATAN</b>'+loadText()+'</div>'+
      '<div class="paper-note slim"><b>LARAS</b><span id="heat-read">'+heatText()+'</span></div>'+
      '<div class="breech-row">'+action('to-loader',icon('shell')+' Stasiun pemuat')+action('aim',icon('book')+' Panduan bidik')+'</div>'+
      '<span class="status-line" id="mechanical-status" aria-live="polite">'+readinessText()+'</span>'+
      '<button class="button primary wide lever-button" data-action="shoot"'+(!ready()?' disabled':'')+'><span class="lever-slot" aria-hidden="true"><i></i></span>Tarik tuas tembak</button>'+
      (over() ? action('summary','Lihat ringkasan','button secondary wide') : '');
  }

  function loaderPane() {
    const load = mission.load, free = canLoad(), open = !load.closed;
    const shells = Object.entries(shellTypes).map(([name,type])=>'<button class="choice'+(type.lethal?' lethal':'')+'" data-field="shell" data-value="'+name+'" aria-pressed="'+(load.tray===name)+'"'+(free&&open&&!load.shell?'':' disabled')+'>'+name+'<small>'+type.kind+'</small></button>').join('');
    const next = mission.phase==='call' ? 'Terima perintah lewat radio dahulu.' :
      mission.phase==='waiting' ? 'Tunggu laporan pengamat.' : over() ? 'Misi ditutup.' :
      loaderAnim ? 'Bekerja…' :
      load.closed ? (load.shell ? 'Siap. Bidik dan tembak dari panel (2).' : 'Kamar kosong. Buka sungsang untuk mengisi.') :
      load.tray && shellTypes[load.tray].lethal && !load.armed ? 'Godam di baki. Cabut pen pengamannya hanya kalau kamu yakin.' :
      load.tray ? 'Dorong peluru di baki ke dalam kamar.' :
      !load.shell ? 'Pilih peluru untuk diangkat ke baki.' :
      !load.charge ? 'Masukkan kantong mesiu sesuai isian yang dihitung.' :
      'Tambah kantong bila perlu, lalu tutup sungsang.';
    return stationHeader('04','Stasiun pemuat')+
      '<div class="paper-note slim"><b>SUNGSANG</b>'+loadText()+(load.tray?'<br>Di baki: '+load.tray:'')+'</div>'+
      '<span class="status-line" aria-live="polite">'+next+'</span>'+fixButton('loader')+
      '<div class="station-legend" id="shell-label">1 · Angkat peluru ke baki · sisa '+mission.shells+'</div><div class="options load-shells" role="group" aria-labelledby="shell-label">'+shells+'</div>'+
      (load.tray && shellTypes[load.tray].lethal ? action('arm',load.armed?'Pen pengaman sudah dicabut':'Cabut pen pengaman · Godam mematikan','mini-button wide lethal-arm',!(free&&open&&!load.armed)) : '')+
      action('ram','2 · Dorong peluru ke kamar','mini-button wide',!(free&&open&&load.tray&&(!shellTypes[load.tray].lethal||load.armed)))+
      action('bag','3 · Masukkan kantong mesiu ('+load.charge+'/3)','mini-button wide',!(free&&open&&load.shell&&!load.tray&&load.charge<3))+
      action('breech',load.closed?'Buka sungsang':'4 · Tutup sungsang','mini-button wide',!(free&&(load.closed||(load.shell&&load.charge>0&&!load.tray))))+
      action('unload','Keluarkan semua dari kamar','mini-button wide',!(free&&open&&(load.shell||load.tray)))+
      (loaded()&&editable() ? action('to-panel',icon('panel')+' Ke panel bidik','button secondary wide') : '')+
      (over() ? action('summary','Lihat ringkasan','button secondary wide') : '');
  }

  function mapPane() {
    const [tx,ty] = ballistics.turret;
    const [x,y] = ballistics.mapPoint(mission.plot.bearing,mission.plot.range);
    const earlier = mission.convoy ? '' : mission.shots.map(s=>{
      const [px,py] = ballistics.mapPoint(s.az,2300+s.n*170);
      const line = '<path class="old-shot" d="M'+tx+' '+ty+'L'+px+' '+py+'"/>';
      // Titik jatuh yang pasti hanya diketahui dari foto; setelah misi selesai semuanya dibuka.
      if (!(s.photo || (over() && s.report))) return line;
      const [ix,iy] = ballistics.toMap(s.impact);
      return line+'<g class="impact" transform="translate('+ix+' '+iy+')"><path d="M-6-6L6 6M-6 6L6-6"/></g><text class="impact-label" x="'+(ix+9)+'" y="'+(iy-7)+'">T'+s.n+'</text>';
    }).join('');
    const [gx,gy] = mission.def.target;
    const intel = mission.def.mark && mission.phase!=='call' ? '<circle class="intel" cx="'+gx+'" cy="'+gy+'" r="11"/><text class="intel-label" x="'+gx+'" y="'+(gy-16)+'" text-anchor="middle">'+mission.def.mark+'</text>' : '';
    const trail = points => 'M'+points.map(q=>q[0].toFixed(1)+' '+q[1].toFixed(1)).join('L');
    const end = mission.convoy && mission.def.route[mission.def.route.length-1];
    const escort = mission.convoy && mission.phase!=='call' ? '<path class="route" d="'+trail(mission.def.route)+'"/>'+
      (mission.convoy.gun ? '<path class="route-zone" d="'+trail(convoyRules.slice(mission.def,...mission.def.zone))+'"/>' : '')+
      '<text class="intel-label" x="'+end[0]+'" y="'+(end[1]-12)+'" text-anchor="end">Pos medis</text><g id="convoy-layer">'+convoyLayer()+'</g>' : '';
    const ticks = Array.from({length:12},(_,i)=>{const a=i*Math.PI/6,s=Math.sin(a),c=-Math.cos(a);return '<path class="ring" d="M'+(tx+s*30)+' '+(ty+c*30)+'L'+(tx+s*37)+' '+(ty+c*37)+'"/>';}).join('');
    const overlay = '<svg aria-hidden="true" class="trace road-overlay" viewBox="0 0 700 480"><defs><filter id="fog-blur" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="7"/></filter></defs>'+
      (mission.phase==='call' ? '' : '<g id="fog-layer">'+fogLayer()+'</g>'+sites.map(site=>'<circle class="civ" cx="'+site.at[0]+'" cy="'+site.at[1]+'" r="'+site.radius/10+'"/><text class="civ-label" x="'+site.at[0]+'" y="'+(site.at[1]+site.radius/10+9)+'" text-anchor="middle">warga</text>').join(''))+intel+escort+earlier+
      '<circle class="ring" cx="'+tx+'" cy="'+ty+'" r="37"/>'+ticks+
      '<path id="plot-line" d="M'+tx+' '+ty+'L'+x+' '+y+'"/>'+
      '<g id="plot-mark" transform="translate('+x+' '+y+')"><circle r="9"/><path d="M-14 0H14M0-14V14"/></g>'+
      '<rect class="gun-mark" x="'+(tx-7)+'" y="'+(ty-7)+'" width="14" height="14"/><text x="'+(tx+42)+'" y="'+(ty+14)+'">Turret</text></svg>';
    const slider = (id,label,min,max,step,value,text) => '<label class="plot-row" for="'+id+'"><span>'+label+'</span><output id="'+id+'-read">'+text+'</output></label>'+
      '<input class="measure-wheel" id="'+id+'" type="range" min="'+min+'" max="'+max+'" step="'+step+'" value="'+value+'"'+(canEdit()?'':' disabled')+'>';
    return stationHeader('03','Meja peta')+
      '<div class="map-grid"><div><div class="map-sheet"><img src="greyford-map.svg" width="700" height="480" alt="Peta Greyford. Turret berada di kiri bawah. Sasaran: '+mission.def.place+', petak '+mission.def.grid+'.">'+overlay+'</div>'+
      '<p class="instrument-hint">'+(mission.phase==='call'?'Terima perintah pengamat melalui radio dahulu.':mission.convoy?'◆ = konvoi, bergerak di garis putus-putus. Merah = terlihat meriam musuh. Bidik jalan sedikit DI DEPAN konvoi (±300 m): peluru butuh waktu untuk dimuat dan terbang. Lingkaran kuning = cahaya, abu = asap. Hijau = warga. Putih = kabut pekat, lingkaran putus-putus = celah kabut.':'Seret benang dari turret ke titik bidik. Tanda × = titik jatuh dari foto lapangan. Hijau = warga. Putih = kabut pekat, lingkaran putus-putus = celah kabut; keduanya hanyut searah angin.')+'</p>'+
      convoyCard()+weatherCard()+'</div>'+
      '<div>'+slider('plot-bearing','Arah',0,359.5,.5,mission.plot.bearing,bearing(mission.plot.bearing))+
      slider('plot-range','Jarak',500,6500,10,mission.plot.range,mission.plot.range+' m')+
      action('record',icon('log')+' Catat bidikan','mini-button wide',!canEdit())+
      (canEdit() && mission.note ? action('to-panel',icon('panel')+' Buka panel turret','button secondary wide') : '')+
      '<p class="instrument-hint" id="aim-hint">'+aimHint(mission.plot.range)+'</p><div id="fire-table">'+fireTable(mission.plot.range)+'</div>'+
      action('aim',icon('book')+' Panduan bidik','mini-button wide')+'</div></div>';
  }

  function movePlot(bearingValue,range) {
    if (!canEdit() || !Number.isFinite(bearingValue) || !Number.isFinite(range)) return;
    mission.plot = {bearing:ballistics.wrap(half(bearingValue)), range:Math.round(ballistics.clamp(range,500,6500)/10)*10};
    const [tx,ty] = ballistics.turret;
    const [x,y] = ballistics.mapPoint(mission.plot.bearing,mission.plot.range);
    $('#plot-line').setAttribute('d','M'+tx+' '+ty+'L'+x+' '+y);
    $('#plot-mark').setAttribute('transform','translate('+x+' '+y+')');
    $('#plot-bearing').value = mission.plot.bearing;
    $('#plot-range').value = mission.plot.range;
    $('#plot-bearing-read').textContent = bearing(mission.plot.bearing);
    $('#plot-range-read').textContent = mission.plot.range+' m';
    $('#aim-hint').textContent = aimHint(mission.plot.range);
    $('#fire-table').innerHTML = fireTable(mission.plot.range);
  }

  function stamp() {
    if (!canEdit()) return;
    mission.note = {...mission.plot};
    sound.effect('latch');refresh();
    $('[data-action="to-panel"]')?.focus({preventScroll:true});
  }

  function renderStation() {
    const pane = $('#station-pane');
    const previousScroll = pane.dataset.view === mission.view ? pane.scrollTop : 0;
    const active = pane.contains(document.activeElement) ? {...document.activeElement.dataset} : null;
    pane.dataset.view = mission.view;
    pane.hidden = mission.view === 'seat';
    pane.classList.toggle('map-open', mission.view === 'map');
    pane.classList.toggle('panel-open', mission.view === 'panel');
    pane.classList.toggle('radio-open', mission.view === 'radio' || mission.view === 'loader');
    $('#space').dataset.view = mission.view;
    if (pane.hidden) { pane.replaceChildren(); return; }
    pane.innerHTML = mission.view==='radio' ? radioPane() : mission.view==='panel' ? panelPane() : mission.view==='loader' ? loaderPane() : mapPane();
    if (active?.action) pane.querySelector('[data-action="'+active.action+'"]:not(:disabled)')?.focus({preventScroll:true});
    else if (active?.field) pane.querySelector('[data-field="'+active.field+'"][data-value="'+active.value+'"]:not(:disabled)')?.focus({preventScroll:true});
    else if (active?.dial) pane.querySelector('[data-dial="'+active.dial+'"]')?.focus({preventScroll:true});
    pane.scrollTop = previousScroll;
  }

  function fillLog() {
    $('#dialog-content').innerHTML = mission.log.map(item=>'<article class="log-entry"><small>'+clockText(item.time)+' · '+item.label.toUpperCase()+'</small><p>'+item.text+'</p></article>').join('');
  }

  function openModal(kind) {
    cancelPull();
    measuring=null;
    turning=null;
    if (!dialog.open) logFocus = document.activeElement;
    modal = kind;
    const def = playing ? mission.def : selected;
    if (kind === 'summary') bank();
    const shouldPause = playing && ['settings','pause','guide','brief','restart','aim'].includes(kind);
    if (playing) pauseWorld(shouldPause);
    const titles = {guide:['MANUAL OPERATOR','Panduan bermain'],brief:['BERKAS MISI '+def.number,def.title],aim:['KARTU BIDIK','Panduan bidik'],settings:['POS KOMANDO','Pengaturan'],pause:['KANAL DITAHAN','Misi dijeda'],log:['POS GREYFORD','Log radio'],summary:['LAPORAN AKHIR',mission.phase==='lost'?(mission.lossText?.title ?? (mission.failed?'Tembakan dihentikan':'Peluru habis')):(mission.toll.civil?'Misi selesai, dengan harga':'Misi selesai')],restart:['KURSI OPERATOR',night?'Mulai ulang malam?':'Mulai ulang misi?'],dawn:['LAPORAN FAJAR','Satu malam di Greyford']};
    $('#dialog-kicker').textContent = titles[kind][0];
    $('#dialog-title').textContent = titles[kind][1];
    dialog.setAttribute('aria-labelledby','dialog-title');
    const primary = (a,t) => action(a,t,'button primary');
    const secondary = (a,t) => action(a,t,'button secondary');
    const help = (text,key) => '<div class="help-row"><span>'+text+'</span><kbd>'+key+'</kbd></div>';
    const weather = (text,value) => '<div class="weather-row"><span>'+text+'</span><b>'+value+'</b></div>';
    let html = '';
    const shellHelp = Object.entries(shellTypes).map(([name,type])=>weather(name+' · '+type.kind,type.effect)).join('');
    if (kind === 'guide') html = '<p>1. Dengarkan perintah di radio: sasaran dan peluru yang diminta.<br>2. Di meja peta, seret benang dari turret ke sasaran, geser melawan angin, lalu catat.<br>3. Di stasiun pemuat, angkat peluru ke baki, dorong ke kamar, masukkan kantong mesiu sebanyak isian, lalu tutup sungsang.<br>4. Di panel bidik, putar engkol azimut dan elevasi dengan menahannya (ketuk untuk geser 0,1°), lalu tarik tuas setelah meriam diam. Sesudah menembak, meriam harus diisi lagi.<br>5. Kalau meleset, pengamat menaksir selisihnya. Taksirannya makin kasar kalau ia tegang atau panik. Minta foto lapangan (hanya dua per misi) untuk titik jatuh yang pasti, lalu koreksi dan tembak lagi.<br>6. Cuaca tidak diam. Angin bisa berubah di tengah misi, dan kabut hanyut di peta. Di kabut pekat pengamat makin tegang, foto tidak bisa diambil, dan cahaya Lentera menyempit; di celah kabut semuanya lebih mudah.<br>7. Godam mematikan. Pen pengamannya harus dicabut dulu di stasiun pemuat, dan setiap korban (warga di lingkaran hijau peta, juga awak musuh) dicatat di laporan akhir.<br>8. Turret ini tua. Sesekali engkol azimut macet, sungsang nyangkut, lampu padam, atau pendorong selip. Tombol stasiun yang berkedip merah menunjukkan tempat memperbaikinya dengan tangan.<br>9. Satu malam: semua misi berurutan dengan 40 peluru untuk semuanya. Jam berjalan dari pukul 22.00 dan fajar pukul 05.00 mengakhiri malam. Misi yang gagal tidak diulang, dan korban Godam terbawa sampai laporan fajar.<br>10. Laras panas melebarkan sebaran peluru; beri waktu mendingin. Sebagian misi punya batas waktu atau dua tahap.</p>'+help('Radio / Panel / Peta / Pemuat','1 / 2 / 3 / 4')+help('Pindah kontrol','Tab / Shift + Tab')+help('Engkol azimut / elevasi (tahan)','A · D / S · W')+help('Engkol terfokus (tahan)','Tombol panah')+help('Tarik tuas yang terfokus','Enter / Spasi')+help('Kembali ke kursi atau jeda','Esc')+'<div class="dialog-actions">'+primary('dismiss','Mengerti')+secondary('aim','Panduan bidik')+'</div>';
    if (kind === 'aim') {
      const noted = playing ? mission.note : null;
      const range = noted ? noted.range : 4000, charge = smallestCharge(range) ?? 2;
      const el = ballistics.elevationFor(charge,range) ?? 30;
      const perAz = Math.round(range*Math.PI/180/5)*5;
      const perEl = Math.max(5,Math.round(ballistics.chargeRange[charge]*2*Math.cos(el*Math.PI/90)*Math.PI/180/5)*5);
      const mine = noted ? 'Catatanmu' : 'Contoh';
      html = '<ol class="aim-steps">'+
        '<li><b>Arah = azimut.</b> Angka "Arah" dari benang peta langsung dipakai di roda azimut.'+(noted?' '+mine+': <em>'+bearing(noted.bearing)+'</em>.':'')+'</li>'+
        '<li><b>Jarak menentukan isian.</b> Isian = jumlah kantong mesiu. Isian 1 sampai 3.000 m, isian 2 sampai 4.600 m, isian 3 sampai 6.500 m. Pakai yang terkecil yang masih sampai. '+mine+': '+range+' m → <em>isian '+charge+'</em>.</li>'+
        '<li><b>Elevasi dari tabel.</b> Cari baris jaraknya di kolom isian itu. Kalau di antara dua baris, ambil angka di antaranya. '+mine+': <em>sekitar '+decimal(Math.round(el*2)/2)+'°</em>.</li>'+
        '<li><b>Angin.</b> Peluru terdorong searah angin. Sebelum mencatat, geser tanda silang sedikit ke arah datangnya angin.</li>'+
        '<li><b>Koreksi.</b> Geser bidikan berlawanan dengan laporan pengamat. Kalau ada foto, seret benang ke tanda × di peta dan bandingkan dengan sasaran. Pada jarak ini 1° azimut ≈ '+perAz+' m dan 1° elevasi ≈ '+perEl+' m. Jatuh ke kanan: kurangi azimut. Kependekan: naikkan elevasi.</li></ol>'+
        '<div class="station-legend">Peluru</div>'+shellHelp+'<div class="dialog-actions">'+primary('dismiss','Mengerti')+'</div>';
    }
    if (kind === 'brief') {
      const list = playing ? '' : '<div class="mission-list">'+missions.map(m=>'<button class="mission-pick" data-mission="'+m.id+'" aria-pressed="'+(m===selected)+'"><small>MISI '+m.number+' · '+m.grid+'</small>'+m.title+'</button>').join('')+'</div>';
      html = list+'<p>Front Barat, 1944. '+def.premise+' Persediaan: '+(night ? (playing?mission.shells:night.stock)+' peluru untuk sisa malam' : (def.shells ?? SHELLS)+' peluru')+'.</p>'+weather('Sasaran',def.grid+' · '+def.place)+weather('Permintaan',def.request)+weather('Jarak pandang','Kabut rapat')+weather('Angin',playing?'Dari '+mission.wind.from+' · '+mission.wind.strength+' · bisa berubah':'Diumumkan di pos, bisa berubah')+'<div class="station-legend">Peluru</div>'+shellHelp+'<div class="dialog-actions">'+(playing?primary('dismiss','Kembali'):primary('start',icon('play')+'Mulai misi '+def.number))+'</div>';
    }
    if (kind === 'settings') html='<label class="setting">Volume audio <input type="range" id="volume" min="0" max="100" value="'+Math.round(prefs.volume*100)+'"></label><label class="setting">Bisukan audio <input type="checkbox" id="mute" '+(prefs.muted?'checked':'')+'></label><label class="setting">Kurangi gerakan kamera <input type="checkbox" id="reduced" '+(prefs.reducedMotion?'checked':'')+'></label><p>Subtitle dan transkrip radio selalu aktif.</p><div class="dialog-actions">'+primary('dismiss',playing?'Lanjutkan':'Selesai')+'</div>';
    if (kind === 'pause') html='<p>Waktu misi dan audio berhenti. Posisi operator serta catatan peta tersimpan selama sesi ini.</p><div class="dialog-actions">'+primary('dismiss','Lanjutkan')+secondary('guide','Panduan')+secondary('aim','Panduan bidik')+secondary('brief','Berkas misi')+secondary('restart','Mulai ulang')+secondary('home','Menu utama')+'</div>';
    if (kind === 'restart') html='<p>'+(night?'Seluruh malam diulang dari misi 01. ':'')+'Catatan, pilihan panel, dan pesan dari percobaan ini akan dihapus.</p><div class="dialog-actions">'+primary('start','Mulai ulang')+secondary('pause','Kembali')+'</div>';
    if (kind === 'summary') {
      const last = mission.shots[mission.shots.length-1];
      const next = missions[missions.indexOf(mission.base)+1];
      const story = mission.phase==='won' ? mission.outcome.win : mission.lossText ? mission.lossText.story : mission.failed ? 'Peluru tajam jatuh di dekat kawan. Pengamat menghentikan tembakan.' : 'Persediaan peluru habis sebelum tugas selesai.';
      const toll = night ? night.toll : mission.toll, lethalShots = night ? night.toll.godam : mission.shots.filter(s=>shellTypes[s.shell].lethal).length;
      const onward = nextCall();
      const letter = toll.civil ? 'Dari '+toll.sites.join(' dan ')+': “Kami tidak tahu siapa yang menembak. Kami hanya tahu siapa yang tidak bangun pagi ini.”'
        : toll.enemy ? (night ? toll.enemy+' prajurit musuh tidak pulang malam ini. Mereka juga punya nama.' : 'Di '+(toll.crewPlace ?? 'bukit timur')+', '+toll.enemy+' '+(toll.crewWord ?? 'awak meriam')+' tidak pulang. Mereka juga punya nama.')
        : lethalShots ? 'Peluru ledakmu tidak mengenai siapa pun. Malam ini kamu beruntung.'
        : 'Tidak ada yang mati oleh turret ini malam ini.';
      const price = '<div class="toll'+(toll.civil?' grave':'')+'"><b>HARGA MALAM INI</b>'+weather('Warga tewas',toll.civil)+weather('Awak musuh tewas',toll.enemy)+weather('Godam ditembakkan',lethalShots)+'<p>'+letter+'</p></div>';
      html='<p>'+story+'</p>'+price+weather('Misi',mission.def.number+' · '+mission.def.title)+(mission.convoy?weather('Truk selamat',(mission.phase==='won'?mission.convoy.trucks:0)+' dari '+mission.def.trucks):'')+weather('Peluru dipakai',mission.shots.length+' dari '+mission.stock0)+(night?weather('Sisa peluru malam ini',night.stock)+weather('Jam',nightClock()):'')+(last?weather('Tembakan terakhir',last.shell+' · '+bearing(last.az)+' · '+degrees(last.el)+' · isian '+last.charge):'')+weather('Waktu aktif',clockText(mission.elapsed))+'<div class="station-legend">Pesan terakhir pengamat</div><p>“'+mission.log[mission.log.length-1].text+'”</p>'+(night ? '<div class="dialog-actions">'+(onward?primary('next','Panggilan berikutnya'):primary('dawn','Laporan fajar'))+secondary('home','Akhiri malam')+'</div>' : '')+'<div class="dialog-actions"'+(night?' style="display:none"':'')+'>'+(mission.phase==='won'&&next?primary('next','Misi berikutnya'):'')+(mission.phase==='won'&&next?secondary('home','Menu utama'):primary('home','Menu utama'))+secondary('start','Main lagi')+'</div>';
    }
    if (kind === 'dawn') {
      const wins = night.results.filter(r=>r.won).length, toll = night.toll;
      const rows = missions.map(m => {
        const r = night.results.find(r=>r.def===m);
        return weather('Misi '+m.number+' · '+m.title, r ? (r.won?'Selesai':'Gagal')+' · '+r.used+' peluru'+(r.trucks===null?'':' · '+r.trucks+' truk tiba') : 'Tidak terjawab');
      }).join('');
      const verdict = wins===missions.length && !toll.civil ? 'Greyford bertahan sampai pagi, dan tidak ada warga yang membayar untuk itu.'
        : wins===missions.length ? 'Greyford bertahan sampai pagi. Harganya dibayar orang lain.'
        : wins>=2 ? 'Sebagian permintaan terjawab. Sisanya menunggu jawaban yang tidak datang.'
        : 'Radio memanggil sepanjang malam. Turret hampir tidak menjawab.';
      const end = night.dawn ? 'Fajar datang sebelum semua panggilan terjawab.' : night.results.length<missions.length ? 'Peluru habis sebelum malam selesai.' : 'Malam berakhir setelah panggilan terakhir.';
      html = '<p>'+verdict+' '+end+'</p>'+rows+
        '<div class="toll'+(toll.civil?' grave':'')+'"><b>HARGA MALAM INI</b>'+weather('Warga tewas',toll.civil)+weather('Awak musuh tewas',toll.enemy)+weather('Godam ditembakkan',toll.godam)+'</div>'+
        weather('Misi selesai',wins+' dari '+missions.length)+weather('Peluru tersisa',night.stock+' dari '+NIGHT.stock)+weather('Jam',nightClock())+
        '<div class="dialog-actions">'+primary('night','Ulangi malam')+secondary('home','Menu utama')+'</div>';
    }
    if (kind==='log') fillLog(); else $('#dialog-content').innerHTML = html;
    if (!dialog.open) dialog.showModal();
    const target = $('#dialog-content .primary') || $('#dialog-content input') || $('#dialog .icon-button');
    target?.focus({preventScroll:true});
  }

  function closeModal(resume = true) {
    if (!dialog.open) return;
    dialog.close();
    modal = '';
    if (resume && playing && !document.hidden) pauseWorld(false);
    if (logFocus?.isConnected) logFocus.focus({preventScroll:true});
    logFocus = null;
  }

  function choose(def) {
    if (!def) return;
    selected = def;
    $('#home-number').textContent = 'MISI '+def.number;
    $('#home-title').textContent = def.title;
    $('#home-grid').textContent = def.grid;
  }

  function handleAction(a) {
    if (a==='sound') { sound.unlock(); prefs.muted=!prefs.muted;syncPreferences();return; }
    if (a==='night' || (a==='start' && night)) { night = newNight(); choose(missions[0]); return start(); }
    if (a==='start') return start();
    if (a==='home') return goHome();
    if (a==='dismiss') return closeModal();
    if (a==='next') { choose(missions[missions.indexOf(mission.base)+1]); return start(); }
    if (['settings','pause','guide','brief','log','summary','restart','aim','dawn'].includes(a)) return openModal(a);
    if (a==='close-caption') { $('#radio-caption').hidden = true; return; }
    if (a==='seat') return visit('seat');
    if (a.startsWith('to-')) return visit(a.slice(3));
    if (a==='receive') return receive();
    if (a==='shoot') return autoPull();
    if (a==='record') return stamp();
    if (a==='photo') return askPhoto();
    if (a==='breech') return breech();
    if (a==='ram') return ram();
    if (a==='arm') return arm();
    if (a==='fix') return fix();
    if (a==='bag') return addBag();
    if (a==='unload') return unload();
    if (a==='replay' && mission.log.length) {
      const {keys,text,label} = mission.log[mission.log.length-1];
      sound.unlock();sound.speak(keys);
      showCaption('Pos Greyford',label,text);
    }
  }
  document.addEventListener('click', e=>{
    const btn=e.target.closest('button');
    if (!btn || btn.disabled) return;
    if(btn.dataset.action==='shoot' && e.detail>0 && performance.now()<ignoreLeverClick) return;
    if (btn.dataset.action) handleAction(btn.dataset.action);
    if (btn.dataset.station) visit(btn.dataset.station);
    if (btn.dataset.mission && !playing) { choose(missions.find(m=>m.id===btn.dataset.mission)); openModal('brief'); }
    if (btn.dataset.field) setLoad(btn.dataset.field,btn.dataset.value);
    // Enter/Spasi pada tombol engkol: satu ketukan 0,1°.
    if (btn.dataset.crank && e.detail===0 && canEdit()) crank[btn.dataset.crank].backlog += Number(btn.dataset.dir)*.1;
  });
  dialog.addEventListener('cancel',e=>{e.preventDefault();closeModal();});
  dialog.addEventListener('input',e=>{
    if (e.target.id==='volume') prefs.volume=Number(e.target.value)/100;
    if (e.target.id==='mute') prefs.muted=e.target.checked;
    if (e.target.id==='reduced') prefs.reducedMotion=e.target.checked;
    syncPreferences();
  });
  document.addEventListener('keydown',e=>{
    if (!playing || modal || e.ctrlKey || e.metaKey || e.altKey) return;
    const stations={'1':'radio','2':'panel','3':'map','4':'loader'};
    if (stations[e.key]) {e.preventDefault();visit(stations[e.key]);return;}
    if (e.key==='Escape') {e.preventDefault();mission.view==='seat'?openModal('pause'):visit('seat');return;}
    const key = e.key.toLowerCase(), axis = e.target.dataset?.dial;
    const turn = (mission.view==='panel' && {a:['az',-1], d:['az',1], s:['el',-1], w:['el',1]}[key]) ||
      (axis && {arrowright:[axis,1], arrowup:[axis,1], arrowleft:[axis,-1], arrowdown:[axis,-1]}[key]);
    if (turn) {e.preventDefault();if (!e.repeat) startCrank(turn[0],turn[1],'key:'+key);return;}
    if (!e.key.startsWith('Arrow')) return;
    const sign=['ArrowLeft','ArrowUp'].includes(e.key)?-1:1;
    if (mission.view==='seat') {
      e.preventDefault();
      if (['ArrowLeft','ArrowRight'].includes(e.key)) look.x=Math.max(-1,Math.min(1,look.x+sign*.24));
      else look.y=Math.max(-1,Math.min(1,look.y+sign*.24));
      scene.look(look.x,look.y);return;
    }
    const field=e.target.dataset.field;
    if (!field || !canEdit()) return;
    e.preventDefault();
    const group=[...document.querySelectorAll('[data-field="'+field+'"]')];
    const next=group[(group.indexOf(e.target)+sign+group.length)%group.length];
    setLoad(field,next.dataset.value);
  });
  document.addEventListener('keyup',e=>stopCrank('key:'+e.key.toLowerCase()));
  window.addEventListener('blur',()=>stopCrank());
  const canvas=$('#interior');
  const space=$('#space');
  space.addEventListener('input',e=>{
    if(e.target.id==='plot-bearing') movePlot(e.target.valueAsNumber,mission.plot.range);
    if(e.target.id==='plot-range') movePlot(mission.plot.bearing,e.target.valueAsNumber);
  });

  function plotAt(event,sheet) {
    const box=sheet.getBoundingClientRect();
    const aim=ballistics.polar((event.clientX-box.left)*700/box.width,(event.clientY-box.top)*480/box.height);
    movePlot(aim.bearing,aim.range);
  }

  const dialAngle = (event,dial) => {
    const box=dial.getBoundingClientRect();
    return Math.atan2(event.clientY-box.top-box.height/2,event.clientX-box.left-box.width/2)*180/Math.PI;
  };

  space.addEventListener('pointerdown',e=>{
    if(e.button!==0 || !e.isPrimary || paused || modal) return;
    const sheet=e.target.closest('.map-sheet');
    if(sheet && canEdit()) {
      measuring={id:e.pointerId,sheet};
      space.setPointerCapture(e.pointerId);plotAt(e,sheet);e.preventDefault();
      return;
    }
    const dial=e.target.closest('[data-dial]');
    if(dial && canEdit()) {
      turning={id:e.pointerId,dial,axis:dial.dataset.dial,angle:dialAngle(e,dial)};
      space.setPointerCapture(e.pointerId);dial.focus({preventScroll:true});e.preventDefault();
      return;
    }
    const handle=e.target.closest('[data-crank]');
    if(handle && canEdit()) {
      startCrank(handle.dataset.crank,Number(handle.dataset.dir),'ptr:'+e.pointerId);
      space.setPointerCapture(e.pointerId);e.preventDefault();
      return;
    }
    const widget=e.target.closest('[data-action="shoot"]');
    if(!ready() || lever.mode!=='idle') return;
    const physical=e.target===canvas && scene.onLever(e.clientX,e.clientY);
    if(!physical && !widget) return;
    lever.mode='drag';
    lever.pointer={id:e.pointerId,x:e.clientX,y:e.clientY,physical,moved:false};
    space.setPointerCapture(e.pointerId);
    if(widget) widget.focus({preventScroll:true});
    sound.effect('click');e.preventDefault();
  });

  function draggedAngle(dy) {
    const start=scene.leverScreen(0), end=scene.leverScreen(1);
    if(!start || !end || end.y-start.y<25) return Math.max(0,Math.min(1,dy/95));
    if(dy>=end.y-start.y-2) return 1;
    if(dy<=0) return 0;
    let low=0,high=1;
    for(let i=0;i<8;i++) {
      const mid=(low+high)/2;
      if(scene.leverScreen(mid).y-start.y<dy) low=mid;else high=mid;
    }
    return (low+high)/2;
  }

  function followLever(e) {
    const p=lever.pointer;
    if(lever.mode!=='drag' || p?.id!==e.pointerId) return;
    const dy=e.clientY-p.y;
    if(Math.hypot(e.clientX-p.x,dy)>4) p.moved=true;
    if(!p.moved) return;
    const value=p.physical?draggedAngle(dy):Math.max(0,Math.min(1,dy/48));
    setLever(value);
    if(value>=1) {
      ignoreLeverClick=performance.now()+450;
      discharge();
    }
  }

  space.addEventListener('pointermove',e=>{
    if(measuring?.id===e.pointerId) plotAt(e,measuring.sheet);
    else if(turning?.id===e.pointerId) {
      const angle=dialAngle(e,turning.dial);
      // Memutar roda dengan seretan: satu putaran = dialStep derajat, dibatasi laju engkol.
      const c=crank[turning.axis];
      c.backlog=ballistics.clamp(c.backlog+(((angle-turning.angle+540)%360)-180)/360*dialStep[turning.axis],-1.5,1.5);
      turning.angle=angle;
    }
    else if(lever.mode==='drag') followLever(e);
    else if(e.target===canvas) canvas.style.cursor=ready() && scene.onLever(e.clientX,e.clientY)?'grab':'';
  });
  space.addEventListener('pointerup',e=>{
    if(measuring?.id===e.pointerId) {plotAt(e,measuring.sheet);measuring=null;}
    if(turning?.id===e.pointerId) turning=null;
    stopCrank('ptr:'+e.pointerId);
    const p=lever.pointer;
    if(lever.mode!=='drag' || p?.id!==e.pointerId) return;
    followLever(e);
    if(lever.mode!=='drag') return;
    ignoreLeverClick=performance.now()+450;
    if(!p.moved && !p.physical) {resetLever();autoPull();}
    else springBack();
  });
  function cancelPointer(e) {
    if(measuring?.id===e.pointerId) measuring=null;
    if(turning?.id===e.pointerId) turning=null;
    stopCrank('ptr:'+e.pointerId);
    if(lever.pointer?.id===e.pointerId) cancelPull();
  }
  space.addEventListener('pointercancel',cancelPointer);
  space.addEventListener('lostpointercapture',cancelPointer);
  canvas.addEventListener('pointerdown',e=>{
    if (mission.view!=='seat' || paused) return;
    drag={x:e.clientX,y:e.clientY,lookX:look.x,lookY:look.y,moved:false};
    canvas.setPointerCapture(e.pointerId);
  });
  canvas.addEventListener('pointermove',e=>{
    if (!drag) return;
    const dx=e.clientX-drag.x,dy=e.clientY-drag.y;
    if (Math.abs(dx)+Math.abs(dy)>5) drag.moved=true;
    if (!drag.moved) return;
    look.x=Math.max(-1,Math.min(1,drag.lookX-dx/(canvas.clientWidth*.27)));
    look.y=Math.max(-1,Math.min(1,drag.lookY-dy/(canvas.clientHeight*.4)));
    scene.look(look.x,look.y);
  });
  canvas.addEventListener('pointerup',e=>{
    if (!drag) return;
    const moved=drag.moved;drag=null;
    if (!moved) {const station=scene.pick(e.clientX,e.clientY);if(station)visit(station);}
  });
  canvas.addEventListener('pointercancel',()=>{drag=null;});
  document.addEventListener('visibilitychange',()=>{
    if (document.hidden && playing) {drag=null;openModal('pause');}
  });
  syncPreferences(false);
  sound.setPaused(true);
})();



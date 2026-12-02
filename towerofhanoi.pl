/*
  TOWER OF HANOI — single-file SWI-Prolog web game
  Run: swipl towerofhanoi.pl
  Open: http://localhost:8080/
  All authoritative game rules and state transitions are handled by Prolog.
*/

:- use_module(library(http/thread_httpd)).
:- use_module(library(http/http_dispatch)).
:- use_module(library(http/http_json)).
:- use_module(library(http/http_parameters)).
:- use_module(library(http/json)).
:- use_module(library(http/http_cors)).
:- use_module(library(process)).
:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(library(pairs)).
:- use_module(library(random)).
:- use_module(library(filesex)).
:- use_module(library(date)).

:- dynamic game_state/1.
:- dynamic server_started/0.

:- http_handler(root(.),              home_handler,       []).
:- http_handler(root(api/new),        new_handler,        [method(post)]).
:- http_handler(root(api/state),      state_handler,      [method(get)]).
:- http_handler(root(api/move),       move_handler,       [method(post)]).
:- http_handler(root(api/undo),       undo_handler,       [method(post)]).
:- http_handler(root(api/restart),    restart_handler,    [method(post)]).
:- http_handler(root(api/pause),      pause_handler,      [method(post)]).
:- http_handler(root(api/finish),     finish_handler,     [method(post)]).
:- http_handler(root(api/next),       next_handler,        [method(post)]).
:- http_handler(root(api/rank),       rank_handler,        [method(post)]).
:- http_handler(root(api/leaderboard),leaderboard_handler,[method(get)]).


port(8080).
score_file('towerofhanoi_scores.json').

mode(easy,      3, 1.50, sakura).
mode(hard,      5, 1.40, autumn).
mode(difficult, 7, 1.30, neon).
mode(nightmare, 9, 1.25, oni).

mode_info(Name, Discs, Par, Limit, Theme) :-
    mode(Name, Discs, Factor, Theme),
    Par is (1 << Discs) - 1,
    Limit is ceiling(Par * Factor).

start_server :-
    ( server_started -> true
    ; port(Port),
      catch(http_server(http_dispatch, [port(Port), workers(8)]), Error,
            (print_message(error, Error), fail)),
      assertz(server_started),
      format('~nTower of Hanoi server running at http://localhost:~w/~n', [Port]),
      maybe_open_browser(Port)
    ).

maybe_open_browser(Port) :-
    catch(
      ( current_prolog_flag(arch, Arch),
        ( sub_atom(Arch, _, _, _, win)
        -> process_create(path(cmd), ['/c', 'start', '', 'http://localhost:8080/'], [process(_)])
        ;  ( getenv('BROWSER', Browser)
           -> process_create(path(Browser), ['http://localhost:8080/'], [process(_)])
           ;  true )
        )
      ), _, true).

home_handler(_Request) :-
    html_document(HTML),
    format('Content-type: text/html; charset=utf-8~nCache-Control: no-store~n~n'),
    format('~s', [HTML]).

html_document(HTML) :-
HTML = "<!doctype html>
<html lang='en'>
<head>
<meta charset='utf-8'><meta name='viewport' content='width=device-width,initial-scale=1'>
<title>Tower of Hanoi — The Five Realms</title>
<style>
:root{--bg:#090b12;--panel:#121724;--line:#30394b;--ink:#f5f4ef;--muted:#aab3c3;--accent:#e8c77b;--good:#83d7b0;--bad:#ff7777}
*{box-sizing:border-box}body{margin:0;background:radial-gradient(ellipse at 50% 0,#1b2436 0,#090b12 65%);color:var(--ink);font:15px/1.5 system-ui,Segoe UI,sans-serif;min-height:100vh}
button,input,select{font:inherit}button{cursor:pointer;border:1px solid #59647a;border-radius:10px;background:#202a3b;color:var(--ink);padding:10px 16px;transition:.2s}button:hover{border-color:var(--accent);transform:translateY(-1px)}button.primary{background:linear-gradient(135deg,#a67b36,#e8c77b);color:#17130c;border:0;font-weight:800}button:disabled{opacity:.4;cursor:not-allowed;transform:none}
header{display:flex;justify-content:space-between;align-items:center;padding:16px 22px;border-bottom:1px solid #ffffff18;background:#080b12aa;position:sticky;top:0;z-index:5;backdrop-filter:blur(12px)}
.brand{font-weight:900;letter-spacing:.16em;font-size:13px}.brand span{color:var(--accent)}.gear{font-size:20px;padding:7px 12px}
main{max-width:1250px;margin:auto;padding:26px 20px 60px}.eyebrow{text-transform:uppercase;letter-spacing:.25em;color:var(--accent);font-size:11px;font-weight:800}
h1{font-size:clamp(30px,5vw,58px);line-height:1.04;margin:8px 0 12px}h2{font-size:27px;margin:8px 0}.sub{color:var(--muted);max-width:700px}.screen{display:none}.screen.active{display:block;animation:appear .45s ease}@keyframes appear{from{opacity:0;transform:translateY(8px)}to{opacity:1;transform:none}}
.modes{display:flex;min-height:510px;margin-top:28px;border:1px solid #ffffff20;border-radius:18px;overflow:hidden;background:#0c111b}
.mode-card{flex:1;min-width:0;position:relative;padding:22px 16px;display:flex;flex-direction:column;justify-content:space-between;overflow:hidden;transition:flex .55s cubic-bezier(.2,.8,.2,1),filter .4s;cursor:pointer;border-right:1px solid #ffffff20}
.mode-card:last-child{border:0}.mode-card.focus{flex:4.5;filter:none}.mode-card:not(.focus){filter:saturate(.65) brightness(.7)}
.mode-card h2{font-size:clamp(16px,2vw,28px);white-space:nowrap}.mode-card:not(.focus) .details,.mode-card:not(.focus) .demo-note{display:none}
.mode-card .details{color:#e7e7e7}.mode-card .details strong{color:white}.mode-card .mode-kicker{font-size:10px;letter-spacing:.2em;text-transform:uppercase;opacity:.8}
.mode-card .demo{height:245px;position:relative;border-radius:14px;background:#0003;overflow:hidden;display:flex;align-items:end;justify-content:space-around;padding:0 6%;border:1px solid #ffffff20}
.tower{height:74%;width:29%;position:relative;display:flex;flex-direction:column-reverse;align-items:center;justify-content:flex-start;padding-bottom:12px}
.tower:before{content:'';position:absolute;bottom:8px;width:5px;height:90%;background:linear-gradient(90deg,#a77d42,#f0d69b,#80552c);border-radius:8px}
.base{position:absolute;bottom:4px;width:100%;height:9px;border-radius:8px;background:#b58c55}
.disc{height:18px;border-radius:9px;z-index:1;margin-bottom:2px;box-shadow:inset 0 2px 4px #fff6,0 4px 7px #0007;position:relative}
.disc:after{content:'';position:absolute;inset:3px 8px;border-top:1px solid #ffffff70;border-radius:9px}
.realm-easy{background:linear-gradient(150deg,#314a43,#162a29)}.realm-hard{background:linear-gradient(150deg,#663c2d,#251b1a)}.realm-difficult{background:radial-gradient(ellipse at 50% 20%,#173d70,#080d20)}.realm-nightmare{background:radial-gradient(ellipse at 50% 20%,#702323,#180b13)}.realm-random{background:linear-gradient(150deg,#30254b,#101425)}
.realm-easy:after,.realm-hard:after,.realm-difficult:after,.realm-nightmare:after{content:'✦  ✧  ·  ✦';position:absolute;top:14px;left:12px;color:#ffffff70;letter-spacing:1.3em;pointer-events:none}
.realm-random .question{font-size:100px;font-weight:900;color:var(--accent);animation:pulse 1.7s infinite;text-align:center;width:100%}@keyframes pulse{50%{transform:scale(1.1);opacity:.65}}
.mode-card .select-hint{font-size:11px;color:#ffffff9c;margin-top:12px}.demo-note{font-size:11px;color:#ffffffa8}
.preview-toggle{display:flex;align-items:center;gap:8px;font-size:12px;margin-top:10px}.preview-toggle input{accent-color:var(--accent)}
.panel{background:#111827;border:1px solid #ffffff20;border-radius:16px;padding:22px;margin:18px 0}.row{display:flex;gap:12px;flex-wrap:wrap;align-items:center}.field{display:flex;flex-direction:column;gap:6px;margin:12px 0;flex:1;min-width:180px}.field label{font-size:12px;color:var(--muted)}input,select{width:100%;padding:12px;border-radius:9px;border:1px solid #48536a;background:#0b111c;color:white;outline:none}input:focus,select:focus{border-color:var(--accent)}
.players{display:grid;grid-template-columns:repeat(auto-fit,minmax(190px,1fr));gap:10px}.actions{display:flex;gap:10px;flex-wrap:wrap;margin-top:20px}
.metrics{display:grid;grid-template-columns:repeat(4,1fr);gap:10px;margin:18px 0}.metric{background:#141c2b;border:1px solid #ffffff18;padding:12px;border-radius:12px}.metric small{color:var(--muted);display:block}.metric strong{font-size:22px;font-variant-numeric:tabular-nums}
.board{display:grid;grid-template-columns:repeat(3,1fr);gap:12px;min-height:340px}.peg{position:relative;min-height:300px;border:1px solid #ffffff22;border-radius:14px;background:linear-gradient(180deg,#ffffff05,#ffffff0c);display:flex;flex-direction:column-reverse;align-items:center;justify-content:flex-start;padding:24px 5px 24px;cursor:pointer;transition:.2s}.peg.selected{border-color:var(--accent);background:#e8c77b12}.peg:before{content:'';position:absolute;bottom:22px;width:7px;height:76%;background:linear-gradient(90deg,#815d37,#f2d59b,#815d37);border-radius:8px}.peg:after{content:'';position:absolute;bottom:16px;width:88%;height:12px;background:linear-gradient(#d7b67c,#74502c);border-radius:8px}
.peg-label{position:absolute;top:10px;color:#aab3c3;font-size:11px;letter-spacing:.15em;z-index:2}.game-disc{height:25px;z-index:1;border-radius:12px;margin:1px 0;box-shadow:inset 0 2px 4px #fff8,0 5px 8px #0009;cursor:grab;transition:transform .22s}.game-disc:hover{filter:brightness(1.2)}.theme-easy .game-disc{background:linear-gradient(90deg,#8b5633,#d6a16b,#744325)}.theme-hard .game-disc{background:linear-gradient(90deg,#612d22,#b45d3b,#54231e);border:2px solid #d6b45e}.theme-difficult .game-disc{background:linear-gradient(90deg,#075e9c,#37dfff,#084b83);box-shadow:0 0 14px #1adfff,inset 0 0 6px white}.theme-nightmare .game-disc{background:linear-gradient(90deg,#251c27,#7a302d,#21131b);border:1px solid #ff774b;box-shadow:0 0 12px #f34a28}
.status{color:var(--muted);min-height:25px}.over{color:#ff8b76;font-weight:900}.turn{color:var(--accent);font-weight:800}.modal{position:fixed;inset:0;background:#03060ddd;display:none;place-items:center;z-index:20;padding:18px}.modal.show{display:grid}.modal-card{max-width:480px;width:100%;background:#141c2b;border:1px solid #ffffff30;border-radius:18px;padding:24px;box-shadow:0 30px 90px #000}.modal-card h2{margin-top:0}.setting-line{display:flex;justify-content:space-between;gap:14px;align-items:center;margin:13px 0}.setting-line input[type=range]{max-width:190px}.setting-line input[type=checkbox]{width:auto}
table{width:100%;border-collapse:collapse;margin-top:14px}td,th{text-align:left;padding:11px;border-bottom:1px solid #ffffff1b}th{color:var(--accent);font-size:12px}.winner{text-align:center;padding:25px}.winner .trophy{font-size:68px;animation:bounce 1.2s infinite alternate}@keyframes bounce{to{transform:translateY(-12px) rotate(5deg)}}.hidden{display:none!important}
#particles{position:fixed;inset:0;pointer-events:none;z-index:10;overflow:hidden}.particle{position:absolute;top:-20px;animation:fall linear forwards;opacity:.9}@keyframes fall{to{transform:translateY(110vh) rotate(720deg);opacity:0}}
@media(max-width:760px){main{padding:20px 12px}.modes{flex-direction:column;min-height:0}.mode-card{min-height:86px;flex:none;border-right:0;border-bottom:1px solid #ffffff20}.mode-card.focus{flex:none;min-height:440px}.mode-card:not(.focus) h2{font-size:18px}.mode-card:not(.focus) .mode-kicker{display:none}.mode-card:not(.focus) .details,.mode-card:not(.focus) .demo-note{display:none}.metrics{grid-template-columns:repeat(2,1fr)}.board{min-height:280px;gap:5px}.peg{min-height:270px}.game-disc{height:20px}.peg:before{height:72%}}
@media(max-width:420px){header{padding:12px}.brand{font-size:11px}.metrics{gap:6px}.metric strong{font-size:18px}.panel{padding:14px}}
</style></head>
<body>
<header><div class='brand'>THE FIVE REALMS <span>✦</span> TOWER OF HANOI</div><button class='gear' onclick='openSettings()' aria-label='Settings'>⚙</button></header>
<div id='particles'></div>
<main>
<section id='modeScreen' class='screen active'>
<div class='eyebrow'>A Japanese puzzle journey</div><h1>Choose your realm.</h1><p class='sub'>Five challenges. One timeless puzzle. Hover or tap a realm to preview its atmosphere, then select your challenge.</p>
<div class='modes' id='modeCards'>
<div class='mode-card realm-easy focus' data-mode='easy' onclick='modeTap(this)'><div><div class='mode-kicker'>01 · Spring</div><h2>Easy</h2><div class='demo'><div class='tower' id='demo-easy-a'><div class='base'></div></div><div class='tower' id='demo-easy-b'><div class='base'></div></div><div class='tower' id='demo-easy-c'><div class='base'></div></div></div><div class='details'><p>Spring sakura garden · Wooden discs</p><strong>3 discs · Par 7 · Limit 11</strong></div><label class='preview-toggle'><input type='checkbox' onchange='togglePreviewSound(this)'> Preview sound</label></div><div class='demo-note'>Calm, graceful and welcoming.</div><div class='select-hint'>TAP / CLICK TO SELECT</div></div>
<div class='mode-card realm-hard' data-mode='hard' onclick='modeTap(this)'><div><div class='mode-kicker'>02 · Autumn</div><h2>Hard</h2><div class='demo'><div class='tower' id='demo-hard-a'><div class='base'></div></div><div class='tower' id='demo-hard-b'><div class='base'></div></div><div class='tower' id='demo-hard-c'><div class='base'></div></div></div><div class='details'><p>Autumn temple · Lacquer and gold</p><strong>5 discs · Par 31 · Limit 44</strong></div><label class='preview-toggle'><input type='checkbox' onchange='togglePreviewSound(this)'> Preview sound</label></div><div class='demo-note'>A measured test of patience.</div><div class='select-hint'>TAP / CLICK TO SELECT</div></div>
<div class='mode-card realm-difficult' data-mode='difficult' onclick='modeTap(this)'><div><div class='mode-kicker'>03 · Neon Tokyo</div><h2>Difficult</h2><div class='demo'><div class='tower' id='demo-difficult-a'><div class='base'></div></div><div class='tower' id='demo-difficult-b'><div class='base'></div></div><div class='tower' id='demo-difficult-c'><div class='base'></div></div></div><div class='details'><p>Night Tokyo · Neon and lanterns</p><strong>7 discs · Par 127 · Limit 166</strong></div><label class='preview-toggle'><input type='checkbox' onchange='togglePreviewSound(this)'> Preview sound</label></div><div class='demo-note'>Precision beneath the city lights.</div><div class='select-hint'>TAP / CLICK TO SELECT</div></div>
<div class='mode-card realm-nightmare' data-mode='nightmare' onclick='modeTap(this)'><div><div class='mode-kicker'>04 · Oni realm</div><h2>Nightmare</h2><div class='demo'><div class='tower' id='demo-nightmare-a'><div class='base'></div></div><div class='tower' id='demo-nightmare-b'><div class='base'></div></div><div class='tower' id='demo-nightmare-c'><div class='base'></div></div></div><div class='details'><p>Oni realm · Obsidian and embers</p><strong>9 discs · Par 511 · Limit 639</strong></div><label class='preview-toggle'><input type='checkbox' onchange='togglePreviewSound(this)'> Preview sound</label></div><div class='demo-note'>A long journey through the dark.</div><div class='select-hint'>TAP / CLICK TO SELECT</div></div>
<div class='mode-card realm-random' data-mode='random' onclick='modeTap(this)'><div><div class='mode-kicker'>05 · Unknown</div><h2>Random Mode</h2><div class='demo'><div class='question'>?</div></div><div class='details'><p>The realm is concealed until your game begins.</p><strong>Surprise challenge</strong></div></div><div class='demo-note'>A mystery awaits.</div><div class='select-hint'>TAP / CLICK TO SELECT</div></div>
</div>
</section>
<section id='nameScreen' class='screen'><div class='eyebrow'>The challengers</div><h1>Who will play?</h1><p class='sub' id='chosenModeText'></p><div class='panel'><div class='row'><div class='field'><label>Game type</label><select id='playType' onchange='renderPlayers()'><option value='single'>Single Player</option><option value='multi'>Multiplayer</option></select></div><div class='field' id='countWrap'><label>Number of players</label><select id='playerCount' onchange='renderPlayers()'><option>2</option><option>3</option><option>4</option></select></div></div><div class='players' id='playerFields'></div><div class='actions'><button onclick='showScreen(\"modeScreen\")'>Back</button><button class='primary' onclick='submitPlayers()'>Continue →</button></div></div></section>
<section id='basisScreen' class='screen'><div class='eyebrow'>The rules of victory</div><h1>Choose the basis.</h1><p class='sub'>How should the winner be decided?</p><div class='panel'><div class='field'><label>Scoring basis</label><select id='basis'><option value='fewest'>Fewest Moves</option><option value='fastest'>Fastest Time</option><option value='random'>Random (revealed at start)</option></select></div><p class='sub'>All players solve the same number of discs. The selected basis decides the ranking; exact equal scores are ties.</p><div class='actions'><button onclick='showScreen(\"nameScreen\")'>Back</button><button class='primary' onclick='beginGame()'>Reveal & Play →</button></div></div></section>
<section id='passScreen' class='screen'><div class='winner'><div class='eyebrow'>Player handoff</div><div class='trophy'>🎴</div><h1 id='passTitle'>Pass the mouse</h1><p class='sub' id='passSub'></p><button class='primary' onclick='startTurn()'>I'm ready</button></div></section>
<section id='gameScreen' class='screen'><div class='eyebrow' id='gameEyebrow'>The challenge</div><h1 id='gameTitle'>Tower of Hanoi</h1><p class='sub' id='turnLine'></p>
<div class='metrics'><div class='metric'><small>Moves</small><strong id='moves'>0</strong></div><div class='metric'><small>Par</small><strong id='par'>7</strong></div><div class='metric'><small>Soft limit</small><strong id='limit'>11</strong></div><div class='metric'><small>Time</small><strong id='timer'>00:00</strong></div></div>
<div id='limitStatus' class='status'>Solve the puzzle by moving every disc to the third tower.</div>
<div class='board theme-easy' id='board'><div class='peg' data-peg='0' onclick='pegClick(0)'><span class='peg-label'>TOWER I</span></div><div class='peg' data-peg='1' onclick='pegClick(1)'><span class='peg-label'>TOWER II</span></div><div class='peg' data-peg='2' onclick='pegClick(2)'><span class='peg-label'>TOWER III</span></div></div>
<div class='actions' id='gameActions'><button onclick='undoMove()' id='undoBtn'>↶ Undo</button><button onclick='restartGame()' id='restartBtn'>↻ Restart</button><button onclick='pauseGame()' id='pauseBtn'>Ⅱ Pause</button><button onclick='showSettings()'>⚙ Settings</button></div>
<p class='status' id='gameStatus'>Select a tower with a disc, then select its destination.</p></section>
<section id='resultScreen' class='screen'><div class='winner'><div class='trophy' id='resultIcon'>🏆</div><div class='eyebrow'>The journey is complete</div><h1 id='resultTitle'>Well played!</h1><p class='sub' id='resultSub'></p><div id='singleResult'></div><div id='multiResult'></div><div class='actions' style='justify-content:center'><button onclick='showLeaderboard()'>Best scores</button><button class='primary' onclick='location.reload()'>Return to realms</button></div></div></section>
<section id='leaderScreen' class='screen'><div class='eyebrow'>Hall of legends</div><h1>Best scores</h1><div class='panel'><div class='field'><label>Realm</label><select id='leaderMode' onchange='loadLeaderboard()'><option value='easy'>Easy</option><option value='hard'>Hard</option><option value='difficult'>Difficult</option><option value='nightmare'>Nightmare</option></select></div><div id='leaderData'></div><button onclick='showScreen(\"resultScreen\")'>Back</button></div></section>
</main>
<div class='modal' id='settingsModal'><div class='modal-card'><h2>⚙ Settings</h2><div class='setting-line'><label>Master volume</label><input id='masterVol' type='range' min='0' max='1' step='.05' value='.8' oninput='saveSettings()'></div><div class='setting-line'><label>Music volume</label><input id='musicVol' type='range' min='0' max='1' step='.05' value='.35' oninput='saveSettings()'></div><div class='setting-line'><label>Sound effects</label><input id='sfxVol' type='range' min='0' max='1' step='.05' value='.7' oninput='saveSettings()'></div><div class='setting-line'><label>Mute</label><input id='mute' type='checkbox' onchange='saveSettings()'></div><div class='setting-line'><label>Animation effects</label><input id='effects' type='checkbox' checked onchange='saveSettings()'></div><div class='actions'><button onclick='closeSettings()'>Close</button></div></div></div>
<div class='modal' id='pauseModal'><div class='modal-card'><h2>Game paused</h2><p class='sub'>Take a moment. Your current game is safe.</p><button class='primary' onclick='resumeGame()'>Resume</button></div></div>
<script>
'use strict';
const $=id=>document.getElementById(id);
const modes={easy:{n:3,par:7,limit:11,theme:'easy'},hard:{n:5,par:31,limit:44,theme:'hard'},difficult:{n:7,par:127,limit:166,theme:'difficult'},nightmare:{n:9,par:511,limit:639,theme:'nightmare'}};
let selectedMode='easy',actualMode='easy',players=[],playerIndex=0,playType='single',basis='fewest',session=null,selectedPeg=null,turnStarted=0,timerHandle=null,elapsed=0,paused=false,previewSound=false,previewJobs={},audioCtx=null,settings={master:.8,music:.35,sfx:.7,mute:false,effects:true};
let currentTowers=[[3,2,1],[],[]],musicNodes=[];
const api=async(path,method='GET',body=null)=>{const r=await fetch('/api/'+path,{method,headers:{'Content-Type':'application/json'},body:body?JSON.stringify(body):null});const j=await r.json();if(!r.ok||j.error)throw new Error(j.error||'Request failed');return j};
function showScreen(id){document.querySelectorAll('.screen').forEach(s=>s.classList.remove('active'));$(id).classList.add('active');}
function modeTap(card){const mode=card.dataset.mode;if(card.classList.contains('focus')){selectedMode=mode;prepareNames();return}document.querySelectorAll('.mode-card').forEach(c=>c.classList.remove('focus'));card.classList.add('focus');runPreview(mode)}
document.querySelectorAll('.mode-card').forEach(c=>{c.addEventListener('mouseenter',()=>{if(innerWidth>760){document.querySelectorAll('.mode-card').forEach(x=>x.classList.remove('focus'));c.classList.add('focus');runPreview(c.dataset.mode)}})});
function prepareNames(){stopPreviews();$('chosenModeText').textContent=selectedMode==='random'?'Random Mode: the realm will be revealed when play begins.':selectedMode.toUpperCase()+' · '+modes[selectedMode].n+' discs';renderPlayers();showScreen('nameScreen')}
function renderPlayers(){playType=$('playType').value;const count=playType==='single'?1:Number($('playerCount').value);$('countWrap').classList.toggle('hidden',playType==='single');$('playerFields').innerHTML='';for(let i=0;i<count;i++){const d=document.createElement('div');d.className='field';d.innerHTML='<label>Player '+(i+1)+' name</label><input maxlength=\"24\" autocomplete=\"off\" placeholder=\"Enter player name\">';$('playerFields').appendChild(d)}}
function submitPlayers(){const names=[...$('playerFields').querySelectorAll('input')].map(x=>x.value.trim());if(names.some(x=>!x)){alert('Please enter a name for every player.');return}players=names;playType=names.length===1?'single':'multi';showScreen('basisScreen')}
async function beginGame(){basis=$('basis').value;actualMode=selectedMode;try{session=await api('new','POST',{mode:selectedMode,players,play_type:playType,basis});actualMode=session.mode;basis=session.basis;playerIndex=0;showScreen('gameScreen');$('gameTitle').textContent=actualMode.toUpperCase()+' REALM';$('gameEyebrow').textContent=selectedMode==='random'?'THE MYSTERY IS REVEALED':'THE CHALLENGE';$('turnLine').textContent='Basis: '+(basis==='fewest'?'Fewest Moves':'Fastest Time')+' · '+players[0]+' begins';$('par').textContent=session.par;$('limit').textContent=session.limit;$('board').className='board theme-'+actualMode;renderBoard(session.towers);if(playType==='multi'){$('undoBtn').classList.add('hidden');$('restartBtn').classList.add('hidden')}else{$('undoBtn').classList.remove('hidden');$('restartBtn').classList.remove('hidden')}startTurn();}catch(e){alert(e.message)}}
function startTurn(){showScreen('gameScreen');turnStarted=Date.now();elapsed=0;paused=false;clearInterval(timerHandle);timerHandle=setInterval(updateTimer,250);updateTimer();renderBoard(session.towers);$('turnLine').textContent=(playType==='multi'?'Player '+(playerIndex+1)+' of '+players.length+': ':'')+players[playerIndex]+' · '+(basis==='fewest'?'Fewest Moves':'Fastest Time');$('gameStatus').textContent='Select a tower with a disc, then select its destination.'}
function updateTimer(){if(!paused){elapsed=Math.floor((Date.now()-turnStarted)/1000);$('timer').textContent=fmt(elapsed)}}
function fmt(s){return String(Math.floor(s/60)).padStart(2,'0')+':'+String(s%60).padStart(2,'0')}
function renderBoard(towers){currentTowers=towers;document.querySelectorAll('.peg').forEach((peg,i)=>{peg.querySelectorAll('.game-disc').forEach(x=>x.remove());const arr=towers[i];arr.forEach((size,idx)=>{const disc=document.createElement('div');disc.className='game-disc';disc.style.width=(34+size*6)+'%';disc.dataset.size=size;disc.draggable=true;disc.addEventListener('dragstart',e=>{if(size!==arr[arr.length-1]){e.preventDefault();return}selectedPeg=i;e.dataTransfer.setData('text/plain',String(i))});peg.appendChild(disc)});peg.ondragover=e=>e.preventDefault();peg.ondrop=e=>{e.preventDefault();const from=Number(e.dataTransfer.getData('text/plain'));doMove(from,i)}});$('moves').textContent=session.moves;$('limitStatus').innerHTML=session.moves>session.limit?'<span class=\"over\">OVER LIMIT</span> · Keep going; the puzzle does not end at the soft limit.':'Solve the puzzle by moving every disc to the third tower.';selectedPeg=null;document.querySelectorAll('.peg').forEach(x=>x.classList.remove('selected'))}
function pegClick(i){if(selectedPeg===null){if(!currentTowers[i].length){$('gameStatus').textContent='Choose a tower that has a disc.';sound('error');return}selectedPeg=i;document.querySelectorAll('.peg').forEach((x,j)=>x.classList.toggle('selected',j===i));}else{const from=selectedPeg;selectedPeg=null;doMove(from,i)}}
async function doMove(from,to){if(from===to){selectedPeg=null;document.querySelectorAll('.peg').forEach(x=>x.classList.remove('selected'));return}sound('lift');try{const result=await api('move','POST',{from,to});await animateTransfer(from,to);session=result;renderBoard(result.towers);sound('drop');burst(to);if(result.complete){clearInterval(timerHandle);stopMusic();await finishTurn(result)}else $('gameStatus').textContent='Move accepted.'}catch(e){sound('error');const peg=document.querySelectorAll('.peg')[from];peg.animate([{transform:'translateX(0)'},{transform:'translateX(-7px)'},{transform:'translateX(7px)'},{transform:'translateX(0)'}],{duration:250});$('gameStatus').textContent=e.message;selectedPeg=null;document.querySelectorAll('.peg').forEach(x=>x.classList.remove('selected'))}}
function animateTransfer(from,to){return new Promise(resolve=>{if(!settings.effects){resolve();return}const pegs=document.querySelectorAll('.peg'),a=pegs[from].getBoundingClientRect(),b=pegs[to].getBoundingClientRect();const ghost=document.createElement('div');ghost.className='game-disc';ghost.style.position='fixed';ghost.style.zIndex=30;ghost.style.width='70px';ghost.style.height='24px';ghost.style.left=(a.left+a.width/2-35)+'px';ghost.style.top=(a.top+40)+'px';ghost.style.background='linear-gradient(90deg,#8b5633,#e8c77b,#744325)';document.body.appendChild(ghost);const x=b.left+b.width/2-35-a.left-a.width/2+35,y=b.top+60-(a.top+40);ghost.animate([{transform:'translate(0,0)'},{transform:'translate(0,-100px)'},{transform:'translate('+x+'px,-100px)'},{transform:'translate('+x+'px,'+y+'px)'}],{duration:520,easing:'ease-in-out'}).onfinish=()=>{ghost.remove();resolve()}})}
async function finishTurn(result){if(playType==='single'){const rating=result.moves<=result.par?3:result.moves<=result.limit?2:1;await api('finish','POST',{name:players[0],mode:actualMode,moves:result.moves,seconds:elapsed,basis,rating});showResults([{name:players[0],moves:result.moves,seconds:elapsed,rating}],false);return}const completed={name:players[playerIndex],moves:result.moves,seconds:elapsed,rating:result.moves<=result.par?3:result.moves<=result.limit?2:1};await api('finish','POST',{...completed,mode:actualMode,basis});session.completed=session.completed||[];session.completed.push(completed);playerIndex++;if(playerIndex<players.length){const done=session.completed;session=await api('next','POST',{});session.completed=done;showScreen('passScreen');$('passTitle').textContent='Pass the mouse to '+players[playerIndex];$('passSub').textContent='Make sure the next player is ready before continuing.';}else showResults(session.completed,true)}
async function showResults(rows,multi){let sorted,winners;if(multi){const ranked=await api('rank','POST',{rows,basis});sorted=ranked.ranked;winners=ranked.winners;}else{sorted=[...rows].sort((a,b)=>basis==='fewest'?a.moves-b.moves:a.seconds-b.seconds);winners=[sorted[0]]}const best=sorted[0];const tied=winners;$('resultIcon').textContent=multi?'🏆':'🌸';$('resultTitle').textContent=multi?(tied.length>1?'It is a tie!':best.name+' wins!'):'Well played, '+best.name+'!';$('resultSub').textContent=multi?(tied.length>1?tied.map(x=>x.name).join(' & ')+' share the victory.':'The realm belongs to '+best.name+'.'):'You completed the '+actualMode+' realm.';$('singleResult').innerHTML=multi?'':'<p>'+best.moves+' moves · '+fmt(best.seconds)+' · '+('★'.repeat(best.rating))+('☆'.repeat(3-best.rating))+'</p>';$('multiResult').innerHTML=multi?'<table><thead><tr><th>Rank</th><th>Player</th><th>Moves</th><th>Time</th></tr></thead><tbody>'+sorted.map((x,i)=>'<tr><td>'+(i+1)+'</td><td>'+escapeHtml(x.name)+'</td><td>'+x.moves+'</td><td>'+fmt(x.seconds)+'</td></tr>').join('')+'</tbody></table>':'';celebrate();showScreen('resultScreen')}
function escapeHtml(s){return s.replace(/[&<>\"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','\"':'&quot;',\"'\":'&#39;'}[c]))}
async function undoMove(){try{session=await api('undo','POST',{});renderBoard(session.towers);$('gameStatus').textContent='Last move undone.'}catch(e){$('gameStatus').textContent=e.message;sound('error')}}
async function restartGame(){if(!confirm('Restart this puzzle? Your current moves will be cleared.'))return;try{session=await api('restart','POST',{});renderBoard(session.towers);turnStarted=Date.now();$('gameStatus').textContent='Puzzle restarted.'}catch(e){$('gameStatus').textContent=e.message}}
async function pauseGame(){if(paused)return;paused=true;clearInterval(timerHandle);try{await api('pause','POST',{paused:true})}catch(e){}$('pauseModal').classList.add('show')}
function resumeGame(){paused=false;turnStarted=Date.now()-elapsed*1000;timerHandle=setInterval(updateTimer,250);$('pauseModal').classList.remove('show');api('pause','POST',{paused:false}).catch(()=>{})}
function openSettings(){$('settingsModal').classList.add('show')}
function showSettings(){openSettings()}
function closeSettings(){$('settingsModal').classList.remove('show')}
function saveSettings(){settings={master:Number($('masterVol').value),music:Number($('musicVol').value),sfx:Number($('sfxVol').value),mute:$('mute').checked,effects:$('effects').checked};localStorage.setItem('hanoi-settings',JSON.stringify(settings));if(session&&!paused)startMusic(actualMode);else if(settings.mute||settings.music===0||settings.master===0)stopMusic()}
function loadSettings(){try{settings={...settings,...JSON.parse(localStorage.getItem('hanoi-settings')||'{}')}}catch(e){}$('masterVol').value=settings.master;$('musicVol').value=settings.music;$('sfxVol').value=settings.sfx;$('mute').checked=settings.mute;$('effects').checked=settings.effects}
function sound(type){if(settings.mute||settings.master===0||settings.sfx===0)return;try{audioCtx=audioCtx||new(window.AudioContext||window.webkitAudioContext)();const o=audioCtx.createOscillator(),g=audioCtx.createGain();o.connect(g);g.connect(audioCtx.destination);const now=audioCtx.currentTime;const freq=type==='error'?130:type==='lift'?520:760;o.frequency.setValueAtTime(freq,now);o.frequency.exponentialRampToValueAtTime(type==='error'?75:freq*1.35,now+.12);g.gain.setValueAtTime(.0001,now);g.gain.exponentialRampToValueAtTime(.12*settings.master*settings.sfx,now+.015);g.gain.exponentialRampToValueAtTime(.0001,now+.22);o.start(now);o.stop(now+.23)}catch(e){}}
function startMusic(theme){stopMusic();if(settings.mute||settings.master===0||settings.music===0)return;try{audioCtx=audioCtx||new(window.AudioContext||window.webkitAudioContext)();const sets={easy:[261.6,392,523.2],hard:[146.8,220,293.7],difficult:[110,164.8,246.9],nightmare:[73.4,110,146.8]};(sets[theme]||sets.easy).forEach((hz,i)=>{const o=audioCtx.createOscillator(),g=audioCtx.createGain();o.type=theme==='difficult'?'triangle':theme==='nightmare'?'sawtooth':'sine';o.frequency.value=hz;g.gain.value=(.012/(i+1))*settings.master*settings.music;o.connect(g);g.connect(audioCtx.destination);o.start();musicNodes.push({o,g})})}catch(e){}}
function stopMusic(){musicNodes.forEach(n=>{try{n.o.stop()}catch(e){}});musicNodes=[]}
function burst(peg){if(!settings.effects)return;const r=document.querySelectorAll('.peg')[peg].getBoundingClientRect();for(let i=0;i<12;i++){const p=document.createElement('i');p.className='particle';p.textContent=actualMode==='easy'?'🌸':actualMode==='hard'?'🍁':actualMode==='difficult'?'✦':'✧';p.style.left=(r.left+r.width/2+(Math.random()-.5)*80)+'px';p.style.top=(r.top+50)+'px';p.style.animationDuration=(.7+Math.random()*.8)+'s';$('particles').appendChild(p);setTimeout(()=>p.remove(),1700)}}
function celebrate(){if(!settings.effects)return;for(let i=0;i<50;i++){const p=document.createElement('i');p.className='particle';p.textContent=['✦','🌸','🏮','✨'][i%4];p.style.left=Math.random()*100+'vw';p.style.animationDuration=(2+Math.random()*3)+'s';$('particles').appendChild(p);setTimeout(()=>p.remove(),5200)}}
async function showLeaderboard(){showScreen('leaderScreen');await loadLeaderboard()}
async function loadLeaderboard(){try{const data=await api('leaderboard?mode='+$('leaderMode').value);$('leaderData').innerHTML=data.scores.length?'<table><thead><tr><th>Player</th><th>Moves</th><th>Time</th><th>Stars</th></tr></thead><tbody>'+data.scores.map(x=>'<tr><td>'+escapeHtml(x.name)+'</td><td>'+x.moves+'</td><td>'+fmt(x.seconds)+'</td><td>'+('★'.repeat(x.rating))+'</td></tr>').join('')+'</tbody></table>':'<p class=\"sub\">No scores yet for this realm. Be the first!</p>'}catch(e){$('leaderData').textContent=e.message}}
function togglePreviewSound(input){previewSound=input.checked;if(previewSound)sound('lift')}
function stopPreviews(){Object.values(previewJobs).forEach(clearInterval);previewJobs={}}
function runPreview(mode){stopPreviews();if(mode==='random')return;const n=modes[mode].n;let towers=[[...Array(n)].map((_,i)=>n-i),[],[]],moves=[];function hanoi(k,a,b,c){if(!k)return;hanoi(k-1,a,c,b);moves.push([a,c]);hanoi(k-1,b,a,c)}hanoi(n,0,2,1);let index=0;const draw=()=>{for(let t=0;t<3;t++){const el=$('demo-'+mode+'-'+['a','b','c'][t]);if(!el)continue;el.querySelectorAll('.disc').forEach(x=>x.remove());towers[t].forEach(size=>{const d=document.createElement('div');d.className='disc';d.style.width=(24+size*(mode==='nightmare'?5:8))+'%';d.style.height='13px';d.style.background=mode==='easy'?'linear-gradient(90deg,#9c633e,#e4b783)':mode==='hard'?'linear-gradient(90deg,#642d21,#d5b35e)':mode==='difficult'?'linear-gradient(90deg,#075e9c,#37dfff)':'linear-gradient(90deg,#261b25,#ef6942)';el.appendChild(d)})}};draw();previewJobs[mode]=setInterval(()=>{if(!document.querySelector('[data-mode=\"'+mode+'\"]').classList.contains('focus'))return;const [a,b]=moves[index++];const d=towers[a].pop();towers[b].push(d);draw();if(previewSound)sound('drop');if(index>=moves.length){clearInterval(previewJobs[mode]);setTimeout(()=>runPreview(mode),900)}},Math.max(90,420-n*25))}
loadSettings();renderPlayers();runPreview('easy');
</script></body></html>".

/* JSON API helpers */
reply_error(Message, Status) :-
    reply_json_dict(_{error:Message}, [status(Status)]).

read_body(Request, Dict) :- http_read_json_dict(Request, Dict).

new_handler(Request) :-
    read_body(Request, D),
    ( catch(create_game(D, State), E, (message_to_string(E, Msg), reply_error(Msg, 400), fail))
    -> retractall(game_state(_)), assertz(game_state(State)),
       public_state(State, Public), reply_json_dict(Public)
    ; true
    ).

create_game(D, State) :-
    json_atom(D.mode, RequestedMode),
    resolve_mode(RequestedMode, Mode),
    mode_info(Mode, N, Par, Limit, Theme),
    Players = D.players,
    is_list(Players), Players \= [],
    maplist(valid_player, Players),
    json_atom(D.play_type, PlayType),
    ( PlayType == multi, length(Players, Count), between(2,4,Count)
    ; PlayType == single, length(Players,1)
    ),
    json_atom(D.basis, RequestedBasis),
    resolve_basis(RequestedBasis, Basis),
    numlist(1,N,Nums0), reverse(Nums0, Discs),
    get_time(Now),
    State = state{mode:Mode,discs:N,par:Par,limit:Limit,theme:Theme,
                  players:Players,play_type:PlayType,basis:Basis,
                  towers:[Discs,[],[]],moves:0,history:[],complete:false,
                  paused:false,started:Now,completed:[]},
    !.
create_game(_, _) :- throw(error(domain_error(game_setup, invalid), _)).

json_atom(Value, Atom) :- (atom(Value) -> Atom=Value ; string(Value) -> atom_string(Atom,Value)).


resolve_mode(random, Mode) :- !,
    findall(M,mode(M,_,_,_),Modes), random_member(Mode,Modes).
resolve_mode(Mode, Mode) :- mode(Mode,_,_,_), !.
resolve_mode(_, _) :- throw(error(domain_error(game_mode, invalid),_)).

resolve_basis(random, Basis) :- !, random_member(Basis,[fewest,fastest]).
resolve_basis(Basis, Basis) :- memberchk(Basis,[fewest,fastest]), !.
resolve_basis(_, _) :- throw(error(domain_error(scoring_basis, invalid),_)).

valid_player(Name) :-
    string(Name), normalize_space(string(Clean), Name), Clean \= "", string_length(Clean,L), L =< 24.

state_handler(_Request) :-
    ( game_state(S) -> public_state(S,P), reply_json_dict(P)
    ; reply_error("No active game.", 404)
    ).

move_handler(Request) :-
    read_body(Request, D),
    with_mutex(hanoi_state,
      ( game_state(S0)
      -> ( catch(apply_move(S0,D.from,D.to,S1), _, fail)
         -> retractall(game_state(_)), assertz(game_state(S1)),
            public_state(S1,P), reply_json_dict(P)
         ;  reply_error("Invalid move: move only the top disc onto an empty tower or a larger disc.",400)
         )
      ; reply_error("No active game.",404)
      )).
apply_move(S0, From, To, S) :-
    integer(From), integer(To), between(0,2,From), between(0,2,To),
    From =\= To,
    S0.complete == false,
    \+ S0.paused,
    Towers0 = S0.towers,
    nth0(From,Towers0,Source), Source \= [],
    nth0(To,Towers0,Target),
    Source = [Disc|Rest],
    ( Target = [] ; Target = [Top|_], Disc < Top ),
    replace_nth0(From,Towers0,Rest,T1),
    replace_nth0(To,T1,[Disc|Target],Towers),
    Moves is S0.moves + 1,
    History = [S0.towers|S0.history],
    ( nth0(2,Towers,Final), length(Final,N), N =:= S0.discs -> Complete=true ; Complete=false ),
    S = S0.put(_{towers:Towers,moves:Moves,history:History,complete:Complete}).

replace_nth0(0,[_|Xs],V,[V|Xs]) :- !.
replace_nth0(N,[X|Xs],V,[X|Ys]) :- N1 is N-1, replace_nth0(N1,Xs,V,Ys).

undo_handler(_Request) :-
    with_mutex(hanoi_state,
      ( game_state(S0)
      -> ( S0.play_type == multi
         -> reply_error("Undo is disabled for multiplayer games.",403)
         ; S0.history = [Previous|Rest]
         -> Moves is max(0,S0.moves-1),
            S1=S0.put(_{towers:Previous,history:Rest,moves:Moves,complete:false}),
            retractall(game_state(_)),assertz(game_state(S1)),public_state(S1,P),reply_json_dict(P)
         ; reply_error("There is no move to undo.",400)
         )
      ; reply_error("No active game.",404)
      )).

restart_handler(_Request) :-
    with_mutex(hanoi_state,
      ( game_state(S0)
      -> ( S0.play_type == multi
         -> reply_error("Restart is disabled for multiplayer games.",403)
         ; numlist(1,S0.discs,N0),reverse(N0,Discs),
           S1=S0.put(_{towers:[Discs,[],[]],moves:0,history:[],complete:false,paused:false}),
           retractall(game_state(_)),assertz(game_state(S1)),public_state(S1,P),reply_json_dict(P)
         )
      ; reply_error("No active game.",404)
      )).

next_handler(_Request) :-
    with_mutex(hanoi_state,
      ( game_state(S0)
      -> ( S0.play_type == multi
         -> numlist(1,S0.discs,N0), reverse(N0,Discs),
            S1=S0.put(_{towers:[Discs,[],[]],moves:0,history:[],complete:false,paused:false}),
            retractall(game_state(_)), assertz(game_state(S1)), public_state(S1,P), reply_json_dict(P)
         ; reply_error("Next-player reset is only available in multiplayer.",403)
         )
      ; reply_error("No active game.",404)
      )).

pause_handler(Request) :-
    read_body(Request, D),
    with_mutex(hanoi_state,
      ( game_state(S0)
      -> ( S0.play_type == multi
         -> reply_error("Pause is disabled during multiplayer competition.",403)
         ; Paused=D.paused, S1=S0.put(paused,Paused),
           retractall(game_state(_)),assertz(game_state(S1)),public_state(S1,P),reply_json_dict(P)
         )
      ; reply_error("No active game.",404)
      )).

finish_handler(Request) :-
    read_body(Request, D),
    catch(save_score(D), E, (message_to_string(E,M),reply_error(M,400),fail)),
    reply_json_dict(_{saved:true}).

save_score(D) :-
    Name=D.name, valid_player(Name),
    json_atom(D.mode, ModeAtom), atom_string(ModeAtom, Mode), mode_info(ModeAtom,_,_,_,_),
    Moves=D.moves, Seconds=D.seconds, Rating=D.rating,
    integer(Moves), number(Seconds), integer(Rating),
    Score=_{name:Name,mode:Mode,moves:Moves,seconds:Seconds,rating:Rating},
    score_file(File),
    ( exists_file(File), catch(open(File,read,In),_,fail)
    -> setup_call_cleanup(true,json_read_dict(In,Old),close(In)), (is_list(Old)->true;Old=[])
    ; Old=[]
    ),
    append([Score],Old,All),
    include(score_for_mode(Mode),All,ForMode),
    map_list_to_pairs(score_key,ForMode,ScorePairs),
    keysort(ScorePairs,SortedPairs), pairs_values(SortedPairs,Sorted),
    take(10,Sorted,Top),
    exclude(score_for_mode(Mode),All,Other),
    append(Top,Other,Final),
    setup_call_cleanup(open(File,write,Out),json_write_dict(Out,Final,[width(0)]),close(Out)).

score_for_mode(Mode, Score) :- (atom(Mode) -> atom_string(Mode,ModeString) ; ModeString=Mode), Score.mode == ModeString.
score_key(Score, Moves-Seconds) :- Moves=Score.moves, Seconds=Score.seconds.
take(N,List,Take) :- length(Take,N),!,append(Take,_,List).
take(_,List,List).

rank_handler(Request) :-
    read_body(Request,D),
    json_atom(D.basis,Basis),
    ( memberchk(Basis,[fewest,fastest]), is_list(D.rows)
    -> rank_rows(Basis,D.rows,Ranked,Winners),
       reply_json_dict(_{ranked:Ranked,winners:Winners,basis:Basis})
    ; reply_error("Invalid ranking request.",400)
    ).

rank_rows(Basis,Rows,Ranked,Winners) :-
    map_list_to_pairs(rank_key(Basis),Rows,Pairs),
    keysort(Pairs,SortedPairs), pairs_values(SortedPairs,Ranked),
    SortedPairs=[BestKey-_|_],
    include(has_rank_key(Basis,BestKey),Rows,Winners).

rank_key(fewest,Row,Key) :- Key=Row.moves.
rank_key(fastest,Row,Key) :- Key=Row.seconds.
has_rank_key(Basis,Key,Row) :- rank_key(Basis,Row,RowKey), Key =:= RowKey.

leaderboard_handler(Request) :-
    http_parameters(Request,[mode(ModeAtom,[default(easy),atom])]),
    atom_string(ModeAtom,ModeString),
    (mode(ModeAtom,_,_,_)->Mode=ModeString;Mode="easy"),
    score_file(File),
    ( exists_file(File)
    -> setup_call_cleanup(open(File,read,In),json_read_dict(In,All),close(In)),
       include(score_for_mode(Mode),All,Scores)
    ; Scores=[]
    ),
    reply_json_dict(_{mode:Mode,scores:Scores}).

public_state(S, P) :-
    P = _{mode:S.mode,discs:S.discs,par:S.par,limit:S.limit,theme:S.theme,
          towers:S.towers,moves:S.moves,complete:S.complete,paused:S.paused,
          play_type:S.play_type,basis:S.basis,players:S.players}.

:- multifile prolog:message//1.
prolog:message(error(move_error(Message),_)) --> [Message].

/* Start both when run as a script and when consulted in swipl-win. */
:- initialization(start_server, now).

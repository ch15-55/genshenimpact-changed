extends Node

# Independent playback positions, measured on the audio clock, not the simulation clock.
const SONGS=["蒙德1","璃月1","稻妻1","须弥1","枫丹1","纳塔1","至冬1","主题曲"]
const THEME=7
const DELAY=3.0
const FADE=1.8
var volume=0.46
var amb=null
var amb_level=0.0
const AMB_VOLUME=0.32
var decks=[]
var levels=[]
var positions=[]
var absent=100.0
var recent=-1
var candidate=-1
var elapsed=0.0
var current=-1
# v1.0-rc2：终局独立 Boss 战燃曲（第 4 幕存活执政 / 天理时无缝切入）
var boss=null
var boss_level=0.0
var headless=false

func _ready():
 headless=DisplayServer.get_name()=="headless"
 # 无头模式：保持完全静音，不加载任何音频资源（避免退出时资源残留报错，也加快回归测试）。
 if headless:return
 for song in SONGS:
  var deck=AudioStreamPlayer.new()
  var path="res://music/"+song+".ogg"
  # The supplied theme container has no audio track. Use a separate player
  # for the Mondstadt track until a playable theme is imported.
  if song=="主题曲" and not ResourceLoader.exists(path):path="res://music/蒙德1.ogg"
  var track=load(path)
  track.loop=true
  deck.stream=track
  deck.volume_db=-80
  add_child(deck)
  decks.append(deck)
  levels.append(0.0)
  positions.append(0.0)
 amb=AudioStreamPlayer.new()
 var sea=load("res://art/sea.wav")
 if sea is AudioStreamWAV:
  sea.loop_mode=AudioStreamWAV.LOOP_FORWARD
  sea.loop_begin=0
  sea.loop_end=maxi(1,int(sea.get_length()*sea.mix_rate))
 else:
  sea.loop=true
 amb.stream=sea
 amb.volume_db=-80
 add_child(amb)
 if ResourceLoader.exists("res://music/boss.ogg"):
  var bs=load("res://music/boss.ogg")
  if bs!=null:
   if bs is AudioStreamOggVorbis:bs.loop=true
   elif bs.has_method("set_loop"):bs.loop=true
   boss=AudioStreamPlayer.new()
   boss.stream=bs
   boss.volume_db=-80
   add_child(boss)
 select(THEME)

func enter_game(saved):
 candidate=-1
 absent=100.0
 recent=-1
 elapsed=0
 boss_level=0.0
 if headless:return
 select(-1)
 if boss!=null and boss.playing:boss.stop()
 for i in mini(THEME,decks.size()):
  decks[i].stop()
  levels[i]=0.0
  positions[i]=saved[i] if saved.size()==THEME else 0.0

func snapshot():
 var result=[]
 if headless:return result
 for i in THEME:
  if i>=decks.size():break
  result.append(decks[i].get_playback_position() if decks[i].playing else positions[i])
 return result

func select(i):
 # 无头模式不启动音频播放。
 if headless:
  current=i
  return
 if current==i:return
 current=i
 if i>=0 and i<decks.size() and not decks[i].playing:
  decks[i].volume_db=-80
  decks[i].play(positions[i] if i<THEME else 0.0)

func advance(dt,title,region,enabled,boss_on=false):
 if headless:return
 if title:
  select(THEME)
 else:
  if region!=candidate:
   elapsed=0.0
   candidate=region
  elapsed+=dt
  if current>=0 and current<THEME and region!=current:
   recent=current
   absent=0.0
   select(-1)
  if candidate>=0 and (elapsed>=DELAY or (recent==candidate and absent<=DELAY)):
   if boss_level<0.5:select(candidate)
   recent=-1
  absent+=dt
 # ---- Boss 战燃曲交叉淡入 / 淡出 ----
 var want_boss=boss_on and enabled and not title and boss!=null
 boss_level=move_toward(boss_level,1.0 if want_boss else 0.0,dt/FADE)
 if boss!=null:
  if want_boss and not boss.playing:
   boss.volume_db=-80
   boss.play()
  if boss.playing:
   boss.stream_paused=not enabled
   boss.volume_db=linear_to_db(maxf(.0001,boss_level*volume*1.05))
   if not want_boss and boss_level<=0.001:boss.stop()
 var duck=1.0-boss_level
 for i in decks.size():
  var deck=decks[i]
  if not deck.playing:continue
  deck.stream_paused=not enabled
  levels[i]=move_toward(levels[i],(1.0 if i==current else 0.0)*duck,dt/FADE)
  deck.volume_db=linear_to_db(maxf(.0001,levels[i]*volume))
  if levels[i]<=0.0 and i!=current:
   positions[i]=deck.get_playback_position()
   deck.stop()
 # 全景拉远或海域等无主乐区时淡入海浪环境底噪，Boss 战期间让位给燃曲。
 var want_amb=1.0 if (not title and region<0 and enabled and boss_level<0.5) else 0.0
 amb_level=move_toward(amb_level,want_amb,dt/1.5)
 if amb_level>0.001 and enabled:
  if not amb.playing:amb.play()
  amb.volume_db=linear_to_db(maxf(.0001,amb_level*AMB_VOLUME*volume*(1.0-boss_level)))
 else:
  if amb.playing and (not enabled):amb.stream_paused=true
  elif amb.playing:amb.stream_paused=false
  if amb_level<=0.001 and amb.playing:
   amb.stop()
   amb_level=0.0

func stop():
 if boss!=null:boss.stop()
 for deck in decks:deck.stop()
 if amb!=null:amb.stop()

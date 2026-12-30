extends Node

# Independent playback positions, measured on the audio clock, not the simulation clock.
const SONGS=["蒙德1","璃月1","稻妻1","须弥1","枫丹1","纳塔1","至冬1","主题曲"]
const THEME=7
const DELAY=3.0
const FADE=1.8
var volume=0.46
var amb=AudioStreamPlayer.new()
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

func _ready():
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
 if DisplayServer.get_name()!="headless":select(THEME)

func enter_game(saved):
 candidate=-1
 absent=100.0
 recent=-1
 elapsed=0
 select(-1)
 for i in THEME:
  decks[i].stop()
  levels[i]=0.0
  positions[i]=saved[i] if saved.size()==THEME else 0.0

func snapshot():
 var result=[]
 for i in THEME:
  result.append(decks[i].get_playback_position() if decks[i].playing else positions[i])
 return result

func select(i):
 # 无头模式不启动音频播放，避免退出时残留 Ogg 播放对象与资源提示。
 if DisplayServer.get_name()=="headless":
  current=i
  return
 if current==i:return
 current=i
 if i>=0 and not decks[i].playing:
  decks[i].volume_db=-80
  decks[i].play(positions[i] if i<THEME else 0.0)

func advance(dt,title,region,enabled):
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
   select(candidate)
   recent=-1
  absent+=dt
 for i in decks.size():
  var deck=decks[i]
  if not deck.playing:continue
  deck.stream_paused=not enabled
  levels[i]=move_toward(levels[i],1.0 if i==current else 0.0,dt/FADE)
  deck.volume_db=linear_to_db(maxf(.0001,levels[i]*volume))
  if levels[i]<=0 and i!=current:
   positions[i]=deck.get_playback_position()
   deck.stop()
 # 全景拉远或海域等无主乐区时淡入海浪环境底噪，避免长时间静音。
 var want_amb=1.0 if (not title and region<0 and enabled) else 0.0
 amb_level=move_toward(amb_level,want_amb,dt/1.5)
 if amb_level>0.001 and enabled:
  if not amb.playing:amb.play()
  amb.volume_db=linear_to_db(maxf(.0001,amb_level*AMB_VOLUME*volume))
 else:
  if amb.playing and (not enabled):amb.stream_paused=true
  elif amb.playing:amb.stream_paused=false
  if amb_level<=0.001 and amb.playing:
   amb.stop()
   amb_level=0.0

func stop():
 for deck in decks:deck.stop()
 amb.stop()

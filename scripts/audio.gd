extends Node

var rng=RandomNumberGenerator.new()
var voices=[]
var index=0
var streams={}
var snow_variants={}
var last_variant={}
var wind_player: AudioStreamPlayer
var machine_player: AudioStreamPlayer
var melt_player: AudioStreamPlayer
var machine_kind=""
var played_events=0

func _ready() -> void:
 rng.seed=4827
 for i in range(12):
  var p=AudioStreamPlayer.new();add_child(p);voices.append(p)
 for kind in ["pour","coin","upgrade","repair","whistle","blower","thermal","melt","ui"]:streams[kind]=synth(kind)
 for kind in ["shovel","crunch","pickup"]:
  snow_variants[kind]=[]
  for variant in range(4 if kind=="shovel" else 3):snow_variants[kind].append(load("res://assets/audio/snow_%s_%d.wav" % [kind,variant+1]))
  streams[kind]=snow_variants[kind][0]
 wind_player=AudioStreamPlayer.new();wind_player.stream=synth("wind");wind_player.volume_db=-29;add_child(wind_player);wind_player.play()
 machine_player=AudioStreamPlayer.new();add_child(machine_player)
 melt_player=AudioStreamPlayer.new();melt_player.stream=streams.melt;melt_player.volume_db=-80;add_child(melt_player)

func synth(kind: String) -> AudioStreamWAV:
 var rate=44100
 var length=.22
 if kind=="wind":length=4.0
 elif kind in ["blower","thermal","melt"]:length=1.0
 elif kind=="whistle":length=2.1
 elif kind in ["upgrade","repair"]:length=.65
 elif kind=="pour":length=.38
 elif kind=="pickup":length=.10
 elif kind=="coin":length=.34
 elif kind=="ui":length=.07
 var count=int(rate*length)
 var bytes=PackedByteArray();bytes.resize(count*2)
 var low=0.0;var medium=0.0
 var peak=0.0
 var looping=kind in ["wind","blower","thermal","melt"]
 for i in range(count):
  var t=float(i)/rate
  var white=rng.randf_range(-1,1)
  low=lerpf(low,white,.025)
  medium=lerpf(medium,white,.19)
  var sample=0.0
  var attack=minf(1,t/.006)
  if kind=="wind":sample=low*(.35+.08*sin(TAU*t/length))
  elif kind=="pour":sample=medium*.55*attack*exp(-t*8)*(0.6+.4*sin(TAU*27*t))
  elif kind=="coin":
   sample=(sin(TAU*1176*t)*.17*exp(-t*15)+sin(TAU*1764*t)*.08*exp(-t*19)+sin(TAU*2352*t)*.028*exp(-t*22))*attack
  elif kind=="ui":sample=sin(TAU*660*t)*.11*attack*exp(-t*70)
  elif kind=="blower":sample=sin(TAU*72*t)*.13+sin(TAU*144*t)*.045+(low*.30+medium*.06)*(.7+.3*sin(TAU*24*t))
  elif kind=="thermal":sample=low*.55+medium*.10+sin(TAU*98*t)*.025
  elif kind=="melt":sample=medium*.22+low*.45+sin(TAU*54*t)*.04+sin(TAU*203*t)*.018*(.5+.5*sin(TAU*9*t))
  elif kind in ["upgrade","repair"]:
   var freq=[523.25,659.25,783.99,1046.5][mini(int(t/.16),3)]
   sample=sin(TAU*freq*t)*sin(PI*t/length)*.16
  elif kind=="whistle":sample=(sin(TAU*392*t)+sin(TAU*523.25*t)*.6)*sin(PI*t/length)*.14
  # A short taper on both ends removes clicks at one-shot and loop boundaries.
  var taper=minf(1,float(i)/220)*minf(1,float(count-1-i)/440)
  sample*=taper
  peak=maxf(peak,absf(sample))
  bytes.encode_s16(i*2,int(clampf(sample,-.95,.95)*32767))
 # Consistent headroom across different timbres, including simultaneous voices.
 var level=.36 if looping else .56
 if peak>0:
  for i in range(count):bytes.encode_s16(i*2,int(bytes.decode_s16(i*2)*level/peak))
 var stream=AudioStreamWAV.new();stream.format=AudioStreamWAV.FORMAT_16_BITS;stream.mix_rate=rate;stream.data=bytes
 if looping:stream.loop_mode=AudioStreamWAV.LOOP_FORWARD;stream.loop_begin=0;stream.loop_end=count
 return stream

func play(kind: String,volume=-9.0) -> void:
 if not streams.has(kind):return
 var snow=snow_variants.has(kind)
 var same=[]
 for voice in voices:
  if voice.playing and ((snow and voice.get_meta("snow",false)) or (not snow and voice.get_meta("kind","")==kind)):same.append(voice)
 if same.size()>=(2 if snow else 3):same[0].stop()
 var p=voices[index];index=(index+1)%voices.size()
 p.set_meta("kind",kind);p.set_meta("snow",snow)
 if snow:
  var variants=snow_variants[kind]
  var variant=rng.randi_range(0,variants.size()-2)
  if variant>=last_variant.get(kind,-1):variant+=1
  last_variant[kind]=variant;p.stream=variants[variant]
 else:p.stream=streams[kind]
 p.volume_db=minf(volume,-12.0) if snow else volume
 p.pitch_scale=rng.randf_range(.97,1.03) if snow else rng.randf_range(.985,1.015)
 p.play();played_events+=1

func set_activity(tool_level: int,working: bool,melting: bool,dt: float) -> void:
 if streams.is_empty():return
 var desired="blower" if tool_level==2 else "thermal"
 var machine_on=working and tool_level>=2
 if machine_on and machine_kind!=desired:
  machine_kind=desired;machine_player.stream=streams[desired];machine_player.play()
 elif machine_on and not machine_player.playing:machine_player.play()
 var target=(-21.0 if desired=="blower" else -25.0) if machine_on else -80.0
 machine_player.volume_db=move_toward(machine_player.volume_db,target,dt*180)
 if not machine_on and machine_player.volume_db<=-79:machine_player.stop();machine_kind=""
 if melting and not melt_player.playing:melt_player.play()
 melt_player.volume_db=move_toward(melt_player.volume_db,-17 if melting else -80,dt*150)
 if not melting and melt_player.volume_db<=-79:melt_player.stop()

func shutdown() -> void:
 for voice in voices:voice.stop();voice.stream=null
 for voice in [wind_player,machine_player,melt_player]:
  if is_instance_valid(voice):voice.stop();voice.stream=null
 streams.clear()
 snow_variants.clear();last_variant.clear()

func _exit_tree() -> void:shutdown()

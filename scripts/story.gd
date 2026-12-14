extends Node

const LESSON_COUNT=6
const LOOK_GOAL=.8
const WALK_GOAL=5.0
const COLLECT_GOAL=80.0
const COMPLETION_HOLD=1.0
const ENTRIES=[
 {"id":"arrival","title":"멈춘 시간표","body":"폭설로 설원선이 끊긴 지 사흘째. 역에 멈춘 07호가 산골 마을과 도시를 다시 이을 수 있습니다. 정비사 하늘과 함께 작은 길부터 열어봅시다."},
 {"id":"first_melt","title":"눈이 작업비가 되기까지","body":"녹인 눈은 마을의 급수와 난방에 쓸 거예요. 제설 작업비로 장비를 손보면, 다음 길은 조금 더 쉽게 열 수 있겠죠."},
 {"id":"workshop","title":"함께 손볼 장비","body":"장비 손질은 제가 맡을게요. 원형 노드를 골라 효과와 비용을 확인하세요. 코인이 모이면 하나씩 강화해봐요."},
 {"id":"first_upgrade","title":"조금 더 멀리","body":"첫 손질이 끝났어요. 작은 길 하나를 열던 장비가, 이제 역 전체를 되찾는 데 도움이 될 거예요."},
 {"id":"power","title":"기다리는 불빛","body":"승강장 불이 돌아왔어요. 멀리서도 이 역을 찾을 수 있겠네요. 이제 07호가 나갈 선로를 손봐요."},
 {"id":"switch","title":"선로가 대답하다","body":"들었어요? 전환기가 맞물리는 소리예요. 07호가 산 아래로 내려갈 길이 준비됐어요. 다음은 역 문을 열 차례예요."},
 {"id":"entrance","title":"다시 열리는 문","body":"역 문을 열었어요. 비어 있던 대합실에 다시 사람들이 모이겠죠. 남은 눈까지 치우고 마지막 열차를 보내요."},
 {"id":"ready","title":"출발 신호","body":"선로 끝까지 확인했어요. 이제 눈 때문에 멈출 일은 없겠네요. 준비되면 출발 신호를 주세요. 07호가 기다려요."},
 {"id":"departure","title":"다시 이어진 설원선","body":"07호, 출발합니다. 당신이 열어준 길을 따라 마을과 도시가 다시 이어졌어요. 다음에 올 때는, 승객으로 만나요."}
]

var game
var intro_seen=false
var step=0
var looked=0.0
var walked=0.0
var collected=0.0
var melted=0.0
var melt_goal=COLLECT_GOAL
var melter_started=false
var completion_left=0.0
var seen=["arrival"]
var queue=[]
var radio={}
var radio_time=0.0

func tutorial_active() -> bool:
 return intro_seen and step<LESSON_COUNT

func reset_tasks() -> void:
 step=0;looked=0;walked=0;collected=0;melted=0;melt_goal=COLLECT_GOAL
 melter_started=false;completion_left=0

func reset_new() -> void:
 intro_seen=false;reset_tasks()
 seen=["arrival"];queue=[];radio={};radio_time=0

func begin_session() -> void:
 if not intro_seen:game.ui.show_prologue()

func accept_intro(skip=false) -> void:
 intro_seen=true
 if skip:step=LESSON_COUNT
 game.ui.update_hud();game._save_progress()

func skip_tutorial() -> void:
 intro_seen=true;step=LESSON_COUNT;completion_left=0;melter_started=false
 game.ui.update_hud();game._save_progress()

func restart_tutorial() -> bool:
 if game.goal_progress()>=.99999:return false
 intro_seen=true;reset_tasks()
 game.ui.update_hud();game._save_progress()
 return true

func tracking(index: int,shop=false) -> bool:
 return tutorial_active() and step==index and completion_left<=0 and game.started and not game.cinematic and (not game.suspended or (shop and game.ui.modal_context=="shop"))

func complete_step() -> void:
 if completion_left>0:return
 completion_left=COMPLETION_HOLD;melter_started=false
 game.ui.update_hud();game._save_progress()

func advance() -> void:
 step=mini(LESSON_COUNT,step+1);completion_left=0;melter_started=false
 if step==3:
  melted=0;melt_goal=minf(COLLECT_GOAL,game.bag) if game.bag>.01 else COLLECT_GOAL
 game.ui.update_hud();game._save_progress()
 if step==LESSON_COUNT:game.ui.toast("현장 실습 완료 · 이제 승강장 전력을 복구해봐요.")

func on_look(amount: float) -> void:
 if not tracking(0):return
 looked+=clampf(amount,0,.35)
 if looked>=LOOK_GOAL:complete_step()

func on_walk(distance: float) -> void:
 if not tracking(1):return
 walked+=maxf(0,distance)
 if walked>=WALK_GOAL:complete_step()

func on_collect(mass: float) -> void:
 if not tracking(2) or mass<=0:return
 collected+=mass
 if collected>=COLLECT_GOAL:complete_step()

func request_melting() -> bool:
 if not tutorial_active() or step>3 or game.suspended or game.bag<=.01:return false
 if Vector2(game.player.position.x-9,game.player.position.z+3).length()>=game.stats.melt_radius:return false
 melter_started=true
 return true

func on_deposit(mass: float) -> void:
 if mass<=0 or not intro_seen:return
 unlock("first_melt")
 if tracking(3) and melter_started:
  melted+=mass
  if melted>=melt_goal-.001:complete_step()

func on_shop() -> void:
 if not intro_seen:return
 unlock("workshop")
 # Talking opens the actual tree. Its node-click task remains unfinished.
 if tracking(4):advance()

func on_node_selected(id: String) -> void:
 if not tracking(5,true) or not game.ui.modal.visible or game.Upgrades.find(id).is_empty():return
 complete_step()

func on_upgrade() -> void:
 if intro_seen:unlock("first_upgrade")

func on_repair(index: int) -> void:
 unlock(["power","switch","entrance"][index])

func check_ready() -> void:
 if seen.has("ready") or game.current_repair_index()<3:return
 if game.goal_progress()>=.99999:unlock("ready")

func on_departure() -> void:
 unlock("departure",false)

func entry(id: String) -> Dictionary:
 for item in ENTRIES:
  if item.id==id:return item
 return {}

func unlock(id: String,announce=true) -> void:
 if seen.has(id) or entry(id).is_empty():return
 seen.append(id)
 if announce:queue.append(id)
 game._save_progress()

func lesson() -> Dictionary:
 var pad=game.using_controller
 var titles=["역 주변을 둘러보세요","직접 5m 걸어보세요","눈을 가방에 담으세요","융설기에 눈을 넣으세요","정비사 하늘에게 대화하세요","강화 노드를 직접 선택하세요"]
 var bodies=[
  "오른쪽 스틱으로 주위를 충분히 둘러보세요." if pad else "마우스를 움직여 주위를 충분히 둘러보세요.",
  "왼쪽 스틱으로 5m 이동하세요.\n제자리에서 기다려도 진행되지 않아요." if pad else "WASD로 5m 이동하세요.\n제자리에서 기다려도 진행되지 않아요.",
  "눈을 내려다보고 RT를 누르고 계세요.\n실제로 가방에 담긴 눈만 집계합니다." if pad else "눈을 내려다보고 좌클릭이나 SPACE를 누르세요.\n실제로 가방에 담긴 눈만 집계합니다.",
  "주황색 융설기 가까이에서 A로 눈을 넣으세요.\n아래 수치만큼 실제로 환전해야 완료됩니다." if pad else "주황색 융설기 가까이에서 E로 눈을 넣으세요.\n아래 수치만큼 실제로 환전해야 완료됩니다.",
  "융설기 옆 하늘에게 다가가 A를 누르세요.\n장비를 강화하는 스킬트리가 열립니다." if pad else "융설기 옆 하늘에게 다가가 E를 누르세요.\n장비를 강화하는 스킬트리가 열립니다.",
  "하늘과 대화해 트리를 연 뒤 원형 노드에서 A.\n효과와 비용을 확인하면 실습이 끝납니다." if pad else "하늘과 대화해 트리를 연 뒤 원형 노드를 클릭.\n효과와 비용을 확인하면 실습이 끝납니다."]
 var progress=[looked/LOOK_GOAL,walked/WALK_GOAL,collected/COLLECT_GOAL,melted/maxf(.01,melt_goal),0.0,0.0]
 var status=["둘러보기 %d%% / 100%%" % int(minf(1,looked/LOOK_GOAL)*100),"실제 이동 %.1f / %.1f m" % [minf(walked,WALK_GOAL),WALK_GOAL],"수거 %.2f / %.2f t" % [game.tons_for_mass(minf(collected,COLLECT_GOAL)),game.tons_for_mass(COLLECT_GOAL)],"환전 %.2f / %.2f t" % [game.tons_for_mass(minf(melted,melt_goal)),game.tons_for_mass(melt_goal)],"직접 대화하기 · 0 / 1","원형 노드 선택 · 0 / 1"]
 var index=mini(step,LESSON_COUNT-1)
 if step==2 and game.bag>=game.capacity()-.01:bodies[2]="가방이 가득 찼어요. 융설기에서 E / A로 비우고,\n돌아와 눈을 더 담으면 수거량이 이어집니다."
 if step==3 and game.bag<=.01 and melted<melt_goal-.001:bodies[3]="가방에 눈을 더 담아 융설기로 가져오세요.\n환전한 양은 아래에 이어서 쌓입니다."
 return {"title":titles[index],"body":bodies[index],"progress":1.0 if completion_left>0 else clampf(progress[index],0,1),"status":"완료! 잠시 후 다음 실습으로 넘어갑니다." if completion_left>0 else status[index],"completed":completion_left>0}

func shop_instruction() -> String:
 if not tutorial_active() or step!=5:return "하늘: 원형 노드를 선택해 효과·비용·선행 조건을 확인하세요."
 if completion_left>0:return "노드 선택 완료! · 구매는 코인이 모인 뒤 자유롭게 하세요."
 return "현장 실습 6 / 6 · 원형 아이콘을 클릭하거나 선택한 노드에서 Enter / A를 누르세요."

func target() -> Dictionary:
 if not tutorial_active() or completion_left>0:return {}
 if step==2 and game.bag>=game.capacity()-.01:return {"point":Vector3(9,2.9,-3),"name":"융설기 · 가방 비우기"}
 if step==3:return {"point":Vector3(9,2.9,-3),"name":"융설기 · A 눈 넣기" if game.using_controller else "융설기 · E 눈 넣기"}
 if step>=4:return {"point":game.NPC_POSITION+Vector3.UP*3.0,"name":"정비사 하늘"}
 return {}

func state() -> Dictionary:
 return {"version":2,"intro_seen":intro_seen,"step":step,"looked":looked,"walked":walked,"collected":collected,"melted":melted,"melt_goal":melt_goal,"completion_left":completion_left,"seen":seen.duplicate()}

func number(value,lo: float,hi: float,fallback: float) -> float:
 if value is float or value is int:
  if is_finite(float(value)):return clampf(float(value),lo,hi)
 return fallback

func load_state(data) -> void:
 queue=[];radio={};radio_time=0;seen=["arrival"];reset_tasks()
 if data is Dictionary and data.get("version",0) in [1,2]:
  intro_seen=data.get("intro_seen",true) if data.get("intro_seen",true) is bool else true
  step=int(number(data.get("step",LESSON_COUNT),0,LESSON_COUNT,LESSON_COUNT))
  if data.version==1 and step>=5:step=LESSON_COUNT
  looked=number(data.get("looked",0),0,LOOK_GOAL,0)
  walked=number(data.get("walked",0),0,WALK_GOAL,0)
  collected=number(data.get("collected",0),0,COLLECT_GOAL,0)
  melted=number(data.get("melted",0),0,COLLECT_GOAL,0)
  melt_goal=number(data.get("melt_goal",minf(COLLECT_GOAL,game.bag) if game.bag>.01 else COLLECT_GOAL),.01,COLLECT_GOAL,COLLECT_GOAL)
  completion_left=number(data.get("completion_left",0),0,COMPLETION_HOLD,0)
  if data.get("seen",[]) is Array:
   for id in data.get("seen",[]):
    if id is String and not entry(id).is_empty() and not seen.has(id):seen.append(id)
 else:
  intro_seen=true;step=LESSON_COUNT
 for i in range(3):
  var id=["power","switch","entrance"][i]
  if game.repaired[i] and not seen.has(id):seen.append(id)
 if not game.purchased.is_empty():
  for id in ["first_melt","workshop","first_upgrade"]:
   if not seen.has(id):seen.append(id)
 if game.coins>0 and not seen.has("first_melt"):seen.append("first_melt")
 if game.goal_progress()>=.99999:
  step=LESSON_COUNT
  if game.current_repair_index()==3 and not seen.has("ready"):seen.append("ready")
 if game.departed and not seen.has("departure"):seen.append("departure")

func _process(dt: float) -> void:
 if not game.started or game.cinematic:return
 if game.suspended and game.ui.modal_context!="shop":return
 if completion_left>0:
  completion_left=maxf(0,completion_left-dt)
  if completion_left<=0:advance()
 if game.suspended:return
 radio_time=maxf(0,radio_time-dt)
 if radio_time<=0 and not queue.is_empty():
  radio=entry(queue.pop_front());radio_time=10.0
  game.audio.play("ui",-24)

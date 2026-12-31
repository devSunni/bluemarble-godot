class_name BoardData
extends RefCounted

# 오리지널 씨앗사 부루마불 정통 기준 (초등학생 암산 친화: 만 원 정수 단위)
const STARTING_CASH := 300
const START_SALARY := 20
const WELFARE_FEE := 15
const ISLAND_BAIL := 20
const SPACE_FEE := 20
const SELL_RATE := 0.5
const DEFAULT_TURN_LIMIT := 25

# 3D 보드판 정밀 치수 (총 13.70 x 13.70m, 중앙 10.26 x 10.26m)
const CORNER_SIZE := 1.72
const EDGE_STEP := 1.14
const BOARD_SPAN := 13.70
const RING_OFFSET := 5.99
const FIRST_EDGE_OFFSET := 4.56

const COLOR_GROUPS := {
	"g1": {"name": "제1구역 · 아시아", "color": Color("#4a9d73"), "light": Color("#e8f4ee"), "line": 0},
	"g2": {"name": "제1구역 · 아시아·아프리카", "color": Color("#3c8f9c"), "light": Color("#e5f2f4"), "line": 0},
	"g3": {"name": "제2구역 · 북유럽·그리스", "color": Color("#d97b4a"), "light": Color("#faeee7"), "line": 1},
	"g4": {"name": "제2구역 · 유럽·캐나다", "color": Color("#c85d87"), "light": Color("#f8eaf0"), "line": 1},
	"g5": {"name": "제3구역 · 남미·호주", "color": Color("#cf5454"), "light": Color("#f9eaea"), "line": 2},
	"g6": {"name": "제3구역 · 휴양·이베리아", "color": Color("#7c68bd"), "light": Color("#efedf8"), "line": 2},
	"g7": {"name": "제4구역 · 세계 대도시", "color": Color("#4470b8"), "light": Color("#eaf0f9"), "line": 3},
	"g8": {"name": "제4구역 · 최고급 도시", "color": Color("#b38436"), "light": Color("#f6efe2"), "line": 3},
}

const LINE_BUILD_COSTS := {
	0: {"villa": 5, "building": 15, "hotel": 25},
	1: {"villa": 10, "building": 30, "hotel": 50},
	2: {"villa": 15, "building": 45, "hotel": 75},
	3: {"villa": 20, "building": 60, "hotel": 100},
}

const CHARACTERS := [
	{"id": "mochi", "name": "모찌", "title": "말랑 찹쌀떡 곰", "emoji": "🐻", "color": Color("#df7390"), "light": Color("#fcebf0"), "dark": Color("#a64662"), "avatar": "res://assets/textures/avatars/avatar_mochi.png", "model": "res://assets/models/char_mochi.glb"},
	{"id": "hachi", "name": "하치", "title": "하늘 가르마 고양이", "emoji": "🐱", "color": Color("#4d86c4"), "light": Color("#e9f2fc"), "dark": Color("#2e5c94"), "avatar": "res://assets/textures/avatars/avatar_hachi.png", "model": "res://assets/models/char_hachi.glb"},
	{"id": "usa",   "name": "우사", "title": "버터크림 토끼", "emoji": "🐰", "color": Color("#d99d36"), "light": Color("#fdf5dc"), "dark": Color("#9c6c1a"), "avatar": "res://assets/textures/avatars/avatar_usa.png", "model": "res://assets/models/char_usa.glb"},
	{"id": "mong",  "name": "몽이", "title": "복슬 라벤더 다람쥐", "emoji": "🐿️", "color": Color("#836bc2"), "light": Color("#f1ecfa"), "dark": Color("#55408f"), "avatar": "res://assets/textures/avatars/avatar_mong.png", "model": "res://assets/models/char_mong.glb"},
	{"id": "bam",   "name": "밤톨", "title": "밤빵 햄스터", "emoji": "🌰", "color": Color("#44966e"), "light": Color("#e7f5ee"), "dark": Color("#286949"), "avatar": "res://assets/textures/avatars/avatar_bam.png", "model": "res://assets/models/char_bam.glb"},
	{"id": "latte", "name": "라떼", "title": "밀크티 수달", "emoji": "🦦", "color": Color("#cf6353"), "light": Color("#fbece8"), "dark": Color("#943d31"), "avatar": "res://assets/textures/avatars/avatar_latte.png", "model": "res://assets/models/char_latte.glb"},
]

const BANKNOTES := [
	{"value": 50, "label": "50만", "color": Color("#c96c38"), "bg": Color("#f8ece4")},
	{"value": 10, "label": "10만", "color": Color("#3f8f66"), "bg": Color("#e7f3ec")},
	{"value": 5,  "label": "5만",  "color": Color("#416db5"), "bg": Color("#e8eff8")},
	{"value": 1,  "label": "1만",  "color": Color("#bd5882"), "bg": Color("#f6e8ee")},
]

const GOLDEN_KEYS := [
	{"id": "free_pass_1", "title": "우대권", "icon": "🎫", "kind": "keep", "item": "pass", "desc": "다른 사람의 도시에 도착했을 때 통행료를 1번 면제받아요! (보관 가능)"},
	{"id": "free_pass_2", "title": "우대권", "icon": "🎫", "kind": "keep", "item": "pass", "desc": "다른 사람의 도시에 도착했을 때 통행료를 1번 면제받아요! (보관 가능)"},
	{"id": "escape_1", "title": "무인도 탈출권", "icon": "🗝️", "kind": "keep", "item": "escape", "desc": "무인도에 갇혔을 때 바로 탈출할 수 있는 특수 열쇠! (보관 가능)"},
	{"id": "escape_2", "title": "무인도 탈출권", "icon": "🗝️", "kind": "keep", "item": "escape", "desc": "무인도에 갇혔을 때 바로 탈출할 수 있는 특수 열쇠! (보관 가능)"},
	{"id": "half_sale", "title": "반액 대매출!", "icon": "🏷️", "kind": "half_sale", "desc": "은행 긴급 매각! 내가 가진 가장 비싼 도시 1곳을 은행에 반값(50%)으로 팔아야 해요."},
	{"id": "income_tax", "title": "정기종합소득세", "icon": "🧾", "kind": "building_tax", "villa_fee": 3, "building_fee": 10, "hotel_fee": 15, "desc": "보유한 건물마다 세금을 내요! 별장 3만, 빌딩 10만, 호텔 15만 원씩 납부합니다."},
	{"id": "repair", "title": "건물 수리비", "icon": "🛠️", "kind": "building_tax", "villa_fee": 3, "building_fee": 6, "hotel_fee": 10, "desc": "건물을 안전하게 수리해요! 별장 3만, 빌딩 6만, 호텔 10만 원씩 납부합니다."},
	{"id": "security_fee", "title": "방범비 납부", "icon": "🛡️", "kind": "building_tax", "villa_fee": 1, "building_fee": 3, "hotel_fee": 5, "desc": "도시 방범비를 내요! 별장 1만, 빌딩 3만, 호텔 5만 원씩 납부합니다."},
	{"id": "nobel", "title": "노벨 평화상 수상", "icon": "🏅", "kind": "gain", "amount": 30, "desc": "세계를 빛낸 공로로 노벨 평화상 상금 30만 원을 은행에서 받아요!"},
	{"id": "lottery", "title": "복권 당첨!", "icon": "🎉", "kind": "gain", "amount": 20, "desc": "축하합니다! 세계여행 복권에 당첨되어 20만 원을 받아요!"},
	{"id": "scholarship", "title": "장학금 수여", "icon": "🎓", "kind": "gain", "amount": 10, "desc": "성실한 세계여행 장학금으로 10만 원을 받아요!"},
	{"id": "pension", "title": "연금 혜택", "icon": "💰", "kind": "gain", "amount": 5, "desc": "은행에서 여행 연금 5만 원을 받아요!"},
	{"id": "birthday", "title": "생일 축하합니다!", "icon": "🎂", "kind": "collect_all", "amount": 5, "desc": "오늘은 즐거운 생일! 다른 모든 친구에게 축하금 5만 원씩 받아요!"},
	{"id": "highway", "title": "고속도로", "icon": "🏎️", "kind": "move_to", "target": 0, "collect_salary": true, "desc": "출발지까지 직행! 한 바퀴 월급 20만 원도 함께 받아요!"},
	{"id": "space_invite", "title": "우주여행 초대권", "icon": "🚀", "kind": "move_to", "target": 30, "collect_salary": false, "desc": "우주여행 승강장으로 이동! 다음 턴에 원하는 칸으로 날아가요!"},
	{"id": "jeju_tour", "title": "제주도 관광여행", "icon": "🏝️", "kind": "move_to", "target": 5, "collect_salary": true, "desc": "아름다운 제주도로 바로 이동해요! 출발을 지나면 월급도 받아요."},
	{"id": "busan_tour", "title": "부산 관광여행", "icon": "🌊", "kind": "move_to", "target": 25, "collect_salary": true, "desc": "시원한 부산 바다로 바로 이동해요! 출발을 지나면 월급도 받아요."},
	{"id": "seoul_tour", "title": "서울 관광여행", "icon": "👑", "kind": "move_to", "target": 39, "collect_salary": false, "desc": "대한민국 수도 서울로 즉시 이동해요!"},
	{"id": "concorde_trip", "title": "콩코드 여객기 여행", "icon": "✈️", "kind": "move_to", "target": 15, "collect_salary": true, "desc": "초음속 콩코드 여객기를 타러 이동해요!"},
	{"id": "welfare_div", "title": "사회복지기금 배당", "icon": "🎁", "kind": "move_to", "target": 20, "collect_salary": true, "desc": "사회복지기금 수령처로 즉시 이동! 쌓인 기금을 모두 받아요!"},
	{"id": "back_2", "title": "뒤로 2칸 이동", "icon": "⏪", "kind": "move_rel", "steps": -2, "desc": "여행 가방을 두고 왔어요! 뒤로 2칸 돌아가요."},
	{"id": "back_3", "title": "뒤로 3칸 이동", "icon": "⏪", "kind": "move_rel", "steps": -3, "desc": "길을 잠깐 잘못 들었어요! 뒤로 3칸 돌아가요."},
	{"id": "go_island", "title": "폭풍우! 무인도로", "icon": "🌪️", "kind": "go_island", "desc": "거센 파도를 만나 무인도로 떠내려갔어요!"},
	{"id": "hospital", "title": "병원비 & 해외유학", "icon": "🏥", "kind": "pay_bank", "amount": 10, "desc": "여행 중 감기 치료와 견학 비용으로 10만 원을 은행에 내요."},
]

static var _cached_tiles: Array[Dictionary] = []

static func get_tile_world_pos(index: int) -> Vector3:
	if index == 0:
		return Vector3(RING_OFFSET, 0.0, RING_OFFSET)
	elif index < 10:
		return Vector3(FIRST_EDGE_OFFSET - float(index - 1) * EDGE_STEP, 0.0, RING_OFFSET)
	elif index == 10:
		return Vector3(-RING_OFFSET, 0.0, RING_OFFSET)
	elif index < 20:
		return Vector3(-RING_OFFSET, 0.0, FIRST_EDGE_OFFSET - float(index - 11) * EDGE_STEP)
	elif index == 20:
		return Vector3(-RING_OFFSET, 0.0, -RING_OFFSET)
	elif index < 30:
		return Vector3(-FIRST_EDGE_OFFSET + float(index - 21) * EDGE_STEP, 0.0, -RING_OFFSET)
	elif index == 30:
		return Vector3(RING_OFFSET, 0.0, -RING_OFFSET)
	else:
		return Vector3(RING_OFFSET, 0.0, -FIRST_EDGE_OFFSET + float(index - 31) * EDGE_STEP)

static func get_tile_side(index: int) -> int:
	if index < 10:
		return 0
	elif index < 20:
		return 1
	elif index < 30:
		return 2
	return 3

static func get_tile_inward_dir(index: int) -> Vector3:
	var side := get_tile_side(index)
	match side:
		0: return Vector3(0.0, 0.0, -1.0)
		1: return Vector3(1.0, 0.0, 0.0)
		2: return Vector3(0.0, 0.0, 1.0)
		_: return Vector3(-1.0, 0.0, 0.0)

static func _city(idx: int, tname: String, short_name: String, country: String, code: String, group: String, price: int, tolls: Array, desc: String) -> Dictionary:
	var line: int = COLOR_GROUPS[group]["line"]
	return {
		"index": idx,
		"type": "city",
		"name": tname,
		"short_name": short_name,
		"country": country,
		"country_code": code,
		"group": group,
		"line": line,
		"price": price,
		"build": LINE_BUILD_COSTS[line],
		"tolls": tolls,
		"desc": desc,
		"corner": false,
		"is_flagship": false,
		"side": get_tile_side(idx),
		"world_pos": get_tile_world_pos(idx),
	}

static func _special(idx: int, tname: String, short_name: String, country: String, code: String, price: int, toll: int, icon: String, desc: String, is_flagship: bool = false) -> Dictionary:
	return {
		"index": idx,
		"type": "special_asset",
		"name": tname,
		"short_name": short_name,
		"country": country,
		"country_code": code,
		"group": "special",
		"line": get_tile_side(idx),
		"price": price,
		"toll": toll,
		"icon": icon,
		"desc": desc,
		"corner": false,
		"is_flagship": is_flagship,
		"side": get_tile_side(idx),
		"world_pos": get_tile_world_pos(idx),
	}

static func _event(idx: int, ttype: String, tname: String, short_name: String, icon: String, desc: String, corner: bool) -> Dictionary:
	return {
		"index": idx,
		"type": ttype,
		"name": tname,
		"short_name": short_name,
		"icon": icon,
		"desc": desc,
		"corner": corner,
		"is_flagship": false,
		"side": get_tile_side(idx),
		"world_pos": get_tile_world_pos(idx),
	}

static func get_tiles() -> Array[Dictionary]:
	if _cached_tiles.size() == 40:
		return _cached_tiles
	_cached_tiles = [
		# Line 0 (하단, 우→좌, 0~9)
		_event(0, "start", "출발", "출발", "🏁", "세계여행의 시작점! 지나가거나 도착하면 월급 20만 원을 받아요.", true),
		_city(1, "타이베이", "타이베이", "대만", "TW", "g1", 5, [1, 3, 9, 25], "맛있는 야시장과 101타워가 있는 대만의 수도"),
		_event(2, "key", "황금열쇠", "황금열쇠", "🔑", "행운이 가득한 황금열쇠 카드를 1장 뽑아요!", false),
		_city(3, "베이징", "베이징", "중국", "CN", "g1", 8, [1, 4, 18, 45], "만리장성과 자금성이 펼쳐진 중국의 수도"),
		_city(4, "마닐라", "마닐라", "필리핀", "PH", "g1", 8, [1, 4, 18, 45], "따뜻한 바다와 석양이 아름다운 필리핀의 수도"),
		_special(5, "제주도", "제주도", "대한민국", "KR", 20, 30, "🏝️", "건물을 짓지 않아도 통행료 30만 원! 아름다운 대한민국 대표 관광섬"),
		_city(6, "싱가포르", "싱가포르", "싱가포르", "SG", "g2", 10, [1, 6, 27, 55], "머라이언과 정원이 어우러진 깨끗한 도시 국가"),
		_event(7, "key", "황금열쇠", "황금열쇠", "🔑", "행운이 가득한 황금열쇠 카드를 1장 뽑아요!", false),
		_city(8, "카이로", "카이로", "이집트", "EG", "g2", 10, [1, 6, 27, 55], "거대한 피라미드와 스핑크스가 숨 쉬는 이집트의 수도"),
		_city(9, "이스탄불", "이스탄불", "튀르키예", "TR", "g2", 12, [1, 8, 30, 60], "아시아와 유럽을 잇는 신비로운 역사의 도시"),

		# Line 1 (좌측, 하→상, 10~19)
		_event(10, "island", "무인도", "무인도", "🌴", "3턴 동안 쉬어가요! 더블이 나오거나 탈출권·20만 원으로 탈출해요.", true),
		_city(11, "아테네", "아테네", "그리스", "GR", "g3", 14, [1, 10, 35, 70], "파르테논 신전과 올림픽이 탄생한 그리스의 수도"),
		_event(12, "key", "황금열쇠", "황금열쇠", "🔑", "행운이 가득한 황금열쇠 카드를 1장 뽑아요!", false),
		_city(13, "코펜하겐", "코펜하겐", "덴마크", "DK", "g3", 16, [2, 12, 40, 75], "인어공주 동상과 동화 같은 운하의 도시"),
		_city(14, "스톡홀름", "스톡홀름", "스웨덴", "SE", "g3", 16, [2, 12, 40, 75], "노벨상 시상식이 열리는 북유럽 물의 도시"),
		_special(15, "콩코드 여객기", "콩코드", "초음속기", "", 20, 30, "✈️", "하늘을 가르는 초음속 여객기! 건물 없이 통행료 30만 원"),
		_city(16, "베른", "베른", "스위스", "CH", "g4", 18, [2, 14, 45, 80], "알프스 설산과 곰 공원이 유명한 스위스의 수도"),
		_event(17, "key", "황금열쇠", "황금열쇠", "🔑", "행운이 가득한 황금열쇠 카드를 1장 뽑아요!", false),
		_city(18, "베를린", "베를린", "독일", "DE", "g4", 18, [2, 14, 45, 80], "브란덴부르크 문과 예술이 살아 숨 쉬는 독일의 수도"),
		_city(19, "오타와", "오타와", "캐나다", "CA", "g4", 20, [2, 16, 50, 85], "단풍나무와 평화탑이 멋진 캐나다의 수도"),

		# Line 2 (상단, 좌→우, 20~29)
		_event(20, "welfare_receive", "사회복지기금", "복지기금", "🎁", "사회복지기금 접수처에 모아둔 기금을 한 번에 모두 받아요!", true),
		_city(21, "부에노스아이레스", "부에노스", "아르헨티나", "AR", "g5", 22, [2, 18, 55, 95], "남미의 파리라 불리는 정열의 도시"),
		_event(22, "key", "황금열쇠", "황금열쇠", "🔑", "행운이 가득한 황금열쇠 카드를 1장 뽑아요!", false),
		_city(23, "상파울루", "상파울루", "브라질", "BR", "g5", 24, [2, 20, 60, 100], "축구와 삼바의 열기가 넘치는 남미 최대 도시"),
		_city(24, "시드니", "시드니", "호주", "AU", "g5", 24, [2, 20, 60, 100], "오페라 하우스와 하버 브리지가 빛나는 호주의 항구 도시"),
		_special(25, "부산", "부산", "대한민국", "KR", 50, 60, "🌊", "해운대와 광안대교가 멋진 대한민국 제2의 도시! 통행료 60만 원"),
		_city(26, "하와이", "하와이", "미국", "US", "g6", 26, [3, 22, 65, 110], "와이키키 해변과 훌라춤이 반겨주는 태평양의 낙원"),
		_city(27, "리스본", "리스본", "포르투갈", "PT", "g6", 26, [3, 22, 65, 110], "노란 트램이 언덕을 달리는 대서양의 낭만 도시"),
		_special(28, "퀸 엘리자베스 호", "유람선", "호화유람선", "", 30, 25, "🚢", "전 세계 바다를 누비는 초호화 크루즈 여객선! 통행료 25만 원"),
		_city(29, "마드리드", "마드리드", "스페인", "ES", "g6", 28, [3, 24, 70, 120], "왕궁과 열정적인 축구 경기장이 유명한 스페인의 수도"),

		# Line 3 (우측, 상→하, 30~39)
		_event(30, "space", "우주여행", "우주여행", "🚀", "다음 턴에 보드판에서 가고 싶은 칸으로 어디든 로켓 여행!", true),
		_city(31, "도쿄", "도쿄", "일본", "JP", "g7", 30, [3, 26, 75, 130], "도쿄타워와 활기찬 거리가 어우러진 일본의 수도"),
		_special(32, "컬럼비아호", "컬럼비아", "우주왕복선", "", 45, 40, "🛸", "통행료 40만 원! 다른 사람이 우주여행을 출발할 때도 탑승료 20만 원을 받아요"),
		_city(33, "파리", "파리", "프랑스", "FR", "g7", 32, [3, 28, 80, 140], "에펠탑과 루브르 박물관이 있는 예술의 도시"),
		_city(34, "로마", "로마", "이탈리아", "IT", "g7", 32, [3, 28, 80, 140], "콜로세움과 트레비 분수가 있는 천년 역사의 도시"),
		_event(35, "key", "황금열쇠", "황금열쇠", "🔑", "행운이 가득한 황금열쇠 카드를 1장 뽑아요!", false),
		_city(36, "런던", "런던", "영국", "GB", "g8", 35, [4, 30, 90, 160], "빅벤 시계탑과 빨간 2층 버스의 도시"),
		_city(37, "뉴욕", "뉴욕", "미국", "US", "g8", 35, [4, 30, 90, 160], "자유의 여신상과 타임스퀘어가 반짝이는 세계의 중심"),
		_event(38, "welfare_pay", "사회복지기금 접수", "기금접수", "💝", "사회복지기금 15만 원을 저금통에 납부해요!", false),
		_special(39, "서울", "서울", "대한민국", "KR", 100, 200, "👑", "오리지널 부루마불 최강의 땅! 구입 100만 원, 통행료 무려 200만 원!", true),
	]
	return _cached_tiles

static func get_character(char_id: String) -> Dictionary:
	const LEGACY_MAP := {
		"leo": "mochi",
		"ruby": "hachi",
		"popo": "usa",
		"coco": "mong",
		"dino": "bam",
		"momo": "latte",
	}
	var resolved: String = str(LEGACY_MAP.get(char_id, char_id))
	for c in CHARACTERS:
		if c["id"] == resolved:
			return c
	return CHARACTERS[0]

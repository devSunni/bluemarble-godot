# 🎲 오리지널 부루마불 3D (Godot 4 Edition)

**씨앗사 정통 오리지널 부루마불 40칸**을 **Godot 4 3D 미니어처 장난감 보드게임**으로 구현한 4인용 네이티브(Windows PC · Android APK) 프로젝트입니다.

---

## ✨ 주요 특징

### 1. 3D 미니어처 장난감 테이블탑 연출
- **진짜 3D 물리 주사위 (`Dice3D`)**: `RigidBody3D` 주사위 2개가 보드 중앙 아레나에 튕기고 굴러 실제 윗면을 판독하며, 충돌마다 경쾌한 나무 주사위 효과음을 재생합니다.
- **하늘에서 쿵! 떨어지는 3D 건물 (`Board3D`)**: 초록 지붕 별장 · 파랑 타워 빌딩 · 황금 왕관 빨강 호텔이 바운스 + 스쿼시&스트레치 + 먼지 파티클과 함께 세워집니다.
- **3D 동물 캐릭터 말 6종**: 🦁레오(갈기), 🐰루비(토끼귀), 🐼포포(판다귀), 🦊코코(여우귀), 🦖디노(공룡 볏), 🐱모모(고양이귀)가 포물선 점프와 우주여행 로켓 비행으로 보드를 누빕니다.
- **동적 3D 시네마틱 카메라 (`CameraRig`)**: 주사위 줌인 → 말 이동 추적 → 전체 테이블탑 복귀까지 자동 전환되며, 상단 `🎥` 버튼으로 **3D 시네마틱 / 2.5D 전체 시점**을 전환하고 마우스 우클릭·휠로 자유롭게 회전·줌할 수 있습니다.
- **3D 파티클 & 자체 합성 사운드 (`Fx3D`, `SoundFX`)**: 금화 분수·폭죽·플로팅 현금(`+20만 / -30만`), 별도 오디오 파일 없이 동작하는 자체 PCM 신스 효과음 12종 + OS 한국어 TTS 음성 안내.

### 2. 100% 정통 오리지널 씨앗사 부루마불 규칙
- **40칸 정통 세계여행 보드**: `출발(0)` · `무인도(10)` · `사회복지기금(20)` · `우주여행(30)` · `타이베이`~`서울(39)`, 6개 특수 증서, 24종 정통 황금열쇠(`우대권`, `무인도 탈출권`, `반액 대매출`, `정기종합소득세`, `건물 수리비`, `방범비`, 관광여행 등).
- **은행 반액 매각 (50%)**: 건물만 반값에 팔아 땅을 지키거나 증서 전체를 매각 가능 (홀수 가격 도시 반올림 오차 0 검증 완료).
- **로컬 자동 저장 & 이어하기**: `user://bluemarble_classic_save_v1.json` 자동 저장.

---

## 🚀 실행 및 테스트 방법

```powershell
# 1. 프로젝트 실행 (Godot 4.4 ~ 4.8)
godot --path .

# 2. 헤드리스 자동화 테스트 & 100판 시뮬레이션 실행
godot_console --headless --path . --script res://tests/test_runner.gd
```

---

## 📱 Android APK 빌드 준비
[export_presets.cfg](./export_presets.cfg)에 **Windows Desktop (`BlueMarble3D.exe`)** 및 **Android (`com.junjigames.bluemarble3d`, `arm64-v8a`)** 프리셋이 미리 구성되어 있습니다.
1. Godot 4 에디터에서 본 프로젝트를 엽니다.
2. 상단 메뉴 **편집기 → 내보내기 템플릿 관리**에서 현재 버전용 템플릿을 1회 다운로드합니다.
3. **프로젝트 → 내보내기 → Android → 프로젝트 내보내기**를 누르면 바로 `BlueMarble3D.apk`가 생성됩니다.

---

## 📁 프로젝트 구조

```text
bluemarble-godot/
├── project.godot          # Godot 4 프로젝트 설정 (Jua 한국어 폰트, GL Compatibility)
├── export_presets.cfg     # Windows Desktop & Android APK 내보내기 프리셋
├── assets/fonts/
│   └── Jua-Regular.ttf    # 오프라인 한글 폰트 (OFL)
├── scenes/
│   └── main.tscn          # 메인 3D 씬
├── scripts/
│   ├── board_data.gd      # 40칸 정통 보드 · 3D 좌표 · 24종 황금열쇠 · 6종 캐릭터
│   ├── game_engine.gd     # 정통 부루마불 규칙 엔진 · AI · 저장/불러오기
│   ├── board_3d.gd        # 3D 테이블탑 · 40칸 타일 · 3D 건물/말/복지기금 코인
│   ├── dice_3d.gd         # RigidBody3D 물리 주사위 2개
│   ├── camera_rig.gd      # 동적 3D / 2.5D 카메라 & 3D 타일 레이캐스트
│   ├── fx_3d.gd           # 3D 먼지·금화·폭죽 파티클 & 플로팅 현금 라벨
│   ├── sound_fx.gd        # 자체 합성 16-bit WAV 신스 SFX & 한국어 TTS
│   ├── ui_hud.gd          # 로비 · 4인 HUD · 씨앗증서/지폐함/은행매각 모달
│   └── main.gd            # 메인 게임 루프 컨트롤러
└── tests/
    └── test_runner.gd     # 헤드리스 단위 테스트 & 100판 시뮬레이션
```

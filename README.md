# LockscreenTimeSize 0.3.3 (experimental)

iOS 17.0 이상 잠금화면 시계 및 날짜 배율/위치 조절. 기본 폰트를 유지하고 UIView transform을 사용합니다.

## 설치
[Releases](https://github.com/ysoojin/LockscreenTime/releases)에서 RootHide DEB를 다운로드할 수 있습니다 (자동 빌드 성공 후 공개).
[Actions](https://github.com/ysoojin/LockscreenTime/actions)에서 Build DEB 실행을 선택한 뒤 RootHide artifact ZIP을 내려받아 압축 해제하고 DEB를 설치합니다.
RootHide 전용입니다. PreferenceLoader 필요.
패키지 ID: `com.ysoojin.lockscreentimesize`. 이전 `com.local.lockscreentimesize` 패키지는 제거 후 설치하세요. 기존 설정은 새 도메인에 자동 이전되지 않습니다. 설치 후 설정 앱을 완전히 종료하고 다시 실행하세요. 설정이 보이지 않으면 RootHide PreferenceLoader 및 설정 앱의 트윅 주입 여부를 확인하세요.

## 설정
- Enabled: 전체 활성화, 기본 ON.
- Scale: 0.3~1.5, 기본 0.8.
- OffsetX: ±150 pt, OffsetY: ±250 pt.
- DateEnabled: 날짜 활성화, 기본 ON.
- DateScale: 0.3~1.5, 기본 1.0.
- DateOffsetX: ±150 pt, DateOffsetY: ±250 pt.
- X 양수는 오른쪽, Y 양수는 아래쪽. 기본 위치 0.
- 변경 후 설정 하단 Respring 버튼을 누르고 확인하세요. 시스템 서비스가 지원되지 않으면 탈옥 도구에서 수동 리스프링하세요.

## 수동 빌드
RootHide Theos와 패치된 iOS 16.5 SDK 및 Preferences 헤더 필요.
```sh
make clean THEOS_PACKAGE_SCHEME=roothide
make package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=roothide
```

## 테스트 및 복구
Lynx 사용자 지정 폰트와 기존 시계 조절 기능을 끄고 테스트하세요. Designer, DesignerSeconds, AODSeconds도 최초 테스트 시 개별 비활성화 권장.
잠금/해제, AOD, 알림, 충전, 가로 모드를 확인하세요.
문제 발생 시 Choicy에서 트윅을 차단하거나 안전 모드에서 제거합니다.
iOS 17의 날짜 ivar 및 AOD 경로는 실기기 미검증입니다. 날짜 후보가 없으면 변경하지 않으며 인라인 위젯이 함께 이동할 수 있습니다. 과도한 확대/이동은 겹침과 잘림을 유발합니다. 다른 트윅과 transform 충돌 가능성이 있고 기존 Lynx 메모리 오류 해결을 보장하지 않습니다.

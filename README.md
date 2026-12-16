# LockscreenTimeMod 0.3.6 (experimental)

iOS 17.0 이상 잠금화면 시계 글꼴 선택 및 시계/날짜 배율·위치 조절. 글꼴을 선택하지 않으면 iOS 기본 글꼴을 유지하며 배율과 위치는 UIView transform을 사용합니다.

## 설치
[Releases](https://github.com/ysoojin/LockscreenTime/releases)에서 RootHide DEB를 다운로드할 수 있습니다 (자동 빌드 성공 후 공개).
[Actions](https://github.com/ysoojin/LockscreenTime/actions)에서 Build DEB 실행을 선택한 뒤 RootHide artifact ZIP을 내려받아 압축 해제하고 DEB를 설치합니다.
RootHide 전용입니다. PreferenceLoader 필요.
0.3.6부터 표시 이름은 LockscreenTimeMod입니다. 기존 LockscreenTimeSize의 패키지 ID 및 환경설정을 그대로 사용하므로 덮어쓰기 업데이트할 수 있습니다.
패키지 ID: `com.ysoojin.lockscreentimesize`. 이전 `com.local.lockscreentimesize` 패키지는 제거 후 설치하세요. 기존 설정은 새 도메인에 자동 이전되지 않습니다. 설치 후 설정 앱을 완전히 종료하고 다시 실행하세요. 설정이 보이지 않으면 RootHide PreferenceLoader 및 설정 앱의 트윅 주입 여부를 확인하세요.

## 설정
- Enabled: 전체 활성화, 기본 ON.
- 글꼴 파일 추가: 파일 앱에서 최대 20MB의 TTF/OTF 파일을 가져오고 선택합니다. 최대 40개 파일을 로컬에 보관하고 추가 글꼴 선택에서 재선택하거나 추가 글꼴 삭제에서 제거할 수 있습니다. SpringBoard에서 선택된 파일만 프로세스 단위로 등록합니다. 신뢰할 수 있는 글꼴 파일만 사용하세요.
- ClockFontName: 시계 글꼴 선택에서 iOS 글꼴/서체 선택. 기존 글자 크기를 유지합니다. 상단에 저장된 글꼴 이름을 표시합니다. iOS 기본 글꼴 복원 버튼으로 해제할 수 있습니다. 기본값은 미설정입니다.
- Scale: 0.3~1.5, 기본 0.8.
- OffsetX: ±150 pt, OffsetY: ±250 pt.
- DateEnabled: 날짜 활성화, 기본 ON.
- DateScale: 0.3~1.5, 기본 1.0.
- DateOffsetX: ±150 pt, DateOffsetY: ±250 pt.
- X 양수는 오른쪽, Y 양수는 아래쪽. 기본 위치 0.
- 변경 후 설정 하단 Respring 버튼을 누르고 확인하세요. SpringBoard의 트윅이 저장된 요청을 읽고 재시작합니다. 응답하지 않으면 트윅 주입 설정 확인 후 탈옥 도구에서 수동 리스프링하세요.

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
0.3.4 기본 글꼴 선택은 사용자 실기기에서 작동 확인되었습니다. 0.3.5의 파일 가져오기 및 새 Respring 경로는 아직 실기기 미검증입니다. SpringBoard가 선택한 서체를 사용할 수 없거나 시계가 지원되지 않는 렌더러를 사용하면 기본 글꼴을 유지합니다. 설정 앱에서 선택 가능한 추가 설치 글꼴이 SpringBoard에서 보이지 않을 수 있습니다. 글꼴 변경 후 시간 갱신, 잠금화면 편집, AOD, 글자 겹침/잘림, 기본 글꼴 복원을 확인하세요.
iOS 17의 날짜 ivar 및 AOD 경로는 실기기 미검증입니다. 날짜 후보가 없으면 변경하지 않으며 인라인 위젯이 함께 이동할 수 있습니다. 과도한 확대/이동은 겹침과 잘림을 유발합니다. 다른 트윅과 transform 충돌 가능성이 있고 기존 Lynx 메모리 오류 해결을 보장하지 않습니다.

# Mac Power Meter

[English](README.md) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · **한국어** · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [MIT](LICENSE)

Intel Mac 메뉴 막대에서 현재 소비 전력(W)을 확인하고, 외부 전원과 배터리 사용 시의 전력량(kWh)을 따로 누적합니다. 앱 화면은 영어와 중국어 간체를 지원합니다.

<img src="panel-en.png" width="350" alt="Mac Power Meter">

## 빌드 및 실행

macOS 15 이상, AppleSMC의 `PSTR` 센서를 읽을 수 있는 Intel Mac, Swift와 macOS 15 이상 SDK를 포함한 Xcode 명령줄 도구가 필요합니다. Intel MacBook Pro에서 테스트했습니다. Apple Silicon에서는 검증하지 않았습니다.

저장소를 내려받은 뒤 `build.sh`가 있는 폴더에서 실행하세요.

```sh
zsh build.sh
open build/MacPowerMeter.app
```

스크립트가 앱을 빌드하고 로컬에서 임시 서명한 다음 계량 테스트를 실행합니다. 앱을 종료하고 응용 프로그램 폴더로 옮긴 뒤 다시 여세요. 자동 실행하려면 **시스템 설정 → 일반 → 로그인 항목 및 확장 프로그램**에 추가하세요. 한 번에 한 사본만 실행하세요.

## 사용법

- 메뉴 막대의 전력 값을 클릭하면 패널이 열리거나 닫힙니다. 우클릭하면 언어를 바꾸거나 앱을 종료할 수 있습니다.
- 전원별 누적 전력량과 측정 시간, 총전력량을 표시합니다. 팬 속도는 패널이 열린 동안에만 읽습니다.
- **New note**로 작업 이름을 정해 측정하고 **End**로 저장합니다. 전원이 바뀌어도 측정은 계속됩니다. **Reset totals**를 눌러도 진행 중인 기록과 저장한 기록은 유지됩니다.

## 측정 및 저장

약 1초마다 전력을 읽고 연속된 두 값의 평균에 경과 시간을 곱해 전력량을 추정합니다. 평균 50 W로 2시간 사용하면 0.10000 kWh입니다. 콘센트 소비량이나 충전량은 별도로 측정하지 않습니다. 잠자기, 긴 중단, 측정값 누락, 전원 전환 구간은 건너뜁니다. 값을 읽을 수 없으면 대시를 표시합니다.

기록은 `~/Library/Application Support/MacPowerMeter/energy-v1.json` 에만 저장하며 네트워크 통신을 하지 않습니다. 다시 실행하면 저장된 값부터 누적합니다. 강제 종료 시 마지막 약 15초의 기록이 사라질 수 있습니다.

## 기기에서 테스트

임시 기록으로 두 언어의 패널을 확인합니다. 자동 종료될 때까지 패널을 열어 두세요.

```sh
build/MacPowerMeter.app/Contents/MacOS/MacPowerMeter --ui-check --english
build/MacPowerMeter.app/Contents/MacOS/MacPowerMeter --ui-check --chinese
```

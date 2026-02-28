# Gyeol iOS App Integration Guide

이 폴더는 `결` iOS 앱 소스 코드입니다.
현재 레포 루트에 `Gyeol.xcodeproj`가 포함되어 있어 바로 실행할 수 있습니다.

## 1) 프로젝트 열기

- Xcode에서 `/Users/haely/dev/gyeol/Gyeol.xcodeproj` 열기
- Scheme가 `Gyeol`인지 확인

## 2) 로컬 패키지 상태 확인 (`GyeolCore`)

프로젝트에 로컬 패키지(`.`)로 `GyeolCore`가 이미 연결돼 있습니다.
Xcode에서 경고가 보이면 아래로 다시 연결하세요.
- Xcode > File > Add Packages...
- Add Local... > `/Users/haely/dev/gyeol`
- Product: `GyeolCore`

## 3) Required Frameworks

자동 링크가 되지 않으면 아래 프레임워크를 확인하세요.

- Photos
- Vision
- UIKit
- SQLite3

## 4) Privacy Permission

`ios/GyeolApp/App/Info.plist`에 아래 키가 포함되어 있습니다.

- `NSPhotoLibraryUsageDescription`

## 5) Run Flow

1. 앱 실행 후 사진 권한 허용
2. 기준 사진 선택
3. 유사 추천 10장 확인
4. `Refresh`로 중복 최소화 재추천
5. 사진 탭 후 공유시트에서 인스타그램 선택

## 6) 시뮬레이터 테스트용 더미 사진

테스트용 더미 사진 생성:

```bash
swift scripts/generate_dummy_photos.swift
```

생성 카테고리:
- `landscape` (풍경)
- `objects` (물건)
- `portrait` (얼굴/인물)
- `outfit` (옷)
- `food` (음식)
- `cafe` (카페)

부팅된 시뮬레이터 Photos 앱에 일괄 추가:

```bash
xcrun simctl addmedia booted /Users/haely/dev/gyeol/ios/DummyPhotos/*.jpg
```

추가 후 앱에서 `다시 인덱싱`을 누르면 사진 그리드가 채워집니다.

## Notes

- v0.1은 100% 로컬 처리이며 서버를 사용하지 않습니다.
- 기본 인덱싱 범위는 최근 1년입니다.

## Optional: xcodeproj 재생성

프로젝트를 재생성하려면 `xcodeproj` Ruby gem이 필요합니다.

```bash
ruby scripts/generate_xcodeproj.rb
```

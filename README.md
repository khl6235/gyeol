# 결 (gyeol)

`결`은 기준 사진 1장을 고르면 갤러리에서 비슷한 무드의 사진을 추천해 주는 iOS 앱 프로젝트입니다.

v0.1 목표:
- iOS 우선
- 무료 구성(유료 API 없음)
- 온디바이스 처리(Photos + Vision)
- 로컬 저장(SQLite)
- 기본 추천 10장 + `Refresh` 재추천
- 공유시트로 인스타그램 업로드 동선 연결

## Repository Structure

- `Gyeol.xcodeproj`: iOS 실행용 Xcode 프로젝트
- `Sources/GyeolCore`: 추천 엔진/인덱싱 범위/리프레시 상태 등 핵심 도메인 로직
- `Tests/GyeolCoreTests`: 핵심 로직 테스트
- `ios/GyeolApp`: iOS 앱 소스(화면/서비스/뷰모델)
- `scripts/generate_xcodeproj.rb`: Xcode 프로젝트 재생성 스크립트

## GyeolCore (Swift Package)

핵심 타입:
- `PhotoAsset`
- `EmbeddingRecord`
- `RecommendationRequest`
- `RecommendationResult`
- `SimilarityRepository`

핵심 기능:
- 코사인/유클리드 기반 유사도 계산
- 추천 결과 정렬
- Refresh 중복 제외 상태 관리
- 최근 1년 인덱싱 범위 필터

### Test

```bash
swift test
```

## iOS App Source

iOS 앱 코드는 `ios/GyeolApp`에 있습니다.

바로 실행하려면 `Gyeol.xcodeproj`를 Xcode에서 열면 됩니다.

포함 요소:
- `OnboardingView`: 권한 온보딩
- `SeedSelectionView`: 기준 사진 선택 + 인덱싱 상태
- `RecommendationView`: 추천 10장 + Refresh + 공유
- `PhotoLibraryService`: Photos 접근
- `VisionEmbeddingService`: Vision feature print 임베딩
- `SQLiteEmbeddingStore`: 임베딩 로컬 저장
- `IndexingService`: 최근 1년 인덱싱
- `ShareSheet`: `UIActivityViewController` 기반 공유

Xcode 실행/설정 방법은 아래 문서 참고:
- `ios/GyeolApp/README.md`

## Current Branch Flow

- `main`: 안정 릴리스
- `develop`: 통합
- `version/v0.1`: 현재 개발 브랜치

# 명덕 4가족 트리 · 성탄 트리

2026년 성탄맞이 & 한해를 보내며 — 가족·모임이 링크 하나로 함께 장식을 달고 한마디 마음을 남기는 성탄 트리 웹앱입니다.

- 공개 주소: https://moodyfork.github.io/christmas-tree/
- 페이지 전체가 `index.html` 한 파일입니다. 외부 CDN·폰트·이미지 파일이 없어 인터넷이 느려도 그대로 열립니다.

## 무엇이 되나

- 장식 12종을 골라 80자 한마디와 이름과 **숫자 4자리 비밀번호**를 달기 (15개마다 트리 페이지 넘김)
- 장식을 눌러 남긴 마음 읽기, `모두 보기` 전체 목록
- 내 글은 카드에서 **수정 / 삭제** — 남길 때 정한 숫자 4자리를 넣으면 고치거나 지웁니다 (틀리면 "비밀번호가 맞지 않아요")
- 트리 디자인 3종: 양모 펠트(기본) · 종이 공예 · 수채화
- 눈 내리기, 트리 사진(PNG) 저장, 예배 화면(전체화면 슬라이드)
- QR 코드로 주변에 공유 (앱 안에서 직접 생성)

## 저장 방식

지금은 **Supabase 공유 DB** 에 붙어 있습니다. 링크를 여는 누구나 같은 트리를 보고, 남긴 글이 모두에게 보입니다.

- 프로젝트: `https://krgzfpwfdbphdqdslkjb.supabase.co` (새 방식 Publishable Key 사용 — `apikey` 헤더로만 보냅니다)
- 주소·키는 `index.html` 의 `XT_CONFIG` 에 기본값으로 들어 있어 방문자가 따로 설정할 필요가 없습니다. (표 정의는 `supabase/schema.sql`)
- 서버에 닿지 않는 화면(피클 미니앱 등)에서는 자동으로 **이 기기(localStorage)** 저장으로 넘어갑니다.
- 비밀번호는 해시로만 저장합니다(HTTPS는 SHA-256, 그 밖의 화면은 단순 해시). `supabase/schema.sql`의 `update_message_with_pin` / `delete_message_with_pin` 함수가 비밀번호가 맞을 때만 고치고 지웁니다.

## 배포

`main` 브랜치에 푸시하면 `.github/workflows/pages.yml`이 GitHub Pages로 올립니다.
저장소 Settings → Pages → Source를 **GitHub Actions**로 두면 됩니다.

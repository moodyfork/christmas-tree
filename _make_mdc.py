#!/usr/bin/env python3
"""명덕 두나미스&헤세드(mdc) 트리 복제본 만들기 — index.html 을 바탕으로 팀·문구만 바꿉니다.
   실행: python3 work/christmas-tree/_make_mdc.py
   원본(index.html)을 고치면 이 스크립트를 다시 돌려 mdc/index.html 을 갱신하세요.
   (JSC/index.html 과 같은 방식 · 팀 이름만 'mdc')"""
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent
src = (ROOT / "index.html").read_text(encoding="utf-8")
s = src
BADGE = "명덕💒 두나미스&헤세드 🎄"
pairs = [
    # 팀 기본값
    ("var TEAM_DEFAULT = 'default';", "var TEAM_DEFAULT = 'mdc';"),
    # 문서 제목 / 공유 미리보기
    ("<title>명덕💒 4가족 트리 🎄 (IH·JT·KH·SH Family) · 성탄 트리</title>",
     "<title>명덕 두나미스&헤세드 · 성탄 트리</title>"),
    ('<meta name="description" content="성탄의 기쁨과 한 해의 감사를 담아 — 명덕💒 4가족 트리 🎄 (IH·JT·KH·SH Family). 함께 장식을 달고 한마디 마음을 남기는 성탄 트리.">',
     '<meta name="description" content="성탄의 기쁨과 한 해의 감사를 담아 — ' + BADGE + '. 함께 장식을 달고 한마디 마음을 남기는 성탄 트리.">'),
    ('<meta property="og:title" content="성탄의 기쁨과 한 해의 감사를 담아">',
     '<meta property="og:title" content="명덕 두나미스&헤세드 · 성탄 트리">'),
    ('<meta property="og:description" content="명덕💒 4가족 트리 🎄 (IH·JT·KH·SH Family) · 장식을 눌러 마음을 읽고, 한마디 남겨 보세요.">',
     '<meta property="og:description" content="' + BADGE + ' · 장식을 눌러 마음을 읽고, 한마디 남겨 보세요.">'),
    # 기본 배지·제목·부제·주소
    ("  group: '명덕💒 4가족 트리 🎄 (IH·JT·KH·SH Family)',\n  title: '성탄의 기쁨과 한 해의 감사를 담아',\n  sub: '',\n  design: 'felt',\n  snow: '1',\n  link: 'https://moodyfork.github.io/christmas-tree/'",
     "  group: '" + BADGE + "',\n  title: '성탄의 기쁨과 한 해의 감사를 담아',\n  sub: '축복합니다 · 환영합니다',\n  design: 'felt',\n  snow: '1',\n  link: 'https://moodyfork.github.io/christmas-tree/mdc/'"),
    # 관리자 화면 안내 문구 · 첫 화면 기본 글자
    ('placeholder="명덕💒 4가족 트리 🎄 (IH·JT·KH·SH Family)"', 'placeholder="' + BADGE + '"'),
    ('<h1 class="head-title" id="headTitle">우리의 성탄 트리</h1>',
     '<h1 class="head-title" id="headTitle">성탄의 기쁨과 한 해의 감사를 담아</h1>'),
    ('<span class="chip" id="chip">우리의 모임</span>', '<span class="chip" id="chip">' + BADGE + '</span>'),
    # 팀 안내 주석
    ("   (JSC/index.html 은 TEAM_DEFAULT 가 'JSC' 인 복제본입니다) */",
     "   (JSC/index.html 은 TEAM_DEFAULT 가 'JSC', mdc/index.html 은 'mdc' 인 복제본입니다) */"),
]
missing = [a[:70] for a, b in pairs if a not in s]
for a, b in pairs:
    s = s.replace(a, b, 1)

out = ROOT / "mdc"
out.mkdir(parents=True, exist_ok=True)
(out / "index.html").write_text(s, encoding="utf-8")
print("missing:", missing)
print("TEAM_DEFAULT ok:", "var TEAM_DEFAULT = 'mdc';" in s)
print("badge:", s.count(BADGE))
print("written:", (out / "index.html").stat().st_size, "bytes")

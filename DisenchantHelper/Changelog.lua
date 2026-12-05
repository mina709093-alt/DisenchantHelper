-- 업데이트 내역 (상수팩 업데이트 안내 창에 표시됨). 새 버전이 위로 오게 적습니다.
if not SangsuPack or not SangsuPack.RegisterChangelog then return end

SangsuPack:RegisterChangelog("DisenchantHelper", {
  { ver = "1.2.0",
    "아제로스 비서(AzerothCompanion)가 설치되어 있으면 /비서 화면에 추출 제외 아이템 수가 한 줄 나오고, 비서 모듈 목록에 붙습니다. 이 애드온의 기능은 그대로입니다.",
    "비서가 없으면 지금과 똑같이 혼자 동작합니다.",
  },
  { ver = "1.1.0",
    "파티/길드 공유: 내가 툴팁으로 확인한 마력 추출 가능/불가 결과를 같은 파티·길드의 상수팩 사용자와 자동으로 나눕니다. '미확인' 아이템이 줄어듭니다.",
  },
})

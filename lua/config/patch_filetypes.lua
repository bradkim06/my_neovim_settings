-- 패치 파일 형식: diff, git format-patch(gitsendemail), 데비안 패치(dep3patch)
-- 줄 끝의 CR·공백도 내용이라 저장할 때 지우면 안 됨 (init.lua의 StripCR과 conform의 공백 정리가 함께 씀)
return { diff = true, gitsendemail = true, dep3patch = true }

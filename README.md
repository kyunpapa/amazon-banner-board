# 아마존 브랜드샵 디자인 아카이브

국내·해외 스킨케어 브랜드의 Amazon 브랜드샵 배너와 프로모션 배너를 모아 보는 핀터레스트형 아카이브입니다.

- **누구나** 배너를 올릴 수 있고, **관리자 승인 후** 게시됩니다.
- 분류: ① 국내/해외 ② 시즌 ③ 포맷 ④ 브랜드. 시즌·포맷·브랜드는 올리는 사람이 직접 입력하고, 기존 값이 자동완성으로 제안돼 표기가 흩어지지 않습니다.
- 호스팅은 **GitHub Pages**(무료), 이미지·데이터는 **Supabase**(무료 플랜으로 시작 가능)에 저장합니다.

```
├─ index.html          아카이브(갤러리 + 업로드)
├─ admin.html          관리자 승인 페이지
├─ config.js           ← Supabase 주소/키 입력하는 곳
├─ css/style.css
├─ js/common.js, app.js, admin.js
└─ supabase/schema.sql ← Supabase에 한 번 실행
```

> `config.js`를 채우기 전에는 **미리보기 모드**(샘플 이미지)로 동작해서, 설정 전에도 화면을 확인할 수 있어요.

---

## 1. Supabase 설정 (약 10분)

1. [supabase.com](https://supabase.com) 가입 → **New project** 생성 (Region은 `Northeast Asia (Seoul)` 추천)
2. 왼쪽 메뉴 **SQL Editor** → `supabase/schema.sql` 내용을 전부 붙여넣고 **Run**
   - 배너 테이블, 보안 정책(RLS), 이미지 저장소(`banners` 버킷)가 한 번에 만들어져요.
3. **관리자 계정 만들기**: **Authentication → Users → Add user → Create new user**
   - 이메일/비밀번호 입력, **Auto Confirm User** 체크
4. **관리자로 등록**: SQL Editor에서 아래 실행 (이메일만 바꾸기)
   ```sql
   insert into public.admins (user_id)
   select id from auth.users where email = '관리자이메일@회사.com'
   on conflict do nothing;
   ```
5. **외부 회원가입 막기**: **Authentication → Sign In / Providers → Allow new users to sign up** 끄기
   - 관리자 계정 1개만 로그인할 수 있게 됩니다. (외부인은 로그인 없이 업로드만 가능)
6. **Project Settings → API**(또는 Data API)에서 두 값을 복사
   - `Project URL`
   - `anon` `public` 키 (⚠️ `service_role` 키는 절대 쓰지 마세요)

## 2. config.js 입력

```js
window.ARCHIVE_CONFIG = {
  SUPABASE_URL: 'https://abcdefgh.supabase.co',
  SUPABASE_ANON_KEY: 'eyJhbGciOi...',
  ...
};
```
anon 키는 웹페이지에 공개돼도 되는 키예요. 실제 권한은 schema.sql의 보안 정책이 막아 줍니다.

## 3. GitHub Pages 배포

1. GitHub에서 저장소 생성 (예: `amazon-brandshop-archive`) — 또는 기존 저장소 사용
2. 이 폴더의 파일을 전부 업로드 (**Add file → Upload files** 로 드래그해도 됨)
3. 저장소 **Settings → Pages → Build and deployment**
   - Source: `Deploy from a branch` / Branch: `main` / 폴더 `/ (root)` → Save
4. 1~2분 뒤 `https://<아이디>.github.io/<저장소명>/` 에서 열립니다.
   - 관리자 페이지: `.../admin.html`

---

## 사용법

### 올리는 사람 (외부인)
- 오른쪽 위 **배너 올리기** → 이미지 드래그 / 클릭 / **Ctrl+V(스크린샷 붙여넣기)**
- 브랜드·국내/해외·시즌·포맷 입력 → 제출 → "관리자 승인 후 게시" 안내
- 같은 브랜드·시즌·포맷이면 한 번에 여러 장(최대 20장) 올릴 수 있어요.
- 포맷은 이미지 비율을 보고 자동으로 채워 줘요 (가로로 아주 길면 '헤더 스트립', 넓으면 '가로 히어로'). 직접 고쳐도 됩니다.

### 관리자
- `admin.html` 로그인 → **승인 대기 / 게시 중 / 반려** 탭
- 카드에서 브랜드·시즌·포맷 표기를 고친 뒤 **승인** (예: `holiday` → `홀리데이`로 통일)
- 여러 개 선택 후 **선택 승인 / 반려 / 삭제**
- 게시 중인 배너도 **게시 내리기**로 다시 대기 상태로 돌릴 수 있어요.
- 관리자가 로그인한 상태에서 아카이브 페이지에서 올리면 **바로 게시**돼요.

### 보는 사람
- 상단 탭: 전체 / 국내 / 해외
- 시즌·포맷 칩, 브랜드 드롭다운, 검색, 정렬(최신·오래된·브랜드순)
- 필터 상태가 주소에 저장돼서 **링크를 공유하면 같은 필터로 열려요.**
  (예: `...#region=global&season=홀리데이`)
- 카드를 누르면 크게 보기 + 정보 + 출처 링크, ←/→ 키로 넘기기

---

## 참고
- **시즌/포맷/브랜드 기본 제안 목록**은 `js/common.js`의 `DEFAULT_SEASONS`, `DEFAULT_FORMATS`에서 바꿀 수 있어요.
- **파일 크기 제한**: 10MB (`config.js`의 `MAX_FILE_MB`와 `schema.sql`의 `file_size_limit`을 함께 바꾸세요).
- **스팸 대비**: 업로드는 누구나 가능하지만 승인 전엔 게시되지 않아요. 원치 않는 업로드가 많아지면 관리자 페이지에서 일괄 삭제하거나, 링크를 정해진 사람에게만 공유하세요.
- **Supabase 무료 플랜**: 저장공간 1GB, 일주일간 접속이 없으면 프로젝트가 일시정지될 수 있어요(대시보드에서 재개).
- 수집한 배너는 각 브랜드의 저작물이므로, 내부 참고용으로 운영하는 것을 권장합니다.

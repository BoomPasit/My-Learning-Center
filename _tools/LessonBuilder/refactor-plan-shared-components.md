# แผน Refactor: แยก CSS/JS เป็นไฟล์ร่วม (shared component) + จัดโครงสร้างให้ตรงกันทุกไฟล์

สถานะ: **✅ ทำเสร็จแล้ว** (2026-08-17 — วันเดียวกับที่บันทึกแผน)

## สรุปผลจริงหลังทำเสร็จ

- สร้าง `<subject>/_shared/style.css` + `_shared/quiz-engine.js` ครบทั้ง 4 วิชา (OS, DataCom, ComSys, AIEmpowered)
- แปลง `lesson-XX.html` ทั้ง 27 ไฟล์ (OS×7, DataCom×7, ComSys×6, AIEmpowered×7) ให้ `<link>`/`<script src>`
  แทนการ embed — ขนาดไฟล์ลดลงเฉลี่ย ~40-60% ต่อไฟล์ (ตัดฟอนต์ base64 ที่ซ้ำ 27 รอบออกเหลือรอบเดียวต่อวิชา)
- **พบระหว่างทำจริง:** ไฟล์ DataCom มี CSS drift จริง (7 variant ไม่เหมือนกัน ต่างจาก OS/ComSys/AIEmpowered ที่
  identical ทุกไฟล์ในวิชาเดียวกัน) — แก้ด้วยการ union รวมทุก selector ที่ต่างกันจากทั้ง 7 ไฟล์เข้าเป็น
  `_shared/style.css` เดียว (170 unique CSS rule blocks) แทนที่จะเลือกไฟล์ใดไฟล์หนึ่งเป็นต้นแบบเฉยๆ — ป้องกัน
  ไม่ให้ diagram ที่ใช้ class เฉพาะบทหายไปเงียบๆ ยืนยันด้วยการเปิดจริงในเบราว์เซอร์ทุกวิชา (0 console error,
  ทุก SVG มี bounding box ที่ถูกต้อง, quiz คลิกตอบได้จริง)
- แก้ `.github/workflows/deploy.yml` เพิ่ม step "Sync CSS to S3" และ "Sync JS to S3" แยกจาก HTML (คนละ
  content-type: `text/css`, `text/javascript`) + เพิ่ม `**.css`/`**.js` ใน path trigger — ตรวจ YAML valid
  ด้วย `pyyaml` ก่อน commit
- อัปเดต `LessonBuilder/PROMPT.md` และ `.claude/skills/lesson-builder/SKILL.md` ให้สะท้อนสเปกใหม่ (ไม่ embed
  CSS/JS อีกต่อไป, ต้องเช็ค deploy.yml) สำหรับวิชาใหม่ที่จะสร้างต่อไป

วันที่บันทึกแผนเดิม: 2026-08-17

## เป้าหมาย (ตามที่ผู้ใช้ยืนยันแล้ว)

1. ทุกไฟล์ `lesson-XX.html` ในทุกวิชา (OS, DataCom, ComSys, AIEmpowered) มีโครงสร้างตรงกันเป๊ะ
2. ส่วนที่ซ้ำกันทุกไฟล์ (CSS ทั้งก้อน + ฟอนต์ base64 + JS quiz engine) แยกออกเป็นไฟล์ร่วม (component) จริงๆ แทนที่จะฝังซ้ำในทุกไฟล์
3. ยืนยันแล้วว่า **ยอมแลก**: แต่ละไฟล์จะไม่ standalone/พกไฟล์เดียวได้อีกต่อไป (ต้องมีโฟลเดอร์ `_shared/` อยู่ข้างๆ) แลกกับไฟล์เล็กลงมาก/ไม่ซ้ำซ้อน — ยังเปิดออฟไลน์ผ่าน double-click ได้เหมือนเดิม (แค่ต้องอยู่ในโฟลเดอร์เดิม)

## สิ่งที่ต้องแก้เพิ่ม (เพิ่งค้นพบระหว่างคุย — สำคัญ ห้ามลืม)

**`.github/workflows/deploy.yml`** ตอนนี้ sync ขึ้น S3 เฉพาะไฟล์ `.html` เท่านั้น:
```
aws s3 sync . "s3://$BUCKET" \
  --exclude "*" \
  --include "*.html" \
  --exclude "terraform/*" \
  --exclude "*/_build/*" \
  --delete \
  ...
```
ต้องเพิ่ม `--include "*.css"` และ `--include "*.js"` (พร้อม content-type ที่ถูกต้องต่อประเภทไฟล์ — ตอนนี้ script set `--content-type "text/html; charset=utf-8"` ตายตัว ต้องแยก step หรือแยกคำสั่ง sync ต่อประเภทไฟล์ เพราะ .css ต้อง `text/css`, .js ต้อง `text/javascript` ไม่งั้นเบราว์เซอร์บางตัวอาจไม่ยอมรัน/ไม่ยอมใช้สไตล์)

## โครงสร้างไฟล์ที่จะได้หลัง refactor

```
OS/
├── _shared/
│   ├── style.css      (CSS ทั้งก้อน + @font-face base64 ของวิชา OS — สี accent ส้ม)
│   └── quiz-engine.js  (TOC builder, progress bar, quiz engine, gantt drawer — เหมือนกันทุกวิชา แค่โหลดแยกไฟล์)
├── index.html
├── lesson-01.html ... lesson-07.html   (แต่ละไฟล์เหลือแค่ <link>/<script src> + เนื้อหา)
├── source/
└── _build/

DataCom/_shared/... (สี accent ฟ้า)
ComSys/_shared/...  (สี accent ม่วง)
AIEmpowered/_shared/... (สี accent teal)
```

**หมายเหตุ:** `quiz-engine.js` เนื้อหาเหมือนกันทุกวิชา 100% (มาจาก `LessonBuilder/template-js.txt` ตัวเดียวกัน) — จะแยกไฟล์ต่อวิชาก็ได้ (ง่ายกว่า ไม่ต้องกังวลเรื่อง cross-folder path) หรือจะทำเป็นไฟล์ร่วมระดับ root (`/shared/quiz-engine.js`) ก็ได้ (ประหยัดพื้นที่กว่านิดหน่อย แต่ path อ้างอิงข้ามโฟลเดอร์ซับซ้อนขึ้น) — **แนะนำแยกต่อวิชาเหมือน style.css เพื่อความเรียบง่ายและ isolation** (วิชาไหนพังไม่กระทบวิชาอื่น)

## ขั้นตอนที่ต้องทำ (ลำดับแนะนำ)

### ขั้นที่ 0 — เตรียม canonical structure ก่อนแยกไฟล์จริง
1. เลือกไฟล์ต้นแบบ 1 ไฟล์ที่โครงสร้างดีที่สุด (แนะนำ `OS/lesson-04.html` — เคยใช้เป็นต้นแบบให้ agent อื่นอ้างอิงมาตลอด)
2. เขียน spec โครงสร้าง HTML skeleton ที่ทุกไฟล์ต้อง "ตรงกันเป๊ะ" ให้ชัดเจนเป็นลายลักษณ์อักษร เช่น:
   - ลำดับ element ใน `<head>`: charset → viewport → title → link stylesheet
   - ลำดับใน `<body>`: `#progress-wrap` → `.shell` → `nav#toc` (มี `.toc-home`, `#tocbtn`, `h2`, `ol#toclist`, `.toc-meta`) → `main` → `.wrap` → เนื้อหา section → `button#top` → `script src`
   - ชื่อ class/id ที่ต้องตรงกันเป๊ะทุกไฟล์ (`.box.note`, `.box.goals`, `.box.recap`, `.quiz[data-quiz]`, ฯลฯ)
3. ตรวจ 26 ไฟล์ปัจจุบันเทียบกับ spec นี้ ว่าไฟล์ไหนเบี้ยว (มีโอกาสสูงเพราะสร้างจาก agent คนละรอบ คนละ session, บางไฟล์ถูก assemble จาก body-XX.html คนละแบบ)

### ขั้นที่ 1 — สร้างไฟล์ shared ต่อวิชา (ทำ 1 ครั้ง)
สำหรับแต่ละวิชา (4 วิชา):
1. ดึง `<style>...</style>` ทั้งก้อนจากไฟล์ต้นแบบของวิชานั้น (สีธีมถูกต้องอยู่แล้ว) → บันทึกเป็น `<subject>/_shared/style.css` (ตัดแท็ก `<style>`/`</style>` ออก เหลือแต่เนื้อ CSS)
2. ดึง `<script>...</script>` (JS engine จาก template-js.txt) → บันทึกเป็น `<subject>/_shared/quiz-engine.js` (ตัดแท็ก `<script>`/`</script>` ออก)
3. ตรวจว่าทั้ง 2 ไฟล์นี้เหมือนกันทุกวิชายกเว้นสี accent ใน style.css (เพื่อ sanity check ว่าไม่มีวิชาไหนหลุด custom CSS เพิ่มเข้าไปโดยไม่ตั้งใจ)

### ขั้นที่ 2 — แปลงทุก lesson-XX.html (26 ไฟล์)
ต่อไฟล์:
1. เอา `<style>...</style>` ก้อนใหญ่ออก แทนด้วย `<link rel="stylesheet" href="_shared/style.css">`
2. เอา JS engine `<script>...</script>` ก้อนท้ายไฟล์ออก (แต่**เก็บ**ส่วนที่เป็น per-lesson data ถ้ามี — ตรวจให้ดีว่า template-js.txt ไม่มีส่วนที่ inject ข้อมูลเฉพาะบท) แทนด้วย `<script src="_shared/quiz-engine.js"></script>` ก่อน `</body>`
3. จัดโครงสร้างเนื้อหาให้ตรงตาม spec ขั้นที่ 0 (แก้ลำดับ/ชื่อ class ที่เบี้ยว) — **ห้ามแตะเนื้อหาบทเรียน/quiz JSON เอง** แก้แค่โครง HTML รอบนอก
4. ตรวจว่า path `href="_shared/style.css"` และ `src="_shared/quiz-engine.js"` เป็น relative path ถูกต้อง (ไฟล์ lesson อยู่ root ของวิชา, `_shared/` เป็น subfolder — ใช้ `_shared/xxx` ไม่ใช่ `./_shared/xxx` หรือ `../`)

**แนะนำ:** แตกเป็น background agent ต่อวิชา (4 ตัว) เหมือนที่เคยทำกับงานอื่นในเซสชันนี้ เพราะเป็นงานซ้ำแบบเดิม 4 รอบ (คนละวิชา) ทำพร้อมกันได้

### ขั้นที่ 3 — แก้ deploy.yml
เพิ่ม `--include "*.css"` และ `--include "*.js"` ในคำสั่ง `aws s3 sync` — แยก content-type ให้ถูกประเภท (อาจต้องแยกเป็น 3 คำสั่ง sync: html/css/js คนละ content-type หรือใช้ `--content-type` แบบ auto-detect ของ aws cli ถ้ารองรับ ต้องเช็คของจริงตอนทำ)

### ขั้นที่ 4 — ทดสอบก่อน push (ต้องทำจริง อย่าข้าม)
1. เปิดทุกวิชาอย่างน้อย 1 บทต่อวิชา (4 ไฟล์) ผ่าน local static server (`python -m http.server`) เช็ค:
   - CSS โหลดถูกต้อง (สีธีม, ฟอนต์, dark mode)
   - Quiz engine ทำงาน (คลิกตอบได้, TOC sidebar auto-highlight, progress bar ขยับ)
   - Console ไม่มี error (โดยเฉพาะ 404 ของ `_shared/*`)
2. เช็คว่า `index.html` ของแต่ละวิชา (ที่ไม่ได้เปลี่ยน เพราะมันไม่มี quiz/style เยอะขนาดนั้น — เป็นไปได้ว่าไม่ต้องแตะเลย) ยังลิงก์เข้า lesson ได้ปกติ
3. `git diff --stat` ดูภาพรวมว่าจำนวนบรรทัดลดลงเยอะแค่ไหน (คาดว่าจะลดหลาย MB เพราะฟอนต์ base64 ไม่ต้องซ้ำ 26 รอบอีกต่อไป)

### ขั้นที่ 5 — commit + push
Commit message ควรอธิบายทั้ง breaking change (ไม่ standalone อีกต่อไป) และเหตุผล (ลด duplication, ทุกไฟล์โครงสร้างตรงกัน)

## ความเสี่ยง/สิ่งที่ต้องระวัง

- **อย่าลืมแก้ deploy.yml** — ถ้าลืม เว็บจริงจะพังทันทีหลัง deploy (หา CSS/JS ไม่เจอ กลายเป็นหน้าขาวไม่มีสไตล์ ปุ่ม quiz ไม่ทำงาน)
- ไฟล์ `lesson-XX.html` ที่เคยเปิดแบบไฟล์เดี่ยว (เช่นถ้าผู้ใช้เคย save/แชร์ไฟล์เดียวไปที่อื่น) จะพังเพราะหา `_shared/` ไม่เจอ — เป็น breaking change ที่ต้องแจ้งผู้ใช้ตอนจบงานด้วย
- ต้องตรวจให้แน่ใจว่า template-js.txt ไม่มีส่วนไหนที่ต้องเปลี่ยนต่อบท (เช่น hardcode เลขบทหรือ URL) — ถ้ามีต้องแยกออกมาเป็น inline script สั้นๆ ต่อไฟล์ ไม่ใช่ยกไปรวมใน shared ทั้งหมด
- LessonBuilder/PROMPT.md ต้องอัปเดตด้วยหลัง refactor เสร็จ (ตอนนี้เขียนไว้ว่า "ทั้งหมดในไฟล์เดียว ไม่มี build step" ซึ่งจะไม่จริงอีกต่อไปสำหรับวิชาที่ refactor แล้ว — ต้องระบุด้วยว่าบทเรียนใหม่ที่จะสร้างต่อไปควรทำตามแบบเก่า (standalone) หรือแบบใหม่ (shared component) ตั้งแต่ต้น

## เมื่อพร้อมทำต่อ

บอกแค่ "ทำตามแผน refactor เลย" หรือ "ทำตามแผนใน LessonBuilder/refactor-plan-shared-components.md" ก็เพียงพอให้เริ่มงานต่อได้ทันทีโดยไม่ต้อง re-derive บริบทใหม่

# ⚠️ พฤติกรรมแปลกๆ ของ Quiz ที่ agent มักทำโดยไม่รู้ตัว

พบจากการไล่ตรวจย้อนหลังจริงทั้ง 4 วิชา (OS, DataCom, ComSys, AIEmpowered) — เขียน quiz เสร็จรอบแรกมักมี bias
พวกนี้ติดมาโดยไม่ได้ตั้งใจ (เป็นแนวโน้มธรรมชาติของโมเดลตอนสร้างตัวเลือก ไม่ใช่แค่ความสะเพร่า)
**เขียนให้ถูกตั้งแต่แรกดีกว่าต้องมาไล่แก้ทีหลัง** — รอบก่อนต้องแตก background agent แยกไล่แก้ทั้ง 4 วิชาเพราะสะสมปัญหาไว้เยอะ

## 5 pattern ที่ต้องระวัง

1. **ตำแหน่งเฉลยกระจุกที่ตัวเลือกแรก (A)** — เคยตรวจเจอบางไฟล์ `correct=0` ทุกข้อ 100% (เดาว่า "A ถูกเสมอ"
   ได้เลยโดยไม่ต้องอ่านโจทย์) ให้ตั้งใจสลับตำแหน่งเฉลย (`correct` index) ไปมาแบบกระจายเท่าๆ กันในแต่ละชุด
   ไม่ใช่วางคำตอบที่คิดออกก่อนไว้ตัวเลือกแรกเสมอ
2. **คำตอบที่ถูกยาว/ละเอียดกว่าตัวลวงอย่างเห็นได้ชัด** — เคยตรวจเจอไฟล์หนึ่งที่ตัวถูกเป็นตัวเลือกที่ยาวที่สุดถึง
   96% ของข้อทั้งหมด (เดาจาก "ยาวสุด=ถูก" ได้เลย) ให้เขียนตัวลวงให้ยาว/มีรายละเอียดใกล้เคียงกับตัวถูก
   อย่าปล่อยให้ตัวถูกเป็นตัวเดียวที่อธิบายละเอียด
3. **ตัวลวงใช้คำเชิงเบ็ดเสร็จ** ("เสมอ", "ไม่มีทาง", "ทุกกรณี") **ขณะตัวถูกใช้คำมีเงื่อนไข** — เป็น tell-word
   คลาสสิกที่เดาได้โดยไม่ต้องรู้เนื้อหา หลีกเลี่ยงคำเบ็ดเสร็จในตัวลวง เว้นแต่ตัวถูกก็ใช้คำเบ็ดเสร็จเหมือนกัน
4. **ตัวลวงข้ามหมวดที่ชัดเจนว่าไม่เกี่ยว** เช่น ใส่ "เพราะกฎหมายกำหนด..." ในคำถามเชิงเทคนิคล้วน —
   สามัญสำนึกกำจัดได้ทันทีไม่ต้องรู้เนื้อหาวิชา ตัวลวงทุกตัวต้องเป็น misconception ที่สมเหตุสมผลในหมวดเดียวกับ
   คำถามจริงๆ
5. **ข้อ tf เอียงไปทาง "ถูก"** — ถ้าเขียนข้อความจริงบ่อยกว่าข้อความเท็จ นักเรียนจะเดา "ถูก" ไว้ก่อนได้เปรียบ
   ให้สลับให้จำนวนข้อจริง/เท็จใกล้เคียงกัน

## ทางลัดตรวจสอบตัวเองก่อนส่งงาน

หลังเขียน quiz ทุกชุดของบทเสร็จ รันสคริปต์แบบนี้นับการกระจายของ `correct` index (แยก mc/tf):

```python
import re, json
from collections import Counter

html = open("lesson-XX.html", encoding="utf-8").read()
blocks = re.findall(r'<script type="application/json">(.*?)</script>', html, re.S)
mc_c, tf_c = Counter(), Counter()
for b in blocks:
    data = json.loads(b)
    for q in data.get("questions", []):
        if q["type"] == "mc": mc_c[q["correct"]] += 1
        elif q["type"] == "tf": tf_c[q["correct"]] += 1
print("mc:", dict(mc_c), "tf:", dict(tf_c))
```

ถ้ากระจุกที่ index เดียวเกิน ~40% ของทั้งหมด ให้สลับตำแหน่งใหม่ก่อนส่งงาน — วิธีสลับที่ปลอดภัย (ไม่กระทบเนื้อหา):
สลับ**ทั้งอ็อบเจกต์ตัวเลือก** (`{t, why}`) ไปมา ไม่ใช่แค่สลับ index ตัวเลข เพราะ `why` ต้องผูกกับ `t` ของ
ตัวเลือกนั้นเสมอ ห้ามแยกสลับ

## ตัวอย่างสคริปต์สลับตำแหน่งเฉลยแบบสมดุล (ใช้ได้กับทั้งไฟล์)

```python
import re, json, random
from collections import defaultdict

def fix_block(m, rr=defaultdict(int), tf_rr=[0]):
    data = json.loads(m.group(2))
    for q in data.get("questions", []):
        if q["type"] == "mc":
            opts = q["options"]; n = len(opts)
            correct_obj = opts[q["correct"]]
            rest = [o for i, o in enumerate(opts) if i != q["correct"]]
            random.shuffle(rest)
            target = rr[n] % n; rr[n] += 1
            q["options"] = rest[:target] + [correct_obj] + rest[target:]
            q["correct"] = target
        elif q["type"] == "tf":
            target = tf_rr[0] % 2; tf_rr[0] += 1
            if target != q["correct"]:
                q["options"] = q["options"][::-1]
                q["correct"] = target
    return m.group(1) + "\n" + json.dumps(data, ensure_ascii=False, indent=2) + "\n" + m.group(3)

html = open("lesson-XX.html", encoding="utf-8").read()
new_html = re.sub(r'(<script type="application/json">)(.*?)(</script>)', fix_block, html, flags=re.S)
open("lesson-XX.html", "w", encoding="utf-8").write(new_html)
```

ตรวจซ้ำหลังรัน: `json.loads()` ทุก block ต้องผ่าน, นับ tag balance (`div`/`svg`/`table`/`script`/`h2`/`h3`)
ก่อน-หลังต้องเท่าเดิม เพราะแก้แค่ข้อความใน JSON ไม่ควรกระทบ HTML ส่วนอื่นเลย

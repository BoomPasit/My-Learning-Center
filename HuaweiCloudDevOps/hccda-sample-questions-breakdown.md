# Sample Questions — สรุปประเด็นที่ถาม พร้อมคำตอบ

ชุดตัวอย่างในคอร์สมี 30 ข้อ แบ่งเป็น True/False 10, Single Choice 10, Multiple Choice 10

ผมไม่ได้ลอกโจทย์มาทั้งดุ้น (เป็นเนื้อหาลิขสิทธิ์ของ Huawei) แต่เรียบเรียงว่าแต่ละข้อ**วัดอะไร**
พร้อมคำตอบและเหตุผล ซึ่งใช้ทบทวนได้ตรงกว่าอ่านโจทย์ซ้ำ

> คำตอบด้านล่างเป็นการวิเคราะห์ของผม ไม่ใช่เฉลยทางการ — ในหน้าเว็บต้องกดส่งก่อนถึงเห็นเฉลย

---

## True / False (10 ข้อ)

| # | ประเด็นที่วัด | ตอบ | เหตุผล |
|---|---|---|---|
| 1 | SWR ใช้งานเดี่ยว ๆ ได้ไหม | False | SWR เป็น image registry ที่ใช้แยกเดี่ยวได้ ไม่ได้บังคับว่าต้องคู่กับ CCE/CCI |
| 2 | DevOps = ชุดเครื่องมือ | False | DevOps เป็นวัฒนธรรมและแนวปฏิบัติ เครื่องมือเป็นแค่ตัวช่วย — **ข้อนี้ออกบ่อยมาก** |
| 3 | monolith มีข้อจำกัด เลยควรใช้ microservice เสมอ | False | ขึ้นกับขนาดทีมและความซับซ้อน ระบบเล็กใช้ monolith ดีกว่า |
| 4 | ServiceComb เป็นองค์ประกอบสำคัญ (crucial) ของ ServiceStage | **False** | ยืนยันจากเฉลยจริงในหน้าเว็บ — ServiceComb เป็นแค่หนึ่งใน microservice framework ที่ ServiceStage/CSE รองรับ (ร่วมกับ Spring Cloud, Dubbo, go-chassis) ไม่ใช่องค์ประกอบที่ขาดไม่ได้ |
| 5 | ASM ไม่รุกล้ำโค้ด ทำ lifecycle + traffic management เข้ากับ K8s/Istio | True | |
| 6 | service mesh โปร่งใสต่อแอป ทำเป็น proxy เบา ๆ วางข้างโค้ด | True | นี่คือนิยาม sidecar |
| 7 | Spring Cloud Huawei เขียนด้วย Go ได้ | False | เป็น framework ฝั่ง Java ถ้าจะใช้ Go ต้อง go-chassis / ServiceComb |
| 8 | container ใช้ copy-on-write ลบไฟล์คือ mask ไม่ใช่ลบจริง | True | ไฟล์ใน layer ล่างยังอยู่ แค่ถูกบังใน layer บน |
| 9 | service mesh ทำ governance ได้โดยไม่แก้โค้ดบริการ | True | |
| 10 | Pod คือหน่วยที่เล็กที่สุดที่สร้างและจัดการได้ใน Kubernetes | True | |

---

## Single Choice (10 ข้อ)

| # | ประเด็นที่วัด | ตอบ | เหตุผล |
|---|---|---|---|
| 1 | ข้อไหน**ผิด**เกี่ยวกับ continuous integration | tests are driven by development | กลับหัวกลับหาง — ใน CI/TDD คือ test ขับ development ไม่ใช่ทางกลับกัน |
| 2 | คำสั่งอัปโหลด image ขึ้น repository | `docker push` | ตัวลวงคือ images / search / pull |
| 3 | วิธี enable service governance มีกี่แบบ | 2 | แบบรุกล้ำโค้ด (SDK/framework) กับแบบไม่รุกล้ำ (service mesh) |
| 4 | ข้อไหน**ถูก**เกี่ยวกับ ServiceStage | ข้อที่บอกว่า deploy ลง CCE cluster ได้ตรง | ตัวลวงบอกว่าไม่รองรับ .NET / Go / ห้าม deploy บน ECS — ผิดหมด ServiceStage รองรับหลายภาษาและหลาย runtime |
| 5 | ข้อไหน**ผิด**ใน twelve-factor | implicit declaration of dependencies | ของจริงคือ **explicit** — ต้องประกาศ dependency ชัดเจน |
| 6 | ข้อไหน**ผิด**เกี่ยวกับ agile | plan-driven | agile คือ value-driven ปรับตามการเปลี่ยนแปลง ตรงข้ามกับ plan-driven ของ waterfall |
| 7 | หลังสร้าง CCE cluster แล้วอะไร**แก้ไม่ได้** | network model | จำนวน node เพิ่มลดได้, control plane scale ขยายได้, version อัปเกรดได้ — แต่ network model ต้องเลือกตั้งแต่ตอนสร้าง |
| 8 | volume แบบไหนที่ mount file system ของ node เข้า pod | `hostPath` | emptyDir = พื้นที่ชั่วคราวตามอายุ pod, ConfigMap/Secret = ข้อมูล config |
| 9 | Service type สำหรับ discovery + LB ภายใน cluster เท่านั้น | `ClusterIP` | NodePort/LoadBalancer เปิดออกนอก, Headless ไม่มี LB ให้ |
| 10 | workload สำหรับงาน batch ที่รันทุกชั่วโมง | `CronJob` | Job รันครั้งเดียว ถ้ามีตารางเวลาต้อง CronJob |

---

## Multiple Choice (10 ข้อ)

| # | ประเด็นที่วัด | ตอบ | เหตุผล |
|---|---|---|---|
| 1 | syntax ของ label selector | ถูกทั้งหมด | equality-based รองรับ `=`, `==`, `!=` ส่วน set-based รองรับ `in`, `notin`, `exists`, `!key` |
| 2 | component ไหนอยู่บน worker node | kubelet, kube-proxy, container runtime | Controller Manager อยู่ control plane — **ข้อนี้ต้องได้** |
| 3 | ข้อไหนถูกเกี่ยวกับ CCI | จ่ายตามที่ container ใช้จริง / รองรับ GPU กับ Ascend / รองรับ Kata Containers | ที่ผิดคือข้อที่บอกว่าต้องสร้าง cluster ก่อน — CCI เป็น serverless ไม่ต้องมี cluster |
| 4 | มาตรการความปลอดภัยช่วง coding และ building | code security review, compiler security options, code scanning + เคลียร์ alarm | security & privacy impact assessment อยู่ช่วงออกแบบ ไม่ใช่ coding/building |
| 5 | คุณสมบัติของ microservice | deploy แยกอิสระได้ / เลือกเทคโนโลยีได้อิสระ / เพิ่มความซับซ้อน | ที่ผิดคือบอกว่า Spring Cloud เป็น non-intrusive — Spring Cloud รุกล้ำโค้ด ตัวที่ไม่รุกล้ำคือ service mesh |
| 6 | หน้าที่ของ spring-cloud-starter-huawei-config | CSE config center, `@PropertySource`, `@RefreshScope` | ServerList/IPing/ServerListUpdater เป็นของฝั่ง load balancing ไม่ใช่ config |
| 7 | ชนิด cgroup กับหน้าที่ | ถูกทั้งหมด | cpu = จำกัด CPU, cpuset = ผูก core และ memory node, memory = จำกัดหน่วยความจำ, blkio = จำกัด I/O |
| 8 | scenario การใช้งาน Istio | e-commerce, government/enterprise, video services | black-box testing เป็นวิธีทดสอบ ไม่ใช่ scenario ธุรกิจ |
| 9 | load balancing policy ที่ Istio รองรับ | ถูกทั้งหมด | ROUND_ROBIN, LEAST_CONN, RANDOM, PASSTHROUGH |
| 10 | ข้อเสียของแอปแบบเดิมเทียบ cloud native | คาดเดาไม่ได้ / ทรัพยากรซ้ำซ้อนขยายไม่ได้ / monolith ที่ผูกกันแน่น | OS abstraction เป็นข้อดีของ cloud native ไม่ใช่ข้อเสียของแบบเดิม |

---

## สิ่งที่ชุดตัวอย่างบอกเป็นนัย

**ถามซ้ำเรื่อง intrusive vs non-intrusive มากผิดปกติ** — โผล่ในข้อ T/F 5, 6, 9, single 3 และ multiple 5 รวมแล้ว 5 ข้อจาก 30 นี่คือแก่นที่ข้อสอบจริงจะวนถามแน่นอน ต้องตอบได้ทันทีว่า Spring Cloud/ServiceComb = รุกล้ำ (ต้องแก้โค้ด, ผูกกับภาษา) ส่วน Istio/ASM = ไม่รุกล้ำ (sidecar, ภาษาอะไรก็ได้)

**Kubernetes ถามระดับใช้งานจริง ไม่ใช่ท่องนิยาม** — เลือก Service type ให้ตรงโจทย์, เลือก workload ให้ตรงงาน, จำ volume type, รู้ว่า component ไหนอยู่ฝั่งไหน

**บทที่ต้องระวังคือ DevSecOps** — ถามทั้งนิยาม DevOps, หลัก agile, twelve-factor, CI และมาตรการความปลอดภัยแยกตาม phase ทั้งที่คลิปสั้นแค่ 29 นาที แต่น้ำหนักถึง 15%

**CCE ถามข้อจำกัดที่แก้ทีหลังไม่ได้** — network model เป็นจุดที่ข้อสอบชอบ ตอนทำ lab ให้สังเกตด้วยว่าตอนสร้าง cluster มีอะไรบ้างที่เลือกได้ครั้งเดียว

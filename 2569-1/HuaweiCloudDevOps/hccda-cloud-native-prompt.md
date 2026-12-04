# Prompt สำหรับ Claude Code — สร้างหน้าสรุปติว HCCDA – Cloud Native

> วิธีใช้: เปิด repo ที่เก็บสรุปบทเรียนอยู่ แล้ววางทั้งไฟล์นี้เป็น prompt แรก
> ก่อนวาง ให้เติมส่วน `[กรอกเอง]` ในหัวข้อ "น้ำหนักข้อสอบ" ให้ครบก่อน (ได้จากบท Exam Outline)

---

## บริบท

ผมเป็นนักศึกษา Computer Engineering กำลังเตรียมสอบ **HCCDA – Cloud Native** ของ Huawei Cloud
สอบวันที่ 17 กันยายน 2026 — ข้อสอบ 180 นาที เกณฑ์ผ่าน 60 จาก 100 สอบได้ครั้งเดียว
แบ่งเป็น theory (ถูก/ผิด, เลือกตอบเดี่ยว, เลือกตอบหลายข้อ) และ lab (ลงมือทำจริง)

ผมต้องการหน้าสรุปสำหรับอ่านทบทวนเอง แทนการนั่งดูวิดีโอคอร์สรวม 5 ชั่วโมง
ในโปรเจกต์นี้ผมมีสรุปบทเรียนชุดอื่นอยู่แล้ว — **ให้อ่านโครงสร้างและสไตล์ของไฟล์เดิมก่อน แล้วทำอันใหม่ให้เข้าชุดกัน** ถ้ายังไม่มี ให้เริ่มจากศูนย์ตามสเปกด้านล่าง

---

## สิ่งที่ต้องการ

หน้าเว็บสรุปแบบ interactive ครอบคลุม 8 บท เนื้อหาเป็น**ภาษาไทย** แต่คงศัพท์เทคนิคเป็นภาษาอังกฤษไว้ (Pod, Deployment, sidecar, ...) เพราะข้อสอบเป็นภาษาอังกฤษ — ทุกคำศัพท์สำคัญต้องจำรูปอังกฤษได้

### น้ำหนักข้อสอบ theory (จาก exam outline ทางการ)

```
บท 3 Kubernetes                : 19 %
บท 5 Microservice Architecture : 19 %
บท 2 Containers                : 15 %
บท 7 Cloud Native DevSecOps    : 15 %
บท 4 Huawei Container Services : 14 %
บท 1 Cloud Native Overview     :  9 %
บท 6 Istio                     :  9 %
```

บทที่น้ำหนักสูงให้เขียนละเอียดกว่า มี diagram และ flashcard มากกว่าตามสัดส่วน
สังเกตว่า Microservice น้ำหนักเท่า Kubernetes ทั้งที่คลิปสั้นกว่ามาก — บทนี้ต้องเขียนให้ลึกกว่าที่คอร์สให้มา

### เนื้อหาแต่ละบท

**1. Cloud Native Overview** — นิยามตาม CNCF, สี่เสาหลัก (container / microservices / service mesh / DevOps + declarative API), 12-Factor App, แผนที่ว่าบริการ Huawei ตัวไหนรับหน้าที่เสาไหน

**2. Containers** — namespace (แยก view), cgroups (จำกัด resource), UnionFS (image เป็น layer), Dockerfile, container lifecycle ครบทุก state, มาตรฐาน OCI, ความต่าง Docker กับ containerd, container ต่างจาก VM ยังไง

**3. Kubernetes** — control plane (api-server, etcd, scheduler, controller-manager) กับ node (kubelet, kube-proxy) และลำดับเหตุการณ์ตอน `kubectl apply` จนเกิด Pod จริง; workload ทั้งหมด (Pod, Deployment, ReplicaSet, StatefulSet, DaemonSet, Job, CronJob) พร้อมโจทย์ว่าเคสไหนใช้ตัวไหน; Service ทั้ง 4 แบบ + Ingress; ConfigMap/Secret; PV/PVC/StorageClass; HPA; label & selector; rolling update กับ rollback

**4. Huawei Cloud Container Services** — CCE, CCE Turbo, CCI, SWR แต่ละตัวคืออะไรและเลือกใช้เมื่อไหร่; network model สามแบบของ CCE (VPC network / Tunnel / Cloud Native 2.0) ต่างกันตรงไหน; การผูกกับ ELB, EVS, SFS, OBS; flow การ push image ขึ้น SWR; **container-based cloud migration solution** — ขั้นตอนย้ายแอปเดิมขึ้น container บน Huawei Cloud

**5. Microservice Architecture** — เส้นทาง monolith → SOA → microservices ข้อดีข้อเสียแต่ละแบบ; องค์ประกอบที่ขาดไม่ได้ (service registry/discovery, config center, load balancing, circuit breaker, distributed tracing); ServiceStage กับ CSE รองรับอะไรบ้าง

**6. Istio** — แนวคิด service mesh และเหตุผลว่าทำไมต้องยก network logic ออกจากโค้ด; data plane (Envoy sidecar) กับ control plane (istiod) แบ่งงานกันยังไง; CRD หลัก VirtualService / DestinationRule / Gateway / ServiceEntry แต่ละตัวคุมอะไร; use case: canary, A/B testing, fault injection, retry, timeout, circuit breaking, mTLS; ASM ของ Huawei

**7. Cloud Native DevSecOps** — Agile/Scrum, วัฒนธรรม DevOps, CI/CD; กรอบ HE2E ครบทุกช่วง และ CodeArts แต่ละ service (Req, Repo, Check, Build, Deploy, Pipeline, TestPlan, Artifact) แมปกับช่วงไหน; shift-left security; **serverless programming และ Huawei Cloud FunctionGraph** — อยู่ในบทนี้ตาม outline ทางการ อย่าลืม

**8. สรุปก่อนสอบ** — หน้ารวมตารางเทียบทั้งหมดในที่เดียว ไว้อ่านรอบสุดท้ายคืนก่อนสอบ

### ฟีเจอร์ที่ต้องมี

- **Diagram เป็น inline SVG** (ห้ามใช้รูปจากภายนอก) อย่างน้อย: สถาปัตยกรรม Kubernetes, flow การสร้าง Pod, data plane vs control plane ของ Istio, HE2E pipeline
- **ตารางเทียบ** สำหรับจุดที่ข้อสอบชอบหลอก: CCE vs CCE Turbo vs CCI vs SWR / Deployment vs StatefulSet vs DaemonSet / ClusterIP vs NodePort vs LoadBalancer vs Ingress / ConfigMap vs Secret / VM vs container
- **Flashcard** พลิกดูคำตอบได้ แยกตามบท เน้นคำศัพท์อังกฤษ
- **ข้อสอบจำลอง** รูปแบบเดียวกับของจริง: ถูก/ผิด, เลือกตอบเดี่ยว, เลือกตอบหลายข้อ — สุ่มลำดับ, เฉลยพร้อมคำอธิบายว่าทำไมตัวเลือกอื่นผิด, สรุปคะแนนตอนจบและชี้ว่าบทไหนควรกลับไปอ่าน
- **บันทึกความคืบหน้า** ว่าอ่านบทไหนจบแล้ว และคะแนน quiz ล่าสุด ใช้ localStorage หุ้ม try/catch ทุกจุด และต้องแสดงผลถูกต้องเมื่อยังไม่มีข้อมูล
- **โน้ตย่อ** ให้พิมพ์เพิ่มเองได้ในแต่ละบท เก็บใน localStorage เหมือนกัน

### ข้อห้าม

- ห้ามคัดลอกสไลด์หรือ transcript ของคอร์ส Huawei มาลงตรงๆ (ห้ามยกประโยค/ข้อความจากสไลด์มาวางทั้งดุ้น) — แต่**เนื้อหาหลักและขอบเขตยังต้องยึดตามสไลด์เป็นหลัก** ห้ามเขียนออกนอกเรื่องจากความรู้ทั่วไปที่ไม่ตรงกับสิ่งที่สไลด์สอน วิธีที่ถูกต้องคือ**อธิบายเนื้อหาเดียวกับที่สไลด์มีด้วยคำพูด/ประโยคของตัวเอง** (paraphrase ไม่ใช่ plagiarize) ขยายความให้เข้าใจง่ายขึ้นเหมือนตอนฟังบรรยาย ไม่ใช่แต่งเนื้อหาใหม่ที่ไม่มีในสไลด์มาแทน — ถ้าจะเสริมความรู้นอกสไลด์จริงๆ (เพราะจำเป็นต่อการสอบ) ให้แยกใส่กล่อง `.extra` ให้ชัดเจนว่าเป็นส่วนเสริม ไม่ปนกับเนื้อหาหลักจากสไลด์
- ห้ามใช้ข้อสอบเก่าหรือ exam dump ทุกชนิด ข้อสอบจำลองให้แต่งขึ้นใหม่จากเนื้อหาที่สรุป
- ห้ามใส่รูป โลโก้ หรือไฟล์จากภายนอก ทุกอย่างต้องอยู่ในไฟล์เดียว

---

## ลำดับการทำ

ทำทีละส่วนแล้วให้ผมดูก่อนไปต่อ อย่าเขียนรวดเดียวจบ:

1. โครงหน้า + navigation + ระบบธีม + design plan
2. บท 3 (Kubernetes) และบท 5 (Microservice) — 19% เท่ากัน หนักสุดสองบทนี้
3. บท 2 (Containers) และบท 7 (DevSecOps) — 15% เท่ากัน
4. บท 4 (Huawei Container Services) 14%
5. บท 1 (Overview) และบท 6 (Istio) — 9% เท่ากัน เขียนกระชับได้
6. Flashcard + ข้อสอบจำลอง (จำนวนข้อต่อบทให้ล้อกับ % ข้างบน)
7. บท 8 หน้าสรุปรวม + เก็บงานให้เรียบร้อย

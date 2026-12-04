# Deploy My Learning Center ขึ้น AWS

เอกสารนี้เป็นทั้งคู่มือรันและบทเรียน อ่านไล่จากบนลงล่างได้เลย

**สถานะตอนนี้**

| | |
|---|---|
| เครื่องมือ (terraform, aws, gh, git) | ✔ ติดตั้งครบ |
| โค้ด Terraform + workflow ของ CD | ✔ เขียนครบ `terraform validate` ผ่าน |
| repo บน GitHub | ✔ https://github.com/BoomPasit/My-Learning-Center |
| AWS credential | ✔ IAM user `terraform-cli` (ขั้นที่ 2) |
| Budget กันบิลบานปลาย | ✔ เตือนที่ $0.01 (ขั้นที่ 2.5) |
| `terraform apply` | ✔ 11 resource บัญชี `010724906998` |
| CD ผ่าน GitHub Actions | ✔ วิ่งสำเร็จ ไฟล์ .html 13 ตัวอยู่บน S3 |
| **เว็บ** | ✔ **https://d2np1r69z44okt.cloudfront.net** |

---

## แนวคิดก่อนแตะโค้ด

Terraform ทำงานด้วยหลักเดียว: **คุณเขียนว่าอยากให้ปลายทางเป็นยังไง แล้วมันไปทำให้เป็นแบบนั้น**
ไม่ใช่สคริปต์ที่สั่งทีละขั้น ("สร้าง bucket แล้วสร้าง distribution แล้ว...")
แต่เป็นการประกาศสภาพสุดท้าย แล้ว Terraform คิดเองว่าต้องสร้าง/แก้/ลบอะไรบ้าง

สิ่งที่ทำให้มันรู้ว่าต้องทำอะไรคือ **state** — ไฟล์ `terraform.tfstate` ที่จดว่า
"ครั้งก่อนฉันสร้างอะไรไว้บ้าง" ทุกครั้งที่รัน มันจะเทียบ 3 อย่าง:

```
โค้ดที่คุณเขียน   ⟷   state   ⟷   ของจริงบน AWS
```

ต่างเมื่อไหร่ = มีงานต้องทำ นี่คือเหตุผลว่าทำไม state ถึงสำคัญมาก และทำไมห้ามลบทิ้ง

**วงจรที่ใช้จริงมีแค่ 3 คำสั่ง**

| คำสั่ง | ทำอะไร | อันตรายไหม |
|---|---|---|
| `terraform init` | โหลดปลั๊กอิน AWS ลงโฟลเดอร์ ทำครั้งเดียวตอนเริ่ม | ไม่ |
| `terraform plan` | เทียบ 3 ฝั่งข้างบน แล้วบอกว่าจะทำอะไร | ไม่ — อ่านอย่างเดียว |
| `terraform apply` | ลงมือทำตาม plan (ถามยืนยันก่อน) | ใช่ |

`plan` ปลอดภัยเสมอ รันบ่อยแค่ไหนก็ได้ — ให้เป็นนิสัยว่าดู plan ก่อน apply ทุกครั้ง

---

## เส้นแบ่งระหว่าง Terraform กับ GitHub Actions

**อ่านหัวข้อนี้ก่อนหัวข้ออื่น** เพราะเป็นการตัดสินใจที่กำหนดหน้าตาของทุกไฟล์ในโปรเจกต์

โปรเจกต์นี้มีเครื่องมือสองตัวที่แตะ AWS ได้ กติกาคือ **ของชิ้นเดียวห้ามมีเจ้าของสองคน**

| | ดูแลอะไร | รันจากไหน | เปลี่ยนบ่อยแค่ไหน |
|---|---|---|---|
| **Terraform** | โครงสร้าง — bucket, distribution, IAM, policy | เครื่องคุณ | นาน ๆ ครั้ง |
| **GitHub Actions** | เนื้อหา — ไฟล์ `.html` ที่อยู่ใน bucket | เครื่องของ GitHub | ทุก push |

ตอนแรกโปรเจกต์นี้มีไฟล์ `uploads.tf` ที่ให้ Terraform อัปไฟล์ `.html` เองด้วย
`aws_s3_object` **ไฟล์นั้นถูกลบทิ้งแล้ว** เพราะพอมี CD เข้ามาก็จะกลายเป็นสองเจ้าของทันที

อาการที่จะเจอถ้าปล่อยให้ทับกัน:

- `terraform plan` ขึ้น `~ update` ให้ไฟล์ที่คุณไม่ได้แก้ (เพราะ CD ไปทับของบน S3
  ไปแล้ว แต่ Terraform ยังจำ etag ของ apply ครั้งก่อน)
- ลบบทเรียนออกจาก repo แล้ว state ยังจำว่ามี — ต้องมาไล่ล้างเอง
- ที่แย่ที่สุด: apply กับ CD วิ่งไล่กันจน "ของบน S3" ขึ้นกับว่าใครวิ่งทีหลัง

**หลักที่ใช้ได้เกินโปรเจกต์นี้:** แบ่งงานตาม *อัตราการเปลี่ยน* ไม่ใช่ตามความสามารถของเครื่องมือ
Terraform อัปไฟล์ได้ ไม่ได้แปลว่าควรอัป — โครงสร้างเปลี่ยนปีละครั้ง เนื้อหาเปลี่ยนทุกวัน
ยัดของสองจังหวะนี้ไว้ใน state ก้อนเดียวกันคือเอาปัญหามาใส่ตัวโดยไม่ได้อะไรกลับมา

ผลพลอยได้: state ของ Terraform เล็กลงมาก (11 resource แทนที่จะเป็น 24)
และมันจะรู้เฉพาะสิ่งที่มันดูแลจริง ไม่มีวันโกหก

---

## สิ่งที่โค้ดชุดนี้จะสร้าง

```
   คุณแก้ .html  ──►  git push  ──►  GitHub Actions
                                          │  (ขอ credential ชั่วคราวด้วย OIDC)
                                          │
                       aws s3 sync ───────┤
                                          │
                       invalidate ────────┤
                                          │
                                          ▼
   เบราว์เซอร์ ──https──►  CloudFront ──OAC(SigV4)──►  S3 bucket
                          (cert ฟรีของ           (private สนิท
                           *.cloudfront.net)      เข้าตรงจากเน็ตไม่ได้)
   └─────────────── Terraform สร้างส่วนนี้ ───────────────┘
```

| ไฟล์ใน `_tools/terraform/` | หน้าที่ |
|---|---|
| `versions.tf` | ล็อกเวอร์ชัน terraform และ provider |
| `providers.tf` | ตั้ง region + tag อัตโนมัติ |
| `variables.tf` | ค่าที่ปรับได้ (ชื่อโปรเจกต์, region, price class, ชื่อ repo) |
| `s3.tf` | bucket + ปิด public + policy ที่ให้เฉพาะ CloudFront อ่าน |
| `cloudfront.tf` | OAC, CloudFront function, distribution |
| `functions/rewrite-index.js` | เติม `/index.html` ให้ path ที่เป็นโฟลเดอร์ |
| `cicd.tf` | OIDC provider + IAM role ที่ GitHub Actions สวมเวลา deploy |
| `outputs.tf` | พิมพ์ URL และคำสั่งที่ต้องเอาไปรันต่อ |

| ไฟล์นอก `_tools/terraform/` | หน้าที่ |
|---|---|
| `.github/workflows/deploy.yml` | สคริปต์ CD ที่ GitHub รันให้ทุกครั้งที่ push |
| `.gitignore` (ราก) | กัน `source/` 88 MB และ `_build/` ไม่ให้ขึ้น GitHub |
| `.gitattributes` | บังคับ LF ให้เหมือนกันระหว่าง Windows กับเครื่อง Linux ของ CI |

**ไฟล์ที่จะขึ้นเว็บ:** `index.html`, `OS/*.html` (4), `DataCom/*.html` (8) = 13 ไฟล์
`source/` (PDF, notebook, screenshot ~88 MB) และ `_build/` **ไม่ขึ้น** — ถูกกันไว้ 2 ชั้นคือ
`.gitignore` (ไม่ขึ้น repo ตั้งแต่ต้น) และธง `--exclude` ใน `deploy.yml` (เผื่อหลุดชั้นแรก)

---

## ขั้นที่ 1 — ติดตั้งเครื่องมือ

> ✔ ติดตั้งครบแล้วทุกตัว — ข้ามขั้นนี้ไปได้

```powershell
# เก็บคำสั่งไว้เผื่อต้องลงเครื่องใหม่
# winget install --id Hashicorp.Terraform -e   # สังเกต: Hashicorp ตัว C เล็ก ไม่ใช่ HashiCorp
# winget install --id Amazon.AWSCLI -e
# winget install --id GitHub.cli -e
```

ปิดแล้วเปิด terminal ใหม่ (ให้ PATH อัปเดต) แล้วเช็ก:

```powershell
terraform version   # v1.15.8
aws --version       # aws-cli/2.36.21
gh --version        # 2.97.0
git --version       # 2.55.0
```

---

## ขั้นที่ 2 — สร้าง credential ให้ Terraform

ขั้นนี้ต้องกดใน AWS Console เอง คนอื่นทำแทนไม่ได้

ตอนนี้คุณมีแค่ **root user** (อีเมลที่ใช้สมัคร) ซึ่ง **ห้ามเอามาสร้าง access key**
เพราะกุญแจของ root ทำได้ทุกอย่างรวมถึงปิดบัญชี หลุดเมื่อไหร่คือจบ

ทำตามนี้ใน [AWS Console](https://console.aws.amazon.com/):

1. ค้นหา **IAM** → เมนู **Users** → **Create user**
2. ตั้งชื่อ เช่น `terraform-cli` → **ไม่ต้อง** ติ๊ก "Provide user access to the console"
3. หน้า permissions → **Attach policies directly** → ติ๊ก `AdministratorAccess`
   - รู้ไว้ว่านี่กว้างเกินความจำเป็น ของจริงในบริษัทจะให้เฉพาะ S3 + CloudFront + IAM ที่ต้องใช้
   - ตอนเรียนคนเดียวในบัญชีตัวเอง ยอมรับได้ แต่อย่าติดนิสัยไปใช้ที่ทำงาน
4. สร้างเสร็จ → เข้าไปที่ user → แท็บ **Security credentials** → **Create access key**
   → เลือก **Command Line Interface (CLI)** → ติ๊กยอมรับ → **Create**
5. จะได้ **Access key ID** กับ **Secret access key** — secret จะโชว์ **ครั้งเดียวเท่านั้น**

จากนั้นในเครื่อง:

```powershell
aws configure
```

กรอก 4 บรรทัด:

```
AWS Access Key ID     : AKIA................
AWS Secret Access Key : ........................................
Default region name   : ap-southeast-1
Default output format : json
```

ค่าจะไปอยู่ที่ `C:\Users\Boom\.aws\credentials` — Terraform อ่านจากตรงนั้นเอง
**ห้ามพิมพ์ key ลงในไฟล์ `.tf` เด็ดขาด** เพราะ `.tf` เป็นไฟล์ที่ตั้งใจให้ commit
(สังเกตว่า key คู่นี้เป็นความลับ *อย่างเดียว* ในโปรเจกต์นี้ — ฝั่ง GitHub ไม่มีเลย
เพราะใช้ OIDC ดูหัวข้อ "เรื่อง credential" ข้างล่าง)

ทดสอบว่าเชื่อมได้จริง:

```powershell
aws sts get-caller-identity
```

ได้ JSON ที่มี Account กับ Arn = ผ่าน

---

## ขั้นที่ 2.5 — กันบิลบานปลาย (ทำก่อน apply)

✔ ทำแล้ว — `My Zero-Spend Budget` เตือนที่ $0.01 ส่งเข้า boompasit@gmail.com

Budget **ไม่ได้กันเงินไม่ให้ไหลออก** มันเป็นสัญญาณเตือนควันไฟ ไม่ใช่หัวฉีดดับเพลิง
AWS ไม่มีปุ่ม "ห้ามเกิน $5 แล้วปิดเลย" ให้กด เพราะการปิดบริการกลางคันจะทำให้ระบบ
ของคนที่ใช้งานจริงพัง สิ่งที่ได้คือเมลบอกว่า "เริ่มมีค่าใช้จ่ายแล้วนะ" ซึ่งพอสำหรับที่นี่
เพราะเว็บ static ขนาดนี้ควรอยู่ที่ **0 บาท** ตลอด เห็นเมลเมื่อไหร่แปลว่ามีอะไรผิดปกติ

### ขั้นตอน

ต้องล็อกอินด้วย **root user** (อีเมลที่ใช้สมัคร) — IAM user ธรรมดาเปิดหน้า Billing ไม่ได้
จนกว่า root จะไปเปิดสวิตช์ **IAM user and role access to billing information** ให้ก่อน

1. คลิกชื่อบัญชีมุมขวาบน → **Billing and Cost Management**
2. เมนูซ้าย → **Budgets** → **Create budget**
3. เลือก **Use a template (simplified)** → การ์ด **Zero spend budget**
4. **Email recipients** ใส่อีเมลตัวเอง → **Create budget**
5. แถมอีกอย่างตอนอยู่หน้านี้: **Billing preferences** → เปิด **AWS Free Tier alerts**

ทำไมเลือก Zero spend แทน "$1 budget": อยากรู้ตั้งแต่บาทแรก ไม่ใช่ตอนใกล้ถึงเพดาน

### เรื่องที่ทำให้งงตอนไปเปิดดูทีหลัง

**เพดานเขียนว่า $1 แต่เตือนที่ $0.01** — ไม่ได้ตั้งผิด เทมเพลตจงใจทำแบบนี้
ตัวเลขที่มีผลจริงคือ threshold ของ *notification* ไม่ใช่ตัวเลข budget limit
และ threshold เป็นชนิด `ABSOLUTE_VALUE` = นับเป็นดอลลาร์ตรง ๆ ไม่ใช่ % ของเพดาน
(ถ้าเป็น `PERCENTAGE` ที่ 1% วันหลังขยับเพดานเป็น $10 มันจะเงียบจนถึง $0.10 โดยไม่รู้ตัว)

**เตือนช้าได้ถึง 8–12 ชม.** AWS อัปเดตข้อมูลค่าใช้จ่ายวันละ ~3 รอบ ไม่ใช่ real-time

**Free Tier alerts กับ Budget คนละจังหวะกัน** — ตัวแรกเตือน *ก่อน* เริ่มเสียเงิน
(ใช้โควตาฟรีไปถึง 85%) ตัวหลังเตือน *หลัง* เสียไปแล้ว $0.01 ควรมีทั้งคู่

**2 budget แรกฟรี** หลังจากนั้น $0.02/budget/วัน — อันเดียวพอ

**Region selector ไม่ต้องสนใจ** ข้อมูลบิลอยู่ที่ `us-east-1` เสมอ Console สลับให้เอง
ไม่เกี่ยวกับที่เราตั้ง default region เป็น `ap-southeast-1`

### ตรวจทีหลังด้วย CLI

```powershell
aws budgets describe-budgets --account-id <เลขบัญชี>
```

ดู `CalculatedSpend.ActualSpend` — ถ้ายังเป็น `0.0` แปลว่าที่วิ่งอยู่ยังฟรีจริง

### ทำไมไม่เขียน Budget เป็น Terraform

Terraform มี `aws_budgets_budget` ให้ใช้ แต่ตัวนี้ไม่ควรอยู่ใน state ชุดเดียวกับเว็บ
ด้วยเหตุผล 2 ข้อ:

- **ของที่เป็นตาข่ายนิรภัย ไม่ควรอยู่ในมือของสิ่งที่มันคอยเฝ้า** — วันที่สั่ง
  `terraform destroy` มันจะลบตาข่ายทิ้งไปพร้อมกับของที่กำลังเฝ้าอยู่
- มันต้องมีอยู่ **ก่อน** `apply` ครั้งแรก ซึ่งเป็นไปไม่ได้ถ้ามันเกิดจาก apply เอง

ถ้าอยากได้เป็นโค้ดจริง ๆ ให้แยกเป็น state คนละชุด ไม่ใช่ยัดรวมในโฟลเดอร์นี้

---

## ขั้นที่ 3 — สร้างโครงสร้างบน AWS

```powershell
cd C:\Users\Boom\My-Learning-Center\terraform

terraform init      # ✔ รันไปแล้ว — โหลด aws v6 + random v3 ลง .terraform/
terraform fmt       # ✔ จัดฟอร์แมตแล้ว
terraform validate  # ✔ ผ่านแล้ว: "Success! The configuration is valid."
terraform plan      # ✔ ต้องมี credential จากขั้นที่ 2 ก่อน
```

`plan` ควรขึ้น **Plan: 11 to add, 0 to change, 0 to destroy**

| กลุ่ม | จำนวน |
|---|---|
| S3 — random suffix, bucket, public access block, ownership, policy | 5 |
| CloudFront — OAC, function, distribution | 3 |
| CD — OIDC provider, IAM role, role policy | 3 |

ไม่มีรายการไฟล์ `.html` ใน plan เลย และนั่นถูกต้องแล้ว — ไฟล์เว็บเป็นงานของ CD
(ดูหัวข้อ "เส้นแบ่ง" ข้างบน)

> โฟลเดอร์ `.terraform/` หนัก **871 MB** (ตัวปลั๊กอิน AWS ใหญ่มากเป็นปกติ)
> มันอยู่ใน `.gitignore` แล้ว และลบทิ้งได้ตลอด แค่ `terraform init` ใหม่ก็ได้กลับมา

วิธีอ่าน plan — ดูสัญลักษณ์หน้าบรรทัดพอ:

| สัญลักษณ์ | ความหมาย |
|---|---|
| `+` | สร้างใหม่ |
| `~` | แก้ของเดิมในที่ |
| `-/+` | **ลบแล้วสร้างใหม่** ← ตัวนี้ต้องดูดี ๆ เสมอ |
| `-` | ลบ |
| `(known after apply)` | ค่าที่ AWS จะออกให้ตอนสร้างจริง เช่น ARN |

ถ้าพอใจ:

```powershell
terraform apply
```

พิมพ์ `yes` ตอนถาม **CloudFront ใช้เวลา 3–8 นาที** ที่จะกระจายไปทุก edge — ปกติ ไม่ได้ค้าง

เสร็จแล้วจะได้:

```
site_url = "https://d1a2b3c4d5e6f7.cloudfront.net"
```

**เปิดตอนนี้จะยังไม่มีอะไร** เพราะ bucket ยังว่างเปล่า — เนื้อหาจะขึ้นในขั้นที่ 4

---

## ขั้นที่ 4 — ต่อสาย CD แล้ว deploy ครั้งแรก

repo `BoomPasit/My-Learning-Center` มีโค้ดครบแล้ว รวมทั้ง `.github/workflows/deploy.yml`
แต่ workflow ยังไม่รู้ว่าจะไป deploy ที่ไหน — ต้องกรอกค่าจาก `terraform apply` ให้มันก่อน

**4.1 ดึงคำสั่งที่ต้องรัน**

```powershell
cd C:\Users\Boom\My-Learning-Center\terraform
terraform output -raw github_setup_commands
```

จะได้ประมาณนี้ (ค่าจริงต่างจากนี้ — พวกนี้รู้ได้หลัง apply เท่านั้น จึงพิมพ์เองล่วงหน้าไม่ได้):

```powershell
gh secret set AWS_DEPLOY_ROLE_ARN --body 'arn:aws:iam::123456789012:role/my-learning-center-github-deploy'
gh variable set AWS_REGION --body 'ap-southeast-1'
gh variable set AWS_S3_BUCKET --body 'my-learning-center-a3f91c02'
gh variable set AWS_CLOUDFRONT_ID --body 'E1A2B3C4D5E6F7'
gh variable set AWS_CACHE_SECONDS --body '300'
```

**คัดลอกไปวางรันในโฟลเดอร์ราก** (`C:\Users\Boom\My-Learning-Center` ไม่ใช่ใน `_tools/terraform/`)
เพราะ `gh` ดูจาก remote ของ git ในโฟลเดอร์ปัจจุบันว่าจะตั้งค่าให้ repo ไหน

> **`secret` กับ `variable` ต่างกันตรงไหน**
> `secret` = GitHub ปิดบังในหน้า log และเปิดดูย้อนหลังไม่ได้เลย
> `variable` = ดูค่าได้ตลอด โผล่ใน log ปกติ
> ARN มีเลขบัญชี AWS อยู่ข้างในเลยเก็บเป็น secret ส่วนชื่อ bucket / distribution id
> รู้ไปก็เข้าไม่ได้อยู่ดี (bucket ปิดสนิท) เก็บเป็น variable จะดีบักง่ายกว่าเพราะเห็นค่าจริง

**4.2 ยิง workflow**

```powershell
cd C:\Users\Boom\My-Learning-Center
gh workflow run deploy.yml     # กดรันมือ ไม่ต้องรอแก้ไฟล์
gh run watch                   # ดูผลสด ๆ ในเทอร์มินัล
```

ผ่านครบทุก step แล้วเปิด `site_url` ได้เลย — เนื้อหาจะขึ้นครบ 13 หน้า

> **ถ้ารันก่อนกรอกค่า** workflow จะพังที่ step แรกสุด (`Check configuration`)
> พร้อมข้อความบอกว่าขาดตัวไหน นี่ตั้งใจให้เป็นแบบนั้น — ดีกว่าปล่อยให้ไปพังกลางทาง
> ด้วย error เรื่อง credential ซึ่งชี้ไปผิดจุด

---

## ขั้นที่ 5 — วงจรทำงานประจำวัน

ตั้งแต่นี้ไป การอัปเดตเว็บเหลือ 3 คำสั่ง ไม่ต้องแตะ Terraform และไม่ต้องมี AWS credential
ในเครื่องที่แก้ด้วยซ้ำ:

```powershell
git add -A
git commit -m "เพิ่มบทเรียน OS 02"
git push
```

ประมาณ 1 นาทีเว็บอัปเดตเอง ดูสถานะได้ด้วย `gh run watch` หรือปล่อยไว้เฉย ๆ

**เพิ่มบทเรียนใหม่** เช่น `2569-1/OS/lesson-02.html` — ไม่ต้องแก้โค้ดอะไรเลย ธง `--include "*.html"`
ใน `deploy.yml` เจอเอง

**ลบบทเรียน** — ลบไฟล์แล้ว push ธง `--delete` จะลบของบน S3 ตามให้
(นี่คือข้อดีของ `sync` เทียบกับ `cp` — เว็บจะ "ตรงกับ repo" เสมอ ไม่มีของค้าง)

**อยากอัปไฟล์ชนิดอื่นด้วย** เช่นรูปภาพ — ต้องเพิ่ม step ใหม่ใน `deploy.yml`
อย่าไปเติม `--include "*.png"` ใน step เดิม เพราะ step นั้นบังคับ
`--content-type "text/html; charset=utf-8"` ให้ทุกไฟล์ รูปจะพัง

**แก้โครงสร้าง** (เปลี่ยน region, price class, เพิ่มโดเมน) — อันนั้นเป็นงานของ Terraform
กลับไปที่ขั้นที่ 3 `terraform plan` แล้ว `apply`

---

## ขั้นที่ 6 — รื้อทิ้งเมื่อไม่ใช้แล้ว

```powershell
terraform destroy
```

ลบทุกอย่างที่โค้ดนี้สร้าง — นี่คือข้อได้เปรียบใหญ่ของ Terraform เทียบกับคลิกใน console
ที่มักลืมของค้างไว้แล้วโดนเก็บเงินย้อนหลัง

**ข้อควรรู้หลังแยกหน้าที่แล้ว:** `destroy` จะเจอ error ว่า bucket ไม่ว่าง
เพราะไฟล์ที่ CD อัปขึ้นไปไม่ได้อยู่ใน state ของ Terraform มันเลยไม่รู้ว่าต้องลบก่อน
ล้างเองก่อนหนึ่งคำสั่ง:

```powershell
aws s3 rm "s3://$(terraform output -raw bucket_name)" --recursive
terraform destroy
```

นี่คือ *ราคา* ที่จ่ายให้กับการแยกเจ้าของ — คุ้มกว่าปัญหาที่หลีกเลี่ยงได้เยอะ
แต่ควรรู้ไว้ก่อนเจอ

---

## เรื่อง credential — จุดที่ต่างจากบทความทั่วไปมากที่สุด

บทความส่วนใหญ่จะบอกให้สร้าง IAM user แล้วเอา access key ไปแปะใน GitHub Secrets
เราไม่ทำแบบนั้น เพราะ key แบบนั้น:

- ไม่มีวันหมดอายุ หลุดไปแล้วใช้ได้ตลอดจนกว่าจะรู้ตัวและไปเพิกถอน
- ใช้ได้จากทุกที่บนโลก ไม่ผูกกับ repo ไหน branch ไหนเลย
- ต้องหมุนเองเป็นระยะ ซึ่งไม่มีใครทำจริง

เราใช้ **OIDC** แทน:

```
GitHub ออก token ชั่วคราว  ─►  ข้างในเขียนว่า repo ไหน branch ไหน เซ็นด้วยกุญแจ GitHub
            │
            ▼
AWS STS ตรวจลายเซ็น + ตรวจว่า sub ตรงกับที่เราเขียนไว้ใน trust policy ไหม
            │
            ▼
คืน credential อายุ 1 ชั่วโมงให้ใช้เฉพาะงานนี้
```

เงื่อนไขที่ล็อกไว้คือ `repo:BoomPasit/My-Learning-Center:ref:refs/heads/main`
push branch อื่นก็ assume ไม่ได้ repo อื่นก็ไม่ได้ ผลคือ **ไม่มีความลับระยะยาว
เก็บอยู่ที่ไหนเลย** รายละเอียดทุกบรรทัดอยู่ในคอมเมนต์ของ `cicd.tf`

---

## ปัญหาที่น่าจะเจอ

### ฝั่ง Terraform

| อาการ | สาเหตุ / ทางแก้ |
|---|---|
| `NoCredentialProviders` / `no valid credential sources` | ยังไม่ได้ `aws configure` หรือเปิด terminal ค้างไว้ตั้งแต่ก่อนติดตั้ง |
| `BucketAlreadyExists` | ชนคนอื่นทั้งที่สุ่มแล้ว — `terraform taint random_id.suffix` แล้ว apply ใหม่ |
| `EntityAlreadyExists` ตอนสร้าง OIDC provider | บัญชีนี้มี provider ของ GitHub อยู่แล้ว — ตั้ง `create_oidc_provider = false` ใน `variables.tf` แล้วโค้ดจะไปหยิบตัวเดิมมาใช้ |
| เปิดเว็บแล้ว **AccessDenied** | ปกติถ้าเพิ่ง apply เสร็จ รอ distribution deploy ให้ครบก่อน (3–8 นาที) |
| `destroy` ฟ้อง **BucketNotEmpty** | ปกติ — ไฟล์ที่ CD อัปไม่ได้อยู่ใน state ดูขั้นที่ 6 |

### ฝั่ง CD

| อาการ | สาเหตุ / ทางแก้ |
|---|---|
| step `Check configuration` พัง | ยังไม่ได้รันคำสั่ง `gh secret/variable set` จากขั้นที่ 4 — ในหน้า Summary บอกว่าขาดตัวไหน |
| `Not authorized to perform sts:AssumeRoleWithWebIdentity` | อ่านเหมือนปัญหาที่ AWS แต่เกือบทุกครั้งคือฝั่ง GitHub — เช็ก `permissions: id-token: write` ใน workflow ก่อนเป็นอันดับแรก |
| ยัง assume ไม่ได้ทั้งที่มี `id-token: write` | ค่า `sub` ไม่ตรง — push ผิด branch (role ยอมเฉพาะ `main`) หรือ `github_owner`/`github_repo` ใน `variables.tf` สะกดไม่ตรงกับของจริง เทียบกับ `local.github_subs` ใน `cicd.tf` **อย่าเดา — ดูวิธีอ่านค่า `sub` จริงข้างล่าง** |
| `sub` จริงมี `@` กับตัวเลขยาว ๆ ต่อท้ายชื่อ | **เจอจริงในโปรเจกต์นี้** GitHub เริ่มแทรกเลข ID ที่เปลี่ยนไม่ได้ลงใน `sub`: `repo:BoomPasit@150054266/My-Learning-Center@1333757717:ref:refs/heads/main` ตำราเกือบทุกเล่มยังเขียนแบบเก่า — `local.github_subs` ใส่ไว้ทั้งสองรูปแบบแล้ว เลข ID หาด้วย `gh api repos/<owner>/<repo> --jq '{repo: .id, owner: .owner.id}'` |
| **404 ทุกหน้า** ทั้งที่ apply ผ่าน | ยังไม่ได้ทำขั้นที่ 4 — Terraform ไม่ได้อัปไฟล์ให้อีกแล้ว เช็กด้วย `terraform output -raw list_files_command` แล้วเอาไปรัน ถ้าว่าง = CD ยังไม่เคยวิ่งสำเร็จ |
| workflow ไม่ยอมวิ่งตอน push | ตัวกรอง `paths` ใน `deploy.yml` ยิงเฉพาะเมื่อ `**.html` เปลี่ยน — แก้แค่ `.tf` จะไม่ทริกเกอร์ (ตั้งใจ) ใช้ `gh workflow run deploy.yml` ถ้าอยากยิงมือ |
| `AccessDenied` ตอน `aws s3 sync` | `sync` ต้องใช้ `s3:ListBucket` บนตัว bucket ด้วย ไม่ใช่แค่ `PutObject` บน `/*` — ทั้งคู่อยู่ใน `cicd.tf` แล้ว ถ้าเจอแปลว่ากรอก `AWS_S3_BUCKET` ผิด bucket |
| workflow เขียว แต่เว็บยังเป็นของเก่า | เปิด step Summary ดูว่าไฟล์ขึ้นครบไหม ถ้าครบให้ hard refresh (Ctrl+F5) — cache ของเบราว์เซอร์เองอยู่นอกเหนือการควบคุมของ invalidation |
| เบราว์เซอร์ **ดาวน์โหลดไฟล์** แทนที่จะแสดงหน้าเว็บ / ภาษาไทยเป็นตัวยึกยือ | `--content-type` ใน step `Sync HTML to S3` ผิดหรือหาย ต้องเป็น `text/html; charset=utf-8` |

### วิธีอ่านว่า IAM ปฏิเสธเพราะอะไร

เวลา IAM ปฏิเสธ มันจะ **ไม่มีวันบอกว่าเงื่อนไขข้อไหนไม่ผ่าน** — เป็นเจตนาด้านความปลอดภัย
ไม่ใช่ error ห่วย (ถ้าบอก คนที่ยังไม่มีสิทธิ์จะใช้ข้อความ error ไล่เดาโครงสร้าง policy ได้)

แปลว่านั่งเดาไม่มีทางจบ ให้ไปอ่านค่าที่ฝั่งตรงข้ามส่งมาจริงจาก CloudTrail แทน:

```powershell
aws cloudtrail lookup-events `
  --lookup-attributes AttributeKey=EventName,AttributeValue=AssumeRoleWithWebIdentity `
  --max-results 3 --query 'Events[].CloudTrailEvent' --output text
```

ดูช่อง `userName` = ค่า `sub` จริงที่ GitHub ส่งมา เอาไปเทียบกับ trust policy ตรง ๆ:

```powershell
aws iam get-role --role-name my-learning-center-github-deploy `
  --query 'Role.AssumeRolePolicyDocument'
```

**ทางแก้ที่ห้ามใช้:** พอเห็นว่า `sub` ไม่ตรง เน็ตจะสอนให้เปลี่ยน `StringEquals`
เป็น `StringLike` แล้วใส่ `repo:BoomPasit*/My-Learning-Center*:*` — มันหายจริง
แต่ `*` ตัวนั้นเปิดช่องกว้างกว่าที่ตั้งใจมาก ให้แก้ที่ *ค่า* ให้ตรงแทน
(IAM ตีความหลายค่าใน `values` เป็น "ตรงตัวใดตัวหนึ่งก็พอ" — ใส่หลายค่าได้
โดยยังเทียบเป๊ะทุกตัว ซึ่งคือวิธีที่ `local.github_subs` ใช้อยู่)

---

## เรื่องเงิน

เว็บขนาดนี้ (4 MB, ผู้ใช้ไม่กี่คน) อยู่ในโควตาฟรีสบาย ๆ

- S3 เก็บของ 4 MB ≈ ฟรี (ฟรี 5 GB ปีแรก)
- CloudFront ฟรี 1 TB ออก/เดือน + 10 ล้าน request **ตลอดไป** ไม่ใช่แค่ปีแรก
- CloudFront Function ฟรี 2 ล้านครั้ง/เดือน
- CloudFront invalidation ฟรี 1,000 path/เดือน — `"/*"` นับเป็น **1 path** ไม่ใช่ 13
  จึง deploy ได้ 1,000 ครั้ง/เดือนโดยไม่เสียเงิน
- GitHub Actions ฟรี 2,000 นาที/เดือนสำหรับ repo ส่วนตัว (job นี้ใช้ ~1 นาที)

ตัวที่จะทำให้เสียเงินจริงคือถ้าเผลออัป `source/` (88 MB) ขึ้นไปแล้วมีคนโหลดเยอะ
ซึ่งกันไว้ 2 ชั้นแล้วทั้งใน `.gitignore` และธง `--exclude` ของ `deploy.yml`

---

## ต่อยอด

1. **โดเมนของตัวเอง** — `aws_acm_certificate` ที่ **us-east-1 เท่านั้น**
   (CloudFront รับ cert จาก region นี้ที่เดียว ต้องประกาศ provider ตัวที่สองแบบ `alias`
   ทั้งที่ bucket อยู่ `ap-southeast-1`) → ใส่ `aliases` + `viewer_certificate` ใน distribution

   **ข้อนี้เป็นข้อเดียวในเอกสารนี้ที่เสียเงินจริง** แจงให้ชัด:

   | รายการ | ราคา |
   |---|---|
   | ตัวโดเมน (`.com` ต่อปี) | **~$14/ปี** ที่ Route 53 · เจ้าอื่นถูกกว่านี้ได้ |
   | ACM certificate | **ฟรี** (public cert ไม่คิดเงิน ต่ออายุอัตโนมัติ) |
   | CloudFront ใช้ชื่อโดเมนตัวเอง | **ฟรี** ไม่มีค่า alternate domain name |
   | Route 53 hosted zone | **$0.50/เดือน** = $6/ปี |
   | Route 53 query | **ฟรี** ถ้าเป็น alias record ชี้ไป CloudFront |

   รวม ~$20/ปี (≈700 บาท) — **ฝั่ง AWS แทบไม่คิดเงินเลย ที่จ่ายคือค่าโดเมน**

   ตัด $6/ปีออกได้ถ้าใช้ DNS ฟรีของผู้รับจดโดเมนแทน Route 53 แลกกับต้องไปกด
   ใส่ record เองตอน ACM ขอ validate (Terraform จัดการให้ไม่ได้) และเสียท่า
   `aws_route53_record` แบบ alias ที่ทำให้ชื่อโดเมนเปล่า ๆ ไม่มี `www` ชี้ไป
   CloudFront ได้ — DNS ทั่วไปทำไม่ได้เพราะ CNAME ที่ apex ผิดสเปก

   ราคาเปลี่ยนได้ตามเวลาและต่างกันตามนามสกุลโดเมน เช็กก่อนซื้อเสมอ

   > ชื่อ `d2np1r69z44okt.cloudfront.net` ที่ใช้อยู่ **แก้ไม่ได้** AWS สุ่มให้ตอนสร้าง
   > distribution การ "เปลี่ยนชื่อ" จึงหมายถึงเอาโดเมนของตัวเองมาชี้ทับเท่านั้น
   > ของเดิมยังใช้งานได้อยู่ตลอดควบคู่กันไป
2. **ย้าย state ขึ้น S3** — ดูคอมเมนต์ท้าย `versions.tf`
   จำเป็นถ้าวันหลังอยากให้ CI รัน `terraform plan` ด้วย เพราะเครื่องของ GitHub
   ไม่มีไฟล์ `terraform.tfstate` ต้องอ่านจากที่กลาง
3. **CI สำหรับตัว Terraform เอง** — workflow ที่รัน `terraform fmt -check` + `validate` + `plan`
   ตอนเปิด PR แล้วเอาผล plan ไปแปะเป็นคอมเมนต์ ให้เห็นก่อนว่าจะเปลี่ยนอะไร
   (ต้องทำข้อ 2 ก่อน และควรแยก role อีกตัวที่มีสิทธิ์ *อ่านอย่างเดียว* — role ที่มีอยู่
   ตอนนี้เขียน S3 ได้ ไม่ควรเอาไปใช้กับ workflow ที่ทริกเกอร์จาก PR ของคนนอก)
4. **แจ้งเตือนเมื่อ deploy พัง** — เพิ่ม step `if: failure()` ใน `deploy.yml`
   ยิงเข้า Discord/อีเมล ไม่งั้นต้องเข้าไปเปิดหน้า Actions ดูเองถึงจะรู้
5. **แยก environment** — ทำเป็น module แล้วเรียกซ้ำเป็น dev/prod

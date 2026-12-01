# ============================================================
# variables.tf — ค่าที่ปรับได้ ไม่ต้องไปแก้โค้ดหลัก
# ============================================================
#
# variable = "input" ของโมดูล เหมือน parameter ของฟังก์ชัน
# เรียกใช้ที่อื่นด้วย var.ชื่อ
#
# ค่าที่ใส่ได้ 3 ทาง (ทางล่างชนะทางบน):
#   1. default ในไฟล์นี้
#   2. ไฟล์ terraform.tfvars
#   3. ธง -var="ชื่อ=ค่า" ตอนสั่ง apply

variable "project_name" {
  description = "ชื่อโปรเจกต์ ใช้เป็นคำนำหน้าชื่อ resource และใช้เป็น tag"
  type        = string
  default     = "my-learning-center"

  # validation ทำงานตอน plan — จับผิดตั้งแต่ก่อนยิง API
  # ชื่อ S3 bucket ห้ามมีตัวใหญ่และห้ามมี underscore เลยต้องกันไว้ตรงนี้
  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,40}[a-z0-9]$", var.project_name))
    error_message = "ใช้ได้แค่ a-z, 0-9 และ - เท่านั้น ห้ามขึ้นต้น/ลงท้ายด้วย -"
  }
}

variable "aws_region" {
  description = "region ที่จะวาง S3 bucket (CloudFront เป็น global อยู่แล้ว ไม่เกี่ยวกับค่านี้)"
  type        = string
  default     = "ap-southeast-1" # สิงคโปร์ — ใกล้ไทย เปิดใช้ได้ทันทีในบัญชีใหม่

  # ถ้าอยากลอง ap-southeast-7 (กรุงเทพฯ) ต้องไป enable region นั้นใน console ก่อน
  # บัญชีใหม่จะยังไม่เปิดให้อัตโนมัติ
}

variable "price_class" {
  description = "CloudFront จะกระจาย edge location แค่ไหน — ยิ่งกว้างยิ่งแพง"
  type        = string
  default     = "PriceClass_200" # ครอบคลุมเอเชียรวมไทย

  # PriceClass_100 = อเมริกาเหนือ + ยุโรป (ถูกสุด แต่คนไทยเข้าช้าลง)
  # PriceClass_200 = + เอเชีย ตะวันออกกลาง แอฟริกา  <-- ที่เราใช้
  # PriceClass_All = ทุกที่รวมอเมริกาใต้ ออสเตรเลีย

  validation {
    condition     = contains(["PriceClass_100", "PriceClass_200", "PriceClass_All"], var.price_class)
    error_message = "ต้องเป็น PriceClass_100, PriceClass_200 หรือ PriceClass_All"
  }
}

variable "html_cache_seconds" {
  description = "บอกเบราว์เซอร์และ CloudFront ให้ cache ไฟล์ .html กี่วินาที"
  type        = number
  default     = 300 # 5 นาที — แก้บทเรียนแล้วเห็นผลไว ไม่ต้องรอ 1 วัน

  # ค่านี้ถูกใช้ตอน "อัปไฟล์" ซึ่งตอนนี้เป็นงานของ GitHub Actions ไม่ใช่ Terraform แล้ว
  # แต่เรายังประกาศไว้ที่นี่ที่เดียว แล้วส่งต่อไปให้ GitHub ผ่าน output
  # github_setup_commands (ตัวแปร AWS_CACHE_SECONDS)
  #
  # ทำไมไม่พิมพ์ 300 ลงไปตรง ๆ ใน deploy.yml ให้จบ:
  # เพราะพอมีเลขเดียวกันอยู่สองที่ วันหนึ่งจะแก้ที่เดียวแล้วลืมอีกที่
  # แล้วไปนั่งงงว่าทำไมพฤติกรรม cache ไม่ตรงกับที่โค้ดเขียนไว้
}

# ============================================================
# ส่วนของ CD (deploy อัตโนมัติจาก GitHub) — ใช้ใน cicd.tf
# ============================================================

variable "github_owner" {
  description = "ชื่อบัญชี/องค์กรบน GitHub ที่เป็นเจ้าของ repo"
  type        = string
  default     = "BoomPasit"

  # ค่าพวกนี้ไม่ใช่ความลับ (ใครเปิด repo ก็เห็นชื่อเจ้าของอยู่แล้ว)
  # เลยใส่เป็น default ในโค้ดที่ commit ขึ้น repo ได้เลย ไม่ต้องมีไฟล์ tfvars
  # ประโยชน์: clone ไปเครื่องใหม่แล้ว terraform plan ได้ทันที ไม่ต้องจำว่าต้องกรอกอะไรบ้าง
  #
  # ของที่ *เป็น* ความลับจริง ๆ ในโปรเจกต์นี้มีแค่ AWS access key
  # ซึ่งอยู่ใน ~/.aws/credentials ไม่เคยเข้าใกล้ repo เลย (ดู providers.tf)
  #
  # ถ้าเว้นว่าง resource ใน cicd.tf ทุกตัวจะถูกข้าม (ดู local.enable_cd)
  # เก็บทางนั้นไว้เผื่อวันหลังมีคนเอาโค้ดนี้ไปใช้ต่อโดยยังไม่มี repo ของตัวเอง
}

variable "github_repo" {
  description = "ชื่อ repo (เฉพาะชื่อ ไม่ต้องมีชื่อเจ้าของนำหน้า)"
  type        = string
  default     = "My-Learning-Center"
}

# ---- เลข ID ของ GitHub (ไม่ใช่ชื่อ) ---------------------------------------
# GitHub เริ่มใส่ "เลขประจำตัวที่เปลี่ยนไม่ได้" ลงในช่อง sub ของ OIDC token
# รูปแบบใหม่:  repo:<เจ้าของ>@<owner_id>/<repo>@<repo_id>:ref:refs/heads/<branch>
# รูปแบบเดิม:  repo:<เจ้าของ>/<repo>:ref:refs/heads/<branch>
#
# ทำไม GitHub ถึงเพิ่ม: ชื่อบัญชีกับชื่อ repo *เปลี่ยนได้และเอาไปใช้ซ้ำได้*
# ถ้าคุณเปลี่ยนชื่อบัญชีทิ้ง แล้วมีคนมาจดชื่อเดิมของคุณ เขาจะสร้าง repo ชื่อเดียวกัน
# แล้วออก token ที่ sub ตรงกับ trust policy ของคุณเป๊ะ = ยึด role ไปได้เลย
# เลข ID ไม่มีวันซ้ำและไม่เปลี่ยนตามการเปลี่ยนชื่อ จึงอุดช่องนั้น
#
# หาเลขเองได้ด้วย: gh api repos/<owner>/<repo> --jq '{repo: .id, owner: .owner.id}'
# เว้นว่างไว้ก็ได้ — trust policy จะเหลือแค่รูปแบบเดิม (ดู local.github_subs ใน cicd.tf)
variable "github_owner_id" {
  description = "เลข ID ของบัญชี GitHub เจ้าของ repo (ไม่ใช่ชื่อ)"
  type        = string
  default     = "150054266"
}

variable "github_repo_id" {
  description = "เลข ID ของ repo บน GitHub"
  type        = string
  default     = "1333757717"
}

variable "github_branch" {
  description = "branch เดียวที่ deploy ได้ — push branch อื่นจะไม่มีสิทธิ์แตะ AWS"
  type        = string
  default     = "main"
}

variable "create_oidc_provider" {
  description = "สร้าง OIDC provider ของ GitHub ใหม่หรือใช้ตัวที่บัญชีนี้มีอยู่แล้ว"
  type        = bool
  default     = true

  # ตั้งเป็น false เมื่อ apply แล้วเจอ error EntityAlreadyExists
  # หนึ่งบัญชี AWS มี provider ต่อหนึ่ง URL ได้ตัวเดียว ถ้าเคยตั้ง CD ให้โปรเจกต์อื่น
  # ในบัญชีเดียวกันมาก่อน ตัวนั้นใช้ร่วมกันได้เลย ไม่ต้องสร้างซ้ำ
}

# ============================================================
# หมายเหตุ: ไม่มีตัวแปรเรื่อง "อัปไฟล์" อยู่ในนี้แล้ว
# ============================================================
#
# เดิมมีไฟล์ uploads.tf ที่ให้ Terraform อัปไฟล์ .html เองด้วย aws_s3_object
# ถูกลบทิ้งตอนแยกหน้าที่กับ GitHub Actions — เหตุผลเต็มอยู่ใน README
# หัวข้อ "เส้นแบ่งระหว่าง Terraform กับ GitHub Actions"
#
# สรุปสั้น ๆ: ของชิ้นเดียวห้ามมีเจ้าของสองคน
# Terraform ดูแลโครงสร้าง (นาน ๆ เปลี่ยนที) GitHub Actions ดูแลเนื้อหา (เปลี่ยนทุกวัน)

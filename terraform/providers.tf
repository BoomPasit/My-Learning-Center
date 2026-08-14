# ============================================================
# providers.tf — ตั้งค่าว่าจะคุยกับ AWS ยังไง
# ============================================================

provider "aws" {
  region = var.aws_region

  # เราไม่เขียน access key ไว้ในนี้เด็ดขาด
  # provider จะไปหา credential เองตามลำดับ:
  #   1. environment variable  AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY
  #   2. ไฟล์ ~/.aws/credentials  (ตัวที่ `aws configure` สร้างให้)
  #   3. IAM role ของเครื่อง (กรณีรันบน EC2 / CI)
  # เราจะใช้ทางที่ 2

  # default_tags = แปะ tag นี้ให้ resource ทุกตัวที่ provider นี้สร้าง
  # ประโยชน์จริง: เปิดหน้า Billing แล้วกรองด้วย tag ได้ว่าโปรเจกต์ไหนกินเงินเท่าไร
  # และเวลาเจอของแปลก ๆ ใน console จะรู้ว่ามันมาจากไหน ไม่ใช่ของหลงยุค
  default_tags {
    tags = {
      Project   = var.project_name
      ManagedBy = "Terraform"
    }
  }
}

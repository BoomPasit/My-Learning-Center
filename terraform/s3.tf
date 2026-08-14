# ============================================================
# s3.tf — ถังเก็บไฟล์เว็บ (ตั้งเป็น private สนิท)
# ============================================================
#
# จุดที่คนใหม่มักเข้าใจผิด:
# บทความเก่า ๆ จะสอนให้เปิด bucket เป็น public + เปิด "static website hosting"
# เราจะ *ไม่* ทำแบบนั้น เพราะ:
#   - endpoint แบบนั้นเป็น HTTP ล้วน ต่อ HTTPS ไม่ได้
#   - bucket public แปลว่าใครก็ list/โหลดไฟล์ตรงได้ ข้าม CloudFront ไปเลย
# วิธีที่เราใช้: bucket ปิดสนิท แล้วให้ CloudFront ตัวเดียวเท่านั้นที่เข้าถึงได้

# ---- 1) สุ่มท้ายชื่อ bucket -------------------------------------------------
# ชื่อ S3 bucket ต้องไม่ซ้ำกับใครใน "ทั้งโลก" ไม่ใช่แค่ในบัญชีเรา
# ถ้าตั้งว่า my-learning-center เฉย ๆ มีโอกาสสูงว่ามีคนจองไปแล้ว
resource "random_id" "suffix" {
  byte_length = 4 # ได้ hex 8 ตัว เช่น "a3f91c02"
}

# ---- 2) ตัว bucket ---------------------------------------------------------
resource "aws_s3_bucket" "site" {
  bucket = "${var.project_name}-${random_id.suffix.hex}"

  # ไวยากรณ์: resource "ชนิด" "ชื่อเล่นในโค้ด" { ... }
  # "ชื่อเล่น" ใช้อ้างถึงกันในโค้ดเท่านั้น (aws_s3_bucket.site.arn)
  # ไม่ได้ไปโผล่ใน AWS
}

# ---- 3) ปิดทางสาธารณะทุกช่อง ----------------------------------------------
# 4 ค่านี้เป็น "เบรกมือ" ระดับ bucket — ต่อให้เผลอเขียน policy ให้ public
# ตัวนี้จะบล็อกทับอีกชั้น เป็นกันชนไม่ให้พลาดจนข้อมูลหลุด
resource "aws_s3_bucket_public_access_block" "site" {
  bucket = aws_s3_bucket.site.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true

  # ทำไมเปิดทั้งหมดแล้ว CloudFront ยังอ่านได้?
  # เพราะ policy ที่เราจะเขียนข้างล่างไม่ได้ให้สิทธิ์ "ทุกคน"
  # แต่ให้สิทธิ์เฉพาะ service principal ของ CloudFront + เจาะจง distribution
  # AWS จึงไม่นับว่าเป็น public policy
}

# ---- 4) ปิด ACL ทิ้ง ------------------------------------------------------
# ACL เป็นระบบสิทธิ์ยุคเก่าของ S3 ที่ซ้อนกับ IAM policy จนงงและพลาดง่าย
# BucketOwnerEnforced = เลิกใช้ ACL ไปเลย ใช้ policy อย่างเดียว (ท่ามาตรฐานปัจจุบัน)
resource "aws_s3_bucket_ownership_controls" "site" {
  bucket = aws_s3_bucket.site.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

# ---- 5) policy: ให้ CloudFront ตัวนี้ตัวเดียวอ่านได้ ----------------------
# data source = "อ่าน/คำนวณ" ไม่ได้สร้างอะไร
# aws_iam_policy_document ช่วยเขียน IAM JSON ด้วยไวยากรณ์ HCL
# ดีกว่าเขียน jsonencode ตรง ๆ ตรงที่พิมพ์ผิดแล้วจับได้ตั้งแต่ plan
data "aws_iam_policy_document" "site" {
  statement {
    sid     = "AllowCloudFrontServicePrincipalReadOnly"
    effect  = "Allow"
    actions = ["s3:GetObject"] # อ่านไฟล์ได้อย่างเดียว เขียน/ลบไม่ได้

    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    resources = ["${aws_s3_bucket.site.arn}/*"] # /* = ไฟล์ข้างใน ไม่ใช่ตัว bucket

    # เงื่อนไขสำคัญที่สุดของทั้งไฟล์:
    # ถ้าไม่มี condition นี้ = CloudFront distribution *ของใครก็ได้* บนโลก
    # เอา bucket เราไปทำ origin แล้วดูดไฟล์ได้ (ปัญหา confused deputy)
    # เราจึงล็อกว่าต้องเป็น distribution ที่มี ARN ตรงนี้เท่านั้น
    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [aws_cloudfront_distribution.site.arn]
    }
  }
}

resource "aws_s3_bucket_policy" "site" {
  bucket = aws_s3_bucket.site.id
  policy = data.aws_iam_policy_document.site.json

  # สังเกต: ไฟล์นี้อ้างถึง aws_cloudfront_distribution.site ที่อยู่คนละไฟล์
  # และ cloudfront.tf ก็อ้าง aws_s3_bucket.site กลับมา
  # ไม่เป็นวงกลม เพราะ distribution ต้องการแค่ "ชื่อโดเมนของ bucket"
  # ส่วน policy ต้องการ "ARN ของ distribution" → Terraform เรียงลำดับให้เองว่า
  # bucket -> distribution -> policy
  #
  # depends_on ตัวนี้ไม่ได้จำเป็นต่อ dependency (มันมีอยู่แล้วโดยปริยาย)
  # แต่กันเคสที่ policy ถูกสร้างก่อน public access block จะพร้อม
  depends_on = [aws_s3_bucket_public_access_block.site]
}

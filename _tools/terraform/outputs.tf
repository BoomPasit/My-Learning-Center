# ============================================================
# outputs.tf — ค่าที่อยากให้พิมพ์ออกมาหลัง apply
# ============================================================
#
# output ไม่ได้สร้างอะไร แค่ประกาศว่า "ค่านี้สำคัญ ขอเห็นด้วย"
# เรียกดูภายหลังได้ตลอดด้วย: terraform output
# หรือเอาไปใช้ต่อในสคริปต์: terraform output -raw site_url

output "site_url" {
  description = "URL ของเว็บ (HTTPS ฟรีจาก AWS)"
  value       = "https://${aws_cloudfront_distribution.site.domain_name}"
}

output "bucket_name" {
  description = "ชื่อ S3 bucket ที่ถูกสุ่มท้ายให้"
  value       = aws_s3_bucket.site.id
}

output "distribution_id" {
  description = "ID ของ CloudFront distribution ใช้ตอนสั่ง invalidate"
  value       = aws_cloudfront_distribution.site.id
}

output "list_files_command" {
  description = "คำสั่งดูว่าตอนนี้มีไฟล์อะไรอยู่บน S3 บ้าง (ของที่ CD อัปขึ้นไป)"
  value       = "aws s3 ls s3://${aws_s3_bucket.site.id} --recursive"

  # เดิมตรงนี้เป็น output ชื่อ files_uploaded ที่นับจำนวนไฟล์ที่ Terraform อัป
  # พอย้ายงานอัปไฟล์ไปให้ GitHub Actions แล้ว Terraform ไม่รู้จักไฟล์พวกนั้นอีกต่อไป
  # จะนับก็นับไม่ได้ — ให้คำสั่งไปถาม S3 ตรง ๆ แทน ซึ่งเป็นความจริงเสมอ
  #
  # นี่คือผลพลอยได้ของการแยกหน้าที่: state ของ Terraform เล็กลงและไม่โกหก
  # มันจะรู้เฉพาะสิ่งที่มันดูแลจริง
}

output "invalidate_command" {
  description = "คำสั่งล้าง cache ทันที ไม่ต้องรอ max-age หมดอายุ"
  value       = "aws cloudfront create-invalidation --distribution-id ${aws_cloudfront_distribution.site.id} --paths '/*'"

  # ทำไม Terraform ไม่ invalidate ให้เอง?
  # เพราะ invalidation เป็น "การกระทำครั้งเดียว" ไม่ใช่ "สถานะที่ต้องคงอยู่"
  # Terraform ดูแลแต่สิ่งที่มีสถานะ (มี/ไม่มี, ตรง/ไม่ตรง) — งานแบบนี้จึงอยู่นอกขอบเขต
  # นี่คือเหตุผลว่าทำไมงาน deploy ถึงต้องมี CD มารับช่วง ไม่ใช่ยัดใส่ Terraform หมด
}

# ============================================================
# CloudArch (ล็อกด้วยรหัสผ่าน — อ่านได้คนเดียว)
# ============================================================

output "cloudarch_url" {
  description = "URL บทเรียน CloudArch (เบราว์เซอร์จะถาม username/password)"
  value       = "https://${aws_cloudfront_distribution.site.domain_name}/2569-1/CloudArch/"
}

output "cloudarch_username" {
  description = "username สำหรับ /2569-1/CloudArch/"
  value       = local.cloudarch_username
}

output "cloudarch_password" {
  description = "password สำหรับ /2569-1/CloudArch/ — ดูด้วย terraform output -raw cloudarch_password"
  value       = random_password.cloudarch.result

  # sensitive = true ทำให้ terraform plan/apply/output ไม่พิมพ์ค่าออกมาเอง
  # ต้องขอดูตรง ๆ ด้วย -raw เท่านั้น (ค่ายังอยู่ใน tfstate แบบอ่านได้ — state ต้องไม่หลุด)
  sensitive = true
}

# ============================================================
# ค่าที่ต้องเอาไปกรอกใน GitHub
# ============================================================

output "github_deploy_role_arn" {
  description = "ARN ของ role ที่ GitHub Actions จะสวม — เอาไปใส่ secret AWS_DEPLOY_ROLE_ARN"
  value       = one(aws_iam_role.github_deploy[*].arn)

  # ได้ null ถ้ายังไม่ได้กรอก github_owner / github_repo
  # ไม่ใช่ error — แปลว่าส่วน CD ยังไม่ถูกสร้าง (ดู cicd.tf)
}

output "github_setup_commands" {
  description = "คำสั่งพร้อมวางเพื่อกรอกค่าให้ repo ด้วย gh CLI (รันในโฟลเดอร์ repo)"

  # ทำไมต้องมี output นี้ทั้งที่กรอกมือใน Settings ก็ได้:
  # ค่าพวกนี้ (ARN, ชื่อ bucket ที่สุ่มท้าย, distribution id) ล้วนเป็นค่าที่
  # "รู้ได้ตอน apply เท่านั้น" — พิมพ์มือทีละตัวคือจุดที่พิมพ์ผิดแล้วไปเจอ error
  # ตอน workflow รันจริง ซึ่งดีบักยากกว่ามาก
  value = local.enable_cd ? join("\n", [
    "gh secret set AWS_DEPLOY_ROLE_ARN --body '${one(aws_iam_role.github_deploy[*].arn)}'",
    "gh variable set AWS_REGION --body '${var.aws_region}'",
    "gh variable set AWS_S3_BUCKET --body '${aws_s3_bucket.site.id}'",
    "gh variable set AWS_CLOUDFRONT_ID --body '${aws_cloudfront_distribution.site.id}'",
    "gh variable set AWS_CACHE_SECONDS --body '${var.html_cache_seconds}'",
  ]) : "ยังไม่ได้ตั้งค่า CD — กรอก github_owner กับ github_repo ใน variables.tf ก่อน"

  # secret vs variable ต่างกันตรงไหน:
  #   secret   = GitHub ปิดบังในหน้า log และเปิดดูย้อนหลังไม่ได้
  #   variable = ดูค่าได้ตลอด เห็นใน log ปกติ
  # ARN มีเลขบัญชี AWS อยู่ข้างใน เลยเก็บเป็น secret
  # ส่วนชื่อ bucket / distribution id รู้ไปก็เข้าไม่ได้อยู่ดี (bucket ปิดสนิท)
  # เก็บเป็น variable จะดีบักง่ายกว่าเพราะเห็นค่าจริงใน log
}

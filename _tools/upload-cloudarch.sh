#!/usr/bin/env bash
# ============================================================
# upload-cloudarch.sh — อัปบทเรียน CloudArch ขึ้น S3 จากเครื่องตัวเอง
# ============================================================
#
# ทำไมไม่ให้ GitHub Actions อัปเหมือนวิชาอื่น:
#   CloudArch เรียบเรียงจาก Student Guide ของ AWS Academy (ห้าม redistribute)
#   จึงไม่อยู่ใน git เลย (.gitignore) — CI มองไม่เห็นไฟล์พวกนี้
#   เราอัปเองจากเครื่อง และ CloudFront ล็อก /2569-1/CloudArch/* ด้วยรหัสผ่าน
#   ส่วน deploy.yml ใส่ --exclude "2569-1/CloudArch/*" ไว้ ไม่งั้น --delete จะลบทิ้ง
#
# วิธีใช้ (รันที่ราก repo, ต้องมี aws cli ที่ login บัญชีเดียวกับ Terraform):
#   bash _tools/upload-cloudarch.sh
#
# ดูรหัสผ่าน:  terraform -chdir=_tools/terraform output -raw cloudarch_password

set -euo pipefail

cd "$(dirname "$0")/.."   # สคริปต์อยู่ใน _tools/ ถอยขึ้นไปที่ราก repo

BUCKET="$(terraform -chdir=_tools/terraform output -raw bucket_name)"
DIST_ID="$(terraform -chdir=_tools/terraform output -raw distribution_id)"
MAX_AGE=300

# แยกคำสั่งต่อนามสกุลเหมือน deploy.yml เพราะ --content-type รับได้ค่าเดียวต่อครั้ง
# --delete ขอบเขตแค่ prefix 2569-1/CloudArch/ และนามสกุลของคำสั่งนั้น — ไม่แตะวิชาอื่น
sync_type () {
  local pattern="$1" ctype="$2"
  aws s3 sync 2569-1/CloudArch/ "s3://$BUCKET/2569-1/CloudArch/" \
    --exclude "*" \
    --include "$pattern" \
    --exclude "_build/*" \
    --delete \
    --content-type "$ctype" \
    --cache-control "public, max-age=$MAX_AGE" \
    --no-progress
}

sync_type "*.html" "text/html; charset=utf-8"
sync_type "*.css"  "text/css; charset=utf-8"
sync_type "*.js"   "text/javascript; charset=utf-8"

# ล้าง cache เฉพาะ CloudArch ให้เห็นของใหม่ทันที
aws cloudfront create-invalidation \
  --distribution-id "$DIST_ID" \
  --paths "/2569-1/CloudArch/*" \
  --query "Invalidation.Id" --output text

echo "เสร็จแล้ว: $(terraform -chdir=_tools/terraform output -raw cloudarch_url)"

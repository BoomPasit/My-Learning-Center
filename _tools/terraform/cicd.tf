# ============================================================
# cicd.tf — ให้ GitHub Actions มีสิทธิ์ deploy โดย "ไม่มีรหัสผ่าน"
# ============================================================
#
# ปัญหาที่ไฟล์นี้แก้:
# CD คือให้เครื่องของ GitHub รันคำสั่ง aws แทนเรา แต่เครื่องนั้นไม่ใช่เครื่องเรา
# มันไม่มี ~/.aws/credentials — แล้วมันจะพิสูจน์ตัวตนกับ AWS ได้ยังไง?
#
# ทางที่บทความเก่าสอน: สร้าง IAM user แล้วเอา access key ไปแปะใน GitHub Secrets
# ข้อเสียที่แท้จริงของทางนั้น:
#   - key ไม่มีวันหมดอายุ ใครหลุดไปได้ก็ใช้ได้ตลอดจนกว่าเราจะรู้ตัวและไปเพิกถอน
#   - key ใช้ได้จากทุกที่บนโลก ไม่ได้ผูกกับ "repo ไหน branch ไหน"
#   - ต้องหมุน key เองเป็นระยะ ซึ่งไม่มีใครทำจริง
#
# ทางที่เราใช้: OIDC (OpenID Connect)
#   1. ตอน workflow รัน GitHub ออก "token ระบุตัวตน" ให้ชั่วคราว
#      ข้างใน token เขียนว่า repo ไหน branch ไหน workflow ไหน เซ็นด้วยกุญแจของ GitHub
#   2. Actions ยื่น token นั้นให้ AWS STS แล้วขอสวมบทบาท (assume role)
#   3. AWS เช็คลายเซ็น + เช็คว่าเงื่อนไขใน token ตรงกับที่เราเขียนไว้ไหม
#      ถ้าตรง คืน credential ชั่วคราวอายุ ~1 ชั่วโมงมาให้
#
# ผลลัพธ์: ไม่มีความลับระยะยาวเก็บอยู่ที่ไหนเลย และสิทธิ์ผูกกับ repo/branch จริง ๆ

locals {
  # ปิดทั้งไฟล์นี้ทิ้งได้ถ้ายังไม่มี repo บน GitHub
  # เขียนเป็น local ตัวเดียวแล้วเอาไปใช้ทุก resource ดีกว่าเขียนเงื่อนไขซ้ำ 5 ที่
  # (ถ้าวันหลังเปลี่ยนกติกา จะได้แก้จุดเดียว)
  enable_cd = var.github_owner != "" && var.github_repo != ""

  # "sub" (subject) คือฟิลด์ใน token ที่บอกว่า token นี้ออกให้ใคร
  #
  # ค่านี้คือหัวใจความปลอดภัยทั้งหมด — ถ้าเขียนหลวมเป็น repo:*/*:*
  # แปลว่า repo ของ "ใครก็ได้บน GitHub" สวมบทบาทนี้และลบเว็บเราได้
  # เป็นช่องโหว่ที่เจอบ่อยมากในตัวอย่างตามอินเทอร์เน็ต
  #
  # GitHub มี sub อยู่ 2 รูปแบบ ณ ตอนนี้ (ดูคำอธิบายเลข ID ใน variables.tf):
  #   เดิม: repo:BoomPasit/My-Learning-Center:ref:refs/heads/main
  #   ใหม่: repo:BoomPasit@150054266/My-Learning-Center@1333757717:ref:refs/heads/main
  # เราใส่ทั้งคู่ เพราะ GitHub กำลังทยอยเปลี่ยน — ยอมรับทั้งสองแบบแล้วจะไม่พังไม่ว่า
  # repo นี้จะอยู่ฝั่งไหนของการเปลี่ยนผ่าน
  #
  # ย้ำว่านี่ *ไม่ใช่* การผ่อนความปลอดภัย: StringEquals เทียบแบบตรงตัวเป๊ะทั้งสองค่า
  # ต่างจากการแก้ปัญหานี้ด้วย StringLike + `*` ซึ่งจะเปิดช่องให้ค่าที่เราไม่ได้ตั้งใจผ่านมาได้
  github_sub_legacy = "repo:${var.github_owner}/${var.github_repo}:ref:refs/heads/${var.github_branch}"

  github_sub_with_ids = "repo:${var.github_owner}@${var.github_owner_id}/${var.github_repo}@${var.github_repo_id}:ref:refs/heads/${var.github_branch}"

  # ใส่แบบมีเลข ID เฉพาะเมื่อกรอกเลขครบทั้งคู่ ไม่งั้นจะได้ string ที่มี @ ลอย ๆ
  # ซึ่งไม่มีวันตรงกับ token ใบไหนเลย (เขียนไว้กันตัวเองพลาดตอนลอกโค้ดนี้ไปใช้กับ repo อื่น)
  github_subs = compact([
    local.github_sub_legacy,
    (var.github_owner_id != "" && var.github_repo_id != "") ? local.github_sub_with_ids : "",
  ])
}

# ---- 1) บอก AWS ว่า "เชื่อ GitHub เป็นผู้ออกตัวตน" -------------------------
resource "aws_iam_openid_connect_provider" "github" {
  count = local.enable_cd && var.create_oidc_provider ? 1 : 0

  url = "https://token.actions.githubusercontent.com"

  # audience — GitHub จะใส่ค่านี้ในช่อง aud ของ token
  # "sts.amazonaws.com" คือค่ามาตรฐานที่แปลว่า "token ใบนี้ตั้งใจให้ AWS ใช้"
  # กันไม่ให้ token ที่ออกไว้ใช้กับบริการอื่นถูกเอามาใช้ที่นี่
  client_id_list = ["sts.amazonaws.com"]

  # สังเกตว่าเราไม่ได้ใส่ thumbprint_list
  # แต่ก่อน AWS บังคับให้ระบุ fingerprint ของใบรับรอง GitHub ซึ่งเป็นฝันร้าย
  # เพราะพอ GitHub ต่ออายุ cert ค่านั้นเปลี่ยน แล้ว CD ทุกที่บนโลกพังพร้อมกัน
  # ตั้งแต่กลางปี 2023 AWS ตรวจสอบให้เองผ่าน root CA แล้ว ไม่ต้องกรอก
  # (ถ้าเจอบทความที่ใส่เลข hex ยาว ๆ 40 ตัว นั่นคือของยุคก่อน ไม่ต้องตามทำ)

  # เกร็ด: provider ตัวนี้มีได้ "ตัวเดียวต่อ URL ต่อบัญชี"
  # ถ้าเจอ error EntityAlreadyExists แปลว่าเคยสร้างไว้แล้ว (อาจจากโปรเจกต์อื่น)
  # ให้ตั้ง create_oidc_provider = false แล้วโค้ดข้างล่างจะไปหยิบตัวเดิมมาใช้
}

# ถ้าไม่สร้างใหม่ ก็ไปอ่านตัวที่มีอยู่แล้วมาแทน
data "aws_iam_openid_connect_provider" "github" {
  count = local.enable_cd && !var.create_oidc_provider ? 1 : 0

  url = "https://token.actions.githubusercontent.com"
}

locals {
  # one() รับ list ที่มีสมาชิก 0 หรือ 1 ตัว แล้วคืนสมาชิกตัวนั้นหรือ null
  # จำเป็นเพราะ resource ที่มี count จะกลายเป็น "list" เสมอ แม้จะมีตัวเดียว
  # coalesce() หยิบค่าแรกที่ไม่ใช่ null — ได้ ARN จากทางไหนก็ได้ที่มีจริง
  oidc_provider_arn = local.enable_cd ? coalesce(
    one(aws_iam_openid_connect_provider.github[*].arn),
    one(data.aws_iam_openid_connect_provider.github[*].arn),
  ) : null
}

# ---- 2) trust policy — "ใครสวมบทบาทนี้ได้บ้าง" ----------------------------
# IAM role มี policy 2 ชนิดที่คนใหม่มักสับสน:
#   - trust policy (assume_role_policy)  = ใคร "เป็น" role นี้ได้      <- ก้อนนี้
#   - permission policy                  = พอเป็นแล้ว "ทำอะไร" ได้     <- ก้อนถัดไป
data "aws_iam_policy_document" "github_assume_role" {
  count = local.enable_cd ? 1 : 0

  statement {
    effect = "Allow"

    # AssumeRoleWithWebIdentity = ท่าสวมบทบาทด้วย token จากผู้ให้บริการภายนอก
    # (ต่างจาก sts:AssumeRole ธรรมดาที่ใช้กับ IAM user/role ใน AWS ด้วยกันเอง)
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.oidc_provider_arn]
    }

    # เงื่อนไข 2 ชั้น — ต้องผ่านทั้งคู่
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals" # ไม่ใช่ StringLike — ไม่เปิดช่องให้ * เล็ดลอด
      variable = "token.actions.githubusercontent.com:sub"

      # หลายค่าใน values = "ตรงกับตัวใดตัวหนึ่งก็พอ" (OR) ไม่ใช่ต้องตรงทุกตัว
      values = local.github_subs
    }
  }
}

resource "aws_iam_role" "github_deploy" {
  count = local.enable_cd ? 1 : 0

  name = "${var.project_name}-github-deploy"

  # description ของ IAM ต้องเป็นภาษาอังกฤษเท่านั้น ห้ามไทย
  # IAM จำกัดไว้แค่ ASCII + Latin-1 (U+0020..U+00FF บวก tab/newline)
  # อักษรไทยอยู่ที่ U+0E00 ขึ้นไป จึงหลุดกรอบ แล้ว apply ตายที่ ValidationError
  # ข้อจำกัดนี้เป็นของ IAM เจ้าเดียว — CloudFront ยอมรับภาษาไทยได้ (ดู cloudfront.tf)
  description = "GitHub Actions assumes this role to upload site files and invalidate cache"

  assume_role_policy = one(data.aws_iam_policy_document.github_assume_role[*].json)

  # credential ที่ได้จะหมดอายุใน 1 ชั่วโมง
  # deploy เว็บ static ใช้เวลาไม่ถึงนาที ตั้งสั้นไว้ปลอดภัยกว่า
  max_session_duration = 3600
}

# ---- 3) permission policy — "ทำอะไรได้บ้าง" -------------------------------
# หลัก least privilege: ให้เท่าที่ workflow ต้องใช้จริง ไม่ให้เผื่อ
# ลองนึกภาพว่า token หลุด — ความเสียหายจำกัดอยู่แค่ในขอบเขตนี้เท่านั้น
data "aws_iam_policy_document" "github_deploy" {
  count = local.enable_cd ? 1 : 0

  # 3.1 อ่านรายชื่อไฟล์ใน bucket
  # `aws s3 sync` ต้องรู้ก่อนว่าบน S3 มีไฟล์อะไรอยู่ ถึงจะเทียบได้ว่าต้องอัปตัวไหน
  # ไม่มีสิทธิ์นี้ sync จะฟ้อง AccessDenied ทันทีตั้งแต่ก้าวแรก
  statement {
    sid       = "ListSiteBucket"
    effect    = "Allow"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.site.arn] # ตัว bucket — ไม่มี /*
  }

  # 3.2 เขียนและลบไฟล์ข้างใน
  statement {
    sid    = "WriteSiteObjects"
    effect = "Allow"
    actions = [
      "s3:PutObject",
      "s3:DeleteObject", # จำเป็นเพราะ sync ใช้ธง --delete ลบไฟล์ที่ถูกลบไปแล้ว
    ]
    resources = ["${aws_s3_bucket.site.arn}/*"] # ไฟล์ข้างใน — มี /*
  }

  # 3.3 ล้าง cache ของ CloudFront
  # ถ้าไม่ทำขั้นนี้ ผู้ใช้จะยังเห็นของเก่าจนกว่า max-age (5 นาที) จะหมด
  statement {
    sid    = "InvalidateCache"
    effect = "Allow"
    actions = [
      "cloudfront:CreateInvalidation",
      "cloudfront:GetInvalidation", # ใช้ตอนรอให้ล้างเสร็จก่อนจบ job
    ]
    resources = [aws_cloudfront_distribution.site.arn]
  }

  # สังเกตว่าไม่มี s3:GetObject — sync เทียบด้วยขนาด+เวลาจาก ListBucket
  # ไม่ต้องโหลดไฟล์ลงมาอ่าน จึงไม่ต้องให้สิทธิ์อ่านเนื้อไฟล์
  # และไม่มี s3:DeleteBucket / cloudfront:UpdateDistribution — งานพวกนั้นเป็นของ
  # Terraform ที่รันจากเครื่องเรา ไม่ใช่ของ CD
}

resource "aws_iam_role_policy" "github_deploy" {
  count = local.enable_cd ? 1 : 0

  # inline policy (ผูกติดกับ role ตัวนี้ตัวเดียว) ต่างจาก managed policy ที่แชร์ได้
  # เลือก inline เพราะ policy นี้ไม่มีวันถูกใช้กับ role อื่น ลบ role แล้วหายตามกันไป
  name   = "deploy-site"
  role   = one(aws_iam_role.github_deploy[*].id)
  policy = one(data.aws_iam_policy_document.github_deploy[*].json)
}

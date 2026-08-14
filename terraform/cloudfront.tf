# ============================================================
# cloudfront.tf — CDN ที่ให้ HTTPS ฟรี และเป็นประตูเดียวเข้า bucket
# ============================================================

# ---- 1) OAC — บัตรผ่านที่ CloudFront ใช้เซ็นคำขอไปหา S3 -------------------
# ของเดิมชื่อ OAI (Origin Access Identity) ตอนนี้เลิกใช้แล้ว OAC คือรุ่นใหม่
# หลักการ: CloudFront เซ็นทุก request ด้วย SigV4 เหมือน IAM user คนหนึ่ง
# S3 เลยแยกออกว่า "นี่มาจาก CloudFront ของฉัน" ไม่ใช่คนนอกที่เดา URL เจอ
resource "aws_cloudfront_origin_access_control" "site" {
  name                              = "${var.project_name}-oac"
  description                       = "ให้ CloudFront อ่าน S3 bucket ที่ปิดสนิทได้"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# ---- 2) ฟังก์ชันเขียน URI ใหม่ ---------------------------------------------
resource "aws_cloudfront_function" "rewrite_index" {
  name    = "${var.project_name}-rewrite-index"
  runtime = "cloudfront-js-2.0"
  comment = "เติม /index.html ให้ path ที่เป็นโฟลเดอร์"
  publish = true # false = save ไว้เฉย ๆ ยังไม่เอาไปใช้จริง

  # file() อ่านไฟล์ ณ ตอน plan — โค้ดจึงอยู่เป็นไฟล์ .js จริง
  # แก้ง่าย มี syntax highlight ไม่ต้องยัด JS ลงใน string ก้อนเดียว
  code = file("${path.module}/functions/rewrite-index.js")
}

# ---- 3) นโยบาย cache สำเร็จรูปของ AWS --------------------------------------
# data source = ไปถามค่าที่ AWS มีอยู่แล้ว ไม่ได้สร้างใหม่ (ไม่มีค่าใช้จ่าย)
# CachingOptimized: cache แรง เปิด gzip/brotli ไม่ forward cookie/query string
# และ *เคารพ* header Cache-Control ที่ origin ส่งมา ซึ่งเราตั้งเองใน uploads.tf
data "aws_cloudfront_cache_policy" "caching_optimized" {
  name = "Managed-CachingOptimized"
}

# ---- 4) ตัว distribution --------------------------------------------------
resource "aws_cloudfront_distribution" "site" {
  enabled             = true
  comment             = var.project_name
  default_root_object = "index.html" # เข้า https://xxx.cloudfront.net/ แล้วได้หน้าแรก
  price_class         = var.price_class

  # origin = "ต้นทางของไฟล์" ที่ CloudFront จะไปดึงมาเมื่อ cache ไม่มี
  origin {
    # ต้องใช้ bucket_regional_domain_name (REST endpoint) เท่านั้น
    # ห้ามใช้ website_endpoint เพราะ OAC เซ็นให้ไม่ได้
    domain_name              = aws_s3_bucket.site.bucket_regional_domain_name
    origin_id                = "s3-origin"
    origin_access_control_id = aws_cloudfront_origin_access_control.site.id
  }

  # behavior = กติกาว่า path แบบไหนจัดการยังไง
  # เรามีเว็บ static ล้วน กติกาเดียวจบ ไม่ต้องมี ordered_cache_behavior
  default_cache_behavior {
    target_origin_id       = "s3-origin"
    viewer_protocol_policy = "redirect-to-https" # เข้ามาทาง http จะถูกเด้งเป็น https
    allowed_methods        = ["GET", "HEAD"]     # เว็บอ่านอย่างเดียว ไม่รับ POST
    cached_methods         = ["GET", "HEAD"]
    compress               = true # บีบอัดให้อัตโนมัติ HTML เราหน้าละ ~200 KB ลดได้เยอะ
    cache_policy_id        = data.aws_cloudfront_cache_policy.caching_optimized.id

    function_association {
      event_type   = "viewer-request" # รันตอนรับ request ก่อนดู cache
      function_arn = aws_cloudfront_function.rewrite_index.arn
    }
  }

  # ---- error page --------------------------------------------------------
  # S3 ตอบ 403 (ไม่ใช่ 404) เมื่อไม่เจอไฟล์ เพราะ policy เราไม่ให้สิทธิ์ ListBucket
  # ปล่อยไว้ผู้ใช้จะเจอหน้า XML ดิบ ๆ ของ AWS เลยแปลงให้กลับไปหน้าแรกแทน
  custom_error_response {
    error_code            = 403
    response_code         = 404
    response_page_path    = "/index.html"
    error_caching_min_ttl = 10
  }

  custom_error_response {
    error_code            = 404
    response_code         = 404
    response_page_path    = "/index.html"
    error_caching_min_ttl = 10
  }

  # จำกัดตามประเทศ — เราไม่จำกัด แต่ block นี้บังคับต้องมี
  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  # ---- ใบรับรอง HTTPS ----------------------------------------------------
  # จุดที่ตอบโจทย์ "อยากได้ https แต่ไม่มีโดเมน":
  # cloudfront_default_certificate = ใช้ cert ของ *.cloudfront.net ที่ AWS ออกให้ ฟรี
  #
  # ถ้าวันหลังมีโดเมนเอง ต้องเปลี่ยนเป็น:
  #   aliases = ["learn.example.com"]
  #   viewer_certificate {
  #     acm_certificate_arn = aws_acm_certificate.site.arn   # cert ต้องอยู่ us-east-1
  #     ssl_support_method  = "sni-only"
  #   }
  viewer_certificate {
    cloudfront_default_certificate = true
  }
}

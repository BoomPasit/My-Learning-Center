// CloudFront Function — ทำงานที่ edge ก่อนส่ง request ต่อไปหา S3
//
// ปัญหาที่แก้: S3 แบบ REST endpoint ไม่มีแนวคิด "ไฟล์ index ของโฟลเดอร์"
// ขอ /OS/ ไป S3 จะตอบ 403 เพราะไม่มี object ชื่อ "OS/" จริง ๆ
// (default_root_object ของ CloudFront ช่วยได้แค่ "/" อันเดียวเท่านั้น)
//
// เราจึงเขียน URI ใหม่กลางทาง:
//   /OS/      -> /OS/index.html
//   /OS       -> /OS/index.html
//   /OS/lesson-01.html -> ปล่อยผ่าน (มีจุดแปลว่าเป็นชื่อไฟล์)
//
// runtime นี้คือ JS แบบจำกัด รันได้ < 1 ms ไม่มี network ไม่มี filesystem
// แลกกับที่มันถูกและเร็วมาก (ต่างจาก Lambda@Edge ที่ทำได้เยอะกว่าแต่ช้าและแพงกว่า)

function handler(event) {
  var request = event.request;
  var uri = request.uri;

  if (uri.endsWith("/")) {
    request.uri = uri + "index.html";
  } else if (!uri.includes(".")) {
    request.uri = uri + "/index.html";
  }

  return request;
}

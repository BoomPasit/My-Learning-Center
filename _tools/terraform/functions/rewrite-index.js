// CloudFront Function — ทำงานที่ edge ก่อนส่ง request ต่อไปหา S3
//
// ปัญหาที่แก้: S3 แบบ REST endpoint ไม่มีแนวคิด "ไฟล์ index ของโฟลเดอร์"
// ขอ /OS/ ไป S3 จะตอบ 403 เพราะไม่มี object ชื่อ "OS/" จริง ๆ
// (default_root_object ของ CloudFront ช่วยได้แค่ "/" อันเดียวเท่านั้น)
//
// เราจึงเขียน URI ใหม่กลางทาง:
//   /2569-1/OS/      -> /2569-1/OS/index.html
//   /2569-1/OS       -> /2569-1/OS/index.html
//   /2569-1/OS/lesson-01.html -> ปล่อยผ่าน (มีจุดแปลว่าเป็นชื่อไฟล์)
//
// งานที่สอง: redirect ลิงก์เก่า (ก่อนแยกโฟลเดอร์ตามเทอม 2026-12)
//   /OS/lesson-04.html -> 301 ไป /2569-1/OS/lesson-04.html
// bookmark เก่าจึงยังใช้ได้ วิชาที่ย้ายแล้วต้องอยู่ใน MOVED ด้านล่าง
// วิชาใหม่ที่สร้างในโฟลเดอร์เทอมตั้งแต่ต้น ไม่ต้องเพิ่ม (ไม่มีลิงก์เก่า)
//
// runtime นี้คือ JS แบบจำกัด รันได้ < 1 ms ไม่มี network ไม่มี filesystem
// แลกกับที่มันถูกและเร็วมาก (ต่างจาก Lambda@Edge ที่ทำได้เยอะกว่าแต่ช้าและแพงกว่า)

// ชื่อโฟลเดอร์วิชาเดิมที่ราก -> โฟลเดอร์เทอมที่ย้ายไป
var MOVED = { "OS": "2569-1", "DataCom": "2569-1", "ComSys": "2569-1", "AIEmpowered": "2569-1", "TOEIC": "2569-1", "HuaweiCloudDevOps": "2569-1", "SoftwareEng": "2569-1", "CloudArch": "2569-1", "Embedded": "2569-2", "Network": "2569-2" };

function handler(event) {
  var request = event.request;
  var uri = request.uri;

  // "/OS/lesson-01.html".split("/") = ["", "OS", "lesson-01.html"]
  var first = uri.split("/")[1];
  if (Object.prototype.hasOwnProperty.call(MOVED, first)) {
    return {
      statusCode: 301,
      statusDescription: "Moved Permanently",
      headers: { location: { value: "/" + MOVED[first] + uri } }
    };
  }

  if (uri.endsWith("/")) {
    request.uri = uri + "index.html";
  } else if (!uri.includes(".")) {
    request.uri = uri + "/index.html";
  }

  return request;
}

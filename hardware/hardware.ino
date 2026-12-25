#include <PS2X_lib.h>

PS2X ps2x;

// تعريف أطراف الدرايفر اليمين
const int right_RPWM = 27;
const int right_LPWM = 26;

// تعريف أطراف الدرايفر الشمال
const int left_RPWM = 32;
const int left_LPWM = 33;

// تعريف أطراف مستقبل دراع PS2
const int PS2_CLK = 18;
const int PS2_CMD = 23;
const int PS2_SEL = 5;
const int PS2_DAT = 19;

// تعريف أطراف درايفر الـ Linear Actuator
const int act_UP_pin = 13;   // الطرف المسئول عن رفع المساعد
const int act_DOWN_pin = 14; // الطرف المسئول عن تنزيل المساعد

// تحديد حد أقصى للسرعة لحماية المواتير والدرايفر
const int MAX_SPEED = 180; 

void setup() {
  pinMode(right_RPWM, OUTPUT);
  pinMode(right_LPWM, OUTPUT);
  pinMode(left_RPWM, OUTPUT);
  pinMode(left_LPWM, OUTPUT);

  // إعداد أطراف الـ Linear Actuator
  pinMode(act_UP_pin, OUTPUT);
  pinMode(act_DOWN_pin, OUTPUT);

  stopMotors();
  stopActuator(); // التأكد إن المساعد واقف في البداية

  Serial.begin(115200);
  delay(500); 

  int error = ps2x.config_gamepad(PS2_CLK, PS2_CMD, PS2_SEL, PS2_DAT, false, false);
  
  if(error == 0){
    Serial.println("تم العثور على الدراع وتوصيله بنجاح");
  } else {
    Serial.println("فشل التوصيل، راجع أسلاك الدراع كويس");
  }
}

void loop() {
  // قراءة البيانات من الدراع
  ps2x.read_gamepad(false, false);
  
  // استدعاء دالة فحص وطباعة الزراير (وتحكم المساعد)
  checkButtonsAndActuator();

  // قراءة قيم العصاية الشمال للحركة
  int ly = ps2x.Analog(PSS_LY);
  int lx = ps2x.Analog(PSS_LX);

  int forwardSpeed = 128 - ly; 
  int turnSpeed = lx - 128;    

  if (abs(forwardSpeed) < 15) forwardSpeed = 0;
  if (abs(turnSpeed) < 15) turnSpeed = 0;

  int leftMotorOutput = forwardSpeed + turnSpeed;
  int rightMotorOutput = forwardSpeed - turnSpeed;

  leftMotorOutput = constrain(leftMotorOutput, -128, 127);
  rightMotorOutput = constrain(rightMotorOutput, -128, 127);

  int leftPWM = map(abs(leftMotorOutput), 0, 128, 0, MAX_SPEED);
  int rightPWM = map(abs(rightMotorOutput), 0, 128, 0, MAX_SPEED);

  // التحكم في الجنب الشمال
  if (leftMotorOutput > 0) {
    analogWrite(left_RPWM, leftPWM);
    analogWrite(left_LPWM, 0);
  } else if (leftMotorOutput < 0) {
    analogWrite(left_RPWM, 0);
    analogWrite(left_LPWM, leftPWM);
  } else {
    analogWrite(left_RPWM, 0);
    analogWrite(left_LPWM, 0);
  }

  // التحكم في الجنب اليمين
  if (rightMotorOutput > 0) {
    analogWrite(right_RPWM, rightPWM);
    analogWrite(right_LPWM, 0);
  } else if (rightMotorOutput < 0) {
    analogWrite(right_RPWM, 0);
    analogWrite(right_LPWM, rightPWM);
  } else {
    analogWrite(right_RPWM, 0);
    analogWrite(right_LPWM, 0);
  }

  delay(50); 
}

// دالة فحص وعرض الزراير والتحكم في الـ Actuator
void checkButtonsAndActuator() {
  // زراير الأشكال
  if(ps2x.ButtonPressed(PSB_TRIANGLE)) Serial.println("تم الضغط على: مثلث");
  if(ps2x.ButtonPressed(PSB_CIRCLE))   Serial.println("تم الضغط على: دائرة");
  
  // التعديل الخاص بالكاميرا للرازبري باي
  if(ps2x.ButtonPressed(PSB_CROSS))    Serial.println("TAKE_PHOTO");
  
  if(ps2x.ButtonPressed(PSB_SQUARE))   Serial.println("تم الضغط على: مربع");

  // === التحكم في الـ Linear Actuator ===
  // استخدام دالة Button بتخلي المساعد يتحرك طول ما إنت دايس ويقف لما تشيل إيدك
  if(ps2x.Button(PSB_PAD_UP)) {
    digitalWrite(act_UP_pin, HIGH);
    digitalWrite(act_DOWN_pin, LOW);
  } 
  else if(ps2x.Button(PSB_PAD_DOWN)) {
    digitalWrite(act_UP_pin, LOW);
    digitalWrite(act_DOWN_pin, HIGH);
  } 
  else {
    // لو مش دايس على فوق أو تحت، وقف المساعد
    stopActuator();
  }

  // زراير الاتجاهات اليمين والشمال (للطباعة فقط)
  if(ps2x.ButtonPressed(PSB_PAD_LEFT))  Serial.println("تم الضغط على: سهم شمال");
  if(ps2x.ButtonPressed(PSB_PAD_RIGHT)) Serial.println("تم الضغط على: سهم يمين");

  // زراير التحكم والكتف
  if(ps2x.ButtonPressed(PSB_START))  Serial.println("تم الضغط على: Start");
  if(ps2x.ButtonPressed(PSB_SELECT)) Serial.println("تم الضغط على: Select");
  if(ps2x.ButtonPressed(PSB_L1))     Serial.println("تم الضغط على: L1");
  if(ps2x.ButtonPressed(PSB_R1))     Serial.println("تم الضغط على: R1");
  if(ps2x.ButtonPressed(PSB_L2))     Serial.println("تم الضغط على: L2");
  if(ps2x.ButtonPressed(PSB_R2))     Serial.println("تم الضغط على: R2");
  if(ps2x.ButtonPressed(PSB_L3))     Serial.println("تم الضغط على: L3 (ضغطة العصاية الشمال)");
  if(ps2x.ButtonPressed(PSB_R3))     Serial.println("تم الضغط على: R3 (ضغطة العصاية اليمين)");
}

// دالة توقف مواتير الحركة
void stopMotors() {
  analogWrite(right_RPWM, 0);
  analogWrite(right_LPWM, 0);
  analogWrite(left_RPWM, 0);
  analogWrite(left_LPWM, 0);
}

// دالة توقف المساعد الخطي
void stopActuator() {
  digitalWrite(act_UP_pin, LOW);
  digitalWrite(act_DOWN_pin, LOW);
}
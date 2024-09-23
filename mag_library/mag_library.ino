
#include "mmc5633.h"

double x, y, z; // 32-bit signed

void setup() {
  // put your setup code here, to run once:
  Serial.begin(115200);
  mmc5633_init();
  delay(10);
}

void loop() {
  // put your main code here, to run repeatedly:
  mmc5633_read(&x, &y, &z);

  Serial.print(x); Serial.print(", ");
  Serial.print(y); Serial.print(", ");
  Serial.println(z);
  delay(10);
}
